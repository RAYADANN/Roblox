--!strict
local EggPlaceLogic = require("../src/shared/util/EggPlaceLogic")

local function flatBox(sizeX: number, sizeY: number, sizeZ: number): EggPlaceLogic.BoxPose
    return {
        cx = 0,
        cy = 0,
        cz = 0,
        rightX = 1,
        rightY = 0,
        rightZ = 0,
        upX = 0,
        upY = 1,
        upZ = 0,
        backX = 0,
        backY = 0,
        backZ = 1,
        sizeX = sizeX,
        sizeY = sizeY,
        sizeZ = sizeZ,
    }
end

return {
    ["clampToTopFace: clamps to top"] = function(expect)
        local box = flatBox(10, 2, 10)
        local x, y, z = EggPlaceLogic.clampToTopFace(box, 100, 5, 0, 1)
        expect(x == nil).toBeTruthy()

        local sx, sy, sz = EggPlaceLogic.clampToTopFace(box, 3, 2, -2, 1)
        expect(sx).toBeCloseTo(3, 1e-5)
        expect(sy).toBeCloseTo(1, 1e-5)
        expect(sz).toBeCloseTo(-2, 1e-5)
    end,

    ["eggSeatPosition: lifts by half height"] = function(expect)
        local x, y, z = EggPlaceLogic.eggSeatPosition(0, 1, 0, 0, 1, 0, 4)
        expect(x).toEqual(0)
        expect(y).toEqual(3)
        expect(z).toEqual(0)
    end,

    ["growScale: endpoints"] = function(expect)
        expect(EggPlaceLogic.growScale(0, 10, 1, 2)).toEqual(1)
        expect(EggPlaceLogic.growScale(10, 10, 1, 2)).toEqual(2)
        expect(EggPlaceLogic.isFullyGrown(10, 10)).toBeTruthy()
        expect(EggPlaceLogic.isFullyGrown(9, 10)).toBeFalsy()
    end,

    ["withinDistance"] = function(expect)
        expect(EggPlaceLogic.withinDistance(0, 0, 0, 3, 0, 0, 3)).toBeTruthy()
        expect(EggPlaceLogic.withinDistance(0, 0, 0, 3.1, 0, 0, 3)).toBeFalsy()
    end,

    ["billboardPriceText: timer and ready"] = function(expect)
        expect(EggPlaceLogic.billboardPriceText(12, false)).toEqual("12s")
        expect(EggPlaceLogic.billboardPriceText(65, false)).toEqual("1:05")
        expect(EggPlaceLogic.billboardPriceText(0, false)).toEqual("Ready")
        expect(EggPlaceLogic.billboardPriceText(5, true)).toEqual("Ready")
    end,
}
