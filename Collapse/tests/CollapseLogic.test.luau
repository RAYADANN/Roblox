--!strict
local CollapseLogic = require("../src/shared/util/CollapseLogic")

return {
    ["cascadeZoneIndices: from 3"] = function(expect)
        local order = CollapseLogic.cascadeZoneIndices(3)
        expect(#order).toEqual(3)
        expect(order[1]).toEqual(3)
        expect(order[2]).toEqual(2)
        expect(order[3]).toEqual(1)
    end,

    ["cascadeZoneIndices: from 1"] = function(expect)
        local order = CollapseLogic.cascadeZoneIndices(1)
        expect(#order).toEqual(1)
        expect(order[1]).toEqual(1)
    end,

    ["frontSpeed: scales and clamps"] = function(expect)
        expect(CollapseLogic.frontSpeed(10, 1)).toEqual(10)
        expect(CollapseLogic.frontSpeed(10, 2)).toEqual(20)
        expect(CollapseLogic.frontSpeed(10, 0)).toBeCloseTo(0.5, 1e-6)
    end,

    ["buildRestoreSchedule: random shuffle with stagger"] = function(expect)
        local pieces = {
            { zoneIndex = 1, x = 0, y = 1, z = 0 },
            { zoneIndex = 1, x = 1, y = 1, z = 0 },
            { zoneIndex = 2, x = 2, y = 1, z = 0 },
        }
        local seq = { 0.9, 0.1, 0.5 }
        local i = 0
        local delays, maxDelay = CollapseLogic.buildRestoreSchedule(pieces, 0.1, function()
            i += 1
            return seq[((i - 1) % #seq) + 1]
        end)
        local seen: { [number]: boolean } = {}
        for _, d in delays do
            seen[d] = true
        end
        expect(seen[0]).toBeTruthy()
        expect(seen[0.1]).toBeTruthy()
        expect(seen[0.2]).toBeTruthy()
        expect(maxDelay).toBeCloseTo(0.2, 1e-6)
    end,
}
