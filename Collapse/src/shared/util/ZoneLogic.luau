--!strict
-- Pure zone balance helpers. CollapseSpeed is derived from RecommendedSpeedPower.

local ZoneLogic = {}

export type ZonePowerRow = {
    Name: string?,
    RecommendedSpeedPower: number,
}

export type ZoneBalance = {
    Name: string,
    CollapseSpeed: number,
    RecommendedSpeedPower: number,
}

--[[
	Collapse front tracks recommended power:
	front = walkSpeed(power) * frontToWalkRatio
	CollapseSpeed = front / baseFrontSpeed
	`walkSpeedFromPower` is injected (SpeedLogic.walkSpeedFromPower bind) so this
	module stays Lune-friendly without script.Parent requires.
]]
function ZoneLogic.collapseSpeedFromPower(
    recommendedSpeedPower: number,
    baseFrontSpeed: number,
    frontToWalkRatio: number,
    walkSpeedFromPower: (power: number) -> number
): number
    local walk = walkSpeedFromPower(math.max(recommendedSpeedPower, 0))
    -- Allow >1 so recommended walk can still be slightly behind a hot front.
    local ratio = math.clamp(frontToWalkRatio, 0.05, 2)
    local front = math.max(walk, 0) * ratio
    local base = math.max(baseFrontSpeed, 0.05)
    return math.max(front / base, 0.05)
end

function ZoneLogic.getRecommendedPower(
    zones: { [number]: ZonePowerRow },
    zoneIndex: number,
    defaultRecommendedPower: number
): number
    local row = zones[zoneIndex]
    if row then
        return math.max(row.RecommendedSpeedPower, 0)
    end
    return math.max(defaultRecommendedPower, 0)
end

function ZoneLogic.getName(
    zones: { [number]: ZonePowerRow },
    zoneIndex: number,
    defaultName: string
): string
    local row = zones[zoneIndex]
    if row and typeof(row.Name) == "string" and row.Name ~= "" then
        return row.Name
    end
    return defaultName
end

function ZoneLogic.getBalance(
    zones: { [number]: ZonePowerRow },
    zoneIndex: number,
    defaultRecommendedPower: number,
    defaultName: string,
    baseFrontSpeed: number,
    frontToWalkRatio: number,
    walkSpeedFromPower: (power: number) -> number
): ZoneBalance
    local power = ZoneLogic.getRecommendedPower(zones, zoneIndex, defaultRecommendedPower)
    return {
        Name = ZoneLogic.getName(zones, zoneIndex, defaultName),
        RecommendedSpeedPower = power,
        CollapseSpeed = ZoneLogic.collapseSpeedFromPower(
            power,
            baseFrontSpeed,
            frontToWalkRatio,
            walkSpeedFromPower
        ),
    }
end

-- Soft check only — steal must still be allowed below this.
function ZoneLogic.meetsRecommended(speedPower: number, recommendedSpeedPower: number): boolean
    return math.max(speedPower, 0) + 1e-3 >= math.max(recommendedSpeedPower, 0)
end

function ZoneLogic.frontSpeed(baseFrontSpeed: number, collapseSpeed: number): number
    return math.max(baseFrontSpeed * math.max(collapseSpeed, 0.05), 0.05)
end

return ZoneLogic
