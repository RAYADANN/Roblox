--!nonstrict
-- RaceHud (ui play-race 14.11, GDD «HUD гонки»): what a racer needs, the centre stays free for the ride.
-- The top centre belongs to the ride HUD (STYLE → combo → trick name: tricks = BOOST in a race), so the race column
-- lives on the RIGHT (where the run Cash / progress bar were — RideHud hides them in a race):
--   PLACE   — «2nd» big in the place colour (gold / silver / bronze / white) with «/ 6»; pops when it changes; under it
--             the gap to the leader («+1.4 s to 1st» red) or «LEADER» (gold) / «FINISHED»
--   TIME    — race time + GATE N/M with one segment per gate (passed = green, next = blinking); «RACE CLOSES IN 0:32»
--             after the first finish (DNF timer). Phone: one compact pill top-left (in the run Cash slot).
--   RACERS  — list like the quest list: place badge, name, BOT tag, gap / time / DNF; me highlighted (phone: top 3 + me)
--   centre top — «MISSED CHECKPOINT» red banner + arrow that turns toward the missed gate (props.arrow binding / number,
--                degrees on screen: 0 = up / straight ahead)
-- Pure display; RaceHost feeds it. Props: dw, dh, tier, race = { place, total, gate, gates, time, gap, closesIn?,
--   standings = { { place, name, bot, me, finished, dnf, gap, time } }, missed = { gate }? }, arrow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useAppear = require(ui.hooks.useAppear)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local R = require(script.Parent.RaceStyle)

local e = React.createElement
local H = Theme.Hud
local P = Theme.Ride
local rgb = Color3.fromRGB

-- 0..1..0 pulse binding (period s) on the shared clock
local function usePulse(period: number, on: boolean)
	local b, set = React.useBinding(0)
	React.useEffect(function()
		if not on then
			set(0)
			return nil
		end
		local t0 = os.clock()
		return FxClock.add(function(now)
			set(0.5 - 0.5 * math.cos((now - t0) / period * math.pi * 2))
		end)
	end, { on })
	return b
end

local function TimeBox(props)
	local r = props.race
	local w = props.w or 270
	local gates = math.max(1, r.gates or 1)
	local blink = usePulse(0.9, true)
	local gateNo = math.min((r.gate or 0) + (if r.finished then 0 else 1), gates)
	if props.compact then -- phone: one pill «1:12.4   GATE 4/8» (or the DNF timer in red)
		return e(Plate, {
			size = UDim2.fromOffset(w, 46),
			position = props.position,
			anchor = props.anchor,
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = H.Dark.edgeT,
			thickness = 2.5,
			corner = 16,
			dots = false,
			zIndex = 2,
		}, {
			T = e(StrokeText, { text = R.Time(r.time), textSize = 32, thickness = 2.5, stroke = P.Ink, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(120, 46), position = UDim2.fromOffset(14, 0), zIndex = 4 }),
			G = e(StrokeText, {
				text = if r.closesIn then ("CLOSES " .. R.Clock(r.closesIn)) else ("GATE %d/%d"):format(gateNo, gates),
				textSize = 20,
				thickness = 2,
				color = if r.closesIn then P.Warn else P.Muted,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(w - 140, 46),
				position = UDim2.fromOffset(126, 0),
				zIndex = 4,
			}),
		})
	end
	local segW = math.clamp(math.floor((w - 24) / gates) - 4, 8, 30)
	local segs = {
		List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i = 1, gates do
		local passed = i <= (r.gate or 0)
		local nextG = i == (r.gate or 0) + 1
		segs["S" .. i] = e("Frame", {
			Size = UDim2.fromOffset(segW, 10),
			BackgroundColor3 = if passed then H.Green.fill[2] else Color3.new(1, 1, 1),
			BackgroundTransparency = if passed then 0 elseif nextG then blink:map(function(k)
				return 0.15 + 0.5 * k
			end) else 0.7,
			LayoutOrder = i,
			ZIndex = 4,
		}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	return e("Frame", { Size = UDim2.fromOffset(w, 160), Position = props.position, AnchorPoint = props.anchor, BackgroundTransparency = 1 }, {
		Time = e(Plate, {
			size = UDim2.fromOffset(w, 66),
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = H.Dark.edgeT,
			thickness = 2.5,
			corner = 18,
			dots = false,
			zIndex = 2,
		}, {
			L = e(StrokeText, { text = "TIME", textSize = 18, thickness = 2, color = P.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(60, 66), position = UDim2.fromOffset(16, 0), zIndex = 4 }),
			T = e(StrokeText, { text = R.Time(r.time), textSize = 44, thickness = 3, stroke = P.Ink, xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(w - 90, 66), position = UDim2.fromOffset(74, 0), zIndex = 4 }),
		}),
		Gates = e(Plate, {
			size = UDim2.fromOffset(w, 54),
			position = UDim2.fromOffset(0, 72),
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = H.Dark.edgeT,
			thickness = 2,
			corner = 16,
			dots = false,
			bgT = 0.1,
			zIndex = 2,
		}, {
			T = e(StrokeText, {
				text = ("GATE  %d / %d"):format(gateNo, gates),
				textSize = 20,
				thickness = 2,
				color = P.Muted,
				size = UDim2.fromOffset(w, 24),
				position = UDim2.fromOffset(0, 4),
				zIndex = 4,
			}),
			Segs = e("Frame", { Size = UDim2.fromOffset(w - 10, 14), Position = UDim2.fromOffset(5, 32), BackgroundTransparency = 1, ZIndex = 4 }, segs),
		}),
		Closes = r.closesIn and e(StrokeText, {
			text = ("RACE CLOSES IN %s"):format(R.Clock(r.closesIn)),
			textSize = 22,
			thickness = 2.5,
			color = P.Warn,
			size = UDim2.fromOffset(w, 26),
			position = UDim2.fromOffset(0, 132),
			zIndex = 4,
		}) or nil,
	})
end

local function PlaceBox(props)
	local r = props.race
	local look = R.PlaceLook(r.place)
	local pop, animPop = useTween(1)
	React.useEffect(function()
		animPop(1, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.3)
	end, { r.place })
	local place = r.place or 0
	local leader = place == 1
	local gap = r.gap or 0
	local w = props.w or 270
	return e("Frame", { Size = UDim2.fromOffset(w, 176), Position = props.position, AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1 }, {
		Box = e(Plate, {
			size = UDim2.fromOffset(w, 120),
			fill = H.Dark.fill,
			edge = look.edge,
			edgeT = if place <= 3 then 0 else 0.55,
			thickness = 3,
			corner = 22,
			dots = false,
			scale = pop,
			zIndex = 2,
		}, {
			Num = e(StrokeText, {
				text = tostring(place),
				textSize = 104,
				thickness = 5,
				gradient = Theme.Seq(look.fill),
				color = Color3.new(1, 1, 1),
				stroke = look.edge,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(w / 2 - 6, 120),
				position = UDim2.fromOffset(0, -2),
				zIndex = 4,
			}),
			Suf = e(StrokeText, {
				text = R.Suffix(place),
				textSize = 44,
				thickness = 3,
				gradient = Theme.Seq(look.fill),
				stroke = look.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(70, 50),
				position = UDim2.fromOffset(w / 2, 16),
				zIndex = 4,
			}),
			Of = e(StrokeText, {
				text = "/ " .. tostring(r.total or 0),
				textSize = 28,
				thickness = 2.5,
				color = P.Muted,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(90, 34),
				position = UDim2.fromOffset(w / 2 + 2, 68),
				zIndex = 4,
			}),
		}),
		Gap = e(Plate, {
			size = UDim2.fromOffset(w, 44),
			position = UDim2.fromOffset(0, 128),
			fill = if leader then H.Gold.fill else H.Dark.fill,
			edge = if leader then H.Gold.edge else H.Dark.edge,
			edgeT = if leader then 0 else H.Dark.edgeT,
			thickness = 2.5,
			corner = 16,
			dots = false,
			zIndex = 2,
		}, {
			T = e(StrokeText, {
				text = if r.finished then "FINISHED" elseif leader then "LEADER" else (R.Gap(gap) .. " s to 1st"),
				textSize = 24,
				thickness = 2.5,
				color = if leader or r.finished then Color3.new(1, 1, 1) else H.Behind,
				stroke = if leader then H.Gold.edge else P.Ink,
				zIndex = 4,
			}),
		}),
	})
end

local function RacerRow(props)
	local s = props.s
	local look = R.PlaceLook(s.place)
	local a = useAppear(props.index, { stagger = 0.04 })
	local w, h = props.w, props.h
	local right = if s.dnf then "DNF" elseif s.finished then (if s.time then R.Time(s.time) else "FIN") elseif (s.place or 0) == 1 then "" else R.Gap(s.gap or 0)
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(0, props.y),
		BackgroundTransparency = 1,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
	}, {
		Bg = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = if s.me then H.Ice.fill[3] else P.Panel,
			BackgroundTransparency = if s.me then 0.1 else P.PanelT,
			ZIndex = 1,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			S = s.me and e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) or nil,
		}),
		Badge = e(Plate, {
			size = UDim2.fromOffset(h - 8, h - 8),
			position = UDim2.fromOffset(4, 4),
			fill = look.fill,
			edge = look.edge,
			thickness = 2,
			corner = 10,
			dots = false,
			zIndex = 2,
		}, {
			T = e(StrokeText, { text = tostring(s.place or "-"), textSize = math.floor(h * 0.55), thickness = 2, stroke = look.edge, zIndex = 3 }),
		}),
		Name = e(StrokeText, {
			text = s.name or "?",
			textSize = math.floor(h * 0.5),
			scaled = true,
			thickness = 2,
			color = if s.dnf then P.Muted else Color3.new(1, 1, 1),
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(w - h - 116, h),
			position = UDim2.fromOffset(h + 6, 0),
			zIndex = 2,
		}),
		Bot = s.bot and e("Frame", {
			Size = UDim2.fromOffset(40, 20),
			Position = UDim2.fromOffset(w - 110, h / 2),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = rgb(120, 130, 160),
			ZIndex = 2,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			T = e(StrokeText, { text = "BOT", textSize = 13, thickness = 1.5, zIndex = 3 }),
		}) or nil,
		Right = e(StrokeText, {
			text = right,
			textSize = math.floor(h * 0.48),
			thickness = 2,
			color = if s.finished then H.Ahead elseif s.dnf then P.Warn else P.Muted,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(64, h),
			position = UDim2.fromOffset(w - 72, 0),
			zIndex = 2,
		}),
	})
end

local function Standings(props)
	local list = table.clone(props.standings or {})
	table.sort(list, function(a, b)
		return (a.place or 99) < (b.place or 99)
	end)
	if props.compact then -- top 3 + me
		local out, meIn = {}, false
		for i, s in list do
			if i <= 3 then
				table.insert(out, s)
				meIn = meIn or s.me
			end
		end
		if not meIn then
			for _, s in list do
				if s.me then
					table.insert(out, s)
				end
			end
		end
		list = out
	end
	local h = if #list > 6 then 32 else 38
	local w = props.w
	local kids = {}
	for i, s in list do
		kids["R" .. (s.slot or i)] = e(RacerRow, { s = s, index = i, w = w, h = h, y = (i - 1) * (h + 5) })
	end
	return e("Frame", { Size = UDim2.fromOffset(w, #list * (h + 5)), Position = props.position, AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1 }, kids)
end

-- arrow toward the missed gate: a CanvasGroup (clipping inside works while the group itself is rotated)
local function Arrow(props)
	local function shape(scale, color, z)
		local s = 84 * scale
		return {
			Clip = e("Frame", { Size = UDim2.fromOffset(120, 62), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z }, {
				Head = e("Frame", {
					Size = UDim2.fromOffset(s, s),
					Position = UDim2.fromOffset(60, 62),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Rotation = 45,
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					ZIndex = z,
				}),
			}),
			Stem = e("Frame", {
				Size = UDim2.fromOffset(38 * scale, 66 * scale),
				Position = UDim2.fromOffset(60, 60),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z,
			}),
		}
	end
	local back = shape(1.18, P.Ink, 1)
	local front = shape(1, P.Warn, 2)
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(120, 140),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = props.angle or 0,
		GroupTransparency = props.alpha,
	}, {
		Back = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, back),
		Front = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, front),
	})
end

local function Missed(props)
	local pulse = usePulse(0.8, true)
	local a = useAppear(1, { stagger = 0 })
	return e("Frame", {
		Size = UDim2.fromOffset(560, 260),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", {
			Scale = a:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		Arrow = e(Arrow, {
			position = UDim2.fromOffset(280, 72),
			angle = props.angle,
			alpha = pulse:map(function(k)
				return 0.25 * k
			end),
		}),
		Banner = e(Plate, {
			size = UDim2.fromOffset(520, 96),
			position = UDim2.fromOffset(280, 200),
			anchor = Vector2.new(0.5, 0.5),
			fill = H.Red.fill,
			edge = H.Red.edge,
			thickness = 3,
			corner = 22,
			dots = 120,
			zIndex = 2,
		}, {
			T = e(StrokeText, { text = "MISSED CHECKPOINT", textSize = 44, thickness = 3, stroke = H.Red.edge, size = UDim2.fromOffset(520, 52), position = UDim2.fromOffset(0, 6), zIndex = 4 }),
			S = e(StrokeText, {
				text = ("Go back through gate %d"):format(props.gate or 0),
				textSize = 22,
				thickness = 2,
				stroke = H.Red.edge,
				size = UDim2.fromOffset(520, 28),
				position = UDim2.fromOffset(0, 58),
				zIndex = 4,
			}),
		}),
	})
end

local function RaceHud(props)
	local r = props.race
	if not r then
		return nil
	end
	local dw, dh = props.dw or 1280, props.dh or 720
	local phone = props.tier == "phone"
	local kids = {}
	if phone then
		-- right column under the Roblox top bar; the time pill takes the run Cash slot (top left, RideHud hides Cash)
		local w, top, right = 230, 62, 14
		kids.Place = e(PlaceBox, { race = r, w = w, position = UDim2.fromOffset(dw - right, top) })
		kids.Time = e(TimeBox, { race = r, compact = true, w = 240, position = UDim2.fromOffset(16, 76) })
		kids.List = e(Standings, { standings = r.standings, compact = true, w = w, position = UDim2.fromOffset(dw - right, top + 182) })
	else
		local w, top, right = 270, 14, 24
		local timeH = if r.closesIn then 164 else 134
		kids.Place = e(PlaceBox, { race = r, w = w, position = UDim2.fromOffset(dw - right, top) })
		kids.Time = e(TimeBox, { race = r, w = w, position = UDim2.fromOffset(dw - right, top + 182), anchor = Vector2.new(1, 0) })
		kids.List = e(Standings, { standings = r.standings, w = w, position = UDim2.fromOffset(dw - right, top + 182 + timeH) })
	end
	kids.Missed = r.missed and e(Missed, { gate = r.missed.gate, angle = props.arrow, position = UDim2.fromOffset(dw / 2, dh * 0.42) }) or nil
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, kids)
end

return RaceHud
