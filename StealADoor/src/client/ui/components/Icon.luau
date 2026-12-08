--!nonstrict
-- Icon (ui v1): an icon from ui/Icons. No image yet → a stub (rounded square of the icon colour, thick outline, glyph).
-- Props: id, size (UDim2, default 48 × 48 design), position, anchor, zIndex, layoutOrder, glyphSize, rotation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local C = require(script.Parent.Corner)
local Text = require(script.Parent.Text)

local e = React.createElement

local function Icon(props)
	local ic = Icons[props.id or ""] or { Glyph = "?", Color = Color3.fromRGB(200, 200, 200), Desc = "" }
	local size = props.size or UDim2.fromOffset(48, 48)
	if ic.Image then
		return e("ImageLabel", {
			Image = ic.Image,
			Size = size,
			Position = props.position,
			AnchorPoint = props.anchor,
			ZIndex = props.zIndex,
			LayoutOrder = props.layoutOrder,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Rotation = props.rotation,
		})
	end
	return e("Frame", {
		Size = size,
		Position = props.position,
		AnchorPoint = props.anchor,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Rotation = props.rotation,
	}, {
		Stub = e("StringValue", { Value = "IconStub:" .. tostring(props.id) }), -- marker: easy to find stubs in Explorer
		Corner = e("UICorner", { CornerRadius = UDim.new(0.28, 0) }),
		Stroke = C.stroke(Theme.Color.Ink, 3),
		Gradient = C.gradient(Theme.Lighten(ic.Color, 0.25), Theme.Darken(ic.Color, 0.15)),
		Glyph = e(Text, {
			text = ic.Glyph,
			scaled = true,
			textSize = props.glyphSize or 40,
			size = UDim2.fromScale(0.82, 0.82),
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			thickness = 2,
			zIndex = props.zIndex,
		}),
	})
end

return Icon
