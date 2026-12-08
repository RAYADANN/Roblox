--!strict
-- Pure brainrot helpers. No Studio services.

local BrainrotLogic = {}

export type HeroEntry = {
    name: string,
    rarity: string,
    hatchWeight: number?,
    baseIncomePerSec: number?,
}

function BrainrotLogic.groupForZone(zoneGroup: { [number]: number }, zoneIndex: number): number?
    local g = zoneGroup[zoneIndex]
    if typeof(g) == "number" then
        return g
    end
    return nil
end

function BrainrotLogic.rosterForZone(
    zoneRoster: { [number]: { HeroEntry } },
    zoneIndex: number
): { HeroEntry }
    local row = zoneRoster[zoneIndex]
    if not row then
        return {}
    end
    return row
end

function BrainrotLogic.activeNames(
    zoneRoster: { [number]: { HeroEntry } },
    zoneIndex: number
): { string }
    local names: { string } = {}
    for _, entry in BrainrotLogic.rosterForZone(zoneRoster, zoneIndex) do
        table.insert(names, entry.name)
    end
    return names
end

function BrainrotLogic.rarityOf(
    zoneRoster: { [number]: { HeroEntry } },
    zoneIndex: number,
    heroName: string
): string?
    for _, entry in BrainrotLogic.rosterForZone(zoneRoster, zoneIndex) do
        if entry.name == heroName then
            return entry.rarity
        end
    end
    return nil
end

function BrainrotLogic.countByRarity(
    zoneRoster: { [number]: { HeroEntry } },
    zoneIndex: number
): { [string]: number }
    local counts: { [string]: number } = {}
    for _, entry in BrainrotLogic.rosterForZone(zoneRoster, zoneIndex) do
        counts[entry.rarity] = (counts[entry.rarity] or 0) + 1
    end
    return counts
end

function BrainrotLogic.pickFromRoster(roster: { HeroEntry }, rng: () -> number): HeroEntry?
    if #roster == 0 then
        return nil
    end
    local idx = math.clamp(math.floor(rng() * #roster) + 1, 1, #roster)
    return roster[idx]
end

function BrainrotLogic.hatchWeightOf(entry: HeroEntry): number
    local w = entry.hatchWeight
    if typeof(w) == "number" and w > 0 then
        return w
    end
    return 1
end

function BrainrotLogic.baseIncomeOf(entry: HeroEntry): number
    local v = entry.baseIncomePerSec
    if typeof(v) == "number" and v > 0 then
        return v
    end
    return 0
end

--- Weighted hatch pick (hatchWeight). Falls back to equal pick if all weights 0.
function BrainrotLogic.pickWeightedFromRoster(roster: { HeroEntry }, rng: () -> number): HeroEntry?
    if #roster == 0 then
        return nil
    end
    local total = 0
    for _, entry in roster do
        total += BrainrotLogic.hatchWeightOf(entry)
    end
    if total <= 0 then
        return BrainrotLogic.pickFromRoster(roster, rng)
    end
    local ticket = math.clamp(rng(), 0, 0.999999) * total
    local acc = 0
    for _, entry in roster do
        acc += BrainrotLogic.hatchWeightOf(entry)
        if ticket < acc then
            return entry
        end
    end
    return roster[#roster]
end

function BrainrotLogic.findHero(
    zoneRoster: { [number]: { HeroEntry } },
    heroName: string
): HeroEntry?
    for _, roster in zoneRoster do
        for _, entry in roster do
            if entry.name == heroName then
                return entry
            end
        end
    end
    return nil
end

function BrainrotLogic.yawToFace(
    baseForwardX: number,
    baseForwardZ: number,
    fromX: number,
    fromZ: number,
    toX: number,
    toZ: number
): number
    local dx = toX - fromX
    local dz = toZ - fromZ
    local mag = math.sqrt(dx * dx + dz * dz)
    if mag < 0.05 then
        return 0
    end
    dx /= mag
    dz /= mag
    return math.atan2(dx, dz) - math.atan2(baseForwardX, baseForwardZ)
end

function BrainrotLogic.blendYaw(current: number, desired: number, alpha: number): number
    local a = math.clamp(alpha, 0, 1)
    local diff = (desired - current + math.pi) % (math.pi * 2) - math.pi
    return current + diff * a
end

function BrainrotLogic.randomInRange(
    minV: number,
    maxV: number,
    pad: number,
    rng: () -> number
): number
    local lo = minV + pad
    local hi = maxV - pad
    if hi < lo then
        return (minV + maxV) * 0.5
    end
    return lo + rng() * (hi - lo)
end

function BrainrotLogic.arriveDistance(
    isFlee: boolean,
    wanderArrive: number,
    fleeArrive: number
): number
    return if isFlee then fleeArrive else wanderArrive
end

export type ZoneRegion = {
    zoneIndex: number,
    minX: number,
    maxX: number,
    minZ: number,
    maxZ: number,
}

--[[
	Smallest containing zone wins if regions overlap.
]]
function BrainrotLogic.zoneContainingPoint(regions: { ZoneRegion }, x: number, z: number): number?
    local best: number? = nil
    local bestArea = math.huge
    for _, r in regions do
        if x >= r.minX and x <= r.maxX and z >= r.minZ and z <= r.maxZ then
            local area = (r.maxX - r.minX) * (r.maxZ - r.minZ)
            if area < bestArea then
                bestArea = area
                best = r.zoneIndex
            end
        end
    end
    return best
end

return BrainrotLogic
