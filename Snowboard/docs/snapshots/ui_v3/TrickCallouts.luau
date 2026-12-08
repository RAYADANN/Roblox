--!nonstrict
-- TrickCallouts (Snowboard ui v2, 10.11 — GDD §3-bis): the words of a trick, under the combo meter, above the rider.
--   name    — the trick in the air, big: «BACKFLIP 540 INDY» (character attribute Trick, updated as it grows; punches
--             in on every change); on a rail «50-50 GRIND» (Trick / Grinding). Ride.Trick kind "Air" sets the final
--             name + «+450» points line.
--   landing — Ride.Landed({quality}): CLEAN! (green) / SLOPPY x0.5 (yellow) stamp, tilted, punch 1.8 → 1, 0.9 s.
--   bonuses — Ride.Trick kind "Bonus" | "Grind": short chips «NEAR MISS +100», «SPEED +50», «BIG AIR», «LONG CARVE»,
--             «GRIND» — pop in under the name, rise and fade in 1.3 s, max 3.
-- v5 (trick-presentation 10.11, SSX): long names wrap to 2 lines (≤ ~44 chars: «BACKSIDE RODEO 720 MUTE TWEAK»), tweak
--   bar under the name while a grab is held (attributes Grab / Tweak 0..1, gold at ≥ 0.8 = «TWEAK!»), «REPEAT ×0.5» pill
--   from Ride.Trick variety < 1 (also on chips), exclamation word by points (TrickLook.Exclaims: NICE! / HUGE! /
--   MASSIVE! / INSANE!) on the landed trick, between the name and the CLEAN stamp.
-- All Ride signals are optional (nil-safe). Props: top (design y of the name line).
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
local Plate = require(ui.components.Plate)
local L = require(script.Parent.TrickLook)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local NAME_W = 760
local LONG = 24 -- chars: longer names go on two lines
local function nameH(text: string): number
	return if #text > LONG then 100 else 60
end
local function repeatText(v: number?): string?
	if type(v) ~= "number" or v >= 0.999 then
		return nil
	end
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return "REPEAT ×" .. s
end

-- ── tweak bar (live while a grab is held) ─────────────────────────────────────────────────────────────────
local function TweakBar(props)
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
	local W = 260
	return e("Frame", {
		Size = UDim2.fromOffset(W + 120, 30),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		Track = e("Frame", {
			Size = UDim2.fromOffset(W, 16),
			Position = UDim2.fromOffset(0, 7),
			BackgroundColor3 = H.Dark.fill[2],
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = H.Gold.edge, Thickness = 2.5 }),
			Mark = e("Frame", { -- 0.8 = the tweak counts
				Size = UDim2.fromOffset(3, 16),
				Position = UDim2.new(0.8, -1, 0, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.3,
				BorderSizePixel = 0,
				ZIndex = 3,
			}),
			Fill = e("Frame", {
				Size = k:map(function(v)
					return UDim2.new(v, 0, 1, 0)
				end),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = Theme.Seq(H.Gold.fill), Rotation = 90 }),
			}),
		}),
		Label = e(StrokeText, {
			text = k:map(function(v)
				return if v >= 0.8 then "TWEAK!" else "TWEAK"
			end),
			textSize = 24,
			thickness = 2.5,
			color = k:map(function(v)
				return if v >= 0.8 then H.Gold.fill[1] else Color3.new(1, 1, 1)
			end),
			stroke = H.Gold.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(110, 30),
			position = UDim2.fromOffset(W + 10, 0),
		}),
	})
end
local CHIP_LIFE, CHIP_MAX = 1.3, 3

-- ── the trick name ──────────────────────────────────────────────────────────────────────────────────────
local function Name(props)
	local s, animS = useTween(1)
	local rot, animRot = useTween(0)
	React.useEffect(function()
		animS(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.3)
		animRot(0, 0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, if #props.text % 2 == 0 then 5 else -5)
	end, { props.text })
	local look = if props.grind then H.Gold else nil
	local th = nameH(props.text)
	local rep = repeatText(props.variety)
	local ptsText = props.points and ("+" .. Style.Commas(props.points)) or nil
	return e("Frame", {
		Size = UDim2.fromOffset(NAME_W, th + 30),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = s }),
		T = e(StrokeText, {
			text = props.text,
			textSize = if th > 60 then 48 else 54,
			scaled = true,
			minSize = 26,
			thickness = 4.5,
			gradient = if look then Theme.Seq(look.fill) else Theme.Seq({ Color3.new(1, 1, 1), rgb(255, 246, 190), rgb(255, 205, 60) }),
			stroke = if look then look.edge else rgb(60, 30, 0),
			size = UDim2.fromOffset(NAME_W, th),
			rotation = rot,
			transparency = props.fade,
		}),
		Tweak = not props.points and e(TweakBar, { position = UDim2.new(0.5, 60, 0, th) }) or nil,
		Rep = rep and ptsText and e(Plate, {
			size = UDim2.fromOffset(Style.TextWidth(rep, 20) + 26, 30),
			position = UDim2.new(0.5, Style.TextWidth(ptsText, 30) / 2 + 14, 0, th + 1),
			anchor = Vector2.new(0, 0),
			fill = H.Red.fill,
			edge = H.Red.edge,
			thickness = 2.5,
			corner = 15,
			dots = false,
			rotationDeg = -4,
		}, {
			T = e(StrokeText, { text = rep, textSize = 20, thickness = 2, stroke = H.Red.edge, zIndex = 3 }),
		}) or nil,
		Pts = props.points and e(StrokeText, {
			text = ptsText,
			textSize = 30,
			thickness = 3,
			gradient = Theme.Seq(H.Ice.fill),
			stroke = H.Ice.edge,
			size = UDim2.fromOffset(NAME_W, 32),
			position = UDim2.fromOffset(0, th - 4),
			transparency = props.fade,
		}) or nil,
	})
end

-- ── CLEAN / SLOPPY stamp ────────────────────────────────────────────────────────────────────────────────
local function Stamp(props)
	local s, animS = useTween(0)
	local a, animA = useTween(0)
	React.useEffect(function()
		animS(1, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.9)
		animA(1, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.75)
	end, {})
	local clean = props.quality ~= "Sloppy"
	local look = if clean then H.Green else H.Yellow
	return e("Frame", { Size = UDim2.fromOffset(NAME_W, 70), BackgroundTransparency = 1 }, {
		Scale = e("UIScale", {
			Scale = s:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		T = e(StrokeText, {
			text = if clean then "CLEAN!" else "SLOPPY  x0.5",
			textSize = if clean then 56 else 46,
			thickness = 4.5,
			gradient = Theme.Seq(look.fill),
			stroke = look.edge,
			rotation = if clean then -6 else 5,
			transparency = a,
			size = UDim2.fromOffset(NAME_W, 66),
		}),
	})
end

-- ── exclamation (SSX praise word by points) ───────────────────────────────────────────────────────────
local function Exclaim(props)
	local x = props.x
	local s, animS = useTween(0)
	local a, animA = useTween(0)
	React.useEffect(function()
		animS(1, 0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 2.3)
		animA(1, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.95)
	end, {})
	return e("Frame", { Size = UDim2.fromOffset(NAME_W, x.size + 6), BackgroundTransparency = 1 }, {
		Scale = e("UIScale", {
			Scale = s:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		T = e(StrokeText, {
			text = x.text,
			textSize = x.size,
			thickness = 5,
			gradient = Theme.Seq(x.look.fill),
			stroke = x.look.edge,
			rotation = if x.tier % 2 == 0 then 6 else -7,
			transparency = a,
			size = UDim2.fromOffset(NAME_W, x.size + 6),
		}),
	})
end

-- ── bonus chip ──────────────────────────────────────────────────────────────────────────────────────────
local function Chip(props)
	local it = props.item
	local look = L.BonusLook(it.name)
	local pop, animPop = useTween(0)
	local life, animLife = useTween(0)
	local y, animY = useTween(props.slot * 46)
	React.useEffect(function()
		animPop(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		animLife(1, CHIP_LIFE, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0)
	end, {})
	React.useEffect(function()
		animY(props.slot * 46, 0.2, Enum.EasingStyle.Back)
	end, { props.slot })
	local rp = repeatText(it.variety)
	local text = string.upper(it.name) .. (if (it.points or 0) > 0 then "  +" .. Style.Commas(it.points) else "")
		.. (if rp then "  " .. rp else "")
	local w = Style.TextWidth(text, 26) + 34
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w + 10, 44),
		Position = React.joinBindings({ y = y, l = life }):map(function(v)
			return UDim2.new(0.5, 0, 0, v.y - 18 * math.max(0, v.l - 0.6) / 0.4)
		end),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		GroupTransparency = life:map(function(l)
			return math.clamp((l - 0.7) / 0.3, 0, 1)
		end),
	}, {
		P = e(Plate, {
			size = UDim2.fromOffset(w, 40),
			position = UDim2.fromOffset(5 + w / 2, 22),
			anchor = Vector2.new(0.5, 0.5),
			fill = look.fill,
			edge = look.edge,
			thickness = 3,
			corner = 20,
			dots = false,
			rotationDeg = it.tilt,
			scale = pop:map(function(v)
				return math.max(0.01, v)
			end),
		}, {
			T = e(StrokeText, { text = text, textSize = 26, thickness = 3, stroke = look.edge, zIndex = 3 }),
		}),
	})
end

local function TrickCallouts(props)
	local Ride = Bridge.Ride
	local name, setName = React.useState(nil) -- { text, points, grind, key }
	local fade, setFade = React.useBinding(0)
	local stamp, setStamp = React.useState(nil) -- { quality, n }
	local excl, setExcl = React.useState(nil) -- { x = TrickLook.Exclaims entry, n }
	local chips, setChips = React.useState({})
	local seq = React.useRef(0)
	local st = React.useRef({ last = "", hideAt = nil, finalAt = 0 }).current

	local function hideLater(delay)
		st.hideAt = os.clock() + delay
	end

	-- live trick name from the character attributes (Trick / Grinding / Airborne)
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
					hideLater(0.9)
				end
			end
			if st.hideAt then
				local k = now - st.hideAt
				if k >= 0 then
					setFade(math.clamp(k / 0.25, 0, 1))
					if k > 0.25 then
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
				seq.current += 1
				local n = seq.current
				setExcl({ x = x, n = n })
				task.delay(1.3, function()
					setExcl(function(old)
						return if old and old.n == n then nil else old
					end)
				end)
			end
			return
		end
		seq.current += 1
		local id = seq.current
		setChips(function(old)
			local list = { { id = id, name = tr.name, points = tr.points, variety = tr.variety, tilt = Random.new():NextNumber(-5, 5) } }
			for i = 1, math.min(#old, CHIP_MAX - 1) do
				table.insert(list, old[i])
			end
			return list
		end)
		task.delay(CHIP_LIFE, function()
			setChips(function(old)
				local list = {}
				for _, c in old do
					if c.id ~= id then
						table.insert(list, c)
					end
				end
				return list
			end)
		end)
	end)
	useSignal(Ride and Ride.Landed, function(info)
		seq.current += 1
		local n = seq.current
		setStamp({ quality = type(info) == "table" and info.quality or "Clean", n = n })
		if st.hideAt == nil then
			hideLater(0.5)
		end
		task.delay(1.1, function()
			setStamp(function(old)
				return if old and old.n == n then nil else old
			end)
		end)
	end)
	useSignal(Bridge.Run.RunStarted, function()
		st.last, st.hideAt = "", nil
		setName(nil)
		setStamp(nil)
		setExcl(nil)
		setChips({})
	end)

	local chipKids = {}
	for slot, c in chips do
		chipKids["C" .. c.id] = e(Chip, { item = c, slot = slot - 1 })
	end
	-- rows: name (60 | 100 on two lines, + 30 points / tweak) → exclamation → CLEAN stamp → chips
	local y = 0
	local nameY = y
	if name then
		y += nameH(name.text) + 26
	end
	local exclY = y
	if excl then
		y += excl.x.size - 4
	end
	local stampY = y
	if stamp then
		y += 70
	end
	return e("Frame", {
		Size = UDim2.fromOffset(NAME_W, 300),
		Position = UDim2.new(0.5, 0, 0, props.top or 190),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		Name = name and e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 130),
			Position = UDim2.fromOffset(0, nameY),
			BackgroundTransparency = 1,
		}, {
			N = e(Name, { text = name.text, points = name.points, variety = name.variety, grind = name.grind, fade = fade }),
		}) or nil,
		Excl = excl and e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 90),
			Position = UDim2.fromOffset(0, exclY),
			BackgroundTransparency = 1,
		}, { ["X" .. excl.n] = e(Exclaim, { x = excl.x }) }) or nil,
		Stamp = stamp and e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 70),
			Position = UDim2.fromOffset(0, stampY),
			BackgroundTransparency = 1,
		}, { ["S" .. stamp.n] = e(Stamp, { quality = stamp.quality }) }) or nil,
		Chips = e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 150),
			Position = UDim2.fromOffset(0, y + (if y > 0 then 6 else 0)),
			BackgroundTransparency = 1,
		}, chipKids),
	})
end

return TrickCallouts
