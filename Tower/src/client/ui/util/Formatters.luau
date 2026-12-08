--!strict

local function shortNumber(n: number): string
    if n < 1000 then
        return tostring(math.floor(n))
    end
    if n < 1_000_000 then
        return string.format("%.1fK", n / 1000)
    end
    if n < 1_000_000_000 then
        return string.format("%.1fM", n / 1_000_000)
    end
    return string.format("%.1fB", n / 1_000_000_000)
end

local SUFFIXES = { "", "K", "M", "B", "T" }

--- Three significant digits, as in the GDD tables: 216, 1.25K, 17.3K, 310K, 24.8M.
local function compact(n: number): string
    if n < 1000 then
        return tostring(math.floor(n + 0.5))
    end
    local tier = math.min(math.floor(math.log10(n) / 3), #SUFFIXES - 1)
    local v = n / 1000 ^ tier
    local fmt = if v < 10 then "%.2f" elseif v < 100 then "%.1f" else "%.0f"
    return string.format(fmt, v) .. SUFFIXES[tier + 1]
end

local function percent(frac: number): string
    return `{math.floor(frac * 100)}%`
end

return { shortNumber = shortNumber, compact = compact, percent = percent }
