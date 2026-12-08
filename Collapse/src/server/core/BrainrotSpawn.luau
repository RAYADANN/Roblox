--!strict
-- Zone agent spawning / drop-in. Keeps BrainrotManager under size limit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotDatabase = require(ReplicatedStorage.shared.data.BrainrotDatabase)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotWorld = require(script.Parent.BrainrotWorld)

local BrainrotSpawn = {}

function BrainrotSpawn.spawnZone(
    agents: { any },
    pose: (any, number, number, number) -> (),
    zone: Folder,
    zoneIndex: number,
    templates: Folder,
    parentFolder: Folder,
    trove: any?,
    smooth: boolean,
    staggerIndex: number
): number
    local groupIndex = BrainrotLogic.groupForZone(BrainrotConfig.ZoneGroup, zoneIndex)
    if groupIndex == nil then
        return staggerIndex
    end
    local minV, maxV, floorY = BrainrotWorld.zoneFloorBounds(zone)
    local activeNames = BrainrotLogic.activeNames(BrainrotDatabase.ZoneRoster, zoneIndex)
    local picks =
        BrainrotWorld.pickTemplates(templates, groupIndex, BrainrotConfig.PerZoneCount, activeNames)
    local zoneFolder = Instance.new("Folder")
    zoneFolder.Name = "Zone" .. zoneIndex
    zoneFolder.Parent = parentFolder
    if trove then
        trove:Add(zoneFolder)
    end

    local nextIndex = staggerIndex
    for _, template in picks do
        local baseRot = template:GetPivot().Rotation
        local baseForward = BrainrotWorld.baseForwardFlat(baseRot)
        local clone = template:Clone()
        BrainrotWorld.prepareClone(clone, { alwaysLoaded = true })
        local box = BrainrotWorld.getMeshBox(clone)
        if not box then
            clone:Destroy()
            continue
        end
        clone.Name = template.Name
        clone:SetAttribute("ZoneIndex", zoneIndex)
        clone:SetAttribute("BrainrotGroup", groupIndex)
        local rarity = BrainrotLogic.rarityOf(BrainrotDatabase.ZoneRoster, zoneIndex, template.Name)
        if rarity then
            clone:SetAttribute("Rarity", rarity)
        end
        clone.Parent = zoneFolder

        local spawnXZ =
            BrainrotWorld.randomPointInBounds(minV, maxV, BrainrotConfig.WanderRadiusPad)
        local yaw = math.random() * math.pi * 2
        local pivotBottomOffset = BrainrotWorld.measurePivotBottomOffset(clone, box)
        local delay = if smooth then nextIndex * BrainrotConfig.DropInStagger else 0
        nextIndex += 1
        local dropFromY = floorY + BrainrotConfig.DropInHeight

        local agent = {
            model = clone,
            box = box,
            zoneIndex = zoneIndex,
            state = "Idle",
            targetPos = nil,
            idleUntil = 0,
            alertUntil = 0,
            boundsMin = minV,
            boundsMax = maxV,
            floorY = floorY,
            exclaim = nil,
            thief = nil,
            baseRot = baseRot,
            baseForward = baseForward,
            yaw = yaw,
            pivotBottomOffset = pivotBottomOffset,
            nextGroundCheckAt = 0,
            dropStartAt = 0,
            dropFromY = dropFromY,
            landX = spawnXZ.X,
            landZ = spawnXZ.Z,
        }

        local function setHidden(hidden: boolean)
            local mod = if hidden then 1 else 0
            for _, d in clone:GetDescendants() do
                if d:IsA("BasePart") then
                    d.LocalTransparencyModifier = mod
                end
            end
        end

        local function activate()
            if not clone.Parent then
                return
            end
            local now = os.clock()
            if smooth then
                setHidden(false)
                agent.state = "DropIn"
                agent.dropStartAt = now
                pose(agent, spawnXZ.X, dropFromY, spawnXZ.Z)
            else
                agent.state = "Idle"
                agent.idleUntil = now
                    + BrainrotConfig.IdleMin
                    + math.random() * (BrainrotConfig.IdleMax - BrainrotConfig.IdleMin)
                pose(agent, spawnXZ.X, floorY, spawnXZ.Z)
            end
            table.insert(agents, agent)
        end

        if smooth then
            setHidden(true)
            pose(agent, spawnXZ.X, dropFromY, spawnXZ.Z)
        end
        if delay > 0 then
            task.delay(delay, activate)
        else
            activate()
        end
    end
    return nextIndex
end

return BrainrotSpawn
