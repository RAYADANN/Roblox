--!strict
local BrainrotDatabase = require("../src/shared/data/BrainrotDatabase")
local BrainrotLogic = require("../src/shared/util/BrainrotLogic")

return {
    ["groupForZone: known zone"] = function(expect)
        expect(BrainrotLogic.groupForZone({ [1] = 3, [5] = 7 }, 5)).toEqual(7)
    end,

    ["zone roster is 8 with expected rarities"] = function(expect)
        expect(#BrainrotLogic.rosterForZone(BrainrotDatabase.ZoneRoster, 1)).toEqual(8)
        expect(#BrainrotLogic.rosterForZone(BrainrotDatabase.ZoneRoster, 5)).toEqual(8)
        local z1 = BrainrotLogic.countByRarity(BrainrotDatabase.ZoneRoster, 1)
        expect(z1.Common).toEqual(2)
        expect(z1.Uncommon).toEqual(1)
        expect(z1.Rare).toEqual(2)
        expect(z1.Epic).toEqual(2)
        expect(z1.Legendary).toEqual(1)
        local z2 = BrainrotLogic.countByRarity(BrainrotDatabase.ZoneRoster, 2)
        expect(z2.Celestial).toEqual(1)
        local z4 = BrainrotLogic.countByRarity(BrainrotDatabase.ZoneRoster, 4)
        expect(z4.Secret).toEqual(1)
        expect(z4.Common == nil).toBeTruthy()
        local z5 = BrainrotLogic.countByRarity(BrainrotDatabase.ZoneRoster, 5)
        expect(z5.Prismatic).toEqual(1)
        expect(z5.Mythic).toEqual(2)
    end,

    ["rarityOf + pickFromRoster"] = function(expect)
        expect(BrainrotLogic.rarityOf(BrainrotDatabase.ZoneRoster, 5, "Tralalero Tralala")).toEqual(
            "Prismatic"
        )
        local entry = BrainrotLogic.pickFromRoster(BrainrotDatabase.ZoneRoster[1], function()
            return 0
        end)
        expect(entry ~= nil).toBeTruthy()
        expect(entry and entry.name).toEqual("Bambini Crostini")
    end,

    ["weighted hatch + base income"] = function(expect)
        local first = BrainrotLogic.pickWeightedFromRoster(
            BrainrotDatabase.ZoneRoster[1],
            function()
                return 0
            end
        )
        expect(first ~= nil and first.name == "Bambini Crostini").toEqual(true)
        local meowl = BrainrotLogic.findHero(BrainrotDatabase.ZoneRoster, "Meowl")
        expect(meowl ~= nil).toEqual(true)
        assert(meowl ~= nil)
        expect(BrainrotLogic.baseIncomeOf(meowl)).toEqual(60)
        expect(BrainrotLogic.hatchWeightOf(meowl)).toEqual(140)
    end,

    ["groupForZone: missing"] = function(expect)
        expect(BrainrotLogic.groupForZone({ [1] = 3 }, 2) == nil).toBeTruthy()
    end,

    ["blendYaw: clamps toward target"] = function(expect)
        local y = BrainrotLogic.blendYaw(0, math.pi / 2, 1)
        expect(y).toBeCloseTo(math.pi / 2, 1e-4)
    end,

    ["arriveDistance: flee vs wander"] = function(expect)
        expect(BrainrotLogic.arriveDistance(true, 2.5, 8)).toEqual(8)
        expect(BrainrotLogic.arriveDistance(false, 2.5, 8)).toEqual(2.5)
    end,

    ["randomInRange: respects pad"] = function(expect)
        local v = BrainrotLogic.randomInRange(0, 10, 2, function()
            return 0
        end)
        expect(v).toEqual(2)
    end,

    ["zoneContainingPoint: picks containing zone"] = function(expect)
        local regions = {
            { zoneIndex = 1, minX = 0, maxX = 10, minZ = -5, maxZ = 5 },
            { zoneIndex = 2, minX = 10, maxX = 20, minZ = -5, maxZ = 5 },
        }
        expect(BrainrotLogic.zoneContainingPoint(regions, 3, 0)).toEqual(1)
        expect(BrainrotLogic.zoneContainingPoint(regions, 15, 0)).toEqual(2)
        expect(BrainrotLogic.zoneContainingPoint(regions, 50, 0) == nil).toBeTruthy()
    end,

    ["zoneContainingPoint: smallest overlap wins"] = function(expect)
        local regions = {
            { zoneIndex = 1, minX = 0, maxX = 100, minZ = -50, maxZ = 50 },
            { zoneIndex = 2, minX = 40, maxX = 60, minZ = -5, maxZ = 5 },
        }
        expect(BrainrotLogic.zoneContainingPoint(regions, 50, 0)).toEqual(2)
    end,
}
