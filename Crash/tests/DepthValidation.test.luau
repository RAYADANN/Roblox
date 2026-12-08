--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local DepthLogic = require("../src/shared/logic/DepthLogic")
local FlightValidator = require("../src/shared/logic/FlightValidator")

local zones = {
    { index = 1, name = "Свалка", top = 0, bottom = 250 },
    { index = 2, name = "Старая шахта", top = 250, bottom = 550 },
}
local V = Balance.Validation

return {
    ["depth from cliff, never negative"] = function(expect)
        expect(DepthLogic.depth(100, -150)).toBeCloseTo(250)
        expect(DepthLogic.depth(100, 120)).toBeCloseTo(0)
    end,
    ["zone lookup"] = function(expect)
        expect(DepthLogic.zoneAt(10, zones)).toEqual(1)
        expect(DepthLogic.zoneAt(260, zones)).toEqual(2)
        expect(DepthLogic.zoneAt(9999, zones)).toEqual(2)
        expect(DepthLogic.zoneAt(-5, zones)).toEqual(1)
        expect(DepthLogic.zoneAt(10, {})).toEqual(0)
    end,
    ["honest result passes unchanged"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 300, serverDepth = 295, flightTime = 8, maxDepth = 550 },
            V
        )
        expect(d).toBeCloseTo(300)
        expect(#flags).toEqual(0)
    end,
    ["client lies -> server depth"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 540, serverDepth = 120, flightTime = 8, maxDepth = 550 },
            V
        )
        expect(d).toBeCloseTo(120)
        expect(flags[1]).toEqual("mismatch")
    end,
    ["impossible speed -> clamped by time"] = function(expect)
        local d = FlightValidator.validate(
            { clientDepth = 500, serverDepth = nil, flightTime = 0.5, maxDepth = 550 },
            V
        )
        expect(d).toBeCloseTo(0.5 * V.MaxVerticalSpeed + V.DepthMargin)
    end,
    ["below map -> clamped"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 900, serverDepth = 900, flightTime = 30, maxDepth = 550 },
            V
        )
        expect(d).toBeCloseTo(550 + V.DepthMargin)
        expect(flags[1]).toEqual("below_map")
    end,
    ["fell out below map -> paid by max depth inside tunnel"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 900, serverDepth = 900, flightTime = 30, maxDepth = 550 },
            V
        )
        local paid = FlightValidator.outOfMap(d, flags, 312, false)
        expect(paid).toBeCloseTo(312)
        expect(flags[#flags]).toEqual("out_of_map")
        -- платим по зоне наибольшей глубины внутри (зона 2), не по дну разрешённой зоны
        expect(DepthLogic.zoneAt(paid, zones)).toEqual(2)
    end,
    ["fell out sideways (ended outside, no below_map) -> max inside depth"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 120, serverDepth = 120, flightTime = 10, maxDepth = 550 },
            V
        )
        expect(#flags).toEqual(0)
        -- тело ушло за стену высоко над тоннелем (глубина 120) — платим по максимуму внутри (180)
        local paid = FlightValidator.outOfMap(d, flags, 180, true)
        expect(paid).toBeCloseTo(180)
        expect(DepthLogic.zoneAt(paid, zones)).toEqual(1)
    end,
    ["inside tunnel -> unchanged"] = function(expect)
        local flags = {}
        expect(FlightValidator.outOfMap(300, flags, 290, false)).toBeCloseTo(300)
        expect(#flags).toEqual(0)
    end,
    ["fell out, no samples -> old clamp kept"] = function(expect)
        local d, flags = FlightValidator.validate(
            { clientDepth = 900, serverDepth = 900, flightTime = 30, maxDepth = 550 },
            V
        )
        expect(FlightValidator.outOfMap(d, flags, nil, true)).toBeCloseTo(550 + V.DepthMargin)
    end,
    ["out of map never pays more than the time/bottom cap"] = function(expect)
        local cap = FlightValidator.depthCap(1, 550, V) -- 1 с полёта
        expect(cap).toBeCloseTo(V.MaxVerticalSpeed + V.DepthMargin)
        local paid = FlightValidator.outOfMap(100, { "too_fast" }, 450, true, cap)
        expect(paid).toBeCloseTo(math.min(450, cap))
        expect(FlightValidator.depthCap(100, 550, V)).toBeCloseTo(550 + V.DepthMargin)
    end,
    ["trackMaxInside: monotonic max, outside samples ignored"] = function(expect)
        local m: number? = nil
        m = FlightValidator.trackMaxInside(m, 50, true)
        m = FlightValidator.trackMaxInside(m, 120, true)
        m = FlightValidator.trackMaxInside(m, 90, true) -- подброшен над тоннелем: глубина меньше
        m = FlightValidator.trackMaxInside(m, 200, false)
        m = FlightValidator.trackMaxInside(m, 700, false)
        expect(m).toEqual(120)
    end,
    -- coder-speedbands «For lead» #1: Old Mine, тело на полу ~450 → трамплин подбрасывает его
    -- над тоннелем (глубина 231) → уходит за стену и падает в пустоту. Платим 450, зона Old Mine.
    ["kicker launch over the wall -> paid by max inside depth, not last sample"] = function(expect)
        local m: number? = nil
        local track = {
            { 300, true },
            { 420, true },
            { 452, true },
            { 380, true },
            { 231, true },
            { 260, false },
            { 900, false },
        }
        for _, s in track do
            m = FlightValidator.trackMaxInside(m, s[1], s[2])
        end
        expect(m).toEqual(452)
        local d, flags = FlightValidator.validate(
            { clientDepth = 900, serverDepth = 900, flightTime = 28.9, maxDepth = 1400 },
            V
        )
        local paid =
            FlightValidator.outOfMap(d, flags, m, true, FlightValidator.depthCap(28.9, 1400, V))
        expect(paid).toBeCloseTo(452)
        local realZones = {}
        for _, z in Balance.Zones do
            table.insert(
                realZones,
                { index = z.index, name = z.name, top = z.topDepth, bottom = z.bottomDepth }
            )
        end
        expect(DepthLogic.zoneAt(paid, realZones)).toEqual(3)
    end,
    ["NaN -> server"] = function(expect)
        local d = FlightValidator.validate(
            { clientDepth = 0 / 0, serverDepth = 77, flightTime = 5, maxDepth = nil },
            V
        )
        expect(d).toBeCloseTo(77)
    end,
}
