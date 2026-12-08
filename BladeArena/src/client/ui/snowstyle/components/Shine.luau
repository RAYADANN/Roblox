--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Shine.luau, unchanged.
-- Shine (ui-react 07.11): the shop's diagonal light sweep over the parent (pill, card, big button). Runs on the shared
-- FxClock (hooks/useShine). Props: corner (px), half (band half width: UiTheme.ShineCfg.HalfCard / HalfButton),
-- index (stagger between shines), pause (extra pause s), zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useShine = require(script.Parent.Parent.hooks.useShine)

local e = React.createElement
local SH = UiTheme.ShineCfg

local function Shine(props)
	local ref = useShine({ index = props.index, pause = props.pause })
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 20,
		Interactable = false,
	}, {
		Corner = props.corner and e("UICorner", { CornerRadius = UDim.new(0, props.corner) }) or nil,
		Gradient = e("UIGradient", {
			ref = ref,
			Rotation = SH.Rotation,
			Transparency = UiTheme.Band(props.half or SH.HalfButton, SH.Peak),
			Offset = Vector2.new(-1, 0),
		}),
	})
end

return Shine
