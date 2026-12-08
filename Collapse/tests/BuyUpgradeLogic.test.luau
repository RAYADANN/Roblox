--!strict
local BuyUpgradeLogic = require("../src/shared/util/BuyUpgradeLogic")

return {
    ["rejects invalid id"] = function(expect)
        local r = BuyUpgradeLogic.tryBuy(1000, {}, "nope")
        expect(r.ok).toEqual(false)
        expect(r.error).toEqual("invalid")
    end,

    ["rejects unaffordable"] = function(expect)
        local r = BuyUpgradeLogic.tryBuy(0, {}, "cash")
        expect(r.ok).toEqual(false)
        expect(r.error).toEqual("afford")
    end,

    ["buys first cash level"] = function(expect)
        local r = BuyUpgradeLogic.tryBuy(1000, {}, "cash")
        expect(r.ok).toEqual(true)
        expect(r.level).toEqual(1)
        expect(r.coins < 1000).toEqual(true)
    end,
}
