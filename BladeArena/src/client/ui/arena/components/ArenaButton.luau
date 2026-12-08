--!strict
-- Большая кнопка RA (RESPAWN зелёная, LOBBY серая): градиент светлый→основной, белый жирный текст,
-- сжатие при нажатии, подсветка при наведении. label/sub/color/enabled могут быть binding.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	label: any, -- string | binding
	sub: any?, -- маленькая строка справа (отсчёт «2.1»)
	variant: ("green" | "grey")?,
	dimmed: any?, -- boolean | binding: «ещё нельзя» (тусклая, но нажатие доходит до onPress — проверяет вызывающий)
	width: number?, -- design px
	height: number?,
	order: number?,
	modal: boolean?, -- освобождает курсор от захвата камеры, пока кнопка видна
	onPress: () -> (),
	z: number?,
}

local function ArenaButton(props: Props): React.Node
	local layout = useLayout()
	local scaleRef = React.useRef(nil :: UIScale?)
	local variant = props.variant or "green"
	local base = if variant == "green" then tokens.Colors.green else tokens.Colors.grey
	local hi = if variant == "green" then tokens.Colors.greenHi else tokens.Colors.greyHi
	local dimmed = props.dimmed or false
	local function mapDim(fn: (boolean) -> any): any
		if type(dimmed) == "boolean" then
			return fn(dimmed)
		end
		return (dimmed :: any):map(fn)
	end

	return e("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Modal = props.modal == true,
		BackgroundColor3 = mapDim(function(d: boolean)
			return if d then tokens.Colors.greenDim else base
		end),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(
			layout.touch(props.width or tokens.Size.buttonW),
			layout.touch(props.height or tokens.Size.button)
		),
		LayoutOrder = props.order,
		ZIndex = props.z,
		[React.Event.Activated] = function()
			props.onPress()
		end,
		[React.Event.MouseButton1Down] = function()
			Motion.press(scaleRef.current, true)
		end,
		[React.Event.MouseButton1Up] = function()
			Motion.press(scaleRef.current, false)
		end,
		[React.Event.MouseLeave] = function()
			Motion.press(scaleRef.current, false)
		end,
	}, {
		Scale = e("UIScale", { ref = scaleRef }),
		Corner = Atoms.corner(layout, 12),
		Gradient = e("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.82, 0.82, 0.82)),
		}),
		Stroke = e("UIStroke", {
			Color = hi,
			Thickness = layout.px(2),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = mapDim(function(d: boolean)
				return if d then 0.8 else 0.2
			end),
		}),
		Label = e(Atoms.Text, {
			text = props.label,
			size = tokens.Text.h3,
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			transparency = mapDim(function(d: boolean)
				return if d then 0.35 else 0
			end),
		}),
		Sub = if props.sub
			then e(Atoms.Text, {
				text = props.sub,
				size = tokens.Text.body,
				position = UDim2.new(1, -layout.px(12), 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = tokens.Colors.white,
			})
			else nil,
	})
end

return ArenaButton
