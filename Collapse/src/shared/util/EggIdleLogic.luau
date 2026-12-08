--!strict
-- Nest egg idle hop/wobble timing + sample (pure).

local EggIdleLogic = {}

export type HopSample = {
    y: number,
    tiltX: number,
    tiltZ: number,
}

--- Random delay until the next twitch (seconds).
function EggIdleLogic.nextDelay(minSec: number, maxSec: number, rng: () -> number): number
    local lo = math.max(0, minSec)
    local hi = math.max(lo, maxSec)
    return lo + (hi - lo) * math.clamp(rng(), 0, 1)
end

--- Random tilt axis angle (radians) for one twitch.
function EggIdleLogic.tiltAxis(rng: () -> number): number
    return rng() * math.pi * 2
end

--- Hop envelope 0→1→0 over alpha in [0,1].
function EggIdleLogic.envelope(alpha: number): number
    local a = math.clamp(alpha, 0, 1)
    return math.sin(math.pi * a)
end

--- Vertical hop + lean as if something kicks inside.
function EggIdleLogic.sampleHop(
    alpha: number,
    height: number,
    tiltRad: number,
    tiltAxisAngle: number
): HopSample
    local e = EggIdleLogic.envelope(alpha)
    local lean = tiltRad * e
    return {
        y = height * e,
        tiltX = math.cos(tiltAxisAngle) * lean,
        tiltZ = math.sin(tiltAxisAngle) * lean,
    }
end

return EggIdleLogic
