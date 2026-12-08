--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ClientStore = require(script.core.ClientStore)
local FightController = require(script.core.FightController)
local FightStage = require(script.core.FightStage)
local GameNet = require(script.core.GameNet)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ScreenOrientation = require(script.core.ScreenOrientation)
local TutorialController = require(script.core.TutorialController)
local TutorialLogic = require(ReplicatedStorage.shared.util.TutorialLogic)
local UiScreen = require(script.ui.util.UiScreen)
local VfxController = require(script.core.VfxController)
local VfxNetBridge = require(script.core.VfxNetBridge)
local ViewportLayout = require(script.ui.util.ViewportLayout)
local WorldPrompts = require(script.core.WorldPrompts)
local WorldTags = require(ReplicatedStorage.shared.data.WorldTags)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

ViewportLayout.start()
ScreenOrientation.apply()
VfxController.start()
VfxNetBridge.start()
GameNet.start()
WorldPrompts.start()
FightController.start()
FightStage.start()

local Packages = ReplicatedStorage:WaitForChild("Packages")
local GameRoot = require(script.ui.GameRoot)
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = UiScreen.ensure(playerGui, "GameUI", "hud")
local modalGui = UiScreen.ensure(playerGui, "ModalUI", "modal")
local root = ReactRoblox.createRoot(screenGui)
root:render(React.createElement(GameRoot, { modalGui = modalGui }))

-- FTUE (GDD 7): flags come from the server as the current step; targets resolve in the world.
local function myPlot(): number?
    local v = player:GetAttribute("PlotIndex")
    return if typeof(v) == "number" then v else nil
end

local function firstTagged(tag: string, predicate: (Instance) -> boolean): BasePart?
    for _, inst in CollectionService:GetTagged(tag) do
        if predicate(inst) then
            if inst:IsA("BasePart") then
                return inst
            elseif inst:IsA("Model") then
                return inst.PrimaryPart
            end
        end
    end
    return nil
end

TutorialController.start({
    getSnapshot = function()
        local state = ClientStore.get()
        local snap: TutorialLogic.Snapshot = {}
        if not state.loaded then
            return snap
        end
        local step = state.hud.onboardingStep
        for i, def in TutorialLogic.STEPS do
            snap[def.flag] = step == TutorialLogic.STEP_DONE or i < step
        end
        return snap
    end,
    resolveTarget = function(targetId: string): BasePart?
        local state = ClientStore.get()
        if targetId == "elevator" then
            return firstTagged(WorldTags.ELEVATOR, function(inst)
                return inst:GetAttribute("Floor") == state.currentFloor
            end)
        elseif targetId == "guardian" then
            if state.fight ~= nil then
                return nil
            end
            return firstTagged(WorldTags.GUARDIAN, function(inst)
                return inst:GetAttribute("Floor") == math.max(state.currentFloor, 1)
            end)
        elseif targetId == "pedestal" then
            local occupied: { [number]: boolean } = {}
            for _, f in state.hud.fighters do
                occupied[f.pedestal] = true
            end
            return firstTagged(WorldTags.PEDESTAL, function(inst)
                local slot = inst:GetAttribute("Slot")
                return inst:GetAttribute("PlotIndex") == myPlot()
                    and typeof(slot) == "number"
                    and slot <= state.hud.pedestalCount
                    and not occupied[slot]
            end)
        elseif targetId == "dummy" then
            return firstTagged(WorldTags.DUMMY, function(inst)
                return inst:GetAttribute("PlotIndex") == myPlot()
            end)
        end
        return nil
    end,
})

-- The King's eyes blink slowly over the tower (GDD 4.1).
task.spawn(function()
    local BLINK_EVERY, BLINK_SEC = 5, 0.18
    while true do
        task.wait(BLINK_EVERY)
        local eyes = CollectionService:GetTagged(WorldTags.KING_EYE)
        for _, e in eyes do
            if e:IsA("BasePart") then
                e.Transparency = 1
            end
        end
        task.wait(BLINK_SEC)
        for _, e in eyes do
            if e:IsA("BasePart") then
                e.Transparency = 0
            end
        end
    end
end)

Workspace.CurrentCamera.FieldOfView = 70
Logger.info("client", "boot complete")
