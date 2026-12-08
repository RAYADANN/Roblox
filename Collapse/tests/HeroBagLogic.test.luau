--!strict
local HeroBagLogic = require("../src/shared/util/HeroBagLogic")

return {
    ["penHasSpace respects cap"] = function(expect)
        expect(HeroBagLogic.penHasSpace(6, 0)).toEqual(true)
        expect(HeroBagLogic.penHasSpace(7, 0)).toEqual(false)
    end,

    ["removeUid pulls matching row"] = function(expect)
        local bag = {
            {
                uid = "a",
                heroId = "Bob",
                displayName = "Bob",
                rarity = "Common",
                mutation = "Normal",
                incomePerSec = 1,
                zoneIndex = 1,
            },
            {
                uid = "b",
                heroId = "Bob",
                displayName = "Bob",
                rarity = "Common",
                mutation = "Normal",
                incomePerSec = 1,
                zoneIndex = 1,
            },
        }
        local row = HeroBagLogic.removeUid(bag, "a")
        expect(row ~= nil).toEqual(true)
        expect((row :: any).uid).toEqual("a")
        expect(#bag).toEqual(1)
        expect(bag[1].uid).toEqual("b")
    end,

    ["fromContainer round-trip keeps duplicate heroIds"] = function(expect)
        local a = HeroBagLogic.toContainer({
            uid = "u1",
            heroId = "Bobrito Bandito",
            displayName = "Bobrito Bandito",
            rarity = "Uncommon",
            mutation = "Normal",
            incomePerSec = 8,
            zoneIndex = 1,
        })
        local b = HeroBagLogic.toContainer({
            uid = "u2",
            heroId = "Bobrito Bandito",
            displayName = "Bobrito Bandito",
            rarity = "Uncommon",
            mutation = "Normal",
            incomePerSec = 8,
            zoneIndex = 1,
        })
        expect(a.uid).toEqual("u1")
        expect(b.uid).toEqual("u2")
        expect(a.heroId).toEqual(b.heroId)
    end,
}
