--!nonstrict
-- TrickCallouts (Snowboard ui v3, 10.11 — Daniil 14:45: «текст закрывает почти весь экран, слишком много цветов»):
-- the words of a trick, in the trick column at the LEFT edge under the combo block (RideHud places it). Nothing in the
-- centre of the screen. One palette (Theme.Ride): white + accent + warning.
--   name  — the trick in the air, white, one line (long names shrink / wrap into the same 34 px box): «BACKFLIP 540 INDY»
--           (attribute Trick, updated as it grows, small 1.08 → 1 punch on change); on a rail «50-50 GRIND» in the accent.
--           Ride.Trick kind "Air" fixes the final name + «+1,250» (accent) [+ «REPEAT ×0.5» warning].
--   tweak — while a grab is held (attributes Grab / Tweak): a thin line under the name, accent at ≥ 0.8 = «TWEAK!».
--   feed  — ONE queue for everything short: exclamation (NICE! / HUGE! / MASSIVE! / INSANE! — accent), landing (CLEAN /
--           SLOPPY ×0.5 — warning), bonuses («NEAR MISS +100»). Max 2 lines visible, each lives 1.0 s, small text,
--           no plates. An exclamation and a landing that arrive together share one line: «HUGE!  CLEAN».
-- v5: the trick NAME moved to the top centre under the combo block (props namePosition = UDim2 with a top-centre anchor,
-- nameWidth, k); the points row is gone (the combo shows them). The left column keeps TWEAK and the feed.
-- All Ride signals are optional (nil-safe). Props: width, position (UDim2, top-left of the column), namePosition, nameWidth, k.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)
local L = require(script.Parent.TrickLook)

local e = React.createElement
-- bike v2 (coder-ride): the stretch word comes from TrickConfig (bike: «EXTEND»), the snowboard one by default
local TrickConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig")) :: any
local TWEAK_WORD: string = if type(TrickConfig.TweakWord) == "string" then TrickConfig.TweakWord else "TWEAK"
local P = Theme.Ride

local NAME_H = 34 -- name box (long names shrink / wrap inside it)
local SUB_Y, SUB_H = 36, 22 -- points / tweak row
local FEED_Y, LINE_H = 30, 24
local FEED_MAX, FEED_LIFE = 2, 1.0
local MERGE_WINDOW = 0.35 -- s: exclamation + landing within this time share one line

local function repeatText(v: number?): string?
	if type(v) ~= "number" or v >= 0.999 then
		return nil
	end
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return "REPEAT ×" .. s
end

-- a row of coloured parts (autoX TextLabels)
local function Parts(props)
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, p in props.parts do
		kids["P" .. i] = e("TextLabel", {
			Text = p.text,
			FontFace = Style.Font,
			TextSize = p.size or props.size or 18,
			TextColor3 = p.color or P.Text,
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, props.height),
			LayoutOrder = i,
		}, {
			Stroke = e("UIStroke", { Color = P.Ink, Thickness = p.thickness or 2, LineJoinMode = Enum.LineJoinMode.Round }),
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(props.width, props.height),
		Position = props.position,
		BackgroundTransparency = 1,
	}, kids)
end

-- ── tweak line (live while a grab is held) ────────────────────────────────────────────────────────────────
local function TweakLine(props)
	local k, setK = React.useBinding(0)
	local on, setOn = React.useState(false)
	React.useEffect(function()
		return FxClock.add(function()
			local ch = Bridge.Player and Bridge.Player.Character
			local g = ch and ch:GetAttribute("Grab")
			local t = ch and ch:GetAttribute("Tweak")
			local held = type(g) == "string" and g ~= ""
			setOn(function(old)
				return if old == held then old else held
			end)
			setK(if held and type(t) == "number" then math.clamp(t, 0, 1) else 0)
		end)
	end, {})
	if not on then
		return nil
	end
	local W = 120
	return e("Frame", { Size = UDim2.fromOffset(W + 80, SUB_H), Position = props.position, BackgroundTransparency = 1 }, {
		Track = e("Frame", {
			Size = UDim2.fromOffset(W, 4),
			Position = UDim2.fromOffset(2, SUB_H / 2 - 2),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = P.PanelT,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Mark = e("Frame", { -- 0.8 = the tweak counts
				Size = UDim2.fromOffset(2, 8),
				Position = UDim2.new(0.8, -1, 0.5, -4),
				BackgroundColor3 = P.Text,
				BackgroundTransparency = 0.3,
				BorderSizePixel = 0,
				ZIndex = 3,
			}),
			Fill = e("Frame", {
				Size = k:map(function(v)
					return UDim2.fromScale(v, 1)
				end),
				BackgroundColor3 = k:map(function(v)
					return if v >= 0.8 then P.Accent else P.Text
				end),
				BorderSizePixel = 0,
				ZIndex = 2,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Label = e(StrokeText, {
			text = k:map(function(v)
				return if v >= 0.8 then TWEAK_WORD .. "!" else TWEAK_WORD
			end),
			textSize = 15,
			thickness = 1.5,
			color = k:map(function(v)
				return if v >= 0.8 then P.Accent else P.Muted
			end),
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(70, SUB_H),
			position = UDim2.fromOffset(W + 10, 0),
		}),
	})
end

-- ── the trick name: one line, centred (v5: lives under the combo block, top centre) ───────────────────────────
local function Name(props)
	local W = props.width
	local s, animS = useTween(1)
	React.useEffect(function()
		animS(1, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1.08)
	end, { props.text })
	local rep = repeatText(props.variety)
	local text = props.text
	if rep then
		text = text .. "  " .. rep
	end
	local h = math.floor(NAME_H * (props.k or 1) + 0.5)
	return e("Frame", {
		Size = UDim2.fromOffset(W, h),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		T = e(StrokeText, {
			text = text,
			textSize = math.floor(24 * (props.k or 1) + 0.5),
			scaled = true,
			minSize = 13,
			thickness = 2.5,
			color = if props.grind then P.Accent else P.Text,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Center,
			size = UDim2.fromScale(1, 1),
			transparency = props.fade,
		}),
		Punch = e("UIScale", { Scale = s }),
	})
end

-- ── one feed line ─────────────────────────────────────────────────────────────────────────────────────────
local function FeedLine(props)
	local W = props.width
	local inT, animIn = useTween(1)
	local y, animY = useTween(props.slot * LINE_H)
	React.useEffect(function()
		animIn(0, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end, {})
	React.useEffect(function()
		animY(props.slot * LINE_H, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end, { props.slot })
	local out, animOut = useTween(0)
	React.useEffect(function()
		local left = math.max(0, props.item.dies - os.clock())
		animOut(1, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, math.max(0, left - 0.2))
	end, { props.item.dies })
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(W + 20, LINE_H),
		Position = React.joinBindings({ y = y, i = inT }):map(function(v)
			return UDim2.fromOffset(-10 * v.i, v.y)
		end),
		GroupTransparency = React.joinBindings({ i = inT, o = out }):map(function(v)
			return math.max(v.i, v.o)
		end),
		BackgroundTransparency = 1,
	}, {
		Row = e(Parts, { parts = props.item.parts, width = W, height = LINE_H, size = 18 }),
	})
end

local function TrickCallouts(props)
	local W = props.width or 300
	local Ride = Bridge.Ride
	local name, setName = React.useState(nil) -- { text, points, variety, grind }
	local fade, setFade = React.useBinding(0)
	local feed, setFeed = React.useState({}) -- newest first: { id, kind, parts, at, dies }
	local seq = React.useRef(0)
	local st = React.useRef({ last = "", hideAt = nil, finalAt = 0 }).current

	local function hideLater(delay)
		st.hideAt = os.clock() + delay
	end

	-- push a line into the feed; exclamation + landing that come together merge into one line
	local function push(kind: string, parts)
		seq.current += 1
		local id = seq.current
		local now = os.clock()
		setFeed(function(old)
			local top = old[1]
			if top and now - top.at < MERGE_WINDOW and ((kind == "land" and top.kind == "excl") or (kind == "excl" and top.kind == "land")) then
				local merged = if kind == "excl" then table.clone(parts) else table.clone(top.parts)
				for _, p in (if kind == "excl" then top.parts else parts) do
					table.insert(merged, p)
				end
				local list = { { id = top.id, kind = "both", parts = merged, at = top.at, dies = now + FEED_LIFE } }
				for i = 2, math.min(#old, FEED_MAX) do
					table.insert(list, old[i])
				end
				return list
			end
			local list = { { id = id, kind = kind, parts = parts, at = now, dies = now + FEED_LIFE } }
			for i = 1, math.min(#old, FEED_MAX - 1) do
				table.insert(list, old[i])
			end
			return list
		end)
	end

	-- expire feed lines
	React.useEffect(function()
		return FxClock.add(function(now)
			setFeed(function(old)
				local keep, changed = {}, false
				for _, it in old do
					if now < it.dies then
						table.insert(keep, it)
					else
						changed = true
					end
				end
				return if changed then keep else old
			end)
		end)
	end, {})

	-- live trick name from the character attributes (Trick / Grinding)
	React.useEffect(function()
		return FxClock.add(function(now)
			local ch = Bridge.Player and Bridge.Player.Character
			if not ch then
				return
			end
			local t = ch:GetAttribute("Trick")
			local grind = ch:GetAttribute("Grinding") == true
			if type(t) ~= "string" then
				t = ""
			end
			if t == "" and grind then
				t = "GRIND"
			end
			if t ~= "" and t ~= st.last and now > st.finalAt then
				st.last = t
				st.hideAt = nil
				setFade(0)
				setName({ text = string.upper(t), grind = grind })
			elseif t == "" and st.last ~= "" then
				st.last = ""
				if st.hideAt == nil then
					hideLater(0.8)
				end
			end
			if st.hideAt then
				local k = now - st.hideAt
				if k >= 0 then
					setFade(math.clamp(k / 0.2, 0, 1))
					if k > 0.2 then
						st.hideAt = nil
						setName(nil)
					end
				end
			end
		end)
	end, {})

	useSignal(Ride and Ride.Trick, function(tr)
		if type(tr) ~= "table" or not tr.name then
			return
		end
		if tr.kind == "Air" then
			st.finalAt = os.clock() + 0.6 -- the final name stays, the attribute may already be cleared
			st.last = string.upper(tr.name)
			setFade(0)
			setName({ text = string.upper(tr.name), points = tr.points, variety = tr.variety })
			hideLater(1.1)
			local x = L.Exclaim(tr.points)
			if x then
				push("excl", { { text = x.text, color = P.Accent, size = 20 } })
			end
			return
		end
		-- bonus / grind: «NEAR MISS +100» [REPEAT ×0.5]
		local parts = { { text = string.upper(tr.name) } }
		if (tr.points or 0) > 0 then
			table.insert(parts, { text = "+" .. Style.Commas(tr.points), color = P.Accent })
		end
		local rp = repeatText(tr.variety)
		if rp then
			table.insert(parts, { text = rp, color = P.Warn, size = 15, thickness = 1.5 })
		end
		push("bonus", parts)
	end)
	useSignal(Ride and Ride.Landed, function(info)
		local sloppy = type(info) == "table" and info.quality == "Sloppy"
		push("land", { if sloppy then { text = "SLOPPY ×0.5", color = P.Warn } else { text = "CLEAN" } })
		if st.hideAt == nil and st.last ~= "" then
			hideLater(0.5)
		end
	end)
	useSignal(Bridge.Run.RunStarted, function()
		st.last, st.hideAt = "", nil
		setName(nil)
		setFeed({})
	end)

	local lines = {}
	for slot, it in feed do
		lines["L" .. it.id] = e(FeedLine, { item = it, slot = slot - 1, width = W })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(W, (props.feedY or FEED_Y) + FEED_MAX * LINE_H),
		Position = props.position,
		BackgroundTransparency = 1,
	}, {
		Name = name and e(Name, {
			text = name.text,
			variety = name.variety,
			grind = name.grind,
			fade = fade,
			width = props.nameWidth or W,
			k = props.k,
			position = props.namePosition or UDim2.fromOffset(0, 0),
		}) or nil,
		Tweak = e(TweakLine, { position = UDim2.fromOffset(0, 0) }),
		Feed = e("Frame", {
			Size = UDim2.fromOffset(W, FEED_MAX * LINE_H),
			Position = UDim2.fromOffset(0, props.feedY or FEED_Y), -- ui-phone v2: 26 on a phone (column out of the stick ring)
			BackgroundTransparency = 1,
		}, lines),
	})
end

return TrickCallouts
