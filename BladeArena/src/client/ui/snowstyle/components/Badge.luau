--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Badge.luau, unchanged.
-- Badge (ui-react 07.11): labels stuck on cards.
--   kind = "ribbon" (default): the shop's red POPULAR / BEST VALUE ribbon (UiTheme.Color.RibbonRed), tilted;
--   kind = "tag": small rounded tag (EQUIPPED green by default; fill / edge override).
-- Props: text, position, anchor, size, rotation, textSize, fill {Color3}, edge, zIndex, scale (number | binding),
--   icon (image id, v11: drawn right after the text — e.g. Theme.Img.Robux instead of a typed «R$»).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Parent.util.Style)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement

local function Badge(props)
	local tag = props.kind == "tag"
	local fill = props.fill or (tag and Style.Equipped.fill or { UiTheme.Color.RibbonRed, UiTheme.Color.RibbonRed:Lerp(Color3.new(0, 0, 0), 0.2) })
	local edge = props.edge or (tag and Style.Equipped.edge or UiTheme.Color.RibbonEdge)
	local ts = props.textSize or (tag and 16 or 20)
	local iconW = if props.icon then ts + 4 else 0
	local textW = if props.icon then Style.TextWidth(props.text or "", ts) else 0
	return e("Frame", {
		Size = props.size or (tag and UDim2.fromOffset(104, 26) or UDim2.fromOffset(150, 34)),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0.5),
		Rotation = props.rotation or (tag and 0 or -8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 30,
		Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, tag and 8 or 6) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = edge, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Scale = props.scale and e("UIScale", { Scale = props.scale }) or nil,
		Label = e(StrokeText, {
			text = props.text or (tag and "EQUIPPED" or "POPULAR"),
			textSize = props.textSize or (tag and 16 or 20),
			color = tag and Color3.new(1, 1, 1) or UiTheme.Color.RibbonText,
			stroke = edge,
			thickness = 1.5,
			zIndex = 2,
			size = props.icon and UDim2.new(1, -iconW, 1, 0) or nil,
		}),
		Icon = props.icon and e("ImageLabel", {
			Image = props.icon,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(iconW - 4, iconW - 4),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0.5, textW / 2 - iconW / 2 + 2, 0.5, 0),
			ZIndex = 2,
		}) or nil,
	})
end

return Badge
