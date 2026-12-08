--!strict
local TreadmillDatabase = require("../src/shared/data/TreadmillDatabase")

return {
    ["15 tiers one per model"] = function(expect)
        expect(TreadmillDatabase.tierCount()).toEqual(15)
        local prev = 0
        local names: { [string]: boolean } = {}
        for i = 1, TreadmillDatabase.tierCount() do
            local tier = TreadmillDatabase.getByLevel(i)
            expect(tier ~= nil).toEqual(true)
            assert(tier ~= nil)
            expect(tier.level).toEqual(i)
            expect(tier.factor > prev).toEqual(true)
            expect(names[tier.modelName] == nil).toEqual(true)
            names[tier.modelName] = true
            prev = tier.factor
        end
    end,

    ["resolveForModelName exact SAE factors"] = function(expect)
        local cherry = TreadmillDatabase.resolveForModelName("TreadmillExample_Cherry")
        local magenta = TreadmillDatabase.resolveForModelName("TreadmillAdmin_Magenta")
        expect(cherry ~= nil).toEqual(true)
        expect(magenta ~= nil).toEqual(true)
        assert(cherry ~= nil and magenta ~= nil)
        expect(cherry.level).toEqual(1)
        expect(cherry.factor).toEqual(2)
        expect(cherry.coinCost).toEqual(0)
        expect(magenta.level).toEqual(15)
        expect(magenta.factor).toEqual(20_000)
        expect(TreadmillDatabase.resolveForModelName("TreadmillUnknown") == nil).toEqual(true)
    end,

    ["getByModelName + coin/robux costs"] = function(expect)
        local mint = TreadmillDatabase.getByModelName("TreadmillCandy_Mint")
        expect(mint ~= nil).toEqual(true)
        assert(mint ~= nil)
        expect(mint.level).toEqual(12)
        expect(mint.factor).toEqual(5_000)
        expect(TreadmillDatabase.coinCostForLevel(2)).toEqual(15_000)
        expect(TreadmillDatabase.robuxSkipForLevel(2)).toEqual(9)
        expect(TreadmillDatabase.coinCostForLevel(1) == nil).toEqual(true)
    end,
}
