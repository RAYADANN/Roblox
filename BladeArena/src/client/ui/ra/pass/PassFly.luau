--!strict
-- Этап 7 UI: вылет наград при CLAIM. Монеты/гемы: 7 иконок веером из карточки → в валютную плашку (пульс валюты
-- даёт CurrencyBar сам по новому числу). Кейс/скин: крупная иконка поднимается над карточкой и гаснет.
-- Императивный слой (короткоживущие ImageLabel + TweenService), координаты — design px тела окна.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local PassData = require(script.Parent.PassData)
local e = React.createElement

local COUNT = 7
local SPREAD = 70
local OUT_T = 0.22 -- веер
local FLY_T = 0.5 -- полёт к плашке (Quint In)
local STAGGER = 0.04

type Props = { api: any, size: Vector2, coinAt: Vector2, gemAt: Vector2 }

local function tween(o: Instance, t: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal: { [string]: any }): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t / math.max(Kit.Motion.timeScale, 0.01), style, dir), goal)
	tw:Play()
	return tw
end

local function PassFly(p: Props)
	local layer = React.useRef(nil :: Frame?)
	local propsRef = React.useRef(p)
	propsRef.current = p

	-- центр карточки в координатах слоя (учёт всех UIScale через AbsoluteSize)
	local function centerOf(card: Frame?): Vector2?
		local l = layer.current
		if not l or not card or not card.Parent or l.AbsoluteSize.X < 1 then
			return nil
		end
		local k = propsRef.current.size.X / l.AbsoluteSize.X
		local c = card.AbsolutePosition + card.AbsoluteSize / 2 - l.AbsolutePosition
		return c * k
	end

	local function icon(img: string, size: number, at: Vector2): ImageLabel
		local g = Instance.new("ImageLabel")
		g.BackgroundTransparency = 1
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Image = img
		g.Size = UDim2.fromOffset(size, size)
		g.Position = UDim2.fromOffset(at.X, at.Y)
		g.ZIndex = 20
		g.Parent = layer.current
		return g
	end

	local function burst(card: Frame?, ev: any)
		local from = centerOf(card)
		if not from then
			return
		end
		local kind = ev.kind
		if kind == "coins" or kind == "gems" or (ev.coins or 0) > 0 and kind == "skin" and ev.duplicate then
			local img = if kind == "gems" then T.Icon.gem else T.Icon.coin
			local to = if kind == "gems" then propsRef.current.gemAt else propsRef.current.coinAt
			for i = 1, COUNT do
				local a = (i / COUNT) * math.pi * 2 + math.random() * 0.6
				local mid = from + Vector2.new(math.cos(a), math.sin(a)) * (SPREAD * (0.6 + math.random() * 0.5))
				local g = icon(img, 44, from)
				g.Size = UDim2.fromOffset(10, 10)
				task.delay((i - 1) * STAGGER, function()
					tween(g, OUT_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(mid.X, mid.Y), Size = UDim2.fromOffset(46, 46) })
					task.wait(OUT_T + 0.05)
					local tw = tween(g, FLY_T, Enum.EasingStyle.Quint, Enum.EasingDirection.In, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(30, 30) })
					tw.Completed:Wait()
					g:Destroy()
				end)
			end
			if kind == "skin" then
				return
			end
		end
		-- кейс / скин / гемы: большая иконка награды поднимается и гаснет
		local v = PassData.view({ kind = kind, id = ev.id, amount = ev.amount })
		local img = v.icon or (if kind == "skin" then T.Icon.knife else nil)
		if not img or kind == "coins" or kind == "gems" then
			return
		end
		local g = icon(img, 40, from)
		tween(g, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromOffset(from.X, from.Y - 90) })
		task.delay(0.7, function()
			local tw = tween(g, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In, { ImageTransparency = 1, Position = UDim2.fromOffset(from.X, from.Y - 150), Size = UDim2.fromOffset(110, 110) })
			tw.Completed:Wait()
			g:Destroy()
		end)
	end

	React.useEffect(function()
		p.api.current = { burst = burst }
		return function()
			p.api.current = nil
		end
	end, {})

	return e("Frame", { Name = "PassFly", ref = layer, Size = UDim2.fromOffset(p.size.X, p.size.Y), BackgroundTransparency = 1, ZIndex = 20 })
end

return PassFly
