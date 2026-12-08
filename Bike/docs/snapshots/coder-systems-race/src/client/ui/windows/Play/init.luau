--!nonstrict
-- Play (play-menu 11.11, Daniil 12:00 «кнопка PLAY снова; у карты несколько зон старта»): choose a map and WHERE to
-- start on it, then GO → straight onto that start and into the run (RunClient.PlayStart). Green accent (the PLAY colour).
-- Layout (1180 × 800 design, scaled as every window):
--   top-right     — selected map name + «N START ZONES · pick where to drop in»
--   left column   — map cards (PlayConfig.Maps): theme colours, mini ridge, «N START ZONES» chip, best record;
--                   SOON (future) = grey + lock; locked (not bought) = lock → GO becomes «UNLOCK» (opens ZONES)
--   right         — map strip: ridge silhouette + numbered start pins left → right (= DropIn order, tap = select),
--                   5 start rows (ski-trail shape + name + EASY/MEDIUM/HARD, RECOMMENDED pill), GO (the one shine)
-- Rows are 72 design px (≈ 34 pt on an 844 × 390 phone) — finger-sized; whole row is the hit target.
-- Props (App): args = { zone?, line? } (default = RunClient.LastStart), visible, onClosed.
-- play_unlocks (11.11, Daniil 18:19): maps and starts are bought with Cash, in order (EconomyConfig.StartUnlocks).
--   Locked map card / start row / pin: lock + Cash price + «LVL n». Selected locked start → the GO slot becomes
--   UNLOCK [cash] price (next in order, level ok, enough Cash) → confirm → RunClient.UnlockStart → server → «UNLOCKED!»
--   burst on the row / card, GO! comes back. Not enough Cash → grey button + toast «Need N more Cash»; level low → grey
--   «LVL n»; not next in order → grey LOCKED + «Unlock <next> first». Selection ring follows the plate's corner (round).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local Plate = require(ui.components.Plate)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useSignal = require(ui.hooks.useSignal)
local Toast = require(ui.components.Toast)
local Unlock = require(script.Unlock)

local e = React.createElement
local rgb = Color3.fromRGB
local Cfg = Bridge.Cfg.Play

local W = Theme.Windows.Play.Size
local LEFT_X, LEFT_W = 40, 380
local RIGHT_X = 450
local RIGHT_W = W.X - RIGHT_X - 40 -- 690
local TOP = 128
local CARD_H, CARD_GAP = 190, 20
local STRIP_H = 130
local ROW_H, ROW_GAP = 72, 8

local function recordText(rec)
	if rec and rec.finished then
		return "Best time  " .. Style.Time(rec.bestTime)
	elseif rec and rec.bestDistance > 0 then
		return ("Best  %s m"):format(Style.Commas(rec.bestDistance))
	end
	return "No record yet"
end

-- ski-trail mark: green circle / blue square / red diamond (white rim — readable on any fill)
local function DiffMark(props)
	local d = Theme.Diff[props.diff] or Theme.Diff.green
	local s = props.size or 34
	local diamond = props.diff == "red"
	return e("Frame", {
		Size = UDim2.fromOffset(s, s),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex or 4,
	}, {
		Shape = e("Frame", {
			Size = if diamond then UDim2.fromScale(0.74, 0.74) else UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = if diamond then 45 else 0,
			BackgroundColor3 = d.color,
			ZIndex = props.zIndex or 4,
		}, {
			Corner = e("UICorner", { CornerRadius = if props.diff == "green" then UDim.new(1, 0) else UDim.new(0, 5) }),
			Rim = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
		N = props.n and e(StrokeText, { text = tostring(props.n), textSize = math.floor(s * 0.55), thickness = 2, stroke = d.edge, zIndex = (props.zIndex or 4) + 1 }) or nil,
	})
end

-- stylised ridge: overlapping rotated snow squares in a clipping CanvasGroup over the theme sky
local function Ridge(props)
	local th = Theme.Maps[props.theme] or Theme.Maps.Peak
	local w, h = props.w, props.h
	local peaks = props.peaks or { { 0.18, 0.62, 0.5 }, { 0.5, 0.95, 0.75 }, { 0.82, 0.7, 0.55 } } -- x, height, size (of h)
	local kids = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 16) }),
		Sky = e("UIGradient", { Color = Theme.Seq(th.sky), Rotation = 90 }),
	}
	for i, pk in peaks do
		local size = h * pk[3] * 1.6
		local top = h * (1 - pk[2])
		kids["Back" .. i] = e("Frame", {
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.fromOffset(w * pk[1], top + size * 0.707),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = th.ridge,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		kids["Snow" .. i] = e("Frame", {
			Size = UDim2.fromOffset(size * 0.42, size * 0.42),
			Position = UDim2.fromOffset(w * pk[1], top + size * 0.42 * 0.707),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = th.snow,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
	end
	kids.Ground = e("Frame", {
		Size = UDim2.new(1, 0, 0, h * 0.22),
		Position = UDim2.new(0, 0, 1, -h * 0.22),
		BackgroundColor3 = th.snow,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	for k, v in props.children or {} do
		kids[k] = v
	end
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w, h),
		Position = props.position,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		GroupTransparency = props.dim and 0.25 or 0,
		ZIndex = props.zIndex or 2,
	}, kids)
end

local RoundGlow = Unlock.RoundGlow

local function MapCard(props)
	local m = props.map
	local th = Theme.Maps[m.Theme] or Theme.Maps.Peak
	local closed = m.Soon or not props.open
	local n = #m.Lines
	local st = props.state -- Unlock.State of the map's first start (locked, buyable map)
	return e(Plate, {
		name = "Map" .. m.Zone,
		size = UDim2.fromOffset(LEFT_W, CARD_H),
		fill = th.sky,
		edge = th.edge,
		thickness = 4,
		corner = 22,
		dots = 130,
		hover = 1.02,
		onActivated = props.onSelect,
	}, {
		Ring = props.selected and e(RoundGlow, { color = Theme.Windows.Play.Glow, thickness = 6, corner = 22, zIndex = 7 }) or nil,
		Burst = props.burst and e(Unlock.Burst, { corner = 22, lockPosition = UDim2.fromOffset(LEFT_W - 91, 71), lockSize = 70 }) or nil,
		Mini = e(Ridge, {
			theme = m.Theme,
			w = 150,
			h = 110,
			corner = 14,
			dim = closed,
			position = UDim2.fromOffset(LEFT_W - 150 - 16, 16),
			zIndex = 3,
		}),
		Name = e(StrokeText, {
			text = m.Name,
			textSize = 40,
			scaled = true,
			thickness = 3,
			stroke = th.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LEFT_W - 190, 46),
			position = UDim2.fromOffset(18, 16),
			zIndex = 4,
		}),
		Sub = e(StrokeText, {
			text = m.Sub,
			textSize = 20,
			scaled = true,
			thickness = 2,
			stroke = th.edge,
			wrapped = true,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LEFT_W - 190, 40),
			position = UDim2.fromOffset(18, 62),
			zIndex = 4,
		}),
		Chip = not m.Soon and e("Frame", {
			Size = UDim2.fromOffset(196, 34),
			Position = UDim2.fromOffset(16, 106),
			BackgroundColor3 = th.edge,
			BackgroundTransparency = 0.25,
			ZIndex = 4,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Pins = e("Frame", { Size = UDim2.fromOffset(52, 34), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, ZIndex = 5 }, (function()
				local t = {}
				for i, l in m.Lines do
					if i > 5 then
						break
					end
					t["P" .. i] = e(DiffMark, { diff = l.Diff, size = 12, position = UDim2.fromOffset(6 + (i - 1) * 10, 17), zIndex = 6 })
				end
				return t
			end)()),
			T = e(StrokeText, {
				text = n .. " START ZONES",
				textSize = 20,
				scaled = true,
				wrapped = false, -- ui-phone-audit: «5 START ZONES» did not fit 124 px at 20 (TextFits=false)
				thickness = 2,
				stroke = th.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(124, 34),
				position = UDim2.fromOffset(66, 0),
				zIndex = 5,
			}),
		}) or nil,
		Price = not m.Soon and not props.open and st and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 24,
			position = UDim2.fromOffset(16, 161),
			anchor = Vector2.new(0, 0.5),
			zIndex = 5,
		}) or nil,
		Record = (m.Soon or props.open) and e(StrokeText, {
			text = if m.Soon then "COMING SOON" else recordText(props.record),
			textSize = 22,
			thickness = 2,
			stroke = th.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LEFT_W - 36, 30),
			position = UDim2.fromOffset(18, 146),
			zIndex = 4,
		}) or nil,
		Star = not closed and e("ImageLabel", {
			Image = Theme.Img.Star,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(34, 34),
			Position = UDim2.fromOffset(LEFT_W - 50, 144),
			ZIndex = 4,
		}) or nil,
		Lock = closed and e("ImageLabel", {
			Image = Theme.Img.Lock,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(70, 70),
			Position = UDim2.fromOffset(LEFT_W - 91, 71),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 6,
		}) or nil,
	})
end

-- map strip: big ridge + numbered pins (one per start zone, left → right); tap a pin = select that start
local function Strip(props)
	local m = props.map
	local pins = {}
	local n = #m.Lines
	for i, l in m.Lines do
		local sel = l.Id == props.line
		local x = RIGHT_W * i / (n + 1)
		pins["Pin" .. i] = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(84, STRIP_H),
			Position = UDim2.fromOffset(x, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 8,
			[React.Event.Activated] = function()
				props.onSelect(l.Id)
			end,
		}, {
			Stem = e("Frame", {
				Size = UDim2.fromOffset(4, 30),
				Position = UDim2.new(0.5, 0, 0, if sel then 72 else 70),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 8,
			}),
			Mark = e(DiffMark, { diff = l.Diff, n = i, size = if sel then 58 else 42, position = UDim2.new(0.5, 0, 0, if sel then 44 else 50), zIndex = 9 }),
			Lock = props.locked and props.locked[l.Id] and e(Unlock.PinLock, { position = UDim2.new(0.5, 22, 0, if sel then 22 else 30), zIndex = 11 }) or nil,
			Ring = sel and e("Frame", {
				Size = UDim2.fromOffset(72, 72),
				Position = UDim2.new(0.5, 0, 0, 44),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 8,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				G = e(RoundGlow, { color = Color3.new(1, 1, 1), thickness = 4, corner = 36 }),
			}) or nil,
		})
	end
	return e("Frame", { Size = UDim2.fromOffset(RIGHT_W, STRIP_H), Position = props.position, BackgroundTransparency = 1 }, {
		Ridge = e(Ridge, {
			theme = m.Theme,
			w = RIGHT_W,
			h = STRIP_H,
			corner = 18,
			peaks = { { 0.12, 0.55, 0.55 }, { 0.32, 0.8, 0.7 }, { 0.55, 0.98, 0.8 }, { 0.78, 0.75, 0.65 }, { 0.95, 0.5, 0.5 } },
			position = UDim2.fromOffset(0, 0),
		}),
		Rim = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
			S = e("UIStroke", { Color = (Theme.Maps[m.Theme] or Theme.Maps.Peak).edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
		Pins = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, pins),
	})
end

local function LineRow(props)
	local l = props.line
	local sel = props.selected
	local st = props.state
	local locked = st ~= nil and not st.open
	return e(Plate, {
		name = "Line" .. props.index,
		size = UDim2.fromOffset(RIGHT_W, ROW_H),
		fill = if sel and not locked then Theme.Section.Green.Card else Theme.Windows.Play.Panel,
		edge = if sel then rgb(25, 80, 25) else Theme.Windows.Play.Edge,
		thickness = 3,
		corner = 16,
		dots = 110,
		hover = 1.015,
		press = 0.97,
		onActivated = props.onSelect,
		disabled = props.disabled,
	}, {
		Ring = sel and e(RoundGlow, { color = Theme.Windows.Play.Glow, thickness = 4, corner = 16, zIndex = 7 }) or nil,
		Burst = props.burst and e(Unlock.Burst, { corner = 16, lockPosition = UDim2.fromOffset(RIGHT_W - 120, ROW_H / 2), lockSize = 40, textSize = 34 }) or nil,
		Mark = e(DiffMark, { diff = l.Diff, n = props.index, size = 44, position = UDim2.fromOffset(40, ROW_H / 2), zIndex = 4 }),
		Name = e(StrokeText, {
			text = l.Name,
			textSize = 34,
			thickness = 2.5,
			color = if locked then Theme.Text.Muted else nil,
			stroke = if sel and not locked then rgb(20, 70, 20) else Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(300, ROW_H),
			position = UDim2.fromOffset(78, 0),
			zIndex = 4,
		}),
		Rec = l.Recommended and not locked and e(Plate, {
			size = UDim2.fromOffset(168, 32),
			position = UDim2.fromOffset(RIGHT_W - 330, ROW_H / 2),
			anchor = Vector2.new(0, 0.5),
			fill = Theme.Hud.Gold.fill,
			edge = Theme.Hud.Gold.edge,
			thickness = 2.5,
			corner = 16,
			dots = false,
			zIndex = 4,
		}, {
			T = e(StrokeText, { text = "RECOMMENDED", textSize = 18, thickness = 2, stroke = Theme.Hud.Gold.edge, zIndex = 5 }),
		}) or nil,
		Price = locked and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 26,
			position = UDim2.fromOffset(RIGHT_W - 18, ROW_H / 2),
			zIndex = 5,
		}) or nil,
		Diff = not locked and e(StrokeText, {
			text = Cfg.DiffName[l.Diff] or "",
			textSize = 22,
			thickness = 2,
			color = (Theme.Diff[l.Diff] or Theme.Diff.green).color:Lerp(Color3.new(1, 1, 1), 0.45),
			stroke = Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(130, ROW_H),
			position = UDim2.fromOffset(RIGHT_W - 150, 0),
			zIndex = 4,
		}) or nil,
	})
end

-- the GO slot: GO! (start open) / UNLOCK [cash] price (next in order, level ok, enough Cash) / grey with a toast why
local function GoButton(props)
	local st, line = props.state, props.line
	local x = RIGHT_X + RIGHT_W - 160
	if st.open then
		return e(ActionButton, {
			look = "buy",
			text = "GO!",
			size = UDim2.fromOffset(300, 96),
			position = UDim2.fromOffset(RIGHT_X + RIGHT_W - 150, props.y),
			textSize = 60,
			corner = 24,
			shine = true,
			disabled = line == nil,
			popKey = props.popKey,
			onActivated = function()
				props.onGo()
			end,
		})
	end
	local can = st.isNext and st.levelOk and st.cashOk
	local text, icon = "LOCKED", nil
	if st.isNext and not st.levelOk then
		text = "LVL " .. tostring(st.level)
	elseif st.isNext then
		text = Style.Commas(st.price)
		icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(48, 48), LayoutOrder = 1, ZIndex = 3 })
	end
	return e(React.Fragment, nil, {
		Cap = st.isNext and e(StrokeText, {
			text = if st.index == 1 then "UNLOCK MAP" else "UNLOCK",
			textSize = 22,
			thickness = 2,
			color = if can then Theme.Windows.Play.Title else Theme.Text.Muted,
			size = UDim2.fromOffset(320, 26),
			position = UDim2.fromOffset(x, props.y - 62),
			anchor = Vector2.new(0.5, 0.5),
		}) or nil,
		Btn = e(ActionButton, {
			look = if can then "buy" else "locked",
			text = text,
			icon = icon,
			size = UDim2.fromOffset(320, 96),
			position = UDim2.fromOffset(x, props.y),
			textSize = 46,
			corner = 24,
			shine = can,
			popKey = props.popKey,
			onActivated = function()
				if can then
					props.onAsk()
				elseif not st.isNext then
					Toast.show(("Unlock %s first"):format(st.nextName or "the previous start"), "bad")
				elseif not st.levelOk then
					Toast.show(("Reach level %d to unlock"):format(st.level or 1), "bad")
				else
					Toast.show(("Need %s more Cash"):format(Style.Commas(st.need)), "bad")
				end
			end,
		}),
	})
end

local function Body(props)
	local data = useStore()
	local maps = Cfg.Maps
	local z0, l0 = props.zone, props.line
	if not z0 then
		z0, l0 = Bridge.Run.LastStart()
	end
	local zone, setZone = React.useState(z0 or 1)
	local picks, setPicks = React.useState(function()
		local t = {}
		for _, m in maps do
			t[m.Zone] = Cfg.Recommended(m.Zone)
		end
		if z0 and l0 and Cfg.Line(z0, l0) then
			t[z0] = l0
		end
		return t
	end)
	local confirm, setConfirm = React.useState(function() -- args.confirm (stories / deep links): open the dialog at once
		return if props.confirm and z0 then { zone = z0, line = l0 or Cfg.Recommended(z0) } else nil
	end)
	local burst, setBurst = React.useState(nil :: { zone: number, line: string, key: number }?)
	local map = Cfg.Map(zone) or maps[1]
	local line = picks[zone]
	local lineCfg = line and Cfg.Line(zone, line)
	local _ = data

	-- play_unlocks: the server confirmed a purchase → burst on that row (and the map card for a map's first start)
	useSignal(Bridge.Store.ShopReply, function(r)
		if r.action ~= "UnlockStart" then
			return
		end
		setConfirm(nil)
		local z, l = tostring(r.id or ""):match("^(%d+):(%w+)$")
		if r.ok and z then
			setBurst({ zone = tonumber(z), line = l, key = os.clock() })
		end
	end)
	React.useEffect(function()
		if not burst then
			return nil
		end
		local alive = true
		task.delay(1.1, function()
			if alive then
				setBurst(nil)
			end
		end)
		return function()
			alive = false
		end
	end, { burst })

	local function selectLine(id)
		local t = table.clone(picks)
		t[zone] = id
		setPicks(t)
	end

	local kids = {}
	for i, m in maps do
		local first = Bridge.Cfg.Economy.StartUnlocks and Bridge.Cfg.Economy.StartUnlocks[m.Zone]
		kids["M" .. m.Zone] = e(FadeIn, {
			size = UDim2.fromOffset(LEFT_W, CARD_H),
			position = UDim2.fromOffset(LEFT_X, TOP + (i - 1) * (CARD_H + CARD_GAP)),
			index = i,
			pad = 14,
			dx = -18,
			dy = 0,
		}, {
			Card = e(MapCard, {
				map = m,
				open = Bridge.Store.Unlocked(m.Zone),
				state = first and first[1] and Unlock.State(m.Zone, first[1].Line) or nil,
				selected = m.Zone == zone,
				burst = burst and burst.zone == m.Zone and Bridge.Cfg.Economy.StartIndex(m.Zone, burst.line) == 1 and burst.key or nil,
				record = Bridge.Store.Record(m.Zone),
				onSelect = function()
					setZone(m.Zone)
				end,
			}),
		})
	end
	-- right side: header text, strip, rows, GO
	kids.Head = e(StrokeText, {
		text = map.Name,
		textSize = 48,
		scaled = true,
		thickness = 3,
		color = Theme.Windows.Play.Title,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(RIGHT_W - 120, 52),
		position = UDim2.fromOffset(RIGHT_X, 22),
	})
	kids.HeadSub = e(StrokeText, {
		text = if map.Soon then "New mountain is on its way" else (#map.Lines .. " START ZONES  ·  unlock them with Cash"),
		textSize = 24,
		thickness = 2,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(RIGHT_W - 120, 30),
		position = UDim2.fromOffset(RIGHT_X, 74),
	})
	if map.Soon then
		kids.Soon = e(Panel, {
			size = UDim2.fromOffset(RIGHT_W, 520),
			position = UDim2.fromOffset(RIGHT_X, TOP),
			fill = Theme.Windows.Play.Panel,
			edge = Theme.Windows.Play.Edge,
		}, {
			Strip = e(Ridge, { theme = map.Theme, w = RIGHT_W - 40, h = 300, dim = true, position = UDim2.fromOffset(20, 20) }),
			Lock = e("ImageLabel", {
				Image = Theme.Img.Lock,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(130, 130),
				Position = UDim2.fromOffset(RIGHT_W / 2, 170),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 5,
			}),
			T = e(StrokeText, { text = "COMING SOON", textSize = 54, thickness = 3.5, size = UDim2.fromOffset(RIGHT_W, 70), position = UDim2.fromOffset(0, 360) }),
			T2 = e(StrokeText, { text = "Ride PEAK and SUNSET PINES for now", textSize = 26, color = Theme.Text.Muted, thickness = 2, size = UDim2.fromOffset(RIGHT_W, 40), position = UDim2.fromOffset(0, 430) }),
		})
		return e(React.Fragment, nil, kids)
	end
	local states, locked = {}, {}
	for _, l in map.Lines do
		states[l.Id] = Unlock.State(zone, l.Id)
		locked[l.Id] = not states[l.Id].open
	end
	kids.Strip = e(FadeIn, {
		size = UDim2.fromOffset(RIGHT_W, STRIP_H),
		position = UDim2.fromOffset(RIGHT_X, TOP),
		index = 2,
		appearKey = zone,
		pad = 8,
	}, {
		S = e(Strip, { map = map, line = line, locked = locked, onSelect = selectLine }),
	})
	local rowsTop = TOP + STRIP_H + 14
	for i, l in map.Lines do
		kids["L" .. i] = e(FadeIn, {
			size = UDim2.fromOffset(RIGHT_W, ROW_H),
			position = UDim2.fromOffset(RIGHT_X, rowsTop + (i - 1) * (ROW_H + ROW_GAP)),
			index = 2 + i,
			appearKey = zone,
			stagger = 0.04,
			pad = 10,
		}, {
			Row = e(LineRow, {
				line = l,
				index = i,
				state = states[l.Id],
				selected = l.Id == line,
				burst = burst and burst.zone == zone and burst.line == l.Id and burst.key or nil,
				onSelect = function()
					selectLine(l.Id)
				end,
			}),
		})
	end
	local st = line and states[line] or { open = false, isNext = false, levelOk = true, cashOk = true, price = 0 }
	local goY = rowsTop + #map.Lines * (ROW_H + ROW_GAP) + 8 + 48
	kids.Pick = e(StrokeText, {
		text = if not lineCfg then ""
			elseif st.open then (map.Name .. "  ·  " .. lineCfg.Name)
			elseif st.isNext then ("Unlock  " .. lineCfg.Name)
			else ("Unlock " .. (st.nextName or "the previous start") .. " first"),
		textSize = 26,
		scaled = true,
		thickness = 2,
		color = if st.open then nil else Theme.Text.Muted,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(RIGHT_W - 360, 40),
		position = UDim2.fromOffset(RIGHT_X + 6, goY - 20),
	})
	kids.Go = e(GoButton, {
		state = st,
		line = line,
		y = goY,
		popKey = (line or "") .. (if st.open then "open" else "locked"),
		onGo = function()
			props.onGo(zone, line)
		end,
		onAsk = function()
			setConfirm({ zone = zone, line = line })
		end,
	})
	if confirm and confirm.zone == zone then
		local c = Cfg.Line(confirm.zone, confirm.line)
		local cs = Unlock.State(confirm.zone, confirm.line)
		kids.Confirm = e(Unlock.Confirm, {
			title = if cs.index == 1 then "UNLOCK MAP?" else "UNLOCK START?",
			name = if cs.index == 1 then map.Name else (c and c.Name or confirm.line),
			sub = if cs.index == 1 then ("with " .. (c and c.Name or "") .. " start") else map.Name,
			price = cs.price,
			onNo = function()
				setConfirm(nil)
			end,
			onYes = function()
				Bridge.Run.UnlockStart(confirm.zone, confirm.line)
			end,
		})
	end
	return e(React.Fragment, nil, kids)
end

local function Play(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Play",
		title = "PLAY",
		icon = Theme.Img.Star,
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Play")
		end,
	}, {
		Body = e(Body, {
			zone = args.zone,
			line = args.line,
			confirm = args.confirm,
			onGo = function(zone, line)
				windows.close("Play")
				Bridge.Run.PlayStart(zone, line)
			end,
		}),
	})
end

return Play
