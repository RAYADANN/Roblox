--!strict
local EconomyLogic = require("../src/shared/util/EconomyLogic")

return {
    ["training cost doubles"] = function(expect)
        expect(EconomyLogic.trainCost(0)).toEqual(30)
        expect(EconomyLogic.trainCost(1)).toEqual(60)
        expect(EconomyLogic.trainCost(4)).toEqual(480)
    end,
    ["pedestal cost starts at 150 after the free six"] = function(expect)
        expect(EconomyLogic.pedestalCost(6)).toEqual(150)
        expect(EconomyLogic.pedestalCost(7)).toEqual(300)
        expect(EconomyLogic.pedestalCost(20)).toBe(nil)
    end,
    ["income is 2% of power per second"] = function(expect)
        local f = { uid = 1, fighterId = "kenta", floor = 1, mutation = "normal" } :: any
        expect(EconomyLogic.incomePerSec({ f, f })).toBeCloseTo(18 * 0.02 * 2)
        expect(EconomyLogic.releaseCoins(f)).toBeCloseTo(18 * 0.02 * 30)
    end,
    ["farm and first clear coins"] = function(expect)
        expect(EconomyLogic.farmCoins(1)).toBeCloseTo(18 * 0.1 * 3)
        expect(EconomyLogic.firstClearCoins(1)).toBeCloseTo(18 * 0.1 * 3 * 3)
    end,
}
