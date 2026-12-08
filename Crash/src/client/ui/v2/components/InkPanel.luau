--!strict
-- Code-drawn V2 plate panel (the dark glossy stud-plate look of the HUD menu, the Need-a-ride
-- strip and the reveal card): rounded body with the plate gradient, thick ink outline, an
-- inner rim in an accent colour (rarity / zone / state) and a soft top gloss. Renders without
-- any uploaded art, so in-run HUD pieces (timing, flight HUD, toasts, tutorial) look finished
-- in Play before the image upload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    Size: any,
    Position: any?,
    AnchorPoint: Vector2?,
    ZIndex: number?,
    LayoutOrder: number?,
    Visible: any?,
    radius: number?,
    rim: Color3?, -- inner rim colour (default plate rim)
    rimTransparency: number?,
    colors: { Color3 }?, -- {top, bottom} body gradient (default plate)
    transparency: number?, -- body transparency (0 = solid)
    gloss: boolean?, -- default true
    stroke: number?,
    scale: any?, -- optional UIScale value / binding
    children: any?,
}

return function(p: Props)
    local r = p.radius or 20
    local cols = p.colors or { T.Color.plateTop, T.Color.plateBottom }
    local z = p.ZIndex or 1
    return e("Frame", {
        AnchorPoint = p.AnchorPoint,
        Position = p.Position,
        Size = p.Size,
        BackgroundColor3 = T.Color.white,
        BackgroundTransparency = p.transparency or 0,
        ZIndex = z,
        LayoutOrder = p.LayoutOrder,
        Visible = p.Visible,
    }, {
        Sc = p.scale and e("UIScale", { Scale = p.scale }) or nil,
        C = e("UICorner", { CornerRadius = UDim.new(0, r) }),
        S = e("UIStroke", {
            Thickness = p.stroke or T.Stroke.card,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", { Color = ColorSequence.new(cols[1], cols[2]), Rotation = 90 }),
        Rim = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 1, -8),
            ZIndex = z,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, math.max(4, r - 4)) }),
            S = e("UIStroke", {
                Thickness = 2.5,
                Color = p.rim or T.Color.plateRim,
                Transparency = p.rimTransparency or 0.1,
            }),
        }),
        Gloss = p.gloss ~= false and e("Frame", {
            BackgroundColor3 = T.Color.white,
            BackgroundTransparency = 0.88,
            Position = UDim2.fromOffset(8, 6),
            Size = UDim2.new(1, -16, 0, math.max(8, r)),
            ZIndex = z,
        }, { C = e("UICorner", { CornerRadius = UDim.new(0, math.max(4, r - 8)) }) }) or nil,
        Kids = p.children and e(React.Fragment, nil, p.children) or nil,
    })
end
