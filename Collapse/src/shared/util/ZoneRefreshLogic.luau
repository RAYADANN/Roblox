--!strict
-- Pure: shared Zones tunnel refresh countdown + lock window.

local ZoneRefreshLogic = {}

--- Next cycle end timestamp from cycle start.
function ZoneRefreshLogic.endsAt(startedAt: number, refreshSec: number): number
    if startedAt <= 0 or refreshSec <= 0 then
        return 0
    end
    return startedAt + refreshSec
end

function ZoneRefreshLogic.remainingSec(endsAt: number, now: number): number
    if endsAt <= 0 then
        return 0
    end
    return math.max(0, endsAt - now)
end

--- MM:SS when under 1h, else HH:MM:SS.
function ZoneRefreshLogic.formatCountdown(remainingSec: number): string
    local sec = math.max(0, math.floor(remainingSec))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then
        return string.format("%02d:%02d:%02d", h, m, s)
    end
    return string.format("%02d:%02d", m, s)
end

function ZoneRefreshLogic.isExpired(endsAt: number, now: number): boolean
    return endsAt > 0 and now >= endsAt
end

return ZoneRefreshLogic
