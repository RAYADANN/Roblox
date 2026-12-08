--!strict
-- Иконка из реестра icons.luau. Нет id → плейсхолдер: имя иконки мелким текстом
-- в тонкой рамке (видно, что место ждёт картинку Daniil). Никаких нарисованных фигур.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Icons = require(script.Parent.Parent.icons)
local theme = require(script.Parent.Parent.theme)

local e = React.createElement

export type Props = {
	name: string,
	size: number, -- design px (квадрат)
	position: UDim2?,
	anchor: Vector2?,
	order: number?,
	z: number?,
	tint: Color3?,
	transparency: number?,
}

local function Icon(p: Props): React.Node
	local id = Icons[p.name]
	if id and id ~= "" then
		return e("ImageLabel", {
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = p.tint or Color3.new(1, 1, 1),
			ImageTransparency = p.transparency or 0,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(p.size, p.size),
			Position = p.position,
			AnchorPoint = p.anchor,
			LayoutOrder = p.order,
			ZIndex = p.z,
		})
	end
	return e("TextLabel", {
		Name = "IconPlaceholder_" .. p.name,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(p.size, p.size),
		Position = p.position,
		AnchorPoint = p.anchor,
		LayoutOrder = p.order,
		ZIndex = p.z,
		Text = p.name,
		TextScaled = true,
		TextWrapped = true,
		FontFace = theme.Face.regular,
		TextColor3 = theme.Colors.white,
		TextTransparency = 0.35 + 0.65 * (p.transparency or 0),
	}, {
		Limit = e("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 6 }),
		Edge = e("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = theme.Colors.white,
			Transparency = 0.7,
			Thickness = 1,
		}),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 4) }),
	})
end

return Icon
