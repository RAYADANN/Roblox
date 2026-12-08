--!nonstrict
-- RaceResults (ui play-race 14.11, GDD «Финиш: таблица мест, время, лучшее время»): the race results window (same
-- frame as Results: title plate, dim, scale-in). Gold accent (Theme.Windows.RaceResults).
--   left   — table of places: badge, rider (+BOT), time / DNF, Cash reward; my row highlighted
--   right  — my place big (crown for the 1st), my time + best time (NEW BEST! pill), rewards: place Cash, trick bonus,
--            XP (numbers tick up)
--   bottom — RACE AGAIN (the shine) · FREERIDE · LOBBY
-- Props: result (RaceFinish of net.zap: results[{slot, place, userId, name, bot, finished, time, cash, xp, trickBonus}],
--   myCash, myXp, bestTime, newBest), mySlot, visible, onClosed, onAgain, onFreeride, onLobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Window = require(ui.components.Window)
local Plate = require(ui.components.Plate)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local CountUp = require(ui.components.CountUp)
local R = require(script.Parent.RaceStyle)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local W = Vector2.new(1180, 760)
local TOP = 124
local LX, LW = 40, 700
local RX = LX + LW + 20 -- 760
local RW = 1140 - RX -- 380
local ROW_H, ROW_GAP = 46, 4
local BTN_Y = 718

local function Row(props)
	local s = props.s
	local look = R.PlaceLook(s.place)
	local me = props.me
	return e(Plate, {
		size = UDim2.fromOffset(LW, ROW_H),
		fill = if me then H.Ice.fill else H.Dark.fill,
		edge = if me then Color3.new(1, 1, 1) else H.Dark.edge,
		edgeT = if me then 0 else 0.7,
		thickness = if me then 3 else 2,
		corner = 14,
		dots = if me then 110 else false,
	}, {
		Badge = e(Plate, { size = UDim2.fromOffset(70, ROW_H - 8), position = UDim2.fromOffset(4, 4), fill = look.fill, edge = look.edge, thickness = 2, corner = 11, dots = false, zIndex = 4 }, {
			T = e(StrokeText, { text = if s.finished then R.Ordinal(s.place or 0) else "-", textSize = 24, thickness = 2, stroke = look.edge, zIndex = 5 }),
		}),
		Name = e(StrokeText, {
			text = s.name or "?",
			textSize = 26,
			scaled = true,
			thickness = 2,
			stroke = if me then H.Ice.edge else Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(300, ROW_H),
			position = UDim2.fromOffset(90, 0),
			zIndex = 4,
		}),
		Bot = s.bot and e("Frame", { Size = UDim2.fromOffset(46, 22), Position = UDim2.fromOffset(398, ROW_H / 2), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = rgb(120, 130, 160), ZIndex = 4 }, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			T = e(StrokeText, { text = "BOT", textSize = 15, thickness = 1.5, zIndex = 5 }),
		}) or nil,
		Time = e(StrokeText, {
			text = if s.finished then R.Time(s.time) else "DNF",
			textSize = 26,
			thickness = 2,
			color = if s.finished then Color3.new(1, 1, 1) else Theme.Ride.Warn,
			stroke = if me then H.Ice.edge else Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(120, ROW_H),
			position = UDim2.fromOffset(450, 0),
			zIndex = 4,
		}),
		Cash = (s.cash or 0) > 0 and e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(588, (ROW_H - 28) / 2), ZIndex = 4 }) or nil,
		CashT = e(StrokeText, {
			text = if (s.cash or 0) > 0 then Style.Commas(s.cash) else "-",
			textSize = 24,
			thickness = 2,
			color = H.Money.text,
			stroke = H.Money.stroke,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(84, ROW_H),
			position = UDim2.fromOffset(620, 0),
			zIndex = 4,
		}),
	})
end

local function Body(props)
	local res = props.result or {}
	local rows = table.clone(res.results or {})
	table.sort(rows, function(a, b)
		local pa = if a.finished then (a.place or 99) else 100 + (a.place or 0)
		local pb = if b.finished then (b.place or 99) else 100 + (b.place or 0)
		return pa < pb
	end)
	local mine
	for _, s in rows do
		if s.slot == props.mySlot then
			mine = s
		end
	end
	mine = mine or { place = 0, finished = false, cash = res.myCash, xp = res.myXp, trickBonus = 0 }
	local look = R.PlaceLook(if mine.finished then mine.place else nil)
	local kids = {
		Head = e(StrokeText, { text = "PLACE          RIDER", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(400, 26), position = UDim2.fromOffset(LX + 8, TOP), zIndex = 3 }),
		HeadT = e(StrokeText, { text = "TIME", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(120, 26), position = UDim2.fromOffset(LX + 450, TOP), zIndex = 3 }),
		HeadC = e(StrokeText, { text = "CASH", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(84, 26), position = UDim2.fromOffset(LX + 600, TOP), zIndex = 3 }),
	}
	for i, s in rows do
		if i > 10 then
			break
		end
		kids["R" .. i] = e(FadeIn, {
			size = UDim2.fromOffset(LW, ROW_H),
			position = UDim2.fromOffset(LX, TOP + 32 + (i - 1) * (ROW_H + ROW_GAP)),
			index = i,
			stagger = 0.05,
			dx = -16,
			dy = 0,
			pad = 8,
		}, { C = e(Row, { s = s, me = s.slot == props.mySlot }) })
	end
	-- my place
	kids.Mine = e(FadeIn, { size = UDim2.fromOffset(RW, 226), position = UDim2.fromOffset(RX, TOP), index = 1, dx = 18, dy = 0, pad = 14 }, {
		C = e(Plate, { size = UDim2.fromOffset(RW, 226), fill = Theme.Windows.RaceResults.Panel, edge = look.edge, thickness = 3.5, corner = 24, dots = 130 }, {
			L = e(StrokeText, { text = if mine.finished then "YOU FINISHED" else "DID NOT FINISH", textSize = 24, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(RW, 30), position = UDim2.fromOffset(0, 14), zIndex = 4 }),
			Crown = mine.finished and mine.place == 1 and e("ImageLabel", { Image = Theme.Img.Crown, BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(RW / 2, 50), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 5 }) or nil,
			P = e(StrokeText, {
				text = if mine.finished then R.Ordinal(mine.place) else "DNF",
				textSize = 110,
				thickness = 6,
				gradient = Theme.Seq(look.fill),
				stroke = look.edge,
				size = UDim2.fromOffset(RW, 120),
				position = UDim2.fromOffset(0, if mine.finished and mine.place == 1 then 92 else 62),
				zIndex = 4,
			}),
			Of = e(StrokeText, { text = ("of %d riders"):format(#rows), textSize = 24, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(RW, 28), position = UDim2.fromOffset(0, 190), zIndex = 4 }),
		}),
	})
	-- my time
	kids.Time = e(FadeIn, { size = UDim2.fromOffset(RW, 120), position = UDim2.fromOffset(RX, TOP + 242), index = 2, dx = 18, dy = 0, pad = 14 }, {
		C = e(Plate, { size = UDim2.fromOffset(RW, 120), fill = H.Dark.fill, edge = H.Dark.edge, edgeT = H.Dark.edgeT, thickness = 2.5, corner = 20, dots = false }, {
			L = e(StrokeText, { text = "YOUR TIME", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(200, 26), position = UDim2.fromOffset(20, 12), zIndex = 4 }),
			T = e(StrokeText, { text = if mine.finished then R.Time(mine.time) else "--:--.-", textSize = 50, thickness = 3, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(220, 60), position = UDim2.fromOffset(20, 40), zIndex = 4 }),
			New = res.newBest and e(Plate, { size = UDim2.fromOffset(140, 36), position = UDim2.fromOffset(RW - 16, 30), anchor = Vector2.new(1, 0.5), fill = H.Gold.fill, edge = H.Gold.edge, thickness = 2.5, corner = 18, dots = false, shine = true, zIndex = 5 }, {
				T = e(StrokeText, { text = "NEW BEST!", textSize = 20, thickness = 2, stroke = H.Gold.edge, zIndex = 6 }),
			}) or nil,
			B = e(StrokeText, {
				text = "best  " .. R.Time(res.bestTime),
				textSize = 22,
				thickness = 2,
				color = H.Gold.fill[2],
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(170, 28),
				position = UDim2.fromOffset(RW - 186, 72),
				zIndex = 4,
			}),
		}),
	})
	-- rewards
	local place = (mine.cash or res.myCash or 0) - (mine.trickBonus or 0)
	local lines = {
		{ "PLACE", math.max(0, place), Theme.Img.Cash, H.Money },
		{ "TRICKS", mine.trickBonus or 0, Theme.Img.Cash, H.Money },
		{ "XP", mine.xp or res.myXp or 0, nil, { text = Theme.LevelBar.fill[1], stroke = Theme.LevelBar.edge } },
	}
	local rk = { L = e(StrokeText, { text = "REWARDS", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(200, 26), position = UDim2.fromOffset(20, 10), zIndex = 4 }) }
	for i, l in lines do
		local y = 40 + (i - 1) * 38
		rk["N" .. i] = e(StrokeText, { text = l[1], textSize = 22, thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(140, 34), position = UDim2.fromOffset(20, y), zIndex = 4 })
		rk["I" .. i] = l[3] and e("ImageLabel", { Image = l[3], BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(RW - 186, y + 3), ZIndex = 4 }) or nil
		rk["V" .. i] = e(CountUp, {
			value = l[2],
			time = 0.8,
			delay = 0.4 + i * 0.15,
			prefix = "+",
			textSize = 28,
			thickness = 2,
			color = l[4].text,
			stroke = l[4].stroke,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(150, 34),
			position = UDim2.fromOffset(RW - 170, y),
			zIndex = 4,
		})
	end
	kids.Rewards = e(FadeIn, { size = UDim2.fromOffset(RW, 162), position = UDim2.fromOffset(RX, TOP + 242 + 136), index = 3, dx = 18, dy = 0, pad = 14 }, {
		C = e(Plate, { size = UDim2.fromOffset(RW, 162), fill = H.Dark.fill, edge = H.Dark.edge, edgeT = H.Dark.edgeT, thickness = 2.5, corner = 20, dots = false }, rk),
	})
	-- buttons
	kids.Again = e(ActionButton, {
		look = "buy",
		text = "RACE AGAIN",
		size = UDim2.fromOffset(440, 84),
		position = UDim2.fromOffset(LX + 220, BTN_Y),
		textSize = 44,
		corner = 22,
		shine = true,
		popIndex = 6,
		onActivated = props.onAgain,
	})
	kids.Freeride = e(ActionButton, {
		look = "blue",
		text = "FREERIDE",
		size = UDim2.fromOffset(300, 84),
		position = UDim2.fromOffset(LX + 440 + 20 + 150, BTN_Y),
		textSize = 38,
		corner = 22,
		popIndex = 7,
		onActivated = props.onFreeride,
	})
	kids.Lobby = e(ActionButton, {
		look = "equipped",
		text = "LOBBY",
		size = UDim2.fromOffset(1100 - 440 - 300 - 40, 84),
		position = UDim2.fromOffset(1140 - (1100 - 440 - 300 - 40) / 2, BTN_Y),
		textSize = 38,
		corner = 22,
		popIndex = 8,
		onActivated = props.onLobby,
	})
	return e(React.Fragment, nil, kids)
end

local function RaceResults(props)
	local res = props.result or {}
	local mine
	for _, s in res.results or {} do
		if s.slot == props.mySlot then
			mine = s
		end
	end
	local title = if mine and mine.finished and mine.place == 1 then "YOU WIN!" elseif mine and mine.finished then "RACE OVER" else "DNF"
	return e(Window, {
		id = "RaceResults",
		title = title,
		headerSize = 58,
		size = W,
		phoneFit = W,
		titlePlate = true,
		visible = props.visible,
		onClosed = props.onClosed,
	}, {
		Body = e(Body, {
			result = res,
			mySlot = props.mySlot,
			onAgain = props.onAgain,
			onFreeride = props.onFreeride,
			onLobby = props.onLobby,
		}),
	})
end

return RaceResults
