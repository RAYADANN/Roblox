--!nonstrict
-- RideHud (Snowboard ui 09.11): the HUD of a run, in the Kart look (FredokaOne, white text + dark outline, gradient
-- plates with dots). Reference frames: docs/references/ski_slope_hud (SKI: progress bar on top, speed bottom-centre,
-- ghost distance), ragdoll_bones (Broken Bones: big counters). Centre of the screen stays free.
--   top centre    — track progress bar (me + ghost marker), distance / time plates, ghost ±s pill
--   top right     — Cash of this run (+ bones), counts up with a pulse
--   bottom centre — speed (big) + MPH; TUCK tag while crouched
--   right of centre — vertical balance gauge: green / yellow / red zones, arrow = Lean (+ = FWD up), shakes in yellow
--   under the gauge — v3: stance tag (REGULAR / GOOFY / SWITCH) + edge (HEEL / TOE / FLAT + angle) from character attributes
--   bottom left (PC / pad) — key hints A/D Edge, W/S Weight, Space Brake, F Switch, Shift Tuck, R Restart
-- v2 (10.11, GDD §3-bis tricks): combo meter top-centre (hud/ComboMeter) + trick name / CLEAN-SLOPPY / bonus chips under
-- it (hud/TrickCallouts); lighter HUD: TIME plate gone, DISTANCE is a small label at the end of the progress bar, the
-- balance gauge is smaller (220 px), speed smaller; ghost marker + GHOST pill only when «Hide Ghost» is off (default on);
-- PC hints follow the v4 control table (Space Jump, Shift Grab/Tuck, C Brake, F Switch).
-- v5 (trick-presentation 10.11, SSX): Hype gauge on the left edge (hud/HypeMeter: fill, UBER READY, BOOST); PC hints
-- follow the v5 control table (A/D Spin, W/S Flip, LMB Grab, E Boost / Uber, Space Jump, Shift Tuck, C, F, R).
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
local rgb = Color3.fromRGB
local RideCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Bridge = require(ui.Bridge)
local SettingsStore = require(ui.SettingsStore)
local useSignal = require(ui.hooks.useSignal)
local ComboMeter = require(script.Parent.ComboMeter)
local TrickCallouts = require(script.Parent.TrickCallouts)
local HypeMeter = require(script.Parent.HypeMeter)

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

-- ── progress bar (SKI): track line, my marker, ghost marker ─────────────────────────────────────────────
local function Progress(props)
	local r = props.ride
	return e("Frame", {
		Size = UDim2.fromOffset(props.w, 22),
		Position = UDim2.new(0.5, 0, 0, 18),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Visible = r.prog:map(function(p)
			return p >= 0
		end),
	}, {
		Pop = e(Pop, { index = 1 }),
		Track = e(Plate, {
			size = UDim2.fromScale(1, 1),
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = 0.3,
			thickness = 2.5,
			corner = 11,
			dots = false,
			bgT = 0.15,
		}, {
			Fill = e("Frame", {
				Size = r.prog:map(function(p)
					return UDim2.new(math.clamp(p, 0, 1), 0, 1, -6)
				end),
				Position = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = Theme.Seq(H.Ice.fill), Rotation = 90 }),
			}),
		}),
		Ghost = e("Frame", {
			Size = UDim2.fromOffset(16, 34),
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
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.2 }),
		}),
		Dist = e(StrokeText, { -- v2: distance is a small label at the end of the bar (the plates are gone)
			text = r.dist:map(function(d)
				return Style.Commas(Bridge.Meters(d)) .. " m"
			end),
			textSize = 24,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(120, 26),
			position = UDim2.new(1, 22, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
		}),
		Me = e("Frame", {
			Size = UDim2.fromOffset(30, 30),
			Position = r.prog:map(function(p)
				return UDim2.new(math.clamp(p, 0, 1), 0, 0.5, 0)
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Rotation = 45,
			ZIndex = 4,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Grad = e("UIGradient", { Color = Theme.Seq(H.Gold.fill), Rotation = 45 }),
			Edge = e("UIStroke", { Color = H.Gold.edge, Thickness = 3 }),
		}),
	})
end

-- ── ghost delta pill ───────────────────────────────────────────────────────────────────────────────────
local function GhostPill(props)
	local r = props.ride
	return e(Plate, {
		size = UDim2.fromOffset(150, 46),
		position = props.position,
		anchor = Vector2.new(0.5, 0),
		fill = H.Dark.fill,
		edge = r.delta:map(function(d)
			return if d == nil then H.Dark.edge elseif d <= 0 then H.Ahead else H.Behind
		end),
		thickness = 3,
		corner = 23,
		dots = false,
		bgT = 0.12,
		visible = r.delta:map(function(d)
			return d ~= nil
		end),
	}, {
		Tag = e(StrokeText, {
			text = "GHOST",
			textSize = 16,
			color = RideCfg.GhostColor,
			thickness = 1.5,
			size = UDim2.fromOffset(56, 46),
			position = UDim2.fromOffset(8, 0),
			zIndex = 3,
		}),
		Value = e(StrokeText, {
			text = r.delta:map(function(d)
				if d == nil then
					return ""
				end
				return (if d <= 0 then "-" else "+") .. ("%.1fs"):format(math.abs(d))
			end),
			textSize = 30,
			thickness = 2.5,
			color = r.delta:map(function(d)
				return if d ~= nil and d > 0 then H.Behind else H.Ahead
			end),
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(84, 46),
			position = UDim2.fromOffset(58, 0),
			zIndex = 3,
		}),
	})
end

-- ── Cash of the run (top right): counts up, pulses on change ─────────────────────────────────────────────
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
			cur = cur + (target - cur) * math.min(1, dt * 10)
			if target - cur < 0.5 then
				cur = target
			end
			local n = math.floor(cur + 0.5)
			if n ~= last then
				if n > last + 4 then
					animPulse(1, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.18)
				end
				last = n
				setShown(n)
			end
		end)
	end, {})
	return e(Plate, {
		size = UDim2.fromOffset(220, 60),
		position = props.position,
		anchor = Vector2.new(1, 0),
		fill = H.Dark.fill,
		edge = H.Dark.edge,
		edgeT = H.Dark.edgeT,
		thickness = 2.5,
		corner = 14,
		dots = 90,
		bgT = 0.12,
		scale = pulse,
	}, {
		Icon = e("ImageLabel", {
			Image = Theme.Img.Cash,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(70, 70),
			Position = UDim2.fromOffset(-14, -6),
			ZIndex = 4,
		}),
		Amount = e(StrokeText, {
			text = shown:map(function(n)
				return "+" .. Style.Commas(n)
			end),
			textSize = 40,
			scaled = true,
			thickness = 3,
			gradient = Theme.Seq(H.Money.grad),
			stroke = H.Money.stroke,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(150, 48),
			position = UDim2.fromOffset(62, 6),
			zIndex = 4,
		}),
	})
end

-- ── speed (bottom centre) ─────────────────────────────────────────────────────────────────────────────
local function Speed(props)
	local r = props.ride
	return e("Frame", {
		Size = UDim2.fromOffset(180, 82),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, {
		Pop = e(Pop, { index = 3 }),
		Value = e(StrokeText, {
			text = r.speed:map(function(s)
				return tostring(Bridge.Mph(s))
			end),
			textSize = 60,
			thickness = 3.5,
			gradient = r.zone:map(function(z)
				local look = if z == "Red" then H.Red elseif z == "Yellow" then H.Yellow else nil
				return if look then Theme.Seq({ Color3.new(1, 1, 1), look.fill[2] }) else Theme.Seq({ Color3.new(1, 1, 1), rgb(200, 236, 255) })
			end),
			size = UDim2.fromOffset(180, 60),
		}),
		Unit = e(StrokeText, {
			text = "MPH",
			textSize = 20,
			color = Theme.Text.Muted,
			thickness = 2,
			size = UDim2.fromOffset(180, 22),
			position = UDim2.fromOffset(0, 58),
		}),
	})
end

-- ── balance gauge (vertical: up = FWD / nose, down = BACK / tail) ─────────────────────────────────────────
local GAUGE_H, GAUGE_W = 220, 28 -- v2: compact (was 300 × 34)
local function Balance(props)
	local r = props.ride
	local pop = usePop(4)
	local shake, setShake = React.useBinding(Vector2.zero)
	React.useEffect(function()
		local rng = Random.new()
		return FxClock.add(function(now)
			local z = r.zone:getValue()
			local k = if z == "Red" then 6 elseif z == "Yellow" then 3 else 0
			k += r.danger:getValue() * 6 -- Danger 0..1 усиливает тряску
			if k == 0 then
				setShake(Vector2.zero)
			else
				setShake(Vector2.new(rng:NextNumber(-k, k), math.sin(now * 40) * k * 0.5))
			end
		end)
	end, {})
	local function y(v: number)
		-- lean +1 → top, −1 → bottom (clamped a bit beyond the red)
		return GAUGE_H / 2 - math.clamp(v, -1.08, 1.08) / 1.1 * (GAUGE_H / 2)
	end
	local function band(name, lo, hi, color, z)
		-- band between |lean| lo..hi on both sides (two frames)
		return {
			[name .. "Up"] = e("Frame", {
				Size = UDim2.fromOffset(GAUGE_W - 8, y(lo) - y(hi)),
				Position = UDim2.fromOffset(4, y(hi)),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z,
			}),
			[name .. "Down"] = e("Frame", {
				Size = UDim2.fromOffset(GAUGE_W - 8, y(-hi) - y(-lo)),
				Position = UDim2.fromOffset(4, y(-lo)),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z,
			}),
		}
	end
	local yh = RideCfg.YellowHalf
	local kids = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Edge = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Clip = e("Frame", { -- gradient-lit bands
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 2,
		}, (function()
			local t = {}
			for k, v in band("Red", yh, 1.1, H.Red.fill[2], 2) do
				t[k] = v
			end
			for k, v in band("Yellow", 0, yh, H.Yellow.fill[2], 3) do
				t[k] = v
			end
			-- green: binding size (board stability)
			t.Green = e("Frame", {
				Size = r.green:map(function(g)
					return UDim2.fromOffset(GAUGE_W - 8, y(-g) - y(g))
				end),
				Position = r.green:map(function(g)
					return UDim2.fromOffset(4, y(g))
				end),
				BackgroundColor3 = H.Green.fill[2],
				BorderSizePixel = 0,
				ZIndex = 4,
			}, {
				Grad = e("UIGradient", { Color = Theme.Seq({ H.Green.fill[1], H.Green.fill[2], H.Green.fill[1] }), Rotation = 90 }),
			})
			t.Gloss = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.82,
				ZIndex = 5,
			}, {
				Grad = e("UIGradient", {
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }),
				}),
			})
			return t
		end)()),
		Centre = e("Frame", {
			Size = UDim2.fromOffset(GAUGE_W - 8, 3),
			Position = UDim2.fromOffset(4, GAUGE_H / 2 - 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			ZIndex = 6,
		}),
		Arrow = e("Frame", { -- the Lean marker: white bar + pointer, sticks out on both sides
			Size = UDim2.fromOffset(GAUGE_W + 26, 12),
			Position = r.lean:map(function(l)
				return UDim2.fromOffset(GAUGE_W / 2, y(l))
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 8,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 3 }),
		}),
	}
	return e("Frame", {
		Size = UDim2.fromOffset(GAUGE_W + 80, GAUGE_H + 70),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { -- appear pop × fit (short phone screens: the gauge shrinks to fit)
			Scale = pop:map(function(v)
				return v * (props.fit or 1)
			end),
		}),
		Holder = e("Frame", {
			Size = UDim2.fromOffset(GAUGE_W, GAUGE_H),
			Position = shake:map(function(s)
				return UDim2.fromOffset(40 + s.X, 35 + s.Y)
			end),
			BackgroundColor3 = r.danger:map(function(d)
				return Theme.Color.Panel:Lerp(H.Red.fill[2], math.clamp(d, 0, 1) * 0.55) -- краснеет с ростом Danger
			end),
			BackgroundTransparency = 0.2,
		}, kids),
		Fwd = e(StrokeText, {
			text = "FWD",
			textSize = 16,
			thickness = 2,
			size = UDim2.fromOffset(GAUGE_W + 80, 26),
			position = UDim2.fromOffset(0, 4),
		}),
		Back = e(StrokeText, {
			text = "BACK",
			textSize = 16,
			thickness = 2,
			size = UDim2.fromOffset(GAUGE_W + 80, 26),
			position = UDim2.fromOffset(0, GAUGE_H + 40),
		}),
		Warn = e(StrokeText, { -- "BALANCE!" flashes in yellow/red
			text = "BALANCE!",
			textSize = 26,
			thickness = 3,
			color = r.zone:map(function(z)
				return if z == "Red" then H.Red.fill[2] else H.Yellow.fill[2]
			end),
			stroke = Theme.Color.Ink,
			visible = r.zone:map(function(z)
				return z ~= "Green"
			end),
			size = UDim2.fromOffset(160, 30),
			position = UDim2.new(0.5, 0, 0, -26),
			anchor = Vector2.new(0.5, 0),
		}),
	})
end

-- ── PC key hints ─────────────────────────────────────────────────────────────────────────────────────
local KEYS = { -- v5 control table (contracts «v5 трюки»)
	{ "A D", "Edge / Spin" },
	{ "W S", "Weight / Flip" },
	{ "A+W", "Off-axis (cork)" },
	{ "Space", "Jump (hold)" },
	{ "LMB", "Grab (+ stick)" },
	{ "E", "Boost / Uber" },
	{ "Shift", "Tuck" },
	{ "C", "Brake" },
	{ "F", "Switch" },
	{ "R", "Restart" },
}
local function KeyHints(props)
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, k in KEYS do
		local kw = math.max(38, Style.TextWidth(k[1], 18) + 18)
		kids["K" .. i] = e("Frame", {
			Size = UDim2.fromOffset(220, 30),
			BackgroundTransparency = 1,
			LayoutOrder = i,
		}, {
			Key = e(Plate, {
				size = UDim2.fromOffset(kw, 30),
				fill = { rgb(255, 255, 255), rgb(206, 216, 238) },
				edge = Theme.Color.Ink,
				thickness = 2.5,
				corner = 9,
				dots = false,
			}, {
				T = e(StrokeText, { text = k[1], textSize = 18, color = Theme.Color.Ink, thickness = 0, zIndex = 3 }),
			}),
			Label = e(StrokeText, {
				text = k[2],
				textSize = 18,
				thickness = 2,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(160, 30),
				position = UDim2.fromOffset(kw + 8, 0),
			}),
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(220, #KEYS * 34),
		Position = props.position,
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
	}, kids)
end

-- ── stance + edge tag (v3, under the balance gauge): REGULAR / GOOFY / SWITCH and HEEL / TOE / FLAT + angle ──────────────
local EDGE_LOOK = { -- text colours: Toe = ice blue, Heel = orange (lobby Zones tile), Flat = muted
	Toe = H.Ice.fill[1],
	Heel = H.Tile.Zones.fill[1],
	Flat = Theme.Text.Muted,
}
local function StanceTag(props)
	local r = props.ride
	local pop = usePop(4)
	return e(Plate, {
		size = UDim2.fromOffset(112, 54),
		position = props.position,
		anchor = Vector2.new(0.5, 0),
		fill = H.Dark.fill,
		edge = r.switch:map(function(sw)
			return if sw then H.Gold.fill[2] else H.Dark.edge -- SWITCH lights the rim gold
		end),
		edgeT = r.switch:map(function(sw)
			return if sw then 0 else H.Dark.edgeT
		end),
		thickness = 2.5,
		corner = 14,
		dots = 90,
		bgT = 0.12,
		scale = pop,
	}, {
		Stance = e(StrokeText, {
			text = React.joinBindings({ sw = r.switch, st = r.stance }):map(function(v)
				return if v.sw then "SWITCH" else string.upper(v.st)
			end),
			textSize = 18,
			thickness = 2,
			color = r.switch:map(function(sw)
				return if sw then H.Gold.fill[2] else Color3.new(1, 1, 1)
			end),
			size = UDim2.new(1, -8, 0, 22),
			position = UDim2.fromOffset(4, 4),
			zIndex = 3,
		}),
		Edge = e(StrokeText, {
			text = React.joinBindings({ ed = r.edge, a = r.edgeAngle }):map(function(v)
				return if v.ed == "Flat" then "FLAT" else string.upper(v.ed) .. " " .. v.a .. "°"
			end),
			textSize = 22,
			thickness = 2.5,
			color = r.edge:map(function(ed)
				return EDGE_LOOK[ed] or EDGE_LOOK.Flat
			end),
			size = UDim2.new(1, -8, 0, 26),
			position = UDim2.fromOffset(4, 25),
			zIndex = 3,
		}),
	})
end

local function TuckTag(props)
	local r = props.ride
	local pop = usePop(1)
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
	return tuck and e(Plate, {
		size = UDim2.fromOffset(110, 36),
		position = props.position,
		anchor = Vector2.new(0.5, 1),
		fill = H.Ice.fill,
		edge = H.Ice.edge,
		thickness = 2.5,
		corner = 18,
		dots = false,
		scale = pop,
	}, {
		T = e(StrokeText, { text = "TUCK", textSize = 22, thickness = 2, stroke = H.Ice.edge, zIndex = 3 }),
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

local function RideHud(props)
	local ride = useRide()
	local ghostOn = useGhostOn()
	local dw, dh = props.dw, props.dh
	local riding = props.phase == "Riding" or props.phase == "Crashed"
	local gfit = math.clamp((dh - 170) / (GAUGE_H + 70), 0.6, 1)
	local gaugePos = if props.touch then UDim2.new(1, -450, 0.5, 20) else UDim2.new(0.5, math.min(330, dw * 0.27), 0.5, 20)
	-- the Cash counter (and where banked bills fly): phone top-left, PC top-right
	local cashPos = if props.touch then UDim2.fromOffset(16 + 220, 14) else UDim2.new(1, -20, 0, 18)
	local cashAt = if props.touch then Vector2.new(16 + 21, 14 + 29) else Vector2.new(dw - 20 - 220 + 21, 18 + 29)
	local barW = math.min(460, dw - 600)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Progress = riding and e(Progress, { ride = ride, w = barW, ghost = ghostOn }) or nil,
		Ghost = riding and ghostOn and e(GhostPill, {
			ride = ride,
			position = if props.touch then UDim2.fromOffset(16 + 110, 84) else UDim2.new(0.5, -barW / 2 - 110, 0, 6),
		}) or nil,
		Cash = riding and e(RunCash, { ride = ride, position = cashPos }) or nil,
		Combo = riding and e(ComboMeter, { top = 52, dw = dw, cashAt = cashAt }) or nil,
		Tricks = riding and props.phase == "Riding" and e(TrickCallouts, { top = 176 }) or nil,
		Speed = riding and e(Speed, { ride = ride, position = UDim2.new(0.5, 0, 1, -10) }) or nil,
		Tuck = riding and e(TuckTag, { ride = ride, position = UDim2.new(0.5, 0, 1, -96) }) or nil,
		Balance = riding and e(Balance, {
			ride = ride,
			fit = gfit,
			-- PC: right of centre; phone: left of the JUMP / BRAKE / SWITCH / GRAB cluster
			position = gaugePos,
		}) or nil,
		Stance = riding and e(StanceTag, {
			ride = ride,
			position = UDim2.new(gaugePos.X.Scale, gaugePos.X.Offset, gaugePos.Y.Scale, gaugePos.Y.Offset + (GAUGE_H + 70) / 2 * gfit + 4),
		}) or nil,
		Keys = riding and not props.touch and e(KeyHints, { position = UDim2.new(0, 20, 1, -20) }) or nil,
		Hype = riding and props.phase == "Riding" and e(HypeMeter, {
			position = if props.touch then UDim2.fromOffset(8, 140) else UDim2.fromOffset(12, 110),
			height = if props.touch then math.clamp(dh - 560, 150, 220) else math.clamp(dh - 34 * 10 - 220, 160, 260),
			touch = props.touch,
		}) or nil,
	})
end

return RideHud
