--!strict
-- B8. Контролы настроек: Segmented (до 3 вариантов: выбранный — белая пилюля + зелёная полоска) и
-- Toggle OFF/ON (по 120×44; ON — зелёная пилюля, OFF — белая).
-- Motion (ui-polish 22.11, токены — kit/Motion): ОДНА пилюля переезжает между вариантами (Quint Out, Motion.D.toggle),
-- на полпути слегка тянется по ширине (как iOS), цвет пилюли и цвет текста перетекают; нажатие — пружина.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Sfx = require(script.Parent.Sfx)
local e = React.createElement

local GREEN_TOP = Color3.fromHex("#86EC3E")
local GREEN_BOT = Color3.fromHex("#5ED21E")
local GREEN_TEXT = Color3.fromHex("#1E3A0E")
local WHITE_BOT = Color3.fromHex("#F2F3F6")
local LABEL_SIZE = 16 -- RA: прописная 9 px (кадр 1009) → 9 / 0,56

-- Пилюля, которая едет к позиции pos (0..n-1). colorOf(pos) — цвет пилюли (верх, низ) на дробной позиции.
local function usePill(index: number)
	local pos, posM = Motion.useMotor(index)
	React.useEffect(function()
		Motion.to(posM, index, Motion.D.toggle, Motion.Curve.out[1], Motion.Curve.out[2])
	end, { index })
	return pos
end

-- Подпись поверх пилюли: цвет текста зависит от того, насколько пилюля накрывает этот вариант.
local function Label(p: { text: string, i: number, pos: any, w: number, h: number, onText: Color3, onClick: () -> (), press: any })
	return e("TextButton", {
		Name = "Seg_" .. p.text,
		Position = UDim2.fromOffset((p.i - 1) * p.w, 0),
		Size = UDim2.fromOffset(p.w, p.h),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
		[React.Event.MouseButton1Down] = function()
			Motion.press(p.press, 0.95)
		end,
		[React.Event.MouseButton1Up] = function()
			Motion.release(p.press, 1)
		end,
		[React.Event.MouseLeave] = function()
			Motion.release(p.press, 1)
		end,
		[React.Event.Activated] = p.onClick,
	}, {
		T = e("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = p.text,
			TextSize = LABEL_SIZE,
			TextColor3 = p.pos:map(function(v: number)
				local cover = math.clamp(1 - math.abs(v - (p.i - 1)), 0, 1)
				return Tokens.C.white:Lerp(p.onText, cover)
			end),
			ZIndex = 3,
		}),
	})
end

local Toggle = {}

export type SegmentedProps = {
	options: { string },
	selected: number,
	onChange: (i: number) -> (),
	segSize: Vector2?,
	layoutOrder: number?,
	position: UDim2?,
}

function Toggle.Segmented(props: SegmentedProps)
	local s = props.segSize or Vector2.new(132, 44)
	local pos = usePill(props.selected - 1)
	local sc, scM = Motion.useMotor(1)
	local kids: { [string]: any } = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Pill = e("Frame", {
			Name = "Pill",
			Position = pos:map(function(v: number)
				return UDim2.fromOffset(v * s.X, 0)
			end),
			Size = UDim2.fromOffset(s.X, s.Y),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			Scale = e("UIScale", { Scale = sc }),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), WHITE_BOT) }),
			Bar = e("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -5),
				Size = UDim2.fromOffset(34, 4),
				BackgroundColor3 = Tokens.C.tabBar,
				BorderSizePixel = 0,
				ZIndex = 4,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
	}
	for i, o in ipairs(props.options) do
		kids["S" .. i] = e(Label, {
			text = o,
			i = i,
			pos = pos,
			w = s.X,
			h = s.Y,
			onText = Tokens.C.textDark,
			press = scM,
			onClick = function()
				Sfx.tab()
				props.onChange(i)
			end,
		})
	end
	return e("Frame", {
		Name = "Segmented",
		Size = UDim2.fromOffset(s.X * #props.options, s.Y),
		Position = props.position,
		BackgroundColor3 = Tokens.C.segBg,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
	}, kids)
end

export type ToggleProps = {
	on: boolean,
	onChange: (on: boolean) -> (),
	layoutOrder: number?,
	position: UDim2?,
}

function Toggle.OnOff(props: ToggleProps)
	local s = Vector2.new(120, 44)
	local pos = usePill(if props.on then 1 else 0)
	local sc, scM = Motion.useMotor(1)
	return e("Frame", {
		Name = "OnOff",
		Size = UDim2.fromOffset(s.X * 2, s.Y),
		Position = props.position,
		BackgroundColor3 = Tokens.C.segBg,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		-- пилюля: едет OFF→ON, на полпути тянется на 14 % (iOS), цвет белый → зелёный
		Pill = e("Frame", {
			Name = "Pill",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = pos:map(function(v: number)
				return UDim2.fromOffset(s.X * (v + 0.5), s.Y / 2)
			end),
			Size = pos:map(function(v: number)
				local stretch = 1 + 0.14 * math.sin(math.clamp(v, 0, 1) * math.pi)
				return UDim2.fromOffset(s.X * stretch, s.Y)
			end),
			BackgroundColor3 = pos:map(function(v: number)
				return Color3.new(1, 1, 1):Lerp(GREEN_TOP, math.clamp(v, 0, 1))
			end),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			Scale = e("UIScale", { Scale = sc }),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			-- вертикальный объём: низ темнее (умножение), у зелёной — к #5ED21E
			Grad = e("UIGradient", {
				Rotation = 90,
				Color = pos:map(function(v: number)
					-- низ: у белой — #F2F3F6, у зелёной — #5ED21E (множитель к цвету верха)
					local greenMul = Color3.new(GREEN_BOT.R / GREEN_TOP.R, GREEN_BOT.G / GREEN_TOP.G, math.min(1, GREEN_BOT.B / math.max(GREEN_TOP.B, 0.01)))
					return ColorSequence.new(Color3.new(1, 1, 1), WHITE_BOT:Lerp(greenMul, math.clamp(v, 0, 1)))
				end),
			}),
		}),
		Off = e(Label, {
			text = "OFF",
			i = 1,
			pos = pos,
			w = s.X,
			h = s.Y,
			onText = Tokens.C.textDark,
			press = scM,
			onClick = function()
				Sfx.toggle(false)
				props.onChange(false)
			end,
		}),
		On = e(Label, {
			text = "ON",
			i = 2,
			pos = pos,
			w = s.X,
			h = s.Y,
			onText = GREEN_TEXT,
			press = scM,
			onClick = function()
				Sfx.toggle(true)
				props.onChange(true)
			end,
		}),
	})
end

return Toggle
