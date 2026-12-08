--!strict
local SpeedLogic = require("../src/shared/util/SpeedLogic")

return {
    ["parseTrainingFactor basic"] = function(expect)
        expect(SpeedLogic.parseTrainingFactor("x2 SPEED", 1, 2000)).toEqual(2)
        expect(SpeedLogic.parseTrainingFactor("x25 SPEED", 1, 2000)).toEqual(25)
        expect(SpeedLogic.parseTrainingFactor("3x SPEED", 1, 2000)).toEqual(3)
        expect(SpeedLogic.parseTrainingFactor("+2/step", 1, 2000)).toEqual(2)
        expect(SpeedLogic.parseTrainingFactor("+25/step", 1, 2000)).toEqual(25)
    end,

    ["parseTrainingFactor remaps 100M into band"] = function(expect)
        local f = SpeedLogic.parseTrainingFactor("x100M SPEED", 1, 2000)
        expect(f).toEqual(1000)
        expect(f <= 2000).toEqual(true)
    end,

    ["powerGainForTick"] = function(expect)
        expect(SpeedLogic.powerGainForTick(2, 1)).toEqual(2)
        expect(SpeedLogic.powerGainForTick(25, 1)).toEqual(25)
    end,

    ["visualGainPerStep splits tick across steps"] = function(expect)
        -- Same cadence as grant → popup shows full tick gain.
        expect(SpeedLogic.visualGainPerStep(25, 1, 0.1, 0.1)).toEqual(25)
        -- Legacy 1s grant / 0.1s popup split still works.
        expect(SpeedLogic.visualGainPerStep(25, 1, 1, 0.1)).toEqual(2.5)
        expect(SpeedLogic.visualGainPerStep(2, 1, 1, 0.1)).toEqual(0.2)
    end,

    ["formatGainAmount keeps tenths under 10"] = function(expect)
        expect(SpeedLogic.formatGainAmount(2.5)).toEqual("2.5")
        expect(SpeedLogic.formatGainAmount(0.2)).toEqual("0.2")
        expect(SpeedLogic.formatGainAmount(25)).toEqual("25")
        expect(SpeedLogic.formatStepLabel(25)).toEqual("+25/step")
        expect(SpeedLogic.formatStepLabel(2.5)).toEqual("+2.5/step")
    end,

    ["walkSpeedFromPower curve"] = function(expect)
        local minS, maxS, half = 16, 80, 8000
        local at0 = SpeedLogic.walkSpeedFromPower(0, minS, maxS, half)
        local atHalf = SpeedLogic.walkSpeedFromPower(half, minS, maxS, half)
        local atHuge = SpeedLogic.walkSpeedFromPower(1e9, minS, maxS, half)
        expect(at0).toBeCloseTo(16, 1e-6)
        -- 1 - e^-1 ≈ 0.632 → 16 + 64*0.632 ≈ 56.45
        expect(atHalf).toBeCloseTo(16 + 64 * (1 - math.exp(-1)), 1e-3)
        expect(atHuge).toBeCloseTo(80, 0.1)
        expect(atHalf > at0).toEqual(true)
        expect(atHuge > atHalf).toEqual(true)
    end,

    ["addPower"] = function(expect)
        expect(SpeedLogic.addPower(10, 5)).toEqual(15)
        expect(SpeedLogic.addPower(-1, 3)).toEqual(3)
    end,

    ["runAnimSpeed matches WalkSpeed ratio"] = function(expect)
        expect(SpeedLogic.runAnimSpeed(16, 16)).toEqual(1)
        expect(SpeedLogic.runAnimSpeed(32, 16)).toEqual(2)
        expect(SpeedLogic.runAnimSpeed(80, 16)).toEqual(5)
        expect(SpeedLogic.runAnimSpeed(0, 16)).toEqual(0.5)
    end,
}
