--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local ComboTracker = require("../src/shared/logic/ComboTracker")
local ImpactLogic = require("../src/shared/logic/ImpactLogic")

return {
    ["combo continues within window"] = function(expect)
        local c = ComboTracker.new(Balance.Combo)
        c:hit(0, 1)
        c:hit(1, 3)
        expect(c.points).toEqual(4)
        expect(c:mult()).toBeCloseTo(1.4)
    end,
    ["combo breaks after window, best kept"] = function(expect)
        local c = ComboTracker.new(Balance.Combo)
        c:hit(0, 2)
        c:hit(0.5, 2)
        expect(c:update(2)).toBeTruthy()
        expect(c.points).toEqual(0)
        c:hit(3, 1)
        expect(c.points).toEqual(1)
        expect(c.best).toEqual(4)
        expect(c.totalHits).toEqual(3)
    end,
    ["impact classes"] = function(expect)
        local B = Balance.Body
        expect(ImpactLogic.classify(5, B)).toEqual("None")
        expect(ImpactLogic.classify(30, B)).toEqual("Light")
        expect(ImpactLogic.classify(80, B)).toEqual("Heavy")
    end,
    ["bones grow with impact, capped"] = function(expect)
        local B = Balance.Body
        expect(ImpactLogic.bones(30, B)).toEqual(0)
        expect(ImpactLogic.bones(B.HeavyImpactDeltaV, B)).toEqual(1)
        expect(ImpactLogic.bones(B.HeavyImpactDeltaV + B.BoneStep, B)).toEqual(2)
        expect(ImpactLogic.bones(10000, B)).toEqual(B.MaxBonesPerImpact)
    end,
}
