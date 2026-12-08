--!strict
-- Optically sized icon. `size` is the square box the icon owns in the layout; the painted
-- content (measured in IconMetrics from the source PNG) is centred in that box and scaled
-- so every icon has the same visual mass (equal painted area), never exceeding the box.
-- Use this for every painted icon so icons line up and weigh the same across the UI.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local IconMetrics = require(script.Parent.Parent.IconMetrics)
local Img = require(script.Parent.Img)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    image: string,
    size: number,
    Position: any?,
    AnchorPoint: Vector2?,
    Rotation: any?,
    ZIndex: number?,
    LayoutOrder: number?,
    ImageColor3: any?,
    ImageTransparency: any?,
    fill: boolean?, -- true: fill the box with the painted content (ignore optical mass)
}

local function layout(name: string, fill: boolean?): (number, number, number)
    local m = IconMetrics[name]
    if not m then
        return 1, 0, 0
    end
    local cap = 1 / math.max(m.w, m.h)
    local s = if fill then cap else math.min(T.Icon.opticalK / math.sqrt(m.cov), cap)
    return s, (0.5 - m.cx) * s, (0.5 - m.cy) * s
end

return function(p: Props)
    local s, ox, oy = layout(p.image, p.fill)
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(p.size, p.size),
        Position = p.Position,
        AnchorPoint = p.AnchorPoint,
        Rotation = p.Rotation,
        ZIndex = p.ZIndex,
        LayoutOrder = p.LayoutOrder,
    }, {
        Img = e(Img, {
            image = p.image,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5 + ox, 0.5 + oy),
            Size = UDim2.fromScale(s, s),
            ImageColor3 = p.ImageColor3,
            ImageTransparency = p.ImageTransparency,
        }),
    })
end
