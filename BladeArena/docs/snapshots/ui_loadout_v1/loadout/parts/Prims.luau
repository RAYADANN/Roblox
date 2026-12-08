--!strict
-- Примитивы Loadout в design px холста (масштаб — общий UIScale экрана, здесь px не пересчитываются).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local T = require(script.Parent.Parent.LoadoutTokens)

local e = React.createElement

local Prims = {}

export type TextProps = {
	text: string,
	size: number,
	font: Font?,
	color: Color3?,
	stroke: number?, -- толщина обводки, 0/nil — без
	shadow: boolean?, -- мягкая тень под крупным текстом (заголовок, имя)
	x: Enum.TextXAlignment?,
	pos: UDim2?,
	anchor: Vector2?,
	box: UDim2?,
	z: number?,
	order: number?,
	transparency: number?,
}

function Prims.Text(p: TextProps): React.Node
	return e("TextLabel", {
		Text = p.text,
		TextSize = p.size,
		FontFace = p.font or T.Font.bold,
		TextColor3 = p.color or T.Colors.white,
		TextTransparency = p.transparency or 0,
		TextXAlignment = p.x or Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = p.box or UDim2.fromOffset(0, 0),
		AutomaticSize = if p.box then Enum.AutomaticSize.None else Enum.AutomaticSize.XY,
		Position = p.pos,
		AnchorPoint = p.anchor,
		ZIndex = p.z,
		LayoutOrder = p.order,
	}, {
		Stroke = if p.stroke and p.stroke > 0
			then e("UIStroke", {
				Color = T.Colors.stroke,
				Thickness = p.stroke,
				Transparency = if p.shadow then 0.25 else 0,
				LineJoinMode = Enum.LineJoinMode.Round,
			})
			else nil,
	})
end

-- Слот иконки: пустой id — пустой ImageLabel (картинку даёт Daniil).
function Prims.Icon(p: { key: string?, image: string?, size: Vector2, pos: UDim2?, anchor: Vector2?, z: number?, color: Color3?, order: number? }): React.Node
	local image = p.image or (if p.key then T.Icons[p.key] else nil) or ""
	return e("ImageLabel", {
		Name = "Icon_" .. (p.key or "img"),
		Image = image,
		ImageColor3 = p.color or T.Colors.white,
		ScaleType = Enum.ScaleType.Fit,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		Position = p.pos,
		AnchorPoint = p.anchor,
		ZIndex = p.z,
		LayoutOrder = p.order,
	})
end

function Prims.corner(r: number): React.Node
	return e("UICorner", { CornerRadius = UDim.new(0, r) })
end

function Prims.stroke(color: Color3, thickness: number, transparency: number?): React.Node
	return e("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Нажатие: сжатие 0.93 → отскок (ref на UIScale). Наведение: 1.03.
function Prims.press(scale: UIScale?, to: number)
	if not scale then
		return
	end
	local info = if to < 1
		then TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		else TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(scale, info, { Scale = to }):Play()
end

export type ButtonProps = {
	size: Vector2,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3,
	hi: Color3?, -- светлый верх градиента и обводка
	edge: Color3?,
	radius: number?,
	onPress: () -> (),
	z: number?,
	order: number?,
	children: { [string]: any }?,
	hover: number?, -- масштаб при наведении (по умолчанию 1.03)
	name: string?,
	clear: boolean?, -- прозрачная кнопка (док): без заливки и обводки
}

-- Кнопка RA: заливка + светлый верх (градиент), обводка, сжатие при нажатии, подъём при наведении.
function Prims.Button(p: ButtonProps): React.Node
	local scaleRef = React.useRef(nil :: UIScale?)
	local hovering = React.useRef(false)
	local kids: { [string]: any } = {
		Scale = e("UIScale", { ref = scaleRef }),
		Corner = Prims.corner(p.radius or 8),
		Stroke = if p.clear then nil else Prims.stroke(p.edge or p.hi or p.color, 1.5, 0.1),
		Gradient = if p.hi
			then e("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(p.hi, p.color),
				Transparency = NumberSequence.new(0),
			})
			else nil,
	}
	for k, v in p.children or {} do
		kids[k] = v
	end
	return e("TextButton", {
		Name = p.name,
		Text = "",
		AutoButtonColor = false,
		Modal = true,
		BackgroundColor3 = if p.hi then Color3.new(1, 1, 1) else p.color,
		BackgroundTransparency = if p.clear then 1 else 0,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		Position = p.pos,
		AnchorPoint = p.anchor,
		ZIndex = p.z,
		LayoutOrder = p.order,
		[React.Event.Activated] = function()
			p.onPress()
		end,
		[React.Event.MouseButton1Down] = function()
			Prims.press(scaleRef.current, 0.93)
		end,
		[React.Event.MouseButton1Up] = function()
			Prims.press(scaleRef.current, if hovering.current then (p.hover or 1.03) else 1)
		end,
		[React.Event.MouseEnter] = function()
			hovering.current = true
			Prims.press(scaleRef.current, p.hover or 1.03)
		end,
		[React.Event.MouseLeave] = function()
			hovering.current = false
			Prims.press(scaleRef.current, 1)
		end,
	}, kids)
end

return Prims
