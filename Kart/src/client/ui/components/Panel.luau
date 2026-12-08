--!nonstrict
-- Panel (ui-react 07.11, windows BucksShop / Settings / Rewards): a plate in the window accent — vertical gradient
-- (accent.Panel by default), dark rim (accent.Edge), crawling dots, optional idle shine. The plain building block for
-- rows / banners / tiles that are not rarity cards (rarity → components/Card).
-- Props: size, position, anchor, fill ({Color3}), edge (Color3), edgeThickness (3), corner (20), dots (default true),
-- dotsTile (130), shine (bool), shineIndex, transparency (number | binding: background), zIndex, layoutOrder,
-- clip (ClipsDescendants), children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local useTheme = require(script.Parent.Parent.hooks.useTheme)
local Dots = require(script.Parent.Dots)
local Shine = require(script.Parent.Shine)

local e = React.createElement

local function Panel(props)
	local accent = useTheme().accent
	local corner = props.corner or 20
	local children = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(props.fill or accent.Panel), Rotation = props.rotation or 90 }),
		Edge = e("UIStroke", {
			Color = props.edge or accent.Edge,
			Thickness = props.edgeThickness or 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Dots = props.dots ~= false and e(Dots, { tile = props.dotsTile or 130, corner = corner, zIndex = 0, animate = true }) or nil,
		Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, props.children),
		Shine = props.shine and e(Shine, {
			corner = corner,
			half = UiTheme.ShineCfg.HalfCard,
			index = props.shineIndex,
			pause = 1,
			zIndex = 3,
		}) or nil,
	}
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = props.transparency or 0,
		BorderSizePixel = 0,
		ClipsDescendants = props.clip,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
	}, children)
end

return Panel
