--!strict
-- Переход-«шторки» v3 (ui-curtain2 27.11, правки Daniil).
-- Надпись разделена: «BLADE» едет на левой панели, «ARENA» — на правой. Панели съезжаются → слова встречаются
-- в «BLADE ARENA» по центру; держатся закрытыми, пока вызывающий не скажет open(); расходятся — каждое слово
-- уезжает со своей панелью. Стык — тёплое золото (тонкая яркая жила + мягкое свечение + бегущий блик нашей
-- текстурой glow), за надписью слабые лучи (наш sunburst). Векторных украшений кодом нет: только панели-градиенты
-- и наши текстуры. Мелкие подписи ARENA / LOBBY / RESULTS убраны (параметр label оставлен ради совместимости).
-- API: close(label?) / open() / cover(fn, label?) / isClosed(). Свой ScreenGui поверх всего UI.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Tokens = require(script.Parent.Parent.kit.Tokens)
local Sfx = require(script.Parent.Parent.kit.Sfx)

local Curtain = {}

Curtain.CloseTime = 0.3 -- с: съезжаются (Quint Out — быстро и мягко садятся, без перехлёста слов)
Curtain.OpenTime = 0.42 -- с: расходятся (Quint InOut)
Curtain.MinHold = 0.3 -- с: минимум закрытыми после полного закрытия — «BLADE ARENA» успевает прочитаться
Curtain.MaxHold = 8 -- с: страховка — дольше закрытыми не бывают никогда (open() не пришёл — откроются сами)
local SLANT = 14 -- град: наклон стыка
local OVER = 1.8 -- панели выше экрана в OVER раз (наклон не открывает углы на 4:3 … 21:9)

-- Тёплое золото (из кита: coinText / coinLine) — жила стыка и блик.
local GOLD_HI = Color3.fromHex("#FFF3C4")
local GOLD = Tokens.C.coinText -- #FFD84A
local GOLD_DEEP = Tokens.C.coinLine -- #FFC21A
local WARM_DARK = Color3.fromHex("#2A2317") -- тёплый отсвет жилы на тёмной панели

-- Положения: открыто — панели за краями экрана, закрыто — стык в центре.
local SHUT_L, SHUT_R = 0.505, 0.495
local OPEN_L, OPEN_R = -0.34, 1.34
local GAP = 0.018 -- доля ширины экрана между словом и стыком
local WORD_SHUT_L = 0.5 - GAP
local WORD_SHUT_R = 0.5 + GAP
local WORD_OPEN_L = WORD_SHUT_L + (OPEN_L - SHUT_L) -- слово сдвигается ровно на столько же, сколько панель
local WORD_OPEN_R = WORD_SHUT_R + (OPEN_R - SHUT_R)

type Side = {
	panel: Frame,
	glow: Frame,
	shine: ImageLabel,
	word: TextLabel,
	wordStroke: UIStroke,
}
type Gui = {
	gui: ScreenGui,
	l: Side,
	r: Side,
	rays: ImageLabel,
	flash: ImageLabel,
}

local g: Gui? = nil
local closed = false
local closedAt = 0
local seq = 0
local tweens: { Tween } = {}

local function dbg(msg: string)
	local p = Players.LocalPlayer
	if p and p:GetAttribute("BA_CurtainDebug") then
		print(`[Curtain] {msg} t={string.format("%.2f", os.clock())}`)
	end
end

local function grad(parent: Instance, rot: number, color: ColorSequence?, transp: NumberSequence?)
	local u = Instance.new("UIGradient")
	u.Rotation = rot
	if color then
		u.Color = color
	end
	if transp then
		u.Transparency = transp
	end
	u.Parent = parent
end

-- Панель: тёмная фактура кита (panel → row к стыку, тёплый отсвет у кромки) + вертикальная виньетка,
-- по кромке — золотая жила (2 слоя: мягкое свечение и яркая середина) и бегущий блик.
local function makeSide(name: string, side: number, gui: ScreenGui): Side
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
	f.Size = UDim2.fromScale(0.75, OVER)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Rotation = SLANT
	f.ZIndex = 1
	-- 0 = дальний край, 1 = стык (для правой панели градиент развёрнут)
	grad(f, if side < 0 then 0 else 180, ColorSequence.new({
		ColorSequenceKeypoint.new(0, Tokens.C.panel),
		ColorSequenceKeypoint.new(0.62, Tokens.C.row),
		ColorSequenceKeypoint.new(0.9, Color3.fromHex("#23252C")),
		ColorSequenceKeypoint.new(1, WARM_DARK),
	}))
	f.Parent = gui

	-- вертикальная виньетка: верх и низ экрана темнее, центр (надпись) светлее
	local vig = Instance.new("Frame")
	vig.Name = "Vignette"
	vig.Size = UDim2.fromScale(1, 1)
	vig.BackgroundColor3 = Color3.new(0, 0, 0)
	vig.BorderSizePixel = 0
	vig.ZIndex = 2
	grad(vig, 90, nil, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.32, 0.6),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.68, 0.6),
		NumberSequenceKeypoint.new(1, 0.35),
	}))
	vig.Parent = f

	local edgeX = if side < 0 then 1 else 0
	-- мягкое свечение у кромки (затухает внутрь панели)
	local glow = Instance.new("Frame")
	glow.Name = "SeamGlow"
	glow.AnchorPoint = Vector2.new(edgeX, 0)
	glow.Position = UDim2.fromScale(edgeX, 0)
	glow.Size = UDim2.fromScale(0.09, 1)
	glow.BackgroundColor3 = GOLD_DEEP
	glow.BorderSizePixel = 0
	glow.ZIndex = 3
	grad(glow, if side < 0 then 180 else 0, nil, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.18, 0.82),
		NumberSequenceKeypoint.new(0.5, 0.95),
		NumberSequenceKeypoint.new(1, 1),
	}))
	glow.Parent = f

	-- яркая жила по кромке: светлое золото, по длине — ярче у центра экрана
	local core = Instance.new("Frame")
	core.Name = "SeamCore"
	core.AnchorPoint = Vector2.new(edgeX, 0)
	core.Position = UDim2.fromScale(edgeX, 0)
	core.Size = UDim2.new(0, 3, 1, 0)
	core.BackgroundColor3 = Color3.new(1, 1, 1)
	core.BorderSizePixel = 0
	core.ZIndex = 4
	grad(core, 90, ColorSequence.new({
		ColorSequenceKeypoint.new(0, GOLD_DEEP),
		ColorSequenceKeypoint.new(0.5, GOLD_HI),
		ColorSequenceKeypoint.new(1, GOLD_DEEP),
	}), NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 0.6),
	}))
	core.Parent = f

	-- бегущий блик вдоль жилы (наша текстура glow), едет сверху вниз пока шторки закрыты
	local shine = Instance.new("ImageLabel")
	shine.Name = "SeamShine"
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(edgeX, 0.3)
	shine.Size = UDim2.fromScale(0.06, 0.09)
	shine.BackgroundTransparency = 1
	shine.Image = Tokens.Tex.glow
	shine.ImageColor3 = GOLD_HI
	shine.ImageTransparency = 1
	shine.ZIndex = 5
	shine.Parent = f

	-- слово: белое → светлое золото к низу, тёмная обводка кита
	local word = Instance.new("TextLabel")
	word.Name = if side < 0 then "WordBlade" else "WordArena"
	word.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
	word.Size = UDim2.fromScale(0.4, 0.17)
	word.BackgroundTransparency = 1
	word.FontFace = Tokens.Font.ExtraBold
	word.TextScaled = true
	word.TextXAlignment = if side < 0 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	word.TextColor3 = Color3.new(1, 1, 1)
	word.Text = Tokens.spaced(if side < 0 then "BLADE" else "ARENA")
	word.ZIndex = 20
	grad(word, 90, ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.55, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFE7A0")),
	}))
	local ts = Instance.new("UITextSizeConstraint")
	ts.MaxTextSize = 150
	ts.Parent = word
	local wordStroke = Instance.new("UIStroke")
	wordStroke.Thickness = 5
	wordStroke.Color = Tokens.C.outline
	wordStroke.LineJoinMode = Enum.LineJoinMode.Round
	wordStroke.Parent = word
	word.Parent = gui

	return { panel = f, glow = glow, shine = shine, word = word, wordStroke = wordStroke }
end

local function ensure(): Gui?
	if g and g.gui.Parent then
		return g
	end
	local player = Players.LocalPlayer
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "BA_Curtain"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.DisplayOrder = 1000
	gui.Enabled = false

	local l = makeSide("Left", -1, gui)
	local r = makeSide("Right", 1, gui)

	-- слабые тёплые лучи за надписью (наша текстура sunburst), видны только закрытыми
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1.1, 1.1)
	rays.BackgroundTransparency = 1
	rays.Image = Tokens.Tex.sunburst
	rays.ImageColor3 = GOLD
	rays.ImageTransparency = 1
	rays.ZIndex = 10
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.DominantAxis = Enum.DominantAxis.Height
	ar.Parent = rays
	rays.Parent = gui

	-- вспышка в момент смыкания (наша текстура glow)
	local flash = Instance.new("ImageLabel")
	flash.Name = "Flash"
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(0.5, 0.9)
	flash.BackgroundTransparency = 1
	flash.Image = Tokens.Tex.glow
	flash.ImageColor3 = GOLD
	flash.ImageTransparency = 1
	flash.ZIndex = 11
	flash.Parent = gui

	gui.Parent = pg
	g = { gui = gui, l = l, r = r, rays = rays, flash = flash }
	return g
end

local function stopAll()
	for _, t in tweens do
		t:Cancel()
	end
	table.clear(tweens)
end

local function tween(obj: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local t = TweenService:Create(obj, info, props)
	table.insert(tweens, t)
	t:Play()
	return t
end

local function placeOpen(c: Gui)
	c.l.panel.Position = UDim2.fromScale(OPEN_L, 0.5)
	c.r.panel.Position = UDim2.fromScale(OPEN_R, 0.5)
	c.l.word.Position = UDim2.fromScale(WORD_OPEN_L, 0.5)
	c.r.word.Position = UDim2.fromScale(WORD_OPEN_R, 0.5)
	c.rays.ImageTransparency = 1
	c.flash.ImageTransparency = 1
	c.l.shine.ImageTransparency = 1
	c.r.shine.ImageTransparency = 1
end

-- Блик бежит по жиле сверху вниз, пауза, снова (пока закрыты).
local function runShine(c: Gui, my: number)
	task.spawn(function()
		while seq == my and closed do
			for _, s in { c.l, c.r } do
				s.shine.Position = UDim2.fromScale(s.shine.Position.X.Scale, 0.3)
				s.shine.ImageTransparency = 0.15
				local info = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				tween(s.shine, info, { Position = UDim2.fromScale(s.shine.Position.X.Scale, 0.7) })
				tween(s.shine, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.45), { ImageTransparency = 1 })
			end
			task.wait(1.6)
		end
	end)
end

-- Закрыть шторки. label игнорируется (мелкие подписи убраны по правке Daniil 27.11).
function Curtain.close(_label: string?)
	local c = ensure()
	if not c then
		return
	end
	seq += 1
	local my = seq
	stopAll()
	if not closed then
		placeOpen(c)
		Sfx.play("vfx_whoosh", 1.15)
	end
	c.gui.Enabled = true
	closed = true
	closedAt = os.clock()
	dbg("close")
	local inT = TweenInfo.new(Curtain.CloseTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	tween(c.l.panel, inT, { Position = UDim2.fromScale(SHUT_L, 0.5) })
	tween(c.r.panel, inT, { Position = UDim2.fromScale(SHUT_R, 0.5) })
	tween(c.l.word, inT, { Position = UDim2.fromScale(WORD_SHUT_L, 0.5) })
	tween(c.r.word, inT, { Position = UDim2.fromScale(WORD_SHUT_R, 0.5) })
	-- смыкание: вспышка золота + лучи проявляются
	local hit = Curtain.CloseTime * 0.55
	tween(c.flash, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, hit), { ImageTransparency = 0.35 })
	task.delay(hit + 0.08, function()
		if seq == my and closed then
			tween(c.flash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
		end
	end)
	tween(c.rays, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, hit), { ImageTransparency = 0.9 })
	c.rays.Rotation = 0
	tween(c.rays, TweenInfo.new(12, Enum.EasingStyle.Linear), { Rotation = 40 })
	task.delay(Curtain.CloseTime * 0.85, function()
		if seq == my and closed then
			Sfx.play("blade_draw", 1.1)
			runShine(c, my)
		end
	end)
	-- страховка: open() так и не пришёл — открыться самим
	task.delay(Curtain.CloseTime + Curtain.MaxHold, function()
		if seq == my and closed then
			warn("[Curtain] MaxHold: open() не пришёл — открываем по таймауту")
			Curtain.open()
		end
	end)
end

-- Раздвинуть (не раньше MinHold после полного закрытия).
function Curtain.open()
	local c = g
	if not c or not closed then
		return
	end
	closed = false
	seq += 1
	local my = seq
	local wait = math.max(0, closedAt + Curtain.CloseTime + Curtain.MinHold - os.clock())
	task.delay(wait, function()
		if seq ~= my then
			return
		end
		stopAll()
		dbg(`open (закрыты {string.format("%.2f", os.clock() - closedAt)} с)`)
		Sfx.play("vfx_whoosh", 1.35)
		local outT = TweenInfo.new(Curtain.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		tween(c.l.panel, outT, { Position = UDim2.fromScale(OPEN_L, 0.5) })
		tween(c.r.panel, outT, { Position = UDim2.fromScale(OPEN_R, 0.5) })
		tween(c.l.word, outT, { Position = UDim2.fromScale(WORD_OPEN_L, 0.5) })
		tween(c.r.word, outT, { Position = UDim2.fromScale(WORD_OPEN_R, 0.5) })
		local fade = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(c.rays, fade, { ImageTransparency = 1 })
		tween(c.flash, fade, { ImageTransparency = 1 })
		tween(c.l.shine, fade, { ImageTransparency = 1 })
		tween(c.r.shine, fade, { ImageTransparency = 1 })
		task.delay(Curtain.OpenTime + 0.02, function()
			if seq == my and not closed then
				c.gui.Enabled = false
			end
		end)
	end)
end

function Curtain.isClosed(): boolean
	return closed
end

-- Закрыть → (когда закрылись) fn() → открыть. Для смены кадра без затемнения (подиум ↔ матч).
function Curtain.cover(fn: () -> (), label: string?)
	Curtain.close(label)
	local my = seq
	task.delay(Curtain.CloseTime + 0.02, function()
		if seq ~= my then
			fn()
			return
		end
		local ok, err = pcall(fn)
		if not ok then
			warn("[Curtain] cover: " .. tostring(err))
		end
		Curtain.open()
	end)
end

return Curtain
