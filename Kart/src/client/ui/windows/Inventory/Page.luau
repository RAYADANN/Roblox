--!nonstrict
-- Page (ui-react 07.11): the right side of the inventory for ONE tab (Daniil 07.11: no shared scroll through the
-- sections — a tab shows only its own page). Header (tab name + owned / total), Skills: DeckRow on top, then the grid.
-- Karts / Kill Effects (8 each) fit without scrolling; Skills (24) scroll inside their own grid only.
-- Re-mounted per tab (key) → slides in from the right 16 px (0.22 s Quint) while the cards appear one by one.
-- Props: tab, items, data, selectedId, pickId, onSelect(item), onEquip(item), onSlot(i), fade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local useTheme = require(ui.hooks.useTheme)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local ItemCard = require(script.Parent.ItemCard)
local DeckRow = require(script.Parent.DeckRow)
local Items = require(script.Parent.Items)

local e = React.createElement
local PAGE = Vector2.new(830, 696)
local MARGIN = 12 -- = Card default margin
local BIG = Vector2.new(182, 240) -- Karts / Kill Effects: 4 columns
local SMALL = Vector2.new(142, 190) -- Skills: 5 columns

local function Page(props)
	local theme = useTheme()
	local slide, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, {})

	local skills = props.tab == "Skills"
	local size = skills and SMALL or BIG
	local cell = Vector2.new(size.X + MARGIN * 2, size.Y + MARGIN * 2)
	local cols = skills and 5 or 4
	local owned = 0
	local cards = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(0, 0),
			FillDirectionMaxCells = cols,
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	}
	for i, it in props.items do
		if it.owned then
			owned += 1
		end
		cards[it.id] = e(ItemCard, {
			item = it,
			size = size,
			small = skills,
			index = i,
			fade = props.fade,
			selected = it.id == props.selectedId,
			onSelect = props.onSelect,
			onEquip = props.onEquip,
		})
	end
	local label = props.tab == "Karts" and "KARTS" or skills and "SKILLS" or "KILL EFFECTS"
	local top = skills and 230 or 52
	local rows = math.ceil(#props.items / cols)

	return e("Frame", {
		Size = UDim2.fromOffset(PAGE.X, PAGE.Y),
		Position = slide:map(function(s)
			return UDim2.fromOffset(440 + (1 - s) * 16, 112)
		end),
		BackgroundTransparency = 1,
	}, {
		Title = e(StrokeText, {
			text = label, textSize = 34, color = theme.accent.Title, thickness = 2.5, xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(500, 40), position = UDim2.fromOffset(12, 4),
		}),
		Line = e("Frame", {
			Size = UDim2.fromOffset(PAGE.X - 24, 3), Position = UDim2.fromOffset(12, 46),
			BackgroundColor3 = theme.accent.Title, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		}),
		Count = e(StrokeText, {
			text = ("%d/%d"):format(owned, #props.items), textSize = 28, thickness = 2.5, xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(200, 40), position = UDim2.fromOffset(PAGE.X - 212, 4),
		}),
		Deck = skills and e(DeckRow, {
			data = props.data, selectedId = props.selectedId, pickId = props.pickId, onSlot = props.onSlot,
		}) or nil,
		Scroll = e("ScrollingFrame", {
			Size = UDim2.fromOffset(PAGE.X, PAGE.Y - top),
			Position = UDim2.fromOffset(0, top),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromOffset(0, rows * cell.Y),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = skills and 6 or 0,
			ScrollBarImageColor3 = theme.accent.Glow,
			ScrollingEnabled = rows * cell.Y > PAGE.Y - top,
			ElasticBehavior = Enum.ElasticBehavior.Never,
		}, cards),
	})
end

return Page
