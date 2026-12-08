--!strict
-- Client-only settings the server does not store yet. Monetization.Settings (coder) has no
-- "FastOpen" key, so the server rejects it and the next shop sync drops it from
-- state.settings; the last value the player picked is kept here for the session, so the
-- toggle and the cutscene do not flip back. As soon as the key is added to
-- Monetization.Settings, state.settings carries it and this becomes a pass-through.
local LocalSettings = {}

local fastOpen: boolean? = nil

-- Effective Fast Open (default ON, case-opening-variants §2.5).
function LocalSettings.fastOpen(settings: { [string]: any }?): boolean
    local v = settings and settings.FastOpen
    if typeof(v) == "boolean" then
        fastOpen = v
        return v
    end
    return if fastOpen == nil then true else fastOpen
end

return LocalSettings
