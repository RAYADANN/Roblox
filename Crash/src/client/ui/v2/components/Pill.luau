--!strict
-- Gradient capsule with an ink outline and centred outlined text (rarity tags, odds chips,
-- zone chips, board labels). Width = measured text + 2 * padX unless `width` is given.
-- `Pill.width(text, role)` lets callers lay out rows of pills exactly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    text: string,
    role: string?, -- Tokens.TextRole (default "tag")
    colors: { Color3 }, -- {top, bottom} fill gradient
    rainbow: boolean?, -- rainbow fill instead of colors (Rainbow mutation)
    textGradient: { Color3 }?,
    height: number?,
    width: number?,
    padX: number?,
    radius: number?,
    Position: any?,
    AnchorPoint: Vector2?,
    Rotation: number?,
    ZIndex: number?,
    LayoutOrder: number?,
    children: any?,
}

local function width(text: string, role: string?, padX: number?): number
    local r = T.TextRole[role or "tag"]
    return Util.textWidth(text, r.size, T.FontEnum.title) + r.stroke * 2 + (padX or T.Space.s) * 2
end

local function Pill(p: Props)
    local roleName = p.role or "tag"
    local r = T.TextRole[roleName]
    local h = p.height or (r.size + T.Space.xs)
    local w = p.width or width(p.text, roleName, p.padX)
    return e("Frame", {
        AnchorPoint = p.AnchorPoint,
        Position = p.Position,
        Rotation = p.Rotation,
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = T.Color.white,
        ZIndex = p.ZIndex,
        LayoutOrder = p.LayoutOrder,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(0, p.radius or math.floor(h / 2)) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", {
            Color = if p.rainbow then T.RainbowSeq else ColorSequence.new(p.colors[1], p.colors[2]),
            Rotation = if p.rainbow then 0 else 90,
        }),
        L = e(StrokeText, {
            text = p.text,
            role = roleName,
            optical = true,
            gradient = p.textGradient,
            ZIndex = 2,
        }),
        Kids = p.children and e(React.Fragment, nil, p.children) or nil,
    })
end

return {
    Component = Pill,
    width = width,
}
