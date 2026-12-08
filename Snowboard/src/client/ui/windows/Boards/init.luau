--!nonstrict
-- Boards (Snowboard ui 09.11): the board shop + garage in one window (Kart Inventory layout: grid of rarity cards + big
-- preview panel). Accent icy blue (Theme.Windows.Boards).
--   left  — 8 BoardCards 4 × 2 (order BoardConfig.Order): board, NAME, RARITY plate, price / OWNED / EQUIPPED
--   right — selected board: spinning preview, name + rarity, stat bars MAX SPEED / STABILITY / GRIP (BoardConfig.StatBar,
--           value in the bar), main button: BUY (Cash price) | EQUIP | EQUIPPED | GET IN SHOP (Robux boards → SHOP window)
-- Actions (8 → 18 cards): RunClient.BuyBoard / EquipBoard; answers come back through Store.ShopReply (toast) + Store.DataChanged.
-- v6: 18 boards → the grid scrolls (5 rows, ScrollingFrame left of the preview); boards with Level above the player's
-- level get a lock + «LVL n» on the card and a locked «REACH LEVEL n» button (server answer LevelLow → toast).
-- Props (from App): args = { select = id? }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local SortItems = require(ui.util.SortItems)
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local RarityPlate = require(ui.components.RarityPlate)
local BoardView = require(ui.components.BoardView)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useTween = require(ui.hooks.useTween)
local BoardCard = require(script.BoardCard)

local e = React.createElement
local rgb = Color3.fromRGB

local CARD = Vector2.new(166, 296)
local MARGIN = 12
local GRID_X, GRID_Y = 8, 4
local COLS = 4
local CELL = Vector2.new(CARD.X + MARGIN * 2 + 4, CARD.Y + MARGIN * 2 + 8)
local VIEW = Vector2.new(COLS * CELL.X + 12, 716) -- scroll viewport, left of the preview (x 826)

local STATS = {
	{ key = "MaxSpeed", label = "MAX SPEED", fmt = function(b)
		return Bridge.Mph(b.MaxSpeed) .. " mph"
	end, fill = { rgb(255, 200, 120), rgb(255, 140, 50), rgb(230, 90, 30) } },
	{ key = "Stability", label = "STABILITY", fmt = function(b)
		return ("x%.2f"):format(b.Stability)
	end, fill = { rgb(170, 255, 150), rgb(90, 225, 90), rgb(40, 170, 50) } },
	{ key = "Grip", label = "GRIP", fmt = function(b)
		return ("x%.2f"):format(b.Grip)
	end, fill = { rgb(180, 235, 255), rgb(80, 180, 250), rgb(30, 110, 210) } },
}

local function StatBar(props)
	local v, anim = useTween(0)
	React.useEffect(function()
		anim(props.value, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, nil, 0.05 * props.index)
	end, { props.value })
	return e("Frame", { Size = UDim2.fromOffset(400, 64), Position = props.position, BackgroundTransparency = 1 }, {
		Label = e(StrokeText, {
			text = props.label,
			textSize = 24,
			thickness = 2.5,
			stroke = Theme.Windows.Boards.Edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(250, 26),
		}),
		Value = e(StrokeText, {
			text = props.text,
			textSize = 24,
			thickness = 2.5,
			stroke = Theme.Windows.Boards.Edge,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(150, 26),
			position = UDim2.fromOffset(250, 0),
		}),
		Track = e("Frame", {
			Size = UDim2.fromOffset(400, 28),
			Position = UDim2.fromOffset(0, 30),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.25,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Theme.Windows.Boards.Edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Fill = e("Frame", {
				Size = v:map(function(x)
					return UDim2.new(math.max(0.04, x), -6, 1, -6)
				end),
				Position = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Color3.new(1, 1, 1),
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = Theme.Seq(props.fill), Rotation = 90 }),
			}),
			Ticks = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, (function()
				local t = {}
				for i = 1, 4 do
					t["T" .. i] = e("Frame", {
						Size = UDim2.new(0, 2, 1, -10),
						Position = UDim2.new(i / 5, 0, 0, 5),
						BackgroundColor3 = Theme.Color.InkDeep,
						BackgroundTransparency = 0.6,
						BorderSizePixel = 0,
					})
				end
				return t
			end)()),
		}),
	})
end

local function Preview(props)
	local b = props.board
	local owned, equipped = props.owned, props.equipped
	local action
	if equipped then
		action = e(ActionButton, { look = "equipped", text = "EQUIPPED", size = UDim2.fromOffset(380, 84), position = UDim2.fromOffset(222, 666), textSize = 40, corner = 22, disabled = true })
	elseif owned then
		action = e(ActionButton, {
			look = "equip",
			text = "EQUIP",
			size = UDim2.fromOffset(380, 84),
			position = UDim2.fromOffset(222, 666),
			textSize = 44,
			corner = 22,
			shine = true,
			onActivated = function()
				Bridge.Run.EquipBoard(b.Id)
			end,
		})
	elseif b.RobuxOnly then
		action = e(ActionButton, {
			look = "shop",
			text = if b.Source == "VIP" then "GET VIP" else "GET IN SHOP",
			size = UDim2.fromOffset(380, 84),
			position = UDim2.fromOffset(222, 666),
			textSize = 38,
			corner = 22,
			shine = true,
			onActivated = props.onShop,
		})
	elseif props.levelLocked then
		action = e(ActionButton, {
			look = "locked",
			text = "REACH LEVEL " .. tostring(b.Level),
			size = UDim2.fromOffset(380, 84),
			position = UDim2.fromOffset(222, 666),
			textSize = 34,
			corner = 22,
			disabled = true,
			icon = e("ImageLabel", { Image = Style.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44), LayoutOrder = 1 }),
		})
	else
		local can = props.cash >= b.Price
		action = e(ActionButton, {
			look = if can then "buy" else "locked",
			text = Style.Commas(b.Price),
			size = UDim2.fromOffset(380, 84),
			position = UDim2.fromOffset(222, 666),
			textSize = 44,
			corner = 22,
			shine = can,
			icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(52, 52), LayoutOrder = 1 }),
			onActivated = function()
				if can then
					Bridge.Run.BuyBoard(b.Id)
				else
					props.onNoCash(b.Price - props.cash)
				end
			end,
		})
	end
	local bars = {}
	for i, s in STATS do
		bars[s.key] = e(StatBar, {
			index = i,
			label = s.label,
			text = s.fmt(b),
			value = Bridge.Cfg.Boards.StatBar(b.Id, s.key),
			fill = s.fill,
			position = UDim2.fromOffset(22, 388 + (i - 1) * 70),
		})
	end
	return e(Panel, { size = UDim2.fromScale(1, 1), corner = 24, dotsTile = 130 }, {
		Stage = e("Frame", {
			Size = UDim2.fromOffset(404, 240),
			Position = UDim2.fromOffset(20, 18),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.7,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
			Glow = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Style.RarityColor(b.Rarity),
				BackgroundTransparency = 0.55,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
				Grad = e("UIGradient", {
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 1) }),
					Offset = Vector2.new(0, 0.1),
				}),
			}),
			Board = e(BoardView, { key = b.Id, id = b.Id, spin = 30, fill = 0.75, zIndex = 2 }),
		}),
		Name = e(StrokeText, {
			text = string.upper(b.Name),
			textSize = 56,
			thickness = 3.5,
			size = UDim2.fromOffset(404, 62),
			position = UDim2.fromOffset(20, 264),
		}),
		Rarity = e(RarityPlate, {
			rarity = b.Rarity,
			textSize = 28,
			size = UDim2.fromOffset(240, 38),
			position = UDim2.fromOffset(222, 344),
			anchor = Vector2.new(0.5, 0.5),
			corner = 10,
		}),
		Bars = e(React.Fragment, nil, bars),
		Action = action,
	})
end

local function Body(props)
	local data = useStore()
	local equippedId = data and data.equippedBoard or Bridge.Cfg.Boards.Default
	local sel, setSel = React.useState(props.select or equippedId)
	local cash = data and data.cash or 0
	local level = data and data.level or 1
	local function owns(id)
		return id == Bridge.Cfg.Boards.Default or Bridge.Store.Owns(id)
	end
	local function lockedByLevel(b)
		return not owns(b.Id) and not b.RobuxOnly and (b.Level or 1) > level
	end
	local cards = {}
	local list = table.clone(Bridge.Cfg.Boards.List)
	SortItems.sort(list, function(x) -- v11: owned rarest → common, then not owned (util/SortItems)
		return owns(x.Id)
	end)
	for i, b in list do
		local col, row = (i - 1) % COLS, (i - 1) // COLS
		cards[b.Id] = e("Frame", {
			Size = UDim2.fromOffset(CARD.X + MARGIN * 2, CARD.Y + MARGIN * 2),
			Position = UDim2.fromOffset(GRID_X + col * CELL.X, GRID_Y + row * CELL.Y),
			BackgroundTransparency = 1,
		}, {
			Card = e(BoardCard, {
				board = b,
				size = CARD,
				index = math.min(i, 8), -- stagger only the first screen
				levelLocked = lockedByLevel(b),
				level = level,
				owned = owns(b.Id),
				equipped = b.Id == equippedId,
				selected = b.Id == sel,
				cash = cash,
				onSelect = setSel,
			}),
		})
	end
	local b = Bridge.Cfg.Boards.Get(sel)
	-- opened with a board to show (LOCKER → BOARD SHOP, stories): bring its row into view
	local scrollRef = React.useRef(nil)
	React.useEffect(function()
		if not props.select then
			return nil
		end
		local t = task.delay(0.15, function() -- after the first layout pass
			local f = scrollRef.current
			if not f then
				return
			end
			for i, x in list do
				if x.Id == props.select then
					local row = (i - 1) // COLS
					f.CanvasPosition = Vector2.new(0, math.clamp(row * CELL.Y - 40, 0, math.max(0, f.AbsoluteCanvasSize.Y - f.AbsoluteWindowSize.Y)))
					break
				end
			end
		end)
		return function()
			pcall(task.cancel, t)
		end
	end, {})
	return e(React.Fragment, nil, {
		Cards = e("ScrollingFrame", {
			ref = scrollRef,
			Size = UDim2.fromOffset(VIEW.X, VIEW.Y),
			Position = UDim2.fromOffset(10, 96),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.5,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			VerticalScrollBarInset = Enum.ScrollBarInset.None,
			CanvasSize = UDim2.fromOffset(0, GRID_Y + math.ceil(#list / COLS) * CELL.Y + 8),
		}, cards),
		Preview = e(FadeIn, { size = UDim2.fromOffset(444, 712), position = UDim2.fromOffset(826, 96), index = 2, dx = 30, dy = 0 }, {
			P = e(Preview, {
				board = b,
				owned = owns(b.Id),
				equipped = b.Id == equippedId,
				cash = cash,
				levelLocked = lockedByLevel(b),
				onShop = props.onShop,
				onNoCash = props.onNoCash,
			}),
		}),
	})
end

local function Boards(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Boards",
		title = "BOARDS",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Boards")
		end,
	}, {
		Body = e(Body, {
			select = args.select,
			onShop = function()
				windows.open("Shop", { section = "Passes" })
			end,
			onNoCash = function(need)
				local Toast = require(ui.components.Toast)
				Toast.show(("Need %s more Cash"):format(Style.Commas(need)), "bad")
			end,
		}),
	})
end

return Boards
