--!nonstrict
-- Daily (Snowboard ui 09.11, = Kart DailyRewards window): 7-day login streak. Pink → orange accent (Theme.Windows.
-- DailyRewards look). Days 1–6 in a 3 × 2 grid of tiles, day 7 = tall gold tile (1,200). Tile states: claimed (green
-- tick, dimmed), today (glowing ring, bounces), future (plain). STREAK pill + big CLAIM (the one shine) or
-- «COME BACK IN hh:mm:ss». Data: Store.Data.dailyStreak / dailyNextAt (Bridge.Daily mirrors EconomyService.DailyState);
-- CLAIM → RunClient.ClaimDaily, reply → toast + Cash pulse.
-- v12 (Daniil 12.11): tile colour by reward type like the rest of the UI — Cash = green (Theme.Section.Green, as the
-- Cash cards of the shops), board = its rarity (Style.RarityFill). Day 7 = board EconomyConfig.Daily.Boards[7]
-- («Golden Week», Legendary): BoardView preview + LEGENDARY plate; already owned → «+50,000» Cash instead (server).
-- No model in Assets.Boards yet → BoardView draws its Part placeholder (no errors).
-- ui v13 (Daniil 17.11): days 2 / 4 / 6 = free case x1 (EconomyConfig.Daily.Cases → CaseConfig Icon + «GEAR CASE»),
-- tile colour = the case's rarity look as in Playtime (Gear Epic, Style Legendary, Secret Secret).
-- Props (from App): args, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local FadeIn = require(ui.components.FadeIn)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useClock = require(ui.hooks.useClock)
local useFx = require(ui.hooks.useFx)
local BoardView = require(ui.components.BoardView)
local ClaimSfx = require(ui.util.ClaimSfx)

local e = React.createElement
local rgb = Color3.fromRGB
local A = Theme.Windows.DailyRewards
local TILE = Vector2.new(228, 196)
local GAP, TOP = 16, 120
local BIG = Vector2.new(308, TILE.Y * 2 + GAP)

local function Ring()
	local p = useFx.pulse(0, 0.6, 1.1)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
		Ring = e("UIStroke", { Color = rgb(255, 255, 255), Thickness = 5, Transparency = p, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local CASE_RARITY = { Gear = "Epic", Style = "Legendary", Secret = "Secret" } -- = Playtime tiles

local function DayTile(props)
	local st = props.state
	local big = props.big
	local board = props.board and Bridge.Cfg.Boards.ById[props.board] or nil
	local case = not board and props.case and Bridge.Cfg.Cases.ById[props.case] or nil
	local rarity = if case then (CASE_RARITY[case.Id] or "Epic") elseif board then board.Rarity else "Legendary"
	local fill = if st == "claimed" then { rgb(170, 175, 200), rgb(120, 126, 160), rgb(80, 86, 120) }
		elseif props.board or case then Style.RarityFill(rarity)
		else Theme.Section.Green.Card
	local edge = if props.board or case then Style.RarityEdge(rarity) else Theme.Section.Green.Outline
	return e(Plate, {
		size = UDim2.fromScale(1, 1),
		fill = fill,
		edge = edge,
		thickness = 3,
		corner = 20,
		dots = 120,
		shine = st == "today",
	}, {
		Day = e(StrokeText, {
			text = "DAY " .. props.day,
			textSize = 28,
			thickness = 2.5,
			stroke = edge,
			size = UDim2.new(1, 0, 0, 34),
			position = UDim2.fromOffset(0, 10),
			zIndex = 3,
		}),
		Board = props.board and e(BoardView, {
			id = props.board,
			size = if big then UDim2.fromOffset(250, 250) else UDim2.fromOffset(120, 120),
			position = UDim2.new(0.5, 0, 0.5, if big then -20 else 4),
			anchor = Vector2.new(0.5, 0.5),
			fill = 0.85,
			diag = true,
			zIndex = 3,
		}) or nil,
		Rarity = props.board and e(Plate, {
			size = UDim2.fromOffset(if big then 200 else 150, 36),
			position = UDim2.new(0.5, 0, 0, if big then 50 else 44),
			anchor = Vector2.new(0.5, 0),
			fill = Style.RarityFill(rarity),
			edge = Style.RarityEdge(rarity),
			thickness = 2.5,
			corner = 18,
			dots = false,
			zIndex = 4,
		}, {
			T = e(StrokeText, { text = string.upper(Style.RarityName(rarity)), textSize = 22, thickness = 2, stroke = Style.RarityEdge(rarity), zIndex = 3 }),
		}) or nil,
		Icon = not props.board and e("ImageLabel", {
			Image = if case then (case.Icon or Theme.Img.Gift) elseif props.amount >= 500 then Theme.Img.CashStack else Theme.Img.Cash,
			BackgroundTransparency = 1,
			Size = if big then UDim2.fromOffset(190, 190) elseif case then UDim2.fromOffset(110, 110) else UDim2.fromOffset(96, 96),
			Position = UDim2.new(0.5, 0, 0.5, if big then -6 elseif case then 0 else 4),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ScaleType = Enum.ScaleType.Fit,
			ImageTransparency = if st == "claimed" then 0.4 else 0,
			ZIndex = 3,
		}) or nil,
		Amount = e(StrokeText, {
			-- board: its name (owned already → the Cash compensation); Cash: white on green, outline = Cash card outline
			text = if case then string.upper(case.Name)
				elseif board and not props.owned then string.upper(board.Name)
				elseif props.board then "+" .. Style.Commas(props.amount)
				else Style.Commas(props.amount),
			textSize = if big then (if board and not props.owned then 40 else 48) elseif case then 30 else 34,
			thickness = 3,
			stroke = edge,
			size = UDim2.new(1, 0, 0, if big then 54 else 40),
			position = UDim2.new(0, 0, 1, if big then -70 else -48),
			zIndex = 3,
		}),
		Tick = st == "claimed" and e(Plate, {
			size = UDim2.fromOffset(54, 54),
			position = UDim2.new(1, -10, 0, 10),
			anchor = Vector2.new(1, 0),
			fill = Theme.Hud.Green.fill,
			edge = Theme.Hud.Green.edge,
			thickness = 3,
			corner = 27,
			dots = false,
			zIndex = 5,
		}, {
			T = e(StrokeText, { text = "OK", textSize = 22, thickness = 2, stroke = Theme.Hud.Green.edge, zIndex = 3 }),
		}) or nil,
		Ring = st == "today" and e(Ring) or nil,
	})
end

local function ComeBack(props)
	local now = useClock.use()
	local left = math.max(0, props.nextAt - now)
	return e(ActionButton, {
		look = "equipped",
		text = "COME BACK IN " .. useClock.hms(left),
		size = UDim2.fromOffset(440, 84),
		position = UDim2.fromOffset(580, 616),
		textSize = 28,
		corner = 20,
		disabled = true,
	})
end

local function Body()
	local data = useStore()
	local now = useClock.use()
	local d = Bridge.Daily(now)
	local rewards = Bridge.Cfg.Economy.Daily.Rewards
	local streak = if d.ready then d.day - 1 else d.streak % #rewards
	if not d.ready and streak == 0 and d.streak > 0 then
		streak = #rewards -- day 7 claimed today: the whole week shows claimed until tomorrow
	end
	local tiles = {}
	local boardDays = Bridge.Cfg.Economy.Daily.Boards or {}
	local caseDays = Bridge.Cfg.Economy.Daily.Cases or {}
	for i, amount in rewards do
		local boardId = boardDays[i]
		local st = if i <= streak then "claimed" elseif i == streak + 1 and d.ready then "today" else "future"
		local big = i == #rewards
		local pos, size
		if big then
			pos, size = UDim2.fromOffset(30 + 3 * (TILE.X + GAP), TOP), BIG
		else
			local col, row = (i - 1) % 3, (i - 1) // 3
			pos, size = UDim2.fromOffset(30 + col * (TILE.X + GAP), TOP + row * (TILE.Y + GAP)), TILE
		end
		tiles["Day" .. i] = e(FadeIn, { size = UDim2.fromOffset(size.X, size.Y), position = pos, index = i, pad = 16, stagger = 0.05 }, {
			Tile = e(DayTile, { day = i, amount = amount, state = st, big = big, board = boardId, case = caseDays[i], owned = boardId ~= nil and Bridge.Store.Owns(boardId) }),
		})
	end
	tiles.Streak = e(FadeIn, { size = UDim2.fromOffset(300, 60), position = UDim2.fromOffset(30, 586), index = 8 }, {
		Pill = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Color.InkDeep, BackgroundTransparency = 0.3 }, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = A.Glow, Thickness = 2.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Flame = e("ImageLabel", {
				Image = Theme.Img.Flame,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(36, 36),
				Position = UDim2.new(0, 16, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 3,
			}),
			Label = e(StrokeText, {
				text = ("STREAK  %d / %d"):format(streak, #rewards),
				textSize = 28,
				color = A.Title,
				thickness = 2.5,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(1, -68, 1, 0),
				position = UDim2.fromOffset(60, 0),
			}),
		}),
	})
	tiles.Hint = e(StrokeText, {
		text = "Come back every day - miss two and the streak starts over",
		textSize = 24, -- ui-phone-audit: 20 was ~8.5 pt on a phone
		color = Theme.Text.Muted,
		thickness = 1.5,
		xAlign = Enum.TextXAlignment.Right,
		wrapped = true,
		size = UDim2.fromOffset(290, 84),
		position = UDim2.fromOffset(1070, 616),
		anchor = Vector2.new(1, 0.5),
	})
	tiles.Claim = if not data
		then nil
		elseif d.ready then e(ActionButton, {
			look = "buy",
			text = "CLAIM",
			size = UDim2.fromOffset(340, 84),
			position = UDim2.fromOffset(580, 616),
			textSize = 44,
			corner = 22,
			shine = true,
			onActivated = function()
				ClaimSfx.play("ClaimDaily") -- fix-1119: «ding» on the press, not after the server reply
				Bridge.Run.ClaimDaily()
			end,
		})
		else e(ComeBack, { nextAt = data.dailyNextAt })
	return e(React.Fragment, nil, tiles)
end

local function Daily(props)
	local windows = useWindows()
	return e(Window, {
		id = "DailyRewards",
		icon = Theme.Img.Daily,
		title = "DAILY",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Daily")
		end,
	}, {
		Body = e(Body),
	})
end

return Daily
