--!nonstrict
-- Shop (Snowboard ui 09.11): the Robux shop 1:1 with the Kart KartShop (Daniil's shop video, Kart docs/references/shop):
-- 1295 × 826 canvas, SHOP title + basket icon top-left, VERTICAL TAB PILLS on the left (accent pill slides), ONE vertical
-- scroll of sections on the right (coloured section title + thin line, then cards 269 × 317 like the Kart Cash cards:
-- gradient of the section, dots, shine, title, description, green Robux price button, red POPULAR / BEST VALUE ribbon).
-- Tab click scrolls to its section; the tab of the section in view lights up.
-- Goods (EconomyConfig.Robux, coder-systems): Game Passes — x2 Cash 149, VIP 249 (Aurora + ×1.2 + tag), Comet board 399;
-- Cash — 2,500 / 12,000 / 40,000 for 49 / 199 / 499.
-- Buying: MarketplaceService:PromptGamePassPurchase / PromptProductPurchase with the ids from EconomyConfig; id = 0 (not
-- created yet) → in Studio RunClient.Dev("Robux.X2" | …) grants it, outside Studio a toast. Owned passes show OWNED.
-- v4 (10.11): section CASES between Game Passes and Cash — per case (CosmeticConfig.Cases: Gear, Style) one row of 3
-- cards x1 / x3 / x10 in the same card look: gift art + «x3» chip, name, top odds, green Cash button (RunClient.OpenCase)
-- + Robux button (RunClient.BuyCaseRobux); x10 carries the ribbon EPIC+ GUARANTEED (pity: any 10 opens hold an Epic+).
-- The roulette plays from UiRoot on RunClient.CaseOpened (ui/CaseOpening). VIP text = +25 % Cash + VIP items.
-- Props (from App): args = { section = "Passes" | "Cases" | "Cash" }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local Panel = require(ui.components.Panel)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Badge = require(ui.components.Badge)
local BoardView = require(ui.components.BoardView)
local Toast = require(ui.components.Toast)
local useAppear = require(ui.hooks.useAppear)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useTween = require(ui.hooks.useTween)
local FxClock = require(ui.util.FxClock)

local e = React.createElement
local R = Bridge.Cfg.Economy.Robux

local CW, CH = 269, 317
local rgbCase = Color3.fromRGB(100, 25, 70)
local Cosm = Bridge.Cfg.Cosmetics
local CARD_X = { 13, 295, 578 }

local SECTIONS = {
	{
		id = "Passes",
		title = "Game Passes",
		look = Theme.Section.Orange,
		outline = Theme.Windows.Zones.Edge,
		cards = {
			{ key = "CashX2", name = "x2 Cash", desc = "Double Cash from every run, forever", pass = R.Passes.CashX2, dev = "Robux.X2", owned = "cashX2", icon = Theme.Img.CashStack, badge = "POPULAR" },
			{ key = "VIP", name = "VIP", desc = "Aurora board, +25% Cash, Gold Helmet & Trail, VIP tag", pass = R.Passes.VIP, dev = "Robux.VIP", owned = "vip", board = "Aurora" },
			{ key = "Comet", name = "Comet Board", desc = "Legendary board with a special trail", pass = R.Passes.ExclusiveBoard, dev = "Robux.Comet", ownedBoard = "Comet", board = "Comet", badge = "LEGENDARY" },
		},
	},
	{
		id = "Cases",
		title = "Cases",
		look = Theme.Section.Pink,
		outline = rgbCase,
		cases = true,
	},
	{
		id = "Cash",
		title = "Cash",
		look = Theme.Section.Green,
		outline = Theme.Section.Green.Outline,
		cards = {
			{ key = "Pack1", name = "2,500 Cash", desc = "A handful of Cash", product = R.CashPacks[1], dev = "Robux.Pack1", icon = Theme.Img.Cash },
			{ key = "Pack2", name = "12,000 Cash", desc = "A stack of Cash", product = R.CashPacks[2], dev = "Robux.Pack2", icon = Theme.Img.CashStack, badge = "POPULAR" },
			{ key = "Pack3", name = "40,000 Cash", desc = "A mountain of Cash", product = R.CashPacks[3], dev = "Robux.Pack3", icon = Theme.Img.CashStack, badge = "BEST VALUE", big = true },
		},
	},
}

local function buy(c)
	local player = Bridge.Player
	local item = c.pass or c.product
	if item and item.Id and item.Id > 0 then
		if c.pass then
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
		else
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	elseif RunService:IsStudio() then
		Bridge.Run.Dev(c.dev) -- Studio: free grant while the Roblox id is 0 (coder-systems DevService)
		Toast.show("Studio: granted " .. c.name, "info")
	else
		Toast.show("Coming soon!", "info")
	end
end

local function RobuxPrice(props)
	local text = Style.Commas(props.price)
	return e(ActionButton, {
		look = if props.owned then "equipped" else "buy",
		text = if props.owned then "OWNED" else text,
		size = UDim2.fromOffset(219, 50),
		position = UDim2.new(0.5, 0, 1, -40),
		textSize = 26,
		corner = 12,
		disabled = props.owned,
		icon = not props.owned and e("ImageLabel", { Image = Theme.Img.Robux, BackgroundTransparency = 1, Size = UDim2.fromOffset(25, 25), LayoutOrder = 1 }) or nil,
		onActivated = props.onBuy,
	})
end

local function ShopCard(props)
	local c, S = props.card, props.section
	local a = useAppear(props.index, { stagger = 0.05 })
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(CW + 20, CH + 20),
		Position = UDim2.fromOffset(props.x - 10, props.y - 10),
		BackgroundTransparency = 1,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
	}, {
		Scale = e("UIScale", { Scale = a:map(function(v)
			return 0.88 + 0.12 * v
		end) }),
		Body = e(Panel, {
			size = UDim2.fromOffset(CW, CH),
			position = UDim2.fromOffset(10, 10),
			fill = S.look.Card,
			edge = S.outline,
			edgeThickness = 2.5,
			corner = 18,
			dotsTile = 140,
			shine = true,
			shineIndex = props.index,
		}, {
			Art = c.board and e("Frame", {
				Size = UDim2.fromOffset(230, 150),
				Position = UDim2.fromOffset(20, 18),
				BackgroundTransparency = 1,
			}, {
				Board = e(BoardView, { id = c.board, fill = 0.72 }),
			}) or e("ImageLabel", {
				Image = c.icon,
				BackgroundTransparency = 1,
				Size = if c.big then UDim2.fromOffset(170, 160) else UDim2.fromOffset(150, 140),
				Position = UDim2.new(0.5, 0, 0, if c.big then 14 else 22),
				AnchorPoint = Vector2.new(0.5, 0),
				ScaleType = Enum.ScaleType.Fit,
			}),
			Title = e(StrokeText, {
				text = c.name,
				textSize = 31,
				thickness = 2.5,
				stroke = S.outline,
				size = UDim2.fromOffset(CW - 10, 34),
				position = UDim2.fromOffset(5, 176),
			}),
			Desc = e(StrokeText, {
				text = c.desc,
				textSize = 17,
				thickness = 1.5,
				stroke = S.outline,
				wrapped = true,
				size = UDim2.fromOffset(CW - 24, 40),
				position = UDim2.fromOffset(12, 210),
			}),
			Buy = e(RobuxPrice, { price = (c.pass or c.product).PriceR, owned = props.owned, onBuy = function()
				buy(c)
			end }),
		}),
		Ribbon = c.badge and e(Badge, {
			text = c.badge,
			size = UDim2.fromOffset(148, 28),
			position = UDim2.fromOffset(10 + CW - 143 + 74, 10 - 1 + 14),
			rotation = 0,
			textSize = 17,
			zIndex = 30,
		}) or nil,
	})
end

-- v6: pity line from Store.CasePity(caseId) → (left, every); left = opens until the guaranteed Epic+ (1 = the next one).
--   x1:  «Epic+ in 7 opens» / «Epic+ on the NEXT open!»;  x3 / x10: «Epic+ inside!» once the pity falls inside the pack,
--   otherwise «Epic+ in N opens» (counted from the first open of the pack); no pity data yet → «Epic+ every N opens».
local function pityText(c, n)
	local left, every = Bridge.Store.CasePity(c.Id)
	if type(left) ~= "number" then
		return if n >= 10 then "1 Epic+ inside!" else ("Epic+ every %d opens"):format(c.PityEvery or 10)
	end
	if left <= 1 and n == 1 then
		return "Epic+ on the NEXT open!"
	elseif left <= n then
		return "Epic+ inside!"
	end
	return ("Epic+ in %d opens"):format(left)
end

-- v4: one case × count card (Cash + Robux buttons)
local function CaseCard(props)
	local c, n, S = props.case, props.count, props.section
	local a = useAppear(props.index, { stagger = 0.05 })
	local price = c.Cash["x" .. n] or 0
	local rob = c.Robux["x" .. n]
	local can = (props.cash or 0) >= price
	-- the two rarest odds of the case
	local odds = {}
	for _, r in { "Legendary", "Epic" } do
		if (c.Odds[r] or 0) > 0 then
			local total = 0
			for _, w in c.Odds do
				total += w
			end
			table.insert(odds, ("%s %s%%"):format(r, (string.gsub(("%.1f"):format(c.Odds[r] / total * 100), "%.0$", ""))))
		end
	end
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(CW + 20, CH + 20),
		Position = UDim2.fromOffset(props.x - 10, props.y - 10),
		BackgroundTransparency = 1,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
	}, {
		Scale = e("UIScale", { Scale = a:map(function(v)
			return 0.88 + 0.12 * v
		end) }),
		Body = e(Panel, {
			size = UDim2.fromOffset(CW, CH),
			position = UDim2.fromOffset(10, 10),
			fill = S.look.Card,
			edge = S.outline,
			edgeThickness = 2.5,
			corner = 18,
			dotsTile = 140,
			shine = true,
			shineIndex = props.index,
		}, {
			Art = e("ImageLabel", {
				Image = Theme.Img.Gift,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(120 + n * 4, 112 + n * 4),
				Position = UDim2.new(0.5, 0, 0, 20),
				AnchorPoint = Vector2.new(0.5, 0),
				ScaleType = Enum.ScaleType.Fit,
			}),
			Count = e(StrokeText, {
				text = "x" .. n,
				textSize = 46,
				thickness = 3,
				stroke = S.outline,
				rotation = 8,
				size = UDim2.fromOffset(90, 50),
				position = UDim2.fromOffset(CW - 100, 92),
				zIndex = 4,
			}),
			Title = e(StrokeText, {
				text = c.Name,
				textSize = 31,
				thickness = 2.5,
				stroke = S.outline,
				size = UDim2.fromOffset(CW - 10, 34),
				position = UDim2.fromOffset(5, 150),
			}),
			Desc = e(StrokeText, {
				text = table.concat(odds, "  -  "),
				textSize = 17,
				thickness = 1.5,
				stroke = S.outline,
				size = UDim2.fromOffset(CW - 24, 22),
				position = UDim2.fromOffset(12, 186),
			}),
			Pity = e(StrokeText, {
				text = pityText(c, n),
				textSize = 16,
				color = Color3.fromRGB(240, 215, 255),
				thickness = 1.5,
				stroke = S.outline,
				size = UDim2.fromOffset(CW - 24, 20),
				position = UDim2.fromOffset(12, 208),
			}),
			Cash = e(ActionButton, {
				look = if can then "buy" else "locked",
				text = Style.Commas(price),
				size = UDim2.fromOffset(150, 50),
				position = UDim2.new(0, 14 + 75, 1, -40),
				textSize = 24,
				corner = 12,
				icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 30), LayoutOrder = 1 }),
				onActivated = function()
					if can then
						Bridge.Run.OpenCase(c.Id, n)
					else
						Toast.show(("Need %s more Cash"):format(Style.Commas(price - (props.cash or 0))), "bad")
					end
				end,
			}),
			Robux = rob and e(ActionButton, {
				look = "blue",
				text = tostring(rob.PriceR),
				size = UDim2.fromOffset(88, 50),
				position = UDim2.new(1, -14 - 44, 1, -40),
				textSize = 22,
				corner = 12,
				icon = e("ImageLabel", { Image = Theme.Img.Robux, BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 22), LayoutOrder = 1 }),
				onActivated = function()
					Bridge.Run.BuyCaseRobux(c.Id, n)
				end,
			}) or nil,
		}),
		Ribbon = n >= 10 and e(Badge, {
			text = "EPIC+ GUARANTEED",
			size = UDim2.fromOffset(196, 28),
			position = UDim2.fromOffset(10 + CW - 98 + 10, 10 - 1 + 14),
			rotation = 0,
			textSize = 15,
			zIndex = 30,
		}) or (n == 3 and e(Badge, {
			text = "POPULAR",
			size = UDim2.fromOffset(148, 28),
			position = UDim2.fromOffset(10 + CW - 143 + 74, 10 - 1 + 14),
			rotation = 0,
			textSize = 17,
			zIndex = 30,
		})) or nil,
	})
end

local function sectionRows(S)
	return if S.cases then #Cosm.Cases else 1
end

local function Section(props)
	local S = props.section
	local kids = {
		Title = e(StrokeText, {
			text = S.title,
			textSize = 40,
			color = S.look.Header,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(320, 50),
			position = UDim2.fromOffset(14, 0),
		}),
		Line = e("Frame", {
			Size = UDim2.fromOffset(500, 3),
			Position = UDim2.fromOffset(347, 23),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
		}),
	}
	if S.cases then
		for ci, c in Cosm.Cases do
			for j, n in { 1, 3, 10 } do
				kids[("Case%s_%d"):format(c.Id, n)] = e(CaseCard, {
					case = c,
					count = n,
					section = S,
					cash = props.data and props.data.cash or 0,
					index = props.base + (ci - 1) * 3 + j,
					x = CARD_X[j],
					y = 61 + (ci - 1) * (CH + 24),
				})
			end
		end
	end
	for j, c in S.cards or {} do
		local owned = (c.owned and props.data and props.data[c.owned] == true) or (c.ownedBoard and Bridge.Store.Owns(c.ownedBoard)) or false
		kids["Card" .. j] = e(ShopCard, { card = c, section = S, index = props.base + j, x = CARD_X[j], y = 61, owned = owned })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(870, 61 + sectionRows(S) * (CH + 24)),
		Position = UDim2.fromOffset(0, props.y),
		BackgroundTransparency = 1,
	}, kids)
end

local SECTION_H = 61 + CH + 29
-- v4: sections have 1..n rows of cards → cumulative tops
local TOPS, CONTENT_H = {}, 15
for i, S in SECTIONS do
	TOPS[i] = CONTENT_H
	CONTENT_H += SECTION_H + (sectionRows(S) - 1) * (CH + 24)
end

local function Body(props)
	local data = useStore()
	local first = props.section or "Passes"
	local active, setActive = React.useState(first)
	local scrollRef = React.useRef(nil)
	local scrollY, animScroll = useTween(0)
	local driving = React.useRef(false)

	local function indexOf(id)
		for i, S in SECTIONS do
			if S.id == id then
				return i
			end
		end
		return 1
	end
	local function goTo(id)
		setActive(id)
		local sc = scrollRef.current
		local target = TOPS[indexOf(id)] - 15
		driving.current = true
		animScroll(target, 0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, sc and sc.CanvasPosition.Y or 0, nil, function()
			driving.current = false
		end)
	end
	React.useEffect(function()
		if first ~= "Passes" then
			task.defer(goTo, first)
		end
		return FxClock.add(function()
			local sc = scrollRef.current
			if not sc then
				return
			end
			if driving.current then
				sc.CanvasPosition = Vector2.new(0, scrollY:getValue())
			end
		end)
	end, {})

	local tabs = {}
	for _, S in SECTIONS do
		table.insert(tabs, { id = S.id, label = S.title })
	end
	local sections = {}
	for i, S in SECTIONS do
		sections[S.id] = e(Section, { section = S, y = TOPS[i], base = (i - 1) * 3, data = data })
	end
	return e(React.Fragment, nil, {
		Tabs = e(Tabs, {
			tabs = tabs,
			active = active,
			vertical = true,
			tabSize = Vector2.new(252, 69),
			gap = 7,
			position = UDim2.fromOffset(28, 182),
			onSelect = goTo,
		}),
		Scroll = e("ScrollingFrame", {
			ref = scrollRef,
			Size = UDim2.fromOffset(890, 768),
			Position = UDim2.fromOffset(298, 30),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.55,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			CanvasSize = UDim2.fromOffset(0, CONTENT_H + 300),
			[React.Change.CanvasPosition] = function(rbx)
				if driving.current then
					return
				end
				local y = rbx.CanvasPosition.Y + SECTION_H * 0.35
				local i = 1
				for k = 1, #SECTIONS do
					if y >= TOPS[k] then
						i = k
					end
				end
				local id = SECTIONS[i].id
				setActive(function(old)
					return if old == id then old else id
				end)
			end,
		}, {
			Content = e("Frame", { Size = UDim2.fromOffset(870, CONTENT_H), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1 }, sections),
		}),
	})
end

local function Shop(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Shop",
		title = "SHOP",
		headerSize = 60,
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Shop")
		end,
	}, {
		Body = e(Body, { section = args.section }),
	})
end

return Shop
