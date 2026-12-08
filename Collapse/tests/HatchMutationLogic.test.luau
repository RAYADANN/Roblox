--!strict
local HatchMutationDatabase = require("../src/shared/data/HatchMutationDatabase")
local HatchMutationLogic = require("../src/shared/util/HatchMutationLogic")

return {
    ["modelName prefixes"] = function(expect)
        local normal = HatchMutationDatabase.Mutations.Normal
        local gold = HatchMutationDatabase.Mutations.Gold
        expect(HatchMutationLogic.modelName("Meowl", normal)).toEqual("Meowl")
        expect(HatchMutationLogic.modelName("Meowl", gold)).toEqual("Gold Meowl")
        expect(
            HatchMutationLogic.modelName(
                "Tralalero Tralala",
                HatchMutationDatabase.Mutations.Rainbow
            )
        ).toEqual("Rainbow Tralalero Tralala")
    end,

    ["roll always Normal when rng=0"] = function(expect)
        local id = HatchMutationLogic.roll(
            HatchMutationDatabase.Mutations,
            HatchMutationDatabase.Order,
            function()
                return 0
            end
        )
        expect(id).toEqual("Normal")
    end,

    ["roll near 1 lands in table"] = function(expect)
        local id = HatchMutationLogic.roll(
            HatchMutationDatabase.Mutations,
            HatchMutationDatabase.Order,
            function()
                return 0.999
            end
        )
        expect(HatchMutationDatabase.Mutations[id] ~= nil).toEqual(true)
    end,

    ["totalWeight positive"] = function(expect)
        expect(HatchMutationLogic.totalWeight(HatchMutationDatabase.Mutations) > 0).toEqual(true)
    end,

    ["incomeMult SAE ladder"] = function(expect)
        expect(HatchMutationLogic.incomeMult("Normal")).toEqual(1)
        expect(HatchMutationLogic.incomeMult("Gold")).toEqual(1.5)
        expect(HatchMutationLogic.incomeMult("Hacker")).toEqual(7)
        expect(HatchMutationLogic.incomePerSec(100, "Gold")).toEqual(150)
        expect(HatchMutationLogic.incomePerSec(100, "Hacker")).toEqual(700)
    end,

    ["incomeMutationIds maps hatch Gold to golden"] = function(expect)
        expect(HatchMutationLogic.incomeMutationIds("Normal")).toEqual(nil)
        local gold = HatchMutationLogic.incomeMutationIds("Gold")
        expect(gold ~= nil and gold[1] == "golden").toEqual(true)
        local rainbow = HatchMutationLogic.incomeMutationIds("Rainbow")
        expect(rainbow ~= nil and rainbow[1] == "prismatic").toEqual(true)
        local diamond = HatchMutationLogic.incomeMutationIds("Diamond")
        expect(diamond ~= nil and diamond[1] == "diamond").toEqual(true)
    end,
}
