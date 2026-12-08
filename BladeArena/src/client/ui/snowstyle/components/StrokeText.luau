--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/StrokeText.luau, unchanged.
-- StrokeText (ui-react 07.11): the game's text — FredokaOne, white, dark outline (UiTheme.Text). Design px (the window
-- UIScale scales it). Props: text, size, position, anchor, textSize (fixed) | scaled (fit the box, max = textSize),
-- color, stroke (outline colour), thickness, transparency (number | binding), xAlign, yAlign, zIndex, layoutOrder,
-- gradient (ColorSequence, top → bottom), rotation, wrapped, autoX (width follows the text, for list layouts).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Style = require(script.Parent.Parent.util.Style)

local e = React.createElement

local function StrokeText(props)
	local scaled = props.scaled == true
	-- ui-phone-audit (12.11): a scaled label in a ONE-line box (height < 1.6 × textSize) must not wrap — Roblox wrapped
	-- «Classic Bindings» / «Lightning Trail» onto a 2nd line that the box cut off (phone: only «Classic» was left)
	-- UITextSizeConstraint counts SCREEN px (after the window UIScale), so on a phone (×0.46) a min of 13 kept the text
	-- wider than its card («GLACIER HELMET» ran over the edges) → one-liners may shrink down to 7 px
	local wrap = props.wrapped
	local minSize = props.minSize or 10
	if wrap == nil then
		wrap = scaled
		local sz = props.size
		if scaled and typeof(sz) == "UDim2" and sz.Y.Scale == 0 and sz.Y.Offset < (props.textSize or 24) * 1.6 then
			wrap = false
			minSize = math.min(minSize, 7)
		end
	end
	return e("TextLabel", {
		Text = props.text or "",
		FontFace = Style.Font,
		TextSize = props.textSize or 24,
		TextScaled = scaled,
		TextWrapped = wrap,
		TextColor3 = props.color or Color3.new(1, 1, 1),
		TextTransparency = props.transparency or 0,
		TextXAlignment = props.xAlign or Enum.TextXAlignment.Center,
		TextYAlignment = props.yAlign or Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		Rotation = props.rotation,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
		Visible = props.visible,
		AutomaticSize = props.autoX and Enum.AutomaticSize.X or nil,
	}, {
		Stroke = e("UIStroke", {
			Color = props.stroke or Style.Ink,
			Thickness = props.thickness or 2,
			Transparency = props.transparency or 0,
			LineJoinMode = Enum.LineJoinMode.Round,
		}),
		Fit = scaled and e("UITextSizeConstraint", { MaxTextSize = props.textSize or 24, MinTextSize = minSize }) or nil,
		Gradient = props.gradient and e("UIGradient", { Color = props.gradient, Rotation = 90 }) or nil,
	})
end

return StrokeText
