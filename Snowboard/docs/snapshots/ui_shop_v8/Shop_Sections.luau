--!nonstrict
-- Shop/Sections (Snowboard ui v7, 11.11): the 7 sections of the v7 shop (GDD «Монетизация v5», monetization_v5.md API).
-- Each section = Sections.<Id>(ctx) → { h = content height (design px), kids = { elements } } laid out at x 0..870.
-- ctx = { data (Store.Data), cash, phone, base (appear index), go(sectionId), contents(caseId) }.
-- All purchases go through the coder-systems API: RunClient.BuyProduct(key) (passes, boards, bundles, Starter, Cash),
-- BuyWeekly(id), OpenCase(id, n) for Cash, BuyCaseRobux(id, n); owned → OWNED / EQUIP (EquipBoard / EquipItem).
-- Cards follow the Kart references (docs/references/shop: card_vip, card_bundle, card_case): wide cards with the art on
-- the left, NAME big, bullets, struck value + −N %, green Robux button; rarity name big on every item.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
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
}
S.ORDER = { "Featured", "Passes", "Bundles", "Weekly", "Cases", "Boards", "Cash" }

-- v7: highlighted product (lobby showcase → WindowStore.open("Shop", {section, product})): gold ring pulsing + scale bump
local function Glow(props)
	local pulse = useFx.pulse(0, 0.6, 1.1)
	return e("Frame", {
		Size = UDim2.fromOffset(props.w + 10, props.h + 10),
		Position = UDim2.fromOffset(7, 7),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }),
		Ring = e("UIStroke", { Color = rgb(255, 236, 120), Thickness = 6, Transparency = pulse, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

-- ctx.hl(key, y): true when this card is the product to highlight (records its y for the scroll)
local function hl(ctx, key, y)
	return ctx.hl ~= nil and ctx.hl(key, y) == true
end

-- card shell: appears (fade + scale 0.9 → 1, staggered), Panel inside, ribbon on top
local function Card(props)
	local a = useAppear(props.index or 1, { stagger = 0.04 })
	local look = props.look
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(props.w + 24, props.h + 24),
		Position = UDim2.fromOffset(props.x - 12, props.y - 12),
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
			position = UDim2.fromOffset(12, 12),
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
			size = UDim2.fromOffset(math.max(150, Style.TextWidth(props.ribbon, 19) + 30), 32),
			position = UDim2.fromOffset(12 + props.w - 70, 22),
			rotation = 6,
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

-- ── FEATURED ─────────────────────────────────────────────────────────────────────────────────────────────────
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

function S.Featured(ctx)
	local kids, y = {}, 0
	local data = ctx.data
	local sp = Bridge.Cfg.Economy.Robux.StarterPack
	if not (data and data.starterPack) then
		local look = LOOK.Gold
		local save = math.max(0, math.floor((1 - sp.PriceR / sp.ValueR) * 100 + 0.5))
		local trail = sp.Items[1] and P.info(sp.Items[1], "Item")
		kids.Starter = e(Card, { x = 0, y = y, w = W, h = 320, look = look, hl = hl(ctx, "Starter", y), index = ctx.base + 1, ribbon = "ONE TIME ONLY!" }, {
			Glow = e("ImageLabel", { Image = "rbxassetid://243664672", BackgroundTransparency = 1, ImageColor3 = rgb(255, 245, 190), ImageTransparency = 0.25, Size = UDim2.fromOffset(420, 320), Position = UDim2.fromOffset(-20, -10), ZIndex = 1 }),
			Board = e(P.Model, { info = P.info(sp.BoardPool[1], "Board"), size = UDim2.fromOffset(300, 200), position = UDim2.fromOffset(18, 30), fill = 0.7, zIndex = 2 }),
			Random = e(Badge, { kind = "tag", text = "RANDOM EPIC!", fill = Style.RarityFill("Epic"), edge = Style.RarityEdge("Epic"), size = UDim2.fromOffset(170, 34), position = UDim2.fromOffset(168, 236), textSize = 20, zIndex = 5 }),
			Trail = trail and e(P.Thumb, { info = trail, size = Vector2.new(96, 110), position = UDim2.fromOffset(300, 40), zIndex = 3 }) or nil,
			CashImg = e("ImageLabel", { Image = Theme.Img.CashStack, BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 90), Position = UDim2.fromOffset(300, 160), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Title = title("STARTER PACK", 54, 420, 22, 440, look.edge),
			Bullets = e(P.Bullets, {
				lines = { "+Random EPIC board", ("+%s Cash"):format(Style.Commas(sp.Cash)), "+" .. (trail and trail.name or "Trail") },
				accentN = 1,
				accent = rgb(255, 250, 200),
				stroke = look.edge,
				textSize = 28,
				size = UDim2.fromOffset(420, 110),
				position = UDim2.fromOffset(424, 88),
				zIndex = 4,
			}),
			Value = e(P.Strike, { value = sp.ValueR, textSize = 26, position = UDim2.fromOffset(426, 202) }),
			Save = e(P.Save, { text = ("-%d%%"):format(save), position = UDim2.fromOffset(552, 196), size = UDim2.fromOffset(100, 40), textSize = 26 }),
			Buy = e(P.Price, { price = sp.PriceR, size = Vector2.new(250, 72), position = UDim2.new(1, -145, 1, -46), shine = true, onBuy = function()
				buyKey("Starter")
			end }),
		})
		y += 320 + GAP
	end
	-- weekly teaser
	local wk = Bridge.Run.Weekly()
	local wkKids = {
		Title = title("WEEKLY SHOWCASE", 34, 22, 16, 380, LOOK.Turq.edge),
		Timer = e(P.Timer, { secondsLeft = Bridge.Run.WeeklySecondsLeft, prefix = "New in ", textSize = 24, stroke = rgb(70, 10, 20), xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(300, 30), position = UDim2.fromOffset(24, 58), zIndex = 4 }),
		View = e(ActionButton, { look = "blue", text = "VIEW", size = UDim2.fromOffset(190, P.BTN_H), position = UDim2.new(0.5, 0, 1, -48), textSize = 30, corner = 14, onActivated = function()
			ctx.go("Weekly")
		end }),
	}
	for i, it in wk.items do
		wkKids["T" .. i] = e(P.Thumb, { info = P.info(it.Id, it.Kind), size = Vector2.new(116, 118), position = UDim2.fromOffset(20 + (i - 1) * 132, 96), zIndex = 3 })
	end
	kids.Weekly = e(Card, { x = 0, y = y, w = HALF, h = 300, look = LOOK.Turq, index = ctx.base + 2 }, wkKids)
	-- top bundle
	local b = bestBundle(data)
	local owned = data and table.find(data.bundles or {}, b.Id) ~= nil
	local board = b.Boards[1] and P.info(b.Boards[1], "Board")
	kids.Bundle = e(Card, { x = HALF + GAP, y = y, w = HALF, h = 300, look = LOOK.Pink, index = ctx.base + 3, ribbon = "BEST DEAL" }, {
		Title = title(b.Name, 34, 22, 16, 300, LOOK.Pink.edge),
		Board = board and e(P.Model, { info = board, size = UDim2.fromOffset(230, 140), position = UDim2.fromOffset(10, 62), zIndex = 2 }) or nil,
		Item = b.Items[1] and e(P.Thumb, { info = P.info(b.Items[1], "Item"), size = Vector2.new(110, 120), position = UDim2.fromOffset(250, 74), zIndex = 3 }) or nil,
		Value = e(P.Strike, { value = b.ValueR, textSize = 22, position = UDim2.fromOffset(24, 204) }),
		Save = e(P.Save, { text = ("-%d%%"):format(Bridge.Cfg.Bundles.Savings(b.Id)), size = UDim2.fromOffset(92, 40), textSize = 24, position = UDim2.fromOffset(126, 198) }),
		Buy = e(P.Price, { price = b.PriceR, size = Vector2.new(180, P.BTN_H), position = UDim2.new(1, -110, 1, -44), state = owned and "owned" or nil, onBuy = function()
			buyKey("Bundle." .. b.Id)
		end }),
	})
	y += 300
	return { h = y, kids = kids }
end

-- ── PASSES ───────────────────────────────────────────────────────────────────────────────────────────────────
function S.Passes(ctx)
	local data = ctx.data or {}
	local R = Bridge.Cfg.Economy.Robux.Passes
	local kids = {}
	local look = LOOK.Vip
	kids.Vip = e(Card, { x = 0, y = 0, w = W, h = 280, look = look, hl = hl(ctx, "Pass.VIP", 0), edgeThickness = 4, index = ctx.base + 1 }, {
		Glow = e("ImageLabel", { Image = "rbxassetid://243664672", BackgroundTransparency = 1, ImageColor3 = rgb(255, 210, 110), ImageTransparency = 0.35, Size = UDim2.fromOffset(420, 330), Position = UDim2.fromOffset(-30, -25), ZIndex = 1 }),
		Board = e(P.Model, { info = P.info(R.VIP.Board or "Aurora", "Board"), size = UDim2.fromOffset(340, 230), position = UDim2.fromOffset(20, 24), fill = 0.68, zIndex = 2 }),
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
			lines = { "+VIP Board Aurora", "+25% Cash forever", "+Gold Trail & Aurora Scarf", "+[VIP] Chat Tag" },
			accentN = 1,
			textSize = 27,
			stroke = rgb(40, 24, 6),
			size = UDim2.fromOffset(440, 140),
			position = UDim2.fromOffset(394, 86),
			zIndex = 4,
		}),
		Buy = e(P.Price, { price = R.VIP.PriceR, size = Vector2.new(260, 72), position = UDim2.new(1, -150, 1, -50), state = data.vip and "owned" or nil, onBuy = function()
			buyKey("Pass.VIP")
		end }),
	})
	local function x2(key, field, name, img, lines, lk, i)
		local owned = data[field] == true
		return e(Card, { x = (i - 1) * (HALF + GAP), y = 280 + GAP, w = HALF, h = 270, look = lk, hl = hl(ctx, "Pass." .. key, 280 + GAP), index = ctx.base + 1 + i, ribbon = not owned and "ONLY 2 R$!" or nil }, {
			Icon = e("ImageLabel", { Image = img, BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 110), Position = UDim2.fromOffset(18, 22), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Title = title(name, 46, 150, 34, 260, lk.edge),
			Bullets = e(P.Bullets, { lines = lines, textSize = 23, stroke = lk.edge, size = UDim2.fromOffset(390, 60), position = UDim2.fromOffset(22, 130), zIndex = 4 }),
			Buy = e(P.Price, { price = R[key].PriceR, size = Vector2.new(220, P.BTN_H), position = UDim2.new(0.5, 0, 1, -46), state = owned and "owned" or nil, onBuy = function()
				buyKey("Pass." .. key)
			end }),
		})
	end
	kids.CashX2 = x2("CashX2", "cashX2", "x2 CASH", Theme.Img.CashStack, { "Double Cash from every run", "Forever - stacks with VIP" }, LOOK.Green, 1)
	kids.XpX2 = x2("XpX2", "xpX2", "x2 XP", Theme.Img.Star, { "Double XP from every run", "Level up and unlock boards 2x faster" }, LOOK.Blue, 2)
	return { h = 280 + GAP + 270, kids = kids }
end

-- ── BUNDLES ──────────────────────────────────────────────────────────────────────────────────────────────────
local BUNDLE_H = 230
function S.Bundles(ctx)
	local data = ctx.data or {}
	local kids = {}
	local looks = { LOOK.Turq, LOOK.Pink, LOOK.Blue, LOOK.Night, LOOK.Gold }
	for i, b in Bridge.Cfg.Bundles.List do
		local lk = looks[(i - 1) % #looks + 1]
		local owned = table.find(data.bundles or {}, b.Id) ~= nil
		local save = Bridge.Cfg.Bundles.Savings(b.Id)
		local row = {
			Title = title(b.Name, 38, 22, 12, 520, lk.edge),
		}
		-- contents: board (big) + up to 3 items + Cash chip
		local x = 16
		for j, id in b.Boards do
			if j <= 1 then
				local inf = P.info(id, "Board")
				row["B" .. j] = e(P.Thumb, { info = inf, size = Vector2.new(170, 150), position = UDim2.fromOffset(x, 62), showName = true, nameSize = 18, zIndex = 3 })
				x += 178
			end
		end
		for j, id in b.Items do
			if j <= 3 then
				row["Plus" .. j] = title("+", 40, x - 4, 108, 30, lk.edge, nil, Enum.TextXAlignment.Center)
				x += 22
				row["I" .. j] = e(P.Thumb, { info = P.info(id, "Item"), size = Vector2.new(116, 150), position = UDim2.fromOffset(x, 62), showName = true, nameSize = 16, zIndex = 3 })
				x += 122
			end
		end
		if b.Cash > 0 then
			row.CashChip = e(StrokeText, {
				text = "+" .. Style.Commas(b.Cash) .. " Cash",
				textSize = 22,
				color = Theme.Hud.Money.text,
				stroke = Theme.Hud.Money.stroke,
				thickness = 2,
				size = UDim2.fromOffset(170, 28),
				position = UDim2.fromOffset(410, 20),
				xAlign = Enum.TextXAlignment.Right,
				zIndex = 4,
			})
		end
		row.Save = not owned and e(P.Save, { text = ("-%d%%"):format(save), position = UDim2.new(1, -78, 0, 50), size = UDim2.fromOffset(120, 48), textSize = 30 }) or nil
		row.Value = not owned and e(P.Strike, { value = b.ValueR, textSize = 26, position = UDim2.new(1, -230, 0, 104) }) or nil
		row.Buy = e(P.Price, { price = b.PriceR, size = Vector2.new(220, 70), position = UDim2.new(1, -128, 1, -52), state = owned and "owned" or nil, onBuy = function()
			buyKey("Bundle." .. b.Id)
		end })
		kids["Bundle" .. i] = e(Card, { x = 0, y = (i - 1) * (BUNDLE_H + GAP), w = W, h = BUNDLE_H, look = lk, hl = hl(ctx, "Bundle." .. b.Id, (i - 1) * (BUNDLE_H + GAP)), index = ctx.base + i, ribbon = if i == 3 then "POPULAR" elseif i == 5 then "BEST VALUE" else nil }, row)
	end
	local n = #Bridge.Cfg.Bundles.List
	return { h = n * BUNDLE_H + (n - 1) * GAP, kids = kids }
end

-- ── WEEKLY ───────────────────────────────────────────────────────────────────────────────────────────────────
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

function S.Weekly(ctx)
	local kids = {}
	local wk = Bridge.Run.Weekly()
	kids.Banner = e(Panel, { size = UDim2.fromOffset(W, 72), position = UDim2.fromOffset(0, 0), fill = LOOK.Night.fill, edge = LOOK.Night.edge, corner = 18, dotsTile = 140 }, {
		Label = title("3 EXCLUSIVES - ONLY THIS WEEK", 28, 22, 18, 520, LOOK.Night.edge),
		Timer = e(P.Timer, { secondsLeft = Bridge.Run.WeeklySecondsLeft, prefix = "NEW IN ", textSize = 30, stroke = rgb(70, 10, 20), xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(330, 36), position = UDim2.new(1, -350, 0, 17), zIndex = 4 }),
	})
	local cw = (W - 2 * GAP) / 3
	for i, it in wk.items do
		local info = P.info(it.Id, it.Kind)
		local r = info.rarity
		local st = ownState(info, ctx.data)
		local can = not it.Cash or (ctx.cash or 0) >= it.Cash
		kids["W" .. i] = e(Card, { x = (i - 1) * (cw + GAP), y = 72 + 16, w = cw, h = 380, hl = hl(ctx, "Weekly." .. it.Id, 72 + 16), look = { fill = Style.RarityFill(r), edge = Style.RarityEdge(r) }, index = ctx.base + i, ribbon = "EXCLUSIVE" }, {
			Rim = (r == "Mythic" or r == "Secret") and e(P.ShimmerRim, { rarity = r }) or nil,
			Model = e(P.Model, { info = info, size = UDim2.fromOffset(cw - 30, 170), position = UDim2.fromOffset(15, 40), zIndex = 2 }),
			Cat = e(StrokeText, { text = P.category(info), textSize = 20, color = rgb(235, 240, 255), stroke = Style.RarityEdge(r), thickness = 1.5, size = UDim2.fromOffset(cw - 20, 24), position = UDim2.fromOffset(10, 14), xAlign = Enum.TextXAlignment.Left, zIndex = 4 }),
			Name = e(StrokeText, { text = info.name, textSize = 32, scaled = true, minSize = 18, stroke = Style.RarityEdge(r), thickness = 2.5, size = UDim2.fromOffset(cw - 20, 38), position = UDim2.fromOffset(10, 212), zIndex = 4 }),
			Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(170, 34), position = UDim2.new(0.5, 0, 0, 254), anchor = Vector2.new(0.5, 0), textSize = 24, zIndex = 4 }),
			Buy = e(P.Price, {
				price = it.PriceR or it.Cash,
				cash = it.Cash ~= nil,
				look = if it.Cash and not can then "locked" else "buy",
				size = Vector2.new(cw - 40, P.BTN_H),
				position = UDim2.new(0.5, 0, 1, -44),
				state = st,
				onEquip = function()
					equip(info)
				end,
				onBuy = function()
					if not can then
						Toast.show(("Need %s more Cash"):format(Style.Commas(it.Cash - (ctx.cash or 0))), "bad")
						return
					end
					Bridge.Run.BuyWeekly(it.Id)
				end,
			}),
		})
	end
	return { h = 72 + 16 + 380, kids = kids }
end

-- ── CASES ────────────────────────────────────────────────────────────────────────────────────────────────────
-- pity line: Store.CasePity(id) → (left, every); «Epic+ in 7 opens» / «Mythic+ on the NEXT open!»
function S.pityText(c)
	local min = c.PityMin or "Epic"
	local left = Bridge.Store.CasePity(c.Id)
	if type(left) ~= "number" then
		return ("%s+ every %d opens"):format(min, c.PityEvery or 10)
	end
	if left <= 1 then
		return ("%s+ on the NEXT open!"):format(min)
	end
	return ("%s+ in %d opens"):format(min, left)
end

local CASE_H = 330
local function CaseRow(ctx, c, i, y)
	local secret = c.Kind == "Board"
	local lk = if secret then LOOK.Secret elseif i % 2 == 1 then LOOK.Pink else LOOK.Blue
	local cash = ctx.cash or 0
	local kids = {
		Rim = secret and e(P.ShimmerRim, { rarity = "Secret", thickness = 3 }) or nil,
		Art = e("ImageLabel", { Image = Theme.Img.Gift, BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 116), Position = UDim2.fromOffset(18, 64), ScaleType = Enum.ScaleType.Fit, ImageColor3 = if secret then rgb(170, 140, 255) else WHITE, ZIndex = 3 }),
		Title = if secret
			then e(P.SecretText, { text = string.upper(c.Name), textSize = 44, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(440, 52), position = UDim2.fromOffset(22, 10), zIndex = 4 })
			else title(c.Name, 42, 22, 10, 440, lk.edge),
		Pity = e(StrokeText, {
			text = S.pityText(c),
			textSize = 24,
			color = if secret then rgb(255, 225, 120) else rgb(255, 240, 160),
			stroke = rgb(40, 10, 30),
			thickness = 2,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(380, 30),
			position = UDim2.new(1, -400, 0, 22),
			zIndex = 4,
		}),
		Contents = e(ActionButton, {
			look = "blue",
			text = "CONTENTS",
			size = UDim2.fromOffset(150, 58),
			position = UDim2.new(1, -92, 0, 124),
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
			position = UDim2.fromOffset(150 + (k - 1) * 112, 66),
			chance = it.Chance,
			chanceSize = 21,
			diag = true, -- v7 fix: boards fill the small cell (diagonal, from above)
			zIndex = 3,
		})
	end
	-- buy slots x1 / x3 / x10
	local sw = (W - 32) / 3
	for j, n in { 1, 3, 10 } do
		local sx = 16 + (j - 1) * sw
		local rob = c.Robux["x" .. n]
		local price = c.Cash and c.Cash["x" .. n]
		local can = price and cash >= price
		local slot = {
			Count = P.Count({ text = "x" .. n, textSize = 30, stroke = lk.edge, rotation = -6, size = UDim2.fromOffset(60, 34), position = UDim2.fromOffset(sx - 4, 194), xAlign = Enum.TextXAlignment.Left }),
		}
		if price then
			slot.Cash = e(P.Price, {
				price = price,
				cash = true,
				look = if can then "buy" else "locked",
				size = Vector2.new(sw - 104, P.BTN_H),
				position = UDim2.fromOffset(sx + (sw - 104) / 2, 270),
				textSize = 26,
				onBuy = function()
					if can then
						Bridge.Run.OpenCase(c.Id, n)
					else
						Toast.show(("Need %s more Cash"):format(Style.Commas(price - cash)), "bad")
					end
				end,
			})
			slot.Robux = rob and e(P.Price, {
				price = rob.PriceR,
				look = "blue",
				size = Vector2.new(96, P.BTN_H),
				position = UDim2.fromOffset(sx + sw - 54, 270),
				textSize = 22,
				onBuy = function()
					Bridge.Run.BuyCaseRobux(c.Id, n)
				end,
			}) or nil
		elseif rob then -- Robux-only (Secret Case): one big green button, x10 rainbow ribbon
			slot.Robux = e(P.Price, {
				price = rob.PriceR,
				size = Vector2.new(sw - 12, P.BTN_H + 6),
				position = UDim2.fromOffset(sx + (sw - 6) / 2, 268),
				textSize = 32,
				shine = n == 10,
				onBuy = function()
					Bridge.Run.BuyCaseRobux(c.Id, n)
				end,
			})
		end
		if n == 10 then
			slot.Guarantee = e(Badge, {
				kind = "tag",
				text = string.upper(c.PityMin or "Epic") .. "+ GUARANTEED",
				fill = Style.RarityFill(if secret then "Mythic" else (c.PityMin or "Epic")),
				edge = Style.RarityEdge(c.PityMin or "Epic"),
				size = UDim2.fromOffset(200, 28),
				position = UDim2.fromOffset(sx + sw / 2 + 30, 210),
				textSize = 16,
				zIndex = 6,
			})
		elseif n == 3 then
			slot.Popular = e(Badge, { kind = "tag", text = "POPULAR", fill = { Theme.Color.RibbonRed, Theme.Color.RibbonRed:Lerp(Color3.new(0, 0, 0), 0.2) }, edge = Theme.Color.RibbonEdge, size = UDim2.fromOffset(120, 28), position = UDim2.fromOffset(sx + sw / 2 + 30, 210), textSize = 16, zIndex = 6 })
		end
		kids["Slot" .. n] = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, slot)
	end
	return e(Card, { x = 0, y = y, w = W, h = CASE_H, look = lk, hl = hl(ctx, "Case." .. c.Id, y), index = ctx.base + i, edgeThickness = if secret then 2 else 3, ribbon = secret and "NEW!" or nil }, kids)
end

function S.Cases(ctx)
	local kids, y = {}, 0
	-- Secret Case first (the new Robux case), then the Cash cases
	local list = table.clone(Bridge.Cfg.Cases.List)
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

-- ── BOARDS (Robux boards: spinning previews, stats) ──────────────────────────────────────────────────────────
local STATS = { { "MaxSpeed", "SPEED" }, { "Stability", "STABILITY" }, { "Grip", "GRIP" } }
local BOARD_H = 380
function S.Boards(ctx)
	local kids = {}
	local list = {}
	for _, b in Bridge.Cfg.Boards.List do
		if b.Source == "Robux" then
			table.insert(list, b)
		end
	end
	table.sort(list, function(a, b)
		return (a.PriceR or 0) < (b.PriceR or 0)
	end)
	for i, b in list do
		local info = P.info(b.Id, "Board")
		local r = b.Rarity
		local st = ownState(info, ctx.data)
		local col, row = (i - 1) % 2, (i - 1) // 2
		local card = {
			Rim = (r == "Mythic" or r == "Secret") and e(P.ShimmerRim, { rarity = r }) or nil,
			Model = e(P.Model, { info = info, size = UDim2.fromOffset(HALF - 20, 150), position = UDim2.fromOffset(10, 8), fill = 0.8, spin = 30, zIndex = 2 }),
			Name = e(StrokeText, { text = b.Name, textSize = 38, stroke = Style.RarityEdge(r), thickness = 3, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(240, 44), position = UDim2.fromOffset(20, 160), zIndex = 4 }),
			Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(150, 34), position = UDim2.new(1, -18, 0, 166), anchor = Vector2.new(1, 0), textSize = 24, zIndex = 4 }),
			Buy = e(P.Price, { price = b.PriceR, size = Vector2.new(HALF - 40, P.BTN_H), position = UDim2.new(0.5, 0, 1, -44), state = st, onEquip = function()
				Bridge.Run.EquipBoard(b.Id)
			end, onBuy = function()
				buyKey("Board." .. b.Id)
			end }),
		}
		for k, s in STATS do
			local v = math.clamp(Bridge.Cfg.Boards.StatBar(b.Id, s[1]), 0.04, 1)
			local sy = 210 + (k - 1) * 30
			card["SL" .. k] = e(StrokeText, { text = s[2], textSize = 20, stroke = Style.RarityEdge(r), thickness = 1.5, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(130, 24), position = UDim2.fromOffset(22, sy), zIndex = 4 })
			card["SB" .. k] = e("Frame", { Size = UDim2.fromOffset(HALF - 180, 16), Position = UDim2.fromOffset(150, sy + 5), BackgroundColor3 = rgb(14, 22, 48), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4 }, {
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

-- ── CASH ─────────────────────────────────────────────────────────────────────────────────────────────────────
function S.Cash(ctx)
	local kids = {}
	local packs = Bridge.Cfg.Economy.Robux.CashPacks
	local n = #packs
	local cw = (W - (n - 1) * 14) / n
	for i, p in packs do
		kids["Pack" .. i] = e(Card, { x = (i - 1) * (cw + 14), y = 0, w = cw, h = 310, look = LOOK.Green, hl = hl(ctx, "Cash." .. i, 0), index = ctx.base + i, ribbon = if i == 2 then "POPULAR" elseif i == n then "BEST VALUE" else nil }, {
			Icon = e("ImageLabel", { Image = if i <= 1 then Theme.Img.Cash else Theme.Img.CashStack, BackgroundTransparency = 1, Size = UDim2.fromOffset(100 + i * 12, 90 + i * 10), Position = UDim2.new(0.5, 0, 0, 24 - i * 3), AnchorPoint = Vector2.new(0.5, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
			Amount = e(StrokeText, { text = Style.Commas(p.Cash), textSize = 38, stroke = Theme.Section.Green.Outline, thickness = 3, size = UDim2.fromOffset(cw - 10, 44), position = UDim2.fromOffset(5, 146), zIndex = 4 }),
			Bonus = (p.Bonus or 0) > 0 and e(Badge, { kind = "tag", text = ("+%d%% BONUS"):format(p.Bonus), size = UDim2.fromOffset(150, 30), position = UDim2.new(0.5, 0, 0, 206), textSize = 18, zIndex = 5 }) or nil,
			Buy = e(P.Price, { price = p.PriceR, size = Vector2.new(cw - 30, P.BTN_H), position = UDim2.new(0.5, 0, 1, -44), onBuy = function()
				buyKey("Cash." .. i)
			end }),
		})
	end
	return { h = 310, kids = kids }
end

return S
