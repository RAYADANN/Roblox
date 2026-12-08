--!strict
-- Этап 5 UI: ОТКРЫТИЕ КЕЙСА — главный «вау» окна Cases. Слой поверх всего лобби (свой Canvas), слушает
-- EconomyClient.CaseOpened (результат и лента 48 плиток приходят с сервера, клиент только показывает).
-- Раскадровка (все длительности × Motion.timeScale, BA_MotionSlow замедляет):
--   A 0,00–1,20  затемнение; кейс выезжает (pop), трясётся всё сильнее (shake 0→1), на 0,95 крышка распахивается
--                (Back Out) + белая вспышка + взрыв искр цвета кейса;
--   B 1,20–…     лента(ы) рулетки: плитки — настоящие модели (RarityCard/KnifeViewport); разгон → долгое замедление
--                (Quart Out, 5,0 с; ×3 — три ленты параллельно, старт и остановка лесенкой 0,35 с), тик на каждой
--                плитке под маркером, финальный тик на остановке; клик — пропустить к концу;
--   C стоп+0,35  reveal: ленты гаснут, карточка выигрыша вырастает (пружина pop) на лучах и свечении цвета редкости,
--                взрыв частиц; у Mythic — радужные лучи, радужный взрыв ×2 и цветная вспышка;
--                кнопки EQUIP / OK, у дубликата — «DUPLICATE  +N» монет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.EcoData)
local Fx = require(script.Parent.Fx)
local CaseView = require(script.Parent.CaseView)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local ViewportHold = require(script.Parent.Parent.kit.ViewportHold)
local Probe = require(script.Parent.Parent.kit.PerfProbe)
local UiPreload = require(script.Parent.Parent.kit.UiPreload)
local e = React.createElement
local TXT = EcoData.Text

-- Studio-замер «до/после» v2: workspace.BA_PerfLegacy = true (до v1) или "v2" (после v1) — без правок v2
local function legacyV2(): boolean
	if not RunService:IsStudio() then
		return false
	end
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return v == true or v == "v2"
end

-- perf v2: окно под полным затемнением (0,86) не рисуем; модели его вьюпортов держим (ViewportHold)
local function setCovered(on: boolean)
	if on and legacyV2() then
		return
	end
	ViewportHold.hold = on
	EcoData.setCoverHidden(on)
end

-- тайминги (с)
local TL = {
	shakeFrom = 0.25,
	lid = 0.95,
	roll = 1.2,
	spin1 = 5.0, -- ×1: длительность прокрутки
	spin3 = 4.4, -- ×3
	stagger = 0.35,
	revealDelay = 0.35,
}

type Result = { kind: string, id: string, rarity: string, duplicate: boolean, coins: number, knifeUnlocked: string?, win: number, tiles: { { kind: string, id: string } } }
type Payload = { caseId: string, results: { Result } }

-- case-smooth 01.12: Studio A/B — workspace.BA_PerfLegacy = "smooth" — старые кривая/лента/подписи (до case-smooth)
local function legacySmooth(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == "smooth"
end

local function easeOld(t: number): number
	-- разгон (t^1.15) + долгое замедление (Quart Out: последние плитки ещё ползут, а не замирают, как у Quint)
	return TweenService:GetValue(math.clamp(t, 0, 1) ^ 1.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
end

-- case-smooth 01.12 (Daniil: «не очень плавно»): старая кривая (Quart Out от t^1.15) стартовала почти с максимальной
-- скоростью — лента «срывалась» с места за кадр. Новая задана профилем СКОРОСТИ: v(u) = плавный разгон (smoothstep
-- за первые SPIN_ACC прокрутки) × (1−u)^SPIN_POW (долгое мягкое торможение между Quart и Quint, скорость к концу → 0
-- без рывка). Позиция = ∫v (таблица 1024 точки, линейная интерполяция) — непрерывны и позиция, и скорость.
local SPIN_ACC = 0.07
local SPIN_POW = 3.4
local SPIN_N = 1024
local spinLut: { number } = table.create(SPIN_N + 1, 0)
do
	local function v(u: number): number
		local r = math.min(1, u / SPIN_ACC)
		r = r * r * (3 - 2 * r)
		return r * (1 - u) ^ SPIN_POW
	end
	local acc, prev = 0, v(0)
	spinLut[1] = 0
	for i = 1, SPIN_N do
		local cur = v(i / SPIN_N)
		acc += (prev + cur) * 0.5
		prev = cur
		spinLut[i + 1] = acc
	end
	for i = 1, SPIN_N + 1 do
		spinLut[i] /= acc
	end
end

local function ease(t: number): number
	if legacySmooth() then
		return easeOld(t)
	end
	local f = math.clamp(t, 0, 1) * SPIN_N
	local i = math.floor(f)
	if i >= SPIN_N then
		return 1
	end
	local a = spinLut[i + 1]
	return a + (spinLut[i + 2] - a) * (f - i)
end

-- ===== Лента рулетки =====
-- perf_case 30.11: раньше при Open все плитки (×1 — 48, ×3 — 144 RarityCard с вьюпортами) монтировались одним
-- коммитом React → кадр 130 мс в Studio и кейс появлялся с задержкой ~0,4 с. Теперь первый коммит — только кейс,
-- плитки домонтируются порциями (TILE_CHUNK на все ленты за кадр, не меньше 1 на ленту) пока кейс трясётся (1,2 с), в порядке въезда;
-- плитки дальше выигрыша + полэкрана не монтируются вовсе (их не видно). Лента и плитка — React.memo: ререндеры
-- слоя (вспышка, взрыв, фазы) больше не перерисовывают 48–144 карточки. Studio A/B: BA_PerfLegacy = "case" — как было.
local TILE_CHUNK = 3
local TILE_CHUNK_PHONE = 2

local function legacyCase(): boolean
	if not RunService:IsStudio() then
		return false
	end
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return v == true or v == "v2" or v == "case"
end

local function isPhone(): boolean
	local lp = game:GetService("Players").LocalPlayer
	if lp and lp:GetAttribute("BA_ForceTouch") == true then
		return true
	end
	local UIS = game:GetService("UserInputService")
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

type StripGeo = { TW: number, TH: number, STEP: number, VW: number, rar: number?, name: number? }
type TileRef = { kind: string, id: string }

local function Tile(p: { item: TileRef, i: number, geo: StripGeo, order: number }) -- не «ref»: имя занято React
	local g = p.geo
	local v = EcoData.item(p.item.kind, p.item.id)
	return e("Frame", {
		Size = UDim2.fromOffset(g.TW, g.TH),
		Position = UDim2.fromOffset((p.i - 1) * g.STEP, 8),
		BackgroundTransparency = 1,
	}, {
		C = e(Kit.RarityCard, {
			rarity = v.rarity,
			name = v.name,
			kind = v.typeLabel,
			knife = v.knife,
			image = v.image,
			imageScale = if v.image then 0.9 else nil,
			fx = v.fx,
			size = Vector2.new(g.TW, g.TH),
			rarSize = g.rar, -- case-smooth: крупные подписи плитки (nil — как было)
			nameSize = g.name,
			stripFrac = if g.name then 0.31 else nil,
			noHover = true, -- perf_ui_v1: плитка едет под курсором — не раскачиваем
			flatArt = true, -- perf v2: без вложенного CanvasGroup (лента сама CanvasGroup)
			pin = p.i * 4 + p.order, -- perf v2: модели греются, пока кейс трясётся, в порядке въезда
		}),
	})
end
local TileMemo = React.memo(Tile)

local function Strip(p: { res: Result, geo: StripGeo, x: any, alpha: any, order: number, n: number, y: number, cx: number, rush: boolean })
	local ts0 = os.clock()
	local g = p.geo
	local legacy = legacyCase()
	local total = #p.res.tiles
	-- дальше выигрыша видно не больше полэкрана ленты
	local last = if legacy then total else math.min(total, p.res.win + math.ceil(g.VW / g.STEP / 2) + 1)
	local count, setCount = React.useState(if legacy then total else 0)
	React.useEffect(function()
		if count >= last then
			return nil
		end
		-- rush: игрок пропустил прокрутку — лента сразу встаёт на выигрыш, домонтировать всё в следующем кадре
		local per = if p.rush then last else math.max(1, math.floor((if isPhone() then TILE_CHUNK_PHONE else TILE_CHUNK) / p.n))
		local c = RunService.Heartbeat:Once(function()
			-- case-smooth: плитка не должна «вставать» на видимом участке — смонтировано всегда с запасом AHEAD плиток
			-- за правым краем ленты (на слабом кадре лента обгоняла порции по 1 на ленту и плитки появлялись в кадре)
			local add = per
			if not legacySmooth() then
				local vis = math.floor((g.VW - p.x:getValue()) / g.STEP) + 1 -- последняя видимая плитка
				add = math.max(add, vis + 6 - count)
			end
			setCount(math.min(last, count + add))
		end)
		return function()
			c:Disconnect()
		end
	end, { count, last, p.rush } :: { any })
	local tiles: { [string]: any } = {}
	local TileC = if legacy then Tile else TileMemo
	for i = 1, math.min(count, last) do
		tiles["T" .. i] = e(TileC, { item = p.res.tiles[i], i = i, geo = g, order = p.order })
	end
	Probe.add("strip.render", os.clock() - ts0)
	if not legacySmooth() then
		-- case-smooth 01.12: лента — обычная рамка с обрезкой, а не CanvasGroup (CanvasGroup перерисовывал в текстуру
		-- всю ленту с 10+ вьюпортами КАЖДЫЙ кадр прокрутки). Появление/уход — раскрытие по высоте от центра
		-- (alpha → высота окна, плитки стоят на месте), фон и обводка гаснут вместе с ним.
		local H = g.TH + 16
		local open = p.alpha:map(function(a: number)
			local k = math.clamp(a, 0, 1)
			return 1 - (1 - k) ^ 3
		end)
		return e("Frame", {
			Name = "Strip" .. p.order,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(p.cx, p.y),
			Size = open:map(function(k: number)
				return UDim2.fromOffset(g.VW, math.floor(H * k + 0.5))
			end),
			Visible = p.alpha:map(function(a: number)
				return a > 0.001
			end),
			BackgroundColor3 = T.C.panel,
			BackgroundTransparency = p.alpha:map(function(a: number)
				return 1 - 0.85 * math.clamp(a, 0, 1)
			end),
			ClipsDescendants = true,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
			Stroke = e("UIStroke", { Color = T.C.rowStroke, Thickness = 2, Transparency = p.alpha:map(function(a: number)
				return 1 - math.clamp(a, 0, 1)
			end) }),
			Inner = e("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(#p.res.tiles * g.STEP, H),
				Position = p.x:map(function(x: number)
					return UDim2.new(0, x, 0.5, 0)
				end),
				BackgroundTransparency = 1,
			}, tiles),
			FadeL = e("Frame", { Size = UDim2.new(0, 180, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
				G = e("UIGradient", { Transparency = NumberSequence.new(0.15, 1) }),
			}),
			FadeR = e("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 180, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
				G = e("UIGradient", { Transparency = NumberSequence.new(1, 0.15) }),
			}),
			MarkGlow = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 70, 1, 40), BackgroundTransparency = 1, Image = T.Tex.glow, ImageColor3 = T.C.coinText, ImageTransparency = 0.35, ZIndex = 6 }),
			Mark = e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = T.C.coinText, BorderSizePixel = 0, ZIndex = 7 }),
		})
	end
	return e("CanvasGroup", {
		Name = "Strip" .. p.order,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(p.cx, p.y),
		Size = UDim2.fromOffset(g.VW, g.TH + 16),
		BackgroundColor3 = T.C.panel,
		BackgroundTransparency = 0.15,
		GroupTransparency = p.alpha:map(function(a: number)
			return 1 - a
		end),
		ClipsDescendants = true,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		-- review 22.11: обводка CanvasGroup рисуется вне группы — гасим её вместе с лентой (иначе пустая рамка
		-- висела на кейсе до старта ленты и поверх reveal)
		Stroke = e("UIStroke", { Color = T.C.rowStroke, Thickness = 2, Transparency = p.alpha:map(function(a: number)
			return 1 - a
		end) }),
		Inner = e("Frame", {
			Size = UDim2.fromOffset(#p.res.tiles * g.STEP, g.TH + 16),
			Position = p.x:map(function(x: number)
				return UDim2.fromOffset(x, 0)
			end),
			BackgroundTransparency = 1,
			ClipsDescendants = false,
		}, tiles),
		-- края гаснут в тёмное (глубина)
		FadeL = e("Frame", { Size = UDim2.new(0, 180, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, {
			G = e("UIGradient", { Transparency = NumberSequence.new(0.15, 1) }),
		}),
		FadeR = e("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 180, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, {
			G = e("UIGradient", { Transparency = NumberSequence.new(1, 0.15) }),
		}),
		-- маркер по центру: тонкая золотая линия со свечением
		MarkGlow = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 70, 1, 40), BackgroundTransparency = 1, Image = T.Tex.glow, ImageColor3 = T.C.coinText, ImageTransparency = 0.35, ZIndex = 6 }),
		Mark = e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = T.C.coinText, BorderSizePixel = 0, ZIndex = 7 }),
	})
end

local StripMemo = React.memo(Strip)

-- ===== Карточка выигрыша (reveal) =====
-- case-smooth 01.12: крупная подпись под карточкой — по ширине колонки, длинная ужимается (до 65 %), обводка
local function BigLabel(p: { text: string, size: number, width: number, y: number, color: Color3?, stroke: number, font: Font?, transparency: any })
	return e("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, p.y),
		Size = UDim2.fromOffset(p.width, p.size + 6),
		BackgroundTransparency = 1,
		FontFace = p.font or T.Font.ExtraBold,
		Text = p.text,
		TextScaled = true,
		TextColor3 = p.color or T.C.white,
		TextTransparency = p.transparency,
		ZIndex = 4,
	}, {
		C = e("UITextSizeConstraint", { MaxTextSize = p.size, MinTextSize = math.floor(p.size * 0.65) }),
		S = e("UIStroke", { Color = T.C.outline, Thickness = p.stroke, LineJoinMode = Enum.LineJoinMode.Round, Transparency = p.transparency }),
	})
end

local function RevealCard(p: { res: Result, index: number, n: number, x: number, y: number, size: Vector2, onEquip: (() -> ())?, equipped: boolean, touch: boolean?, step: number? })
	local r = p.res
	local v = EcoData.item(r.kind, r.id)
	local rs = T.Rarity[r.rarity] or T.Rarity.Common
	local mythic = r.rarity == "Mythic"
	local pop, popM = M.useMotor(0)
	local burst, setBurst = React.useState(0)
	React.useEffect(function()
		local th = task.delay((p.index - 1) * 0.15 / math.max(M.timeScale, 1e-3), function()
			M.springFrom(popM, 0.35, 1, "pop")
			setBurst(1)
			local rank = ({ Common = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4 } :: any)[r.rarity] or 0
			EcoData.sfx("reveal_" .. string.lower(r.rarity))
			if mythic then
				task.delay(0.25, function()
					EcoData.sfx("reveal_mythic_layer")
					setBurst(2)
				end)
			end
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	local W, H = p.size.X, p.size.Y
	local colors = if mythic then Fx.RAINBOW else { rs.labelHi, rs.label, Color3.new(1, 1, 1) }
	return e("Frame", {
		Name = "Reveal" .. p.index,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(p.x, p.y),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
	}, {
		Rays = e(Fx.Rays, { color = rs.label, size = W * 3.4, spin = if mythic then 9 else 5, transparency = 0.25, rainbow = mythic, scale = pop, zIndex = 0 }),
		Rays2 = if mythic or r.rarity == "Legendary" then e(Fx.Rays, { color = rs.labelHi, size = W * 2.4, spin = -7, transparency = 0.45, rainbow = mythic, scale = pop, zIndex = 0 }) else nil,
		Glow = e(Fx.Glow, { color = rs.label, size = W * 2.6, transparency = 0.15, scale = pop, zIndex = 0 }),
		Burst = e(Fx.Emitter, { kind = "none", size = Vector2.new(W, H), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), burst = burst, burstCount = if mythic then 70 else 40, burstColors = colors, burstSpeed = if mythic then 760 else 560, zIndex = 3 }),
		Card = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, {
			S = e("UIScale", { Scale = pop }),
			C = e(Kit.RarityCard, { rarity = r.rarity, name = v.name, kind = v.typeLabel, knife = v.knife, image = v.image, imageScale = if v.image then 0.9 else nil, fx = v.fx, size = p.size, live = true,
				rarSize = if legacySmooth() then nil else (if p.n == 1 then 20 else 18),
				nameSize = if legacySmooth() then nil else (if p.n == 1 then 30 else 26),
				stripFrac = if legacySmooth() then nil else 0.27 }),
		}),
		Label = if not legacySmooth() then nil else e(Txt.T, {
			text = T.spaced(string.upper(r.rarity)) .. "  ·  " .. v.typeLabel,
			size = if p.n == 1 then 20 else 16,
			color = rs.labelHi,
			stroke = 2,
			position = UDim2.new(0.5, 0, 1, 26),
			anchor = Vector2.new(0.5, 0.5),
			transparency = pop:map(function(a: number)
				return 1 - math.clamp(a, 0, 1)
			end),
		}),
		Name_ = if not legacySmooth() then nil else e(Txt.T, {
			text = v.name,
			size = if p.n == 1 then 54 else 36,
			stroke = 3,
			position = UDim2.new(0.5, 0, 1, if p.n == 1 then 64 else 54),
			anchor = Vector2.new(0.5, 0.5),
			transparency = pop:map(function(a: number)
				return 1 - math.clamp(a, 0, 1)
			end),
		}),
		-- case-smooth: подписи выигрыша крупно (телефон ×1: имя 64 design px ≈ 28 pt, редкость · нож 32 ≈ 14 pt)
		Label2 = if legacySmooth() then nil else e(BigLabel, {
			text = T.spaced(string.upper(r.rarity)) .. "  ·  " .. v.typeLabel,
			size = if p.n == 1 then (if p.touch then 32 else 26) else (if p.touch then 26 else 21),
			width = if p.n == 1 then 640 else (p.step or 340) - 16,
			y = if p.n == 1 then 32 else 28,
			color = rs.labelHi,
			stroke = 2.5,
			transparency = pop:map(function(a: number)
				return 1 - math.clamp(a, 0, 1)
			end),
		}),
		Name2 = if legacySmooth() then nil else e(BigLabel, {
			text = v.name,
			size = if p.n == 1 then (if p.touch then 64 else 58) else (if p.touch then 42 else 36),
			width = if p.n == 1 then 720 else (p.step or 340) - 16,
			y = if p.n == 1 then (if p.touch then 84 else 78) else (if p.touch then 70 else 64),
			stroke = 3.5,
			transparency = pop:map(function(a: number)
				return 1 - math.clamp(a, 0, 1)
			end),
		}),
		Tag = if r.duplicate
			then e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, if p.n == 1 then (if legacySmooth() then 112 else 140) else (if legacySmooth() then 92 else 116)), Size = UDim2.fromOffset(260, 40), BackgroundTransparency = 1 }, {
				L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				D = e(Txt.T, { text = T.spaced(TXT.duplicate), size = if legacySmooth() then 16 else 22, color = T.C.textSecondary, stroke = 1.5, order = 1 }),
				I = e("ImageLabel", { Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = T.Icon.coin, LayoutOrder = 2 }),
				N = e(Txt.T, { text = "+" .. T.comma(r.coins), size = if legacySmooth() then 26 else 30, color = T.C.coinText, stroke = 2, order = 3 }),
			})
			elseif p.n > 1 and p.onEquip
			then e(Kit.Button, {
				variant = if p.equipped then "grey" else "green",
				disabled = p.equipped,
				size = if legacySmooth() then Vector2.new(150, 48) else Vector2.new(170, 56),
				text = if p.equipped then TXT.equipped else TXT.equip,
				textSize = if legacySmooth() then 22 else 26,
				anchorPoint = Vector2.new(0.5, 0.5),
				position = UDim2.new(0.5, 0, 1, if legacySmooth() then 104 else 130),
				sfx = "ui_equip",
				onClick = p.onEquip,
			})
			else e(Txt.T, { text = T.spaced(TXT.newItem), size = if legacySmooth() then 18 else 24, color = T.C.positiveHi, stroke = 2, position = UDim2.new(0.5, 0, 1, if p.n == 1 then (if legacySmooth() then 106 else 134) else (if legacySmooth() then 88 else 112)), anchor = Vector2.new(0.5, 0.5) }),
	})
end

-- ===== Слой =====
local function CaseOpening(_props: {})
	local payload, setPayload = React.useState(nil :: Payload?)
	local phase, setPhase = React.useState("idle") -- idle | play | reveal
	local equipped, setEquipped = React.useState({} :: { [number]: boolean })
	local dim, setDim = React.useBinding(0)
	local caseA, setCaseA = React.useBinding(0)
	local flash, setFlash = React.useBinding(1)
	local stripA, setStripA = React.useBinding(0)
	local caseBurst, setCaseBurst = React.useState(0)
	local xs = { React.useBinding(0) }
	local x2 = { React.useBinding(0) }
	local x3 = { React.useBinding(0) }
	local stripX = { xs, x2, x3 }
	local skipRef = React.useRef(false)
	local rush, setRush = React.useState(false) -- perf_case: пропуск — домонтировать плитки лент сразу
	local control = React.useRef(CaseView.newControl())
	local geoRef = React.useRef(nil :: any)
	-- perf_case: Studio-замер (workspace.BA_PerfProbe = true) — метки коммитов фаз
	React.useLayoutEffect(function()
		if phase ~= "idle" and Probe.on() then
			Probe.mark("commit." .. phase)
		end
		return nil
	end, { phase })

	React.useEffect(function()
		UiPreload.start() -- perf_case: фоновая предзагрузка картинок/мешей/эталонов ножей (один раз)
		local ec = EcoData.economy()
		if not ec then
			return nil
		end
		local c = ec.CaseOpened:Connect(function(data: Payload)
			Probe.watch(9)
			-- perf_case: эталоны моделей выигрыша (полные — для reveal) и плиток ленты (LOD) — вперёд очереди прогрева
			local prewarm = ViewportHold.prewarm
			if prewarm then
				local full, tiles = {}, {}
				for _, r in data.results do
					local k = EcoData.item(r.kind, r.id).knife
					if k then
						table.insert(full, k)
					end
					for _, ref in r.tiles do
						local tk = EcoData.item(ref.kind, ref.id).knife
						if tk then
							table.insert(tiles, tk)
						end
					end
				end
				prewarm(tiles, { front = true })
				prewarm(full, { live = true, front = true })
			end
			setEquipped({})
			setRush(false)
			setPayload(data)
			setPhase("play")
			Probe.mark("setState")
		end)
		local c2 = EcoData.CloseOpening:Connect(function()
			setCovered(false)
			setPhase("idle")
			setPayload(nil)
			setDim(0)
		end)
		return function()
			c:Disconnect()
			c2:Disconnect()
			setCovered(false)
		end
	end, {})

	-- таймлайн
	React.useEffect(function()
		if phase ~= "play" or not payload then
			return nil
		end
		skipRef.current = false
		local n = #payload.results
		local ctl = control.current
		ctl.shake, ctl.open, ctl.pop = 0, 0, 0.7
		local t = 0
		local lidDone, rollStarted = false, false
		local lastIdx = { -1, -1, -1 }
		local stopped = { false, false, false }
		local spin = if n == 1 then TL.spin1 else TL.spin3
		local tEnd = TL.roll + (n - 1) * TL.stagger + spin
		EcoData.sfx("case_charge")
		local lastShake = 0
		local covered = false
		-- case-smooth: пропуск — ленты не телепортируются, а за SKIP_GLIDE доезжают до выигрыша (Cubic Out)
		local SKIP_GLIDE = 0.4
		local glideT: number? = nil
		local glideFrom = { 0, 0, 0 }
		local smoothOn = not legacySmooth()
		local conn
		conn = RunService.RenderStepped:Connect(function(rdt) -- ui-fix3: лента — по кадру отрисовки
			-- case-smooth: длинный кадр (подгрузка, сборщик) не «перематывает» анимацию — шаг не больше 1/20 с:
			-- лента не прыгает на сотни пикселей, а порции плиток успевают домонтироваться до въезда в кадр
			local dt = (if smoothOn then math.min(rdt, 0.05) else rdt) * M.timeScale
			if skipRef.current and t < tEnd then
				skipRef.current = false
				if smoothOn and t >= TL.roll then
					glideT = t
					for j = 1, n do
						glideFrom[j] = stripX[j][1]:getValue()
					end
					tEnd = t + SKIP_GLIDE
				else
					t = math.max(t, tEnd - 0.02)
				end
			end
			t += dt
			local g = geoRef.current
			-- A: кейс
			setDim(math.clamp(t / 0.3, 0, 1))
			if t >= 0.3 and not covered then
				covered = true
				setCovered(true)
			end
			local ap = math.clamp(t / 0.35, 0, 1)
			ctl.pop = 0.7 + 0.3 * TweenService:GetValue(ap, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			ctl.shake = if t < TL.lid then math.clamp((t - TL.shakeFrom) / (TL.lid - TL.shakeFrom), 0, 1) ^ 1.6 else math.max(0, 1 - (t - TL.lid) / 0.15)
			if t < TL.lid and t >= TL.shakeFrom and t - lastShake >= 0.14 - 0.07 * ctl.shake then
				lastShake = t
				EcoData.sfx("case_shake", 0.9 + 0.3 * ctl.shake)
			end
			if t >= TL.lid and not lidDone then
				lidDone = true
				EcoData.sfx("case_slam")
				Probe.mark("case_slam")
				setCaseBurst(os.clock())
			end
			ctl.open = TweenService:GetValue(math.clamp((t - TL.lid) / 0.28, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			setFlash(if t < TL.lid then 1 else math.clamp((t - TL.lid) / 0.4, 0, 1) ^ 0.6)
			setCaseA(if t < TL.roll then ap else math.max(0, 1 - (t - TL.roll) / 0.2))
			-- B: ленты
			if t >= TL.roll then
				if not rollStarted then
					rollStarted = true
					EcoData.sfx("case_roll_start")
				Probe.mark("case_roll_start")
				end
				setStripA(math.clamp((t - TL.roll) / 0.25, 0, 1))
			end
			if g then
				for j = 1, n do
					local res = payload.results[j]
					local s0 = TL.roll + (j - 1) * TL.stagger
					local k = math.clamp((t - s0) / spin, 0, 1)
					local x0 = g.VW / 2 - (2 * g.STEP + g.TW / 2)
					local x1 = g.VW / 2 - ((res.win - 1) * g.STEP + g.TW / 2 + g.jitter[j])
					local x = x0 + (x1 - x0) * ease(k)
					local gt = glideT
					if gt then
						local q = math.clamp((t - gt) / SKIP_GLIDE, 0, 1)
						k = q
						x = glideFrom[j] + (x1 - glideFrom[j]) * (1 - (1 - q) ^ 3)
					end
					stripX[j][2](x)
					local idx = math.floor((g.VW / 2 - x - g.TW / 2) / g.STEP + 0.5)
					if idx ~= lastIdx[j] and t > s0 then
						lastIdx[j] = idx
						if k < 1 then
							EcoData.sfx("case_tick", 0.95 + 0.4 * k + 0.05 * (j - 1))
						end
					end
					if k >= 1 and not stopped[j] then
						stopped[j] = true
						EcoData.sfx("case_tick_final", 1 + 0.1 * (j - 1))
					end
				end
			end
			if t >= tEnd + TL.revealDelay then
				conn:Disconnect()
				setPhase("reveal")
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { phase, payload } :: { any })

	-- reveal: ленты гаснут
	React.useEffect(function()
		if phase ~= "reveal" then
			return nil
		end
		local t = 0
		local c = RunService.RenderStepped:Connect(function(dt)
			t += dt * M.timeScale
			setStripA(math.max(0, 1 - t / 0.25))
		end)
		return function()
			c:Disconnect()
		end
	end, { phase })

	if phase == "idle" or not payload then
		return nil
	end
	local p = payload :: Payload
	local n = #p.results
	local look = EcoData.look(p.caseId)

	local function close()
		EcoData.sfx("ui_vote_pick")
		setCovered(false)
		setPhase("idle")
		setPayload(nil)
		setDim(0)
	end
	local function equip(i: number)
		local r = p.results[i]
		local lc = EcoData.loadout()
		if lc and lc.actions and lc.actions.equipItem then
			lc.actions.equipItem(r.kind, r.id)
		end
		local nx = table.clone(equipped)
		nx[i] = true
		setEquipped(nx)
	end

	return e(Canvas, {
		zIndex = 50,
		render = function(m: any)
			local tr0 = os.clock()
			Probe.mark("render." .. phase)
			local cx, cy = m.w / 2, m.h / 2
			local old = legacySmooth()
			-- case-smooth 01.12 (Daniil: «подписи не видно»): плитки крупнее, подписи крупные; на тач-экране ещё крупнее
			-- (UIScale телефона ~0,45: имя 32–34 design px ≈ 14–15 pt). ×3 по высоте влезает в холст телефона (~880).
			local geo: any = if old
				then (if n == 1
					then { TW = 160, TH = 196, STEP = 172 }
					else { TW = 128, TH = 158, STEP = 138 })
				elseif m.touch then (if n == 1
					then { TW = 232, TH = 290, STEP = 250, rar = 22, name = 34 }
					else { TW = 172, TH = 212, STEP = 186, rar = 20, name = 32 })
				else (if n == 1
					then { TW = 184, TH = 226, STEP = 200, rar = 17, name = 26 }
					else { TW = 152, TH = 188, STEP = 166, rar = 16, name = 23 })
			geo.VW = math.min(m.w - 160, 1560)
			if not geoRef.current or geoRef.current.n ~= n or geoRef.current.VW ~= geo.VW or geoRef.current.TW ~= geo.TW or geoRef.current.payload ~= p then
				local jitter = {}
				for j = 1, n do
					jitter[j] = (math.random() - 0.5) * geo.TW * 0.7
				end
				geoRef.current = { TW = geo.TW, TH = geo.TH, STEP = geo.STEP, VW = geo.VW, rar = geo.rar, name = geo.name, jitter = jitter, n = n, payload = p }
			end
			local kids: { [string]: any } = {
				Dim = e("TextButton", {
					Text = "",
					AutoButtonColor = false,
					Modal = true,
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromHex("#07080B"),
					BackgroundTransparency = dim:map(function(v: number)
						return 1 - 0.86 * v -- review 22.11: 0,72 → 0,86, окно Cases не просвечивает сквозь reveal
					end),
					BorderSizePixel = 0,
					ZIndex = 0,
					[React.Event.Activated] = function()
						if phase == "play" then
							skipRef.current = true
							setRush(true)
						end
					end,
				}),
				Flash = e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(cx, cy - 40),
					Size = UDim2.fromOffset(m.w * 1.6, m.w * 1.6),
					BackgroundTransparency = 1,
					Image = T.Tex.glow,
					ImageColor3 = look.aura or Color3.new(1, 1, 1),
					ImageTransparency = flash,
					ZIndex = 8,
				}),
			}
			if phase == "play" then
				kids.CaseGlow = e(Fx.Glow, { color = look.aura or T.C.white, size = 760, position = UDim2.fromOffset(cx, cy - 30), transparency = caseA:map(function(a: number)
					return 1 - 0.6 * a
				end) })
				kids.CaseRays = e(Fx.Rays, { color = look.aura or T.C.white, size = 900, position = UDim2.fromOffset(cx, cy - 30), spin = 6, transparency = caseA:map(function(a: number)
					return 1 - 0.35 * a
				end) })
				kids.Case = e("CanvasGroup", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(cx, cy - 30),
					Size = UDim2.fromOffset(760, 600),
					BackgroundTransparency = 1,
					GroupTransparency = caseA:map(function(a: number)
						return 1 - a
					end),
				}, {
					V = e(CaseView.View, { caseId = p.caseId, size = UDim2.fromScale(1, 1), control = control.current, sway = 6, zoom = 1.05 }),
				})
				kids.CaseBurst = e(Fx.Emitter, { kind = "none", size = Vector2.new(500, 400), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(cx, cy - 30), burst = caseBurst, burstCount = 46, burstColors = { look.aura or Color3.new(1, 1, 1), Color3.new(1, 1, 1) }, burstSpeed = 700, zIndex = 9 })
				kids.Skip = e(Txt.T, { text = TXT.tapToSkip, size = if old then 18 elseif m.touch then 28 else 20, font = T.Font.Bold, color = T.C.textSecondary, stroke = 1.5, position = UDim2.fromOffset(cx, if old then math.min(m.h - 60, cy + (n * (geo.TH + 16) + (n - 1) * 20) / 2 + 44) else math.min(m.h - 28, cy + (n * (geo.TH + 16) + (n - 1) * 20) / 2 + 34)), anchor = Vector2.new(0.5, 0.5), transparency = stripA:map(function(a: number)
					return 1 - a * 0.9
				end) })
			end
			-- ленты (в reveal гаснут); perf_case: geo — стабильная таблица (geoRef), иначе React.memo ленты бесполезен
			local sgeo = if legacyCase() then geo else geoRef.current
			local StripC = if legacyCase() then Strip else StripMemo
			local gap = 20
			local totalH = n * (geo.TH + 16) + (n - 1) * gap
			for j = 1, n do
				local y = cy - totalH / 2 + (j - 1) * (geo.TH + 16 + gap) + (geo.TH + 16) / 2
				kids["S" .. j] = e(StripC, { res = p.results[j], geo = sgeo, x = stripX[j][1], alpha = stripA, order = j, n = n, y = y, cx = cx, rush = rush })
			end
			if phase == "reveal" then
				local size = if n == 1
					then (if m.touch and not old then Vector2.new(270, 330) else Vector2.new(250, 306))
					else (if m.touch and not old then Vector2.new(220, 270) else Vector2.new(200, 245))
				local step = size.X + (if n > 1 and not old then 150 else 140)
				for j = 1, n do
					local x = cx + (j - (n + 1) / 2) * step
					kids["R" .. j] = e(RevealCard, {
						res = p.results[j],
						index = j,
						n = n,
						x = x,
						y = cy - 70,
						size = size,
						touch = m.touch,
						step = step,
						equipped = equipped[j] == true,
						onEquip = function()
							equip(j)
						end,
					})
				end
				local r1 = p.results[1]
				local btns: { [string]: any } = {
					L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }),
				}
				if n == 1 and not r1.duplicate then
					btns.Equip = e(Kit.Button, { variant = if equipped[1] then "grey" else "green", disabled = equipped[1] == true, size = Vector2.new(240, 66), text = if equipped[1] then TXT.equipped else TXT.equip, textSize = 34, layoutOrder = 1, idleSweep = if equipped[1] then nil else 3, sfx = "ui_equip", onClick = function()
						equip(1)
					end })
				end
				btns.Ok = e(Kit.Button, { variant = if n == 1 and not r1.duplicate then "grey" else "green", size = Vector2.new(180, 66), text = TXT.ok, textSize = 34, layoutOrder = 2, onClick = close })
				kids.Buttons = e(Kit.Appear, { visible = true, index = n + 4, size = UDim2.fromOffset(520, 80), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(cx, math.min(m.h - 70, cy + size.Y / 2 + 190)) }, btns)
			end
			Probe.add("render." .. phase, os.clock() - tr0)
			return kids
		end,
	})
end

return CaseOpening
