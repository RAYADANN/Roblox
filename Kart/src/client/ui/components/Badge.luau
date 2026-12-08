--!nonstrict
-- Badge (ui-react 07.11): labels stuck on cards.
--   kind = "ribbon" (default): the shop's red POPULAR / BEST VALUE ribbon (UiTheme.Color.RibbonRed), tilted;
--   kind = "tag": small rounded tag (EQUIPPED green by default; fill / edge override).
-- Props: text, position, anchor, size, rotation, textSize, fill {Color3}, edge, zIndex, scale (number | binding).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local Style = require(script.Parent.Parent.util.Style)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement

local function Badge(props)
	local tag = props.kind == "tag"
	local fill = props.fill or (tag and Style.Equipped.fill or { UiTheme.Color.RibbonRed, UiTheme.Color.RibbonRed:Lerp(Color3.new(0, 0, 0), 0.2) })
	local edge = props.edge or (tag and Style.Equipped.edge or UiTheme.Color.RibbonEdge)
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
		}),
	})
end

return Badge
