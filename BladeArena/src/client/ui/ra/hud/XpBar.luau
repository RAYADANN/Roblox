--!strict
-- RA C8: полоса LEVEL / XP с кейсом (низ-центр). Таблетка 440×40, тёмная обводка 3, заливка — градиент цвета
-- кейса-награды следующего уровня, пустая часть #1A1D24. «LEVEL N» 19 слева, «x / y XP» 14 справа,
-- 3D-кейс 64 поверх правого края + подпись кейса 11. +XP: заливка доезжает за 0,2 с Quad Out.
-- Level up: заливка полная в новом цвете + свечение 0,35 с → белая вспышка 0,07 с → спад к реальному.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LevelLogic = require(script.Parent.Parent.Parent.arena.LevelLogic)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

export type Props = {
	level: number,
	xp: number,
	need: number,
	levelUpAt: number,
	clock: any,
	width: number,
	position: UDim2,
}

local function XpBar(props: Props)
	local W, Hh = props.width, 44 -- RA: 4 % высоты экрана
	local frac = math.clamp(props.xp / math.max(1, props.need), 0, 1)
	local fill, fillM = Kit.Motion.useMotor(frac)
	React.useEffect(function()
		local since = os.clock() - props.levelUpAt
		if since < 0.5 then
			-- level up: полная → (0,35 с) → вспышка 0,07 → спад 0,1
			Kit.Motion.set(fillM, 1)
			local th = task.delay(math.max(0, 0.42 - since), function()
				Kit.Motion.to(fillM, frac, 0.1)
			end)
			return function()
				task.cancel(th)
			end
		end
		Kit.Motion.to(fillM, frac, 0.2)
		return nil
	end, { props.xp, props.level, props.need } :: { any })

	local caseKey = LevelLogic.caseFor(props.level)
	local case = LevelLogic.Cases[caseKey]
	local lu = props.levelUpAt
	local whiteFlash = props.clock:map(function(now: number)
		local a = now - lu
		return if a >= 0.35 and a < 0.42 then 0 else 1
	end)
	local glow = props.clock:map(function(now: number)
		local a = now - lu
		if a >= 0 and a < 0.5 then
			return 0.25 + 0.75 * HudKit.ease(a / 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		return 1
	end)

	return e("Frame", {
		Name = "XpBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = props.position,
		Size = UDim2.fromOffset(W, Hh),
		BackgroundColor3 = C.xpEmpty,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Stroke = e("UIStroke", { Color = C.outline, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Glow = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 120, 1, 90),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.glow,
			ImageColor3 = case.fillA,
			ImageTransparency = glow,
			ZIndex = 0,
		}),
		Fill = e("Frame", {
			Size = fill:map(function(f: number)
				return UDim2.new(math.max(f, 0.001), 0, 1, 0)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(case.fillA, case.fillB) }),
			Shine = e("Frame", {
				Position = UDim2.fromOffset(10, 4),
				Size = UDim2.new(1, -20, 0, 7),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
			White = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = whiteFlash,
				BorderSizePixel = 0,
				ZIndex = 3,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
		Level = e(HudKit.Text, {
			text = `LEVEL {props.level}`,
			size = 19,
			stroke = 2.5,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.new(0, 16, 0.5, 0),
			z = 4,
		}),
		Xp = e(HudKit.Text, {
			text = `{props.xp} / {props.need} XP`,
			size = 14,
			stroke = 2,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -62, 0.5, 0),
			z = 4,
		}),
		Case = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -16, 0.5, -6),
			Size = UDim2.fromOffset(66, 66),
			BackgroundTransparency = 1,
			Image = (Tokens.Icon :: any)[case.icon],
			ZIndex = 5,
		}),
		CaseName = e(HudKit.Text, {
			text = case.name,
			size = 12,
			stroke = 2,
			anchor = Vector2.new(0.5, 0),
			position = UDim2.new(1, -16, 1, 4),
			z = 5,
		}),
	})
end

return XpBar
