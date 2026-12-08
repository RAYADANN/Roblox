--!strict
-- RA C6 «огонь серии» (слева по центру): 3D-огонь + «×N» Heavy 28. Появление на 2-м убийстве подряд:
-- scale 0,5 → 1,15 → 1 за 0,17 с (Back Out) + тёплая вспышка экрана; каждое следующее — пульс 1,2 → 1 за 0,1 с.
-- В покое пламя колышется, вверх летят искры. Исчезает при смерти (рисуется только живым).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens

export type Props = { streak: number, clock: any, x: number }

local function StreakFlame(props: Props)
	local bornAt = React.useRef(os.clock())
	local bumpAt = React.useRef(-math.huge)
	local prev = React.useRef(props.streak)
	if props.streak > prev.current then
		bumpAt.current = os.clock()
	end
	prev.current = props.streak
	local born = bornAt.current

	local scale = props.clock:map(function(now: number)
		local age = now - born
		if age < 0.17 then
			local a = age / 0.17
			-- 0,5 → 1,15 (60 %) → 1
			if a < 0.6 then
				return 0.5 + 0.65 * HudKit.ease(a / 0.6)
			end
			return 1.15 - 0.15 * HudKit.ease((a - 0.6) / 0.4)
		end
		local b = now - bumpAt.current
		if b >= 0 and b < 0.1 then
			return 1.2 - 0.2 * HudKit.ease(b / 0.1)
		end
		return 1 + 0.03 * math.sin(now * 9)
	end)
	local sway = props.clock:map(function(now: number)
		return 4 * math.sin(now * 7.3) + 2 * math.sin(now * 13.1)
	end)
	local flash = props.clock:map(function(now: number)
		local age = now - born
		return if age < 0.3 then 0.8 + 0.2 * HudKit.ease(age / 0.3) else 1
	end)

	local sparks: { [string]: any } = {}
	for i = 1, 4 do
		local off = i * 0.25
		local xo = (i % 2 == 0 and 1 or -1) * (6 + i * 4)
		sparks["s" .. i] = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = props.clock:map(function(now: number)
				local t = (now * 0.9 + off) % 1
				return UDim2.new(0.5, xo + 6 * math.sin(now * 3 + i), 0.45, -60 * t)
			end),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.spark,
			ImageColor3 = Color3.fromHex("#FFC24A"),
			ImageTransparency = props.clock:map(function(now: number)
				local t = (now * 0.9 + off) % 1
				return 0.15 + 0.85 * t
			end),
			ZIndex = 2,
		})
	end

	return e(React.Fragment, nil, {
		WarmFlash = e("Frame", {
			Name = "StreakFlash",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromHex("#FF9A3A"),
			BackgroundTransparency = flash,
			BorderSizePixel = 0,
			ZIndex = 0,
		}),
		Streak = e("Frame", {
			Name = "Streak",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, props.x, 0.465, 0),
			Size = UDim2.fromOffset(84, 96),
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = scale }),
			Fire = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 0.86),
				Size = UDim2.fromOffset(78, 78),
				Rotation = sway,
				BackgroundTransparency = 1,
				Image = Tokens.Icon.fire,
				ZIndex = 1,
			}),
			Sparks = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, sparks),
			N = e(HudKit.Text, {
				text = `×{props.streak}`,
				size = 30,
				font = Tokens.Font.Heavy,
				stroke = 3,
				anchor = Vector2.new(0, 0.5),
				position = UDim2.new(1, -6, 0.62, 0),
				z = 3,
			}),
		}),
	})
end

return StreakFlame
