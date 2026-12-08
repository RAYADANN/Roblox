--!strict
local NestLogic = require("../src/shared/util/NestLogic")

return {
    ["makeId / parseId round-trip with lane"] = function(expect)
        local id = NestLogic.makeId(3, 2, 4)
        expect(id).toEqual("4_3_2")
        local ref = NestLogic.parseId(id)
        expect(ref).toBeTruthy()
        assert(ref)
        expect(ref.laneIndex).toEqual(4)
        expect(ref.zoneIndex).toEqual(3)
        expect(ref.slot).toEqual(2)
        expect(ref.nestId).toEqual("4_3_2")
    end,

    ["makeId defaults lane 1"] = function(expect)
        expect(NestLogic.makeId(2, 1)).toEqual("1_2_1")
    end,

    ["parseId accepts legacy zone_slot as lane 1"] = function(expect)
        local ref = NestLogic.parseId("3_2")
        expect(ref).toBeTruthy()
        assert(ref)
        expect(ref.laneIndex).toEqual(1)
        expect(ref.zoneIndex).toEqual(3)
        expect(ref.slot).toEqual(2)
    end,

    ["parseId rejects junk"] = function(expect)
        expect(NestLogic.parseId("")).toEqual(nil)
        expect(NestLogic.parseId("zone1")).toEqual(nil)
        expect(NestLogic.parseId("1-2")).toEqual(nil)
    end,

    ["eggName prefixes nest id"] = function(expect)
        expect(NestLogic.eggName("2_1_1")).toEqual("Egg_2_1_1")
    end,

    ["depleted set mark / clear"] = function(expect)
        local depleted: { [string]: boolean } = {}
        expect(NestLogic.isDepleted(depleted, "1_1_1")).toEqual(false)
        NestLogic.markDepleted(depleted, "1_1_1")
        expect(NestLogic.isDepleted(depleted, "1_1_1")).toEqual(true)
        NestLogic.clearDepleted(depleted, "1_1_1")
        expect(NestLogic.isDepleted(depleted, "1_1_1")).toEqual(false)
        NestLogic.markDepleted(depleted, "1_1_1")
        NestLogic.clearAll(depleted)
        expect(NestLogic.isDepleted(depleted, "1_1_1")).toEqual(false)
    end,
}
