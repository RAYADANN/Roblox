--!nonstrict
-- Валюты Loadout в стиле Snowboard (ui-snowstyle 20.11) = плашка Cash лобби Snowboard (hud/Lobby CashPlate):
-- тёмно-синяя Plate (Theme.Hud.Dark, обводка Ink, точки), иконка выступает слева, число с градиентом и обводкой,
-- докрутка к новому значению и «пульс» при росте. Монеты — зелёные «деньги» Snowboard, гемы — ледяные синие.
-- У гемов зелёная «+» (Plate цвета BUY) — заглушка actions.addCurrency.
-- Заголовок окна (иконка + LOADOUT) рисует сам snowstyle Window, поэтому Title здесь пустой.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local snow = script.Parent.Parent.Parent.snowstyle
local Theme = require(snow.Theme)
local Style = require(snow.util.Style)
local FxClock = require(snow.util.FxClock)
local Plate = require(snow.components.Plate)
local StrokeText = require(snow.components.StrokeText)
local useTween = require(snow.hooks.useTween)

local T = require(script.Parent.Parent.LoadoutTokens)

local e = React.createElement
local rgb = Color3.fromRGB
local H = Theme.Hud
local GEM_TEXT = { grad = { rgb(200, 245, 255), rgb(90, 190, 250) }, stroke = rgb(8, 40, 90) }

local function CurrencyPlate(props)
	local shown, setShown = React.useBinding(props.value)
	local pulse, animPulse = useTween(1)
	local target = React.useRef(props.value)
	target.current = props.value
	React.useEffect(function()
		local cur = props.value
		return FxClock.add(function(_, dt)
			local t = target.current
			if math.abs(t - cur) < 0.5 then
				if cur ~= t then
					cur = t
					setShown(cur)
				end
				return
			end
			cur = cur + (t - cur) * math.min(1, dt * 6)
			setShown(cur)
		end)
	end, {})
	local prev = React.useRef(props.value)
	React.useEffect(function()
		if props.value > prev.current then
			animPulse(1, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.15)
		end
		prev.current = props.value
	end, { props.value })
	local r = props.rect
	local plusW = if props.onPlus then 40 else 0
	return e(Plate, {
		name = props.name,
		size = UDim2.fromOffset(r.w, r.h),
		position = UDim2.fromOffset(r.x, r.y),
		fill = H.Dark.fill,
		bgT = 0.1,
		edge = Theme.Color.Ink,
		thickness = 3,
		corner = 14,
		dots = 90,
		scale = pulse,
	}, {
		Icon = e("ImageLabel", {
			Name = "Icon",
			Image = props.icon,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(r.h + 12, r.h + 12),
			Position = UDim2.fromOffset(-16, -6),
			ZIndex = 4,
		}),
		Amount = e(StrokeText, {
			text = shown:map(function(n)
				return Style.Commas(n)
			end),
			textSize = 34,
			scaled = true,
			thickness = 3,
			gradient = Theme.Seq(props.look.grad),
			stroke = props.look.stroke,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(r.w - r.h - plusW - 4, r.h - 8),
			position = UDim2.fromOffset(r.h - 2, 4),
			zIndex = 4,
		}),
		Plus = props.onPlus and e(Plate, {
			name = "AddGems",
			size = UDim2.fromOffset(34, 34),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			fill = Theme.Button.Buy.Fill,
			edge = Theme.Button.Buy.Edge,
			thickness = 2.5,
			corner = 10,
			dots = false,
			zIndex = 5,
			onActivated = props.onPlus,
		}, {
			T = e(StrokeText, { text = "+", textSize = 30, thickness = 2, stroke = Theme.Button.Buy.TextStroke, zIndex = 6 }),
		}) or nil,
	})
end

local function Title()
	return nil
end

local function Currency(props: { coins: number, gems: number, onPlus: () -> () })
	return e(React.Fragment, nil, {
		Coins = e(CurrencyPlate, {
			name = "Coins",
			value = props.coins,
			icon = T.Icons.Coin,
			look = H.Money,
			rect = T.L.coins,
		}),
		Gems = e(CurrencyPlate, {
			name = "Gems",
			value = props.gems,
			icon = T.Icons.Gem,
			look = GEM_TEXT,
			rect = T.L.gems,
			onPlus = props.onPlus,
		}),
	})
end

return {
	Title = Title,
	Currency = Currency,
}
