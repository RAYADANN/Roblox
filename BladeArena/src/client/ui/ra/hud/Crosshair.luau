--!strict
-- Прицел (RA: белый крест с зазором, тонкая тёмная обводка, точка в центре) + хитмаркер RA C6:
-- 4 лезвия крестом X вокруг прицела (тело — красно-розовые C.hit, хедшот — золотые C.goldFrame #FFC23A и на 20 % крупнее, coder-hs), появляются крупными (≈70 px на радиусе 60) и за 0,1 с Quad Out
-- сжимаются к ≈40 px на радиусе 30 → держатся 0,15 с → гаснут за 0,1 с (итого ≈0,35 с). Точка остаётся.
-- Справа от прицела — «+10 Elimination» и у хедшота «+5 Headshot» (гаснет к 1 с; coder-hs2).
-- Settings (ui-settings 22.11): форма/цвет/размеры прицела — CrosshairShape по настройкам Crosshair; хитмаркер — по
-- HUD → Hit markers; Kick when firing — зазор раскрывается на 6 px при броске (счётчик ножей уменьшился) и за 0,15 с
-- возвращается.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)
local CrosshairShape = require(script.Parent.CrosshairShape)
local SettingsBridge = require(script.Parent.Parent.settings.Bridge)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local BLADE_ASPECT = 144 / 502

local function hitState(age: number): (number, number, number)
	-- (длина лезвия, радиус, видимость)
	if age < 0 or age > 0.35 then
		return 0, 0, 0
	end
	local a = HudKit.ease(age / 0.1)
	local len = 70 - 30 * a
	local rad = 60 - 30 * a
	local vis = if age < 0.25 then 1 else 1 - HudKit.ease((age - 0.25) / 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return len, rad, vis
end

export type Props = { clock: any, hitAt: number, hitHead: boolean?, rewards: { ArenaTypes.RewardLine }, knives: number? }

local HEAD_SCALE = 1.2 -- хедшот: лезвия крупнее и дальше от центра

local KICK_PX = 6
local KICK_TIME = 0.15

-- Точка «🪙 +N» под прицелом, design px от центра экрана (RA: +9,8 % высоты экрана). Её же берёт CoinBank.
local COIN_GAIN_Y = 106

local function Crosshair(props: Props)
	local settings = SettingsBridge.useSettings()
	local cfg = settings.crosshair
	local kickAt = React.useRef(-math.huge)
	local lastKnives = React.useRef(props.knives)
	if props.knives and lastKnives.current and props.knives < lastKnives.current then
		kickAt.current = os.clock()
	end
	lastKnives.current = props.knives
	local kick = if cfg.kick
		then props.clock:map(function(now: number)
			local age = now - kickAt.current
			if age < 0 or age > KICK_TIME then
				return 0
			end
			return KICK_PX * (1 - HudKit.ease(age / KICK_TIME))
		end)
		else nil
	local gain = props.rewards[1]
	local gainValue = if gain then gain.total or gain.value else 0
	local gainVis = props.clock:map(function(now: number)
		return if gain then HudKit.life(now - gain.at, 1.0, 0.05, 0.25) else 0
	end)
	local hitAt = if settings.hud.hitMarkers then props.hitAt else -math.huge
	local head = props.hitHead == true
	local hs = if head then HEAD_SCALE else 1
	local blades: { [string]: any } = {}
	for i, ang in { 45, 135, 225, 315 } do
		local r = math.rad(ang)
		blades["B" .. i] = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = props.clock:map(function(now: number)
				local _, rad = hitState(now - hitAt)
				rad *= hs
				return UDim2.new(0.5, rad * math.sin(r), 0.5, -rad * math.cos(r))
			end),
			Size = props.clock:map(function(now: number)
				local len = hitState(now - hitAt) * hs
				return UDim2.fromOffset(len * BLADE_ASPECT * 1.15, len)
			end),
			Rotation = ang + 180, -- остриё к центру
			BackgroundTransparency = 1,
			Image = Tokens.Icon.hit_blade,
			ImageColor3 = if head then C.goldFrame else C.hit,
			ImageTransparency = props.clock:map(function(now: number)
				local _, _, v = hitState(now - hitAt)
				return 1 - v
			end),
			ZIndex = 2,
		})
	end

	local log: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, r in props.rewards do
		local at = r.at
		log["r" .. r.id] = e(HudKit.Text, {
			text = `+{r.value} {r.label}`,
			size = 22,
			stroke = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			vis = props.clock:map(function(now: number)
				return HudKit.life(now - at, 1.0, 0.05, 0.3)
			end),
			order = i,
		})
	end

	return e("Frame", {
		Name = "Crosshair",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(200, 200),
		BackgroundTransparency = 1,
	}, {
		Shape = e(CrosshairShape, { cfg = cfg, kick = kick }),
		Blades = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, blades),
		Log = e("Frame", {
			Position = UDim2.new(0.5, 50, 0.5, 18),
			Size = UDim2.fromOffset(280, 100),
			BackgroundTransparency = 1,
		}, log),
		-- RA k07/k10: под прицелом монета + «+N» (≈1 с) — из этой точки монеты летят в банк (CoinBank)
		Gain = if gain
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, COIN_GAIN_Y),
				Size = UDim2.fromOffset(0, 52),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
			}, {
				Scale = e("UIScale", {
					Scale = props.clock:map(function(now: number)
						return 1.3 - 0.3 * HudKit.ease((now - gain.at) / 0.08)
					end),
				}),
				L = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				Coin = e("ImageLabel", {
					Size = UDim2.fromOffset(48, 48),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.coin,
					ImageTransparency = gainVis:map(function(v: number)
						return 1 - v
					end),
					LayoutOrder = 1,
				}),
				N = e(HudKit.Text, { text = `+{gainValue}`, size = 38, stroke = 3, vis = gainVis, order = 2 }),
			})
			else nil,
	})
end

return Crosshair
