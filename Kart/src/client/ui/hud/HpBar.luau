--!nonstrict
-- HpBar (ui-hp 07.11, Daniil: «как в популярных Roblox-играх»): 1:1 the RIVALS HP bar (#1 Roblox shooter, Nov 2026 —
-- docs/references/hpbar/01–03_rivals.jpg, report docs/reports/ui_hpbar.md), our colours:
--   • thin flat pill (no gloss, no gradient), near-black rim 3 px all round;
--   • the empty part = a DARK SHADE OF THE CURRENT HP COLOUR (dark green / dark amber / dark red), not grey;
--   • fill colour by % : green → yellow (60 %) → red (≤ 30 % = pure red);
--   • HP number + heart ride at the RIGHT END OF THE FILL, inside it, in a dark shade of the fill colour (no outline);
--     when the fill is too short they sit just right of it in the fill colour;
--   • low HP (≤ 30 %): fill pulses + red screen-edge vignette (RIVALS tints the screen red).
-- Ours on top (Daniil's brief): delayed light damage tail (holds 0.4 s, then shrinks), white flash + small shake on a hit,
-- smooth grow on heal, blue rim with a shield, blink while invulnerable, LV / KING pill above the left end.
-- Position: bottom centre (Car DUELS keeps its vehicle gauges bottom centre; our skill slot is bottom right).
-- Props: hp, maxHp, shield, invul, level (1..3 | nil), position, anchor, previewLag (stories: freeze the tail at this
-- fraction to show it in a still).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local FxClock = require(ui.util.FxClock)
local Style = require(ui.util.Style)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local S = require(script.Parent.HudStyle)

local e = React.createElement
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local W, H, RIM = 340, 26, 3 -- RIVALS proportions (~13 : 1)
local INNER_W = W - RIM * 2
local TEXT = 18
local INK = rgb(14, 12, 18) -- rim
local SHIELD = rgb(112, 170, 255)
local GREEN, YELLOW, RED = rgb(110, 240, 70), rgb(255, 196, 40), rgb(250, 56, 46)
local LOW = 0.3
local LEVEL = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }

local function hpColor(f: number): Color3
	f = math.clamp(f, 0, 1)
	if f > 0.6 then
		return YELLOW:Lerp(GREEN, (f - 0.6) / 0.4)
	elseif f > LOW then
		return RED:Lerp(YELLOW, (f - LOW) / (0.6 - LOW))
	end
	return RED
end
local function trackColor(f: number): Color3
	return hpColor(f):Lerp(BLACK, 0.62)
end
local function textColor(f: number): Color3
	return hpColor(f):Lerp(BLACK, 0.5)
end

local function textWidth(s: string): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(s, TEXT, Enum.Font.FredokaOne, Vector2.new(1000, 100)).X
	end)
	return ok and v or #s * TEXT * 0.55
end

-- binding that runs fn(now) every frame while `on`
local function usePulse(on: boolean, fn)
	local b, set = React.useBinding(0)
	React.useEffect(function()
		if not on then
			set(0)
			return
		end
		return FxClock.add(function(now)
			set(fn(now))
		end)
	end, { on })
	return b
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

-- heart glyph from primitives (no new image assets): two circles + a 45° square
local function Heart(props)
	local c, z = props.color, props.zIndex
	local function dot(x)
		return e("Frame", {
			Size = UDim2.fromScale(0.56, 0.56),
			Position = UDim2.fromScale(x, 0.06),
			BackgroundColor3 = c,
			ZIndex = z,
		}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(13, 13),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = z,
	}, {
		L = dot(0),
		R = dot(0.44),
		D = e("Frame", {
			Size = UDim2.fromScale(0.56, 0.56),
			Position = UDim2.fromScale(0.5, 0.56),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = c,
			ZIndex = z,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0, 2) }) }),
	})
end

local function LevelPill(props)
	local pop, anim = useTween(1)
	React.useEffect(function()
		anim(1, 0.35, Enum.EasingStyle.Back, nil, 1.6)
	end, { props.level })
	local look = props.level >= 3 and S.Red or S.Gold
	return e(Plate, {
		size = UDim2.fromOffset(62, 26),
		position = UDim2.new(0, 4, 0, -8),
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

-- red screen edges: 4 gradient strips, alpha binding (0 = off)
local function Vignette(props)
	local a = props.alpha
	local function edge(name, size, pos, rot)
		return e("Frame", {
			Name = name,
			Size = size,
			Position = pos,
			BackgroundColor3 = rgb(230, 20, 30),
			BackgroundTransparency = a:map(function(v)
				return 1 - v
			end),
			BorderSizePixel = 0,
			Interactable = false,
			ZIndex = 0,
		}, {
			G = e("UIGradient", {
				Rotation = rot,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.45, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	return e("Frame", {
		Name = "HpVignette",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Interactable = false,
		Visible = a:map(function(v)
			return v > 0.01
		end),
		ZIndex = 0,
	}, {
		T = edge("T", UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0), 90),
		B = edge("B", UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0.78), -90),
		L = edge("L", UDim2.fromScale(0.16, 1), UDim2.fromScale(0, 0), 0),
		R = edge("R", UDim2.fromScale(0.16, 1), UDim2.fromScale(0.84, 0), 180),
	})
end

local function HpBar(props)
	local hp, maxHp = math.max(0, props.hp), math.max(1, props.maxHp)
	local f = hp / maxHp
	local low = f > 0 and f <= LOW
	local fill, animFill = useTween(f)
	local lag, animLag, setLag = useTween(props.previewLag or f)
	local flash, animFlash = useTween(1)
	local hit, animHit = useTween(0)
	local shakeX, shake = useShake()
	local blink = usePulse(props.invul == true, function(now)
		return (math.floor(now * 8) % 2 == 0) and 0.55 or 0
	end)
	local pulse = usePulse(low, function(now)
		return 0.5 + 0.5 * math.sin(now * math.pi * 2 * 1.6)
	end)
	local prev = React.useRef({ hp = hp, max = maxHp })
	React.useEffect(function()
		local p = prev.current
		local dropped = hp < p.hp and maxHp == p.max
		if dropped then
			animFill(f, 0.08)
			animFlash(1, 0.22, nil, nil, 0.25)
			animHit(0, 0.5, nil, nil, 0.55)
			shake(4, 0.2)
			if props.previewLag then
				setLag(props.previewLag)
			else
				animLag(f, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, 0.4)
			end
		else
			animFill(f, hp > p.hp and 0.3 or 0.08)
			if props.previewLag then
				setLag(props.previewLag)
			else
				animLag(f, hp > p.hp and 0.3 or 0.08)
			end
		end
		prev.current = { hp = hp, max = maxHp }
	end, { hp, maxHp, props.previewLag })

	local num = tostring(math.ceil(hp))
	local tagW = textWidth(num) + 4 + 13
	local inside = f * INNER_W >= tagW + 14
	local position = props.position or UDim2.new(0.5, 0, 1, -22)
	local shield = props.shield == true

	local fillTr = React.joinBindings({ blink = blink, pulse = pulse }):map(function(v)
		return math.max(v.blink, v.pulse * 0.3)
	end)
	local tagColor = fill:map(function(v)
		return inside and textColor(v) or hpColor(v)
	end)

	return e(React.Fragment, nil, {
		Vignette = e(Vignette, {
			alpha = React.joinBindings({ pulse = pulse, hit = hit }):map(function(v)
				return math.max(low and (0.35 + 0.3 * v.pulse) or 0, v.hit)
			end),
		}),
		HP = e("Frame", {
			Name = "HP",
			Size = UDim2.fromOffset(W, H),
			Position = shakeX:map(function(x)
				return position + UDim2.fromOffset(x, 0)
			end),
			AnchorPoint = props.anchor or Vector2.new(0.5, 1),
			BackgroundColor3 = INK,
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Shield = shield and e("UIStroke", { Color = SHIELD, Thickness = 2.5 }) or nil,
			Track = e("Frame", {
				Name = "Track",
				Size = UDim2.new(1, -RIM * 2, 1, -RIM * 2),
				Position = UDim2.fromOffset(RIM, RIM),
				BackgroundColor3 = fill:map(trackColor),
				ClipsDescendants = true,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Lag = e("Frame", {
					Size = lag:map(function(v)
						return UDim2.fromScale(math.clamp(v, 0, 1), 1)
					end),
					BackgroundColor3 = rgb(255, 244, 228),
					BackgroundTransparency = 0.08,
					ZIndex = 3,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				Fill = e("Frame", {
					Size = fill:map(function(v)
						return UDim2.fromScale(math.clamp(v, 0, 1), 1)
					end),
					BackgroundColor3 = fill:map(hpColor),
					BackgroundTransparency = fillTr,
					ZIndex = 4,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Flash = e("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = WHITE,
						BackgroundTransparency = flash,
						ZIndex = 5,
					}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				}),
				Tag = e("Frame", {
					Name = "Tag",
					Size = UDim2.new(0, tagW, 1, 0),
					Position = fill:map(function(v)
						return inside and UDim2.new(math.clamp(v, 0, 1), -8, 0, 0) or UDim2.new(math.clamp(v, 0, 1), 6, 0, 0)
					end),
					AnchorPoint = Vector2.new(inside and 1 or 0, 0),
					BackgroundTransparency = 1,
					ZIndex = 8,
				}, {
					List = e("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Right,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
					}),
					Num = e("TextLabel", {
						Text = num,
						FontFace = Style.Font,
						TextSize = TEXT,
						TextColor3 = tagColor,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, textWidth(num), 1, 0),
						LayoutOrder = 1,
						ZIndex = 8,
					}),
					Heart = e("Frame", {
						Size = UDim2.fromOffset(13, 13),
						BackgroundTransparency = 1,
						LayoutOrder = 2,
						ZIndex = 8,
					}, { H = e(Heart, { color = inside and textColor(f) or hpColor(f), zIndex = 8 }) }),
				}),
			}),
			Level = props.level and LEVEL[props.level] and e(LevelPill, { level = props.level }) or nil,
		}),
	})
end

return HpBar
