--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Амбиентная анимация ориентиров: детерминированность и границы (contracts: теги Anim*).
local AmbientMath = require("../src/shared/logic/AmbientMath")

return {
    ["swing stays within offset ± amplitude, period repeats"] = function(expect)
        for i = 0, 40 do
            local t = i * 0.37
            local a = math.deg(AmbientMath.swingAngle(t, 20, 3.6, 1.1, -5))
            expect(a >= -25.0001 and a <= 15.0001).toBeTruthy()
            local b = math.deg(AmbientMath.swingAngle(t + 3.6, 20, 3.6, 1.1, -5))
            expect(a).toBeCloseTo(b, 1e-6)
        end
    end,
    ["spin angle wraps to [0, 2pi) on huge server time"] = function(expect)
        local a = AmbientMath.spinAngle(1.8e9 + 0.5, 12)
        expect(a >= 0 and a < 2 * math.pi).toBeTruthy()
        expect(AmbientMath.spinAngle(30, 12)).toBeCloseTo(0, 1e-9) -- 360° ровно
    end,
    ["pulse never shrinks below base size"] = function(expect)
        for i = 0, 50 do
            local f = AmbientMath.pulseFactor(i * 0.13, 0.08, 1.6, 0)
            expect(f >= 1 and f <= 1.0800001).toBeTruthy()
        end
        expect(AmbientMath.pulseFactor(1, -1, 1, 0)).toEqual(1)
    end,
    ["zero period disables motion, phase is deterministic"] = function(expect)
        expect(AmbientMath.bobOffset(5, 3, 0, 0)).toEqual(0)
        local p1 = AmbientMath.phaseFromPosition(3, -444.86, -2579.34)
        local p2 = AmbientMath.phaseFromPosition(3, -444.86, -2579.34)
        expect(p1).toEqual(p2)
        expect(p1 >= 0 and p1 < 2 * math.pi).toBeTruthy()
    end,
}
