--!strict
-- UI labels: rarity / mutation always Title Case ("Epic", "Gold").

local DisplayTextLogic = {}

--- First letter upper, rest lower. Empty → "".
function DisplayTextLogic.titleCase(raw: string): string
    if raw == "" then
        return ""
    end
    local first = string.sub(raw, 1, 1)
    local rest = string.sub(raw, 2)
    return string.upper(first) .. string.lower(rest)
end

function DisplayTextLogic.rarityLabel(raw: string?): string
    if typeof(raw) ~= "string" or raw == "" then
        return "Common"
    end
    return DisplayTextLogic.titleCase(raw)
end

function DisplayTextLogic.mutationLabel(raw: string?): string
    if typeof(raw) ~= "string" or raw == "" then
        return "Normal"
    end
    return DisplayTextLogic.titleCase(raw)
end

return DisplayTextLogic
