--!strict
-- Спавн машины на полосе (contracts 3): клон из ServerStorage.Vehicles, масштаб по уровню (GDD 6.4),
-- Body смотрит по LookVector VehicleSpawn, колёса на полосе. Машиной управляет клиент игрока
-- (network ownership), чтобы разгон был плавным.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CollisionGroups = require(ReplicatedStorage.shared.world.CollisionGroups)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local ModelKit = require(ServerScriptService.server.world.ModelKit)

local VehicleSpawner = {}

local RUNS_FOLDER = "Runs"

function VehicleSpawner.runsFolder(): Folder
    local f = workspace:FindFirstChild(RUNS_FOLDER)
    if f and f:IsA("Folder") then
        return f
    end
    local nf = Instance.new("Folder")
    nf.Name = RUNS_FOLDER
    nf.Parent = workspace
    return nf
end

-- Шаблон из витрины мог прийти закреплённым — машина заезда всегда физическая.
-- (WEIGHT → плотность задаёт клиент-владелец при съезде: LaunchSequence.setCarPhysics.)
local function unanchor(model: Model)
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = false
        end
    end
end

local function groundY(lane: MapRefs.Lane): number
    local track = lane.track
    if track then
        return track.Position.Y + track.Size.Y / 2
    end
    return lane.vehicleSpawn.Position.Y - lane.vehicleSpawn.Size.Y / 2
end

function VehicleSpawner.spawn(
    vehicleId: string,
    level: number,
    mutation: string,
    lane: MapRefs.Lane,
    name: string,
    owner: Player
): Model?
    local model = ModelKit.cloneVehicle(vehicleId, level)
    if not model then
        return nil
    end
    ModelKit.applyMutation(model, mutation)
    unanchor(model)
    model:SetAttribute("VehicleId", vehicleId)
    ModelKit.placeOn(model, lane.vehicleSpawn, groundY(lane))
    model.Name = name
    model:SetAttribute("OwnerUserId", owner.UserId)
    CollisionGroups.assign(model, CollisionGroups.Vehicles)
    model.Parent = VehicleSpawner.runsFolder()
    local body = model.PrimaryPart :: BasePart
    body:SetNetworkOwner(owner)
    return model
end

-- Оторвать Debris_* (у каждой своя WeldConstraint к Body, 3D-отчёт). Скорости задаёт клиент-владелец.
function VehicleSpawner.breakDebris(model: Model)
    for _, d in model:GetDescendants() do
        if d:IsA("WeldConstraint") then
            local p0, p1 = d.Part0, d.Part1
            if
                (p0 and string.sub(p0.Name, 1, 7) == "Debris_")
                or (p1 and string.sub(p1.Name, 1, 7) == "Debris_")
            then
                d:Destroy()
            end
        end
    end
end

return VehicleSpawner
