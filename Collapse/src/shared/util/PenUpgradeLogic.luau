--!strict
-- Pure: pen slot upgrades (coins).

local PenUpgradeDatabase
if script and script.Parent then
    PenUpgradeDatabase = require(script.Parent.Parent.data.PenUpgradeDatabase)
else
    PenUpgradeDatabase = require("../data/PenUpgradeDatabase")
end

local PenUpgradeLogic = {}

function PenUpgradeLogic.activeSlots(penLevel: number): number
    local level = math.clamp(math.floor(penLevel), 0, PenUpgradeDatabase.maxLevel())
    local tier = PenUpgradeDatabase.get(level)
    if tier then
        return tier.activeSlots
    end
    return PenUpgradeDatabase.baseActiveSlots()
end

function PenUpgradeLogic.costToNext(penLevel: number): number?
    local level = math.floor(penLevel)
    local nextTier = PenUpgradeDatabase.get(level + 1)
    if not nextTier then
        return nil
    end
    return nextTier.coinCost
end

function PenUpgradeLogic.canBuy(penLevel: number, coins: number, softLaunchOnly: boolean?): boolean
    local nextLevel = math.floor(penLevel) + 1
    if softLaunchOnly == true and nextLevel > PenUpgradeDatabase.SoftLaunchMaxLevel then
        return false
    end
    local cost = PenUpgradeLogic.costToNext(penLevel)
    if cost == nil then
        return false
    end
    return coins >= cost
end

export type BuyResult = {
    ok: boolean,
    error: string?,
    coins: number,
    penLevel: number,
}

function PenUpgradeLogic.tryBuy(
    penLevel: number,
    coins: number,
    softLaunchOnly: boolean?
): BuyResult
    local level = math.max(0, math.floor(penLevel))
    local nextLevel = level + 1
    if softLaunchOnly == true and nextLevel > PenUpgradeDatabase.SoftLaunchMaxLevel then
        return { ok = false, error = "soft_cap", coins = coins, penLevel = level }
    end
    local cost = PenUpgradeLogic.costToNext(level)
    if cost == nil then
        return { ok = false, error = "max", coins = coins, penLevel = level }
    end
    if coins < cost then
        return { ok = false, error = "cant_afford", coins = coins, penLevel = level }
    end
    return {
        ok = true,
        error = nil,
        coins = coins - cost,
        penLevel = nextLevel,
    }
end

return PenUpgradeLogic
