--!strict
local PenUpgradeDatabase = require("../src/shared/data/PenUpgradeDatabase")
local PenUpgradeLogic = require("../src/shared/util/PenUpgradeLogic")

return {
    ["start at 7 active"] = function(expect)
        expect(PenUpgradeLogic.activeSlots(0)).toEqual(7)
        expect(PenUpgradeDatabase.baseActiveSlots()).toEqual(7)
    end,

    ["soft launch caps at 15"] = function(expect)
        expect(PenUpgradeLogic.activeSlots(8)).toEqual(15)
        expect(PenUpgradeLogic.canBuy(8, 1e18, true)).toEqual(false)
        expect(PenUpgradeLogic.canBuy(7, 1e18, true)).toEqual(true)
    end,

    ["cost ladder"] = function(expect)
        expect(PenUpgradeLogic.costToNext(0)).toEqual(1_000)
        expect(PenUpgradeLogic.costToNext(1)).toEqual(1_000_000)
        expect(PenUpgradeLogic.canBuy(0, 999, false)).toEqual(false)
        expect(PenUpgradeLogic.canBuy(0, 1_000, false)).toEqual(true)
    end,
}
