--!strict
-- Small helpers shared by V2 components.
local TextService = game:GetService("TextService")

local Util = {}

function Util.merge(...: { [any]: any }?): { [any]: any }
    local out = {}
    for i = 1, select("#", ...) do
        local t = select(i, ...)
        if t then
            for k, v in t do
                out[k] = v
            end
        end
    end
    return out
end

function Util.commas(n: number): string
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then
        out = out:sub(2)
    end
    return out
end

-- Exact single-line text size in layout units (TextService measures at TextSize = units).
function Util.textSize(text: string, size: number, font: Enum.Font, maxWidth: number?): Vector2
    return TextService:GetTextSize(text, size, font, Vector2.new(maxWidth or 4000, 4000))
end

function Util.textWidth(text: string, size: number, font: Enum.Font): number
    return math.ceil(Util.textSize(text, size, font).X)
end

-- Largest size from `sizes` (descending) whose text fits `maxWidth` on one line.
function Util.fitSize(text: string, sizes: { number }, font: Enum.Font, maxWidth: number): number
    for _, s in sizes do
        if Util.textWidth(text, s, font) <= maxWidth then
            return s
        end
    end
    return sizes[#sizes]
end

-- Measured fit for one OR two lines: the largest size from `sizes` whose text fits `maxWidth`
-- on one line; if none does, the smallest size wrapped onto up to `maxLines` lines. Returns
-- (size, lines, fits): `fits` is false only when even the wrapped smallest size is too wide
-- (the caller should then shorten the text).
function Util.fitLines(
    text: string,
    sizes: { number },
    font: Enum.Font,
    maxWidth: number,
    maxLines: number?
): (number, number, boolean)
    for _, s in sizes do
        if Util.textWidth(text, s, font) <= maxWidth then
            return s, 1, true
        end
    end
    local s = sizes[#sizes]
    local lines = maxLines or 2
    local wrapped = Util.textSize(text, s, font, maxWidth)
    local n = math.max(1, math.floor(wrapped.Y / s + 0.5))
    return s, math.min(n, lines), n <= lines and wrapped.X <= maxWidth
end

return Util
