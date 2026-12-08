--!strict
-- Pure: training, pedestals, dojo income, floor coin rewards (GDD 5.4, 6.4, 6.5).

local BalanceConfig, PowerLogic
if script and script.Parent then
    BalanceConfig = require(script.Parent.Parent.data.BalanceConfig)
    PowerLogic = require(script.Parent.PowerLogic)
else
    BalanceConfig = require("../data/BalanceConfig")
    PowerLogic = require("./PowerLogic")
end

type OwnedFighter = PowerLogic.OwnedFighter

local EconomyLogic = {}

--- Price of the next training level when the player is at `level`.
function EconomyLogic.trainCost(level: number): number
    return BalanceConfig.TRAIN_COST_BASE * BalanceConfig.TRAIN_COST_GROWTH ^ level
end

--- Price of the next pedestal; `count` is how many the player owns now.
function EconomyLogic.pedestalCost(count: number): number?
    if count >= BalanceConfig.PEDESTALS_MAX then
        return nil
    end
    local bought = math.max(count - BalanceConfig.PEDESTALS_START, 0)
    return BalanceConfig.PEDESTAL_COST_BASE * BalanceConfig.PEDESTAL_COST_GROWTH ^ bought
end

function EconomyLogic.fighterIncome(f: OwnedFighter): number
    return PowerLogic.ownedPower(f) * BalanceConfig.INCOME_PER_POWER
end

function EconomyLogic.incomePerSec(onPedestals: { OwnedFighter }): number
    local sum = 0
    for _, f in onPedestals do
        sum += EconomyLogic.fighterIncome(f)
    end
    return sum
end

function EconomyLogic.farmCoins(floor: number): number
    local common = BalanceConfig.FIGHTER_BASE_POWER
        * BalanceConfig.FIGHTER_GROWTH ^ (floor - 1)
        * BalanceConfig.RARITY_MULT.common
        * BalanceConfig.POWER_SCALE
    return common * BalanceConfig.FARM_COIN_FRACTION * BalanceConfig.FARM_COIN_MULT
end

function EconomyLogic.firstClearCoins(floor: number): number
    return EconomyLogic.farmCoins(floor) * BalanceConfig.FIRST_CLEAR_COIN_MULT
end

function EconomyLogic.releaseCoins(f: OwnedFighter): number
    return EconomyLogic.fighterIncome(f) * BalanceConfig.RELEASE_INCOME_SEC
end

return EconomyLogic
