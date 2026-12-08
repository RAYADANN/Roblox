--!strict
-- Pure helpers: sample stream foci along a zone AABB (XZ).

export type Point = { x: number, y: number, z: number }

local ZoneStreamLogic = {}

--- Default spacing between RequestStreamAroundAsync foci (studs).
ZoneStreamLogic.DEFAULT_SPACING = 90

function ZoneStreamLogic.center(
    minX: number,
    maxX: number,
    minZ: number,
    maxZ: number,
    y: number
): Point
    return {
        x = (minX + maxX) * 0.5,
        y = y,
        z = (minZ + maxZ) * 0.5,
    }
end

--- Sample points along the longer axis so long tunnels are covered.
function ZoneStreamLogic.samplePoints(
    minX: number,
    maxX: number,
    minZ: number,
    maxZ: number,
    y: number,
    spacing: number?
): { Point }
    local gap = if typeof(spacing) == "number" and spacing > 0
        then spacing
        else ZoneStreamLogic.DEFAULT_SPACING
    local spanX = math.max(maxX - minX, 0)
    local spanZ = math.max(maxZ - minZ, 0)
    local out: { Point } = {}

    if spanX >= spanZ then
        local steps = math.max(1, math.ceil(spanX / gap))
        local z = (minZ + maxZ) * 0.5
        for i = 0, steps do
            local t = if steps == 0 then 0.5 else i / steps
            table.insert(out, {
                x = minX + spanX * t,
                y = y,
                z = z,
            })
        end
    else
        local steps = math.max(1, math.ceil(spanZ / gap))
        local x = (minX + maxX) * 0.5
        for i = 0, steps do
            local t = if steps == 0 then 0.5 else i / steps
            table.insert(out, {
                x = x,
                y = y,
                z = minZ + spanZ * t,
            })
        end
    end

    return out
end

function ZoneStreamLogic.expandAabb(
    minX: number?,
    minY: number?,
    minZ: number?,
    maxX: number?,
    maxY: number?,
    maxZ: number?,
    px: number,
    py: number,
    pz: number,
    hx: number,
    hy: number,
    hz: number
): (number, number, number, number, number, number)
    local x0 = px - hx
    local x1 = px + hx
    local y0 = py - hy
    local y1 = py + hy
    local z0 = pz - hz
    local z1 = pz + hz
    if minX == nil then
        return x0, y0, z0, x1, y1, z1
    end
    return math.min(minX :: number, x0),
        math.min(minY :: number, y0),
        math.min(minZ :: number, z0),
        math.max(maxX :: number, x1),
        math.max(maxY :: number, y1),
        math.max(maxZ :: number, z1)
end

return ZoneStreamLogic
