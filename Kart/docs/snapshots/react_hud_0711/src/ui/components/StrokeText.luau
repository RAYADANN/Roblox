--!nonstrict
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
	return e("TextLabel", {
		Text = props.text or "",
		FontFace = Style.Font,
		TextSize = props.textSize or 24,
		TextScaled = scaled,
		TextWrapped = props.wrapped or scaled,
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
		Fit = scaled and e("UITextSizeConstraint", { MaxTextSize = props.textSize or 24, MinTextSize = props.minSize or 10 }) or nil,
		Gradient = props.gradient and e("UIGradient", { Color = props.gradient, Rotation = 90 }) or nil,
	})
end

return StrokeText
