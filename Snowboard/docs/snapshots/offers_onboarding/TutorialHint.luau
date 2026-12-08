--!nonstrict
-- TutorialHint (Snowboard ui, tutorial 11.11 — lead decision, Daniil «обучение — коротко»): the 4 first-run hints of
-- client/Tutorial (via Bridge.Tutorial: Step() / Changed / Completed). Pure view: no game logic here.
--   Look = HUD v3 palette (Theme.Ride, like hud/UberHint): one dark glass pill, white words, ice-blue rim breathing at
--   ~1 Hz, keys drawn as chunky key caps (white→ice gradient, ink rim, darker «thickness» under them). 4 dots under the pill
--   = progress (done / now / next). Big but short: 1–5 words.
--   Place: top centre UNDER the STYLE / combo / trick-name stack (PC y 192, phone y 140): the rider and the track below
--   the horizon stay free. Never blocks input (Interactable = false, no buttons).
--   Motion: in = drop 18 px + scale 0.86→1 (Back 0.28 s) + fade; idle = bob ±2 px and rim breath; step done = «NICE!»
--   pop in the pill (0.45 s, accent) then out (Quad In 0.18 s); next hint comes in after it.
--   Device: PC keys (A D / SPACE / W S / LMB / E), gamepad (L STICK / A / RT / B — last input = gamepad), phone = words
--   + a pointer to the real touch button (pulsing accent ring + bobbing tag «HOLD» / «TAP» / «GRAB» / «DRAG < >»),
--   positions from hud/TouchLayout (= hud/TouchControls).
-- Props: dw, dh (HUD design size), touch (bool), device ("pc"|"pad"|"touch", stories only — else auto).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local Style = require(ui.util.Style)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)
local TouchLayout = require(script.Parent.TouchLayout)

local e = React.createElement
local P = Theme.Ride
local rgb = Color3.fromRGB

-- text of each hint: { "k", key } = key cap, { "t", word }, { "s" } = separator dot
local CONTENT = {
	pc = {
		{ { "k", "A" }, { "k", "D" }, { "t", "TURN" } },
		{ { "t", "HOLD" }, { "k", "SPACE" }, { "t", "JUMP" } },
		{ { "k", "A" }, { "k", "D" }, { "t", "SPIN" }, { "s" }, { "k", "W" }, { "k", "S" }, { "t", "FLIP" }, { "s" }, { "k", "LMB" }, { "t", "GRAB" } },
		{ { "k", "E" }, { "t", "BOOST" } },
	},
	pad = {
		{ { "k", "L STICK" }, { "t", "TURN" } },
		{ { "t", "HOLD" }, { "k", "A" }, { "t", "JUMP" } },
		{ { "k", "L STICK" }, { "t", "SPIN / FLIP" }, { "s" }, { "k", "RT" }, { "t", "GRAB" } },
		{ { "k", "B" }, { "t", "BOOST" } },
	},
	touch = {
		{ { "t", "DRAG" }, { "k", "<  >" }, { "t", "TURN" } },
		{ { "t", "HOLD" }, { "k", "JUMP" } },
		{ { "k", "STICK" }, { "t", "SPIN / FLIP" }, { "s" }, { "t", "HOLD" }, { "k", "GRAB" } },
		{ { "t", "TAP" }, { "k", "BOOST" } },
	},
}
-- phone: which button each hint points at, and the tag over it
local POINT = {
	{ key = "Stick", tag = "DRAG  <  >" },
	{ key = "Jump", tag = "HOLD" },
	{ key = "Tuck", tag = "GRAB" },
	{ key = "Boost", tag = "TAP" },
}

local SIZE = { -- design px
	pc = { h = 72, key = 50, keyTs = 30, ts = 40, gap = 10, pad = 24, y = 192, sep = 22, dot = 8 },
	touch = { h = 54, key = 38, keyTs = 22, ts = 28, gap = 8, pad = 18, y = 140, sep = 16, dot = 6 },
}
local KEY_FILL = Theme.Seq({ rgb(255, 255, 255), rgb(214, 238, 255) })

local function isPad(): boolean
	local t = UserInputService:GetLastInputType()
	return t.Name:sub(1, 7) == "Gamepad"
end

local function measure(parts, s)
	local ws, total = {}, 0
	for i, p in parts do
		local w
		if p[1] == "k" then
			w = math.max(s.key, Style.TextWidth(p[2], s.keyTs) + 24)
		elseif p[1] == "t" then
			w = Style.TextWidth(p[2], s.ts) + 6
		else
			w = s.sep
		end
		ws[i] = w
		total += w + (if i > 1 then s.gap else 0)
	end
	return ws, total + s.pad * 2
end

local function KeyCap(props)
	local s = props.s
	return e("Frame", { Size = UDim2.fromOffset(props.w, s.key + 4), BackgroundTransparency = 1, LayoutOrder = props.order }, {
		Base = e("Frame", { -- the key's «thickness»
			Size = UDim2.fromOffset(props.w, s.key),
			Position = UDim2.fromOffset(0, 4),
			BackgroundColor3 = P.AccentDeep,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Edge = e("UIStroke", { Color = P.Ink, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
		Top = e("Frame", {
			Size = UDim2.fromOffset(props.w, s.key),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Fill = e("UIGradient", { Color = KEY_FILL, Rotation = 90 }),
			Edge = e("UIStroke", { Color = P.Ink, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			T = e(StrokeText, { text = props.text, textSize = s.keyTs, color = P.Ink, thickness = 0, zIndex = 3 }),
		}),
	})
end

local function Content(props)
	local s, parts = props.s, props.parts
	local ws = props.ws
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, s.gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, p in parts do
		if p[1] == "k" then
			kids["P" .. i] = e(KeyCap, { text = p[2], w = ws[i], s = s, order = i })
		elseif p[1] == "t" then
			kids["P" .. i] = e(StrokeText, {
				text = p[2],
				textSize = s.ts,
				thickness = 3,
				stroke = P.Ink,
				size = UDim2.fromOffset(ws[i], s.h),
				layoutOrder = i,
			})
		else
			kids["P" .. i] = e(StrokeText, {
				text = "·",
				textSize = s.ts,
				thickness = 2,
				color = P.Accent,
				stroke = P.Ink,
				size = UDim2.fromOffset(ws[i], s.h),
				layoutOrder = i,
			})
		end
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, kids)
end

-- progress: 4 dots under the pill (done = accent, now = white and bigger, next = dim)
local function Dots(props)
	local s = props.s
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, s.dot),
		}),
	}
	for i = 1, 4 do
		local now = i == props.step
		local d = if now then s.dot + 4 else s.dot
		kids["D" .. i] = e("Frame", {
			Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = if now then P.Text elseif i < props.step then P.Accent else P.Panel,
			BackgroundTransparency = if now or i < props.step then 0 else 0.3,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = P.Ink, Thickness = 1.5 }),
		})
	end
	return e("Frame", {
		Size = UDim2.new(1, 0, 0, s.dot + 6),
		Position = UDim2.new(0, 0, 1, 8),
		BackgroundTransparency = 1,
	}, kids)
end

-- phone: pulsing ring around the touch button + a bobbing tag above it (pointer under the tag)
local function Pointer(props)
	local b = TouchLayout[props.target] -- (not `key`: React keeps that prop for itself)
	local c = TouchLayout.Centre(props.target, props.dw, props.dh)
	local size = b.size
	local tagW = Style.TextWidth(props.tag, 24) + 30
	local a = props.a
	return e("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(c.X, c.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 25,
	}, {
		Ring = e("Frame", {
			Size = props.pulse:map(function(p)
				local k = 1.08 + 0.22 * p
				return UDim2.fromOffset(size * k, size * k)
			end),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", {
				Color = P.Accent,
				Thickness = 4,
				Transparency = React.joinBindings({ a = a, p = props.pulse }):map(function(v)
					return 1 - math.clamp(v.a, 0, 1) * (1 - 0.75 * v.p)
				end),
			}),
		}),
		Tag = e("CanvasGroup", {
			Size = UDim2.fromOffset(tagW, 44),
			Position = props.bob:map(function(y)
				return UDim2.new(0.5, 0, 0, -18 - y * 6)
			end),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			GroupTransparency = a:map(function(v)
				return 1 - math.clamp(v, 0, 1)
			end),
		}, {
			Pill = e("Frame", {
				Size = UDim2.fromOffset(tagW, 34),
				BackgroundColor3 = P.Accent,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
				Edge = e("UIStroke", { Color = P.Ink, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				T = e(StrokeText, { text = props.tag, textSize = 24, thickness = 2.5, stroke = P.Ink, zIndex = 3 }),
			}),
			Tip = e("Frame", { -- the pointer: a turned square under the tag
				Size = UDim2.fromOffset(14, 14),
				Position = UDim2.new(0.5, 0, 0, 34),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = 45,
				BackgroundColor3 = P.Accent,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, {
				Edge = e("UIStroke", { Color = P.Ink, Thickness = 2.5 }),
			}),
		}),
	})
end

local function TutorialHint(props)
	local T = Bridge.Tutorial
	local want, setWant = React.useState(function()
		return T and T.Step() or nil
	end)
	local shown, setShown = React.useState(want)
	local pad, setPad = React.useState(false)
	local a, animA = useTween(0)
	local nice, animNice = useTween(0)
	local pulse, setPulse = React.useBinding(0)
	local bob, setBob = React.useBinding(0)
	local st = React.useRef({ token = 0, niceUntil = 0 }).current

	useSignal(T and T.Changed, function(step)
		setWant(step)
	end)
	useSignal(T and T.Completed, function(step)
		if step == shown then
			st.niceUntil = os.clock() + 0.45
			animNice(1, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		end
	end)

	React.useEffect(function()
		return FxClock.add(function(now)
			setPulse(0.5 + 0.5 * math.sin(now * 2 * math.pi))
			setBob(0.5 + 0.5 * math.sin(now * 1.6 * 2 * math.pi))
			if props.device == nil and not props.touch then
				local p = isPad()
				setPad(function(old)
					return if old == p then old else p
				end)
			end
		end)
	end, { props.device, props.touch })

	-- step change: out (after the «NICE!» if it plays) → swap → in
	React.useEffect(function()
		if want == shown then
			if want ~= nil and a:getValue() < 1 then
				animA(1, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end
			return nil
		end
		st.token += 1
		local my = st.token
		local wait = math.max(0, st.niceUntil - os.clock())
		local thread = task.delay(wait, function()
			if my ~= st.token then
				return
			end
			if shown == nil then
				setShown(want)
				animNice(0, 0.01)
				animA(1, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
				return
			end
			animA(0, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, nil, function()
				if my == st.token then
					setShown(want)
					animNice(0, 0.01)
					if want ~= nil then
						animA(1, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, 0.12)
					end
				end
			end)
		end)
		return function()
			pcall(task.cancel, thread)
		end
	end, { want, shown })

	if shown == nil then
		return nil
	end
	local device = props.device or (if props.touch then "touch" elseif pad then "pad" else "pc")
	local s = if device == "touch" then SIZE.touch else SIZE.pc
	local parts = CONTENT[device][shown]
	if not parts then
		return nil
	end
	local ws, w = measure(parts, s)
	local niceW = Style.TextWidth("NICE!", s.ts + 6) + s.pad * 2
	w = math.max(w, niceW)
	local point = device == "touch" and POINT[shown] or nil

	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 20 }, {
		Hint = e("CanvasGroup", {
			Size = UDim2.fromOffset(w + 16, s.h + s.dot + 40),
			Position = React.joinBindings({ a = a, b = bob }):map(function(v)
				return UDim2.new(0.5, 0, 0, s.y - 18 * (1 - math.clamp(v.a, 0, 1)) + 2 * (v.b - 0.5))
			end),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			GroupTransparency = a:map(function(v)
				return 1 - math.clamp(v, 0, 1)
			end),
			Visible = a:map(function(v)
				return v > 0.01
			end),
			Interactable = false,
			ZIndex = 20,
		}, {
			Scale = e("UIScale", {
				Scale = React.joinBindings({ a = a, n = nice }):map(function(v)
					return (0.86 + 0.14 * math.clamp(v.a, 0, 1.2)) * (1 + 0.08 * math.sin(math.clamp(v.n, 0, 1) * math.pi))
				end),
			}),
			Pill = e("Frame", {
				Size = UDim2.fromOffset(w, s.h),
				Position = UDim2.fromOffset(8, 8),
				BackgroundColor3 = P.Panel,
				BackgroundTransparency = 0.18,
				BorderSizePixel = 0,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, s.h // 2) }),
				Rim = e("UIStroke", {
					Color = nice:map(function(n)
						return P.Accent:Lerp(P.Text, math.clamp(n, 0, 1))
					end),
					Thickness = pulse:map(function(p)
						return 2.5 + 2 * p
					end),
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Sheen = e("UIGradient", { -- glass: a touch lighter on top
					Color = Theme.Seq({ rgb(255, 255, 255), rgb(170, 185, 215) }),
					Rotation = 90,
				}),
				Body = e("CanvasGroup", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					GroupTransparency = nice:map(function(n)
						return math.clamp(n, 0, 1)
					end),
				}, {
					Content = e(Content, { parts = parts, ws = ws, s = s }),
				}),
				Nice = e(StrokeText, {
					text = "NICE!",
					textSize = s.ts + 6,
					thickness = 3,
					color = P.Accent,
					stroke = P.Ink,
					transparency = nice:map(function(n)
						return 1 - math.clamp(n, 0, 1)
					end),
					zIndex = 4,
				}),
				Dots = e(Dots, { s = s, step = shown }),
			}),
		}),
		Pointer = point and e(Pointer, { target = point.key, tag = point.tag, dw = props.dw, dh = props.dh, a = a, pulse = pulse, bob = bob }) or nil,
	})
end

return TutorialHint
