--!strict
-- Places each floor's guardian (GDD 4.3) on the map's Anchor_GuardianSpot. Who stands there is data
-- (FloorDatabase), so the map holds only the spot; the graybox capsule becomes a real model in stage 4.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CapsuleFactory = require(ReplicatedStorage.shared.world.CapsuleFactory)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local FloorDatabase = require(ReplicatedStorage.shared.data.FloorDatabase)
local Formatters = require(ReplicatedStorage.UI.util.Formatters)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapIndex = require(ReplicatedStorage.shared.world.MapIndex)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local WorldTags = require(ReplicatedStorage.shared.data.WorldTags)

local BOSS_SCALE = 1.5

local GuardianSpawner = {}

function GuardianSpawner.spawnAll()
    for floor = 1, FloorDatabase.maxFloor() do
        local def = FloorDatabase.get(floor)
        local floorModel = MapIndex.floor(floor)
        local spot = MapIndex.floorAnchor(floor, MapIndex.GUARDIAN_SPOT)
        if def == nil or floorModel == nil or spot == nil then
            Logger.warn("GuardianSpawner", `floor {floor}: no map anchor`)
            continue
        end
        local fighter = FighterDatabase.get(def.guardianId)
        local name = if fighter then fighter.name else def.guardianId
        local guardian = CapsuleFactory.build(def.guardianId, {
            scale = CapsuleFactory.GUARDIAN_SCALE * (if def.isBoss then BOSS_SCALE else 1),
            label = if def.isBoss then `BOSS {name}` else name,
            sublabel = `Floor {floor} · {Formatters.compact(PowerLogic.floorRequirement(floor))} Power`,
        })
        guardian.Name = "Guardian"
        guardian:SetAttribute("Floor", floor)
        guardian:PivotTo(spot)
        CollectionService:AddTag(guardian, WorldTags.GUARDIAN)
        guardian.Parent = floorModel
    end
end

return GuardianSpawner
