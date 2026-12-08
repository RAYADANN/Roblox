--!strict
-- Pure egg placement / grow helpers. No Studio services.

local EggPlaceLogic = {}

export type BoxPose = {
    cx: number,
    cy: number,
    cz: number,
    rightX: number,
    rightY: number,
    rightZ: number,
    upX: number,
    upY: number,
    upZ: number,
    -- Local +Z axis (Roblox CFrame back = -LookVector)
    backX: number,
    backY: number,
    backZ: number,
    sizeX: number,
    sizeY: number,
    sizeZ: number,
}

--[[
	Project a world hit onto the top face of an oriented box and clamp to bounds.
	Returns world x,y,z of the contact point on the top surface, or nil if too far.
]]
function EggPlaceLogic.clampToTopFace(
    box: BoxPose,
    hitX: number,
    hitY: number,
    hitZ: number,
    slack: number
): (number?, number?, number?)
    local dx = hitX - box.cx
    local dy = hitY - box.cy
    local dz = hitZ - box.cz

    local localX = dx * box.rightX + dy * box.rightY + dz * box.rightZ
    local localY = dx * box.upX + dy * box.upY + dz * box.upZ
    local localZ = dx * box.backX + dy * box.backY + dz * box.backZ

    local halfX = box.sizeX * 0.5
    local halfY = box.sizeY * 0.5
    local halfZ = box.sizeZ * 0.5
    local pad = math.max(slack, 0)

    if math.abs(localX) > halfX + pad then
        return nil, nil, nil
    end
    if math.abs(localZ) > halfZ + pad then
        return nil, nil, nil
    end
    if math.abs(localY) > halfY + pad + 4 then
        return nil, nil, nil
    end

    local clampedX = math.clamp(localX, -halfX, halfX)
    local clampedZ = math.clamp(localZ, -halfZ, halfZ)
    local topY = halfY

    local wx = box.cx + box.rightX * clampedX + box.upX * topY + box.backX * clampedZ
    local wy = box.cy + box.rightY * clampedX + box.upY * topY + box.backY * clampedZ
    local wz = box.cz + box.rightZ * clampedX + box.upZ * topY + box.backZ * clampedZ
    return wx, wy, wz
end

function EggPlaceLogic.eggSeatPosition(
    surfaceX: number,
    surfaceY: number,
    surfaceZ: number,
    upX: number,
    upY: number,
    upZ: number,
    eggHeight: number
): (number, number, number)
    local half = eggHeight * 0.5
    return surfaceX + upX * half, surfaceY + upY * half, surfaceZ + upZ * half
end

function EggPlaceLogic.withinDistance(
    ax: number,
    ay: number,
    az: number,
    bx: number,
    by: number,
    bz: number,
    maxDistance: number
): boolean
    local dx = ax - bx
    local dy = ay - by
    local dz = az - bz
    return dx * dx + dy * dy + dz * dz <= maxDistance * maxDistance
end

function EggPlaceLogic.growScale(
    elapsed: number,
    duration: number,
    startScale: number,
    endScale: number
): number
    if duration <= 0 then
        return endScale
    end
    local alpha = math.clamp(elapsed / duration, 0, 1)
    alpha = alpha * alpha * (3 - 2 * alpha)
    return startScale + (endScale - startScale) * alpha
end

function EggPlaceLogic.isFullyGrown(elapsed: number, duration: number): boolean
    return elapsed >= duration
end

--- Billboard timer: "12s" or "1:05".
function EggPlaceLogic.formatRemaining(sec: number): string
    local s = math.max(0, math.ceil(sec - 1e-9))
    if s >= 60 then
        local m = math.floor(s / 60)
        local r = s % 60
        return string.format("%d:%02d", m, r)
    end
    return `{s}s`
end

function EggPlaceLogic.billboardPriceText(remainingSec: number, grown: boolean): string
    if grown or remainingSec <= 0 then
        return "Ready"
    end
    return EggPlaceLogic.formatRemaining(remainingSec)
end

return EggPlaceLogic
