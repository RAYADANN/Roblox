--!strict
-- Столбик меню у левого края по центру высоты (MM2 / Grow a Garden / Blade Ball):
-- цветные «сочные» квадраты с иконкой и подписью с обводкой. Бейдж «!» — есть что открыть.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)

local e = React.createElement

local TILE = 84
local DEPTH = 5

export type Item = { id: string, label: string, icon: string, color: string, badge: boolean? }

local function Tile(p: { item: Item, order: number, onClick: () -> () }): React.Node
	local it = p.item
	local style = theme.Button[it.color]
	local scale, hp = useHoverPress({ hoverScale = 1.06, pressScale = 0.92 })
	local pressed, setPressed = React.useState(false)
	local d = if pressed then 1 else DEPTH
	return e("Frame", {
		Name = "Menu_" .. it.id,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(TILE, TILE + DEPTH),
		LayoutOrder = p.order,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Base = e("Frame", {
			BackgroundColor3 = style.dark,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, DEPTH),
			Size = UDim2.fromOffset(TILE, TILE),
		}, { Corner = Ui.corner(theme.Radius.btn), Edge = Ui.stroke(theme.Colors.ink, 2) }),
		Face = e("TextButton", {
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = style.fill,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, DEPTH - d),
			Size = UDim2.fromOffset(TILE, TILE),
			[React.Event.MouseEnter] = hp.onMouseEnter,
			[React.Event.MouseLeave] = function()
				setPressed(false)
				hp.onMouseLeave()
			end,
			[React.Event.MouseButton1Down] = function()
				setPressed(true)
				hp.onMouseDown()
			end,
			[React.Event.MouseButton1Up] = function()
				setPressed(false)
				hp.onMouseUp()
			end,
			[React.Event.Activated] = p.onClick,
		}, {
			Corner = Ui.corner(theme.Radius.btn),
			Sheen = Ui.sheen(0.22),
			Icon = e(Icon, { name = it.icon, size = 48, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 7) }),
			Label = Ui.text({
				text = it.label,
				size = theme.TextSize.tiny,
				stroke = theme.Stroke.text,
				boxSize = UDim2.new(1, 0, 0, 20),
				position = UDim2.new(0, 0, 1, -24),
				z = 3,
			}),
			Badge = if it.badge
				then e("Frame", {
					BackgroundColor3 = theme.Colors.red,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -4, 0, 4),
					Size = UDim2.fromOffset(24, 24),
					ZIndex = 4,
				}, {
					Corner = Ui.corner(UDim.new(0, 6)),
					Edge = Ui.stroke(theme.Colors.white, 2),
					T = Ui.text({ text = "!", size = theme.TextSize.body, stroke = 1.5, z = 5 }),
				})
				else nil,
		}),
	})
end

export type Props = { items: { Item }, onOpen: (id: string) -> () }

local function MenuColumn(p: Props): React.Node
	local kids: { [string]: React.Node } = {
		List = Ui.list("y", 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
	}
	for i, it in p.items do
		kids[it.id] = e(Tile, {
			item = it,
			order = i,
			onClick = function()
				p.onOpen(it.id)
			end,
		})
	end
	return e("Frame", {
		Name = "MenuColumn",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.fromOffset(TILE + 10, (TILE + DEPTH + 10) * #p.items),
	}, kids)
end

return MenuColumn
