--!strict
-- B0. Валютная плашка: [3D-монета 56][число ExtraBold 24 в тёмной таблетке, подчёркивание 4 px жёлтое]
-- [3D-гем][число, подчёркивание красное][зелёный квадрат «+» 36].
-- Изменение числа: докрутка 0,45 с Quad Out + пульс 1,12 → 1.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Button = require(script.Parent.Button)
local e = React.createElement

type ChipProps = {
	icon: string,
	value: number,
	line: Color3,
	width: number,
	withPlus: boolean,
	onPlus: (() -> ())?,
	layoutOrder: number,
}

local function Chip(p: ChipProps)
	local num, numM = Motion.useMotor(p.value)
	local pulse, pulseM = Motion.useMotor(1)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		Motion.to(numM, p.value, Motion.D.count)
		Motion.springFrom(pulseM, 1.12, 1, "pop")
	end, { p.value })

	local H = 44
	return e("Frame", {
		Name = "Chip",
		Size = UDim2.fromOffset(p.width, 60),
		BackgroundTransparency = 1,
		LayoutOrder = p.layoutOrder,
	}, {
		Pill = e("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.new(1, -24, 0, H),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Tokens.C.pillTop, Tokens.C.pillBot) }),
			Line = e("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 14, 1, 0),
				Size = UDim2.new(1, -20, 0, 4),
				BackgroundColor3 = p.line,
				BorderSizePixel = 0,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
			Num = e("TextLabel", {
				Position = UDim2.fromOffset(34, 0),
				Size = UDim2.new(1, if p.withPlus then -34 - 50 else -34 - 16, 1, -2),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.ExtraBold,
				Text = num:map(function(v: number)
					return Tokens.comma(v)
				end),
				TextSize = 32, -- RA: цифры 18 px из 1009 → 32 (окна ×1080/1009; в лобби плашка ×1,09 → 35) — не мельче RA (ui-polish)
				TextColor3 = Tokens.C.white,
				TextXAlignment = if p.withPlus then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
			}, { Scale = e("UIScale", { Scale = pulse }) }),
			Plus = if p.withPlus
				then e(Button, {
					variant = "green",
					size = Vector2.new(38, 38),
					text = "+",
					textSize = 24,
					radius = 7,
					lip = 3,
					anchorPoint = Vector2.new(1, 0.5),
					position = UDim2.new(1, -4, 0.5, 0),
					onClick = p.onPlus,
				})
				else nil,
		}),
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -4, 0.5, 0),
			Size = UDim2.fromOffset(62, 62),
			BackgroundTransparency = 1,
			Image = p.icon,
			ZIndex = 2,
		}, { Scale = e("UIScale", { Scale = pulse }) }),
	})
end

export type Props = {
	coins: number,
	gems: number,
	onPlus: (() -> ())?,
	position: UDim2?,
	anchorPoint: Vector2?,
}

local function CurrencyBar(props: Props)
	return e("Frame", {
		Name = "CurrencyBar",
		Size = UDim2.fromOffset(176 + 14 + 156, 60),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
	}, {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Coins = e(Chip, { icon = Tokens.Icon.coin, value = props.coins, line = Tokens.C.coinLine, width = 176, withPlus = false, layoutOrder = 1 }),
		Gems = e(Chip, {
			icon = Tokens.Icon.gem,
			value = props.gems,
			line = Tokens.C.gemLine,
			width = 156,
			withPlus = true,
			onPlus = props.onPlus,
			layoutOrder = 2,
		}),
	})
end

return CurrencyBar
