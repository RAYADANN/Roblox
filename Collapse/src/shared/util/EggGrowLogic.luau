--!strict
-- Pure: planted egg grow duration (zone×rarity SAE table + first-plant FTUE).

local EggGrowDatabase
if script and script.Parent then
    EggGrowDatabase = require(script.Parent.Parent.data.EggGrowDatabase)
else
    EggGrowDatabase = require("../data/EggGrowDatabase")
end

local EggGrowLogic = {}

function EggGrowLogic.baseDurationSec(zoneIndex: number, rarity: string): number
    return EggGrowDatabase.durationSec(zoneIndex, rarity)
end

--- Final grow seconds after FTUE + Grow×2 mult (duration /= mult).
function EggGrowLogic.durationSec(
    isFirstPlant: boolean,
    baseSec: number,
    firstSec: number,
    growSpeedMult: number
): number
    if isFirstPlant then
        return math.max(0.05, firstSec)
    end
    local mult = if growSpeedMult > 0 then growSpeedMult else 1
    return math.max(0.05, baseSec / math.max(mult, 0.5))
end

function EggGrowLogic.durationFor(
    isFirstPlant: boolean,
    zoneIndex: number,
    rarity: string,
    firstSec: number,
    growSpeedMult: number
): number
    local base = EggGrowLogic.baseDurationSec(zoneIndex, rarity)
    return EggGrowLogic.durationSec(isFirstPlant, base, firstSec, growSpeedMult)
end

return EggGrowLogic
