--!strict
-- Красный квадратный X в правом верхнем углу окна (правило 8 README референсов).
-- «X» — буква шрифта (не нарисованная фигура); иконку close_x можно заменить картинкой Daniil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local Ui = require(script.Parent.Ui)

local e = React.createElement

local function CloseButton(p: { onClick: () -> (), position: UDim2?, anchor: Vector2?, size: number? }): React.Node
	local size = p.size or 44
	local scale, hp = useHoverPress({ hoverScale = 1.08, pressScale = 0.9 })
	return e("TextButton", {
		Name = "Close",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = theme.Colors.red,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size),
		Position = p.position,
		AnchorPoint = p.anchor,
		ZIndex = 5,
		[React.Event.MouseEnter] = hp.onMouseEnter,
		[React.Event.MouseLeave] = hp.onMouseLeave,
		[React.Event.MouseButton1Down] = hp.onMouseDown,
		[React.Event.MouseButton1Up] = hp.onMouseUp,
		[React.Event.Activated] = p.onClick,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = Ui.corner(UDim.new(0, 8)),
		Edge = Ui.stroke(theme.Colors.redDark, 3),
		Sheen = Ui.sheen(0.2),
		X = Ui.text({ text = "X", size = theme.TextSize.large, stroke = theme.Stroke.text, z = 6 }),
	})
end

return CloseButton
