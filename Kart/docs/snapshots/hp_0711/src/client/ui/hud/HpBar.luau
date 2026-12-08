--!nonstrict
-- HpBar (ui-hud2 07.11, Daniil: «полоса не стиль Roblox» → top-2026 Roblox shooter look): thick rounded bar with a dark
-- ink rim, coloured fill (green → yellow → red by %, light top shade + gloss strip + shine), a delayed WHITE damage
-- tail, red flash + shake on damage, pop on heal, blue rim with a shield, blink while invulnerable, big HP number.
-- Three looks (stories HP_A / HP_B / HP_C, HP_Variants) — Daniil picks; default = HudStyle.HpVariant:
--   A «Segments» — pill bar 380×38, thin dark ticks every 10 HP-chunk (max 10), number centred.
--   B «Badge»    — round badge with a white cross on the left (colour = HP colour), pill bar 330×30 from it, number
--                  left-inside the bar (Rivals / Arsenal-like).
--   C «Chunks»   — 10 separated rounded blocks 360×28 (thick gaps), big number to the right of the bar.
-- Props: hp, maxHp, shield, invul, variant ("A" | "B" | "C"), position (UDim2, default bottom centre), anchor, level
-- (growth 1..3 → LV pill above the bar's left end; nil = none).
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
local rgb = Color3.fromRGB

local INK = rgb(12, 14, 30) -- rim / gaps
local TRACK = rgb(34, 40, 78) -- empty part (theme navy)
local SHIELD = rgb(112, 170, 255)
local GREEN, YELLOW, RED = rgb(92, 232, 84), rgb(255, 210, 50), rgb(255, 64, 64)
local LEVEL = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }

local function hpColor(f: number): Color3
	if f > 0.5 then
		return YELLOW:Lerp(GREEN, (f - 0.5) / 0.5)
	end
	return RED:Lerp(YELLOW, f / 0.5)
end

local function clamp01(v)
	return math.clamp(v, 0, 1)
end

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

local function useBlink(on: boolean)
	local b, set = React.useBinding(0)
	React.useEffect(function()
		if not on then
			set(0)
			return
		end
		return FxClock.add(function(now)
			set((math.floor(now * 8) % 2 == 0) and 0.5 or 0)
		end)
	end, { on })
	return b
end

-- fill + white lag + gloss inside a rounded track (shared by all variants); corner = UDim of the pieces
local function Track(props)
	local corner = props.corner
	return e("Frame", {
		Name = "Track",
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = TRACK,
		ClipsDescendants = true,
		ZIndex = 2,
	}, {
		Corner = e("UICorner", { CornerRadius = corner }),
		Inner = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(150, 150, 170), Color3.new(1, 1, 1)) }),
		Lag = e("Frame", {
			Size = props.lag:map(function(v)
				return UDim2.fromScale(clamp01(v), 1)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 3,
		}, { Corner = e("UICorner", { CornerRadius = corner }) }),
		Fill = e("Frame", {
			Size = props.fill:map(function(v)
				return UDim2.fromScale(clamp01(v), 1)
			end),
			BackgroundColor3 = props.fill:map(function(v)
				return hpColor(clamp01(v))
			end),
			BackgroundTransparency = props.blink,
			ZIndex = 4,
		}, {
			Corner = e("UICorner", { CornerRadius = corner }),
			Shade = e("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(0.55, rgb(240, 240, 240)),
					ColorSequenceKeypoint.new(1, rgb(190, 190, 190)),
				}),
			}),
			Gloss = e("Frame", {
				Size = UDim2.new(1, -10, 0.26, 0),
				Position = UDim2.new(0, 5, 0.12, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.55,
				ZIndex = 5,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
			Shine = e(Shine, { corner = 10, zIndex = 6, index = 2, pause = 3 }),
		}),
		Ticks = props.ticks,
		Flash = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = S.HotRed,
			BackgroundTransparency = props.flash,
			ZIndex = 9,
			Interactable = false,
		}, { Corner = e("UICorner", { CornerRadius = corner }) }),
	})
end

-- vertical dividers over the track: n chunks, w px wide, colour INK
local function ticks(n: number, w: number, zIndex: number)
	local kids = {}
	for i = 1, n - 1 do
		kids["T" .. i] = e("Frame", {
			Size = UDim2.new(0, w, 1, 2),
			Position = UDim2.new(i / n, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = INK,
			BackgroundTransparency = w <= 2 and 0.35 or 0,
			BorderSizePixel = 0,
			ZIndex = zIndex,
		})
	end
	return e(React.Fragment, nil, kids)
end

local function LevelPill(props)
	local pop, anim = useTween(1)
	React.useEffect(function()
		anim(1, 0.35, Enum.EasingStyle.Back, nil, 1.6)
	end, { props.level })
	local look = props.level >= 3 and S.Red or S.Gold
	return e(Plate, {
		size = UDim2.fromOffset(62, 26),
		position = props.position,
		anchor = Vector2.new(0, 1),
		fill = look.fill,
		edge = look.edge,
		thickness = 2.5,
		corner = 9,
		dots = 60,
		scale = pop,
		zIndex = 12,
	}, {
		T = e(StrokeText, { text = LEVEL[props.level], textSize = 15, thickness = 2, stroke = look.edge, zIndex = 3 }),
	})
end

local function HpBar(props)
	local hp, maxHp = math.max(0, props.hp), math.max(1, props.maxHp)
	local f = hp / maxHp
	local variant = props.variant or S.HpVariant
	local fill, animFill = useTween(f)
	local lag, animLag = useTween(f)
	local flash, animFlash = useTween(1)
	local pop, animPop = useTween(1)
	local shakeX, shake = useShake()
	local blink = useBlink(props.invul == true)
	local prev = React.useRef({ hp = hp, max = maxHp })
	React.useEffect(function()
		local p = prev.current
		local dropped = hp < p.hp and maxHp == p.max
		animFill(f, 0.12)
		if dropped then
			animFlash(1, 0.35, nil, nil, 0.4)
			shake(6, 0.25)
			animLag(f, 0.45, Enum.EasingStyle.Quad, nil, nil, 0.4)
			animPop(1, 0.18, Enum.EasingStyle.Back, nil, 1.05)
		else
			animLag(f, 0.12)
			if hp > p.hp then
				animPop(1, 0.2, Enum.EasingStyle.Back, nil, 1.06)
			end
		end
		prev.current = { hp = hp, max = maxHp }
	end, { hp, maxHp })

	local rim = props.shield and SHIELD or INK
	local rimT = props.shield and 4 or 3
	local num = tostring(math.ceil(hp))
	local chunks = math.clamp(math.floor(maxHp / 10 + 0.5), 4, 10)
	local W, H, body
	local position = props.position or UDim2.new(0.5, 0, 1, -16)

	if variant == "B" then
		W, H = 372, 52
		local BAR_H, D = 30, 52
		body = {
			Bar = e("Frame", {
				Size = UDim2.new(1, -D * 0.5, 0, BAR_H),
				Position = UDim2.new(0, D * 0.5, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = INK,
				ZIndex = 1,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Rim = e("UIStroke", { Color = rim, Thickness = rimT }),
				Track = e(Track, {
					size = UDim2.new(1, -6, 1, -6),
					position = UDim2.fromOffset(3, 3),
					corner = UDim.new(1, 0),
					fill = fill,
					lag = lag,
					flash = flash,
					blink = blink,
				}),
				Num = e(StrokeText, {
					text = num,
					textSize = 24,
					thickness = 2.5,
					stroke = INK,
					size = UDim2.new(1, -D * 0.5 - 14, 1, 0),
					position = UDim2.fromOffset(D * 0.5 + 6, 0),
					xAlign = Enum.TextXAlignment.Left,
					zIndex = 10,
				}),
			}),
			Badge = e("Frame", {
				Size = UDim2.fromOffset(D, D),
				BackgroundColor3 = fill:map(function(v)
					return hpColor(clamp01(v))
				end),
				ZIndex = 11,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Rim = e("UIStroke", { Color = rim, Thickness = rimT + 0.5 }),
				Shade = e("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(140, 140, 140)),
				}),
				CrossV = e("Frame", {
					Size = UDim2.fromScale(0.22, 0.6),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1),
					ZIndex = 12,
				}, { C = e("UICorner", { CornerRadius = UDim.new(0.3, 0) }), S = e("UIStroke", { Color = INK, Thickness = 2 }) }),
				CrossH = e("Frame", {
					Size = UDim2.fromScale(0.6, 0.22),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1),
					ZIndex = 13,
				}, { C = e("UICorner", { CornerRadius = UDim.new(0.3, 0) }) }),
				Gloss = e("Frame", {
					Size = UDim2.fromScale(0.62, 0.2),
					Position = UDim2.fromScale(0.5, 0.1),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.55,
					ZIndex = 14,
				}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
			}),
		}
	elseif variant == "C" then
		W, H = 440, 40
		local BAR_W, BAR_H = 360, 28
		body = {
			Bar = e("Frame", {
				Size = UDim2.fromOffset(BAR_W, BAR_H),
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = INK,
				ZIndex = 1,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 9) }),
				Rim = e("UIStroke", { Color = rim, Thickness = rimT }),
				Track = e(Track, {
					size = UDim2.new(1, -6, 1, -6),
					position = UDim2.fromOffset(3, 3),
					corner = UDim.new(0, 6),
					fill = fill,
					lag = lag,
					flash = flash,
					blink = blink,
					ticks = ticks(chunks, 5, 8),
				}),
			}),
			Num = e(StrokeText, {
				text = num,
				textSize = 38,
				thickness = 3,
				stroke = INK,
				color = props.shield and rgb(200, 225, 255) or Color3.new(1, 1, 1),
				size = UDim2.new(0, W - BAR_W - 10, 1, 8),
				position = UDim2.new(0, BAR_W + 10, 0.5, 0),
				anchor = Vector2.new(0, 0.5),
				xAlign = Enum.TextXAlignment.Left,
				zIndex = 10,
			}),
		}
	else -- "A"
		W, H = 380, 38
		body = {
			Bar = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = INK,
				ZIndex = 1,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Rim = e("UIStroke", { Color = rim, Thickness = rimT }),
				Track = e(Track, {
					size = UDim2.new(1, -8, 1, -8),
					position = UDim2.fromOffset(4, 4),
					corner = UDim.new(1, 0),
					fill = fill,
					lag = lag,
					flash = flash,
					blink = blink,
					ticks = ticks(chunks, 2, 8),
				}),
				Num = e(StrokeText, { text = num, textSize = 26, thickness = 2.5, stroke = INK, zIndex = 10 }),
			}),
		}
	end

	body.Scale = e("UIScale", { Scale = pop })
	body.Level = props.level and LEVEL[props.level] and e(LevelPill, {
		level = props.level,
		position = UDim2.new(0, variant == "B" and 44 or 6, 0, variant == "B" and 4 or -6),
	}) or nil
	return e("Frame", {
		Name = "HP",
		Size = UDim2.fromOffset(W, H),
		Position = shakeX:map(function(x)
			return position + UDim2.fromOffset(x, 0)
		end),
		AnchorPoint = props.anchor or Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, body)
end

return HpBar
