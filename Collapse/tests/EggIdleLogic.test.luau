--!strict
local EggIdleLogic = require("../src/shared/util/EggIdleLogic")

return {
    ["nextDelay stays in range"] = function(expect)
        local d = EggIdleLogic.nextDelay(2, 5, function()
            return 0
        end)
        expect(d).toEqual(2)
        d = EggIdleLogic.nextDelay(2, 5, function()
            return 1
        end)
        expect(d).toEqual(5)
        d = EggIdleLogic.nextDelay(2, 5, function()
            return 0.5
        end)
        expect(d).toBeCloseTo(3.5, 1e-6)
    end,

    ["envelope peaks mid-hop"] = function(expect)
        expect(EggIdleLogic.envelope(0)).toBeCloseTo(0, 1e-6)
        expect(EggIdleLogic.envelope(1)).toBeCloseTo(0, 1e-6)
        expect(EggIdleLogic.envelope(0.5)).toBeCloseTo(1, 1e-6)
    end,

    ["sampleHop lifts and leans"] = function(expect)
        local mid = EggIdleLogic.sampleHop(0.5, 0.4, 0.2, 0)
        expect(mid.y).toBeCloseTo(0.4, 1e-6)
        expect(mid.tiltX).toBeCloseTo(0.2, 1e-6)
        expect(mid.tiltZ).toBeCloseTo(0, 1e-6)
        local done = EggIdleLogic.sampleHop(1, 0.4, 0.2, 0)
        expect(done.y).toBeCloseTo(0, 1e-6)
    end,
}
