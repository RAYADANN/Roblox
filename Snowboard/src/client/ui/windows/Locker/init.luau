--!nonstrict
-- Locker (Snowboard ui v4, 10.11; GDD «Объём недели»: кастомизация доски и райдера + эффекты). Kart Inventory layout
-- (accent turquoise Theme.Windows.Locker): tab pills on top BOARD / RIDER / EFFECTS, big preview on the left (the ONLY
-- turning model of the window), right page = slot pills + grid of item cards (name + rarity big, status line).
--   BOARD   slots BOARD (the 8 boards: equip owned / BOARD SHOP → Boards window) · GRAPHIC · EDGE · BINDINGS — the
--           constructor of the EQUIPPED board (Store.BoardCustom): preview = board with its custom + the selected part
--           tried on (util/Cosmetics on Assets.BoardParts Deck_* / Binding_*). Graphics exist for Rookie / Pine only
--           (3d_gear.md) → on other boards a graphic card says NOT FOR THIS BOARD. v12: GRAPHIC lists only the equipped board's own graphics (+ Default);
--           none → «No graphics for this board».
--   RIDER   slots HEAD / FACE / BACK / HANDS / NECK — preview = the player's character (Studio stories: mannequin) wearing
--           the equipped gear + the selected item tried on.
--   EFFECTS slots TRAIL / LANDING / UBER / CRASH — preview = procedural look of the effect (no effect models).
-- Main button (CosmeticConfig Source): owned → EQUIP / APPLY | equipped → UNEQUIP / REMOVE | Shop → BUY [Cash] (LEVEL n
-- first if Level is higher) | Robux → BUY [R$] | Level → REACH LEVEL n | Case → GET IN CASES (SHOP → Cases) | VIP → GET VIP.
-- Actions: RunClient.EquipItem / UnequipSlot / SetBoardCustom / BuyItem / EquipBoard; answers → ShopReply toasts.
-- Props (App): args = { tab = "Board" | "Rider" | "Effects", slot?, select? (entry key) }, visible, onClosed.
-- BOARD slot: under the preview stage — BoardStats (SPEED / STABILITY / GRIP bars, delta vs the equipped board).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Cosmetics = require(ui.util.Cosmetics)
local SortItems = require(ui.util.SortItems)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local RarityFrame = require(ui.components.RarityFrame)
local Badge = require(ui.components.Badge)
local Dots = require(ui.components.Dots)
local Shine = require(ui.components.Shine)
local ItemView = require(ui.components.ItemView)
local Toast = require(ui.components.Toast)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useTween = require(ui.hooks.useTween)
local LockerCard = require(script.LockerCard)
local BoardStats = require(script.BoardStats)

local e = React.createElement
local rgb = Color3.fromRGB

local TABS = {
	{ id = "Board", label = "BOARD" },
	{ id = "Rider", label = "RIDER" },
	{ id = "Effects", label = "EFFECTS" },
}
local SLOTS = {
	Board = { { id = "Board", label = "BOARD" }, { id = "Graphic", label = "GRAPHIC" }, { id = "EdgeColor", label = "EDGE" }, { id = "Bindings", label = "BINDINGS" } },
	Rider = { { id = "Head", label = "HEAD" }, { id = "Face", label = "FACE" }, { id = "Back", label = "BACK" }, { id = "Hands", label = "HANDS" }, { id = "Neck", label = "NECK" } },
	Effects = { { id = "Trail", label = "TRAIL" }, { id = "Landing", label = "LANDING" }, { id = "UberFx", label = "UBER" }, { id = "CrashFinisher", label = "CRASH" } },
}
local SLOT_NAME = { Head = "Head", Face = "Face", Back = "Back", Hands = "Hands", Neck = "Neck", Trail = "Trail", Landing = "Landing", UberFx = "Uber effect", CrashFinisher = "Crash finisher", Graphic = "Board graphic", EdgeColor = "Edge colour", Bindings = "Bindings", Board = "Board" }
local CUSTOM_KEY = { Graphic = "graphic", EdgeColor = "edgeColor", Bindings = "bindings", Sticker = "sticker" }

local RIDER_DIR = Vector3.new(0.35, 0.18, -1)
-- ui-phone v2 (12.11): two layouts. PC = the Kart Inventory canvas 1295 × 826 (scaled as a whole). PHONE (Theme.Tier
-- "phone", e.g. 749 × 381 / 667 × 375 / 844 × 390) = own canvas 1000 × 550 used as the fit reference → ×0.67–0.71
-- instead of ×0.46: tabs on the header row, preview 340 wide on the left (stage + compact stats + name + button 64),
-- slot pills + 3-column card grid on the right. Buttons ≥ 44 pt, card text ≥ 13 pt.
local PC = {
	canvas = nil, -- Window default (accent.Size, fit 1295 × 826)
	page = Vector2.new(830, 696), pageX = 440, pageY = 176, card = Vector2.new(182, 240), margin = 12, cols = 4,
	pw = 392, ph = 682, px = 30, py = 118, inX = 18, stageY = 62, stageH = 400, statsH = 142, statsStageH = 252,
	nameY = 470, nameH = 50, nameSize = 44, subY = 520, srcY = 550, srcH = 26, btnY = 630, btnW = 320, btnH = 66, btnText = 34,
	pill = Vector2.new(160, 34), pillY = 16, tag = Vector2.new(150, 34), lockSize = 58,
	tabsPos = UDim2.fromOffset(446, 32), tabSize = nil, tabGap = nil,
	slotsPos = UDim2.fromOffset(452, 112), slotSize = Vector2.new(146, 46), slotGap = 8, slotsW = 830,
	countPos = UDim2.fromOffset(630, -138), emptySize = 28,
}
local PHONE = {
	canvas = Vector2.new(1000, 550),
	page = Vector2.new(620, 434), pageX = 366, pageY = 166, card = Vector2.new(192, 232), margin = 7, cols = 3,
	pw = 340, ph = 430, px = 14, py = 110, inX = 14, stageY = 52, stageH = 236, statsH = 122, statsStageH = 108, compact = true,
	nameY = 292, nameH = 38, nameSize = 36, subY = nil, srcY = 330, srcH = 22, btnY = 388, btnW = 300, btnH = 64, btnText = 32,
	pill = Vector2.new(150, 32), pillY = 12, tag = Vector2.new(140, 32), lockSize = 48,
	tabsPos = UDim2.fromOffset(432, 30), tabSize = Vector2.new(140, 52), tabGap = 8,
	slotsPos = UDim2.fromOffset(366, 108), slotSize = Vector2.new(96, 50), slotGap = 6, slotsW = 510,
	countPos = UDim2.fromOffset(510, -58), emptySize = 26,
}

local function equippedMap(d)
	local m = {}
	for _, q in (d and d.equipped) or {} do
		m[q.slot] = q.id
	end
	return m
end

local function boardCustom(d, boardId)
	for _, c in (d and d.boardCustom) or {} do
		if c.board == boardId then
			return c
		end
	end
	return { board = boardId, graphic = "", edgeColor = "", bindings = "", sticker = "" }
end

local function owns(d, id)
	return d ~= nil and table.find(d.items or {}, id) ~= nil
end

-- status line + main button for an item
local function itemState(it, d, ctx)
	local level = d and d.level or 1
	local cash = d and d.cash or 0
	local owned = owns(d, it.Id)
	local status, button
	if ctx.equipped then
		status = { text = "EQUIPPED", color = Style.Equipped.glow, stroke = Style.Equipped.edge }
	elseif owned then
		status = { text = "OWNED" }
	end
	if owned then
		if ctx.noDeck then
			status = { text = "OTHER BOARD", color = Theme.Text.Muted }
			button = { look = "locked", text = "NOT FOR THIS BOARD", disabled = true, textSize = 24 }
		elseif ctx.equipped then
			button = { look = "equipped", text = if ctx.board then "REMOVE" else "UNEQUIP", act = "unequip" }
		else
			button = { look = "equip", text = if ctx.board then "APPLY" else "EQUIP", act = "equip", shine = true }
		end
		return status, button, owned
	end
	local src = Cosmetics.source(it, level)
	if src == "cash" then
		local can = cash >= (it.Cash or 0)
		status = { text = Style.Commas(it.Cash or 0), icon = Theme.Img.Cash, color = if can then rgb(150, 255, 120) else rgb(255, 120, 110), stroke = if can then Theme.Hud.Money.stroke else rgb(70, 0, 0) }
		button = { look = if can then "buy" else "locked", text = Style.Commas(it.Cash or 0), icon = Theme.Img.Cash, act = "buy", need = (it.Cash or 0) - cash, shine = can }
	elseif src == "robux" then
		status = { text = tostring(it.PriceR or 0), icon = Theme.Img.Robux }
		button = { look = "buy", text = tostring(it.PriceR or 0), icon = Theme.Img.Robux, act = "buy", shine = true }
	elseif src == "level" then
		status = { text = "LV " .. tostring(it.Level or 1), color = Theme.LevelBar.fill[1], stroke = Theme.LevelBar.edge }
		button = { look = "locked", text = "REACH LEVEL " .. tostring(it.Level or 1), disabled = true, textSize = 28 }
	elseif src == "vip" then
		status = { text = "VIP", color = Theme.Color.Gold, stroke = rgb(110, 55, 10) }
		button = { look = "gold", text = "GET VIP", act = "vip", shine = true }
	else
		status = { text = "CASE", color = rgb(225, 180, 255), stroke = rgb(60, 20, 100) }
		button = { look = "shop", text = "GET IN CASES", act = "cases", shine = true, textSize = 28 }
	end
	return status, button, owned
end

-- the entries (cards) of one slot
local function entries(slot, d, boardId)
	local eq = equippedMap(d)
	local list = {}
	if slot == "Board" then
		local boards = table.clone(Bridge.Cfg.Boards.List)
		for _, b in boards do
			local owned = b.Id == Bridge.Cfg.Boards.Default or (d and table.find(d.ownedBoards or {}, b.Id) ~= nil)
			local equipped = b.Id == boardId
			local status
			if equipped then
				status = { text = "EQUIPPED", color = Style.Equipped.glow, stroke = Style.Equipped.edge }
			elseif owned then
				status = { text = "OWNED" }
			elseif b.RobuxOnly then
				status = { text = if b.Source == "VIP" then "VIP" else "SHOP", icon = Theme.Img.Robux }
			else
				status = { text = Style.Commas(b.Price), icon = Theme.Img.Cash }
			end
			local custom = boardCustom(d, b.Id)
			table.insert(list, {
				key = b.Id,
				name = b.Name,
				rarity = b.Rarity,
				owned = owned,
				equipped = equipped,
				status = status,
				viewKey = b.Id .. "|" .. custom.graphic .. custom.bindings,
				build = function()
					return Cosmetics.board(b.Id, custom)
				end,
				button = if equipped then { look = "equipped", text = "EQUIPPED", disabled = true }
					elseif owned then { look = "equip", text = "EQUIP", act = "board", shine = true }
					else { look = "shop", text = "BOARD SHOP", act = "boardShop", shine = true },
				sub = "Board",
				board = b,
			})
		end
		return SortItems.sort(list, function(en) -- v11: owned rarest → common, then not owned
			return en.owned
		end, function(en)
			return en.board
		end)
	end
	local isBoardPart = Bridge.Cfg.Cosmetics.SlotKind(slot) == "Board"
	local custom = isBoardPart and boardCustom(d, boardId) or nil
	local current = if isBoardPart then custom[CUSTOM_KEY[slot]] else (eq[slot] or "")
	-- «none / default» card first
	table.insert(list, {
		key = "",
		name = if isBoardPart then "Default" else "None",
		rarity = "Common",
		owned = true,
		equipped = current == "" or current == nil,
		none = not isBoardPart,
		status = if current == "" or current == nil then { text = "EQUIPPED", color = Style.Equipped.glow, stroke = Style.Equipped.edge } else { text = "DEFAULT" },
		build = isBoardPart and function()
			return Cosmetics.board(boardId, nil)
		end or nil,
		button = if current == "" or current == nil then { look = "equipped", text = "EQUIPPED", disabled = true } else { look = "equip", text = if isBoardPart then "RESET" else "TAKE OFF", act = "unequip", shine = true },
		sub = SLOT_NAME[slot],
	})
	for _, it in Cosmetics.list(slot) do
		-- v12 (Daniil 12.11): GRAPHIC shows only the graphics of the equipped board (Deck_<Board>_<Motif>, field Board) —
		-- no more Galaxy / Flames / Tiger ×2–4 from the other boards; the list rebuilds when the board changes
		if slot == "Graphic" and (if it.Board ~= nil then it.Board ~= boardId else not Cosmetics.hasDeck(boardId, it)) then
			continue
		end
		local noDeck = slot == "Graphic" and not Cosmetics.hasDeck(boardId, it)
		local status, button, owned = itemState(it, d, { equipped = current == it.Id, board = isBoardPart, noDeck = noDeck })
		table.insert(list, {
			key = it.Id,
			item = it,
			name = it.Name,
			rarity = it.Rarity,
			owned = owned,
			equipped = current == it.Id,
			status = status,
			button = button,
			swatch = slot == "EdgeColor" and it.Color or nil,
			image = Cosmetics.icon(it), -- fx-icons: flat icon instead of the 3D look
			dir = if Bridge.Cfg.Cosmetics.SlotKind(slot) == "Rider" then RIDER_DIR else nil,
			build = function()
				return Cosmetics.model(it, { board = if noDeck then nil else boardId })
			end,
		})
	end
	-- v11: the «none / default» card stays first; the items — owned rarest → common, then not owned (util/SortItems)
	local head = table.remove(list, 1)
	SortItems.sort(list, function(en)
		return en.owned
	end, function(en)
		return en.item
	end)
	table.insert(list, 1, head)
	return list
end

local function sourceLine(it)
	if not it then
		return ""
	end
	local s = it.Source
	if s == "Shop" then
		return if it.Level then ("Shop - from level %d"):format(it.Level) else "Shop"
	elseif s == "Level" then
		return ("Level %d reward"):format(it.Level or 1)
	elseif s == "Case" then
		local c = Bridge.Cfg.Cosmetics.CaseById[it.Case or ""]
		return c and ("From the %s"):format(c.Name) or "From cases"
	elseif s == "VIP" then
		return "VIP game pass"
	elseif s == "Robux" then
		return "Robux item"
	end
	return s or ""
end

---------------------------------------------------------------------------------------------------------------------
local function Preview(props)
	local en = props.entry
	local slide, animSlide = useTween(0)
	local pop, animPop = useTween(1)
	local flash, animFlash = useTween(1)
	React.useEffect(function()
		animSlide(1, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, {})
	React.useEffect(function()
		animPop(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.96)
		animFlash(1, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.55)
	end, { props.viewKey })
	if not en then
		return nil
	end
	local L = props.L
	local PW, PH = L.pw, L.ph
	local SW = PW - L.inX * 2
	local rarity = en.rarity or "Common"
	local rc = Style.RarityColor(rarity)
	local stats = props.stats
	local stageH = if stats then L.statsStageH else L.stageH
	local btn = en.button or {}
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(PW + 24, PH + 24),
		Position = slide:map(function(s)
			return UDim2.fromOffset(L.px - 12 - (1 - s) * 40, L.py - 12)
		end),
		BackgroundTransparency = 1,
		GroupTransparency = React.joinBindings({ s = slide, f = props.fade }):map(function(v)
			return 1 - math.clamp(v.s, 0, 1) * (v.f or 1)
		end),
	}, {
		Body = e("Frame", {
			Size = UDim2.fromOffset(PW, PH),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
		}, {
			Scale = e("UIScale", { Scale = pop }),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }),
			Fill = e("UIGradient", { Color = Theme.Seq(Style.RarityFill(rarity)), Rotation = 90 }),
			Rim = e(RarityFrame, { rarity = rarity, thickness = 3 }),
			Dots = e(Dots, { tile = 140, corner = 24, zIndex = 0 }),
			Stage = e("Frame", {
				Size = UDim2.fromOffset(SW, stageH),
				Position = UDim2.fromOffset(L.inX, L.stageY),
				BackgroundColor3 = Theme.Color.InkDeep,
				BackgroundTransparency = 0.72,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
				Spot = e("Frame", {
					Size = UDim2.fromOffset(if L.compact then stageH * 0.82 else stageH - 100, if L.compact then stageH * 0.82 else stageH - 100), Position = UDim2.new(0.5, 0, 0.5, -10), AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, ZIndex = 1,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				Model = e(ItemView, {
					key = props.viewKey,
					image = props.image,
					build = props.build,
					spin = 22,
					fill = props.fill or 0.8,
					dir = props.dir,
					zIndex = 3,
				}),
				Edge = props.swatch and e("Frame", {
					Size = UDim2.fromOffset(240, if L.compact then 12 else 16),
					Position = UDim2.new(0.5, 0, 1, if L.compact then -18 else -26),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundColor3 = props.swatch,
					ZIndex = 4,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Stroke = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }),
				}) or nil,
				Lock = not en.owned and e("ImageLabel", {
					Image = Style.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(L.lockSize, L.lockSize),
					Position = UDim2.fromOffset(SW - 12, 10), AnchorPoint = Vector2.new(1, 0), ZIndex = 6,
				}) or nil,
			}),
			Stats = stats and e(BoardStats, {
				key = "Stats_" .. stats.Id .. "_" .. (props.compare and props.compare.Id or ""),
				board = stats,
				compare = props.compare,
				size = Vector2.new(SW, L.statsH),
				position = UDim2.fromOffset(L.inX, L.stageY + stageH + 6),
				compact = L.compact,
				zIndex = 5,
			}) or nil,
			Rarity = e("Frame", {
				Size = UDim2.fromOffset(L.pill.X, L.pill.Y), Position = UDim2.fromOffset(L.inX, L.pillY),
				BackgroundColor3 = Theme.Color.Ink, ZIndex = 5,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Edge = e(RarityFrame, { rarity = rarity, thickness = 2 }),
				Label = e(StrokeText, { text = string.upper(Style.RarityName(rarity)), textSize = if L.compact then 21 else 22, color = rc, thickness = 1.5 }),
			}),
			Equipped = en.equipped and e(Badge, {
				kind = "tag",
				text = "EQUIPPED",
				size = UDim2.fromOffset(L.tag.X, L.tag.Y),
				position = UDim2.fromOffset(PW - L.inX, L.pillY),
				anchor = Vector2.new(1, 0),
				rotation = 0,
				textSize = if L.compact then 20 else 18,
				zIndex = 6,
			}) or nil,
			Name = e(StrokeText, {
				text = string.upper(en.name), textSize = L.nameSize, scaled = true, minSize = 24, thickness = 3,
				size = UDim2.fromOffset(SW, L.nameH), position = UDim2.fromOffset(L.inX, L.nameY), zIndex = 5,
			}),
			-- phone: no separate Sub row — the source line (or the sub when there is no source) under the name;
			-- with stats (BOARD slot) the line is skipped (the rarity pill already says it)
			Sub = L.subY and e(StrokeText, {
				text = en.sub or "", textSize = 22, color = Theme.Text.Muted, thickness = 2,
				size = UDim2.fromOffset(SW, 28), position = UDim2.fromOffset(L.inX, L.subY), zIndex = 5,
			}) or nil,
			Src = not (L.compact and stats) and e(StrokeText, {
				text = if L.subY == nil and (props.source or "") == "" then en.sub or "" else props.source or "",
				textSize = if L.compact then 21 else 19, thickness = 1.5, scaled = true, minSize = 12,
				color = if L.subY == nil and (props.source or "") == "" then Theme.Text.Muted else nil,
				size = UDim2.fromOffset(SW - 16, L.srcH), position = UDim2.fromOffset(L.inX + 8, L.srcY), zIndex = 5,
			}) or nil,
			Button = e(ActionButton, {
				look = btn.look or "equip",
				text = btn.text,
				size = UDim2.fromOffset(L.btnW, L.btnH),
				position = UDim2.fromOffset(PW / 2, L.btnY),
				textSize = math.min(btn.textSize or L.btnText, L.btnText),
				corner = 18,
				shine = btn.shine,
				disabled = btn.disabled,
				icon = btn.icon and e("ImageLabel", { Image = btn.icon, BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 40), LayoutOrder = 1 }) or nil,
				onActivated = props.onAction,
				zIndex = 6,
			}),
			Shine = e(Shine, { corner = 24, half = Theme.ShineCfg.HalfCard, index = 1, pause = 1, zIndex = 8 }),
			Flash = e("Frame", {
				Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = flash,
				ZIndex = 9, Interactable = false,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }) }),
		}),
	})
end

---------------------------------------------------------------------------------------------------------------------
local function Page(props)
	local slide, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, { props.slot })
	local L = props.L
	local PAGE, CARD, MARGIN, COLS = L.page, L.card, L.margin, L.cols
	local cell = Vector2.new(CARD.X + MARGIN * 2, CARD.Y + MARGIN * 2)
	local cards = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(0, 0),
			FillDirectionMaxCells = COLS,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	local owned = 0
	for i, en in props.list do
		if en.owned and en.key ~= "" then
			owned += 1
		end
		cards["C_" .. (en.key ~= "" and en.key or "_none")] = e(LockerCard, {
			entry = en,
			size = CARD,
			index = i,
			appearKey = props.slot,
			fade = props.fade,
			selected = en.key == props.selectedKey,
			onSelect = props.onSelect,
		})
	end
	local rows = math.ceil(#props.list / COLS)
	local total = #props.list - (if props.slot == "Board" then 0 else 1)
	-- v12: GRAPHIC of a board without its own graphics → only the Default card + a note under it (outside the grid)
	local empty = if props.emptyText and total == 0
		then e(StrokeText, {
			text = props.emptyText, textSize = L.emptySize, thickness = 2.5,
			size = UDim2.fromOffset(PAGE.X - 32, 48), position = UDim2.fromOffset(16, cell.Y + 24),
		})
		else nil
	return e("Frame", {
		Size = UDim2.fromOffset(PAGE.X, PAGE.Y - 64),
		Position = slide:map(function(s)
			return UDim2.fromOffset(L.pageX + (1 - s) * 16, L.pageY)
		end),
		BackgroundTransparency = 1,
	}, {
		Count = e(StrokeText, {
			text = ("%d/%d"):format(owned, total), textSize = 26, thickness = 2.5, xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(100, 40), position = L.countPos,
		}),
		Scroll = e("ScrollingFrame", {
			Size = UDim2.fromOffset(PAGE.X, PAGE.Y - 64),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = if L.compact then 8 else 6,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.5,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(0, rows * cell.Y + 8),
		}, cards),
		Empty = empty,
	})
end

local function Body(props)
	local L = props.L
	local d = useStore()
	local windows = useWindows()
	local tab, setTab = React.useState(props.tab or "Rider")
	local slot, setSlot = React.useState(props.slot or SLOTS[props.tab or "Rider"][1].id)
	local sel, setSel = React.useState(props.select) -- selected entry key (nil = the equipped one)
	local boardId = d and d.equippedBoard or Bridge.Cfg.Boards.Default
	local list = entries(slot, d, boardId)
	local en
	for _, x in list do
		if x.key == sel then
			en = x
		end
	end
	if not en then
		for _, x in list do
			if x.equipped then
				en = x
			end
		end
	end
	en = en or list[1]

	local function selectTab(id)
		if id ~= tab then
			setTab(id)
			setSlot(SLOTS[id][1].id)
			setSel(nil)
		end
	end
	local function selectSlot(id)
		if id ~= slot then
			setSlot(id)
			setSel(nil)
		end
	end

	-- preview model: board with custom + try-on / rider with gear + try-on / effect
	local eq = equippedMap(d)
	local viewKey, build, dir, fill, swatch
	local kind = if slot == "Board" then "Board" else Bridge.Cfg.Cosmetics.SlotKind(slot)
	if kind == "Board" then
		local b = if slot == "Board" and en then en.key else boardId
		local custom = table.clone(boardCustom(d, b))
		if slot ~= "Board" and en then
			custom[CUSTOM_KEY[slot]] = en.key
			if slot == "Graphic" and en.item and not Cosmetics.hasDeck(b, en.item) then
				custom.graphic = ""
			end
		end
		viewKey = ("B|%s|%s|%s|%s"):format(b, custom.graphic, custom.bindings, custom.edgeColor)
		build = function()
			return Cosmetics.board(b, custom)
		end
		local ec = custom.edgeColor ~= "" and Bridge.Cfg.Cosmetics.ById[custom.edgeColor]
		swatch = ec and ec.Color or nil
		fill = 0.75
	elseif kind == "Rider" then
		local wear = table.clone(eq)
		if en then
			wear[slot] = en.key
		end
		local parts = {}
		for _, s in Bridge.Cfg.Cosmetics.RiderSlots do
			table.insert(parts, wear[s] or "")
		end
		viewKey = "R|" .. table.concat(parts, ",")
		build = function()
			return Cosmetics.rider(wear)
		end
		dir, fill = RIDER_DIR, 0.72
	else
		viewKey = "F|" .. (en and en.key or "")
		build = if en and en.item then function()
			return Cosmetics.fx(en.item)
		end else function()
			return Cosmetics.board(boardId, boardCustom(d, boardId))
		end
		fill = 0.8
	end

	local function act()
		local b = en and en.button
		if not (b and b.act) then
			return
		end
		local Run = Bridge.Run
		if b.act == "board" then
			Run.EquipBoard(en.key)
		elseif b.act == "boardShop" then
			windows.open("Boards", { select = en.key })
		elseif b.act == "equip" then
			if kind == "Board" then
				Run.SetBoardCustom(boardId, slot, en.key)
			else
				Run.EquipItem(en.key)
			end
		elseif b.act == "unequip" then
			if kind == "Board" then
				Run.SetBoardCustom(boardId, slot, "")
			else
				Run.UnequipSlot(slot)
			end
		elseif b.act == "buy" then
			if b.need and b.need > 0 then
				Toast.show(("Need %s more Cash"):format(Style.Commas(b.need)), "bad")
			else
				Run.BuyItem(en.key)
			end
		elseif b.act == "cases" then
			windows.open("CashShop", { section = "Cases" }) -- v8: cases for Cash live in the CASH SHOP
		elseif b.act == "vip" then
			windows.open("Shop", { section = "Passes" })
		end
	end

	local onBoard = Bridge.Cfg.Boards.ById[boardId]
	local sub = en and en.sub
	if en and en.item then
		sub = SLOT_NAME[slot] .. (if kind == "Board" and onBoard then " - on " .. onBoard.Name else "")
	end
	local display = en and table.clone(en) or nil
	if display then
		display.sub = sub
	end
	return e(React.Fragment, nil, {
		Tabs = e(Tabs, { tabs = TABS, active = tab, onSelect = selectTab, position = L.tabsPos, tabSize = L.tabSize, gap = L.tabGap }),
		Slots = e("Frame", { Size = UDim2.fromOffset(L.slotsW, L.slotSize.Y + 6), Position = L.slotsPos, BackgroundTransparency = 1 }, {
			T = e(Tabs, {
				key = tab,
				tabs = SLOTS[tab],
				active = slot,
				onSelect = selectSlot,
				tabSize = if L.compact and #SLOTS[tab] < 5 then Vector2.new(122, L.slotSize.Y) else L.slotSize,
				gap = L.slotGap,
			}),
		}),
		Preview = e(Preview, {
			L = L,
			entry = display,
			viewKey = viewKey,
			build = build,
			image = if kind == "Fx" and en and en.item then Cosmetics.icon(en.item) else nil,
			dir = dir,
			fill = fill,
			swatch = swatch,
			source = en and en.item and sourceLine(en.item) or (if slot == "Board" and en and en.board then ("Board - %s"):format(Style.RarityName(en.rarity)) else ""),
			fade = windows.fade,
			onAction = act,
			-- BOARD slot: stats of the selected board, compared with the equipped one (BoardStats)
			stats = if slot == "Board" and en and en.board then en.board else nil,
			compare = if slot == "Board" and en and en.board and en.board.Id ~= boardId then Bridge.Cfg.Boards.ById[boardId] else nil,
		}),
		["Page_" .. slot] = e(Page, {
			L = L,
			slot = slot,
			list = list,
			selectedKey = en and en.key,
			fade = windows.fade,
			onSelect = setSel,
			emptyText = if slot == "Graphic" then "No graphics for this board" else nil,
		}),
	})
end

local function Locker(props)
	local windows = useWindows()
	local args = props.args or {}
	-- ui-phone v2: nil until measured (like the shop) — the body is built once, in the right layout
	local phone, setPhone = React.useState(nil)
	local L = if phone then PHONE else PC
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = function(rbx)
			setPhone(Theme.Tier(rbx.AbsoluteSize) == "phone")
		end,
		ref = function(rbx)
			if rbx and rbx.AbsoluteSize.X > 0 then
				task.defer(setPhone, Theme.Tier(rbx.AbsoluteSize) == "phone")
			end
		end,
	}, {
		Window = e(Window, {
			id = "Locker",
			title = "INVENTORY", -- v12 (Daniil 12.11): LOCKER → INVENTORY (window id stays "Locker")
			size = L.canvas,
			fit = L.canvas,
			visible = props.visible,
			onClosed = props.onClosed,
			onClose = function()
				windows.close("Locker")
			end,
		}, {
			Body = phone ~= nil and e(Body, { key = if phone then "phone" else "pc", L = L, tab = args.tab, slot = args.slot, select = args.select }) or nil,
		}),
	})
end

return Locker
