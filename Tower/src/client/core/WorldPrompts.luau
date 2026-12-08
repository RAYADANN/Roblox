--!strict
-- Local ProximityPrompts: per-player text (win chance, prices) that a server prompt cannot show.
-- Guardian → Challenge (GDD 5.3), lift → floor menu (4.4), own pedestals and dummy (6.4, 6.5).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientStore = require(script.Parent.ClientStore)
local FightLogic = require(ReplicatedStorage.shared.util.FightLogic)
local Formatters = require(ReplicatedStorage.UI.util.Formatters)
local GameNet = require(script.Parent.GameNet)
local Notification = require(script.Parent.Notification)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local SoundManager = require(script.Parent.SoundManager)
local WorldTags = require(ReplicatedStorage.shared.data.WorldTags)
local theme = require(ReplicatedStorage.UI.theme)

local WorldPrompts = {}

local PROMPT_DISTANCE = 14
local GUARDIAN_DISTANCE = 24

type Entry = { prompt: ProximityPrompt, kind: string, inst: Instance }
local _entries: { Entry } = {}

local function makePrompt(parent: Instance, action: string, distance: number): ProximityPrompt
    local p = Instance.new("ProximityPrompt")
    p.ActionText = action
    p.KeyboardKeyCode = Enum.KeyCode.E
    p.GamepadKeyCode = Enum.KeyCode.ButtonX
    p.HoldDuration = 0
    p.MaxActivationDistance = distance
    p.RequiresLineOfSight = false
    p.Parent = parent
    return p
end

local function myPlot(): number?
    local v = Players.LocalPlayer:GetAttribute("PlotIndex")
    return if typeof(v) == "number" then v else nil
end

local function attachPart(inst: Instance): BasePart?
    if inst:IsA("BasePart") then
        return inst
    elseif inst:IsA("Model") then
        return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
    end
    return nil
end

--- Recomputes prompt text from the latest HUD. Called on every store change; cheap (≈40 prompts).
local function refresh(entry: Entry, state: ClientStore.State)
    local hud = state.hud
    local p = entry.prompt
    local inst = entry.inst
    local fighting = state.fight ~= nil
    if entry.kind == "guardian" then
        local floor = inst:GetAttribute("Floor") :: number
        local req = PowerLogic.floorRequirement(floor)
        local chance = PowerLogic.chance(hud.teamPower, req)
        p.Enabled = not fighting
            and state.result == nil
            and floor <= hud.highestFloor + 1
            and #hud.fighters > 0
        p.ActionText = "Challenge"
        p.ObjectText = if chance == "green"
            then "Win!"
            elseif chance == "yellow" then "Need timing!"
            else `Need {Formatters.compact(req)} Power`
    elseif entry.kind == "elevator" then
        p.Enabled = not fighting and #hud.fighters > 0
        p.ActionText = "Elevator"
        p.ObjectText = ""
    elseif entry.kind == "pedestal" then
        local slot = inst:GetAttribute("Slot") :: number
        local mine = inst:GetAttribute("PlotIndex") == myPlot()
        local occupied = false
        for _, f in hud.fighters do
            if f.pedestal == slot then
                occupied = true
                break
            end
        end
        if not mine or slot > hud.pedestalCount + 1 then
            p.Enabled = false
        elseif slot == hud.pedestalCount + 1 then
            p.Enabled = hud.pedestalCost > 0
            p.ActionText = `Buy {Formatters.compact(hud.pedestalCost)}`
            p.ObjectText = "Pedestal"
        else
            p.Enabled = occupied or #hud.fighters > 0
            p.ActionText = if occupied then "Remove" else "Place"
            p.ObjectText = "Pedestal"
        end
    elseif entry.kind == "dummy" then
        p.Enabled = inst:GetAttribute("PlotIndex") == myPlot()
        p.ActionText = `Train {Formatters.compact(hud.trainCost)}`
        p.ObjectText = "+15% Power"
    end
end

local function onTriggered(entry: Entry)
    local state = ClientStore.get()
    local inst = entry.inst
    if entry.kind == "guardian" then
        local floor = inst:GetAttribute("Floor") :: number
        local req = PowerLogic.floorRequirement(floor)
        local forced = FightLogic.isForcedWin(floor, state.hud.highestFloor)
        if PowerLogic.chance(state.hud.teamPower, req) == "red" and not forced then
            -- Red chance: inactive (GDD 5.3). Onboarding floors stay open for the forced win (GDD 7).
            SoundManager.play("ui_error")
            Notification.show({
                text = `Need {Formatters.compact(req)} Power`,
                color = theme.Colors.error,
            })
            return
        end
        GameNet.challenge(floor)
    elseif entry.kind == "elevator" then
        SoundManager.play("ui_open")
        ClientStore.update({ modal = "elevator" })
    elseif entry.kind == "pedestal" then
        local slot = inst:GetAttribute("Slot") :: number
        if slot == state.hud.pedestalCount + 1 then
            GameNet.buyPedestal(slot)
        else
            GameNet.placeFighter(slot)
        end
    elseif entry.kind == "dummy" then
        GameNet.train(1)
    end
end

local function bind(tag: string, kind: string, distance: number)
    local function add(inst: Instance)
        local part = attachPart(inst)
        if part == nil then
            return
        end
        local entry: Entry = { prompt = makePrompt(part, "", distance), kind = kind, inst = inst }
        entry.prompt.Triggered:Connect(function()
            onTriggered(entry)
        end)
        table.insert(_entries, entry)
        refresh(entry, ClientStore.get())
    end
    for _, inst in CollectionService:GetTagged(tag) do
        add(inst)
    end
    CollectionService:GetInstanceAddedSignal(tag):Connect(add)
end

function WorldPrompts.start()
    bind(WorldTags.GUARDIAN, "guardian", GUARDIAN_DISTANCE)
    bind(WorldTags.ELEVATOR, "elevator", PROMPT_DISTANCE)
    bind(WorldTags.PEDESTAL, "pedestal", PROMPT_DISTANCE)
    bind(WorldTags.DUMMY, "dummy", PROMPT_DISTANCE)
    ClientStore.subscribe(function(state)
        for _, entry in _entries do
            refresh(entry, state)
        end
    end)
    Players.LocalPlayer:GetAttributeChangedSignal("PlotIndex"):Connect(function()
        for _, entry in _entries do
            refresh(entry, ClientStore.get())
        end
    end)
end

return WorldPrompts
