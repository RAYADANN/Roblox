--!strict
-- Кнопка прототипа: серая, 5 состояний (обычное, наведение, нажатие, недоступно, выбрано),
-- сжатие при нажатии с пружинным отскоком. Минимальная сторона — Theme.TouchMin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

export type Variant = "primary" | "secondary"

export type Props = {
    text: string,
    onActivate: (() -> ())?,
    variant: Variant?,
    disabled: boolean?,
    selected: boolean?,
    size: UDim2?,
    position: UDim2?,
    anchor: Vector2?,
    layoutOrder: number?,
    textSize: ("hero" | "h1" | "h2" | "body" | "small")?,
}

local function Button(props: Props)
    local hover, setHover = React.useState(false)
    local scale, motor = useMotor(1)
    local disabled = props.disabled == true
    local variant = props.variant or "primary"

    local bg: Color3
    local fg: Color3
    if disabled then
        bg = Theme.Color.disabled
        fg = Theme.Color.disabledText
    elseif variant == "primary" then
        bg = Theme.Color.primary
        fg = Theme.Color.primaryText
    else
        bg = Theme.Color.secondary
        fg = Theme.Color.text
    end
    if hover and not disabled then
        bg = bg:Lerp(Color3.new(1, 1, 1), 0.12)
    end

    local textPx = Theme.Text[props.textSize or "body"]

    return e("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = bg,
        BackgroundTransparency = 0,
        Text = props.text,
        TextSize = textPx,
        FontFace = Theme.FontBold,
        TextColor3 = fg,
        TextWrapped = true,
        Size = props.size or UDim2.fromOffset(220, Theme.TouchMin),
        Position = props.position,
        AnchorPoint = props.anchor,
        LayoutOrder = props.layoutOrder,
        Active = not disabled,
        Selectable = not disabled,
        [React.Event.MouseEnter] = function()
            setHover(true)
        end,
        [React.Event.MouseLeave] = function()
            setHover(false)
            motor:spring(1, 6, 0.6)
        end,
        [React.Event.InputBegan] = (function(_: any, input: InputObject)
            if disabled then
                return
            end
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                motor:spring(Theme.Motion.pressScale, 10, 1)
            end
        end) :: any,
        [React.Event.InputEnded] = (function(_: any, input: InputObject)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                motor:spring(1, 6, 0.45)
            end
        end) :: any,
        [React.Event.Activated] = function()
            if disabled then
                return
            end
            motor:spring(1, 6, 0.45)
            if props.onActivate then
                props.onActivate()
            end
        end,
    }, {
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Stroke = e("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Thickness = if props.selected then 4 else Theme.StrokeThickness,
            Color = if props.selected then Theme.Color.text else Theme.Color.stroke,
        }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, Theme.Space.s),
            PaddingRight = UDim.new(0, Theme.Space.s),
        }),
        Scale = e("UIScale", { Scale = scale }),
        Min = e("UISizeConstraint", { MinSize = Vector2.new(Theme.TouchMin, Theme.TouchMin) }),
    })
end

return Button
