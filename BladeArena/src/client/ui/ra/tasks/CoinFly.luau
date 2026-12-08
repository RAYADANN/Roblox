--!strict
-- Полёт монет при Claim (как монеты в HUD, ra/hud/CoinBank): из кнопки CLAIM вылетает веер 3D-монет
-- (0,16 с Back Out, 0,4 → 1), затем дугой в монету валютной плашки (0,5 с Quad In, 1 → 0,7), стаггер 0,06 с.
-- Координаты — абсолютные пиксели экрана (кнопка и плашка в разных слоях холста). Ввод не блокирует.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local TasksConfig = require(script.Parent.TasksConfig)
local e = React.createElement
local F = TasksConfig.Fly

export type Flight = { id: number, from: Vector2, to: Vector2, n: number, size: number, at: number }

local CoinFly = {}

-- Когда долетит последняя монета залпа (с от старта).
function CoinFly.duration(n: number): number
	return 0.05 + (n - 1) * F.stagger + F.pop + F.fly
end

function CoinFly.count(coins: number): number
	return math.clamp(math.floor(coins / 25) + F.min, F.min, F.max)
end

local function quadIn(a: number): number
	return a * a
end

local function backOut(a: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

function CoinFly.Layer(p: { flights: { Flight } })
	local clock, setClock = React.useBinding(os.clock())
	-- Звук: вылет каждой монеты из кнопки (coin_fly) и приход в плашку (coin_land, тон растёт по залпу).
	local sounded = React.useRef({} :: { [number]: boolean })
	React.useEffect(function()
		for _, f in p.flights do
			if not sounded.current[f.id] then
				sounded.current[f.id] = true
				for i = 0, f.n - 1 do
					local t0 = f.at + 0.05 + i * F.stagger
					task.delay(math.max(0, t0 - os.clock()), function()
						Kit.Sfx.play("coin_fly")
					end)
					task.delay(math.max(0, t0 + F.pop + F.fly - os.clock()), function()
						Kit.Sfx.play("coin_land", math.min(1 + 0.04 * i, 1.35))
					end)
				end
			end
		end
		return nil
	end, { p.flights } :: { any })
	React.useEffect(function()
		if #p.flights == 0 then
			return nil
		end
		local conn = RunService.RenderStepped:Connect(function()
			setClock(os.clock())
		end)
		return function()
			conn:Disconnect()
		end
	end, { #p.flights })

	local coins: { [string]: any } = {}
	for _, f in p.flights do
		for i = 0, f.n - 1 do
			local ang = math.rad(-90 + (i - (f.n - 1) / 2) * F.fan)
			local fan = Vector2.new(math.cos(ang), math.sin(ang)) * F.fanR * (f.size / F.size)
			local t0 = f.at + 0.05 + i * F.stagger
			local function pos(now: number): (Vector2, number, number)
				local a = now - t0
				if a < 0 then
					return f.from, 0, 1
				end
				if a < F.pop then
					local k = backOut(a / F.pop)
					return f.from + fan * k, 0.4 + 0.6 * math.clamp(k, 0, 1.2), 0
				end
				local b = math.clamp((a - F.pop) / F.fly, 0, 1)
				local k = quadIn(b)
				local start = f.from + fan
				local ctrl = Vector2.new((start.X + f.to.X) / 2, math.min(start.Y, f.to.Y) - 120)
				local q1 = start:Lerp(ctrl, k)
				local q2 = ctrl:Lerp(f.to, k)
				return q1:Lerp(q2, k), 1 - 0.3 * k, if b >= 1 then 1 else 0
			end
			coins[`f{f.id}_{i}`] = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = Kit.Tokens.Icon.coin,
				ZIndex = 50,
				Position = clock:map(function(now: number)
					local v = pos(now)
					return UDim2.fromOffset(v.X, v.Y)
				end),
				Size = clock:map(function(now: number)
					local _, s = pos(now)
					return UDim2.fromOffset(f.size * s, f.size * s)
				end),
				ImageTransparency = clock:map(function(now: number)
					local _, _, hidden = pos(now)
					return if now < t0 then 1 else hidden
				end),
			})
		end
	end
	return e("Frame", { Name = "CoinFly", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50 }, coins)
end

return CoinFly
