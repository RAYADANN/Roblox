--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Plate.luau, unchanged.
-- Plate (ui-hud 07.11): the shop look for any HUD block — gradient fill (top → bottom), dark rim, Daniil's crawling
-- dots, optional shine sweep, optional button feel (hover / press / release, useHoverPress). Lobby tiles, PLAY,
-- death buttons, timer, portraits, KING plate, HP bar, card slot — all are Plates, so they read as one family with
-- the shop / inventory cards.
-- Props: size, position, anchor, zIndex, layoutOrder, visible, name, fill ({Color3} top → bottom), rotation (90),
-- edge (rim Color3, nil = no rim), thickness (3), edgeT, corner (14), dots (tile px | false; default 120), dotsT,
-- shine (bool), shineIndex, shinePause, bgT (fill transparency), onActivated (→ TextButton + hover/press),
-- hover / press (scales), scale (extra UIScale binding / number multiplied in), clip, autoX, children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local Dots = require(script.Parent.Dots)
local Shine = require(script.Parent.Shine)

local e = React.createElement

local function Plate(props)
	local button = props.onActivated ~= nil
	local hov, events = useHoverPress({ hover = props.hover, press = props.press, disabled = props.disabled or not button })
	local corner = props.corner or 14
	local scale = hov
	if props.scale ~= nil then
		if type(props.scale) == "number" then
			local k = props.scale
			scale = hov:map(function(h)
				return h * k
			end)
		else
			scale = React.joinBindings({ h = hov, s = props.scale }):map(function(v)
				return v.h * v.s
			end)
		end
	end
	local p = {
		Name = props.name,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
		Visible = props.visible,
		Rotation = props.rotationDeg,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = props.bgT or 0,
		BorderSizePixel = 0,
		ClipsDescendants = props.clip,
		AutomaticSize = props.autoX and Enum.AutomaticSize.X or nil,
	}
	if button then
		p.Text = ""
		p.AutoButtonColor = false
		p[React.Event.Activated] = function()
			if not props.disabled then
				props.onActivated()
			end
		end
		for k, v in events do
			p[k] = v
		end
	end
	local children = {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
		Fill = props.fill and e("UIGradient", { Color = UiTheme.Seq(props.fill), Rotation = props.rotation or 90 }) or nil,
		Rim = props.edge and e("UIStroke", {
			Color = props.edge,
			Thickness = props.thickness or 3,
			Transparency = props.edgeT or 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Round,
		}) or nil,
		Dots = props.dots ~= false and e(Dots, {
			tile = props.dots or 120,
			corner = corner,
			transparency = props.dotsT,
			zIndex = 0,
		}) or nil,
		Shine = props.shine and e(Shine, {
			corner = corner,
			half = props.shineHalf or UiTheme.ShineCfg.HalfButton,
			index = props.shineIndex,
			pause = props.shinePause,
			zIndex = 30,
		}) or nil,
		Content = e("Frame", {
			Size = props.autoX and UDim2.fromScale(0, 1) or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 2,
			AutomaticSize = props.autoX and Enum.AutomaticSize.X or nil,
		}, props.children),
	}
	return e(button and "TextButton" or "Frame", p, children)
end

return Plate
