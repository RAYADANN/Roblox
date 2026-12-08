--!nonstrict
-- VariantC (ui play-race 14.11) — FREERIDE «TRAIL LIST»: a vertical list of the 5 lines, every row with a thumbnail
-- of the V2 scheme where only its own line is coloured. The picked row opens (accordion): big thumbnail with the rider
-- dot, character, tags, your best, ride time and DROP IN. Like a trail board at a bike park.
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
local rgb = Color3.fromRGB

local TOP = 124
local X, W = 40, 1100
local ROW_H, OPEN_H, GAP = 88, 252, 10

local function Row(props)
	local l = props.line
	local st = props.state
	local locked = not st.open
	local d = Theme.Diff[l.diff] or Theme.Diff.green
	local rec, has = Marks.Record(props.zone, l.id)
	return e(Plate, {
		name = "Line" .. l.index,
		size = UDim2.fromOffset(W, ROW_H),
		fill = A.Panel,
		edge = A.Edge,
		thickness = 3,
		corner = 18,
		dots = 110,
		hover = 1.012,
		press = 0.98,
		onActivated = props.onSelect,
	}, {
		Thumb = e(Scheme, { w = 62, h = 72, mini = true, only = l.id, lines = props.lines, corner = 10, position = UDim2.fromOffset(14, 8), zIndex = 3 }),
		Mark = e(Marks.Diff, { diff = l.diff, n = l.index, size = 44, position = UDim2.fromOffset(122, ROW_H / 2), zIndex = 4 }),
		Lock = locked and e("ImageLabel", { Image = Theme.Img.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(134, 12), ZIndex = 6 }) or nil,
		Name = e(StrokeText, {
			text = l.name,
			textSize = 36,
			thickness = 2.5,
			stroke = Theme.Color.Ink,
			color = if locked then Theme.Text.Muted else nil,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(360, ROW_H),
			position = UDim2.fromOffset(162, 0),
			zIndex = 4,
		}),
		Char = e(StrokeText, {
			text = l.char,
			textSize = 20,
			scaled = true,
			thickness = 1.5,
			color = Theme.Text.Muted,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(330, 30),
			position = UDim2.fromOffset(500, ROW_H / 2 - 15),
			zIndex = 4,
		}),
		Pill = e(Marks.DiffPill, { diff = l.diff, w = 120, h = 34, textSize = 18, position = UDim2.fromOffset(850, ROW_H / 2), anchor = Vector2.new(0, 0.5), zIndex = 4 }),
		Right = if locked
			then e(Unlock.PriceTag, {
				price = st.price,
				level = st.level,
				levelOk = st.levelOk,
				cashOk = st.cashOk,
				textSize = 22,
				position = UDim2.fromOffset(W - 18, ROW_H / 2),
				zIndex = 5,
			})
			else e(StrokeText, {
				text = if has then rec else Marks.Secs(l.secs),
				textSize = 26,
				thickness = 2,
				color = if has then Theme.Hud.Gold.fill[2] else Theme.Text.Muted,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(110, ROW_H),
				position = UDim2.fromOffset(W - 128, 0),
				zIndex = 4,
			}),
	})
end

local function Open(props)
	local l = props.line
	local st = props.state
	local locked = not st.open
	local d = Theme.Diff[l.diff] or Theme.Diff.green
	local rec, has = Marks.Record(props.zone, l.id)
	local tags = { List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) }
	for i, t in l.tags or {} do
		tags["T" .. i] = e(Marks.Tag, { text = t, layoutOrder = i, zIndex = 5 })
	end
	return e(Plate, {
		name = "Open" .. l.index,
		size = UDim2.fromOffset(W, OPEN_H),
		fill = Theme.Section.Green.Card,
		edge = rgb(25, 80, 25),
		thickness = 3.5,
		corner = 22,
		dots = 130,
	}, {
		Ring = e(Unlock.RoundGlow, { color = A.Glow, thickness = 5, corner = 22, zIndex = 8 }),
		Shade = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Color.InkDeep, BackgroundTransparency = 0.55, ZIndex = 1 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 22) }),
		}),
		Burst = props.burst and e(Unlock.Burst, { corner = 22, lockPosition = UDim2.fromOffset(W - 170, 60), lockSize = 50 }) or nil,
		Thumb = e(Scheme, {
			w = 180,
			h = 214,
			mini = true,
			only = l.id,
			selected = l.id,
			runner = true,
			lines = props.lines,
			corner = 16,
			position = UDim2.fromOffset(18, 19),
			zIndex = 3,
		}),
		Mark = e(Marks.Diff, { diff = l.diff, n = l.index, size = 52, position = UDim2.fromOffset(246, 50), zIndex = 5 }),
		Name = e(StrokeText, {
			text = l.name,
			textSize = 50,
			scaled = true,
			thickness = 3.5,
			stroke = d.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(470, 58),
			position = UDim2.fromOffset(284, 20),
			zIndex = 5,
		}),
		Row = e("Frame", { Size = UDim2.fromOffset(500, 36), Position = UDim2.fromOffset(222, 84), BackgroundTransparency = 1, ZIndex = 5 }, {
			List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
			Diff = e(Marks.DiffPill, { diff = l.diff, layoutOrder = 1, zIndex = 5 }),
			Time = e(StrokeText, { text = Marks.Secs(l.secs), textSize = 22, thickness = 2, color = Theme.Text.Muted, autoX = true, size = UDim2.new(0, 0, 1, 0), layoutOrder = 2, zIndex = 5 }),
			Rec = l.recommended and e(Plate, {
				size = UDim2.fromOffset(176, 36),
				fill = Theme.Hud.Gold.fill,
				edge = Theme.Hud.Gold.edge,
				thickness = 2.5,
				corner = 18,
				dots = false,
				layoutOrder = 3,
				zIndex = 5,
			}, {
				T = e(StrokeText, { text = "RECOMMENDED", textSize = 18, thickness = 2, stroke = Theme.Hud.Gold.edge, zIndex = 6 }),
			}) or nil,
		}),
		Char = e(StrokeText, {
			text = l.char,
			textSize = 26,
			wrapped = true,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			yAlign = Enum.TextYAlignment.Top,
			size = UDim2.fromOffset(520, 64),
			position = UDim2.fromOffset(222, 132),
			zIndex = 5,
		}),
		Tags = not locked and e("Frame", { Size = UDim2.fromOffset(520, 32), Position = UDim2.fromOffset(222, 200), BackgroundTransparency = 1, ZIndex = 5 }, tags) or nil,
		Price = locked and e(Unlock.PriceTag, {
			price = st.price,
			level = st.level,
			levelOk = st.levelOk,
			cashOk = st.cashOk,
			textSize = 24,
			position = UDim2.fromOffset(222, 216),
			anchor = Vector2.new(0, 0.5),
			zIndex = 6,
		}) or nil,
		BestL = e(StrokeText, { text = "YOUR BEST", textSize = 20, thickness = 2, color = Theme.Text.Muted, xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(300, 26), position = UDim2.fromOffset(W - 324, 22), zIndex = 5 }),
		Best = e(StrokeText, {
			text = rec,
			textSize = 40,
			scaled = true,
			thickness = 3,
			color = if has then Theme.Hud.Gold.fill[2] else Theme.Text.Muted,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(300, 46),
			position = UDim2.fromOffset(W - 324, 48),
			zIndex = 5,
		}),
		Go = e(DropIn, {
			state = st,
			line = l.id,
			size = Vector2.new(300, 96),
			position = UDim2.fromOffset(W - 24 - 150, OPEN_H - 22 - 48),
			textSize = 54,
			capOffset = 14,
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

local function VariantC(props)
	local kids = {}
	local y = TOP
	for i, l in props.lines do
		local isSel = l.id == props.selected
		local h = if isSel then OPEN_H else ROW_H
		kids["R" .. i] = e(FadeIn, {
			size = UDim2.fromOffset(W, h),
			position = UDim2.fromOffset(X, y),
			index = i,
			stagger = 0.045,
			appearKey = if isSel then l.id else nil,
			pad = 12,
		}, {
			C = if isSel
				then e(Open, {
					line = l,
					lines = props.lines,
					zone = props.zone,
					state = props.states[l.id],
					burst = props.burst == l.id,
					onGo = props.onGo,
					onAsk = props.onAsk,
				})
				else e(Row, {
					line = l,
					lines = props.lines,
					zone = props.zone,
					state = props.states[l.id],
					onSelect = function()
						props.onSelect(l.id)
					end,
				}),
		})
		y += h + GAP
	end
	return e(React.Fragment, nil, kids)
end

return VariantC
