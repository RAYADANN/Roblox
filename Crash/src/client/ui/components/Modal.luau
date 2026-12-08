--!strict
-- Окно по центру: заголовок, кнопка «закрыть» (и «назад» при вложенном виде), область контента, низ с кнопками.
-- Затемнение фона рисует App (отдельный ScreenGui на весь экран, под вырезами тоже).
-- Появление: пружина масштаба 0.9 → 1 (≈0.25 с). Ввод не блокируется анимацией.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Button)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

export type Props = {
    title: string,
    onClose: (() -> ())?,
    onBack: (() -> ())?,
    width: number?, -- ширина в единицах макета (ограничена 92% экрана)
    height: number?,
    footer: any?, -- элементы низа (кнопки)
    children: any?,
}

local HEADER = Theme.TouchMin + Theme.Space.xs
local FOOTER = Theme.TouchMin + Theme.Space.s

local function Modal(props: Props)
    local scale, motor = useMotor(0.9)
    React.useEffect(function()
        motor:spring(1, 5, 0.7)
    end, {})

    local w = props.width or 880
    local h = props.height or 600
    local hasFooter = props.footer ~= nil

    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0.92, 0, 0.94, 0),
        BackgroundColor3 = Theme.Color.panel,
        BackgroundTransparency = 0.04,
        Active = true,
    }, {
        Max = e("UISizeConstraint", { MaxSize = Vector2.new(w, h) }),
        Scale = e("UIScale", { Scale = scale }),
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Stroke = e("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Thickness = Theme.StrokeThickness,
            Color = Theme.Color.stroke,
        }),
        Header = e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, HEADER),
        }, {
            Title = e(Text, {
                text = props.title,
                size = "h1",
                boxSize = UDim2.new(1, -2 * (Theme.TouchMin + Theme.Space.s), 1, 0),
                position = UDim2.fromScale(0.5, 0.5),
                anchor = Vector2.new(0.5, 0.5),
            }),
            Back = props.onBack and e(Button, {
                text = "<",
                variant = "secondary",
                textSize = "h2",
                size = UDim2.fromOffset(Theme.TouchMin, Theme.TouchMin),
                position = UDim2.fromOffset(Theme.Space.xs, Theme.Space.xs),
                onActivate = props.onBack,
            }) or nil,
            Close = props.onClose and e(Button, {
                text = "X",
                variant = "secondary",
                textSize = "h2",
                size = UDim2.fromOffset(Theme.TouchMin, Theme.TouchMin),
                anchor = Vector2.new(1, 0),
                position = UDim2.new(1, -Theme.Space.xs, 0, Theme.Space.xs),
                onActivate = props.onClose,
            }) or nil,
        }),
        Body = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, HEADER + Theme.Space.xs),
            Size = UDim2.new(
                1,
                0,
                1,
                -(HEADER + Theme.Space.xs + (if hasFooter then FOOTER else Theme.Space.s))
            ),
        }, {
            Pad = e("UIPadding", {
                PaddingLeft = UDim.new(0, Theme.Space.m),
                PaddingRight = UDim.new(0, Theme.Space.m),
            }),
            Content = props.children and e(React.Fragment, nil, props.children) or nil,
        }),
        Footer = hasFooter and e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, FOOTER),
        }, {
            List = e("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                Padding = UDim.new(0, Theme.Space.s),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
            Kids = e(React.Fragment, nil, props.footer),
        }) or nil,
    })
end

return Modal
