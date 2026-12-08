--!strict
local IndexLogic = require("../src/shared/util/IndexLogic")

return {
    ["zone tabs are 5"] = function(expect)
        expect(#IndexLogic.zoneTabs()).toEqual(5)
        expect(IndexLogic.zoneOrder()[1]).toEqual("forest")
        expect(IndexLogic.zoneOrder()[5]).toEqual("void")
    end,

    ["buildEntries: 8 per zone"] = function(expect)
        local entries = IndexLogic.buildEntries(nil)
        expect(#entries).toEqual(40)
        local frost = 0
        for _, e in entries do
            if e.zoneId == "frost" then
                frost += 1
            end
        end
        expect(frost).toEqual(8)
    end,

    ["found keys unlock heroes"] = function(expect)
        local entries = IndexLogic.buildEntries({ "Meowl" })
        local meowl = nil
        for _, e in entries do
            if e.heroId == "Meowl" then
                meowl = e
                break
            end
        end
        expect(meowl ~= nil).toEqual(true)
        expect(meowl.unlocked).toEqual(true)
        expect(meowl.zoneId).toEqual("frost")
        expect(meowl.rarity).toEqual("Rare")
    end,

    ["legacy mutation keys still unlock"] = function(expect)
        local entries = IndexLogic.buildEntries({ "Meowl:golden" })
        local unlocked = false
        for _, e in entries do
            if e.heroId == "Meowl" then
                unlocked = e.unlocked
                break
            end
        end
        expect(unlocked).toEqual(true)
    end,

    ["addFound unlocks base hero once"] = function(expect)
        local found: { string } = {}
        expect(IndexLogic.addFound(found, "Meowl")).toEqual(true)
        expect(IndexLogic.addFound(found, "Meowl")).toEqual(false)
        expect(#found).toEqual(1)
        local entries = IndexLogic.buildEntries(found)
        local unlocked = false
        for _, e in entries do
            if e.heroId == "Meowl" then
                unlocked = e.unlocked
                break
            end
        end
        expect(unlocked).toEqual(true)
    end,

    ["zone entries sorted by rarity"] = function(expect)
        local entries = IndexLogic.buildEntries(nil)
        local void: { string } = {}
        for _, e in entries do
            if e.zoneId == "void" then
                table.insert(void, e.rarity)
            end
        end
        expect(#void).toEqual(8)
        expect(void[1]).toEqual("Rare")
        expect(void[#void]).toEqual("Prismatic")
        local infernoLast = nil
        for _, e in entries do
            if e.zoneId == "inferno" then
                infernoLast = e.rarity
            end
        end
        expect(infernoLast).toEqual("Secret")
    end,
}
