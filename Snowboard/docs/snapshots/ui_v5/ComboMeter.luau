--!nonstrict
-- ComboMeter (Snowboard ui v3, 10.11 — Daniil 14:45: «текст закрывает центр, слишком много цветов»): the combo block,
-- top slot of the trick column at the LEFT edge (RideHud places it; the centre of the screen stays free).
--   live  — «1,930  ×6» (points white, multiplier in the accent colour; «×10 MAX»), a thin combo-window line under it
--           (accent, warning colour in the last 0.8 s — no blinking), the chain as ONE small muted line (last 3 tricks).
--   bank  — «BANKED» small accent + «+$579» white + muted «1,930 ×6»; 4 bills fly into the run Cash counter (cashAt).
--   lost  — «COMBO LOST» in the warning colour + the lost points struck through; slides out. No shake, no crack.
-- One palette (Theme.Ride): white + accent + warning. Motion: slide/fade 0.15–0.25 s, multiplier grows with a small
-- 1.15 → 1 punch. Data: Ride.ComboChanged / ComboBanked / ComboLost (optional, nil-safe), Ride.GetState().combo.timeLeft,
-- attributes Airborne / Grinding (timer pause). Props: width, origin (Vector2, design px of the block's top-left — for the
-- bills), cashAt (Vector2, design px of the Cash icon).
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
local P = Theme.Ride

local H_BLOCK = 64
local CHAIN_MAX = 3

local function ride()
	return Bridge.Ride
end

local function commas(n)
	return Style.Commas(math.floor((n or 0) + 0.5))
end

-- ── flying bills (bank) ──────────────────────────────────────────────────────────────────────────────────
local function Bill(props)
	local t, animT = useTween(0)
	React.useEffect(function()
		animT(1, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, props.delay)
	end, {})
	local a, b = props.from, props.to
	local mid = Vector2.new((a.X + b.X) / 2, math.min(a.Y, b.Y) - 40)
	return e("ImageLabel", {
		Image = Theme.Img.Cash,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(34, 34),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = t:map(function(x)
			local p = a:Lerp(mid, x):Lerp(mid:Lerp(b, x), x)
			return UDim2.fromOffset(p.X, p.Y)
		end),
		ImageTransparency = t:map(function(x)
			return if x <= 0 or x >= 1 then 1 else 0
		end),
		ZIndex = 30,
	})
end

-- one row of texts side by side (autoX labels)
local function Row(props)
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, props.gap or 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, it in props.items do
		kids["I" .. i] = e("TextLabel", {
			Text = it.text,
			FontFace = Style.Font,
			TextSize = it.size,
			TextColor3 = it.color or P.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, it.size + 4),
			LayoutOrder = i,
		}, {
			Stroke = e("UIStroke", { Color = P.Ink, Thickness = it.thickness or 2, LineJoinMode = Enum.LineJoinMode.Round }),
			Punch = it.scale and e("UIScale", { Scale = it.scale }) or nil,
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(props.width, props.height),
		Position = props.position,
		BackgroundTransparency = 1,
	}, kids)
end

-- ── live ─────────────────────────────────────────────────────────────────────────────────────────────────
local function Live(props)
	local c = props.combo
	local W = props.width
	local punch, animPunch = useTween(1)
	local prevMult = React.useRef(c.multiplier)
	React.useEffect(function()
		if c.multiplier > prevMult.current then
			animPunch(1, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1.15)
		end
		prevMult.current = c.multiplier
	end, { c.multiplier })

	local chain = c.chain or {}
	local from = math.max(1, #chain - (if W < 240 then 2 else CHAIN_MAX) + 1) -- narrow (phone): last 2
	local parts = {}
	for i = from, #chain do
		table.insert(parts, string.upper(tostring(chain[i])))
	end
	local chainText = (if from > 1 then "… " else "") .. table.concat(parts, " + ")
	local maxed = c.multiplier >= L.MaxMult
	local tl = props.timeLeft
	return e("Frame", { Size = UDim2.fromOffset(W, H_BLOCK), BackgroundTransparency = 1 }, {
		Top = e(Row, {
			width = W,
			height = 40,
			items = {
				{ text = commas(c.points), size = 32, thickness = 2.5 },
				{
					text = "×" .. c.multiplier .. (if maxed then " MAX" else ""),
					size = 24,
					color = P.Accent,
					scale = punch,
				},
			},
		}),
		Bar = e("Frame", { -- the combo window: thin line, drains to the left
			Size = UDim2.fromOffset(math.min(200, W * 0.75), 4),
			Position = UDim2.fromOffset(2, 42),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = P.PanelT,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Fill = e("Frame", {
				Size = tl:map(function(t)
					return UDim2.fromScale(math.clamp(t / L.Window, 0, 1), 1)
				end),
				BackgroundColor3 = tl:map(function(t)
					return if t < 0.8 then P.Warn else P.Accent
				end),
				BorderSizePixel = 0,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Chain = e(StrokeText, {
			text = chainText,
			textSize = 15,
			scaled = true,
			minSize = 11,
			color = P.Muted,
			stroke = P.Ink,
			thickness = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(W, 17),
			position = UDim2.fromOffset(0, 48),
		}),
	})
end

-- ── bank ─────────────────────────────────────────────────────────────────────────────────────────────────
local function Banked(props)
	local b = props.bank
	local W = props.width
	return e("Frame", { Size = UDim2.fromOffset(W, H_BLOCK), BackgroundTransparency = 1 }, {
		Tag = e(StrokeText, {
			text = if b.sloppy then "BANKED  ×0.5" else "BANKED",
			textSize = 15,
			color = if b.sloppy then P.Warn else P.Accent,
			stroke = P.Ink,
			thickness = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(W, 17),
		}),
		Row = e(Row, {
			width = W,
			height = 40,
			position = UDim2.fromOffset(0, 16),
			items = {
				{ text = "+$" .. Style.Commas(b.cash or 0), size = 32, thickness = 2.5 },
				{ text = ("%s ×%d"):format(commas(b.points), b.multiplier or 1), size = 15, color = P.Muted, thickness = 1.5 },
			},
		}),
	})
end

-- ── lost ─────────────────────────────────────────────────────────────────────────────────────────────────
local function Lost(props)
	local lost = props.lost
	local W = props.width
	local was = ("%s ×%d"):format(commas(lost.points), lost.multiplier or 1)
	return e("Frame", { Size = UDim2.fromOffset(W, H_BLOCK), BackgroundTransparency = 1 }, {
		Word = e(StrokeText, {
			text = "COMBO LOST",
			textSize = 24,
			color = P.Warn,
			stroke = P.Ink,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(W, 28),
			position = UDim2.fromOffset(0, 8),
		}),
		Was = e(StrokeText, {
			text = was,
			textSize = 15,
			color = P.Muted,
			stroke = P.Ink,
			thickness = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(W, 17),
			position = UDim2.fromOffset(0, 38),
		}),
		Strike = e("Frame", {
			Size = UDim2.fromOffset(Style.TextWidth(was, 15) + 4, 2),
			Position = UDim2.fromOffset(-2, 46),
			BackgroundColor3 = P.Warn,
			BorderSizePixel = 0,
		}),
	})
end

-- ── host: idle → live → bank | lost → idle ──────────────────────────────────────────────────────────────
local BANK_LIFE, LOST_LIFE = 1.3, 1.2

local function ComboMeter(props)
	local W = props.width or 300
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
		later(n, BANK_LIFE, function()
			setSt({ mode = "idle", n = n })
		end)
	end)
	useSignal(Ride and Ride.ComboLost, function(l)
		seq.current += 1
		local n = seq.current
		setSt({ mode = "lost", n = n, lost = type(l) == "table" and l or {} })
		later(n, LOST_LIFE, function()
			setSt({ mode = "idle", n = n })
		end)
	end)
	useSignal(Bridge.Run.RunStarted, function()
		seq.current += 1
		setSt({ mode = "idle", n = seq.current })
	end)

	-- the window timer: GetState().combo.timeLeft when coder-ride gives it, else a local countdown from the last
	-- ComboChanged, paused while airborne / grinding
	React.useEffect(function()
		if st.mode ~= "live" then
			return nil
		end
		return FxClock.add(function(_, dt)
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
				clock.left = math.max(0, clock.left - (dt or 1 / 60))
			end
			setTimeLeft(clock.left)
		end)
	end, { st.mode, st.n })

	-- appear: slide in from the left edge + fade (0.2 s); bank / lost: fade out in the last 0.25 s of their life
	local slide, animSlide = useTween(1)
	local fade, animFade = useTween(0)
	React.useEffect(function()
		if st.mode == "live" then
			if slide:getValue() > 0.01 then
				animSlide(0, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
			animFade(0, 0.01)
		elseif st.mode == "bank" or st.mode == "lost" then
			animSlide(0, 0.01)
			animFade(1, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, (if st.mode == "bank" then BANK_LIFE else LOST_LIFE) - 0.27)
		else
			animSlide(1, 0.01)
		end
	end, { st.mode, st.n })

	local kids = {}
	if st.mode == "live" then
		kids.Live = e(Live, { combo = st.combo, timeLeft = timeLeft, width = W })
	elseif st.mode == "bank" then
		kids["Bank" .. st.n] = e(Banked, { bank = st.bank, width = W })
	elseif st.mode == "lost" then
		kids["Lost" .. st.n] = e(Lost, { lost = st.lost, width = W })
	end
	local fly = nil
	if st.mode == "bank" and props.cashAt and props.origin then
		local from = props.origin + Vector2.new(60, 36)
		local bills = {}
		for i = 1, 4 do
			bills["B" .. st.n .. "_" .. i] = e(Bill, { from = from, to = props.cashAt, delay = 0.15 + i * 0.07 })
		end
		fly = e("Frame", { -- bills fly in design space of the whole HUD (the block's frame is offset by origin)
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(-props.origin.X, -props.origin.Y),
			BackgroundTransparency = 1,
		}, bills)
	end
	return e("Frame", {
		Size = UDim2.fromOffset(W, H_BLOCK),
		Position = props.position,
		BackgroundTransparency = 1,
		Visible = st.mode ~= "idle",
	}, {
		Content = e("CanvasGroup", {
			Size = UDim2.fromOffset(W + 40, H_BLOCK + 8),
			Position = slide:map(function(v)
				return UDim2.fromOffset(-14 * v, -4)
			end),
			GroupTransparency = React.joinBindings({ s = slide, f = fade }):map(function(v)
				return math.max(v.s, v.f)
			end),
			BackgroundTransparency = 1,
		}, {
			Pad = e("Frame", { Size = UDim2.fromOffset(W, H_BLOCK), Position = UDim2.fromOffset(0, 4), BackgroundTransparency = 1 }, kids),
		}),
		Fly = fly,
	})
end

return ComboMeter
