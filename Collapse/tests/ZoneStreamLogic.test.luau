--!strict

local ZoneStreamLogic = require("@shared/util/ZoneStreamLogic")

return {
    ["center is midpoint"] = function(expect)
        local p = ZoneStreamLogic.center(0, 10, -4, 6, 3)
        expect(p.x).toEqual(5)
        expect(p.z).toEqual(1)
        expect(p.y).toEqual(3)
    end,

    ["samplePoints along long X"] = function(expect)
        local pts = ZoneStreamLogic.samplePoints(0, 180, 0, 10, 1, 90)
        expect(#pts >= 3).toBeTruthy()
        expect(pts[1].x).toEqual(0)
        expect(pts[#pts].x).toEqual(180)
    end,

    ["expandAabb grows"] = function(expect)
        local minX, minY, minZ, maxX, maxY, maxZ =
            ZoneStreamLogic.expandAabb(nil, nil, nil, nil, nil, nil, 0, 0, 0, 2, 1, 3)
        expect(minX).toEqual(-2)
        expect(maxZ).toEqual(3)
        minX, minY, minZ, maxX, maxY, maxZ =
            ZoneStreamLogic.expandAabb(minX, minY, minZ, maxX, maxY, maxZ, 10, 0, 0, 1, 1, 1)
        expect(maxX).toEqual(11)
    end,
}
