--!strict
-- Dojo plots: one per player, spawn at home, owner's fighters stand on the pedestals (GDD 4.1, 6.4).
-- Pedestal fighters are server models so every player sees the dojo (Bible 14.4: success is visible).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CapsuleFactory = require(ReplicatedStorage.shared.world.CapsuleFactory)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local Formatters = require(ReplicatedStorage.UI.util.Formatters)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapIndex = require(ReplicatedStorage.shared.world.MapIndex)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local RosterLogic = require(ReplicatedStorage.shared.util.RosterLogic)
local WorldTags = require(ReplicatedStorage.shared.data.WorldTags)

local PlayerDataModule = require(ReplicatedStorage.shared.types.PlayerData)
type PlayerData = PlayerDataModule.PlayerData

export type Deps = {}

local PlotManager = {}
PlotManager.__index = PlotManager

export type PlotManager = typeof(setmetatable(
    {} :: {
        _owners: { [number]: Player },
        _byPlayer: { [Player]: number },
    },
    PlotManager
))

function PlotManager.new(_deps: Deps): PlotManager
    return setmetatable({
        _owners = {},
        _byPlayer = {},
    }, PlotManager)
end

function PlotManager.plotModel(_self: PlotManager, index: number): Model?
    return MapIndex.plot(index)
end

function PlotManager.plotOf(self: PlotManager, player: Player): number?
    return self._byPlayer[player]
end

--- Home spawn: the plot's Anchor_PlotSpawn, which faces the tower (Bible 12.1: the goal is in view).
function PlotManager.spawnCFrame(self: PlotManager, player: Player): CFrame?
    local index = self._byPlayer[player]
    return if index then MapIndex.plotAnchor(index, MapIndex.PLOT_SPAWN) else nil
end

function PlotManager.assign(self: PlotManager, player: Player): number?
    for i = 1, MapIndex.plotCount() do
        if self._owners[i] == nil then
            self._owners[i] = player
            self._byPlayer[player] = i
            player:SetAttribute("PlotIndex", i)
            local plot = self:plotModel(i)
            if plot then
                plot:SetAttribute("OwnerUserId", player.UserId)
                local gate = plot:FindFirstChild("Gate")
                local kasagi = gate and gate:FindFirstChild("Kasagi")
                local sign = kasagi and kasagi:FindFirstChild("OwnerSign")
                local label = sign and sign:FindFirstChild("Text")
                if label and label:IsA("TextLabel") then
                    label.Text = `{player.DisplayName}'s Dojo`
                end
            end
            return i
        end
    end
    Logger.warn("PlotManager", `no free plot for {player.Name}`)
    return nil
end

function PlotManager.release(self: PlotManager, player: Player)
    local index = self._byPlayer[player]
    if index == nil then
        return
    end
    self._byPlayer[player] = nil
    self._owners[index] = nil
    local plot = self:plotModel(index)
    if plot then
        plot:SetAttribute("OwnerUserId", nil)
        self:_clearFighters(plot)
        local gate = plot:FindFirstChild("Gate")
        local kasagi = gate and gate:FindFirstChild("Kasagi")
        local sign = kasagi and kasagi:FindFirstChild("OwnerSign")
        local label = sign and sign:FindFirstChild("Text")
        if label and label:IsA("TextLabel") then
            label.Text = "Free dojo"
        end
        for _, p in plot:GetChildren() do
            if CollectionService:HasTag(p, WorldTags.PEDESTAL) then
                p:SetAttribute("Unlocked", nil)
            end
        end
    end
end

function PlotManager._clearFighters(_self: PlotManager, plot: Model)
    for _, child in plot:GetChildren() do
        if CollectionService:HasTag(child, WorldTags.PEDESTAL_FIGHTER) then
            child:Destroy()
        end
    end
end

--- Rebuilds the owner's pedestal fighters. Cheap: at most PEDESTALS_MAX capsules, only on change.
function PlotManager.render(self: PlotManager, player: Player, data: PlayerData)
    local index = self._byPlayer[player]
    local plot = if index then self:plotModel(index) else nil
    if plot == nil or index == nil then
        return
    end
    self:_clearFighters(plot)
    for _, p in plot:GetChildren() do
        local slot = p:GetAttribute("Slot")
        if CollectionService:HasTag(p, WorldTags.PEDESTAL) and typeof(slot) == "number" then
            p:SetAttribute("Unlocked", slot <= data.pedestalCount)
            p.Transparency = if slot <= data.pedestalCount + 1 then 0 else 0.7
        end
    end
    for slot = 1, data.pedestalCount do
        local uid = data.pedestals[slot]
        local f = if uid and uid ~= 0 then RosterLogic.find(data, uid) else nil
        if f then
            local def = FighterDatabase.get(f.fighterId)
            local model = CapsuleFactory.build(f.fighterId, {
                label = if def then def.name else f.fighterId,
                sublabel = `{Formatters.compact(PowerLogic.ownedPower(f))} Power`,
                mutation = f.mutation,
            })
            model.Name = `PedestalFighter_{slot}`
            model:SetAttribute("Slot", slot)
            CollectionService:AddTag(model, WorldTags.PEDESTAL_FIGHTER)
            local pedestal = MapIndex.pedestal(index, slot)
            if pedestal then
                -- Stand on top of the drum, facing the gate like the plot does (visitors see faces).
                local plotCf = plot:GetPivot()
                local topY = pedestal.Position.Y + pedestal.Size.X / 2
                model:PivotTo(
                    CFrame.new(pedestal.Position.X, topY, pedestal.Position.Z) * plotCf.Rotation
                )
                model.Parent = plot
            else
                model:Destroy()
            end
        end
    end
end

--- World position of a pedestal on the player's own plot, for reach checks.
function PlotManager.pedestalPos(self: PlotManager, player: Player, slot: number): Vector3?
    local index = self._byPlayer[player]
    local pedestal = if index then MapIndex.pedestal(index, slot) else nil
    return if pedestal then pedestal.Position else nil
end

function PlotManager.start(self: PlotManager)
    Players.PlayerRemoving:Connect(function(player)
        self:release(player)
    end)
end

return PlotManager
