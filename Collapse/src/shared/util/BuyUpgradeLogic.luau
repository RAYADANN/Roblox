--!strict
-- Pure: coin buy of one upgrade level.

local UpgradeLogic
if script and script.Parent then
    UpgradeLogic = require(script.Parent.UpgradeLogic)
else
    UpgradeLogic = require("./UpgradeLogic")
end

export type Result = {
    ok: boolean,
    error: string?,
    coins: number,
    level: number,
}

local BuyUpgradeLogic = {}

function BuyUpgradeLogic.tryBuy(
    coins: number,
    upgrades: { [string]: number },
    upgradeId: string
): Result
    if upgradeId == "treadmill" then
        -- Owned tier lives on PlayerData.treadmillLevel — see EconomyManager.
        return { ok = false, error = "invalid", coins = coins, level = 0 }
    end
    if not UpgradeLogic.isValidId(upgradeId) then
        return { ok = false, error = "invalid", coins = coins, level = 0 }
    end
    local level = math.max(0, math.floor(tonumber(upgrades[upgradeId]) or 0))
    if UpgradeLogic.isMaxLevel(upgradeId, level) then
        return { ok = false, error = "max", coins = coins, level = level }
    end
    local cost = UpgradeLogic.cost(upgradeId, level)
    if typeof(cost) ~= "number" then
        return { ok = false, error = "cost", coins = coins, level = level }
    end
    if not UpgradeLogic.canAfford(coins, cost) then
        return { ok = false, error = "afford", coins = coins, level = level }
    end
    return {
        ok = true,
        error = nil,
        coins = coins - cost,
        level = level + 1,
    }
end

return BuyUpgradeLogic
