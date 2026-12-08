--!nonstrict
-- VariantA (ui play-race 14.11) — FREERIDE «MAP + CARD»: the V2 scheme top-down on the left (lobby on top, 5 lines
-- fanning down to the river, numbered start pins on the DropIn arc, rider dot running down the picked line), the line
-- card on the right: name, difficulty, character, tags, your best, ride time, DROP IN (the one shine).
-- Canvas 1180 × 800 (content y 124 … 780). Props (from Play/init): lines, selected, onSelect(id), states, locked, zone,
-- onGo(id), onAsk(id), burst (line id | nil).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Plate = require(ui.components.Plate)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local Scheme = require(script.Parent.Scheme)
local Marks = require(script.Parent.Marks)
local DropIn = require(script.Parent.DropIn)
local Unlock = require(script.Parent.Unlock)

local e = React.createElement
local A = Theme.Windows.Play

local TOP = 124
local MAP_X, MAP_W, MAP_H = 40, 470, 646
local CARD_X = MAP_X + MAP_W + 24 -- 534
local CARD_W = 1180 - 40 - CARD_X -- 606
local CARD_H = MAP_H

local function Stat(props)
	return e(Plate, {
		size = UDim2.fromOffset(props.w, 104),
		position = props.position,
		fill = Theme.Hud.Dark.fill,
		edge = Color3.new(1, 1, 1),
		edgeT = 0.6,
		thickness = 2,
		corner = 16,
		dots = false,
		zIndex = 4,
	}, {
		Icon = props.icon and e("ImageLabel", {
			Image = props.icon,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(34, 34),
			Position = UDim2.fromOffset(16, 14),
			ZIndex = 6,
		}) or nil,
		L = e(StrokeText, {
			text = props.label,
			textSize = 20,
			thickness = 2,
			color = Theme.Text.Muted,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(props.w - 70, 30),
			position = UDim2.fromOffset(if props.icon then 58 else 18, 16),
			zIndex = 6,
		}),
		V = e(StrokeText, {
			text = props.value,
			textSize = 38,
			scaled = true,
			thickness = 3,
			color = props.color,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(props.w - 36, 46),
			position = UDim2.fromOffset(18, 50),
			zIndex = 6,
		}),
	})
end

local function Card(props)
	local l = props.line
	local st = props.state
	local locked = not st.open
	local d = Theme.Diff[l.diff] or Theme.Diff.green
	local rec, has = Marks.Record(props.zone, l.id)
	local tags = { List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) }
	for i, t in l.tags or {} do
		tags["T" .. i] = e(Marks.Tag, { text = t, layoutOrder = i, zIndex = 5 })
	end
	local w = CARD_W
	return e(Plate, {
		size = UDim2.fromOffset(w, CARD_H),
		fill = A.Panel,
		edge = A.Edge,
		thickness = 3,
		corner = 24,
		dots = 130,
	}, {
		-- colour band of the line on top (difficulty colour → panel)
		Band = e("Frame", {
			Size = UDim2.new(1, 0, 0, 150),
			BackgroundColor3 = d.color,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 24) }),
			G = e("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			}),
		}),
		Burst = props.burst and e(Unlock.Burst, { corner = 24, lockPosition = UDim2.fromOffset(w - 70, 70), lockSize = 56 }) or nil,
		Mark = e(Marks.Diff, { diff = l.diff, n = l.index, size = 66, position = UDim2.fromOffset(62, 70), zIndex = 5 }),
		Name = e(StrokeText, {
			text = l.name,
			textSize = 56,
			scaled = true,
			thickness = 3.5,
			stroke = d.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(w - 150, 64),
			position = UDim2.fromOffset(112, 36),
			zIndex = 5,
		}),
		Row = e("Frame", { Size = UDim2.fromOffset(w - 130, 36), Position = UDim2.fromOffset(112, 104), BackgroundTransparency = 1, ZIndex = 5 }, {
			List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
			Diff = e(Marks.DiffPill, { diff = l.diff, layoutOrder = 1, zIndex = 5 }),
			Rec = l.recommended and e(Plate, {
				size = UDim2.fromOffset(176, 36),
				fill = Theme.Hud.Gold.fill,
				edge = Theme.Hud.Gold.edge,
				thickness = 2.5,
				corner = 18,
				dots = false,
				layoutOrder = 2,
				zIndex = 5,
			}, {
				T = e(StrokeText, { text = "RECOMMENDED", textSize = 18, thickness = 2, stroke = Theme.Hud.Gold.edge, zIndex = 6 }),
			}) or nil,
		}),
		Char = e(StrokeText, {
			text = l.char,
			textSize = 30,
			wrapped = true,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			yAlign = Enum.TextYAlignment.Top,
			size = UDim2.fromOffset(w - 64, 80),
			position = UDim2.fromOffset(32, 168),
			zIndex = 5,
		}),
		Tags = e("Frame", { Size = UDim2.fromOffset(w - 64, 32), Position = UDim2.fromOffset(32, 262), BackgroundTransparency = 1, ZIndex = 5 }, tags),
		Best = e(Stat, {
			w = (w - 64 - 16) * 0.58,
			position = UDim2.fromOffset(32, 320),
			icon = Theme.Img.Star,
			label = "YOUR BEST",
			value = rec,
			color = if has then Theme.Hud.Gold.fill[2] else Theme.Text.Muted,
		}),
		Time = e(Stat, {
			w = (w - 64 - 16) * 0.42,
			position = UDim2.fromOffset(32 + (w - 64 - 16) * 0.58 + 16, 320),
			label = "RIDE TIME",
			value = Marks.Secs(l.secs),
		}),
		Price = locked and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 28,
			position = UDim2.fromOffset(w / 2, 446),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = 6,
		}) or nil,
		Hint = not locked and e(StrokeText, {
			text = ("START %d OF %d  ·  tap a pin on the map"):format(l.index, props.count),
			textSize = 22,
			thickness = 2,
			color = Theme.Text.Muted,
			size = UDim2.fromOffset(w - 64, 30),
			position = UDim2.fromOffset(32, 456),
			zIndex = 5,
		}) or nil,
		Go = e(DropIn, {
			state = st,
			line = l.id,
			size = Vector2.new(w - 64, 104),
			position = UDim2.fromOffset(w / 2, CARD_H - 32 - 52),
			textSize = 60,
			popKey = l.id .. (if st.open then "open" else "locked"),
			zIndex = 6,
			onGo = function()
				props.onGo(l.id)
			end,
			onAsk = function()
				props.onAsk(l.id)
			end,
		}),
	})
end

local function VariantA(props)
	local lines = props.lines
	local cur
	for _, l in lines do
		if l.id == props.selected then
			cur = l
		end
	end
	cur = cur or lines[1]
	return e(React.Fragment, nil, {
		Map = e(FadeIn, { size = UDim2.fromOffset(MAP_W, MAP_H), position = UDim2.fromOffset(MAP_X, TOP), index = 1, dx = -18, dy = 0, pad = 14 }, {
			S = e(Scheme, {
				w = MAP_W,
				h = MAP_H,
				orient = "down",
				lines = lines,
				selected = cur and cur.id,
				locked = props.locked,
				runner = true,
				corner = 24,
				onSelect = props.onSelect,
			}),
		}),
		Card = cur and e(FadeIn, {
			size = UDim2.fromOffset(CARD_W, CARD_H),
			position = UDim2.fromOffset(CARD_X, TOP),
			index = 2,
			dx = 18,
			dy = 0,
			pad = 14,
			appearKey = cur.id,
		}, {
			C = e(Card, {
				line = cur,
				count = #lines,
				zone = props.zone,
				state = props.states[cur.id],
				burst = props.burst == cur.id,
				onGo = props.onGo,
				onAsk = props.onAsk,
			}),
		}) or nil,
	})
end

return VariantA
