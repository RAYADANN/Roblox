--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Dots.luau, unchanged.
-- Dots (ui-react 07.11): Daniil's dot tile (UiTheme.Assets.Dots), clipped to the parent's corner.
-- Static unless animate = true (window dim and panel backgrounds only — crawling every card was too expensive).
-- Props: tile (design px, default 120), transparency (default UiTheme.Alpha.DotsCard),
-- corner (px, match the parent), speed (px/s, only used when animate), animate (bool), zIndex, color.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useFx = require(script.Parent.Parent.hooks.useFx)

local e = React.createElement

local function Dots(props)
	local tile = props.tile or 120
	local ref = React.useRef(nil)
	useFx.dots(ref, tile, props.speed, props.animate == true)
	return e("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex or 1,
		Interactable = false,
	}, {
		Corner = props.corner and e("UICorner", { CornerRadius = UDim.new(0, props.corner) }) or nil,
		Dots = e("ImageLabel", {
			ref = ref,
			Image = UiTheme.Assets.Dots,
			ImageColor3 = props.color or Color3.new(1, 1, 1),
			ImageTransparency = props.transparency or UiTheme.Alpha.DotsCard,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(tile, tile),
			Size = UDim2.new(1, tile, 1, tile),
			Position = UDim2.fromOffset(-tile, -tile),
			BackgroundTransparency = 1,
			Interactable = false,
		}),
	})
end

return Dots
