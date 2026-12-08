--!strict
-- Этап 5 UI: окно SHOP (RA B7, скрины 14–19) — одна прокручиваемая лента из 6 разделов:
-- Featured / Limited («New skins in …») / Sets / Cases / Gems / Passes. Вкладки сверху прокручивают к разделу
-- (якоря), активная вкладка — по позиции прокрутки. Без заголовка и дока, красный X в ряду вкладок.
-- Покупки только через бэкенд: EconomyClient.purchase(offer, giftTo?) / buyCase; подарок — выбор друга (GiftPicker).
-- Раскладка — px RA при ширине ленты 1600 (кадр 1009); на узком экране лента целиком масштабируется (UIScale).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.EcoData)
local P = require(script.Parent.ShopParts)
local Fx = require(script.Parent.Fx)
local GiftPicker = require(script.Parent.GiftPicker)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement
local TXT = EcoData.Text
local SC = EcoData.ShopConfig

local W = 1600
local GAP = 16
local HEAD = 64 -- шапка раздела (заголовок + линия)
local SECTION_GAP = 44

local ShopPage = {}

local TABS = {
	{ id = "Featured", label = TXT.featured, icon = T.Icon.shop },
	{ id = "Limited", label = TXT.limited, icon = T.Icon.fire },
	{ id = "Sets", label = TXT.sets, icon = T.Icon.knife },
	{ id = "Cases", label = TXT.cases, icon = T.Icon.case_royal },
	{ id = "Gems", label = TXT.gems, icon = T.Icon.gem },
	{ id = "Passes", label = TXT.passes, icon = T.Icon.ticket },
}

local function rarityColors(r: string): (Color3, Color3, Color3)
	local rs = T.Rarity[r] or T.Rarity.Rare
	return rs.artTop, rs.artBot, rs.frame
end

-- ===== Карточка-промо (Featured, Sets) =====
type Promo = {
	offer: string,
	chip: string,
	title: string,
	line: string?,
	ribbon: string,
	contents: { { icon: string, text: string } },
	art: any?,
	robux: number,
	owned: boolean,
	ear: { text: string, kind: string }?,
	big: boolean?,
}
local function PromoCard(p: { promo: Promo, size: Vector2, position: UDim2, act: any })
	local pr = p.promo
	local top, bot, frame = rarityColors(pr.ribbon)
	local big = pr.big == true
	local chips: { [string]: any } = {
		L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, c in pr.contents do
		chips["C" .. i] = e(P.Chip, { text = c.text, icon = c.icon, order = i, size = 18 })
	end
	return e("Frame", { Name = "Promo_" .. pr.offer, Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundTransparency = 1 }, {
		Bg = e(P.CardBg, { top = top, bot = bot, frame = frame, rainbow = pr.ribbon == "MYTHIC" or pr.ribbon == "Mythic", raysAt = if big then UDim2.fromScale(0.62, 0.5) else UDim2.fromScale(0.78, 0.5) }),
		Art = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 }, { A = pr.art }),
		Ribbon = e(P.Ribbon, { text = string.upper(pr.ribbon), color = frame }),
		Chip = e(P.Chip, { text = pr.chip, color = frame:Lerp(T.C.textDark, 0.35), position = UDim2.fromOffset(26, 22), size = 18 }),
		Title = e(Txt.T, { text = pr.title, size = if big then 64 else 50, stroke = 3, position = UDim2.fromOffset(24, if big then 92 else 84), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 5 }),
		Line = if pr.line
			then e("Frame", { Position = UDim2.fromOffset(24, if big then 128 else 116), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 5 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
				T = e(Txt.T, { text = pr.line, size = 18, font = T.Font.Bold, z = 6 }),
			})
			else nil,
		Chips = e("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -24), Size = UDim2.fromOffset(p.size.X * 0.55, 40), BackgroundTransparency = 1, ZIndex = 5 }, chips),
		Price = e(P.Price, {
			robux = pr.robux,
			owned = pr.owned,
			width = if big then 228 else 200,
			height = 70,
			giftFirst = true,
			anchor = Vector2.new(1, 1),
			position = UDim2.new(1, -16, 1, -14),
			onBuy = function()
				p.act.buy(pr.offer)
			end,
			onGift = function()
				p.act.gift(pr.offer)
			end,
		}),
		Ear = if pr.ear then e(P.Ear, { text = pr.ear.text, kind = pr.ear.kind, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -24, 0, 0) }) else nil,
	})
end

local function knifeArt(keys: { string }, big: boolean): any
	local kids: { [string]: any } = {}
	for i, k in keys do
		kids["K" .. i] = e(Kit.KnifeViewport, {
			knife = k,
			size = UDim2.fromScale(if big then 0.62 else 0.46, if big then 0.62 else 0.92),
			anchorPoint = Vector2.new(0.5, 0.5),
			position = if big then UDim2.fromScale(0.58 + (i - 1.5) * 0.18, 0.5 + (i - 1.5) * 0.1) else UDim2.fromScale(0.66 + (i - 1.5) * 0.17, 0.48 + (i - 1.5) * 0.06),
			sway = 12,
			fit = true,
			zIndex = 2,
		})
	end
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, kids)
end
local function iconArt(icons: { string }, big: boolean): any
	local kids: { [string]: any } = {}
	for i, ic in icons do
		local s = if i == 1 then (if big then 380 else 190) else (if big then 200 else 130)
		kids["I" .. i] = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = if big then UDim2.fromScale(0.62 - (i - 1) * 0.22, 0.5 + (i - 1) * 0.18) else UDim2.fromScale(0.7 - (i - 1) * 0.14, 0.48 + (i - 1) * 0.12),
			Size = UDim2.fromOffset(s, s),
			BackgroundTransparency = 1,
			Image = ic,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3 - i,
		})
	end
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, kids)
end

local function contentsChips(c: any): { { icon: string, text: string } }
	local out = {}
	if c.coins then
		table.insert(out, { icon = T.Icon.coin, text = "+" .. T.comma(c.coins) })
	end
	if c.gems then
		table.insert(out, { icon = T.Icon.gem, text = "+" .. T.comma(c.gems) })
	end
	if c.cases then
		for _, cs in EcoData.caseList() do
			local n = c.cases[cs.id]
			if n then
				table.insert(out, { icon = EcoData.look(cs.id).icon, text = string.format("%d× %s", n, cs.name) })
			end
		end
	end
	return out
end

local function ownsAll(items: { any }?, owned: any): boolean
	if not items or #items == 0 then
		return false
	end
	for _, it in items do
		if not (owned and owned[it.kind] and owned[it.kind][it.id]) then
			return false
		end
	end
	return true
end

local function promoFor(offer: string, eco: any, owned: any, big: boolean): Promo?
	local kind, id = EcoData.split(offer)
	if kind == "set" then
		local s = EcoData.setById(id)
		if not s then
			return nil
		end
		local names, keys = {}, {}
		for _, it in s.contents.items or {} do
			local v = EcoData.item(it.kind, it.id)
			local knifeName = (string.gsub(string.lower(v.typeLabel), "(%a)([%w]*)", function(a: string, b: string)
				return string.upper(a) .. b
			end))
			table.insert(names, v.name .. " " .. knifeName)
			table.insert(keys, it.id)
		end
		return {
			offer = offer,
			chip = s.chip,
			title = s.name,
			line = table.concat(names, " + "),
			ribbon = s.ribbon,
			contents = contentsChips(s.contents),
			art = knifeArt(keys, big),
			robux = EcoData.robux(s.product),
			owned = ownsAll(s.contents.items, owned),
			ear = if s.savePct then { text = string.format(TXT.save, s.savePct), kind = "green" } else nil,
			big = big,
		}
	elseif kind == "bundle" then
		local b = EcoData.bundleById(id)
		if not b then
			return nil
		end
		local icons = {}
		for _, cs in EcoData.caseList() do
			if b.contents.cases and b.contents.cases[cs.id] then
				table.insert(icons, 1, EcoData.look(cs.id).icon)
			end
		end
		if b.contents.gems then
			table.insert(icons, EcoData.Icon.gem_pile)
		end
		if b.contents.coins then
			table.insert(icons, T.Icon.coin)
		end
		local sold = b.limit ~= nil and (eco.bought[offer] or 0) >= b.limit
		return {
			offer = offer,
			chip = b.chip,
			title = b.name,
			ribbon = b.ribbon,
			contents = contentsChips(b.contents),
			art = iconArt(icons, big),
			robux = EcoData.robux(b.product),
			owned = sold,
			ear = if b.sticker then { text = b.sticker, kind = "gold" } else nil,
			big = big,
		}
	end
	return nil
end

-- ===== Разделы =====
local function Header(p: { title: string, sub: string, y: number })
	return e("Frame", { Name = "Head_" .. p.title, Position = UDim2.fromOffset(0, p.y), Size = UDim2.fromOffset(W, HEAD), BackgroundTransparency = 1 }, {
		T = e(Txt.T, { text = p.title, size = 42, stroke = 2.5, position = UDim2.fromOffset(4, 24), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		S = e(Txt.T, { text = p.sub, size = 20, font = T.Font.Bold, color = T.C.textSecondary, stroke = 1.5, position = UDim2.fromOffset(W - 4, 26), anchor = Vector2.new(1, 0.5), align = Enum.TextXAlignment.Right }),
		Line = e("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(W, 2), BackgroundColor3 = T.C.white, BackgroundTransparency = 0.82, BorderSizePixel = 0 }),
	})
end

local function LimitedCard(p: { offer: string, slot: number, size: Vector2, position: UDim2, act: any, owned: boolean })
	local _, id = EcoData.split(p.offer)
	local v = EcoData.item("Skin", id)
	local rs = T.Rarity[v.rarity] or T.Rarity.Epic
	local mythic = v.rarity == "Mythic"
	local product = SC.Limited.Products[v.rarity]
	local sticker = SC.Limited.Stickers[p.slot]
	local artH = math.floor(p.size.Y * 0.55)
	return e("Frame", { Name = "Limited" .. p.slot, Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundTransparency = 1 }, {
		Card = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rs.dark, BorderSizePixel = 0, ClipsDescendants = true }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			Art = e("Frame", { Size = UDim2.new(1, 0, 0, artH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, {
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(rs.artTop, rs.artBot) }),
				Rays = e(Fx.Rays, { color = rs.artTop:Lerp(Color3.new(1, 1, 1), 0.35), size = 1100, spin = 2, transparency = 0.75 }),
				Knife = e(Kit.KnifeViewport, { knife = id, size = UDim2.fromScale(0.86, 0.92), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), sway = 14, fit = true, zIndex = 2 }),
				Vfx = if v.fx then e(Kit.VfxBadge.Badge, { position = UDim2.new(0, 16, 1, -14), height = 34, zIndex = 3 }) else nil, -- ui-fix4
			}),
			Sep = e("Frame", { Position = UDim2.fromOffset(0, artH), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = if mythic then Color3.new(1, 1, 1) else rs.frame, BorderSizePixel = 0 }, {
				G = if mythic then e("UIGradient", { Color = T.Rainbow }) else nil,
			}),
			Lab = e(Txt.T, { text = string.upper(v.rarity) .. "  ·  " .. v.typeLabel, size = 24, color = rs.label, position = UDim2.new(0.5, 0, 0, artH + 40), anchor = Vector2.new(0.5, 0.5) }),
			Name_ = e(Txt.T, { text = v.name, size = 46, position = UDim2.new(0.5, 0, 0, artH + 88), anchor = Vector2.new(0.5, 0.5) }),
			Price = e(P.Price, {
				robux = EcoData.robux(product),
				owned = p.owned,
				width = 190,
				height = 70,
				anchor = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, -16),
				onBuy = function()
					p.act.buy(p.offer)
				end,
				onGift = function()
					p.act.gift(p.offer)
				end,
			}),
		}),
		Frame = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			S = e("UIStroke", { Color = if mythic then Color3.new(1, 1, 1) else rs.frame, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, {
				G = if mythic then e("UIGradient", { Color = T.Rainbow, Rotation = 45 }) else nil,
			}),
		}),
		Ear = if sticker then e(P.Ear, { text = sticker, kind = if sticker == "NEW" then "red" else "gold", position = UDim2.fromOffset(18, 0) }) else nil,
	})
end

local function CaseCard(p: { case: any, size: Vector2, position: UDim2, act: any, gems: number })
	local c = p.case
	local rs = T.Rarity[c.rarity]
	return e("Frame", { Name = "CaseCard_" .. c.id, Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundTransparency = 1 }, {
		Bg = e(P.CardBg, { top = rs.artTop, bot = rs.artBot, frame = rs.frame, rainbow = c.rarity == "Mythic", raysAt = UDim2.fromScale(0.5, 0.42), inner = false }),
		Icon = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(170, 170), BackgroundTransparency = 1, Image = EcoData.look(c.id).icon, ZIndex = 3 }),
		Name_ = e(Txt.T, { text = c.name, size = 32, stroke = 2.5, position = UDim2.new(0.5, 0, 1, -64), anchor = Vector2.new(0.5, 0.5), z = 4 }),
		Buy = e(Kit.Button, {
			variant = if p.gems >= c.gems then "green" else "red",
			size = Vector2.new(214, 72),
			icon = T.Icon.gem,
			iconSize = 48,
			text = T.comma(c.gems),
			textSize = 36,
			anchorPoint = Vector2.new(0.5, 0.5),
			position = UDim2.new(0.5, 0, 1, 0), -- RA: кнопка наполовину выступает за нижний край
			zIndex = 5,
			onClick = function()
				p.act.buyCase(c)
			end,
		}),
	})
end

local function GemCard(p: { pack: any, size: Vector2, position: UDim2, act: any, art: string, vip: boolean })
	local pk = p.pack
	local top, bot = Color3.fromHex("#F2524A"), Color3.fromHex("#B0122E")
	local bigArt = p.size.X > 450
	return e("Frame", { Name = "Gem_" .. pk.id, Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundTransparency = 1 }, {
		Bg = e(P.CardBg, { top = top, bot = bot, frame = Color3.fromHex("#2A0A10"), raysAt = UDim2.fromScale(0.72, 0.4), inner = false }),
		Art = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if bigArt then 0.7 else 0.72, 0.4), Size = UDim2.fromOffset(if bigArt then 200 else 180, if bigArt then 200 else 180), BackgroundTransparency = 1, Image = p.art, ZIndex = 2 }),
		Title = e(Txt.T, { text = pk.name, size = 30, stroke = 2.5, position = UDim2.fromOffset(20, 34), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 4 }),
		Amount = e(Txt.T, { text = "+ " .. T.comma(pk.gems), size = 62, stroke = 3, position = UDim2.fromOffset(18, 88), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 4 }),
		Bonus = if pk.bonusPct > 0 or p.vip
			then e("Frame", { Position = UDim2.fromOffset(20, 124), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("#5A0A14"), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 4 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
				T = e(Txt.T, { text = string.format(TXT.bonus, pk.bonusPct + (if p.vip then 10 else 0)), size = 20, color = T.C.coinText, z = 5 }),
			})
			else nil,
		Price = e(P.Price, {
			robux = EcoData.robux(pk.product),
			width = 196,
			height = 64,
			giftFirst = true,
			anchor = Vector2.new(1, 1),
			position = UDim2.new(1, -14, 1, -12),
			onBuy = function()
				p.act.buy("gems:" .. pk.id)
			end,
			onGift = function()
				p.act.gift("gems:" .. pk.id)
			end,
		}),
		Sticker = if pk.sticker then e(P.Ear, { text = pk.sticker, kind = "gold", anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -4, 0, 2), tilt = 4, size = 20 }) else nil,
	})
end

local function PassCard(p: { name: string, size: Vector2, position: UDim2, act: any, owned: boolean })
	local coins = p.name == "DoubleCoins"
	local top, bot = if coins then Color3.fromHex("#F5A812") else Color3.fromHex("#9A3AF0"), if coins then Color3.fromHex("#2A1C08") else Color3.fromHex("#2A1048")
	local lines = if coins
		then { "2× coins from kills and wins", "2× coins from daily quests", "Works forever, every match" }
		else { "Gold VIP tag in chat", "+10% on every gem pack", "VIP badge on the scoreboard" }
	local checks: { [string]: any } = {
		L = e("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, l in lines do
		checks["C" .. i] = e("Frame", { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = i }, {
			L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
			I = e("ImageLabel", { Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Image = EcoData.Icon.check, LayoutOrder = 1 }),
			T = e(Txt.T, { text = l, size = 22, font = T.Font.Bold, stroke = 1.5, order = 2 }),
		})
	end
	local example
	if coins then
		example = {
			L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			K = e(Txt.T, { text = "KILL", size = 16, color = T.C.textSecondary, order = 1 }),
			I1 = e("ImageLabel", { Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Image = T.Icon.coin, LayoutOrder = 2 }),
			A = e(Txt.T, { text = "10", size = 20, color = T.C.textCaps, order = 3 }),
			Ar = e(Txt.T, { text = "→", size = 22, order = 4 }),
			I2 = e("ImageLabel", { Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Image = T.Icon.coin, LayoutOrder = 5 }),
			B = e(Txt.T, { text = "+20", size = 24, color = T.C.coinText, order = 6 }),
		}
	else
		example = {
			L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			K = e(Txt.T, { text = "CHAT", size = 16, color = T.C.textSecondary, order = 1 }),
			V = e(Txt.T, { text = EcoData.EconomyConfig.VipChatTag.text, size = 20, color = Color3.fromHex(EcoData.EconomyConfig.VipChatTag.color), order = 2 }),
			N = e(Txt.T, { text = (Players.LocalPlayer and Players.LocalPlayer.DisplayName or "you") .. ": gg", size = 20, order = 3 }),
		}
	end
	return e("Frame", { Name = "Pass_" .. p.name, Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundTransparency = 1 }, {
		Bg = e(P.CardBg, { top = top, bot = bot, frame = Color3.fromHex("#FFD86A"), raysAt = UDim2.fromScale(0.5, 0.3), inner = false }),
		Ribbon = e(P.Ribbon, { text = TXT.forever, color = Color3.fromHex("#F0B040"), textColor = T.C.textDark }),
		Icon = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.fromOffset(240, 240), BackgroundTransparency = 1, Image = if coins then T.Icon.coin else T.Icon.crown, ZIndex = 3 }),
		X2 = if coins
			then e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 92, 0.25, 70), Size = UDim2.fromOffset(78, 64), Rotation = -8, BackgroundColor3 = Color3.fromHex("#FFE14A"), BorderSizePixel = 0, ZIndex = 4 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				S = e("UIStroke", { Color = T.C.outline, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				T = e(Txt.T, { text = "2×", size = 40, color = T.C.textDark, box = UDim2.fromScale(1, 1), z = 5 }),
			})
			else nil,
		Title = e(Txt.T, { text = if coins then "2× Coins" else "VIP", size = 64, stroke = 3, position = UDim2.new(0.5, 0, 0, 312), anchor = Vector2.new(0.5, 0.5), z = 4 }),
		Ex = e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 368), Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("#16181E"), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 4 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1 }),
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
			Row = e("Frame", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 5 }, example),
		}),
		Checks = e("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 404), Size = UDim2.fromOffset(p.size.X - 40, 110), BackgroundTransparency = 1, ZIndex = 4 }, checks),
		Price = e(P.Price, {
			robux = EcoData.passRobux(p.name),
			owned = p.owned,
			width = 300,
			height = 74,
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -14),
			onBuy = function()
				p.act.buy("pass:" .. p.name)
			end,
			onGift = function()
				p.act.gift("pass:" .. p.name)
			end,
		}),
	})
end

local function CasesInfo(p: { coins: number, size: Vector2, position: UDim2, act: any })
	local rows: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, c in EcoData.caseList() do
		local n = p.coins // c.coins
		rows["R" .. i] = e(Txt.T, {
			text = if n > 0 then string.format("%s  ×%d", c.name, n) else c.name .. "  " .. string.format(TXT.moreCoins, T.comma(c.coins - p.coins)),
			size = 22,
			font = T.Font.Bold,
			color = if n > 0 then T.C.white else T.C.textCaps,
			align = Enum.TextXAlignment.Left,
			order = i,
		})
	end
	return e("Frame", { Name = "CasesInfo", Size = UDim2.fromOffset(p.size.X, p.size.Y), Position = p.position, BackgroundColor3 = T.C.panel, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1 }),
		H = e(Txt.T, { text = string.format(TXT.withYour, T.comma(p.coins)), size = 26, color = T.C.coinText, position = UDim2.fromOffset(24, 34), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		List = e("Frame", { Position = UDim2.fromOffset(24, 66), Size = UDim2.new(1, -48, 0, 130), BackgroundTransparency = 1 }, rows),
		Btn = e(Kit.Button, { variant = "yellow", size = Vector2.new(p.size.X - 40, 60), text = TXT.openCases, textSize = 26, anchorPoint = Vector2.new(0.5, 1), position = UDim2.new(0.5, 0, 1, -16), onClick = p.act.toCases }),
	})
end

-- ===== Вкладка сверху =====
local function TabBtn(p: { tab: any, active: boolean, order: number, onClick: () -> () })
	local a = M.useAnimated(if p.active then 1 else 0, M.D.tab)
	local hov, hovM = M.useMotor(0)
	local sc, scM = M.useMotor(1)
	return e("TextButton", {
		Name = "Tab_" .. p.tab.id,
		Size = UDim2.fromOffset(150, 44),
		BackgroundColor3 = a:map(function(v: number)
			return T.C.tabIdle:Lerp(T.C.tabActive, v)
		end),
		BackgroundTransparency = a:map(function(v: number)
			return 0.1 * (1 - v)
		end),
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = p.order,
		[React.Event.MouseEnter] = function()
			M.to(hovM, 1, M.D.hover)
			M.hover(scM, 1.04)
		end,
		[React.Event.MouseLeave] = function()
			M.to(hovM, 0, M.D.hover)
			M.hover(scM, 1)
		end,
		[React.Event.MouseButton1Down] = function()
			M.press(scM, 0.95)
		end,
		[React.Event.MouseButton1Up] = function()
			M.release(scM, 1)
		end,
		[React.Event.Activated] = p.onClick,
	}, {
		Sc = e("UIScale", { Scale = sc }),
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.tab) }),
		S = e("UIStroke", { Color = T.C.tabIdleStroke, Thickness = 1, Transparency = a, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = hov:map(function(h: number)
				return UDim2.new(0.5, 0, 0, 16 - 3 * h)
			end),
			Size = UDim2.fromOffset(52, 52),
			BackgroundTransparency = 1,
			Image = p.tab.icon,
			ZIndex = 2,
		}),
		Label = e("TextLabel", {
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(1, 0, 1, -16),
			BackgroundTransparency = 1,
			FontFace = T.Font.ExtraBold,
			Text = p.tab.label,
			TextSize = 20,
			TextColor3 = a:map(function(v: number)
				return T.C.white:Lerp(T.C.tabActiveText, v)
			end),
			ZIndex = 2,
		}),
		Bar = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -3),
			Size = a:map(function(v: number)
				return UDim2.fromOffset(40 * v, 4)
			end),
			BackgroundColor3 = T.C.tabBar,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
end

-- ===== Окно =====
export type Props = { m: any, visible: boolean, eco: any, onClose: () -> () }

-- perf_ui_v1 24.11: карточки ленты перерисовываются только при смене своих данных, а не на каждый тик таймера
-- Limited / смену вкладки (раньше вся лента — 15+ карточек с 3D — пересобиралась 4 раза в секунду).
-- Сравнение пропсов вглубь (promo/case/pack — новые таблицы с теми же значениями), функции — по ссылке
-- (act — стабильный прокси, см. Body).
local function same(a: any, b: any, depth: number): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" or depth <= 0 then
		return false
	end
	for k, v in a do
		if not same(v, b[k], depth - 1) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local function memo(component: any): any
	return React.memo(component, function(prev: any, nxt: any)
		-- Studio-замер «до/после»: workspace.BA_PerfLegacy = true — без мемо, как раньше
		if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true then
			return false
		end
		return same(prev, nxt, 5)
	end)
end
local PromoCardM = memo(PromoCard)
local LimitedCardM = memo(LimitedCard)
local CaseCardM = memo(CaseCard)
local GemCardM = memo(GemCard)
local PassCardM = memo(PassCard)
local CasesInfoM = memo(CasesInfo)

function ShopPage.Body(props: Props)
	local m = props.m
	local eco = props.eco or { coins = 0, gems = 0, featured = {}, limited = {}, bought = {}, limitedEnds = 0, cases = {} }
	local lc = EcoData.loadout()
	local owned = if lc then lc.getState().owned else nil
	local scrollRef = React.useRef(nil :: ScrollingFrame?)
	local scrollApi = React.useRef(nil :: any)
	local active, setActive = React.useState("Featured")
	local gift, setGift = React.useState(nil :: string?)
	local now = Txt.useNow()

	-- геометрия ленты: ширина W (1600), масштаб k под экран
	local avail = m.w - 2 * math.clamp(m.w * 0.05, 30, 100)
	local k = math.min(1, avail / W)
	local y = 0
	local anchors: { [string]: number } = {}
	local blocks: { [string]: any } = {}
	local act = {
		buy = function(offer: string)
			local ec = EcoData.economy()
			if ec then
				EcoData.sfx("ui_vote_pick", 1.2)
				ec.purchase(offer, nil)
			end
		end,
		gift = function(offer: string)
			EcoData.sfx("ui_vote_pick")
			setGift(offer)
		end,
		buyCase = function(c: any)
			local ec = EcoData.economy()
			if eco.gems < c.gems then
				EcoData.sfx("ui_tick", 0.6)
				EcoData.ShopNav.changed:Fire("Gems")
				return
			end
			if ec then
				ec.buyCase(c.id, 1, true)
			end
		end,
		toCases = function()
			local lobby = EcoData.lobby()
			if lobby then
				lobby.openPage("Cases")
			end
		end,
	}

	-- perf_ui_v1: стабильный прокси действий — мемо-карточки не пересобираются из-за новой таблицы act каждый рендер
	local actRef = React.useRef(act)
	actRef.current = act
	local actStable = React.useMemo(function()
		local t = {}
		for k in act do
			t[k] = function(...)
				return (actRef.current :: any)[k](...)
			end
		end
		return t
	end, {})
	act = actStable :: any

	-- Featured: большая (680×460) + 2 справа (905×222)
	anchors.Featured = y
	blocks.HFeatured = e(Header, { title = TXT.featured, sub = TXT.subFeatured, y = y })
	y += HEAD
	local fy = y
	for i, offer in eco.featured or {} do
		if i > 3 then
			break
		end
		local pr = promoFor(offer, eco, owned, i == 1)
		if pr then
			blocks["F" .. i] = e(PromoCardM, {
				key = offer,
				promo = pr,
				size = if i == 1 then Vector2.new(680, 460) else Vector2.new(W - 680 - GAP, 222),
				position = if i == 1 then UDim2.fromOffset(0, fy) else UDim2.fromOffset(680 + GAP, fy + (i - 2) * (222 + GAP)),
				act = act,
			})
		end
	end
	y += 460 + SECTION_GAP

	-- Limited: 3 × 523×490, таймер ротации
	anchors.Limited = y
	local left = math.max(0, eco.limitedEnds - now)
	blocks.HLimited = e(Header, { title = TXT.limited, sub = string.format(TXT.subLimited, string.format("%dm %02ds", left // 60, left % 60)), y = y })
	y += HEAD + 10
	local lw = (W - 2 * GAP) / 3
	for i, offer in eco.limited or {} do
		if i > 3 then
			break
		end
		local _, id = EcoData.split(offer)
		blocks["L" .. i] = e(LimitedCardM, {
			key = offer,
			offer = offer,
			slot = i,
			size = Vector2.new(lw, 490),
			position = UDim2.fromOffset((i - 1) * (lw + GAP), y),
			act = act,
			owned = owned ~= nil and owned.Skin ~= nil and owned.Skin[id] == true,
		})
	end
	y += 490 + SECTION_GAP

	-- Sets: сетка 3 колонки 523×265
	anchors.Sets = y
	blocks.HSets = e(Header, { title = TXT.sets, sub = TXT.subSets, y = y })
	y += HEAD + 10
	for i, s in SC.Sets do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local pr = promoFor("set:" .. s.id, eco, owned, false)
		if pr then
			blocks["S" .. i] = e(PromoCardM, {
				promo = pr,
				size = Vector2.new(lw, 265),
				position = UDim2.fromOffset(col * (lw + GAP), y + row * (265 + GAP)),
				act = act,
			})
		end
	end
	y += math.ceil(#SC.Sets / 3) * (265 + GAP) - GAP + SECTION_GAP

	-- Cases: 4 карточки + панель «WITH YOUR N COINS»
	anchors.Cases = y
	blocks.HCases = e(Header, { title = TXT.cases, sub = TXT.subCases, y = y })
	y += HEAD + 6
	local infoW = 420
	local cw = (W - infoW - 4 * GAP) / 4
	for i, c in EcoData.caseList() do
		blocks["C" .. i] = e(CaseCardM, { case = c, size = Vector2.new(cw, 262), position = UDim2.fromOffset((i - 1) * (cw + GAP), y), act = act, gems = eco.gems })
	end
	blocks.CInfo = e(CasesInfoM, { coins = eco.coins, size = Vector2.new(infoW, 262), position = UDim2.fromOffset(W - infoW, y), act = act })
	y += 262 + 40 + SECTION_GAP

	-- Gems: 4 + 3
	anchors.Gems = y
	blocks.HGems = e(Header, { title = TXT.gems, sub = TXT.subGems, y = y })
	y += HEAD + 10
	local gw4 = (W - 3 * GAP) / 4
	local gw3 = (W - 2 * GAP) / 3
	for i, pk in SC.GemPacks do
		local row1 = i <= 4
		local w = if row1 then gw4 else gw3
		local x = if row1 then (i - 1) * (gw4 + GAP) else (i - 5) * (gw3 + GAP)
		local art = if pk.gems >= 800 then EcoData.Icon.gem_chest elseif pk.gems >= 130 then EcoData.Icon.gem_pile else T.Icon.gem
		blocks["G" .. i] = e(GemCardM, { pack = pk, size = Vector2.new(w, 236), position = UDim2.fromOffset(x, y + (if row1 then 0 else 236 + GAP)), act = act, art = art, vip = eco.vip == true })
	end
	y += 2 * 236 + GAP + SECTION_GAP

	-- Passes: 2 большие
	anchors.Passes = y
	blocks.HPasses = e(Header, { title = TXT.passes, sub = TXT.subPasses, y = y })
	y += HEAD + 10
	local pw = (W - GAP) / 2
	for i, name in SC.Passes do
		blocks["P" .. i] = e(PassCardM, { name = name, size = Vector2.new(pw, 600), position = UDim2.fromOffset((i - 1) * (pw + GAP), y), act = act, owned = if name == "VIP" then eco.vip == true else eco.doubleCoins == true })
	end
	y += 600 + 60
	local totalH = y

	-- прокрутка к разделу (якорь); активная вкладка — по позиции прокрутки
	local function scrollTo(id: string, instant: boolean?)
		local sf = scrollRef.current
		local ay = anchors[id]
		if not sf or not ay then
			return
		end
		local abs = sf.AbsoluteCanvasSize.Y
		local winH = sf.AbsoluteWindowSize.Y
		local target = math.clamp(ay / totalH * abs, 0, math.max(0, abs - winH))
		setActive(id)
		-- ui-fix4: переезд к разделу — пружиной движка прокрутки (раньше твин CanvasPosition дрался с колесом/свайпом)
		local api = scrollApi.current
		if api then
			api.scrollTo(target, instant)
		else
			sf.CanvasPosition = Vector2.new(0, target)
		end
	end
	local scrollFn = React.useRef(scrollTo)
	scrollFn.current = scrollTo
	React.useEffect(function()
		local sf = scrollRef.current
		if not sf then
			return nil
		end
		local c = sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			local abs = sf.AbsoluteCanvasSize.Y
			if abs <= 0 then
				return
			end
			local cy = (sf.CanvasPosition.Y + 80) / abs * totalH
			local best = "Featured"
			for _, t in TABS do
				if anchors[t.id] and anchors[t.id] <= cy then
					best = t.id
				end
			end
			if sf.CanvasPosition.Y >= abs - sf.AbsoluteWindowSize.Y - 4 then
				best = "Passes"
			end
			setActive(best)
		end)
		return function()
			c:Disconnect()
		end
	end, { totalH })
	-- навигация снаружи (плюс у гемов → Gems)
	React.useEffect(function()
		local function go(section: string?)
			if section then
				task.delay(0.05, function()
					scrollFn.current(section)
				end)
			end
		end
		if EcoData.ShopNav.section then
			local s = EcoData.ShopNav.section
			EcoData.ShopNav.section = nil
			task.delay(0.1, function()
				scrollFn.current(s :: string, true)
			end)
		end
		local c = EcoData.ShopNav.changed:Connect(function(s)
			EcoData.ShopNav.section = nil
			go(s)
		end)
		return function()
			c:Disconnect()
		end
	end, {})

	local tabs: { [string]: any } = {
		L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, t in TABS do
		tabs[t.id] = e(TabBtn, { tab = t, active = active == t.id, order = i, onClick = function()
			EcoData.sfx("ui_vote_pick")
			scrollTo(t.id)
		end })
	end
	tabs.Sp = e("Frame", { Size = UDim2.fromOffset(3, 1), BackgroundTransparency = 1, LayoutOrder = 20 })
	tabs.X = e(Kit.Button, { variant = "red", size = Vector2.new(58, 48), icon = T.Icon.close_x, iconSize = 34, layoutOrder = 21, onClick = props.onClose })

	local topY = 210
	local tabsW = 6 * 150 + 5 * 9 + 12 + 58
	local tabScale = math.min(1, (m.w - 40) / tabsW)
	return e(React.Fragment, nil, {
		Tip = e(Kit.Appear, { visible = props.visible, index = 0, size = UDim2.fromOffset(240, 40), anchorPoint = Vector2.new(0.5, 0), position = UDim2.new(0, m.w / 2 - 95, 0, 82) }, {
			B = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.C.white, BorderSizePixel = 0 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
				T = e(Txt.T, { text = TXT.questsTip, size = 18, font = T.Font.Bold, color = T.C.textDark, box = UDim2.fromScale(1, 1) }),
			}),
		}),
		Tabs = e(Kit.Appear, { visible = props.visible, index = 1, size = UDim2.fromOffset(tabsW, 70), anchorPoint = Vector2.new(0.5, 0), position = UDim2.fromOffset(m.w / 2, 128) }, {
			W = e("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, {
				S = e("UIScale", { Scale = tabScale }),
				R = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, tabs),
			}),
		}),
		Body = e(Kit.Appear, { visible = props.visible, index = 2, size = UDim2.fromOffset(W * k + 36, m.h - topY), anchorPoint = Vector2.new(0.5, 0), position = UDim2.fromOffset(m.w / 2, topY), pad = 0 }, {
			Scroll = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
				frameRef = scrollRef,
				api = scrollApi,
				wheelStep = 260,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = T.C.white,
				ScrollBarImageTransparency = 0.5,
				CanvasSize = UDim2.fromOffset(0, totalH * k + 30),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ElasticBehavior = Enum.ElasticBehavior.Always,
			}, {
				-- ui-fix3 23.11: лента отступает 12 px от левого края прокрутки — обводка/тень карточек левой колонки обрезались
				Content = e("Frame", { Position = UDim2.fromOffset(12, 26), Size = UDim2.fromOffset(W, totalH), BackgroundTransparency = 1 }, {
					S = e("UIScale", { Scale = k }),
					B = e(React.Fragment, nil, blocks),
				}),
			}),
		}),
		Gift = if gift
			then e(GiftPicker, {
				m = m,
				offer = gift,
				onClose = function()
					setGift(nil)
				end,
			})
			else nil,
	})
end

return ShopPage
