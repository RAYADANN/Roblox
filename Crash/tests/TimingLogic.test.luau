--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local TimingLogic = require("../src/shared/logic/TimingLogic")

local T = Balance.Timing

return {
    ["zones"] = function(expect)
        expect(TimingLogic.evaluate(0.75, T)).toEqual("Perfect")
        expect(TimingLogic.evaluate(0.6, T)).toEqual("Good")
        expect(TimingLogic.evaluate(0.85, T)).toEqual("Good")
        expect(TimingLogic.evaluate(0.2, T)).toEqual("Miss")
        expect(TimingLogic.evaluate(0.99, T)).toEqual("Miss")
        expect(TimingLogic.evaluate(nil, T)).toEqual("Miss")
    end,
    ["bonuses"] = function(expect)
        expect(TimingLogic.bonus("Perfect", T)).toBeCloseTo(0.15)
        expect(TimingLogic.bonus("Good", T)).toBeCloseTo(0.05)
        expect(TimingLogic.bonus("Miss", T)).toBeCloseTo(0)
    end,
    ["reconcile accepts close client pos"] = function(expect)
        expect(TimingLogic.reconcile(0.75, 0.7, 0.12)).toBeCloseTo(0.75)
    end,
    ["reconcile overrides far client pos (cheat)"] = function(expect)
        expect(TimingLogic.reconcile(0.75, 0.2, 0.12)).toBeCloseTo(0.2)
    end,
    ["reconcile rejects garbage and too-early"] = function(expect)
        expect(TimingLogic.reconcile(0 / 0, 0.4, 0.12)).toBeCloseTo(0.4)
        expect(TimingLogic.reconcile(5, 0.4, 0.12)).toBeCloseTo(0.4)
        expect(TimingLogic.reconcile(0.75, nil, 0.12)).toEqual(nil)
    end,
}
