--!strict
-- Pure: buy next treadmill tier with coins.

local TreadmillDatabase
if script and script.Parent then
    TreadmillDatabase = require(script.Parent.Parent.data.TreadmillDatabase)
else
    TreadmillDatabase = require("../data/TreadmillDatabase")
end

export type BuyResult = {
    ok: boolean,
    error: string?,
    coins: number,
    treadmillLevel: number,
}

local TreadmillBuyLogic = {}

function TreadmillBuyLogic.clampLevel(level: number): number
    local maxLevel = TreadmillDatabase.tierCount()
    return math.clamp(math.floor(level), 1, maxLevel)
end

function TreadmillBuyLogic.factorForLevel(level: number): number
    local tier = TreadmillDatabase.getByLevel(TreadmillBuyLogic.clampLevel(level))
    if tier then
        return tier.factor
    end
    return 2
end

function TreadmillBuyLogic.tryBuy(treadmillLevel: number, coins: number): BuyResult
    local level = TreadmillBuyLogic.clampLevel(treadmillLevel)
    local maxLevel = TreadmillDatabase.tierCount()
    if level >= maxLevel then
        return { ok = false, error = "max", coins = coins, treadmillLevel = level }
    end
    local nextLevel = level + 1
    local cost = TreadmillDatabase.coinCostForLevel(nextLevel)
    if cost == nil then
        return { ok = false, error = "invalid", coins = coins, treadmillLevel = level }
    end
    if coins < cost then
        return { ok = false, error = "cant_afford", coins = coins, treadmillLevel = level }
    end
    return {
        ok = true,
        error = nil,
        coins = coins - cost,
        treadmillLevel = nextLevel,
    }
end

return TreadmillBuyLogic
