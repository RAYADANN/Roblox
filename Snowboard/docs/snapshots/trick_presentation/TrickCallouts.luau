--!nonstrict
-- TrickCallouts (Snowboard ui v2, 10.11 — GDD §3-bis): the words of a trick, under the combo meter, above the rider.
--   name    — the trick in the air, big: «BACKFLIP 540 INDY» (character attribute Trick, updated as it grows; punches
--             in on every change); on a rail «50-50 GRIND» (Trick / Grinding). Ride.Trick kind "Air" sets the final
--             name + «+450» points line.
--   landing — Ride.Landed({quality}): CLEAN! (green) / SLOPPY x0.5 (yellow) stamp, tilted, punch 1.8 → 1, 0.9 s.
--   bonuses — Ride.Trick kind "Bonus" | "Grind": short chips «NEAR MISS +100», «SPEED +50», «BIG AIR», «LONG CARVE»,
--             «GRIND» — pop in under the name, rise and fade in 1.3 s, max 3.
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
	return e("Frame", {
		Size = UDim2.fromOffset(NAME_W, 90),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = s }),
		T = e(StrokeText, {
			text = props.text,
			textSize = 54,
			scaled = true,
			minSize = 24,
			thickness = 4.5,
			gradient = if look then Theme.Seq(look.fill) else Theme.Seq({ Color3.new(1, 1, 1), rgb(255, 246, 190), rgb(255, 205, 60) }),
			stroke = if look then look.edge else rgb(60, 30, 0),
			size = UDim2.fromOffset(NAME_W, 60),
			rotation = rot,
			transparency = props.fade,
		}),
		Pts = props.points and e(StrokeText, {
			text = "+" .. Style.Commas(props.points),
			textSize = 30,
			thickness = 3,
			gradient = Theme.Seq(H.Ice.fill),
			stroke = H.Ice.edge,
			size = UDim2.fromOffset(NAME_W, 32),
			position = UDim2.fromOffset(0, 56),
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
	local text = string.upper(it.name) .. (if (it.points or 0) > 0 then "  +" .. Style.Commas(it.points) else "")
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
			setName({ text = string.upper(tr.name), points = tr.points })
			hideLater(1.1)
			return
		end
		seq.current += 1
		local id = seq.current
		setChips(function(old)
			local list = { { id = id, name = tr.name, points = tr.points, tilt = Random.new():NextNumber(-5, 5) } }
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
		setChips({})
	end)

	local chipKids = {}
	for slot, c in chips do
		chipKids["C" .. c.id] = e(Chip, { item = c, slot = slot - 1 })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(NAME_W, 240),
		Position = UDim2.new(0.5, 0, 0, props.top or 190),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		Name = name and e(Name, { text = name.text, points = name.points, grind = name.grind, fade = fade }) or nil,
		Stamp = stamp and e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 70),
			Position = UDim2.fromOffset(0, if name then 84 else 0),
			BackgroundTransparency = 1,
		}, { ["S" .. stamp.n] = e(Stamp, { quality = stamp.quality }) }) or nil,
		Chips = e("Frame", {
			Size = UDim2.fromOffset(NAME_W, 150),
			Position = UDim2.fromOffset(0, if name or stamp then 96 + (if name and stamp then 70 else 0) else 0),
			BackgroundTransparency = 1,
		}, chipKids),
	})
end

return TrickCallouts
