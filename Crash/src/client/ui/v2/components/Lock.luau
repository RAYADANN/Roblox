--!strict
-- Drawn padlock (no bitmap): steel shackle + body in the given colour (rarity of the gate
-- or case it locks), ink outline and keyhole. Same visual language as the stud plates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    size: number,
    color: Color3?, -- body colour (default gold)
    dark: Color3?,
    Position: any?,
    AnchorPoint: Vector2?,
    Rotation: any?,
    ZIndex: number?,
    children: any?, -- e.g. a UIScale for slam / pop motion
}

return function(p: Props)
    local s = p.size
    local main = p.color or Color3.fromRGB(255, 200, 40)
    local dark = p.dark or main:Lerp(Color3.new(0, 0, 0), 0.45)
    local light = main:Lerp(Color3.new(1, 1, 1), 0.45)
    local ink = math.max(2, math.floor(s / 14 + 0.5))
    local shW, shH = s * 0.52, s * 0.62
    local bodyW, bodyH = s * 0.8, s * 0.56
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(s, s),
        Position = p.Position,
        AnchorPoint = p.AnchorPoint,
        Rotation = p.Rotation,
        ZIndex = p.ZIndex,
    }, {
        Kids = p.children and e(React.Fragment, nil, p.children) or nil,
        ShackleInk = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0.02),
            Size = UDim2.fromOffset(shW, shH),
            ZIndex = 1,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
            S = e("UIStroke", { Thickness = s * 0.11 + ink * 2, Color = T.Ink }),
        }),
        Shackle = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0.02),
            Size = UDim2.fromOffset(shW, shH),
            ZIndex = 2,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
            S = e("UIStroke", { Thickness = s * 0.11, Color = Color3.fromRGB(214, 222, 236) }),
        }),
        Body = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.fromScale(0.5, 1),
            Size = UDim2.fromOffset(bodyW, bodyH),
            BackgroundColor3 = T.Color.white,
            ZIndex = 3,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, math.floor(s * 0.14)) }),
            S = e(
                "UIStroke",
                { Thickness = ink, Color = T.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
            G = e("UIGradient", { Color = ColorSequence.new(light, dark), Rotation = 90 }),
            Hole = e("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.42),
                Size = UDim2.fromOffset(s * 0.16, s * 0.16),
                BackgroundColor3 = T.Ink,
                ZIndex = 4,
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
            Slot = e("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.fromScale(0.5, 0.45),
                Size = UDim2.fromOffset(s * 0.07, s * 0.16),
                BackgroundColor3 = T.Ink,
                BorderSizePixel = 0,
                ZIndex = 4,
            }),
        }),
    })
end
