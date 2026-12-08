--!nonstrict
-- RaceTab (ui play-race 14.11): PLAY → RACE (the same in variants A / B / C).
--   left  — course card: DOWNHILL RACE, the FLOW line on the scheme with its gates; the two pads (QUICK / BIG RACE:
--           up to N riders, bots fill to 4 — tap = go to that pad); 3 steps «how it works»
--   right — rewards by place (RaceConfig.Rewards), your races (wins / podiums / best time = PlayerDataSync.race),
--           FIND RACE (the shine). FIND RACE / a pad → RaceStyle.FindRace(pad) = RunClient.Race.GoToPads; window closes.
-- Props: onFind(padId?) (Play/init closes the window and calls the API), stats (override for stories).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Plate = require(ui.components.Plate)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Scheme = require(script.Parent.Scheme)
local V2 = require(script.Parent.V2)
local R = require(ui.hud.Race.RaceStyle)

local e = React.createElement
local A = Theme.Windows.Play
local rgb = Color3.fromRGB

local TOP = 124
local LX, LW = 40, 650
local RX = LX + LW + 20 -- 710
local RW = 1140 - RX -- 430

local function panel(size, kids, props)
	props = props or {}
	return e(Plate, {
		size = size,
		fill = props.fill or A.Panel,
		edge = props.edge or A.Edge,
		thickness = 3,
		corner = props.corner or 22,
		dots = 130,
		hover = props.hover,
		press = props.press,
		onActivated = props.onActivated,
	}, kids)
end

local function Title(text, y, w, size)
	return e(StrokeText, {
		text = text,
		textSize = size or 26,
		thickness = 2.5,
		color = A.Title,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(w, 34),
		position = UDim2.fromOffset(24, y),
		zIndex = 5,
	})
end

local function Course()
	local line = V2.RaceLine()
	local gates = R.Gates() or V2.RaceGates
	local lines = V2.Resolve(nil)
	return panel(UDim2.fromOffset(LW, 300), {
		T = e(StrokeText, {
			text = "DOWNHILL RACE",
			textSize = 44,
			thickness = 3,
			color = Color3.new(1, 1, 1),
			stroke = Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LW - 48, 50),
			position = UDim2.fromOffset(24, 14),
			zIndex = 5,
		}),
		S = e(StrokeText, {
			text = ("%s line  ·  %d gates  ·  cut between gates any way you like"):format(line.name, gates),
			textSize = 22,
			scaled = true,
			thickness = 2,
			color = Theme.Text.Muted,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(LW - 48, 28),
			position = UDim2.fromOffset(24, 64),
			zIndex = 5,
		}),
		Map = e(Scheme, {
			w = LW - 40,
			h = 182,
			orient = "right",
			lines = lines,
			selected = line.id,
			only = line.id,
			pins = false,
			runner = true,
			gatesOn = line.id,
			gates = gates,
			corner = 16,
			position = UDim2.fromOffset(20, 102),
			zIndex = 3,
		}),
	})
end

local function Pad(props)
	local p = props.pad
	local dots = {
		List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i = 1, p.Max do
		local bot = i <= R.MinRiders()
		dots["D" .. i] = e("Frame", {
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = if bot then Theme.Hud.Ice.fill[2] else Color3.new(1, 1, 1),
			BackgroundTransparency = if bot then 0 else 0.6,
			LayoutOrder = i,
			ZIndex = 5,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			S = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 2, Transparency = 0.2 }),
		})
	end
	local look = if props.big then Theme.Section.Orange else Theme.Section.Blue
	return panel(UDim2.fromOffset((LW - 16) / 2, 186), {
		Name = e(StrokeText, { text = p.Name, textSize = 34, scaled = true, thickness = 3, size = UDim2.fromOffset((LW - 16) / 2 - 32, 42), position = UDim2.fromOffset(16, 16), zIndex = 5 }),
		Max = e(StrokeText, { text = ("UP TO %d RIDERS"):format(p.Max), textSize = 22, thickness = 2, size = UDim2.fromOffset((LW - 16) / 2, 28), position = UDim2.fromOffset(0, 64), zIndex = 5 }),
		Dots = e("Frame", { Size = UDim2.fromOffset((LW - 16) / 2 - 24, 22), Position = UDim2.fromOffset(12, 104), BackgroundTransparency = 1, ZIndex = 5 }, dots),
		Bots = e(StrokeText, {
			text = ("bots fill up to %d"):format(R.MinRiders()),
			textSize = 18,
			thickness = 1.5,
			color = rgb(235, 240, 255),
			size = UDim2.fromOffset((LW - 16) / 2, 24),
			position = UDim2.fromOffset(0, 140),
			zIndex = 5,
		}),
	}, { fill = look.Card, edge = Theme.Color.Ink, hover = 1.03, press = 0.96, onActivated = props.onActivated })
end

local function Steps()
	local steps = { "STAND IN A PAD", "3 - 2 - 1 - GO!", "TRICKS = BOOST" }
	local kids = {
		List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	local w = (LW - 24) / 3
	for i, s in steps do
		kids["S" .. i] = e(Plate, {
			size = UDim2.fromOffset(w, 104),
			fill = Theme.Hud.Dark.fill,
			edge = Color3.new(1, 1, 1),
			edgeT = 0.6,
			thickness = 2,
			corner = 18,
			dots = false,
			layoutOrder = i,
		}, {
			N = e("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(w / 2, 26), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = A.Title, ZIndex = 5 }, {
				C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				S = e("UIStroke", { Color = Theme.Section.Green.Outline, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				T = e(StrokeText, { text = tostring(i), textSize = 22, thickness = 2, stroke = Theme.Section.Green.Outline, zIndex = 6 }),
			}),
			T = e(StrokeText, { text = s, textSize = 22, scaled = true, thickness = 2, size = UDim2.fromOffset(w - 20, 30), position = UDim2.fromOffset(10, 56), zIndex = 5 }),
		})
	end
	return e("Frame", { Size = UDim2.fromOffset(LW, 104), BackgroundTransparency = 1 }, kids)
end

local function Rewards()
	local list = R.Rewards()
	local kids = { T = Title("REWARDS BY PLACE", 16, RW - 48) }
	if not list then
		kids.None = e(StrokeText, { text = "Rewards by place - coming soon", textSize = 22, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(RW, 200), position = UDim2.fromOffset(0, 60), zIndex = 5 })
	else
		for i, r in list do
			if i > 4 then
				break
			end
			local look = R.PlaceLook(r.place)
			local y = 58 + (i - 1) * 62
			kids["P" .. i] = e(Plate, {
				size = UDim2.fromOffset(RW - 40, 54),
				position = UDim2.fromOffset(20, y),
				fill = Theme.Hud.Dark.fill,
				edge = Color3.new(1, 1, 1),
				edgeT = 0.65,
				thickness = 2,
				corner = 14,
				dots = false,
			}, {
				Badge = e(Plate, { size = UDim2.fromOffset(84, 40), position = UDim2.fromOffset(8, 7), fill = look.fill, edge = look.edge, thickness = 2.5, corner = 12, dots = false, zIndex = 5 }, {
					T = e(StrokeText, { text = if r.from then (R.Ordinal(r.from) .. "+") else R.Ordinal(r.place), textSize = 24, thickness = 2, stroke = look.edge, zIndex = 6 }),
				}),
				Cash = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(110, 10), ZIndex = 5 }),
				C = e(StrokeText, {
					text = Style.Commas(r.cash),
					textSize = 26,
					thickness = 2,
					color = Theme.Hud.Money.text,
					stroke = Theme.Hud.Money.stroke,
					xAlign = Enum.TextXAlignment.Left,
					size = UDim2.fromOffset(130, 54),
					position = UDim2.fromOffset(150, 0),
					zIndex = 5,
				}),
				X = e(StrokeText, {
					text = ("+%d XP"):format(r.xp),
					textSize = 22,
					thickness = 2,
					color = Theme.LevelBar.fill[1],
					xAlign = Enum.TextXAlignment.Right,
					size = UDim2.fromOffset(110, 54),
					position = UDim2.fromOffset(RW - 40 - 122, 0),
					zIndex = 5,
				}),
			})
		end
		kids.Bonus = e(StrokeText, {
			text = "+ bonus Cash for tricks in the race",
			textSize = 18,
			thickness = 1.5,
			color = Theme.Text.Muted,
			size = UDim2.fromOffset(RW, 24),
			position = UDim2.fromOffset(0, 58 + 4 * 62 + 2),
			zIndex = 5,
		})
	end
	return panel(UDim2.fromOffset(RW, 340), kids)
end

local function YourRaces(props)
	local s = props.stats
	local cols = {
		{ "WINS", if s then tostring(s.wins or 0) else "-", R.Place[1].text },
		{ "PODIUMS", if s then tostring(s.podiums or 0) else "-", nil },
		{ "BEST TIME", if s and s.bestTime and s.bestTime > 0 then R.Time(s.bestTime) else "-", nil },
	}
	local kids = { T = Title("YOUR RACES", 12, RW - 48, 24) }
	local cw = (RW - 40) / 3
	for i, c in cols do
		kids["L" .. i] = e(StrokeText, { text = c[1], textSize = 18, thickness = 1.5, color = Theme.Text.Muted, size = UDim2.fromOffset(cw, 24), position = UDim2.fromOffset(20 + (i - 1) * cw, 52), zIndex = 5 })
		kids["V" .. i] = e(StrokeText, { text = c[2], textSize = 38, scaled = true, thickness = 3, color = c[3], size = UDim2.fromOffset(cw - 8, 46), position = UDim2.fromOffset(24 + (i - 1) * cw, 78), zIndex = 5 })
	end
	return panel(UDim2.fromOffset(RW, 146), kids)
end

local function RaceTab(props)
	local stats = props.stats or R.Stats()
	local pads = R.Pads()
	local kids = {
		Course = e(FadeIn, { size = UDim2.fromOffset(LW, 300), position = UDim2.fromOffset(LX, TOP), index = 1, pad = 12 }, { C = e(Course) }),
		Steps = e(FadeIn, { size = UDim2.fromOffset(LW, 104), position = UDim2.fromOffset(LX, TOP + 300 + 16 + 186 + 16), index = 4, pad = 12 }, { C = e(Steps) }),
		Rewards = e(FadeIn, { size = UDim2.fromOffset(RW, 340), position = UDim2.fromOffset(RX, TOP), index = 2, dx = 18, dy = 0, pad = 12 }, { C = e(Rewards) }),
		Yours = e(FadeIn, { size = UDim2.fromOffset(RW, 146), position = UDim2.fromOffset(RX, TOP + 340 + 16), index = 3, dx = 18, dy = 0, pad = 12 }, { C = e(YourRaces, { stats = stats }) }),
		Find = e(ActionButton, {
			look = "buy",
			text = "FIND RACE",
			size = UDim2.fromOffset(RW, 132),
			position = UDim2.fromOffset(RX + RW / 2, TOP + 340 + 16 + 146 + 16 + 66),
			textSize = 60,
			corner = 26,
			shine = true,
			popIndex = 5,
			onActivated = function()
				props.onFind(nil)
			end,
		}),
	}
	for i, p in pads do
		if i > 2 then
			break
		end
		kids["Pad" .. i] = e(FadeIn, {
			size = UDim2.fromOffset((LW - 16) / 2, 186),
			position = UDim2.fromOffset(LX + (i - 1) * ((LW - 16) / 2 + 16), TOP + 300 + 16),
			index = 2 + i,
			pad = 12,
		}, {
			C = e(Pad, { pad = p, big = i == 2, onActivated = function()
				props.onFind(p.Id)
			end }),
		})
	end
	return e(React.Fragment, nil, kids)
end

return RaceTab
