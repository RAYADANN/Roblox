--!strict
-- Currency / stat pill (one component for Cash, Bones, Depth): dark glossy capsule of a
-- fixed height, optical icon box vertically centred on the pill and overlapping its left
-- end by the same amount for every pill, number centred on the pill's centre line,
-- optional "+" buy button. Width = measured number + paddings (never below minWidth).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Icon = require(script.Parent.Icon)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    icon: string,
    text: string,
    gradient: { Color3 },
    minWidth: number,
    plus: boolean?,
    punch: any?, -- optional scale binding (gain feedback)
    onPlus: (() -> ())?,
    float: any?, -- gain popup element (FloatText), positioned relative to the pill
    LayoutOrder: number?,
}

-- Total width (icon overhang + pill) for a given text, so the bar can be laid out exactly.
local function measure(p: Props): (number, number)
    local TB = T.TopBar
    local role = T.TextRole.stat
    local textL = TB.iconInset + TB.iconBox / 2 + TB.textPadL
    local textR = if p.plus then TB.plusSize + TB.plusInset * 2 else TB.textPadR
    local pillW =
        math.max(p.minWidth, textL + Util.textWidth(p.text, role.size, T.FontEnum.title) + textR)
    local overhang = TB.iconBox / 2 - TB.iconInset
    return pillW, overhang
end

local function StatPill(p: Props)
    local TB = T.TopBar
    local plusPress = Motion.usePress({ onClick = p.onPlus, hoverScale = 1.12 })
    local h = TB.pillH
    local pillW, overhang = measure(p)
    local textL = TB.iconInset + TB.iconBox / 2 + TB.textPadL
    local textR = if p.plus then TB.plusSize + TB.plusInset * 2 else TB.textPadR
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(overhang + pillW, TB.iconBox),
        LayoutOrder = p.LayoutOrder,
    }, {
        Punch = p.punch and e("UIScale", { Scale = p.punch }) or nil,
        Pill = e("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, overhang, 0.5, 0),
            Size = UDim2.fromOffset(pillW, h),
            BackgroundColor3 = T.Color.pill,
            BackgroundTransparency = 0.12,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            Gloss = e("Frame", {
                BackgroundColor3 = T.Color.white,
                BackgroundTransparency = 0.88,
                Position = UDim2.fromOffset(h / 2, T.Space.xxs),
                Size = UDim2.new(1, -h, 0.4, 0),
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
            Value = e(StrokeText, {
                text = p.text,
                role = "stat",
                optical = true, -- glyphs centred on the pill, not the line box
                gradient = p.gradient,
                alignX = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(textL, 0),
                Size = UDim2.new(1, -(textL + textR), 1, 0),
                ZIndex = 2,
            }),
            Plus = p.plus
                    and e(
                        "TextButton",
                        -- transparent T.Hit hit area centred on the painted "+" circle
                        Util.merge(plusPress.events, {
                            Text = "",
                            AutoButtonColor = false,
                            BackgroundTransparency = 1,
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Position = UDim2.new(1, -TB.plusInset - TB.plusSize / 2, 0.5, 0),
                            Size = UDim2.fromOffset(T.Hit, T.Hit),
                            ZIndex = 3,
                        }),
                        {
                            Sc = e("UIScale", { Scale = plusPress.scale }),
                            Disc = e("Frame", {
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                Size = UDim2.fromOffset(TB.plusSize, TB.plusSize),
                                BackgroundColor3 = T.Color.white,
                            }, {
                                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                                S = e("UIStroke", {
                                    Thickness = 2.5,
                                    Color = T.Ink,
                                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                                }),
                                G = e("UIGradient", {
                                    Color = ColorSequence.new(
                                        Color3.fromRGB(150, 255, 90),
                                        T.Color.greenDark
                                    ),
                                    Rotation = 90,
                                }),
                                L = e(StrokeText, {
                                    text = "+",
                                    role = "price",
                                    Position = UDim2.fromOffset(0, 1),
                                }),
                            }),
                        }
                    )
                or nil,
        }),
        Float = p.float,
        Icon = e(Icon, {
            image = p.icon,
            size = TB.iconBox,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, TB.iconBox / 2, 0.5, 0),
            ZIndex = 4,
        }),
    })
end

return {
    Component = StatPill,
    measure = measure,
}
