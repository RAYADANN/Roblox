--!nonstrict
-- Text (ui v1): the game's text — FredokaOne, white, thick dark-brown outline (Lucky Block). Design px.
-- Props: text, size, position, anchor, textSize | scaled (fit the box, max = textSize), color, stroke, thickness,
-- transparency (number | binding), xAlign, yAlign, zIndex, layoutOrder, gradient (ColorSequence), gradientOffset
-- (binding Vector2), rotation, wrapped, autoX, body (readable body font), rich, visible.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)

local e = React.createElement

local function Text(props)
	local scaled = props.scaled == true
	local ts = props.textSize or Theme.Size.Body
	return e("TextLabel", {
		Text = props.text or "",
		FontFace = if props.body then Theme.FontBody else Theme.Font,
		TextSize = ts,
		TextScaled = scaled,
		TextWrapped = props.wrapped == true,
		RichText = props.rich == true,
		TextColor3 = props.color or Theme.Color.White,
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
		AutomaticSize = if props.autoX then Enum.AutomaticSize.X else nil,
	}, {
		Stroke = if props.thickness ~= 0
			then e("UIStroke", {
				Color = props.stroke or Theme.Color.Ink,
				Thickness = props.thickness or Theme.Stroke.Text,
				Transparency = props.transparency or 0,
				LineJoinMode = Enum.LineJoinMode.Round,
			})
			else nil,
		Fit = if scaled then e("UITextSizeConstraint", { MaxTextSize = ts, MinTextSize = props.minSize or 8 }) else nil,
		Gradient = if props.gradient
			then e("UIGradient", { Color = props.gradient, Rotation = props.gradientRotation or 0, Offset = props.gradientOffset })
			else nil,
	})
end

return Text
