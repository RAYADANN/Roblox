--!strict
-- Метка редкости: название + цветная полоска (цвета — предложение GDD 6.1, не финальный стиль).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)

local e = React.createElement

local function RarityTag(props: {
    rarity: Types.Rarity,
    size: ("hero" | "h1" | "h2" | "body" | "small")?,
    layoutOrder: number?,
    align: Enum.TextXAlignment?,
})
    local px = Theme.Text[props.size or "body"]
    local secret = props.rarity == "Secret"
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, px + 16),
        LayoutOrder = props.layoutOrder,
    }, {
        Label = e(Text, {
            text = Locale.t("rarity_" .. props.rarity),
            size = props.size,
            xAlign = props.align,
            boxSize = UDim2.new(1, 0, 0, px + 8),
        }),
        Bar = e("Frame", {
            AnchorPoint = Vector2.new(
                if props.align == Enum.TextXAlignment.Left then 0 else 0.5,
                1
            ),
            Position = UDim2.fromScale(
                if props.align == Enum.TextXAlignment.Left then 0 else 0.5,
                1
            ),
            Size = UDim2.fromOffset(px * 3, 6),
            BackgroundColor3 = Theme.Rarity[props.rarity],
            BorderSizePixel = 0,
        }, {
            Corner = e("UICorner", { CornerRadius = UDim.new(0, 3) }),
            Stroke = secret and e("UIStroke", { Color = Theme.Color.text, Thickness = 1 }) or nil,
        }),
    })
end

return RarityTag
