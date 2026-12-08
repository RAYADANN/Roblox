--!strict
-- Банк монет в матче (UI v4 fix, Daniil 22.11). В HUD матча RA отдельного счётчика нет — плашка повторяет валютную
-- плашку RA (B0, лобби 01): 3D-монета поверх тёмной таблетки #323539 → #1E2024, число ExtraBold, жёлтое подчёркивание.
-- Своё убийство: из точки «🪙 +N» под прицелом (Crosshair.COIN_GAIN_Y) вылетают монеты Tokens.Icon.coin — веер вверх
-- (0,16 с Back Out, 0,4 → 1), затем дугой в монету банка (0,5 с Quad In, 1 → 0,7) со стаггером 0,06 с.
-- Каждая долетевшая монета докручивает число на свою долю и даёт пульс 1,15 → 1 (0,18 с). Дуга всегда выше старта —
-- баннер ELIMINATED (ниже старта) не пересекается. Сумма — с сервера (KnifeKill.coins), баланс — LoadoutSync.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens

local H = 56 -- высота таблетки (RA лобби 44; Daniil 22.11: крупнее для телефона)
local ICON = 78
local POP_T = 0.16
local FLY_T = 0.5
local STAGGER = 0.06
local DELAY = 0.05
local FAN = 34 -- град между монетами веера
local FAN_R = 92

local CoinBank = {}

local function coinCount(value: number): number
	return math.clamp(math.floor(value / 2), 4, 8)
end

local function arriveAt(b: ArenaTypes.CoinBurst, i: number): number -- i = 0..n-1
	return b.at + DELAY + i * STAGGER + POP_T + FLY_T
end

local function credited(b: ArenaTypes.CoinBurst, now: number): (number, number, boolean)
	-- (зачтено монет, время последнего прилёта, весь ли залп долетел)
	local n = coinCount(b.value)
	local k, last = 0, -math.huge
	for i = 0, n - 1 do
		local t = arriveAt(b, i)
		if now >= t then
			k += 1
			last = t
		end
	end
	return math.floor(b.value * k / n + 0.5), last, k >= n
end

-- Баланс на экране: пока залп летит — «до награды» + долетевшая доля (не больше баланса с сервера)
local function shown(coins: number, bursts: { ArenaTypes.CoinBurst }, now: number): (number, number)
	local base: number? = nil
	local add = 0
	local lastArrive = -math.huge
	for _, b in bursts do
		local c, last, done = credited(b, now)
		lastArrive = math.max(lastArrive, last)
		if not done and b.before ~= nil then
			base = math.min(base or math.huge, b.before :: number)
			add += c
		end
	end
	if base == nil then
		return coins, lastArrive
	end
	return math.min(coins, (base :: number) + add), lastArrive
end

local function Coin(p: { burst: ArenaTypes.CoinBurst, i: number, n: number, from: Vector2, to: Vector2, clock: any })
	local b, i, n = p.burst, p.i, p.n
	local t0 = b.at + DELAY + i * STAGGER
	local ang = math.rad(-90 + (i - (n - 1) / 2) * FAN)
	local p1 = p.from + Vector2.new(math.cos(ang), math.sin(ang)) * (FAN_R + (i % 2) * 14)
	-- контрольная точка: сначала вверх, потом к банку — дуга не опускается ниже старта
	local ctrl = Vector2.new(p1.X + (p.to.X - p1.X) * 0.15, p.to.Y + (p1.Y - p.to.Y) * 0.05 - 30)
	local function state(now: number): (Vector2, number, number)
		local age = now - t0
		if age < 0 then
			return p.from, 0, 1
		end
		if age < POP_T then
			local a = HudKit.ease(age / POP_T, Enum.EasingStyle.Back)
			return p.from:Lerp(p1, a), 0.4 + 0.6 * a, 0
		end
		local f = (age - POP_T) / FLY_T
		if f >= 1 then
			return p.to, 0.7, 1
		end
		local u = HudKit.ease(f, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local q = (1 - u) * (1 - u) * p1 + 2 * (1 - u) * u * ctrl + u * u * p.to
		return q, 1 - 0.3 * u, 0
	end
	return e("ImageLabel", {
		Name = "FlyCoin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = p.clock:map(function(now: number)
			local q = state(now)
			return UDim2.fromOffset(q.X, q.Y)
		end),
		Size = p.clock:map(function(now: number)
			local _, s = state(now)
			return UDim2.fromOffset(62 * s, 62 * s)
		end),
		Rotation = p.clock:map(function(now: number)
			return (now - t0) * 360 * (if i % 2 == 0 then 1 else -1)
		end),
		BackgroundTransparency = 1,
		Image = Tokens.Icon.coin,
		ImageTransparency = p.clock:map(function(now: number)
			local _, s, hide = state(now)
			return if s <= 0 or hide >= 1 then 1 else 0
		end),
		ZIndex = 20,
	})
end

export type Props = {
	coins: number?,
	bursts: { ArenaTypes.CoinBurst },
	clock: any,
	x: number, -- design px: левый край плашки
	y: number, -- design px: верх плашки
	from: Vector2, -- design px холста: откуда вылетают монеты
}

function CoinBank.target(x: number, y: number): Vector2
	return Vector2.new(x + ICON / 2 - 6, y + H / 2)
end

function CoinBank.Component(props: Props)
	local coins = props.coins or 0
	local bursts = props.bursts
	local to = CoinBank.target(props.x, props.y)
	local pulse = props.clock:map(function(now: number)
		local _, last = shown(coins, bursts, now)
		local dt = now - last
		if dt < 0 or dt > 0.18 then
			return 1
		end
		return 1 + 0.15 * (1 - HudKit.ease(dt / 0.18))
	end)
	local children: { [string]: any } = {
		Bank = e("Frame", {
			Name = "CoinBank",
			Position = UDim2.fromOffset(props.x, props.y),
			Size = UDim2.fromOffset(0, H),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			Pill = e("Frame", {
				Position = UDim2.fromOffset(ICON / 2 - 2, 0),
				Size = UDim2.fromOffset(0, H),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.05,
				BorderSizePixel = 0,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Tokens.C.pillTop, Tokens.C.pillBot) }),
				Pad = e("UIPadding", { PaddingLeft = UDim.new(0, ICON / 2 + 6), PaddingRight = UDim.new(0, 20) }),
				Num = e("TextLabel", {
					Size = UDim2.new(0, 0, 1, -3),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					FontFace = Tokens.Font.ExtraBold,
					Text = props.clock:map(function(now: number)
						local v = shown(coins, bursts, now)
						return Tokens.comma(v)
					end),
					TextSize = 36,
					TextColor3 = Tokens.C.white,
				}, { Scale = e("UIScale", { Scale = pulse }) }),
				Line = e("Frame", {
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, -4, 1, 0),
					Size = UDim2.new(1, 8, 0, 5),
					BackgroundColor3 = Tokens.C.coinLine,
					BorderSizePixel = 0,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
			}),
			Icon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, -6, 0.5, 0),
				Size = UDim2.fromOffset(ICON, ICON),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.coin,
				ZIndex = 2,
			}, { Scale = e("UIScale", { Scale = pulse }) }),
		}),
	}
	for _, b in bursts do
		local n = coinCount(b.value)
		for i = 0, n - 1 do
			children[`c{b.id}_{i}`] = e(Coin, { burst = b, i = i, n = n, from = props.from, to = to, clock = props.clock })
		end
	end
	return e(React.Fragment, nil, children)
end

return CoinBank
