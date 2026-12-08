--!nonstrict
-- ComboMeter (Snowboard ui v2, 10.11 — GDD §3-bis «Трюки и комбо», contracts v4 UI): top-centre combo meter.
--   live  — points (big) × multiplier badge (ice ×1–3 / gold ×4–6 / fire ×7–9 / red MAX ×10; pulses + wobbles when it
--           grows), the combo window bar (drains over 2.5 s, turns red and blinks in the last 0.8 s, frozen in the air /
--           on a rail), the chain of the last tricks «OLLIE + BACKFLIP 540 + NEAR MISS».
--   bank  — «BANKED +$420» punches in, Cash bills fly from the meter into the run Cash counter (cashAt), then fades.
--   lost  — «COMBO LOST»: shake, a zig-zag crack, the word splits in two halves that tilt and fall; the lost points
--           are shown struck through above.
-- Data: Ride.ComboChanged / ComboBanked / ComboLost (signals, optional — nil-safe), Ride.GetState().combo (timer, if
-- present), character attributes Airborne / Grinding (timer pause). Props: position (UDim2, top centre), cashAt
-- (Vector2, design px of the Cash counter icon), dw.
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

local W, TOP = 400, 0
local CHAIN_MAX = 4

local function ride()
	return Bridge.Ride
end

-- ── flying bills (bank) ──────────────────────────────────────────────────────────────────────────────────
local function Bill(props)
	local t, animT = useTween(0)
	React.useEffect(function()
		animT(1, 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, props.delay)
	end, {})
	local a, b = props.from, props.to
	local mid = Vector2.new((a.X + b.X) / 2, math.min(a.Y, b.Y) - 70) -- arc over the top
	return e("ImageLabel", {
		Image = Theme.Img.Cash,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(54, 54),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = t:map(function(x)
			local p = a:Lerp(mid, x):Lerp(mid:Lerp(b, x), x) -- quadratic bezier
			return UDim2.fromOffset(p.X + props.jitter * (1 - x), p.Y)
		end),
		Rotation = t:map(function(x)
			return props.spin * x
		end),
		ImageTransparency = t:map(function(x)
			return if x <= 0 or x >= 1 then 1 else 0
		end),
		ZIndex = 30,
	}, {
		Scale = e("UIScale", {
			Scale = t:map(function(x)
				return 1.2 - 0.5 * x
			end),
		}),
	})
end

-- ── live meter ───────────────────────────────────────────────────────────────────────────────────────────
local function Live(props)
	local c = props.combo
	local look = L.MultLook(c.multiplier)
	local badge, animBadge = useTween(1)
	local wob, animWob = useTween(0)
	local pts, animPts = useTween(1)
	local prevMult = React.useRef(c.multiplier)
	React.useEffect(function()
		if c.multiplier > prevMult.current then
			animBadge(1, 0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.55)
			animWob(0, 0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, if c.multiplier % 2 == 0 then 14 else -14)
		end
		prevMult.current = c.multiplier
	end, { c.multiplier })
	React.useEffect(function()
		animPts(1, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.14)
	end, { c.points })

	local chain = c.chain or {}
	local from = math.max(1, #chain - CHAIN_MAX + 1)
	local parts = {}
	for i = from, #chain do
		table.insert(parts, string.upper(tostring(chain[i])))
	end
	local chainText = (if from > 1 then "... + " else "") .. table.concat(parts, " + ")
	local multText = "x" .. c.multiplier
	local tl = props.timeLeft
	return e("Frame", { Size = UDim2.fromOffset(W, 118), BackgroundTransparency = 1 }, {
		Points = e(StrokeText, {
			text = Style.Commas(math.floor(c.points + 0.5)),
			textSize = 58,
			thickness = 4,
			gradient = Theme.Seq({ Color3.new(1, 1, 1), rgb(200, 236, 255) }),
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(250, 62),
			position = UDim2.fromOffset(W / 2 + 36, 0),
			anchor = Vector2.new(1, 0),
		}),
		Badge = e(Plate, {
			size = UDim2.fromOffset(104, 62),
			position = UDim2.fromOffset(W / 2 + 46 + 52, 31),
			anchor = Vector2.new(0.5, 0.5),
			fill = look.fill,
			edge = look.edge,
			thickness = 3.5,
			corner = 18,
			dots = 90,
			rotationDeg = wob:map(function(r)
				return -6 + r
			end),
			scale = badge,
		}, {
			T = e(StrokeText, { text = multText, textSize = 44, thickness = 3.5, stroke = look.edge, zIndex = 4 }),
			Max = c.multiplier >= L.MaxMult and e(StrokeText, {
				text = "MAX",
				textSize = 18,
				thickness = 2,
				stroke = look.edge,
				size = UDim2.fromOffset(104, 20),
				position = UDim2.fromOffset(0, -14),
				zIndex = 5,
			}) or nil,
		}),
		-- combo window
		Bar = e("Frame", {
			Size = UDim2.fromOffset(300, 14),
			Position = UDim2.fromOffset(W / 2, 70),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = H.Dark.fill[3],
			BackgroundTransparency = 0.15,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 2.5 }),
			Fill = e("Frame", {
				Size = tl:map(function(t)
					return UDim2.new(math.clamp(t / L.Window, 0, 1), 0, 1, 0)
				end),
				Position = UDim2.fromScale(0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0), -- drains from both ends toward the centre
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = tl:map(function(t)
					if t < 0.8 then
						return if math.floor(os.clock() * 8) % 2 == 0 then 0 else 0.45 -- blink at the end
					end
					return 0
				end),
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", {
					Color = tl:map(function(t)
						local k = math.clamp((t - 0.4) / 1.2, 0, 1)
						local top = H.Red.fill[2]:Lerp(H.Gold.fill[1], k)
						local bot = H.Red.fill[3]:Lerp(H.Gold.fill[3], k)
						return ColorSequence.new(top, bot)
					end),
					Rotation = 90,
				}),
			}),
		}),
		Chain = e(StrokeText, {
			text = chainText,
			textSize = 20,
			scaled = true,
			minSize = 12,
			thickness = 2,
			color = rgb(225, 240, 255),
			size = UDim2.fromOffset(W + 160, 24),
			position = UDim2.fromOffset(W / 2, 90),
			anchor = Vector2.new(0.5, 0),
		}),
		Scale = e("UIScale", { Scale = pts }),
	})
end

-- ── bank ─────────────────────────────────────────────────────────────────────────────────────────────────
local function Banked(props)
	local s, animS = useTween(0)
	React.useEffect(function()
		animS(1, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
	end, {})
	local b = props.bank
	return e("Frame", { Size = UDim2.fromOffset(W, 118), BackgroundTransparency = 1 }, {
		Scale = e("UIScale", {
			Scale = s:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		Tag = e(StrokeText, {
			text = if b.sloppy then "BANKED  x0.5" else "BANKED",
			textSize = 30,
			thickness = 3,
			gradient = Theme.Seq(H.Gold.fill),
			stroke = H.Gold.edge,
			size = UDim2.fromOffset(W, 32),
			position = UDim2.fromOffset(0, 0),
		}),
		Cash = e(StrokeText, {
			text = "+$" .. Style.Commas(b.cash or 0),
			textSize = 64,
			thickness = 4.5,
			gradient = Theme.Seq({ rgb(240, 255, 200), rgb(130, 255, 110), rgb(50, 200, 60) }),
			stroke = H.Money.stroke,
			size = UDim2.fromOffset(W, 66),
			position = UDim2.fromOffset(0, 28),
			rotation = -3,
		}),
		Sum = e(StrokeText, {
			text = ("%s x%d"):format(Style.Commas(math.floor((b.points or 0) + 0.5)), b.multiplier or 1),
			textSize = 20,
			thickness = 2,
			color = Theme.Text.Muted,
			size = UDim2.fromOffset(W, 22),
			position = UDim2.fromOffset(0, 94),
		}),
	})
end

-- ── lost ─────────────────────────────────────────────────────────────────────────────────────────────────
local CRACK = { { 0.47, 0.0, 0.53, 0.35 }, { 0.53, 0.35, 0.46, 0.68 }, { 0.46, 0.68, 0.52, 1.0 } } -- zig-zag across the word
local function Lost(props)
	local split, animSplit = useTween(0)
	local shake, setShake = React.useBinding(Vector2.zero)
	local pop, animPop = useTween(0)
	React.useEffect(function()
		animPop(1, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		animSplit(1, 0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.45)
		local rng = Random.new()
		local t0 = os.clock()
		local stop
		stop = FxClock.add(function(now)
			local k = now - t0
			if k > 0.45 then
				setShake(Vector2.zero)
				stop()
				return
			end
			local a = 9 * (1 - k / 0.45)
			setShake(Vector2.new(rng:NextNumber(-a, a), rng:NextNumber(-a, a) * 0.6))
		end)
		return stop
	end, {})
	local lost = props.lost
	local TW, TH = 380, 64
	local function half(side: number)
		-- side −1 = left half, +1 = right half; each clips the full word to its half
		return e("Frame", {
			Size = UDim2.fromOffset(TW / 2, TH + 20),
			Position = React.joinBindings({ s = split, k = shake }):map(function(v)
				return UDim2.fromOffset(W / 2 + (if side < 0 then -TW / 2 else 0) + side * 46 * v.s + v.k.X, 30 + 120 * v.s * v.s + v.k.Y)
			end),
			Rotation = split:map(function(v)
				return side * 16 * v
			end),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
		}, {
			Word = e(StrokeText, {
				text = "COMBO LOST",
				textSize = 58,
				thickness = 4,
				gradient = Theme.Seq(H.Red.fill),
				stroke = H.Red.edge,
				transparency = split:map(function(v)
					return math.clamp((v - 0.5) * 2, 0, 1)
				end),
				size = UDim2.fromOffset(TW, TH),
				position = UDim2.fromOffset(if side < 0 then 0 else -TW / 2, 10),
			}),
		})
	end
	local crack = {}
	for i, seg in CRACK do
		local a = Vector2.new(seg[1] * TW, seg[2] * TH)
		local b = Vector2.new(seg[3] * TW, seg[4] * TH)
		local d = b - a
		crack["C" .. i] = e("Frame", {
			Size = UDim2.fromOffset(5, d.Magnitude + 4),
			Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.deg(math.atan2(-d.X, d.Y)),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			BackgroundTransparency = split:map(function(v)
				return math.clamp(v * 3, 0, 1)
			end),
			ZIndex = 6,
		}, { Edge = e("UIStroke", { Color = H.Red.edge, Thickness = 1.5 }) })
	end
	return e("Frame", { Size = UDim2.fromOffset(W, 118), BackgroundTransparency = 1 }, {
		Scale = e("UIScale", {
			Scale = pop:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		Was = e(StrokeText, {
			text = ("%s x%d"):format(Style.Commas(math.floor((lost.points or 0) + 0.5)), lost.multiplier or 1),
			textSize = 26,
			thickness = 2.5,
			color = rgb(200, 205, 220),
			size = UDim2.fromOffset(W, 28),
			position = UDim2.fromOffset(0, 0),
			transparency = split:map(function(v)
				return math.clamp(v * 1.5, 0, 1)
			end),
		}),
		Strike = e("Frame", {
			Size = UDim2.fromOffset(math.max(80, Style.TextWidth(("%s x%d"):format(Style.Commas(math.floor((lost.points or 0) + 0.5)), lost.multiplier or 1), 26) + 16), 4),
			Position = UDim2.fromOffset(W / 2, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = -4,
			BackgroundColor3 = H.Red.fill[2],
			BorderSizePixel = 0,
			BackgroundTransparency = split:map(function(v)
				return math.clamp(v * 1.5, 0, 1)
			end),
		}),
		L = half(-1),
		R = half(1),
		Crack = e("Frame", {
			Size = UDim2.fromOffset(TW, TH),
			Position = shake:map(function(k)
				return UDim2.fromOffset(W / 2 - TW / 2 + k.X, 40 + k.Y)
			end),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, crack),
	})
end

-- ── host: state machine idle → live → bank | lost → idle ────────────────────────────────────────────────
local function ComboMeter(props)
	local st, setSt = React.useState({ mode = "idle", n = 0 })
	local timeLeft, setTimeLeft = React.useBinding(L.Window)
	local clock = React.useRef({ left = L.Window, at = os.clock() }).current
	local seq = React.useRef(0)
	local Ride = ride()

	local function later(n, delay, fn)
		task.delay(delay, function()
			if seq.current == n then
				fn()
			end
		end)
	end

	useSignal(Ride and Ride.ComboChanged, function(c)
		if type(c) ~= "table" then
			return
		end
		seq.current += 1
		clock.left = tonumber(c.timeLeft) or L.Window
		clock.at = os.clock()
		setTimeLeft(clock.left)
		setSt({ mode = "live", n = seq.current, combo = { points = c.points or 0, multiplier = c.multiplier or 1, chain = c.chain or {} } })
	end)
	useSignal(Ride and Ride.ComboBanked, function(b)
		if type(b) ~= "table" then
			return
		end
		seq.current += 1
		local n = seq.current
		setSt({ mode = "bank", n = n, bank = b })
		later(n, 1.5, function()
			setSt({ mode = "idle", n = n })
		end)
	end)
	useSignal(Ride and Ride.ComboLost, function(l)
		seq.current += 1
		local n = seq.current
		setSt({ mode = "lost", n = n, lost = type(l) == "table" and l or {} })
		later(n, 1.6, function()
			setSt({ mode = "idle", n = n })
		end)
	end)
	useSignal(Bridge.Run.RunStarted, function()
		seq.current += 1
		setSt({ mode = "idle", n = seq.current })
	end)

	-- the window timer: GetState().combo.timeLeft when coder-ride gives it, else local countdown from the last
	-- ComboChanged, paused while airborne / grinding
	React.useEffect(function()
		if st.mode ~= "live" then
			return nil
		end
		return FxClock.add(function(now, dt)
			local R = ride()
			local s = R and R.GetState and R.GetState()
			local c = s and s.combo
			if type(c) == "table" and type(c.timeLeft) == "number" then
				setTimeLeft(c.timeLeft)
				return
			end
			local ch = Bridge.Player and Bridge.Player.Character
			local paused = ch and (ch:GetAttribute("Airborne") == true or ch:GetAttribute("Grinding") == true)
			if not paused then
				clock.left = math.max(0, clock.left - dt)
			end
			setTimeLeft(clock.left)
		end)
	end, { st.mode, st.n })

	local appear, animAppear = useTween(0)
	React.useEffect(function()
		if st.mode == "live" and appear:getValue() < 0.99 then
			animAppear(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		elseif st.mode == "idle" then
			animAppear(0, 0.01)
		end
	end, { st.mode })

	local kids = {}
	if st.mode == "live" then
		kids.Live = e(Live, { combo = st.combo, timeLeft = timeLeft })
	elseif st.mode == "bank" then
		kids["Bank" .. st.n] = e(Banked, { bank = st.bank })
		-- bills: meter centre → the Cash counter
		local cx = (props.dw or 1280) / 2
		local from = Vector2.new(cx, (props.top or 56) + 60)
		local to = props.cashAt or Vector2.new((props.dw or 1280) - 200, 48)
		local fly = {}
		for i = 1, 6 do
			fly["B" .. st.n .. "_" .. i] = e(Bill, { from = from, to = to, delay = 0.25 + i * 0.06, jitter = (i - 3.5) * 22, spin = (i % 2 == 0) and 200 or -200 })
		end
		kids.Fly = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(-(cx - W / 2), -(props.top or 56)),
			BackgroundTransparency = 1,
		}, fly)
	elseif st.mode == "lost" then
		kids["Lost" .. st.n] = e(Lost, { lost = st.lost })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(W, 118),
		Position = UDim2.new(0.5, 0, 0, props.top or 56),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Visible = st.mode ~= "idle",
	}, {
		Appear = st.mode == "live" and e("UIScale", {
			Scale = appear:map(function(v)
				return math.max(0.01, v)
			end),
		}) or nil,
		Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, kids),
	})
end

return ComboMeter
