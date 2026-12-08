--!strict
-- Pure helpers for first-time steal → EggPlace tutorial (Lune-safe, no Vector3).

local TutorialGuideLogic = {}

--- Studs: show "Tap!" when this close to EggPlace.
TutorialGuideLogic.TAP_NEAR_STUDS = 14

export type EggCandidate = {
    id: string,
    x: number,
    y: number,
    z: number,
}

local function distSq(
    ax: number,
    ay: number,
    az: number,
    bx: number,
    by: number,
    bz: number
): number
    local dx = ax - bx
    local dy = ay - by
    local dz = az - bz
    return dx * dx + dy * dy + dz * dz
end

function TutorialGuideLogic.nearestIndex(
    ox: number,
    oy: number,
    oz: number,
    eggs: { EggCandidate }
): number?
    local best: number? = nil
    local bestDist = math.huge
    for i, egg in eggs do
        local d = distSq(ox, oy, oz, egg.x, egg.y, egg.z)
        if d < bestDist then
            bestDist = d
            best = i
        end
    end
    return best
end

function TutorialGuideLogic.isNear(
    ox: number,
    oy: number,
    oz: number,
    tx: number,
    ty: number,
    tz: number,
    nearStuds: number
): boolean
    local r = nearStuds
    return distSq(ox, oy, oz, tx, ty, tz) <= r * r
end

return TutorialGuideLogic
