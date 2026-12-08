--!nonstrict
-- Shop/Sections (Snowboard ui v8, 11.11): the sections of the TWO shops (Daniil 13:56):
--   ROBUX SHOP (window "Shop")     — only Robux goods: Featured (Starter Pack, weekly teaser, best bundle) · Passes ·
--                                    Cases (R$ buttons; Secret Case first) · Bundles · Weekly (R$ items) · Boards (R$) · Cash packs
--   CASH SHOP  (window "CashShop") — only Cash goods: Boards (Cash, level-locked) · Cases (Cash buttons) · Weekly (Cash
--                                    items) · Gear (CosmeticConfig Source "Shop")
-- Each section = Sections.<Fn>(ctx) → { h = content height (design px), kids = { elements } } laid out at x 0..870,
-- or nil when it has nothing to sell (the section and its tab are skipped).
-- ctx = { kind ("Robux" | "Cash"), data (Store.Data), cash, level, phone, base (appear index), go(sectionId), contents(caseId), hl }.
-- Purchases only through the coder-systems API: RunClient.BuyProduct(key) (passes, boards, bundles, Starter, Cash packs),
-- BuyWeekly(id), OpenCase(id, n) for Cash, BuyCaseRobux(id, n), BuyBoard(id), BuyItem(id); owned → OWNED / EQUIP.
-- v8 layout rules (one grid): card inner padding PAD = 24 (small 4-column cards 16); every price lives in ONE block
-- P.Offer anchored to the card's bottom-right corner: struck value + −N % in a row right above the button, ribbons
-- (POPULAR / GUARANTEED) on the button's top edge, «x3» inside the button. Card ribbons sit on the card's top edge,
-- inside the card width (the CanvasGroup margin M = 24 keeps them from being clipped).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local SortItems = require(ui.util.SortItems)
local Panel = require(ui.components.Panel)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Badge = require(ui.components.Badge)
local RarityPlate = require(ui.components.RarityPlate)
local Toast = require(ui.components.Toast)
local useAppear = require(ui.hooks.useAppear)
local useFx = require(ui.hooks.useFx)
local P = require(script.Parent.Parts)

local e = React.createElement
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local W = 870
local GAP = 18
local HALF = (W - GAP) / 2 -- 426
local PAD = 24 -- card inner padding (big cards)
local SPAD = 16 -- small 4-column cards
local M = 24 -- CanvasGroup margin around a card: ribbons / glow / button hover never get clipped
local BTN = 72 -- big card buy button height
local COL4 = (W - 3 * GAP) / 4 -- 204

local S = {}

-- section looks (Theme.Section colours + a few shop-only ones)
local LOOK = {
	Gold = { fill = { rgb(255, 214, 96), rgb(250, 150, 50), rgb(214, 86, 40) }, edge = rgb(110, 45, 15) },
	Vip = { fill = { rgb(110, 80, 34), rgb(62, 44, 18), rgb(30, 20, 10) }, edge = rgb(255, 200, 70) },
	Green = { fill = Theme.Section.Green.Card, edge = Theme.Section.Green.Outline },
	Blue = { fill = Theme.Section.Blue.Card, edge = rgb(30, 40, 90) },
	Pink = { fill = Theme.Section.Pink.Card, edge = rgb(100, 25, 70) },
	Turq = { fill = Theme.Section.Turquoise.Card, edge = rgb(14, 64, 78) },
	Orange = { fill = Theme.Section.Orange.Card, edge = rgb(110, 45, 15) },
	Night = { fill = { rgb(84, 104, 190), rgb(48, 60, 132), rgb(26, 32, 82) }, edge = rgb(10, 16, 50) },
	Secret = { fill = { rgb(60, 36, 96), rgb(22, 12, 38), rgb(6, 4, 12) }, edge = rgb(6, 4, 12) },
	Coin = { fill = { rgb(255, 226, 120), rgb(240, 170, 50), rgb(190, 110, 25) }, edge = rgb(100, 50, 8) }, -- Cash shop
	Epic = { fill = { rgb(186, 120, 255), rgb(120, 52, 220), rgb(60, 20, 130) }, edge = rgb(36, 10, 76) }, -- offers_onboarding: Limited Offer
}
S.LOOK = LOOK

S.TITLES = {
	Featured = { "Featured", Theme.Color.Gold },
	Passes = { "Passes", Theme.Section.Orange.Header },
	Bundles = { "Bundles", Theme.Section.Blue.Header },
	Weekly = { "Weekly", Theme.Section.Turquoise.Header },
	Cases = { "Cases", Theme.Section.Pink.Header },
	Boards = { "Boards", rgb(140, 225, 255) },
	Cash = { "Cash", Theme.Section.Green.Header },
	Gear = { "Gear", rgb(255, 200, 120) },
}

-- section order and functions of each shop (filled below, after the functions)
S.SHOPS = {}

-- v7: highlighted product (lobby showcase → WindowStore.open("Shop", {section, product})): gold ring pulsing
local function Glow(props)
	local pulse = useFx.pulse(0, 0.6, 1.1)
	return e("Frame", {
		Size = UDim2.fromOffset(props.w + 10, props.h + 10),
		Position = UDim2.fromOffset(M - 5, M - 5),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 25) }),
		Ring = e("UIStroke", { Color = rgb(255, 236, 120), Thickness = 6, Transparency = pulse, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

-- ctx.hl(key, y): true when this card is the product to highlight (records its y for the scroll)
local function hl(ctx, key, y)
	return ctx.hl ~= nil and ctx.hl(key, y) == true
end

-- card shell: appears (fade + scale 0.9 → 1, staggered), Panel inside, ribbon on the top edge (inside the card width)
local function Card(props)
	local a = useAppear(props.index or 1, { stagger = 0.04 })
	local look = props.look
	local rw = if props.ribbon then math.max(120, Style.TextWidth(props.ribbon, 19) + 34 + (if props.ribbonIcon then 23 else 0)) else 0
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(props.w + 2 * M, props.h + 2 * M),
		Position = UDim2.fromOffset(props.x - M, props.y - M),
		BackgroundTransparency = 1,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
	}, {
		Scale = e("UIScale", { Scale = a:map(function(v)
			return 0.9 + 0.1 * v
		end) }),
		Body = e(Panel, {
			size = UDim2.fromOffset(props.w, props.h),
			position = UDim2.fromOffset(M, M),
			fill = look.fill,
			edge = look.edge,
			edgeThickness = props.edgeThickness or 3,
			corner = 20,
			dotsTile = 140,
			shine = props.shine ~= false,
			shineIndex = props.index,
		}, props.children),
		Glow = props.hl and e(Glow, { w = props.w, h = props.h }) or nil,
		Ribbon = props.ribbon and e(Badge, {
			text = props.ribbon,
			icon = props.ribbonIcon,
			size = UDim2.fromOffset(rw, 32),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.fromOffset(M + props.w - 18, M),
			rotation = 0,
			textSize = 19,
			zIndex = 30,
		}) or nil,
	})
end
S.Card = Card

local function title(text, size, x, y, w, stroke, color, xAlign)
	return e(StrokeText, {
		text = text,
		textSize = size,
		color = color,
		stroke = stroke,
		thickness = if size >= 40 then 3 else 2.5,
		xAlign = xAlign or Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(w, size + 8),
		position = UDim2.fromOffset(x, y),
		zIndex = 4,
	})
end

local function buyKey(key)
	Bridge.Run.BuyProduct(key)
end

local function needCash(n)
	Toast.show(("Need %s more Cash"):format(Style.Commas(n)), "bad")
end

-- bottom-right corner of a card with padding p
local function corner(p)
	return UDim2.new(1, -p, 1, -p)
end

-- weekly items of one currency
local function weeklyOf(kind)
	local out = {}
	for _, it in Bridge.Run.Weekly().items do
		if (kind == "Robux" and it.PriceR) or (kind == "Cash" and it.Cash) then
			table.insert(out, it)
		end
	end
	return out
end

-- ── FEATURED (Robux) ─────────────────────────────────────────────────────────────────────────────────────────
local function bestBundle(data)
	local best, bestS = nil, -1
	for _, b in Bridge.Cfg.Bundles.List do
		local owned = data and table.find(data.bundles or {}, b.Id) ~= nil
		local s = Bridge.Cfg.Bundles.Savings(b.Id)
		if not owned and s > bestS then
			best, bestS = b, s
		end
	end
	return best or Bridge.Cfg.Bundles.List[1]
end

-- offers_onboarding (Daniil 19:39): Limited Offer card on top of FEATURED while the offer runs (24 h from the first join,
-- server time; hidden when expired or the board is owned). Struck regular price, −N %, live «ENDS IN» timer.
local OFFER_H = 300
local function OfferCard(ctx, y)
	local o = Bridge.Cfg.Economy.Robux.LimitedOffer
	local b = o and Bridge.Cfg.Boards.ById[o.Board]
	if not (b and Bridge.Run.OfferSecondsLeft and Bridge.Run.OfferSecondsLeft() > 0) then
		return nil
	end
	local look = LOOK.Epic
	local value = b.PriceR or o.PriceR
	local save = math.max(0, math.floor((1 - o.PriceR / value) * 100 + 0.5))
	local key = "Offer." .. o.Board
	return e(Card, { x = 0, y = y, w = W, h = OFFER_H, look = look, hl = hl(ctx, key, y), edgeThickness = 4, index = ctx.base + 1, ribbon = "24H ONLY!" }, {
		Glow = e("ImageLabel", { Image = "rbxassetid://243664672", BackgroundTransparency = 1, ImageColor3 = rgb(220, 160, 255), ImageTransparency = 0.25, Size = UDim2.fromOffset(420, 320), Position = UDim2.fromOffset(-20, -10), ZIndex = 1 }),
		Board = e(P.Model, { info = P.info(o.Board, "Board"), size = UDim2.fromOffset(350, 250), position = UDim2.fromOffset(PAD - 6, 26), fill = 0.68, zIndex = 2 }),
		Title = title("LIMITED OFFER", 52, 400, 14, 440, look.edge, rgb(255, 236, 120)),
		Name = title(b.Name, 36, 402, 76, 260, look.edge),
		Rarity = e(RarityPlate, { rarity = b.Rarity, size = UDim2.fromOffset(110, 32), position = UDim2.fromOffset(406 + Style.TextWidth(b.Name, 36) + 12, 84), textSize = 20, zIndex = 4 }),
		Timer = e(P.Timer, { secondsLeft = Bridge.Run.OfferSecondsLeft, prefix = "ENDS IN ", textSize = 30, color = rgb(255, 110, 110), stroke = rgb(60, 6, 20), xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(420, 36), position = UDim2.fromOffset(404, 128), zIndex = 4 }),
		Offer = e(P.Offer, { price = o.PriceR, value = value, save = save, size = Vector2.new(260, 76), position = corner(PAD), shine = true, zIndex = 5, onBuy = function()
			buyKey(key)
		end }),
	})
end
S.OfferCard = OfferCard

local STARTER_H = 320
function S.Featured(ctx)
	local kids, y = {}, 0
	local data = ctx.data
	local offer = OfferCard(ctx, y)
	if offer then
		kids.Offer = offer
		y += OFFER_H + GAP
	end
	local sp = Bridge.Cfg.Economy.Robux.StarterPack
	if not (data and data.starterPack) then
		local look = LOOK.Gold
		local save = math.max(0, math.floor((1 - sp.PriceR / sp.ValueR) * 100 + 0.5))
		local trail = sp.Items[1] and P.info(sp.Items[1], "Item")
		kids.Starter = e(Card, { x = 0, y = y, w = W, h = STARTER_H, look = look, hl = hl(ctx, "Starter", y), index = ctx.base + 1, ribbon = "ONE TIME ONLY!" }, {
			Glow = e("ImageLabel", { Image = "rbxassetid://243664672", BackgroundTransparency = 1, ImageColor3 = rgb(255, 245, 190), ImageTransparency = 0.25, Size = UDim2.fromOffset(420, 320), Position = UDim2.fromOffset(-20, -10), ZIndex = 1 }),
			Board = e(P.Model, { info = P.info(sp.BoardPool[1], "Board"), size = UDim2.fromOffset(300, 200), position = UDim2.fromOffset(PAD - 6, 30), fill = 0.7, zIndex = 2 }),
			Random = e(Badge, { kind = "tag", text = "RANDOM EPIC!", fill = Style.RarityFill("Epic"), edge = Style.RarityEdge("Epic"), size = UDim2.fromOffset(170, 34), position = UDim2.fromOffset(168, 252), textSize = 20, zIndex = 5 }),
			Trail = trail and e(P.Thumb, { info = trail, size = Vector2.new(96, 110), position = UDim2.fromOffset(300, 40), zIndex = 3 }) or nil,
			CashImg = e("ImageLabel", { Image = Theme.Img.CashStack, BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 90), Position = UDim2.fromOffset(300, 166), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Title = title("STARTER PACK", 54, 420, 16, 420, look.edge),
			Bullets = e(P.Bullets, {
				lines = { "+Random EPIC board", ("+%s Cash"):format(Style.Commas(sp.Cash)), "+" .. (trail and trail.name or "Trail") },
				accentN = 1,
				accent = rgb(255, 250, 200),
				stroke = look.edge,
				textSize = 28,
				size = UDim2.fromOffset(420, 104),
				position = UDim2.fromOffset(424, 80),
				zIndex = 4,
			}),
			Offer = e(P.Offer, { price = sp.PriceR, value = sp.ValueR, save = save, size = Vector2.new(260, 76), position = corner(PAD), shine = true, zIndex = 5, onBuy = function()
				buyKey("Starter")
			end }),
		})
		y += STARTER_H + GAP
	end
	-- weekly teaser (only the Robux exclusives — Cash ones are in the Cash shop)
	local wk = weeklyOf("Robux")
	local bx = 0
	if #wk > 0 then
		local wkKids = {
			Title = title("WEEKLY SHOWCASE", 34, PAD, 16, 380, LOOK.Turq.edge),
			Timer = e(P.Timer, { secondsLeft = Bridge.Run.WeeklySecondsLeft, prefix = "New in ", textSize = 24, stroke = rgb(70, 10, 20), xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(300, 30), position = UDim2.fromOffset(PAD + 2, 58), zIndex = 4 }),
			View = e(ActionButton, { look = "blue", text = "VIEW", size = UDim2.fromOffset(HALF - 2 * PAD, BTN), anchor = Vector2.new(1, 1), position = corner(PAD), textSize = 32, corner = 14, onActivated = function()
				ctx.go("Weekly")
			end }),
		}
		local tw = math.floor((HALF - 2 * PAD - 2 * 12) / 3)
		for i, it in wk do
			if i <= 3 then
				wkKids["T" .. i] = e(P.Thumb, { info = P.info(it.Id, it.Kind), size = Vector2.new(tw, 104), position = UDim2.fromOffset(PAD + (i - 1) * (tw + 12), 94), zIndex = 3 })
			end
		end
		kids.Weekly = e(Card, { x = 0, y = y, w = HALF, h = 300, look = LOOK.Turq, index = ctx.base + 2 }, wkKids)
		bx = HALF + GAP
	end
	-- top bundle
	local b = bestBundle(data)
	local owned = data and table.find(data.bundles or {}, b.Id) ~= nil
	local board = b.Boards[1] and P.info(b.Boards[1], "Board")
	kids.Bundle = e(Card, { x = bx, y = y, w = HALF, h = 300, look = LOOK.Pink, index = ctx.base + 3, ribbon = "BEST DEAL" }, {
		Title = title(b.Name, 34, PAD, 16, 260, LOOK.Pink.edge),
		Board = board and e(P.Model, { info = board, size = UDim2.fromOffset(220, 100), position = UDim2.fromOffset(PAD - 10, 58), zIndex = 2 }) or nil,
		Item = b.Items[1] and e(P.Thumb, { info = P.info(b.Items[1], "Item"), size = Vector2.new(96, 100), position = UDim2.fromOffset(240, 58), zIndex = 3 }) or nil,
		Offer = e(P.Offer, { price = b.PriceR, value = b.ValueR, save = Bridge.Cfg.Bundles.Savings(b.Id), size = Vector2.new(HALF - 2 * PAD, BTN), position = corner(PAD), state = owned and "owned" or nil, zIndex = 5, onBuy = function()
			buyKey("Bundle." .. b.Id)
		end }),
	})
	y += 300
	return { h = y, kids = kids }
end

-- ── PASSES (Robux) ───────────────────────────────────────────────────────────────────────────────────────────
local VIP_H, X2_H = 300, 290
function S.Passes(ctx)
	local data = ctx.data or {}
	local R = Bridge.Cfg.Economy.Robux.Passes
	local kids = {}
	local look = LOOK.Vip
	kids.Vip = e(Card, { x = 0, y = 0, w = W, h = VIP_H, look = look, hl = hl(ctx, "Pass.VIP", 0), edgeThickness = 4, index = ctx.base + 1 }, {
		Glow = e("ImageLabel", { Image = "rbxassetid://243664672", BackgroundTransparency = 1, ImageColor3 = rgb(255, 210, 110), ImageTransparency = 0.35, Size = UDim2.fromOffset(420, 330), Position = UDim2.fromOffset(-30, -15), ZIndex = 1 }),
		Board = e(P.Model, { info = P.info(R.VIP.Board or "Aurora", "Board"), size = UDim2.fromOffset(340, 240), position = UDim2.fromOffset(PAD - 4, 30), fill = 0.68, zIndex = 2 }),
		Rarity = e(RarityPlate, { rarity = (Bridge.Cfg.Boards.ById[R.VIP.Board or "Aurora"] or {}).Rarity or "Legendary", size = UDim2.fromOffset(150, 34), position = UDim2.fromOffset(PAD + 95, VIP_H - PAD - 34), textSize = 22, zIndex = 4 }), -- offers_onboarding: LEGENDARY under the VIP board
		Title = e(StrokeText, {
			text = "VIP Pass",
			textSize = 62,
			color = Theme.Color.Gold,
			gradient = Theme.Seq({ rgb(255, 245, 170), rgb(255, 196, 50) }),
			stroke = rgb(60, 34, 6),
			thickness = 3.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(440, 70),
			position = UDim2.fromOffset(390, 14),
			zIndex = 4,
		}),
		Bullets = e(P.Bullets, {
			lines = { "+VIP Board Aurora LEGENDARY", "+25% Cash forever", "+Gold Trail & Aurora Scarf", "+[VIP] Chat Tag" }, -- offers_onboarding: Aurora → Legendary
			accentN = 1,
			accent = Theme.Rarity.Legendary.Color,
			textSize = 26,
			stroke = rgb(40, 24, 6),
			size = UDim2.fromOffset(440, 130),
			position = UDim2.fromOffset(394, 84),
			zIndex = 4,
		}),
		Offer = e(P.Offer, { price = R.VIP.PriceR, size = Vector2.new(230, 76), position = corner(PAD), state = data.vip and "owned" or nil, zIndex = 5, onBuy = function()
			buyKey("Pass.VIP")
		end }),
	})
	local function x2(key, field, name, img, lines, lk, i)
		local owned = data[field] == true
		local cy = VIP_H + GAP
		return e(Card, { x = (i - 1) * (HALF + GAP), y = cy, w = HALF, h = X2_H, look = lk, hl = hl(ctx, "Pass." .. key, cy), index = ctx.base + 1 + i, ribbon = not owned and "ONLY 2" or nil, ribbonIcon = Theme.Img.Robux }, {
			Icon = e("ImageLabel", { Image = img, BackgroundTransparency = 1, Size = UDim2.fromOffset(110, 100), Position = UDim2.fromOffset(PAD - 4, 18), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Title = title(name, 46, 150, 34, 250, lk.edge),
			Bullets = e(P.Bullets, { lines = lines, textSize = 23, stroke = lk.edge, size = UDim2.fromOffset(HALF - 2 * PAD, 60), position = UDim2.fromOffset(PAD, 124), zIndex = 4 }),
			Offer = e(P.Offer, { price = R[key].PriceR, size = Vector2.new(HALF - 2 * PAD, BTN), position = corner(PAD), state = owned and "owned" or nil, zIndex = 5, onBuy = function()
				buyKey("Pass." .. key)
			end }),
		})
	end
	kids.CashX2 = x2("CashX2", "cashX2", "x2 CASH", Theme.Img.CashStack, { "Double Cash from every run", "Forever - stacks with VIP" }, LOOK.Green, 1)
	kids.XpX2 = x2("XpX2", "xpX2", "x2 XP", Theme.Img.Star, { "Double XP from every run", "Level up and unlock boards 2x faster" }, LOOK.Blue, 2)
	return { h = VIP_H + GAP + X2_H, kids = kids }
end

-- ── BUNDLES (Robux) ──────────────────────────────────────────────────────────────────────────────────────────
local BUNDLE_H = 240
function S.Bundles(ctx)
	local data = ctx.data or {}
	local kids = {}
	local looks = { LOOK.Turq, LOOK.Pink, LOOK.Blue, LOOK.Night, LOOK.Gold }
	for i, b in Bridge.Cfg.Bundles.List do
		local lk = looks[(i - 1) % #looks + 1]
		local owned = table.find(data.bundles or {}, b.Id) ~= nil
		local row = {
			Title = title(b.Name, 38, PAD, 12, 380, lk.edge),
		}
		-- contents: board (big) + up to 3 items, x = PAD.. ≤ 620 (the price block starts at 626)
		local x = PAD - 8
		for j, id in b.Boards do
			if j <= 1 then
				row["B" .. j] = e(P.Thumb, { info = P.info(id, "Board"), size = Vector2.new(170, 150), position = UDim2.fromOffset(x, 66), showName = true, nameSize = 18, zIndex = 3 })
				x += 178
			end
		end
		for j, id in b.Items do
			if j <= 3 then
				row["Plus" .. j] = title("+", 40, x - 4, 112, 30, lk.edge, nil, Enum.TextXAlignment.Center)
				x += 22
				row["I" .. j] = e(P.Thumb, { info = P.info(id, "Item"), size = Vector2.new(116, 150), position = UDim2.fromOffset(x, 66), showName = true, nameSize = 16, zIndex = 3 })
				x += 122
			end
		end
		if b.Cash > 0 then
			row.CashChip = e(StrokeText, {
				text = "+" .. Style.Commas(b.Cash) .. " Cash",
				textSize = 24,
				color = Theme.Hud.Money.text,
				stroke = Theme.Hud.Money.stroke,
				thickness = 2,
				size = UDim2.fromOffset(220, 30),
				position = UDim2.fromOffset(400, 20),
				xAlign = Enum.TextXAlignment.Left,
				zIndex = 4,
			})
		end
		row.Offer = e(P.Offer, { price = b.PriceR, value = b.ValueR, save = Bridge.Cfg.Bundles.Savings(b.Id), size = Vector2.new(220, BTN), position = corner(PAD), state = owned and "owned" or nil, zIndex = 5, onBuy = function()
			buyKey("Bundle." .. b.Id)
		end })
		local cy = (i - 1) * (BUNDLE_H + GAP)
		kids["Bundle" .. i] = e(Card, { x = 0, y = cy, w = W, h = BUNDLE_H, look = lk, hl = hl(ctx, "Bundle." .. b.Id, cy), index = ctx.base + i, ribbon = if i == 3 then "POPULAR" elseif i == 5 then "BEST VALUE" else nil }, row)
	end
	local n = #Bridge.Cfg.Bundles.List
	return { h = n * BUNDLE_H + (n - 1) * GAP, kids = kids }
end

-- ── WEEKLY (both shops: each shows its own currency) ─────────────────────────────────────────────────────────
local function ownState(info, data)
	if info.kind == "Board" then
		if not Bridge.Store.Owns(info.id) then
			return nil
		end
		return if data and data.equippedBoard == info.id then "equipped" else "equip"
	end
	if not Bridge.Store.OwnsItem(info.id) then
		return nil
	end
	return if Bridge.Store.EquippedIn(info.slot or "") == info.id then "equipped" else "equip"
end
S.ownState = ownState

local function equip(info)
	if info.kind == "Board" then
		Bridge.Run.EquipBoard(info.id)
	else
		Bridge.Run.EquipItem(info.id)
	end
end

local WEEKLY_H = 400
function S.Weekly(ctx)
	local list = weeklyOf(ctx.kind)
	if #list == 0 then
		return nil
	end
	local kids = {}
	local night = if ctx.kind == "Cash" then LOOK.Coin else LOOK.Night
	kids.Banner = e(Panel, { size = UDim2.fromOffset(W, 72), position = UDim2.fromOffset(0, 0), fill = night.fill, edge = night.edge, corner = 18, dotsTile = 140 }, {
		Label = title(if #list == 1 then "EXCLUSIVE - ONLY THIS WEEK" else ("%d EXCLUSIVES - ONLY THIS WEEK"):format(#list), 28, PAD, 18, 520, night.edge),
		Timer = e(P.Timer, { secondsLeft = Bridge.Run.WeeklySecondsLeft, prefix = "NEW IN ", textSize = 30, stroke = rgb(70, 10, 20), xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(330, 36), position = UDim2.new(1, -PAD - 330, 0, 17), zIndex = 4 }),
	})
	local cw = (W - 2 * GAP) / 3
	for i, it in list do
		local info = P.info(it.Id, it.Kind)
		local r = info.rarity
		local st = ownState(info, ctx.data)
		local cash = it.Cash ~= nil
		local can = not cash or (ctx.cash or 0) >= it.Cash
		local cy = 72 + GAP
		kids["W" .. i] = e(Card, { x = (i - 1) * (cw + GAP), y = cy, w = cw, h = WEEKLY_H, hl = hl(ctx, "Weekly." .. it.Id, cy), look = { fill = Style.RarityFill(r), edge = Style.RarityEdge(r) }, index = ctx.base + i, ribbon = "EXCLUSIVE" }, {
			Rim = (r == "Mythic" or r == "Secret") and e(P.ShimmerRim, { rarity = r }) or nil,
			Model = e(P.Model, { info = info, size = UDim2.fromOffset(cw - 2 * PAD, 170), position = UDim2.fromOffset(PAD, 40), zIndex = 2 }),
			Cat = e(StrokeText, { text = P.category(info), textSize = 20, color = rgb(235, 240, 255), stroke = Style.RarityEdge(r), thickness = 1.5, size = UDim2.fromOffset(cw - 2 * PAD, 24), position = UDim2.fromOffset(PAD, 14), xAlign = Enum.TextXAlignment.Left, zIndex = 4 }),
			Name = e(StrokeText, { text = info.name, textSize = 32, scaled = true, minSize = 18, stroke = Style.RarityEdge(r), thickness = 2.5, size = UDim2.fromOffset(cw - 2 * PAD, 38), position = UDim2.fromOffset(PAD, 214), zIndex = 4 }),
			Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(170, 34), position = UDim2.new(0.5, 0, 0, 256), anchor = Vector2.new(0.5, 0), textSize = 24, zIndex = 4 }),
			Offer = e(P.Offer, {
				price = it.PriceR or it.Cash,
				cash = cash,
				look = if cash then (if can then "gold" else "locked") else "buy",
				size = Vector2.new(cw - 2 * PAD, BTN),
				position = corner(PAD),
				state = st,
				zIndex = 5,
				onEquip = function()
					equip(info)
				end,
				onBuy = function()
					if not can then
						needCash(it.Cash - (ctx.cash or 0))
						return
					end
					Bridge.Run.BuyWeekly(it.Id)
				end,
			}),
		})
	end
	return { h = 72 + GAP + WEEKLY_H, kids = kids }
end

-- ── CASES (Robux shop: R$ buttons, Secret Case first · Cash shop: Cash buttons, Cash cases only) ──────────────
-- pity line: Store.CasePity(id) → (left, every); «Epic+ in 7 opens» / «Mythic+ on the NEXT open!»
-- v10 Secret Case (CaseConfig Guarantee): «SECRET GUARANTEED in N» (N = Store.CasePity left)
function S.pityLabel(c): string
	return if c.Guarantee then "SECRET GUARANTEED" else (c.PityMin or "Epic") .. "+"
end
function S.pityText(c)
	local min = S.pityLabel(c)
	local left = Bridge.Store.CasePity(c.Id)
	if type(left) ~= "number" then
		return ("%s every %d opens"):format(min, c.PityEvery or 10)
	end
	if left <= 1 then
		return ("%s on the NEXT open!"):format(min)
	end
	return ("%s in %d"):format(min, left) .. (if c.Guarantee then "" else " opens")
end

local CASE_H = 322
local CASE_BTN = 76
local SLOT_GAP = 16
local function CaseRow(ctx, c, i, y)
	local secret = c.Kind == "Board"
	local robux = ctx.kind ~= "Cash"
	local lk = if secret then LOOK.Secret elseif i % 2 == 1 then LOOK.Pink else LOOK.Blue
	local cash = ctx.cash or 0
	local kids = {
		Rim = secret and e(P.ShimmerRim, { rarity = "Secret", thickness = 3 }) or nil,
		-- fx-icons 12.11: the case's own icon (CaseConfig Icon) big; no icon → the tinted gift as before
		Art = if c.Icon
			then e("ImageLabel", { Image = c.Icon, BackgroundTransparency = 1, Size = UDim2.fromOffset(136, 136), Position = UDim2.fromOffset(PAD - 14, 56), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
			else e("ImageLabel", { Image = Theme.Img.Gift, BackgroundTransparency = 1, Size = UDim2.fromOffset(116, 116), Position = UDim2.fromOffset(PAD - 4, 66), ScaleType = Enum.ScaleType.Fit, ImageColor3 = if secret then rgb(170, 140, 255) else WHITE, ZIndex = 3 }),
		Title = if secret
			then e(P.SecretText, { text = string.upper(c.Name), textSize = 44, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(440, 52), position = UDim2.fromOffset(PAD, 10), zIndex = 4 })
			else title(c.Name, 42, PAD, 10, 440, lk.edge),
		Pity = e(StrokeText, {
			text = S.pityText(c),
			textSize = 24,
			scaled = c.Guarantee ~= nil, -- v10: «SECRET GUARANTEED on the NEXT open!» fits the 360 px box
			color = if secret then rgb(255, 225, 120) else rgb(255, 240, 160),
			stroke = rgb(40, 10, 30),
			thickness = 2,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(360, 30),
			position = UDim2.new(1, -PAD - 360, 0, 22),
			zIndex = 4,
		}),
		Contents = e(ActionButton, {
			look = "blue",
			text = "CONTENTS",
			size = UDim2.fromOffset(150, 58),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -PAD, 0, 125),
			textSize = 24,
			corner = 14,
			onActivated = function()
				ctx.contents(c.Id)
			end,
		}),
	}
	-- the 5 rarest items with their chance (Items are sorted rare → common)
	for k = 1, math.min(5, #c.Items) do
		local it = c.Items[k]
		kids["T" .. k] = e(P.Thumb, {
			info = { kind = it.Kind, id = it.Id, name = it.Name, rarity = it.Rarity, slot = (Bridge.Cfg.Cosmetics.ById[it.Id] or {}).Slot },
			size = Vector2.new(104, 118),
			position = UDim2.fromOffset(148 + (k - 1) * 110, 66),
			chance = it.Chance,
			chanceSize = 21,
			diag = true, -- v7 fix: boards fill the small cell (diagonal, from above)
			zIndex = 3,
		})
	end
	-- buy slots x1 / x3 / x10: one button each (count inside), ribbon on the button's top edge
	local sw = (W - 2 * PAD - 2 * SLOT_GAP) / 3
	for j, n in { 1, 3, 10 } do
		local sx = PAD + (j - 1) * (sw + SLOT_GAP)
		local rob = c.Robux and c.Robux["x" .. n]
		local price = c.Cash and c.Cash["x" .. n]
		local ribbon, rFill, rEdge = nil, nil, nil
		if n == 10 then
			ribbon = if c.Guarantee then "SECRET GUARANTEED" else string.upper(c.PityMin or "Epic") .. "+ GUARANTEED"
			rFill = Style.RarityFill(if secret then "Mythic" else (c.PityMin or "Epic"))
			rEdge = Style.RarityEdge(c.PityMin or "Epic")
		elseif n == 3 then
			ribbon = "POPULAR"
		end
		local offer = nil
		if robux and rob then
			offer = e(P.Offer, {
				price = rob.PriceR,
				size = Vector2.new(sw, CASE_BTN),
				count = "x" .. n,
				ribbon = ribbon,
				ribbonFill = rFill,
				ribbonEdge = rEdge,
				shine = secret and n == 10,
				position = UDim2.fromOffset(sx + sw, CASE_H - PAD),
				zIndex = 5,
				onBuy = function()
					Bridge.Run.BuyCaseRobux(c.Id, n)
				end,
			})
		elseif not robux and price then
			local can = cash >= price
			offer = e(P.Offer, {
				price = price,
				cash = true,
				look = if can then "gold" else "locked",
				size = Vector2.new(sw, CASE_BTN),
				count = "x" .. n,
				ribbon = ribbon,
				ribbonFill = rFill,
				ribbonEdge = rEdge,
				position = UDim2.fromOffset(sx + sw, CASE_H - PAD),
				zIndex = 5,
				onBuy = function()
					if can then
						Bridge.Run.OpenCase(c.Id, n)
					else
						needCash(price - cash)
					end
				end,
			})
		end
		kids["Slot" .. n] = offer
	end
	return e(Card, { x = 0, y = y, w = W, h = CASE_H, look = lk, hl = hl(ctx, "Case." .. c.Id, y), index = ctx.base + i, edgeThickness = if secret then 2 else 3, ribbon = secret and "NEW!" or nil }, kids)
end

function S.Cases(ctx)
	local kids, y = {}, 0
	local robux = ctx.kind ~= "Cash"
	-- Robux shop: Secret Case first (the new Robux case), then the cosmetic cases for R$; Cash shop: Cash cases only
	local list = {}
	for _, c in Bridge.Cfg.Cases.List do
		if (robux and c.Robux) or (not robux and c.Cash) then
			table.insert(list, c)
		end
	end
	if #list == 0 then
		return nil
	end
	table.sort(list, function(a, b)
		if (a.Kind == "Board") ~= (b.Kind == "Board") then
			return a.Kind == "Board"
		end
		return (a.Order or 0) < (b.Order or 0)
	end)
	for i, c in list do
		kids["Case" .. c.Id] = CaseRow(ctx, c, i, y)
		y += CASE_H + GAP
	end
	return { h = y - GAP, kids = kids }
end

-- ── BOARDS (Robux: spinning previews, stats) ─────────────────────────────────────────────────────────────────
local STATS = { { "MaxSpeed", "SPEED" }, { "Stability", "STABILITY" }, { "Grip", "GRIP" } }
local BOARD_H = 400
function S.Boards(ctx)
	local kids = {}
	local list = {}
	for _, b in Bridge.Cfg.Boards.List do
		if b.Source == "Robux" then
			table.insert(list, b)
		end
	end
	SortItems.sort(list, function(x) -- v11: owned rarest → common, then not owned (util/SortItems)
		return Bridge.Store.Owns(x.Id)
	end)
	for i, b in list do
		local info = P.info(b.Id, "Board")
		local r = b.Rarity
		local st = ownState(info, ctx.data)
		local col, row = (i - 1) % 2, (i - 1) // 2
		local card = {
			Rim = (r == "Mythic" or r == "Secret") and e(P.ShimmerRim, { rarity = r }) or nil,
			Model = e(P.Model, { info = info, size = UDim2.fromOffset(HALF - 2 * PAD, 150), position = UDim2.fromOffset(PAD, 8), fill = 0.8, spin = 30, zIndex = 2 }),
			Name = e(StrokeText, { text = b.Name, textSize = 38, stroke = Style.RarityEdge(r), thickness = 3, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(240, 44), position = UDim2.fromOffset(PAD, 160), zIndex = 4 }),
			Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(150, 34), position = UDim2.new(1, -PAD, 0, 166), anchor = Vector2.new(1, 0), textSize = 24, zIndex = 4 }),
			Offer = e(P.Offer, { price = b.PriceR, size = Vector2.new(HALF - 2 * PAD, BTN), position = corner(PAD), state = st, zIndex = 5, onEquip = function()
				Bridge.Run.EquipBoard(b.Id)
			end, onBuy = function()
				buyKey("Board." .. b.Id)
			end }),
		}
		for k, s in STATS do
			local v = math.clamp(Bridge.Cfg.Boards.StatBar(b.Id, s[1]), 0.04, 1)
			local sy = 212 + (k - 1) * 30
			card["SL" .. k] = e(StrokeText, { text = s[2], textSize = 20, stroke = Style.RarityEdge(r), thickness = 1.5, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(130, 24), position = UDim2.fromOffset(PAD, sy), zIndex = 4 })
			card["SB" .. k] = e("Frame", { Size = UDim2.fromOffset(HALF - 150 - PAD, 16), Position = UDim2.fromOffset(150, sy + 5), BackgroundColor3 = rgb(14, 22, 48), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4 }, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				Fill = e("Frame", { Size = UDim2.fromScale(v, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					Grad = e("UIGradient", { Color = Theme.Seq({ rgb(170, 255, 150), rgb(66, 214, 66) }), Rotation = 90 }),
				}),
				Edge = e("UIStroke", { Color = Style.RarityEdge(r), Thickness = 1.5 }),
			})
		end
		kids["Board" .. b.Id] = e(Card, {
			hl = hl(ctx, "Board." .. b.Id, row * (BOARD_H + GAP)),
			x = col * (HALF + GAP),
			y = row * (BOARD_H + GAP),
			w = HALF,
			h = BOARD_H,
			look = { fill = Style.RarityFill(r), edge = Style.RarityEdge(r) },
			index = ctx.base + i,
			ribbon = if b.Id == "Comet" then "POPULAR" elseif i == #list then "BEST" else nil,
		}, card)
	end
	local rows = math.ceil(#list / 2)
	return { h = rows * BOARD_H + (rows - 1) * GAP, kids = kids }
end

-- ── CASH packs (Robux) ───────────────────────────────────────────────────────────────────────────────────────
local CASH_H = 330
function S.Cash(ctx)
	local kids = {}
	local packs = Bridge.Cfg.Economy.Robux.CashPacks
	local n = #packs
	local cw = (W - (n - 1) * GAP) / n
	for i, p in packs do
		kids["Pack" .. i] = e(Card, { x = (i - 1) * (cw + GAP), y = 0, w = cw, h = CASH_H, look = LOOK.Green, hl = hl(ctx, "Cash." .. i, 0), index = ctx.base + i, ribbon = if i == 2 then "POPULAR" elseif i == n then "BEST VALUE" else nil }, {
			Icon = e("ImageLabel", { Image = if i <= 1 then Theme.Img.Cash else Theme.Img.CashStack, BackgroundTransparency = 1, Size = UDim2.fromOffset(100 + i * 12, 90 + i * 10), Position = UDim2.new(0.5, 0, 0, 28 - i * 3), AnchorPoint = Vector2.new(0.5, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Amount = e(StrokeText, { text = Style.Commas(p.Cash), textSize = 38, stroke = Theme.Section.Green.Outline, thickness = 3, size = UDim2.fromOffset(cw - 2 * SPAD, 44), position = UDim2.fromOffset(SPAD, 150), zIndex = 4 }),
			Bonus = (p.Bonus or 0) > 0 and e(Badge, { kind = "tag", text = ("+%d%% BONUS"):format(p.Bonus), size = UDim2.fromOffset(150, 30), position = UDim2.new(0.5, 0, 0, 212), textSize = 18, zIndex = 5 }) or nil,
			Offer = e(P.Offer, { price = p.PriceR, size = Vector2.new(cw - 2 * SPAD, BTN), position = corner(SPAD), zIndex = 5, onBuy = function()
				buyKey("Cash." .. i)
			end }),
		})
	end
	return { h = CASH_H, kids = kids }
end

-- ── Cash shop: small 4-column card (board or cosmetic) ───────────────────────────────────────────────────────
local SMALL_H = 300
local SMALL_BTN = 66
-- state of a Cash good: owned / equip / level lock / not enough Cash / buy
local function CashCard(ctx, o)
	local info, r = o.info, o.info.rarity
	local level = ctx.level or 1
	local st = o.state
	local lockLv = st == nil and (o.level or 1) > level
	local can = (ctx.cash or 0) >= o.price
	return e(Card, {
		x = o.x,
		y = o.y,
		w = COL4,
		h = SMALL_H,
		hl = o.hl,
		look = { fill = Style.RarityFill(r), edge = Style.RarityEdge(r) },
		index = o.index,
		shine = false,
	}, {
		Rim = (r == "Mythic" or r == "Secret") and e(P.ShimmerRim, { rarity = r }) or nil,
		Cat = e(StrokeText, { text = P.category(info), textSize = 16, color = rgb(235, 240, 255), stroke = Style.RarityEdge(r), thickness = 1.5, size = UDim2.fromOffset(COL4 - 2 * SPAD, 20), position = UDim2.fromOffset(SPAD, 10), xAlign = Enum.TextXAlignment.Left, zIndex = 4 }),
		Model = e(P.Model, { info = info, size = UDim2.fromOffset(COL4 - 2 * SPAD, 112), position = UDim2.fromOffset(SPAD, 32), diag = info.kind == "Board", zIndex = 2 }), -- boards: deck from above, diagonal (as in the case rows)
		Lock = lockLv and e("ImageLabel", { Image = Style.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -SPAD, 0, 8), AnchorPoint = Vector2.new(1, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }) or nil,
		Name = e(StrokeText, { text = info.name, textSize = 26, scaled = true, minSize = 16, stroke = Style.RarityEdge(r), thickness = 2, size = UDim2.fromOffset(COL4 - 2 * SPAD, 30), position = UDim2.fromOffset(SPAD, 148), zIndex = 4 }),
		Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(130, 28), position = UDim2.new(0.5, 0, 0, 182), anchor = Vector2.new(0.5, 0), textSize = 20, zIndex = 4 }),
		Offer = e(P.Offer, {
			price = o.price,
			cash = true,
			text = if lockLv then ("LEVEL %d"):format(o.level) else nil,
			look = if lockLv or not can then "locked" else "gold",
			size = Vector2.new(COL4 - 2 * SPAD, SMALL_BTN),
			position = corner(SPAD),
			state = st,
			zIndex = 5,
			onEquip = o.onEquip,
			onBuy = function()
				if lockLv then
					Toast.show(("Reach level %d first"):format(o.level), "bad")
				elseif not can then
					needCash(o.price - (ctx.cash or 0))
				else
					o.onBuy()
				end
			end,
		}),
	})
end

local function grid(n)
	local rows = math.ceil(n / 4)
	return rows * SMALL_H + math.max(0, rows - 1) * GAP
end

-- ── CASH BOARDS (Cash shop): every board sold for Cash, cheapest first, level lock as in BOARDS ──────────────
function S.CashBoards(ctx)
	local list = {}
	for _, b in Bridge.Cfg.Boards.List do
		if not b.RobuxOnly and (b.Price or 0) > 0 then
			table.insert(list, b)
		end
	end
	if #list == 0 then
		return nil
	end
	SortItems.sort(list, function(x) -- v11: owned rarest → common, then not owned (util/SortItems)
		return Bridge.Store.Owns(x.Id)
	end)
	local kids = {}
	for i, b in list do
		local info = P.info(b.Id, "Board")
		local x, y = ((i - 1) % 4) * (COL4 + GAP), ((i - 1) // 4) * (SMALL_H + GAP)
		kids["Board" .. b.Id] = CashCard(ctx, {
			info = info,
			x = x,
			y = y,
			index = ctx.base + math.min(i, 8),
			price = b.Price,
			level = b.Level,
			state = ownState(info, ctx.data),
			hl = hl(ctx, "Board." .. b.Id, y),
			onEquip = function()
				Bridge.Run.EquipBoard(b.Id)
			end,
			onBuy = function()
				Bridge.Run.BuyBoard(b.Id)
			end,
		})
	end
	return { h = grid(#list), kids = kids }
end

-- ── GEAR (Cash shop): CosmeticConfig items with Source "Shop" (approved), cheapest first ──────────────────────
function S.Gear(ctx)
	local Cos = Bridge.Cfg.Cosmetics
	local list = {}
	for _, it in Cos.List do
		if it.Source == "Shop" and it.Approved ~= false and (it.Cash or 0) > 0 then
			table.insert(list, it)
		end
	end
	if #list == 0 then
		return nil
	end
	SortItems.sort(list, function(x) -- v11: owned rarest → common, then not owned (util/SortItems)
		return Bridge.Store.OwnsItem(x.Id)
	end)
	local kids = {}
	for i, it in list do
		local info = P.info(it.Id, "Item")
		if it.Board then -- board graphic: «Camo» → «Rookie Camo»
			local bd = Bridge.Cfg.Boards.ById[it.Board]
			info = table.clone(info)
			info.name = (if bd then bd.Name .. " " else "") .. it.Name
		end
		local owned = Bridge.Store.OwnsItem(it.Id)
		local st = if it.Board then (if owned then "owned" else nil) else ownState(info, ctx.data)
		local x, y = ((i - 1) % 4) * (COL4 + GAP), ((i - 1) // 4) * (SMALL_H + GAP)
		kids["Item" .. it.Id] = CashCard(ctx, {
			info = info,
			x = x,
			y = y,
			index = ctx.base + math.min(i, 8),
			price = it.Cash,
			level = it.Level,
			state = st,
			hl = hl(ctx, "Item." .. it.Id, y),
			onEquip = function()
				Bridge.Run.EquipItem(it.Id)
			end,
			onBuy = function()
				Bridge.Run.BuyItem(it.Id)
			end,
		})
	end
	return { h = grid(#list), kids = kids }
end

S.SHOPS.Robux = {
	order = { "Featured", "Passes", "Cases", "Bundles", "Weekly", "Boards", "Cash" }, -- v9: Cases right after Passes (Daniil 16:31)
	fn = { Featured = S.Featured, Passes = S.Passes, Bundles = S.Bundles, Weekly = S.Weekly, Cases = S.Cases, Boards = S.Boards, Cash = S.Cash },
}
S.SHOPS.Cash = {
	order = { "Boards", "Cases", "Weekly", "Gear" },
	fn = { Boards = S.CashBoards, Cases = S.Cases, Weekly = S.Weekly, Gear = S.Gear },
}

return S
