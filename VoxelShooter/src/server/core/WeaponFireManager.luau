--!strict
-- Server hitscan. The client sends where it aimed. Damage and the voxel hole are decided here.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.shared.data.Constants)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local WeaponLogic = require(ReplicatedStorage.shared.util.WeaponLogic)

local ServiceLoader = require(ServerScriptService.Server.Framework.ServiceLoader)

export type FireResult = {
    success: boolean,
    hit: boolean,
    killed: boolean,
    error: string?,
    damage: number?,
    hitPos: Vector3?,
    headshot: boolean?,
    traceEnd: Vector3?,
}

export type TookDamage = {
    damage: number,
    headshot: boolean,
    fromPos: Vector3,
}

export type Deps = {
    tookDamage: (player: Player, payload: TookDamage) -> (),
}

type VoxelDamage = {
    Carve: (
        self: VoxelDamage,
        position: Vector3,
        radius: number,
        source: Player?,
        strength: number?,
        announce: boolean?,
        heading: Vector3?
    ) -> number,
}

local WeaponFireManager = {}
WeaponFireManager.__index = WeaponFireManager

export type WeaponFireManager = typeof(setmetatable(
    {} :: {
        _deps: Deps,
        _limiter: RateLimiter.RateLimiter,
        _lastShot: { [Player]: number },
    },
    WeaponFireManager
))

function WeaponFireManager.new(deps: Deps): WeaponFireManager
    return setmetatable({
        _deps = deps,
        _limiter = RateLimiter.new(Constants.FIRE_RATE_MAX_PER_SEC, 1),
        _lastShot = {},
    }, WeaponFireManager)
end

local function characterPosition(player: Player): Vector3?
    local character = player.Character
    if not character then
        return nil
    end
    local head = character:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        return head.Position
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

local function miss(traceEnd: Vector3): FireResult
    return { success = true, hit = false, killed = false, traceEnd = traceEnd }
end

function WeaponFireManager:fire(player: Player, origin: Vector3, direction: Vector3): FireResult
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
        return { success = false, hit = false, killed = false, error = "bad_args" }
    end

    local now = os.clock()
    local last = self._lastShot[player]
    if last and (now - last) < Constants.USP_FIRE_COOLDOWN_SEC then
        return { success = false, hit = false, killed = false, error = "cooldown" }
    end
    if not self._limiter:allow(player) then
        return { success = false, hit = false, killed = false, error = "rate" }
    end

    local charPos = characterPosition(player)
    if not charPos then
        return { success = false, hit = false, killed = false, error = "no_character" }
    end
    if not WeaponLogic.isOriginSane((charPos - origin).Magnitude) then
        origin = charPos
    end
    if not WeaponLogic.directionMagnitudeOk(direction.Magnitude) then
        return { success = false, hit = false, killed = false, error = "bad_dir" }
    end

    local dir = direction.Unit
    self._lastShot[player] = now

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local character = player.Character
    params.FilterDescendantsInstances = if character then { character } else {}

    local result = Workspace:Raycast(origin, dir * Constants.USP_MAX_RANGE_STUDS, params)
    local endPos = if result then result.Position else origin + dir * Constants.USP_MAX_RANGE_STUDS
    if not result then
        return miss(endPos)
    end

    local hitPart = result.Instance
    local model = hitPart:FindFirstAncestorOfClass("Model")
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and model ~= character then
        local zone = WeaponLogic.zoneFromPart(hitPart.Name)
        local damage = WeaponLogic.damageForZone(zone)
        local hpAfter = WeaponLogic.applyDamage(humanoid.Health, damage)
        humanoid.Health = hpAfter
        local killed = WeaponLogic.isLethal(hpAfter)
        local victim = Players:GetPlayerFromCharacter(model)
        if victim then
            self._deps.tookDamage(victim, {
                damage = damage,
                headshot = zone == "head",
                fromPos = origin,
            })
        end
        return {
            success = true,
            hit = true,
            killed = killed,
            damage = damage,
            hitPos = result.Position,
            headshot = zone == "head",
            traceEnd = endPos,
        }
    end

    -- The carved cells themselves are the pieces that fly out. Collapse of whatever
    -- is left standing is a separate pass and only runs once that piece no longer
    -- touches the floor.
    local damageService = ServiceLoader:Get("VoxelDamageService") :: VoxelDamage?
    if damageService then
        local into = result.Position - result.Normal * 0.45
        damageService:Carve(into, Constants.BULLET_CARVE_RADIUS, player, 1, true, -result.Normal)
    end

    return {
        success = true,
        hit = false,
        killed = false,
        hitPos = result.Position,
        traceEnd = endPos,
    }
end

return WeaponFireManager
