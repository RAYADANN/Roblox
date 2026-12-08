--!nonstrict
-- LevelUp (Snowboard ui v4, 10.11): compact level-up popup, top centre over everything (toast layer), one per
-- RunClient.LevelUp({level, cash, items}) — queued (several levels after one run come one after another).
-- Look: Kart plate (ice), the level star with the number, «LEVEL UP!» + «LEVEL 12», reward chips: +Cash (bill icon)
-- and each item as a rarity chip with its NAME and RARITY (studio rule: name + rarity on every item). Lives 3.2 s,
-- tap = next.
-- v6: every ITEM chip carries a small green EQUIP button (the same API as LOCKER: Run.EquipItem(id) for rider / effect
-- items, Run.SetBoardCustom(board, slot, id) for board parts); after the tap it reads EQUIPPED. With items the popup lives
-- 5.2 s and chips wrap to a second row (popup grows). In: drop from above + pop (Back 0.35 s), star punch 1.4 → 1; out: up 0.18 s.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local ActionButton = require(ui.components.ActionButton)

local e = React.createElement
local H = Theme.Hud
local LIFE = 3.2
local LIFE_ITEMS = 5.2 -- with an EQUIP button the player needs time to reach it
local W, ROW_W = 600, 460 -- popup width, chip area width
local CASH_W, ITEM_W = 130, 300

local function Chip(props)
	local c = props.color
	return e("Frame", {
		Size = UDim2.fromOffset(props.w, 40),
		Position = props.pos,
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = props.order,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Fill = e("UIGradient", { Color = Theme.Seq({ c:Lerp(Color3.new(1, 1, 1), 0.25), c:Lerp(Color3.new(), 0.2) }), Rotation = 90 }),
		Edge = e("UIStroke", { Color = c:Lerp(Color3.new(), 0.55), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Icon = props.icon and e("ImageLabel", {
			Image = props.icon,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.fromOffset(2, 0),
		}) or nil,
		T = e(StrokeText, {
			text = props.text,
			textSize = 20,
			scaled = true,
			minSize = 12,
			thickness = 2,
			stroke = c:Lerp(Color3.new(), 0.55),
			size = UDim2.new(1, (props.icon and -48 or -12) - (props.action and 100 or 0), 0, props.sub and 22 or 34),
			position = UDim2.fromOffset(props.icon and 42 or 6, props.sub and 1 or 3),
		}),
		Action = props.action and e(ActionButton, {
			look = if props.action.done then "equipped" else "equip",
			text = if props.action.done then "EQUIPPED" else "EQUIP",
			size = UDim2.fromOffset(if props.action.done then 100 else 84, 30),
			position = UDim2.new(1, -(if props.action.done then 56 else 48), 0.5, 0),
			textSize = if props.action.done then 16 else 20,
			corner = 9,
			disabled = props.action.done,
			shine = not props.action.done,
			zIndex = 6,
			onActivated = props.action.onActivated,
		}) or nil,
		Sub = props.sub and e(StrokeText, {
			text = props.sub,
			textSize = 13,
			thickness = 1.5,
			stroke = c:Lerp(Color3.new(), 0.55),
			size = UDim2.new(1, (props.icon and -48 or -12) - (props.action and 100 or 0), 0, 14),
			position = UDim2.fromOffset(props.icon and 42 or 6, 23),
		}) or nil,
	})
end

local function Popup(props)
	local info = props.info
	local y, animY = useTween(-160)
	local star, animStar = useTween(1.4)
	local equipped, setEquipped = React.useState({})
	local function equip(it) -- the same calls as LOCKER (windows/Locker act())
		local Run = Bridge.Run
		local d = Bridge.Store.Data
		if Bridge.Cfg.Cosmetics.SlotKind(it.Slot) == "Board" then
			Run.SetBoardCustom(d and d.equippedBoard or Bridge.Cfg.Boards.Default, it.Slot, it.Id)
		else
			Run.EquipItem(it.Id)
		end
		setEquipped(function(m)
			local c = table.clone(m)
			c[it.Id] = true
			return c
		end)
	end
	React.useEffect(function()
		animY(0, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, -160)
		animStar(1, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.6, 0.1)
		local t = task.delay(props.life - 0.2, function()
			animY(-170, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		return function()
			pcall(task.cancel, t)
		end
	end, {})
	local chips = {}
	local rowX, rows = 0, 1
	local function place(w)
		if rowX > 0 and rowX + w > ROW_W then
			rows += 1
			rowX = 0
		end
		local x, r = rowX, rows
		rowX += w + 8
		return UDim2.fromOffset(x, (r - 1) * 48)
	end
	if (info.cash or 0) > 0 then
		chips.Cash = e(Chip, { order = 0, w = CASH_W, pos = place(CASH_W), color = H.Green.fill[2], icon = Theme.Img.Cash, text = "+" .. Style.Commas(info.cash) })
	end
	for i, id in info.items or {} do
		if i > 3 then
			break
		end
		local it = Bridge.Cfg.Cosmetics.ById[id]
		if it then
			chips["I" .. i] = e(Chip, {
				order = i,
				w = ITEM_W,
				pos = place(ITEM_W),
				color = Style.RarityColor(it.Rarity),
				icon = it.Icon, -- fx-icons: flat icon of an effect (nil → text only)
				text = it.Name,
				sub = string.upper(Style.RarityName(it.Rarity)),
				action = {
					done = equipped[id] == true,
					onActivated = function()
						equip(it)
					end,
				},
			})
		end
	end
	local H_POP = 84 + rows * 48 + 4
	return e(Plate, {
		name = "LevelUp",
		size = UDim2.fromOffset(W, H_POP),
		position = y:map(function(v)
			return UDim2.new(0.5, 0, 0, 24 + v)
		end),
		anchor = Vector2.new(0.5, 0),
		fill = H.Dark.fill,
		edge = Theme.LevelBar.edge,
		thickness = 3,
		corner = 22,
		dots = 110,
		zIndex = 60,
		shine = true,
		onActivated = props.onSkip,
		hover = 1.0,
	}, {
		Star = e("Frame", { Size = UDim2.fromOffset(110, 110), Position = UDim2.fromOffset(66, 66), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4 }, {
			Scale = e("UIScale", { Scale = star }),
			Icon = e("ImageLabel", { Image = Theme.Img.Star, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }),
			N = e(StrokeText, { text = tostring(info.level), textSize = if info.level >= 100 then 36 else 46, thickness = 3, stroke = Theme.LevelBar.edge, zIndex = 5 }),
		}),
		Title = e(StrokeText, {
			text = "LEVEL UP!",
			textSize = 40,
			thickness = 3,
			gradient = Theme.Seq(H.Gold.fill),
			stroke = H.Gold.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(240, 44),
			position = UDim2.fromOffset(130, 10),
			zIndex = 4,
		}),
		Level = e(StrokeText, {
			text = "LEVEL " .. info.level,
			textSize = 26,
			thickness = 2.5,
			color = Theme.LevelBar.fill[1],
			stroke = Theme.LevelBar.edge,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(170, 44),
			position = UDim2.fromOffset(W - 190, 10),
			zIndex = 4,
		}),
		Chips = e("Frame", { Size = UDim2.fromOffset(ROW_W, rows * 48), Position = UDim2.fromOffset(130, 72), BackgroundTransparency = 1, ZIndex = 4 }, chips),
	})
end

local function LevelUp()
	local queue, setQueue = React.useState({})
	local n = React.useRef(0)
	useSignal(Bridge.Run.LevelUp, function(info)
		n.current += 1
		local item = { id = n.current, info = info }
		setQueue(function(q)
			local c = table.clone(q)
			table.insert(c, item)
			return c
		end)
	end)
	local cur = queue[1]
	React.useEffect(function()
		if not cur then
			return nil
		end
		local hasItems = cur.info.items ~= nil and #cur.info.items > 0
		local t = task.delay(if hasItems then LIFE_ITEMS else LIFE, function()
			setQueue(function(q)
				if q[1] and q[1].id == cur.id then
					local c = table.clone(q)
					table.remove(c, 1)
					return c
				end
				return q
			end)
		end)
		return function()
			pcall(task.cancel, t)
		end
	end, { cur and cur.id })
	if not cur then
		return nil
	end
	return e(Popup, {
		key = cur.id,
		info = cur.info,
		life = if cur.info.items ~= nil and #cur.info.items > 0 then LIFE_ITEMS else LIFE,
		onSkip = function()
			setQueue(function(q)
				local c = table.clone(q)
				table.remove(c, 1)
				return c
			end)
		end,
	})
end

return LevelUp
