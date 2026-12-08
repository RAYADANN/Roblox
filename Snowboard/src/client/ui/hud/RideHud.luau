--!nonstrict
-- RideHud (Snowboard ui 09.11 → v3 10.11): the HUD of a run.
-- v3 (Daniil 14:45 после заезда по Terrain C: «текст во время гонки мешает — почти весь экран закрывает… слишком много
-- цветов, эпилепсия»; GDD «Правки после заезда по Terrain C» п. 3; reference SSX 2012 hud 05–07: trick combo = one small
-- block at the left edge, the centre is the rider):
--   * the CENTRE (~50 % × 50 % around the middle) is free: nothing lives there.
--   * trick column at the LEFT edge, top: combo block (hud/ComboMeter) → trick name + one feed queue of exclamations /
--     landing / bonuses (hud/TrickCallouts), max 2 short lines. Thin Hype gauge (hud/HypeMeter) left of it.
--   * one palette (Theme.Ride): white text + accent (ice blue) + warning. No rainbow, no pulses faster than ~1 Hz,
--     balance gauge barely shakes.
--   * bottom centre cluster, small: stance / edge (left) · speed (centre, TUCK above) · balance gauge (right).
--   * top: track progress bar (centre), run Cash (PC top right, phone top left), ghost pill if «Hide Ghost» is off.
--   * PC key hints bottom left, smaller (15 px).
--   * tutorial 11.11: first-run hints (hud/TutorialHint) top centre under the trick-name line, one at a time.
-- Props: dw, dh (design size), tier, touch (bool), phase.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useAppear = require(ui.hooks.useAppear)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local useRide = require(script.Parent.useRide)

local e = React.createElement
local H = Theme.Hud
local P = Theme.Ride
local rgb = Color3.fromRGB
local RideCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Bridge = require(ui.Bridge)
local SettingsStore = require(ui.SettingsStore)
local useSignal = require(ui.hooks.useSignal)
local ComboMeter = require(script.Parent.ComboMeter)
local TrickCallouts = require(script.Parent.TrickCallouts)
local StyleScore = require(script.Parent.StyleScore)
local HypeMeter = require(script.Parent.HypeMeter)
local UberHint = require(script.Parent.UberHint)
local HudConfig = require(script.Parent.HudConfig) -- ui v13 (17.11): HUD switches (HudConfig)
local useTween = require(ui.hooks.useTween)
local TutorialHint = require(script.Parent.TutorialHint) -- tutorial 11.11: first-run hints (client/Tutorial)

local function usePop(index: number)
	local a = useAppear(index, { stagger = 0.06 })
	return a:map(function(v)
		return math.max(0.01, v)
	end)
end

local function Pop(props)
	local a = useAppear(props.index or 1, { stagger = 0.06 })
	return e("UIScale", {
		Scale = a:map(function(v)
			return math.max(0.01, v)
		end),
	})
end

-- ── progress bar (top centre): track line, my marker, ghost marker ────────────────────────────────────────
local function Progress(props)
	local r = props.ride
	return e("Frame", {
		Size = UDim2.fromOffset(props.w, 12),
		Position = UDim2.new(0.5, 0, 0, 20),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Visible = r.prog:map(function(p)
			return p >= 0
		end),
	}, {
		Pop = e(Pop, { index = 1 }),
		Track = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = P.PanelT,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = P.Text, Thickness = 1.5, Transparency = 0.6 }),
			Fill = e("Frame", {
				Size = r.prog:map(function(p)
					return UDim2.new(math.clamp(p, 0, 1), 0, 1, 0)
				end),
				BackgroundColor3 = P.Accent,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Ghost = e("Frame", {
			Size = UDim2.fromOffset(8, 20),
			Position = r.ghostProg:map(function(p)
				return UDim2.new(math.clamp(p, 0, 1), 0, 0.5, 0)
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = RideCfg.GhostColor,
			BackgroundTransparency = 0.25,
			Visible = r.ghostProg:map(function(p)
				return p >= 0 and props.ghost
			end),
			ZIndex = 3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 4) }),
		}),
		Dist = e(StrokeText, {
			text = r.dist:map(function(d)
				return Style.Commas(Bridge.Meters(d)) .. " m"
			end),
			textSize = 16,
			thickness = 1.5,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(100, 18),
			position = UDim2.new(1, 14, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
		}),
		Me = e("Frame", {
			Size = UDim2.fromOffset(16, 16),
			Position = r.prog:map(function(p)
				return UDim2.new(math.clamp(p, 0, 1), 0, 0.5, 0)
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = P.Text,
			Rotation = 45,
			ZIndex = 4,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 3) }),
			Edge = e("UIStroke", { Color = P.Ink, Thickness = 2 }),
		}),
	})
end

-- ── ghost delta (text only): ahead = accent, behind = warning ────────────────────────────────────────────
local function GhostPill(props)
	local r = props.ride
	return e(StrokeText, {
		text = r.delta:map(function(d)
			if d == nil then
				return ""
			end
			return "GHOST " .. (if d <= 0 then "-" else "+") .. ("%.1fs"):format(math.abs(d))
		end),
		textSize = 18,
		thickness = 2,
		stroke = P.Ink,
		color = r.delta:map(function(d)
			return if d ~= nil and d > 0 then P.Warn else P.Accent
		end),
		visible = r.delta:map(function(d)
			return d ~= nil
		end),
		xAlign = props.xAlign,
		size = UDim2.fromOffset(150, 22),
		position = props.position,
		anchor = props.anchor,
	})
end

-- ── Cash of the run: small, counts up, soft pulse on change ─────────────────────────────────────────────
local CASH_W, CASH_H = 168, 42
local function RunCash(props)
	local r = props.ride
	local shown, setShown = React.useBinding(0)
	local pulse, animPulse = useTween(1)
	React.useEffect(function()
		local cur, last = 0, 0
		return FxClock.add(function(_, dt)
			local target = r.cash:getValue()
			if target < cur then
				cur = target
			end
			cur = cur + (target - cur) * math.min(1, (dt or 1 / 60) * 10)
			if target - cur < 0.5 then
				cur = target
			end
			local n = math.floor(cur + 0.5)
			if n ~= last then
				if n > last + 4 then
					animPulse(1, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1.08)
				end
				last = n
				setShown(n)
			end
		end)
	end, {})
	return e(Plate, {
		size = UDim2.fromOffset(CASH_W, CASH_H),
		position = props.position,
		anchor = props.anchor,
		fill = H.Dark.fill,
		edge = H.Dark.edge,
		edgeT = 0.7,
		thickness = 1.5,
		corner = 12,
		dots = false,
		bgT = 0.3,
		scale = pulse,
	}, {
		Icon = e("ImageLabel", {
			Image = Theme.Img.Cash,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.fromOffset(-6, -2),
			ZIndex = 4,
		}),
		Amount = e(StrokeText, {
			text = shown:map(function(n)
				return "+" .. Style.Commas(n)
			end),
			textSize = 26,
			scaled = true,
			thickness = 2,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(CASH_W - 52, 32),
			position = UDim2.fromOffset(44, 5),
			zIndex = 4,
		}),
	})
end

-- ── speed (bottom centre) ─────────────────────────────────────────────────────────────────────────────
local function Speed(props)
	local r = props.ride
	return e("Frame", {
		Size = UDim2.fromOffset(120, 58),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, {
		Pop = e(Pop, { index = 3 }),
		Value = e(StrokeText, {
			text = r.speed:map(function(s)
				return tostring(Bridge.Mph(s))
			end),
			textSize = 40,
			thickness = 2.5,
			stroke = P.Ink,
			color = r.zone:map(function(z)
				return if z == "Red" then P.Warn else P.Text
			end),
			size = UDim2.fromOffset(120, 42),
		}),
		Unit = e(StrokeText, {
			text = "MPH",
			textSize = 13,
			color = P.Muted,
			stroke = P.Ink,
			thickness = 1.5,
			size = UDim2.fromOffset(120, 14),
			position = UDim2.fromOffset(0, 41),
		}),
	})
end

-- ── balance gauge (vertical: up = FWD / nose, down = BACK / tail), compact, one palette ──────────────────
local GAUGE_H, GAUGE_W = 120, 16
local function Balance(props)
	local r = props.ride
	local pop = usePop(4)
	local shake, setShake = React.useBinding(Vector2.zero)
	React.useEffect(function()
		local rng = Random.new()
		local nextAt = 0
		return FxClock.add(function(now)
			local z = r.zone:getValue()
			local k = if z == "Red" then 1.5 elseif z == "Yellow" then 0.75 else 0
			k += r.danger:getValue() * 1.5 -- v3: barely shakes (max ~3 px), 12 steps/s
			if k == 0 then
				setShake(Vector2.zero)
			elseif now >= nextAt then
				nextAt = now + 1 / 12
				setShake(Vector2.new(rng:NextNumber(-k, k), 0))
			end
		end)
	end, {})
	local function y(v: number)
		return GAUGE_H / 2 - math.clamp(v, -1.08, 1.08) / 1.1 * (GAUGE_H / 2)
	end
	local function band(name, lo, hi, color, t, z)
		return {
			[name .. "Up"] = e("Frame", {
				Size = UDim2.fromOffset(GAUGE_W - 4, y(lo) - y(hi)),
				Position = UDim2.fromOffset(2, y(hi)),
				BackgroundColor3 = color,
				BackgroundTransparency = t,
				BorderSizePixel = 0,
				ZIndex = z,
			}),
			[name .. "Down"] = e("Frame", {
				Size = UDim2.fromOffset(GAUGE_W - 4, y(-hi) - y(-lo)),
				Position = UDim2.fromOffset(2, y(-lo)),
				BackgroundColor3 = color,
				BackgroundTransparency = t,
				BorderSizePixel = 0,
				ZIndex = z,
			}),
		}
	end
	local yh = RideCfg.YellowHalf
	local bands = {}
	for k, v in band("Red", yh, 1.1, P.Warn, 0.15, 2) do
		bands[k] = v
	end
	for k, v in band("Yellow", 0, yh, P.Warn, 0.65, 3) do
		bands[k] = v
	end
	bands.Green = e("Frame", { -- safe zone (board stability) = accent
		Size = r.green:map(function(g)
			return UDim2.fromOffset(GAUGE_W - 4, y(-g) - y(g))
		end),
		Position = r.green:map(function(g)
			return UDim2.fromOffset(2, y(g))
		end),
		BackgroundColor3 = P.Accent,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	local kids = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
		Edge = e("UIStroke", { Color = P.Ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Clip = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 }, bands),
		Centre = e("Frame", {
			Size = UDim2.fromOffset(GAUGE_W - 4, 2),
			Position = UDim2.fromOffset(2, GAUGE_H / 2 - 1),
			BackgroundColor3 = P.Text,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			ZIndex = 6,
		}),
		Arrow = e("Frame", { -- the Lean marker
			Size = UDim2.fromOffset(GAUGE_W + 14, 6),
			Position = r.lean:map(function(l)
				return UDim2.fromOffset(GAUGE_W / 2, y(l))
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = P.Text,
			ZIndex = 8,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = P.Ink, Thickness = 2 }),
		}),
	}
	local FW = GAUGE_W + 60
	return e("Frame", {
		Size = UDim2.fromOffset(FW, GAUGE_H + 36),
		Position = props.position,
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", {
			Scale = pop:map(function(v)
				return v * (props.fit or 1)
			end),
		}),
		Holder = e("Frame", {
			Size = UDim2.fromOffset(GAUGE_W, GAUGE_H),
			Position = shake:map(function(s)
				return UDim2.fromOffset(8 + s.X, 18)
			end),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = P.PanelT,
		}, kids),
		Fwd = e(StrokeText, {
			text = "FWD",
			textSize = 12,
			color = P.Muted,
			stroke = P.Ink,
			thickness = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(40, 14),
			position = UDim2.fromOffset(GAUGE_W + 14, 18),
		}),
		Back = e(StrokeText, {
			text = "BACK",
			textSize = 12,
			color = P.Muted,
			stroke = P.Ink,
			thickness = 1.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(40, 14),
			position = UDim2.fromOffset(GAUGE_W + 14, 18 + GAUGE_H - 14),
		}),
		Warn = e(StrokeText, { -- BALANCE! above the gauge (warning colour, steady)
			text = "BALANCE!",
			textSize = 15,
			thickness = 1.5,
			color = P.Warn,
			stroke = P.Ink,
			visible = r.zone:map(function(z)
				return z ~= "Green"
			end),
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(90, 16),
			position = UDim2.fromOffset(0, 0),
		}),
	})
end

-- ── PC key hints (bottom left, small) ────────────────────────────────────────────────────────────────
local KEYS = { -- v5 control table (contracts «v5 трюки»)
	{ "A D", "Edge / Spin" },
	{ "W S", "Weight / Flip" },
	{ "A+W", "Off-axis (cork)" },
	{ "Space", "Jump (hold)" },
	{ "LMB", "Grab (+ stick)" },
	{ "E", "Boost / Uber" },
	{ "Shift", "Grab" }, -- 11.11: скорость Tuck теперь всегда (AutoTuckSpeed)
	{ "C", "Brake" },
	{ "F", "Switch" },
	{ "R", "Restart" },
}
local KEY_ROW = 24
local function KeyHints(props)
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, k in KEYS do
		local kw = math.max(30, Style.TextWidth(k[1], 14) + 14)
		kids["K" .. i] = e("Frame", {
			Size = UDim2.fromOffset(190, KEY_ROW - 2),
			BackgroundTransparency = 1,
			LayoutOrder = i,
		}, {
			Key = e(Plate, {
				size = UDim2.fromOffset(kw, KEY_ROW - 2),
				fill = { rgb(255, 255, 255), rgb(214, 222, 238) },
				edge = P.Ink,
				thickness = 1.5,
				corner = 6,
				dots = false,
				bgT = 0.15,
			}, {
				T = e(StrokeText, { text = k[1], textSize = 14, color = P.Ink, thickness = 0, zIndex = 3 }),
			}),
			Label = e(StrokeText, {
				text = k[2],
				textSize = 15,
				thickness = 1.5,
				stroke = P.Ink,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(150, KEY_ROW - 2),
				position = UDim2.fromOffset(kw + 6, 0),
			}),
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(190, #KEYS * (KEY_ROW + 1)),
		Position = props.position,
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
	}, kids)
end

-- ── stance + edge (left of the speed): «REGULAR» / «SWITCH» and «TOE 28°» — text only ─────────────────────
local function StanceTag(props)
	local r = props.ride
	local pop = usePop(4)
	return e("Frame", {
		Size = UDim2.fromOffset(110, 40),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = pop }),
		Stance = e(StrokeText, {
			text = React.joinBindings({ sw = r.switch, st = r.stance }):map(function(v)
				return if v.sw then "SWITCH" else string.upper(v.st)
			end),
			textSize = 13,
			thickness = 1.5,
			stroke = P.Ink,
			color = r.switch:map(function(sw)
				return if sw then P.Accent else P.Muted
			end),
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(110, 15),
		}),
		Edge = e(StrokeText, {
			text = React.joinBindings({ ed = r.edge, a = r.edgeAngle }):map(function(v)
				return if v.ed == "Flat" then "FLAT" else string.upper(v.ed) .. " " .. v.a .. "°"
			end),
			textSize = 18,
			thickness = 2,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(110, 20),
			position = UDim2.fromOffset(0, 17),
		}),
	})
end

local function TuckTag(props)
	local tuck, setTuck = React.useState(false)
	React.useEffect(function()
		return FxClock.add(function()
			local c = Bridge.Player.Character
			local t = c ~= nil and c:GetAttribute("Tuck") == true and c:GetAttribute("Airborne") ~= true -- in the air Shift = grab
			setTuck(function(old)
				return if old == t then old else t
			end)
		end)
	end, {})
	return tuck and e(StrokeText, {
		text = "TUCK",
		textSize = 15,
		thickness = 1.5,
		color = P.Accent,
		stroke = P.Ink,
		size = UDim2.fromOffset(80, 16),
		position = props.position,
		anchor = Vector2.new(0.5, 1),
	}) or nil
end

local function useGhostOn()
	local on, setOn = React.useState(SettingsStore.get("HideGhost") ~= true)
	useSignal(SettingsStore.changed, function(k, v)
		if k == "HideGhost" then
			setOn(v ~= true)
		end
	end)
	return on
end

-- trick column layout (left edge): x of the column, top y, width. The centre 50 % × 50 % stays empty.
local function columnLayout(dw, dh, touch)
	if touch then
		-- phone (~981 × 453 design): under the Cash (top left), above the stick's resting place
		-- ui-phone-audit (12.11): y 70 → 138 — the Cash + compact music player moved down out of the Roblox topbar
		-- ui-phone v2 (12.11): the column (tweak line + 2 feed lines = 26 + 48 = 74) ended at 216 design and touched the top
		-- of the stick ring (193 on 443-high design) → y 122 (Cash 76..118 + 4) and the ring 12 px lower (TouchLayout.Stick
		-- bottom 48 → ring top 205): column 122..196, ≥ 9 px clear on every phone (dh ≈ 443 on 667 × 375 … 844 × 390)
		return { hypeX = 4, x = 28, y = 122, w = math.clamp(dw * 0.25 - 28, 200, 240), hypeH = math.clamp(dh - 340, 110, 140), feedY = 26 }
	end
	-- PC: under the top strip, above the key hints
	return { hypeX = 10, x = 40, y = 92, w = math.clamp(dw * 0.25 - 40, 240, 300), hypeH = 170 }
end

-- ui-touch v2 (12.11): screen-centre correction in design px. The HUD ScreenGui uses DeviceSafeInsets; on a phone with
-- a camera cut-out on ONE side the safe area is off-centre, so «0.5» of the HUD is not the middle of the screen. The
-- top-centre stack (STYLE / combo / trick name) is shifted by (screen centre − safe-area centre) / scale (0 when the
-- insets are symmetric, as on iPhones and in Studio).
local function useCentreShift(dw: number)
	local shift, setShift = React.useState(0)
	local function measure(rbx)
		local cam = workspace.CurrentCamera
		if not (rbx and cam) or rbx.AbsoluteSize.X <= 0 then
			return
		end
		local mid = rbx.AbsolutePosition.X + rbx.AbsoluteSize.X / 2
		local scale = rbx.AbsoluteSize.X / math.max(dw, 1) -- the HUD root is dw design px wide
		local d = math.clamp((cam.ViewportSize.X / 2 - mid) / math.max(scale, 0.1), -80, 80)
		d = math.floor(d + 0.5)
		setShift(function(old)
			return if old == d then old else d
		end)
	end
	return shift, measure
end

local function RideHud(props)
	local ride = useRide()
	local cShift, measureCentre = useCentreShift(props.dw)
	local ghostOn = useGhostOn()
	local dw, dh = props.dw, props.dh
	local touch = props.touch
	-- ui v13 (17.11, Daniil): the crash screen shows no ride stats (HudConfig.CrashShowsStats)
	local riding = props.phase == "Riding" or props.phase == "Crashed"
	local col = columnLayout(dw, dh, touch)
	-- ui v14 (19.11, Daniil): on the crash screen only the BOTTOM block (speed / stance / tuck / gauge / key hints) slides
	-- down and hides — it shares the bottom with REVIVE / NO THANKS / timer; everything on top stays visible
	local lowGone = props.phase == "Crashed" and HudConfig.CrashHidesBottom
	local lowOut, animLow, setLow = useTween(0)
	local lowShown, setLowShown = React.useState(true)
	React.useEffect(function()
		if lowGone then
			animLow(1, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local t = task.delay(0.24, function()
				setLowShown(false)
			end)
			return function()
				task.cancel(t)
			end
		else
			setLowShown(true)
			setLow(0)
			return nil
		end
	end, { lowGone })
	-- the Cash counter (and where banked bills fly): phone top-left, PC top-right
	-- ui-phone-audit (12.11): phone Cash was at (16, 14) = under the Roblox menu buttons (topbar 58 pt, left 164 pt) →
	-- y 76 (≈ 65 pt at ×0.86), just below the topbar
	local cashY = if touch then 76 else 14
	local cashPos = if touch then UDim2.fromOffset(16, cashY) else UDim2.new(1, -20, 0, 14)
	local cashAnchor = if touch then Vector2.new(0, 0) else Vector2.new(1, 0)
	local cashAt = if touch then Vector2.new(16 + 16, cashY + 21) else Vector2.new(dw - 20 - CASH_W + 16, 14 + 21)
	local barW = math.min(420, dw - 640)
	-- v5 top-centre stack: [STYLE] [combo] [trick name]; phone is tighter (844 × 390 design ≈ 981 × 453)
	local top
	if touch then
		top = { w = 300, ks = 0.85, k = 0.7, styleY = 28, comboY = 72, nameY = 106 }
	else
		top = { w = 380, ks = 1, k = 1, styleY = 40, comboY = 94, nameY = 142 }
	end
	-- bottom centre cluster: [stance] [speed] [gauge]
	local bottomY = -10
	-- ui-phone-audit (12.11): on a narrow phone (749 × 381 → 871 design) the FWD/BACK gauge ran into BRAKE (its left
	-- edge = dw − 342) → the cluster slides left just enough (0 on 844 × 390 and wider)
	-- ui-touch v2 (12.11): BRAKE is gone, the leftmost button (BOOST) now ends at dw − 198 → 480 → 344
	local bShift = if touch then math.max(0, 344 - dw / 2) else 0
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = measureCentre,
		[React.Change.AbsolutePosition] = measureCentre,
		ref = function(rbx)
			if rbx then
				task.defer(measureCentre, rbx)
			end
		end,
	}, {
		Progress = riding and e(Progress, { ride = ride, w = barW, ghost = ghostOn }) or nil,
		Ghost = riding and ghostOn and e(GhostPill, {
			ride = ride,
			position = UDim2.new(0.5, -barW / 2 - 14, 0, 16),
			anchor = Vector2.new(1, 0),
			xAlign = Enum.TextXAlignment.Right,
		}) or nil,
		Cash = riding and e(RunCash, { ride = ride, position = cashPos, anchor = cashAnchor }) or nil,
		Hype = riding and e(HypeMeter, {
			position = UDim2.fromOffset(col.hypeX, col.y + 6),
			height = col.hypeH,
			touch = touch,
		}) or nil,
		-- v5: top centre = STYLE score → combo → trick name (all in the top strip, the centre 50 % × 50 % stays free)
		Style = riding and e(StyleScore, {
			ride = ride,
			k = top.ks,
			width = top.w,
			position = UDim2.new(0.5, cShift, 0, top.styleY),
		}) or nil,
		Combo = riding and e(ComboMeter, {
			position = UDim2.new(0.5, cShift, 0, top.comboY),
			width = top.w,
			k = top.k,
			origin = Vector2.new(dw / 2 + cShift - top.w / 2, top.comboY),
			cashAt = cashAt,
		}) or nil,
		Tricks = riding and props.phase == "Riding" and e(TrickCallouts, {
			position = UDim2.fromOffset(col.x, col.y),
			width = col.w,
			feedY = col.feedY,
			k = top.k,
			nameWidth = top.w,
			namePosition = UDim2.fromOffset(dw / 2 + cShift - col.x, top.nameY - col.y),
		}) or nil,
		Low = riding and lowShown and e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Position = lowOut:map(function(v)
				return UDim2.fromOffset(0, v * 220)
			end),
		}, {
			Speed = riding and e(Speed, { ride = ride, position = UDim2.new(0.5, -bShift, 1, bottomY) }) or nil,
			Tuck = riding and e(TuckTag, { position = UDim2.new(0.5, -bShift, 1, bottomY - 58) }) or nil,
			Stance = riding and e(StanceTag, { ride = ride, position = UDim2.new(0.5, -62 - bShift, 1, bottomY - 6) }) or nil,
			Balance = riding and HudConfig.ShowBalanceGauge and e(Balance, { ride = ride, fit = if touch then 0.8 else 1, position = UDim2.new(0.5, 62 - bShift, 1, bottomY) }) or nil,
			Keys = riding and not touch and e(KeyHints, { position = UDim2.new(0, 20, 1, -16) }) or nil,
		}) or nil,
		UberHint = riding and props.phase == "Riding" and not touch and e(UberHint, { dw = dw, dh = dh }) or nil, -- v6: attribute UberWindow
		Tutorial = riding and props.phase == "Riding" and e(TutorialHint, { dw = dw, dh = dh, touch = touch, device = props.device }) or nil,
	})
end

return RideHud
