--!strict
-- «Сочная» роблоксовская кнопка: плоская заливка, тёмная нижняя толщина, белый текст с обводкой.
-- Нажатие — лицо продавливается вниз (толщина исчезает) + пружина масштаба; наведение — 1.04.
-- Состояния: обычное / наведение / нажатие / недоступно / выбрано (selected — белая рамка).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local Ui = require(script.Parent.Ui)
local Icon = require(script.Parent.Icon)

local e = React.createElement

export type Props = {
	text: string,
	color: string?, -- ключ theme.Button
	width: number,
	height: number,
	textSize: number?,
	icon: string?, -- имя иконки слева от текста (например "gem" у цены)
	disabled: boolean?,
	selected: boolean?,
	position: UDim2?,
	anchor: Vector2?,
	order: number?,
	z: number?,
	onClick: (() -> ())?,
}

local DEPTH = 5

local function GameButton(p: Props): React.Node
	local style = theme.Button[if p.disabled then "grey" else (p.color or "green")]
	local scale, hp = useHoverPress({ disabled = p.disabled, hoverScale = theme.Motion.hoverScale, pressScale = 0.96 })
	local pressed, setPressed = React.useState(false)
	local ts = p.textSize or theme.TextSize.large
	local depth = if pressed then 1 else DEPTH

	return e("Frame", {
		Name = "Btn_" .. p.text,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(p.width, p.height),
		Position = p.position,
		AnchorPoint = p.anchor,
		LayoutOrder = p.order,
		ZIndex = p.z,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Base = e("Frame", {
			BackgroundColor3 = style.dark,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, -(DEPTH - depth)),
			Position = UDim2.fromOffset(0, DEPTH - depth),
		}, {
			Corner = Ui.corner(theme.Radius.btn),
			Edge = Ui.stroke(if p.selected then theme.Colors.white else theme.Colors.ink, if p.selected then 3 else 2),
		}),
		Face = e("TextButton", {
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = style.fill,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, -DEPTH),
			Position = UDim2.fromOffset(0, DEPTH - depth),
			[React.Event.MouseEnter] = hp.onMouseEnter,
			[React.Event.MouseLeave] = function()
				setPressed(false)
				hp.onMouseLeave()
			end,
			[React.Event.MouseButton1Down] = function()
				if not p.disabled then
					setPressed(true)
				end
				hp.onMouseDown()
			end,
			[React.Event.MouseButton1Up] = function()
				setPressed(false)
				hp.onMouseUp()
			end,
			[React.Event.Activated] = function()
				if not p.disabled and p.onClick then
					p.onClick()
				end
			end,
		}, {
			Corner = Ui.corner(theme.Radius.btn),
			Sheen = Ui.sheen(0.16),
			Row = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
				List = Ui.list("x", 6),
				Icon = if p.icon then e(Icon, { name = p.icon, size = ts + 4, order = 1 }) else nil,
				Label = Ui.text({
					text = p.text,
					size = ts,
					stroke = theme.Stroke.text,
					autoX = true,
					order = 2,
					transparency = if p.disabled then 0.25 else 0,
				}),
			}),
		}),
	})
end

return GameButton
