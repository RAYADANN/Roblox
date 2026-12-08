--!strict
-- When to fire a zone-enter banner (dwell + leave resets so re-entry announces).

export type State = {
    pending: number?,
    pendingAt: number,
    announced: number?,
}

local ZoneBannerLogic = {}

function ZoneBannerLogic.initial(): State
    return {
        pending = nil,
        pendingAt = 0,
        announced = nil,
    }
end

--- Returns next state and a zoneIndex to announce (or nil).
function ZoneBannerLogic.step(
    state: State,
    zone: number?,
    now: number,
    holdSec: number
): (State, number?)
    local hold = math.max(0, holdSec)
    if zone == nil then
        return {
            pending = nil,
            pendingAt = now,
            announced = nil,
        },
            nil
    end
    if zone == state.announced then
        return {
            pending = nil,
            pendingAt = now,
            announced = state.announced,
        },
            nil
    end
    if zone ~= state.pending then
        return {
            pending = zone,
            pendingAt = now,
            announced = state.announced,
        },
            nil
    end
    if now - state.pendingAt < hold then
        return state, nil
    end
    return {
        pending = nil,
        pendingAt = now,
        announced = zone,
    }, zone
end

return ZoneBannerLogic
