--!strict
-- Pure helpers for treadmill mount / stand pose. No Studio services.

local TreadmillLogic = {}

function TreadmillLogic.isTreadmillName(name: string): boolean
    return string.find(string.lower(name), "treadmill") ~= nil
end

function TreadmillLogic.yawFromLook(lookX: number, lookZ: number): number
    local mag = math.sqrt(lookX * lookX + lookZ * lookZ)
    if mag < 0.05 then
        return 0
    end
    local fx = lookX / mag
    local fz = lookZ / mag
    return math.atan2(-fx, -fz)
end

--[[
	Facing while running: belt look turned 180° (plus optional offset).
]]
function TreadmillLogic.runYaw(lookX: number, lookZ: number, yawOffset: number): number
    return TreadmillLogic.yawFromLook(lookX, lookZ) + yawOffset
end

--[[
	Zone-animal style: pivotY = groundY + bias + (pivotY - feetBottomY).
	feetBottomOffset = pivotY - lowestPointY measured on the character.
]]
function TreadmillLogic.standYFromFeet(
    surfaceTopY: number,
    feetBottomOffset: number,
    bias: number
): number
    return surfaceTopY + bias + feetBottomOffset
end

-- Legacy HipHeight helper (tests / fallback).
function TreadmillLogic.standY(surfaceTopY: number, hipHeight: number, bias: number): number
    return surfaceTopY + hipHeight + bias
end

--[[
	XZ point inside an axis-aligned box (center + half extents), with pad.
]]
function TreadmillLogic.pointInAabbXZ(
    x: number,
    z: number,
    centerX: number,
    centerZ: number,
    halfX: number,
    halfZ: number,
    pad: number
): boolean
    local hx = halfX + pad
    local hz = halfZ + pad
    return x >= centerX - hx and x <= centerX + hx and z >= centerZ - hz and z <= centerZ + hz
end

--[[
	Feet roughly on the belt: Y between surfaceTop and expected stand + maxAbove.
]]
function TreadmillLogic.isStandingHeight(
    rootY: number,
    surfaceTopY: number,
    hipHeight: number,
    maxAbove: number
): boolean
    local expected = surfaceTopY + hipHeight
    return rootY >= surfaceTopY - 1.5 and rootY <= expected + maxAbove
end

return TreadmillLogic
