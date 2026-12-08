--!strict
-- Этап 7 UI: окно Battle Pass (RA B5, скрин 10_battlepass). Рисуется внутри PageFrame (валюта, заголовок, док).
-- Слева витрина финала, сверху билет тира + полоса Pass XP + покупка тиров, по центру лента тиров
-- (PASS с замками / номера с прогрессом / FREE с CLAIM), снизу мини-карта сезона с Q/E.
-- Раскладка в px RA (кадр 1009). Один адаптивный UI: число видимых тиров 7…4 по ширине, затем UIScale.
-- Анимации: лента — Kit.Scroll.useCarousel (ui-fix4): колесо, перетаскивание мышью, свайп с инерцией и доводкой
-- к тиру, резиновый край; Q/E и ромбы мини-карты — пружиной того же движка. XP докручивается (полоса и номера тиров), Claim —
-- «подпрыгивание» карточки + вылет наград (PassFly).

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local ShopParts = require(script.Parent.Parent.eco.ShopParts)
local GiftPicker = require(script.Parent.Parent.eco.GiftPicker)
local PassData = require(script.Parent.PassData)
local P = require(script.Parent.PassParts)
local Promo = require(script.Parent.PassPromo)
local PassFly = require(script.Parent.PassFly)
local e = React.createElement
local C = PassData.Color
local TX = PassData.Text
local CFG = PassData.Config
local L = PassData.Logic

local PassPage = {}

PassPage.subtitle = CFG.Season.name

local FRAME_H = 1009
local PEEK = 44

type Layout = { bs: number, BW: number, L0: number, cards: number, right: number }

local function layout(m: any): Layout
	local bsH = math.min(1, m.h / FRAME_H)
	local wd = m.w / bsH
	local edge = math.clamp(wd * 0.052, 40, 100)
	local cards = math.clamp(math.floor((wd - 2 * edge - 597 - PEEK + 11) / P.STEP), 4, CFG.PageSize)
	local need = 2 * edge + 597 + cards * P.STEP - 11 + PEEK
	local bs = math.min(bsH, m.w / need)
	local BW = m.w / bs
	local L0 = math.max(edge, (BW - (need - 2 * edge)) / 2)
	return { bs = bs, BW = BW, L0 = L0, cards = cards, right = L0 + 597 + cards * P.STEP - 11 }
end

local function clampFirst(f: number, cards: number): number
	return math.clamp(f, 1, CFG.Tiers - cards + 1)
end

-- Первый видимый тир: самый ранний, где есть что забрать, иначе предыдущий перед текущим.
local function startFirst(st: any, cards: number): number
	local tier = L.tier(st.xp, PassData.CFG)
	for t = 1, tier do
		if L.cell(st, t, "free", PassData.CFG) == "claimable" or L.cell(st, t, "prem", PassData.CFG) == "claimable" then
			return clampFirst(t, cards)
		end
	end
	return clampFirst(tier - 1, cards)
end

function PassPage.Body(props: { m: any, visible: boolean, st: any, now: number })
	local m, st = props.m, props.st
	local lay = layout(m)
	local cards = lay.cards
	local pc = PassData.client()
	local loaded = st ~= nil and st.loaded == true
	local state = if loaded then st else { xp = 0, premium = false, free = string.rep("0", CFG.Tiers), prem = string.rep("0", CFG.Tiers), endsAt = CFG.Season.endsAt }
	local tier = L.tier(state.xp, PassData.CFG)

	-- ui-fix4: позиция ленты — движок Kit.Scroll (design px от тира 1); first — ближайший тир, только для
	-- окна отрисовки колонок и мини-карты (обновляется при пересечении тира, а не каждый кадр)
	local first, setFirst = React.useState(1)
	local inited = React.useRef(false)
	local bodyRef = React.useRef(nil :: Frame?)
	local maxPos = (CFG.Tiers - cards) * P.STEP
	local pending, setPending = React.useState({} :: { [string]: boolean })
	local pops, setPops = React.useState({} :: { [string]: number })
	local gift, setGift = React.useState(false)
	local cardsRef = React.useRef({} :: { [string]: Frame })
	local flyRef = React.useRef(nil :: any)

	local pos, eng, clipRef = Kit.Scroll.useCarousel({
		min = 0,
		max = maxPos,
		snap = P.STEP,
		dim = cards * P.STEP,
		enabled = props.visible and not gift,
		wheelRef = bodyRef, -- колесо листает ленту в любом месте окна (как было), тянуть — за саму ленту
		onChange = function(px: number)
			local f = clampFirst(math.floor(px / P.STEP + 0.5) + 1, cards)
			setFirst(function(old)
				return if old == f then old else f
			end)
		end,
	})
	React.useEffect(function()
		if loaded and not inited.current then
			inited.current = true
			eng:jump((startFirst(state, cards) - 1) * P.STEP)
		end
	end, { loaded })
	-- новое состояние с сервера — «ожидание» Claim снято
	React.useEffect(function()
		setPending({})
	end, { state.free, state.prem })

	local scroll = pos:map(function(px: number)
		return px / P.STEP + 1 -- в тирах (дробное во время движения)
	end)
	local xpB = M.useAnimated(state.xp, M.D.count * 2)

	local function goTier(f: number)
		eng:scrollTo((clampFirst(f, cards) - 1) * P.STEP, "scrollTo")
	end
	local function page(dir: number)
		local cur = math.floor(eng:goal() / P.STEP + 0.5) + 1 -- от цели: Q-Q-Q подряд копятся без рывка
		local nf = clampFirst(cur + dir, cards)
		if nf ~= cur then
			PassData.sfx("ui_tick")
			goTier(nf)
		end
	end

	-- Q/E — страница (колесо и перетаскивание — Kit.Scroll.useCarousel выше)
	React.useEffect(function()
		if not props.visible then
			return nil
		end
		local c1 = UserInputService.InputBegan:Connect(function(input, processed)
			if processed or gift then
				return
			end
			if input.KeyCode == Enum.KeyCode.Q then
				page(-cards)
			elseif input.KeyCode == Enum.KeyCode.E then
				page(cards)
			end
		end)
		return function()
			c1:Disconnect()
		end
	end, { props.visible, cards, gift } :: { any })

	-- События сервера: Claim → pop + вылет наград; отказ — снять ожидание
	React.useEffect(function()
		if not pc then
			return nil
		end
		local c = pc.Event:Connect(function(kind: string, ev: any)
			if kind == "claimed" and type(ev) == "table" then
				local key = tostring(ev.track) .. ":" .. tostring(ev.tier)
				setPops(function(old)
					local n = table.clone(old)
					n[key] = (n[key] or 0) + 1
					return n
				end)
				PassData.sfx("ui_claim") -- ui-sfx 01.12: звук награды (Daniil UI_Click)
				if flyRef.current then
					flyRef.current.burst(cardsRef.current[key], ev)
				end
			elseif kind == "claimFailed" then
				setPending({})
			end
		end)
		return function()
			c:Disconnect()
		end
	end, {})

	local function claim(t: number, track: string)
		local key = track .. ":" .. t
		if pending[key] or not pc then
			return
		end
		PassData.sfx("ui_vote_pick")
		setPending(function(old)
			local n = table.clone(old)
			n[key] = true
			return n
		end)
		pc.claim(t, track)
	end
	local function register(key: string, f: Frame?)
		cardsRef.current[key] = f :: any
	end
	local function buy(what: string)
		PassData.sfx("ui_vote_pick")
		if pc then
			pc.purchase(what)
		end
	end

	-- ===== Лента тиров =====
	local cols: { [string]: any } = {}
	local lo, hi = math.max(1, first - cards - 1), math.min(CFG.Tiers, first + 2 * cards)
	for t = lo, hi do
		local row = CFG.Track[t]
		local x = scroll:map(function(s: number)
			return (t - s) * P.STEP + 6 -- ui-fix3: +6 — обводка карточки первой колонки не режется краем TrackClip
		end)
		cols["T" .. t] = e("Frame", {
			Name = "Tier" .. t,
			Position = x:map(function(px: number)
				return UDim2.fromOffset(px, 0)
			end),
			Size = UDim2.new(0, P.CARD_W, 1, 0),
			BackgroundTransparency = 1,
		}, {
			Prem = if row.prem
				then e(P.Card, { tier = t, track = "prem", reward = row.prem, cell = L.cell(state, t, "prem", PassData.CFG), pending = pending["prem:" .. t], popKey = pops["prem:" .. t], onClaim = function()
					claim(t, "prem")
				end, register = register, position = UDim2.fromOffset(0, 10) })
				else nil,
			Num = e(P.Number, { tier = t, xp = xpB, position = UDim2.fromOffset(0, 286) }),
			Free = if row.free
				then e(P.Card, { tier = t, track = "free", reward = row.free, cell = L.cell(state, t, "free", PassData.CFG), pending = pending["free:" .. t], popKey = pops["free:" .. t], onClaim = function()
					claim(t, "free")
				end, register = register, position = UDim2.fromOffset(0, 384) })
				else nil,
		})
	end

	local L0, R = lay.L0, lay.right
	local into = xpB:map(function(x: number)
		local i, f = L.progress(math.floor(x + 0.5), PassData.CFG)
		return { i = i, f = f }
	end)
	local maxed = state.xp >= L.maxXp(PassData.CFG)
	local left = state.endsAt - props.now
	local save = L.savePct(PassData.robux(CFG.Products.Tier10), CFG.TierPack.Tier10, PassData.robux(CFG.Products.Tier1))
	local vis = props.visible

	return e("Frame", { Name = "PassBody", ref = bodyRef, Size = UDim2.fromOffset(lay.BW, FRAME_H), BackgroundTransparency = 1 }, {
		Scale = e("UIScale", { Scale = lay.bs }),
		Timer = e(Kit.Appear, { visible = vis, index = 0, size = UDim2.fromOffset(360, 40), anchorPoint = Vector2.new(1, 0.5), position = UDim2.fromOffset(R, 78) }, {
			T = e(Kit.Timer, { label = if left > 0 then TX.seasonEnds else TX.seasonOver, value = if left > 0 then PassData.left(left) else "", anchorPoint = Vector2.new(1, 0.5), position = UDim2.fromScale(1, 0.5) }),
		}),
		Promo = e(Kit.Appear, { visible = vis, index = 1, size = UDim2.fromOffset(Promo.W, Promo.H), position = UDim2.fromOffset(L0, 160) }, {
			Card = e(Promo.Card, { premium = state.premium, earned = L.earnedPrem(state, PassData.CFG), position = UDim2.fromOffset(0, 0), onBuy = function()
				buy("Premium")
			end, onGift = function()
				PassData.sfx("ui_vote_pick")
				setGift(true)
			end }),
		}),
		Head = e(Kit.Appear, { visible = vis, index = 1, size = UDim2.fromOffset(R - L0 - 472, 80), position = UDim2.fromOffset(L0 + 472, 155) }, {
			Ticket = e("Frame", { Size = UDim2.fromOffset(101, 72), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.tierTop, C.tierBot) }),
				S = e("UIStroke", { Color = C.tierLip, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				A = e(Txt.T, { text = TX.tier, size = 15, color = C.passText, box = UDim2.new(1, 0, 0, 18), position = UDim2.fromOffset(0, 6) }),
				N = e(Txt.T, {
					text = xpB:map(function(x: number)
						return tostring(L.tier(math.floor(x + 0.5), PassData.CFG))
					end),
					size = 40,
					color = C.passText,
					box = UDim2.new(1, 0, 0, 44),
					position = UDim2.fromOffset(0, 24),
				}),
			}),
			XpLabel = e(Txt.T, { text = string.format(TX.passXp, CFG.Xp.win, CFG.Xp.quest), size = 18, font = T.Font.Bold, color = T.C.textSecondary, position = UDim2.fromOffset(126, 18), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
			Bar = e("Frame", { Position = UDim2.fromOffset(128, 34), Size = UDim2.fromOffset(408, 26), BackgroundColor3 = C.xpBg, BorderSizePixel = 0 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1.5 }),
				Fill = e("Frame", {
					Size = into:map(function(v: any)
						return UDim2.fromScale(math.max(v.f, 0.04), 1)
					end),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					G = e("UIGradient", { Color = ColorSequence.new(C.xpFillA, C.xpFillB) }),
				}),
				T = e(Txt.T, {
					text = into:map(function(v: any)
						return if maxed then TX.maxTier else string.format(TX.xpOf, T.comma(v.i), T.comma(CFG.XpPerTier))
					end),
					size = 17,
					stroke = 2,
					box = UDim2.fromScale(1, 1),
					z = 2,
				}),
			}),
		}),
		Buy10 = e(Kit.Appear, { visible = vis, index = 1, size = UDim2.fromOffset(238, 60), anchorPoint = Vector2.new(1, 0), position = UDim2.fromOffset(R - 230, 159) }, {
			B = e(P.PriceButton, { variant = "yellow", size = Vector2.new(238, 60), text = TX.plus10, textSize = 24, robux = PassData.robux(CFG.Products.Tier10), pillW = 92, disabled = maxed, onClick = function()
				buy("Tier10")
			end }),
			Save = if save > 0 then e(ShopParts.Ear, { text = string.format(TX.save, save), kind = "red", size = 16, tilt = 8, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(1, -22, 0, 0) }) else nil,
		}),
		Buy1 = e(Kit.Appear, { visible = vis, index = 1, size = UDim2.fromOffset(216, 60), anchorPoint = Vector2.new(1, 0), position = UDim2.fromOffset(R, 159) }, {
			B = e(P.PriceButton, { variant = "green", size = Vector2.new(216, 60), text = TX.plus1, textSize = 24, robux = PassData.robux(CFG.Products.Tier1), pillW = 80, disabled = maxed, onClick = function()
				buy("Tier1")
			end }),
		}),
		Track = e(Kit.Appear, { visible = vis, index = 2, size = UDim2.fromOffset(R - L0 - 462 + PEEK, 600), position = UDim2.fromOffset(L0 + 462, 233) }, {
			PassLabel = e(P.PassLabel, { premium = state.premium, position = UDim2.fromOffset(0, 10) }),
			FreeLabel = e(P.FreeLabel, { position = UDim2.fromOffset(0, 384) }),
			Clip = e("Frame", { Name = "TrackClip", ref = clipRef, Position = UDim2.fromOffset(129, 0), Size = UDim2.new(1, -129, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true }, cols),
		}),
		Map = e(Kit.Appear, { visible = vis, index = 3, size = UDim2.fromOffset(R - L0 - 462 + 10, 36), position = UDim2.fromOffset(L0 + 462, 834) }, {
			M = e(Promo.SeasonMap, { width = R - L0 - 462 + 10, first = first, cards = cards, scroll = scroll, tier = tier, premium = state.premium, position = UDim2.fromOffset(0, 0), onJump = function(t: number)
				PassData.sfx("ui_tick")
				goTier(t - cards + 1)
			end, onPrev = function()
				page(-cards)
			end, onNext = function()
				page(cards)
			end }),
		}),
		-- валютная плашка PageFrame — в координатах холста (без UIScale тела): переводим в координаты тела
		Fly = e(PassFly, { api = flyRef, size = Vector2.new(lay.BW, FRAME_H), coinAt = Vector2.new(lay.BW / 2 - 145 / lay.bs, 43 / lay.bs), gemAt = Vector2.new(lay.BW / 2 + 30 / lay.bs, 43 / lay.bs) }),
		Gift = if gift then e(GiftPicker, { m = { w = lay.BW, h = FRAME_H, scale = lay.bs, touch = m.touch }, offer = "bp:Premium", onClose = function()
			setGift(false)
		end }) else nil,
	})
end

return PassPage
