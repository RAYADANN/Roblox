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
-- ui v13 (17.11, Daniil «меню PLAY перегружено информацией»): cleaner and bigger — map card = name + mini ridge (icon) +
--   lock / price only (no Sub line, «N START ZONES» chip, record, star); start row = number + name + lock/price (no
--   EASY/MEDIUM/HARD, no RECOMMENDED pill); no header sub line; the line above GO only for «Unlock X first».
-- play menu clean (18.11, Daniil «векторная графика кодом считывается как ИИ»): removed every code-drawn ornament —
--   the map strip (ridge + numbered pins), the mini ridge on map cards, the ski-trail marks (circle / square / diamond)
--   on rows, the crawling-dot pattern on cards / rows / SOON panel. Kept: names, LVL / lock / price tags, COMING SOON,
--   selection ring, UNLOCKED! burst, GO / UNLOCK. Rows start right under the header; cards 150 high; window 1180 × 680.
--   Onboarding finds rows / GO by name (Line%d, GoButton) — unchanged.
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
local useDataReady = require(ui.hooks.useDataReady)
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
local CARD_H, CARD_GAP = 150, 16
local ROW_H, ROW_GAP = 72, 8

local RoundGlow = Unlock.RoundGlow

local function MapCard(props)
	local m = props.map
	local th = Theme.Maps[m.Theme] or Theme.Maps.Peak
	local closed = m.Soon or not props.open
	local st = props.state -- Unlock.State of the map's first start (locked, buyable map)
	return e(Plate, {
		name = "Map" .. m.Zone,
		size = UDim2.fromOffset(LEFT_W, CARD_H),
		fill = th.sky,
		edge = th.edge,
		thickness = 4,
		corner = 22,
		dots = false, -- play menu clean: no ornament pattern
		hover = 1.02,
		onActivated = props.onSelect,
	}, {
		Ring = props.selected and e(RoundGlow, { color = Theme.Windows.Play.Glow, thickness = 6, corner = 22, zIndex = 7 }) or nil,
		Burst = props.burst and e(Unlock.Burst, { corner = 22, lockPosition = UDim2.fromOffset(LEFT_W - 60, 58), lockSize = 64 }) or nil,
		-- ui v13: the name is the card — big, up to 2 lines, centred in the space left of the mini ridge
		Name = e(StrokeText, {
			text = m.Name,
			textSize = 52,
			scaled = true,
			wrapped = true,
			thickness = 3.5,
			stroke = th.edge,
			xAlign = Enum.TextXAlignment.Left,
			yAlign = Enum.TextYAlignment.Center,
			size = UDim2.fromOffset(LEFT_W - (if closed then 120 else 40), if closed then 96 else CARD_H - 20),
			position = UDim2.fromOffset(20, 10),
			zIndex = 4,
		}),
		Price = not m.Soon and not props.open and st and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 24,
			position = UDim2.fromOffset(16, CARD_H - 30),
			anchor = Vector2.new(0, 0.5),
			zIndex = 5,
		}) or nil,
		Soon = m.Soon and e(StrokeText, {
			text = "COMING SOON",
			textSize = 24,
			thickness = 2,
			stroke = th.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LEFT_W - 36, 30),
			position = UDim2.fromOffset(20, CARD_H - 44),
			zIndex = 4,
		}) or nil,
		Lock = closed and e("ImageLabel", {
			Image = Theme.Img.Lock,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(64, 64),
			Position = UDim2.fromOffset(LEFT_W - 60, 58),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 6,
		}) or nil,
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
		dots = false, -- play menu clean: no ornament pattern
		hover = 1.015,
		press = 0.97,
		onActivated = props.onSelect,
		disabled = props.disabled,
	}, {
		Ring = sel and e(RoundGlow, { color = Theme.Windows.Play.Glow, thickness = 4, corner = 16, zIndex = 7 }) or nil,
		Burst = props.burst and e(Unlock.Burst, { corner = 16, lockPosition = UDim2.fromOffset(RIGHT_W - 120, ROW_H / 2), lockSize = 40, textSize = 34 }) or nil,
		Name = e(StrokeText, {
			text = l.Name,
			textSize = 38,
			thickness = 3,
			color = if locked then Theme.Text.Muted else nil,
			stroke = if sel and not locked then rgb(20, 70, 20) else Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(RIGHT_W - 330, ROW_H),
			position = UDim2.fromOffset(26, 0),
			zIndex = 4,
		}),
		Price = locked and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 26,
			position = UDim2.fromOffset(RIGHT_W - 18, ROW_H / 2),
			zIndex = 5,
		}) or nil,
	})
end

-- the GO slot: GO! (start open) / UNLOCK [cash] price (next in order, level ok, enough Cash) / grey with a toast why
local function GoButton(props)
	local st, line = props.state, props.line
	local x = RIGHT_X + RIGHT_W - 160
	local ready = useDataReady() -- loading-dataready: no profile yet → GO grey «LOADING...»
	if st.open then
		return e(ActionButton, {
			name = "GoButton", -- onboarding v3: the newcomer spotlight finds GO! by this name
			look = if ready then "buy" else "locked",
			text = if ready then "GO!" else "LOADING...",
			size = UDim2.fromOffset(300, 96),
			position = UDim2.fromOffset(RIGHT_X + RIGHT_W - 150, props.y),
			textSize = if ready then 60 else 40,
			corner = 24,
			shine = not props.going and ready,
			disabled = line == nil or props.going == true or not ready, -- run_start_speed: после GO — без второго нажатия
			popKey = props.popKey,
			onActivated = function()
				if ready then
					props.onGo()
				end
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
	local going, setGoing = React.useState(false) -- run_start_speed: GO нажата (окно закрывается)
	local map = Cfg.Map(zone) or maps[1]
	local line = picks[zone]
	local lineCfg = line and Cfg.Line(zone, line)
	local _ = data
	React.useEffect(function() -- окно может остаться смонтированным: GO снова доступна через 2 с
		if not going then
			return nil
		end
		local alive = true
		task.delay(2, function()
			if alive then
				setGoing(false)
			end
		end)
		return function()
			alive = false
		end
	end, { going })
	-- run_start_speed: выбранная линия → сервер заранее прогружает её точку старта (PlayPrep), GO стартует сразу
	React.useEffect(function()
		if line and Bridge.Run.PlayPrep then
			Bridge.Run.PlayPrep(zone, line)
		end
		return nil
	end, { zone, line } :: { any })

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
		textSize = 60,
		scaled = true,
		thickness = 3.5,
		color = Theme.Windows.Play.Title,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(RIGHT_W - 120, 66),
		position = UDim2.fromOffset(RIGHT_X, 36),
	})
	if map.Soon then
		kids.Soon = e(Panel, {
			size = UDim2.fromOffset(RIGHT_W, 400),
			position = UDim2.fromOffset(RIGHT_X, TOP),
			fill = Theme.Windows.Play.Panel,
			edge = Theme.Windows.Play.Edge,
			dots = false,
		}, {
			Lock = e("ImageLabel", {
				Image = Theme.Img.Lock,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(120, 120),
				Position = UDim2.fromOffset(RIGHT_W / 2, 150),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 5,
			}),
			T = e(StrokeText, { text = "COMING SOON", textSize = 54, thickness = 3.5, size = UDim2.fromOffset(RIGHT_W, 70), position = UDim2.fromOffset(0, 240) }),
		})
		return e(React.Fragment, nil, kids)
	end
	local states = {}
	for _, l in map.Lines do
		states[l.Id] = Unlock.State(zone, l.Id)
	end
	local rowsTop = TOP
	for i, l in map.Lines do
		kids["L" .. i] = e(FadeIn, {
			size = UDim2.fromOffset(RIGHT_W, ROW_H),
			position = UDim2.fromOffset(RIGHT_X, rowsTop + (i - 1) * (ROW_H + ROW_GAP)),
			index = 1 + i,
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
		text = if not lineCfg or st.open or st.isNext then ""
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
		going = going,
		y = goY,
		popKey = (line or "") .. (if st.open then "open" else "locked"),
		onGo = function()
			if going then
				return
			end
			setGoing(true)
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
		-- play menu clean: the window got shorter (680) → on a phone fit to its own size (≈ ×1.2 bigger rows)
		phoneFit = Theme.Windows.Play.Size,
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
