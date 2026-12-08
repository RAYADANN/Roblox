--!nonstrict
-- Vitals (ui-hud 07.11, React version of Hud/Vitals): bottom-centre HP bar (white lag chunk, colour by %, red flash +
-- shake on damage, pop on heal, blue rim with a shield, blinking while invulnerable) with the growth level pill
-- (LV.1 / LV.2 / KING) on its left; bottom-left coins earned this match (count-up, +N / −N floaters, pop).
-- Props: my (useMatch snap.my), live (MatchPhase == "Play": floaters only in a live match), dw, dh.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local Shine = require(ui.components.Shine)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local BAR_W, BAR_H = 340, 32
local LEVEL = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }
local GREEN, GOLD, RED = Color3.fromRGB(70, 225, 95), Color3.fromRGB(255, 205, 50), Color3.fromRGB(255, 65, 65)

local function hpColor(f: number): Color3
	if f > 0.5 then
		return GOLD:Lerp(GREEN, (f - 0.5) / 0.5)
	end
	return RED:Lerp(GOLD, f / 0.5)
end

-- shake: decaying sine offset on the FxClock while it runs
local function useShake()
	local b, set = React.useBinding(0)
	local stop = React.useRef(nil)
	React.useEffect(function()
		return function()
			if stop.current then
				stop.current()
			end
		end
	end, {})
	local shake = React.useCallback(function(amp: number, dur: number)
		if stop.current then
			stop.current()
		end
		local t0 = os.clock()
		local s
		s = FxClock.add(function(now)
			local t = now - t0
			if t >= dur then
				set(0)
				s()
				stop.current = nil
				return
			end
			set(math.sin(t * 70) * amp * (1 - t / dur))
		end)
		stop.current = s
	end, {})
	return b, shake
end

local function Blink(props)
	local b, set = React.useBinding(0)
	React.useEffect(function()
		return FxClock.add(function(now)
			set((math.floor(now * 8) % 2 == 0) and 0.45 or 0)
		end)
	end, {})
	return props.render(b)
end

local LevelPill

local function HpBar(props)
	local my = props.my
	local f = my.hp / my.maxHp
	local fill, animFill = useTween(f)
	local lag, animLag = useTween(f)
	local flash, animFlash = useTween(1)
	local pop, animPop = useTween(1)
	local shakeX, shake = useShake()
	local prev = React.useRef({ hp = my.hp, max = my.maxHp })
	React.useEffect(function()
		local p = prev.current
		local dropped = my.hp < p.hp and my.maxHp == p.max
		animFill(f, 0.12)
		if dropped then
			animFlash(1, 0.35, nil, nil, 0.35)
			shake(6, 0.25)
			animLag(f, 0.4, nil, nil, nil, 0.35)
		else
			animLag(f, 0.12)
			if my.hp > p.hp then
				animPop(1, 0.2, Enum.EasingStyle.Back, nil, 1.06)
			end
		end
		prev.current = { hp = my.hp, max = my.maxHp }
	end, { my.hp, my.maxHp })

	local function body(blinkT)
		return e(Plate, {
			name = "HP",
			size = UDim2.fromOffset(BAR_W, BAR_H),
			position = shakeX:map(function(x)
				return UDim2.new(0.5, x, 1, -14)
			end),
			anchor = Vector2.new(0.5, 1),
			fill = S.Dark.fill,
			edge = my.shield and Color3.fromRGB(112, 154, 255) or S.Ink,
			thickness = my.shield and 3.5 or 2.5,
			corner = BAR_H // 2,
			dots = 80,
			scale = pop,
		}, {
			Track = e("Frame", {
				Size = UDim2.new(1, -8, 1, -8),
				Position = UDim2.fromOffset(4, 4),
				BackgroundColor3 = Color3.fromRGB(14, 20, 48),
				ClipsDescendants = true,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Lag = e("Frame", {
					Size = lag:map(function(v)
						return UDim2.fromScale(math.clamp(v, 0, 1), 1)
					end),
					BackgroundColor3 = Color3.new(1, 1, 1),
					ZIndex = 2,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				Fill = e("Frame", {
					Size = fill:map(function(v)
						return UDim2.fromScale(math.clamp(v, 0, 1), 1)
					end),
					BackgroundColor3 = fill:map(function(v)
						return hpColor(math.clamp(v, 0, 1))
					end),
					BackgroundTransparency = blinkT,
					ZIndex = 3,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Shade = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)) }),
					Gloss = e("Frame", {
						Size = UDim2.new(1, -12, 0.28, 0),
						Position = UDim2.new(0, 6, 0.1, 0),
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 0.6,
						ZIndex = 4,
					}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
					Shine = e(Shine, { corner = 12, zIndex = 5, index = 2, pause = 3 }),
				}),
			}),
			Text = e(StrokeText, {
				text = ("%d / %d"):format(math.ceil(my.hp), my.maxHp),
				textSize = 20,
				thickness = 2,
				zIndex = 6,
			}),
			Flash = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = S.HotRed,
				BackgroundTransparency = flash,
				ZIndex = 7,
				Interactable = false,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
			Level = LEVEL[my.growth] and e(LevelPill, { level = my.growth }) or nil,
		})
	end
	if my.invul then
		return e(Blink, { render = body })
	end
	return body(0)
end

LevelPill = function(props)
	local pop, anim = useTween(1)
	React.useEffect(function()
		anim(1, 0.35, Enum.EasingStyle.Back, nil, 1.6)
	end, { props.level })
	local look = props.level >= 3 and S.Red or S.Gold
	return e(Plate, {
		size = UDim2.fromOffset(66, 30),
		position = UDim2.new(0, -10, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		fill = look.fill,
		edge = look.edge,
		thickness = 2.5,
		corner = 9,
		dots = 60,
		scale = pop,
		zIndex = 8,
	}, {
		T = e(StrokeText, { text = LEVEL[props.level], textSize = 16, thickness = 2, stroke = look.edge, zIndex = 3 }),
	})
end

local fid = 0
local function Floater(props)
	local t, anim = useTween(0)
	React.useEffect(function()
		anim(1, 0.95, Enum.EasingStyle.Quad, nil, 0, 0, props.onDone)
	end, {})
	local gain = props.gain
	return e(StrokeText, {
		text = props.text,
		textSize = 26,
		thickness = 2.5,
		color = gain and S.Money.text or S.HotRed,
		stroke = gain and S.Money.stroke or S.Ink,
		size = UDim2.fromOffset(160, 34),
		position = t:map(function(v)
			return UDim2.fromOffset(84, (gain and -8 or 14) + (gain and -44 or 34) * v)
		end),
		xAlign = Enum.TextXAlignment.Left,
		transparency = t:map(function(v)
			return math.clamp((v - 0.55) / 0.45, 0, 1)
		end),
		zIndex = 6,
	})
end

local function Coins(props)
	local coins = props.coins
	local shown, animShown = useTween(coins)
	local textPop, animText = useTween(1)
	local iconPop, animIcon = useTween(1)
	local shakeX, shake = useShake()
	local floaters, setFloaters = React.useState({})
	local prev = React.useRef(coins)
	React.useEffect(function()
		local delta = coins - prev.current
		prev.current = coins
		if delta == 0 then
			return
		end
		animShown(coins, 0.45, Enum.EasingStyle.Cubic, nil, nil, nil, function()
			if delta > 0 then
				animText(1, 0.2, Enum.EasingStyle.Back, nil, 1.14)
			end
		end)
		if props.live then
			fid += 1
			local id = fid
			setFloaters(function(old)
				local n = table.clone(old)
				n[id] = { text = (delta > 0 and "+" or "") .. delta, gain = delta > 0 }
				return n
			end)
			if delta > 0 then
				animIcon(1, 0.32, Enum.EasingStyle.Back, nil, 1.3)
			else
				shake(9, 0.35)
			end
		end
	end, { coins })
	local fl = {}
	for id, f in floaters do
		fl["F" .. id] = e(Floater, {
			text = f.text,
			gain = f.gain,
			onDone = function()
				setFloaters(function(old)
					local n = table.clone(old)
					n[id] = nil
					return n
				end)
			end,
		})
	end
	return e("Frame", {
		Name = "Coins",
		Size = UDim2.fromOffset(250, 56),
		Position = shakeX:map(function(x)
			return UDim2.new(0, 16 + x, 1, -10)
		end),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
	}, {
		Icon = e("ImageLabel", {
			Image = S.Img.Money,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(78, 78),
			Position = UDim2.new(0, 36, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		}, { Scale = e("UIScale", { Scale = iconPop }) }),
		Amount = e("TextLabel", {
			Text = shown:map(function(v)
				return tostring(math.floor(v + 0.5))
			end),
			FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"),
			TextSize = 56,
			TextScaled = true,
			TextColor3 = S.Money.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -80, 1, 0),
			Position = UDim2.fromOffset(80, 0),
			ZIndex = 3,
		}, {
			Stroke = e("UIStroke", { Color = S.Money.stroke, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Round }),
			Fit = e("UITextSizeConstraint", { MaxTextSize = 56, MinTextSize = 10 }),
			Shade = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 225, 205)) }),
			Scale = e("UIScale", { Scale = textPop }),
		}),
		Floaters = e(React.Fragment, nil, fl),
	})
end

local function Vitals(props)
	local my = props.my
	if not my then
		return nil
	end
	return e(React.Fragment, nil, {
		HP = e(HpBar, { my = my }),
		Coins = e(Coins, { coins = my.coins, live = props.live }),
	})
end

return Vitals
