--!strict
local TreadmillBuyLogic = require("@shared/util/TreadmillBuyLogic")

return {
    ["tryBuy advances tier"] = function(expect)
        local result = TreadmillBuyLogic.tryBuy(1, 15_000)
        expect(result.ok).toEqual(true)
        expect(result.treadmillLevel).toEqual(2)
        expect(result.coins).toEqual(0)
    end,

    ["tryBuy rejects cant_afford"] = function(expect)
        local result = TreadmillBuyLogic.tryBuy(1, 0)
        expect(result.ok).toEqual(false)
        expect(result.error).toEqual("cant_afford")
    end,

    ["factorForLevel matches tier"] = function(expect)
        expect(TreadmillBuyLogic.factorForLevel(1)).toEqual(2)
        expect(TreadmillBuyLogic.factorForLevel(2)).toEqual(5)
    end,
}
