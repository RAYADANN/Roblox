--!strict
-- Метка «прототип» в правом верхнем углу каждого экрана.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)

local e = React.createElement

local function ProtoTag(_props: {})
    return e("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -Theme.Space.xs, 0, Theme.Space.xs),
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        BackgroundColor3 = Theme.Color.panel,
        BackgroundTransparency = 0.4,
        Text = Locale.t("proto_tag"),
        TextSize = Theme.Text.small,
        FontFace = Theme.Font,
        TextColor3 = Theme.Color.textDim,
        ZIndex = 50,
    }, {
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, Theme.Space.xs),
            PaddingRight = UDim.new(0, Theme.Space.xs),
            PaddingTop = UDim.new(0, 2),
            PaddingBottom = UDim.new(0, 2),
        }),
        Corner = e("UICorner", { CornerRadius = UDim.new(0, 4) }),
    })
end

return ProtoTag
