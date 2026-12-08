--!strict
-- Карточка предмета: фон цвета редкости (светлее сверху), иконка/рендер, название и редкость
-- крупно белым с обводкой. Бейдж сверху (EQUIPPED / OWNED / NEW / шанс %). Кликабельна.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local Ui = require(script.Parent.Ui)
local WeaponView = require(script.Parent.WeaponView)

local e = React.createElement

export type Props = {
	name: string,
	itemId: string?, -- id скина: показать 3D-модель
	rarity: string,
	icon: string,
	width: number,
	height: number,
	badge: string?, -- текст бейджа в правом верхнем углу
	badgeColor: Color3?,
	big: string?, -- крупная строка поверх иконки снизу (шанс «32.5%»)
	selected: boolean?,
	subtitle: string?, -- вместо названия редкости (например «TECHNIQUE»)
	dimmed: boolean?,
	order: number?,
	onClick: (() -> ())?,
}

local function ItemCard(p: Props): React.Node
	local r = theme.Rarity[p.rarity] or theme.Rarity.Common
	local scale, hp = useHoverPress({ hoverScale = 1.03, pressScale = 0.96, disabled = p.onClick == nil })
	local iconSize = math.min(p.width - 24, p.height - 64)

	return e("TextButton", {
		Name = "Card_" .. p.name,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = r.fill,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(p.width, p.height),
		LayoutOrder = p.order,
		[React.Event.MouseEnter] = hp.onMouseEnter,
		[React.Event.MouseLeave] = hp.onMouseLeave,
		[React.Event.MouseButton1Down] = hp.onMouseDown,
		[React.Event.MouseButton1Up] = hp.onMouseUp,
		[React.Event.Activated] = p.onClick :: any,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = Ui.corner(theme.Radius.card),
		Sheen = Ui.sheen(0.32),
		Edge = Ui.stroke(if p.selected then theme.Colors.white else r.dark, if p.selected then 4 else 3),
		Icon = e(WeaponView, {
			id = p.itemId or "",
			icon = p.icon,
			size = iconSize,
			anchor = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, 10),
			transparency = if p.dimmed then 0.5 else 0,
		}),
		Big = if p.big
			then Ui.text({
				text = p.big,
				size = theme.TextSize.large,
				color = theme.Colors.yellow,
				stroke = theme.Stroke.textBig,
				boxSize = UDim2.new(1, 0, 0, 30),
				anchor = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, -52),
				z = 3,
			})
			else nil,
		Name = Ui.text({
			text = p.name,
			size = theme.TextSize.small,
			stroke = theme.Stroke.text,
			boxSize = UDim2.new(1, -12, 0, 20),
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -26),
			z = 3,
		}),
		Rarity = Ui.text({
			text = p.subtitle or r.label,
			size = theme.TextSize.tiny,
			color = theme.Colors.white,
			stroke = theme.Stroke.text,
			strokeColor = r.dark,
			boxSize = UDim2.new(1, -12, 0, 16),
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -8),
			z = 3,
		}),
		Badge = if p.badge
			then e("Frame", {
				BackgroundColor3 = p.badgeColor or theme.Colors.green,
				BorderSizePixel = 0,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 20),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -6, 0, 6),
				ZIndex = 4,
			}, {
				Corner = Ui.corner(UDim.new(0, 6)),
				Edge = Ui.stroke(theme.Colors.ink, 2),
				Pad = Ui.pad(0, 6),
				List = Ui.list("x", 0),
				T = Ui.text({ text = p.badge, size = theme.TextSize.tiny, stroke = 1.5, autoX = true, z = 5 }),
			})
			else nil,
		Dim = if p.dimmed
			then e("Frame", {
				BackgroundColor3 = theme.Colors.dim,
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
			}, { Corner = Ui.corner(theme.Radius.card) })
			else nil,
	})
end

return ItemCard
