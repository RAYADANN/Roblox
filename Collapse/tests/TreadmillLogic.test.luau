--!strict
local TreadmillLogic = require("../src/shared/util/TreadmillLogic")

return {
    ["isTreadmillName"] = function(expect)
        expect(TreadmillLogic.isTreadmillName("TreadmillAdmin_Cobalt")).toEqual(true)
        expect(TreadmillLogic.isTreadmillName("Gold treadmill")).toEqual(true)
        expect(TreadmillLogic.isTreadmillName("Zone1")).toEqual(false)
    end,

    ["yawFromLook faces -X"] = function(expect)
        local yaw = TreadmillLogic.yawFromLook(-1, 0)
        expect(yaw).toBeCloseTo(math.rad(90), 1e-5)
    end,

    ["runYaw flips 180"] = function(expect)
        local yaw = TreadmillLogic.runYaw(-1, 0, math.pi)
        expect(yaw).toBeCloseTo(math.rad(90) + math.pi, 1e-5)
    end,

    ["standYFromFeet matches animal ground"] = function(expect)
        expect(TreadmillLogic.standYFromFeet(10, 2, 0.02)).toBeCloseTo(12.02, 1e-6)
    end,

    ["pointInAabbXZ"] = function(expect)
        expect(TreadmillLogic.pointInAabbXZ(0, 0, 0, 0, 2, 3, 0)).toEqual(true)
        expect(TreadmillLogic.pointInAabbXZ(3, 0, 0, 0, 2, 3, 0)).toEqual(false)
        expect(TreadmillLogic.pointInAabbXZ(2.2, 0, 0, 0, 2, 3, 0.5)).toEqual(true)
    end,

    ["standY"] = function(expect)
        expect(TreadmillLogic.standY(10, 2, 0.05)).toBeCloseTo(12.05, 1e-6)
    end,

    ["isStandingHeight"] = function(expect)
        expect(TreadmillLogic.isStandingHeight(12, 10, 2, 2)).toEqual(true)
        expect(TreadmillLogic.isStandingHeight(20, 10, 2, 2)).toEqual(false)
    end,
}
