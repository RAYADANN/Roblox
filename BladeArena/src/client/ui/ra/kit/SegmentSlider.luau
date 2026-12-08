--!strict
-- B8. Слайдер-сегменты: [−] серая 44 + N делений (14 у прицела, 20 у звука) #3AA8FF / пустые #2A2D35
-- + [+] + значение в тёмной коробке 80×40. Клик по делению ставит значение.
-- Motion (ui-polish 22.11): один «уровень» плавно едет от старого значения к новому (Quint Out, Motion.D.fill + волна
-- Motion.D.fillStagger на деление) — деления заливаются по очереди, цвет перетекает, число в коробке докручивается.
-- RA: прицел — деление 15 × 26, шаг 18,5; звук — 10 × 26, шаг 14 (кадр 1009).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Button = require(script.Parent.Button)
local e = React.createElement

export type Props = {
	steps: number,
	value: number, -- 0..steps
	onChange: (v: number) -> (),
	format: ((v: number) -> string)?,
	segW: number?,
	gap: number?,
	layoutOrder: number?,
	position: UDim2?,
}

local function Cell(p: { level: any, w: number, h: number, i: number, onClick: () -> () })
	local fill = p.level:map(function(v: number): number
		return math.clamp(v - (p.i - 1), 0, 1)
	end)
	return e("TextButton", {
		Name = "Cell" .. p.i,
		Size = UDim2.fromOffset(p.w, p.h),
		BackgroundColor3 = fill:map(function(v: number)
			return Tokens.C.sliderOff:Lerp(Tokens.C.sliderOn, v)
		end),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = p.i,
		[React.Event.Activated] = p.onClick,
	}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 3) }) })
end

local function SegmentSlider(props: Props)
	local segW = props.segW or 10
	local gap = props.gap or 4
	local level, levelM = Motion.useMotor(props.value)
	local prev = React.useRef(props.value)
	React.useEffect(function()
		local d = math.abs(props.value - (prev.current :: number))
		prev.current = props.value
		Motion.to(levelM, props.value, Motion.D.fill + Motion.D.fillStagger * d, Motion.Curve.out[1], Motion.Curve.out[2])
	end, { props.value })
	local cells: { [string]: any } = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i = 1, props.steps do
		cells["C" .. i] = e(Cell, {
			level = level,
			w = segW,
			h = 26,
			i = i,
			onClick = function()
				props.onChange(if props.value == i then i - 1 else i)
			end,
		})
	end
	local fmt = props.format or function(v: number): string
		return tostring(math.floor(v / props.steps * 100 + 0.5)) .. "%"
	end
	local barW = props.steps * segW + (props.steps - 1) * gap

	return e("Frame", {
		Name = "SegmentSlider",
		Size = UDim2.fromOffset(44 + 12 + barW + 12 + 44 + 14 + 80, 48),
		Position = props.position,
		BackgroundTransparency = 1,
		LayoutOrder = props.layoutOrder,
	}, {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Minus = e(Button, {
			variant = "grey",
			size = Vector2.new(44, 46),
			text = "–",
			textSize = 22,
			layoutOrder = 1,
			radius = 8,
			onClick = function()
				props.onChange(math.max(0, props.value - 1))
			end,
		}),
		Bar = e("Frame", {
			Size = UDim2.fromOffset(barW, 28),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
		}, cells),
		Plus = e(Button, {
			variant = "grey",
			size = Vector2.new(44, 46),
			text = "+",
			textSize = 22,
			layoutOrder = 3,
			radius = 8,
			onClick = function()
				props.onChange(math.min(props.steps, props.value + 1))
			end,
		}),
		Value = e("TextLabel", {
			Size = UDim2.fromOffset(80, 40),
			BackgroundColor3 = Tokens.C.valueBox,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			FontFace = Tokens.Font.ExtraBold,
			Text = level:map(function(v: number): string
				return fmt(math.floor(v + 0.5)) -- число докручивается вместе с заливкой
			end),
			TextSize = 18,
			TextColor3 = Tokens.C.white,
			LayoutOrder = 4,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }) }),
	})
end

return SegmentSlider
