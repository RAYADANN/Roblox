--!strict
-- Атомы экранов матча: текст с обводкой, слот иконки, плашка, клавиша. Все размеры — design px через layout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

local Atoms = {}

export type TextProps = {
	text: any, -- string | binding
	size: number?, -- design px (tokens.Text)
	font: Enum.Font?,
	color: any?,
	stroke: number?, -- design px, 0 — без обводки
	strokeColor: Color3?,
	transparency: any?, -- number | binding
	xAlign: Enum.TextXAlignment?,
	position: any?,
	anchor: Vector2?,
	box: UDim2?, -- без box — AutomaticSize XY
	order: number?,
	z: number?,
	gradient: ColorSequence?, -- вертикальный градиент заливки текста
}

function Atoms.Text(props: TextProps): React.Node
	local layout = useLayout()
	local stroke = props.stroke or tokens.Size.stroke
	local transparency = props.transparency or 0
	return e("TextLabel", {
		Text = props.text,
		TextSize = layout.text(props.size or tokens.Text.body),
		Font = props.font or tokens.Font.display,
		TextColor3 = props.color or tokens.Colors.white,
		TextTransparency = transparency,
		TextXAlignment = props.xAlign or Enum.TextXAlignment.Center,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = props.box or UDim2.fromOffset(0, 0),
		AutomaticSize = if props.box then Enum.AutomaticSize.None else Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.order,
		ZIndex = props.z,
	}, {
		Stroke = if stroke > 0
			then e("UIStroke", {
				Color = props.strokeColor or tokens.Colors.stroke,
				Thickness = layout.px(stroke),
				Transparency = transparency,
				LineJoinMode = Enum.LineJoinMode.Round,
			})
			else nil,
		Gradient = if props.gradient then e("UIGradient", { Color = props.gradient, Rotation = 90 }) else nil,
	})
end

export type IconProps = {
	icon: string, -- ключ UiConfig.Icons
	size: number, -- design px (квадрат) или sizeXY
	sizeXY: Vector2?,
	position: any?,
	anchor: Vector2?,
	color: any?,
	transparency: any?,
	rotation: any?,
	order: number?,
	z: number?,
}

-- Слот иконки: ImageLabel с id из UiConfig.Icons. Пустой id — пустой слот (картинку даёт Daniil).
function Atoms.Icon(props: IconProps): React.Node
	local layout = useLayout()
	local w = if props.sizeXY then props.sizeXY.X else props.size
	local h = if props.sizeXY then props.sizeXY.Y else props.size
	local icons = UiConfig.Icons :: { [string]: string }
	return e("ImageLabel", {
		Name = "Icon_" .. props.icon,
		Image = icons[props.icon] or "",
		ImageColor3 = props.color or tokens.Colors.white,
		ImageTransparency = props.transparency or 0,
		Rotation = props.rotation or 0,
		ScaleType = Enum.ScaleType.Fit,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(layout.px(w), layout.px(h)),
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.order,
		ZIndex = props.z,
	})
end

function Atoms.hasIcon(key: string): boolean
	local icons = UiConfig.Icons :: { [string]: string }
	local id = icons[key]
	return id ~= nil and id ~= ""
end

-- Скругление + внутренние отступы (design px).
function Atoms.corner(layout: any, radius: number?): React.Node
	return e("UICorner", { CornerRadius = UDim.new(0, layout.px(radius or tokens.Size.radius)) })
end

function Atoms.padding(layout: any, x: number, y: number?): React.Node
	local px = UDim.new(0, layout.px(x))
	local py = UDim.new(0, layout.px(y or x))
	return e("UIPadding", { PaddingLeft = px, PaddingRight = px, PaddingTop = py, PaddingBottom = py })
end

function Atoms.row(layout: any, gap: number, valign: Enum.VerticalAlignment?, halign: Enum.HorizontalAlignment?): React.Node
	return e("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, layout.px(gap)),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = valign or Enum.VerticalAlignment.Center,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
	})
end

function Atoms.column(layout: any, gap: number, halign: Enum.HorizontalAlignment?): React.Node
	return e("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, layout.px(gap)),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Center,
	})
end

-- Клавиша-подсказка: тёмный квадрат с буквой (активная — золото).
-- ВАЖНО: проп называется cap, а не key — React забирает key себе (в props его нет → TextLabel «Label»).
function Atoms.KeyCap(props: { cap: string, active: boolean?, order: number? }): React.Node
	local layout = useLayout()
	local active = props.active == true
	return e("Frame", {
		BackgroundColor3 = if active then tokens.Colors.gold else tokens.Colors.plate,
		BackgroundTransparency = if active then 0 else tokens.Alpha.plate,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(layout.px(tokens.Size.keyCap), layout.px(tokens.Size.keyCap)),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.order,
	}, {
		Corner = Atoms.corner(layout, 6),
		Pad = e("UIPadding", {
			PaddingLeft = UDim.new(0, layout.px(6)),
			PaddingRight = UDim.new(0, layout.px(6)),
		}),
		List = Atoms.row(layout, 0, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		Label = e(Atoms.Text, {
			text = props.cap,
			size = tokens.Text.small,
			font = tokens.Font.body,
			color = if active then tokens.Colors.ink else tokens.Colors.white,
			stroke = 0,
		}),
	})
end

-- Аватар игрока (миниатюра Roblox по userId; бот — первая буква имени).
function Atoms.avatarImage(userId: number): string
	if userId > 0 then
		return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
	end
	return ""
end

return Atoms
