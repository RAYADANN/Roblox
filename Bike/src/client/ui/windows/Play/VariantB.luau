--!nonstrict
-- VariantB (ui play-race 14.11) — FREERIDE «BIG MAP + CAROUSEL»: the V2 scheme turned on its side across the whole
-- window (lobby on the left, lines run right to the river), start pins on the DropIn arc; below it a carousel of the
-- lines: ‹ previous · CURRENT (big card with DROP IN) · next › (wraps around; side cards and the pins select too).
-- Canvas 1180 × 800 (content y 124 … 780). Props: as VariantA.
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
local MAP_X, MAP_W, MAP_H = 40, 1100, 318
local ROW_Y = TOP + MAP_H + 20 -- 462
local ROW_H = 780 - ROW_Y -- 318
local ARROW_W = 60
local SIDE_W, SIDE_H = 190, 230
local CUR_X = 40 + ARROW_W + 12 + SIDE_W + 14 -- 316
local CUR_W = 1100 - 2 * (ARROW_W + 12 + SIDE_W + 14) -- 548

local function Arrow(props)
	return e(Plate, {
		size = UDim2.fromOffset(ARROW_W, 132),
		position = props.position,
		anchor = Vector2.new(0, 0.5),
		fill = A.Pill,
		edge = Theme.Section.Green.Outline,
		thickness = 3,
		corner = 18,
		dots = 120,
		hover = 1.06,
		press = 0.92,
		onActivated = props.onActivated,
	}, {
		T = e(StrokeText, { text = props.text, textSize = 56, thickness = 3, stroke = Theme.Section.Green.Outline, zIndex = 4 }),
	})
end

local function Side(props)
	local l = props.line
	local d = Theme.Diff[l.diff] or Theme.Diff.green
	local locked = props.locked
	return e(Plate, {
		size = UDim2.fromOffset(SIDE_W, SIDE_H),
		fill = A.Panel,
		edge = A.Edge,
		thickness = 3,
		corner = 20,
		dots = 120,
		hover = 1.03,
		press = 0.96,
		bgT = 0,
		onActivated = props.onActivated,
	}, {
		Band = e("Frame", { Size = UDim2.new(1, 0, 0, 90), BackgroundColor3 = d.color, BorderSizePixel = 0, ZIndex = 2 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
			G = e("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.4, 1) }),
		}),
		Mark = e(Marks.Diff, { diff = l.diff, n = l.index, size = 50, position = UDim2.fromOffset(SIDE_W / 2, 50), zIndex = 5 }),
		Lock = locked and e("ImageLabel", { Image = Theme.Img.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(SIDE_W / 2 + 24, 22), ZIndex = 7 }) or nil,
		Name = e(StrokeText, {
			text = l.name,
			textSize = 28,
			scaled = true,
			thickness = 2.5,
			stroke = d.edge,
			color = if locked then Theme.Text.Muted else nil,
			size = UDim2.fromOffset(SIDE_W - 20, 36),
			position = UDim2.fromOffset(10, 96),
			zIndex = 5,
		}),
		Pill = e(Marks.DiffPill, { diff = l.diff, w = 120, h = 32, textSize = 18, position = UDim2.fromOffset(SIDE_W / 2, 158), anchor = Vector2.new(0.5, 0.5), zIndex = 5 }),
		Time = e(StrokeText, { text = Marks.Secs(l.secs), textSize = 22, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(SIDE_W, 28), position = UDim2.fromOffset(0, 190), zIndex = 5 }),
	})
end

local function Current(props)
	local l = props.line
	local st = props.state
	local locked = not st.open
	local d = Theme.Diff[l.diff] or Theme.Diff.green
	local rec, has = Marks.Record(props.zone, l.id)
	local w, h = CUR_W, ROW_H
	local tags = { List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) }
	for i, t in l.tags or {} do
		tags["T" .. i] = e(Marks.Tag, { text = t, textSize = 16, h = 28, layoutOrder = i, zIndex = 5 })
	end
	return e(Plate, {
		size = UDim2.fromOffset(w, h),
		fill = A.Panel,
		edge = Theme.Section.Green.Outline,
		thickness = 3.5,
		corner = 24,
		dots = 130,
	}, {
		Ring = e(Unlock.RoundGlow, { color = A.Glow, thickness = 5, corner = 24, zIndex = 8 }),
		Band = e("Frame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = d.color, BorderSizePixel = 0, ZIndex = 2 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 24) }),
			G = e("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.35, 1) }),
		}),
		Burst = props.burst and e(Unlock.Burst, { corner = 24, lockPosition = UDim2.fromOffset(w - 60, 60), lockSize = 50 }) or nil,
		Mark = e(Marks.Diff, { diff = l.diff, n = l.index, size = 58, position = UDim2.fromOffset(52, 56), zIndex = 5 }),
		Name = e(StrokeText, {
			text = l.name,
			textSize = 48,
			scaled = true,
			thickness = 3.5,
			stroke = d.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(w - 120, 56),
			position = UDim2.fromOffset(96, 20),
			zIndex = 5,
		}),
		Row = e("Frame", { Size = UDim2.fromOffset(w - 110, 34), Position = UDim2.fromOffset(96, 78), BackgroundTransparency = 1, ZIndex = 5 }, {
			List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
			Diff = e(Marks.DiffPill, { diff = l.diff, w = 120, h = 34, textSize = 18, layoutOrder = 1, zIndex = 5 }),
			Time = e(StrokeText, { text = Marks.Secs(l.secs), textSize = 22, thickness = 2, color = Theme.Text.Muted, autoX = true, size = UDim2.new(0, 0, 1, 0), layoutOrder = 2, zIndex = 5 }),
			Rec = l.recommended and e(Plate, {
				size = UDim2.fromOffset(160, 34),
				fill = Theme.Hud.Gold.fill,
				edge = Theme.Hud.Gold.edge,
				thickness = 2.5,
				corner = 17,
				dots = false,
				layoutOrder = 3,
				zIndex = 5,
			}, {
				T = e(StrokeText, { text = "RECOMMENDED", textSize = 16, thickness = 2, stroke = Theme.Hud.Gold.edge, zIndex = 6 }),
			}) or nil,
		}),
		Char = e(StrokeText, {
			text = l.char,
			textSize = 24,
			wrapped = true,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			yAlign = Enum.TextYAlignment.Top,
			size = UDim2.fromOffset(w - 48, 60),
			position = UDim2.fromOffset(24, 128),
			zIndex = 5,
		}),
		Tags = not locked and e("Frame", { Size = UDim2.fromOffset(w - 48, 28), Position = UDim2.fromOffset(24, 192), BackgroundTransparency = 1, ZIndex = 5 }, tags) or nil,
		BestL = e(StrokeText, { text = "YOUR BEST", textSize = 18, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(240, 24), position = UDim2.fromOffset(24, 236), zIndex = 5 }),
		Best = e(StrokeText, {
			text = rec,
			textSize = 34,
			scaled = true,
			thickness = 3,
			color = if has then Theme.Hud.Gold.fill[2] else Theme.Text.Muted,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(250, 40),
			position = UDim2.fromOffset(24, 260),
			zIndex = 5,
		}),
		Price = locked and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 22,
			position = UDim2.fromOffset(24, 206),
			anchor = Vector2.new(0, 0.5),
			zIndex = 6,
		}) or nil,
		Go = e(DropIn, {
			state = st,
			line = l.id,
			size = Vector2.new(250, 78),
			position = UDim2.fromOffset(w - 24 - 125, h - 22 - 39),
			textSize = 44,
			corner = 20,
			capOffset = 16,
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

local function VariantB(props)
	local lines = props.lines
	local n = #lines
	local idx = 1
	for i, l in lines do
		if l.id == props.selected then
			idx = i
		end
	end
	local cur = lines[idx]
	local prev = lines[(idx - 2) % n + 1]
	local nxt = lines[idx % n + 1]
	local dir, setDir = React.useState(1)
	local function go(step)
		setDir(step)
		props.onSelect(lines[(idx - 1 + step) % n + 1].id)
	end
	local cy = ROW_Y + ROW_H / 2
	return e(React.Fragment, nil, {
		Map = e(FadeIn, { size = UDim2.fromOffset(MAP_W, MAP_H), position = UDim2.fromOffset(MAP_X, TOP), index = 1, pad = 14 }, {
			S = e(Scheme, {
				w = MAP_W,
				h = MAP_H,
				orient = "right",
				lines = lines,
				selected = cur and cur.id,
				locked = props.locked,
				runner = true,
				corner = 22,
				pinHit = 60,
				onSelect = props.onSelect,
			}),
		}),
		L = e(Arrow, { text = "<", position = UDim2.fromOffset(40, cy), onActivated = function()
			go(-1)
		end }),
		R = e(Arrow, { text = ">", position = UDim2.fromOffset(1140 - ARROW_W, cy), onActivated = function()
			go(1)
		end }),
		Prev = n > 2 and e(FadeIn, {
			size = UDim2.fromOffset(SIDE_W, SIDE_H),
			position = UDim2.fromOffset(40 + ARROW_W + 12, cy - SIDE_H / 2),
			index = 2,
			appearKey = cur.id,
			dx = 30 * dir,
			dy = 0,
			pad = 10,
		}, {
			C = e(Side, { line = prev, locked = props.locked[prev.id], onActivated = function()
				go(-1)
			end }),
		}) or nil,
		Cur = cur and e(FadeIn, {
			size = UDim2.fromOffset(CUR_W, ROW_H),
			position = UDim2.fromOffset(CUR_X, ROW_Y),
			index = 1,
			appearKey = cur.id,
			dx = 40 * dir,
			dy = 0,
			pad = 14,
		}, {
			C = e(Current, {
				line = cur,
				zone = props.zone,
				state = props.states[cur.id],
				burst = props.burst == cur.id,
				onGo = props.onGo,
				onAsk = props.onAsk,
			}),
		}) or nil,
		Next = n > 1 and e(FadeIn, {
			size = UDim2.fromOffset(SIDE_W, SIDE_H),
			position = UDim2.fromOffset(CUR_X + CUR_W + 14, cy - SIDE_H / 2),
			index = 2,
			appearKey = cur.id,
			dx = 30 * dir,
			dy = 0,
			pad = 10,
		}, {
			C = e(Side, { line = nxt, locked = props.locked[nxt.id], onActivated = function()
				go(1)
			end }),
		}) or nil,
	})
end

return VariantB
