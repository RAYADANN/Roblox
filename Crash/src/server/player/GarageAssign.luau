--!strict
-- Выдача гаража игроку при входе (первый свободный Garage_N) и точка возврата после захода.
-- Минимум для ядра; логику гаража (места, касса) делает задача экономики.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)

local GarageAssign = {}

local owners: { [number]: Player } = {}

function GarageAssign.assign(player: Player): number?
    for i = 1, math.max(MapRefs.garageCount(), 8) do
        if not owners[i] then
            owners[i] = player
            player:SetAttribute("GarageIndex", i)
            return i
        end
    end
    return nil
end

function GarageAssign.release(player: Player)
    for i, p in owners do
        if p == player then
            owners[i] = nil
        end
    end
end

function GarageAssign.spawnCFrame(player: Player): CFrame?
    local idx = player:GetAttribute("GarageIndex")
    if typeof(idx) ~= "number" then
        return nil
    end
    local spawn = MapRefs.garageSpawn(idx)
    if not spawn then
        return nil
    end
    return spawn.CFrame + Vector3.new(0, spawn.Size.Y / 2 + 3, 0)
end

return GarageAssign
