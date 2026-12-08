--!strict
-- Текст с обводкой (читаем поверх любого 3D-фона). Размеры только из Theme.Text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)

local e = React.createElement

export type Props = {
    text: any, -- string или binding
    size: ("hero" | "h1" | "h2" | "body" | "small")?,
    color: Color3?,
    bold: boolean?,
    xAlign: Enum.TextXAlignment?,
    yAlign: Enum.TextYAlignment?,
    position: UDim2?,
    anchor: Vector2?,
    boxSize: UDim2?, -- по умолчанию: ширина 100%, высота по тексту
    autoSize: Enum.AutomaticSize?,
    layoutOrder: number?,
    transparency: any?,
    wrap: boolean?,
    zIndex: number?,
    children: any?,
}

local function Text(props: Props)
    local px = Theme.Text[props.size or "body"]
    return e("TextLabel", {
        BackgroundTransparency = 1,
        Text = props.text,
        TextSize = px,
        FontFace = if props.bold == false then Theme.Font else Theme.FontBold,
        TextColor3 = props.color or Theme.Color.text,
        TextXAlignment = props.xAlign or Enum.TextXAlignment.Center,
        TextYAlignment = props.yAlign or Enum.TextYAlignment.Center,
        TextWrapped = props.wrap == true,
        TextTransparency = props.transparency or 0,
        Position = props.position,
        AnchorPoint = props.anchor,
        Size = props.boxSize or UDim2.new(1, 0, 0, px + 8),
        AutomaticSize = props.autoSize,
        LayoutOrder = props.layoutOrder,
        ZIndex = props.zIndex,
    }, {
        Stroke = e("UIStroke", {
            Thickness = Theme.TextStroke,
            Color = Theme.Color.textStroke,
            Transparency = props.transparency or 0,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
        }),
        Kids = props.children and e(React.Fragment, nil, props.children) or nil,
    })
end

return Text
