-- KnifeFxV5 — СОСТАВНЫЕ эффекты на ноже (vfx-v5, 21.11). docs/reports/vfx_knife_v5.md
-- Отзыв Daniil на v4: «по одному эффекту на нож — неправильно, нужны составные: несколько слоёв, которые дополняют
-- друг друга по цветам, всё по таймингам». Каждый вариант = 4–5 слоёв разного типа в одной цветовой схеме:
--   БАЗА (постоянно: аура/дым/пламя) · ДВИЖЕНИЕ (орбиты/кольца) · ПУЛЬС (каждые ~1.2–1.6 с) · АКЦЕНТ (каждые ~3.2–3.8 с).
-- Только текстуры художников из Creator Store (VFX PACK Euphoric Games 112672322113504 + Roblox Particle Pack, те же id,
-- что в Snowboard FxPro). Своих картинок нет, загрузок нет, без Highlight/Neon-оболочек. В игру по умолчанию НЕ подключено.
-- API (клиент):
--   M.apply(knifeModel, name, opts?) -> folder   opts.lite = true: LOD для чужих/летящих ножей (без слоёв Full, частиц ×0.5)
--   M.clear(knifeModel)
--   M.setVisible(knifeModel, bool)
--   M.run(knifeModel) -> RBXScriptConnection    -- таймлайн: орбиты, кольца, пульсы, акценты, мерцание молний (Edit и Play)
--   M.editEmit(root, dt)                        -- только превью в Edit: ручной Emit по Rate
local RunService = game:GetService("RunService")
local M = {}
M.VERSION = 5
M.VARIANTS = { "VioletStorm", "GaleStar", "InkThunder", "FrostCrystal", "SolarCrown" }
M.INFO = {
	VioletStorm = { Display = "Violet Storm", Rarity = "Mythic",
		Layers = "пламя-аура · кольцо молний (бежит к острию) · Beam-разряды · выброс искр + шок-кольцо · дым у рукояти" },
	GaleStar = { Display = "Gale Star", Rarity = "Legendary",
		Layers = "2 дуги ветра на орбите · ветер-штрихи + гало · смазы-полумесяцы · звезда-блик + звёздный дождь · шлейф" },
	InkThunder = { Display = "Ink Thunder", Rarity = "Mythic",
		Layers = "чернильный дым · молнии по кромкам · треск-вспышки · чернильные брызги + кольцо · маджента-гало" },
	FrostCrystal = { Display = "Frost Crystal", Rarity = "Legendary",
		Layers = "морозный пар · 3 кристалла на орбите · морозное кольцо + блики · ледяной взрыв на острие · холодное гало" },
	SolarCrown = { Display = "Solar Crown", Rarity = "Epic",
		Layers = "золотые языки + угли · 2 кометы-спирали · солнечный венец на острие · золотые разряды · вспышка + искры" },
}

local function id(n) return "rbxassetid://" .. tostring(n) end
local TX = {
	Glow = id(1075864321), -- мягкое гало (Roblox Particle Pack)
	Sparkle = id(1053546634), -- 4-лучевая звезда, чистая альфа
	Spark = id(8037777212), -- тонкая искра
	Streak = id(10439119562), -- длинный штрих
	Line = id(8985611391), -- игла-блик (анаморфный)
	Smoke = id(16669188960), -- 4x4 аниме-дым (тушь)
	SmokeSoft = id(14006773822), -- 4x4 мягкий дым
	FireAnime = id(16676544947), -- 4x4 аниме-пламя
	Embers = id(11187840108), -- угли
	Bolt2 = id(16951505034), -- 2x2 молния
	Crescent = id(12542784457), -- 4x4 полумесяцы-смазы
	BoltBeam = id(6192240017), -- BertoVFX «Random Lightning» (Beam)
	RingSpiky = id(8904012224), -- шипастое кольцо
	RingCrisp = id(1084952073), -- Roblox Particle Pack «Wave»
	Rays = id(1084975295), -- Roblox Particle Pack «Rays»
	Impact = id(12761854004), -- белый starburst
	ShatterFB = id(15514662196), -- 4x4 ледяной shatter
	IceShard = id(17088300017), -- ледяной осколок
	BlackShards = id(12130244331), -- тёмные осколки/брызги
}
M.TX = TX

local V = Vector3.new
local rgb = Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end

local FOLDER = "FxV5"
local NATIVE_GRIP_TIP = 0.8968
local function knifeScale(body)
	local tip, grip = body:FindFirstChild("Tip"), body:FindFirstChild("Grip")
	if tip and grip then return math.max(0.01, (tip.Position.Z - grip.Position.Z) / NATIVE_GRIP_TIP) end
	return body.Size.Z / 1.3838
end
local function blade(body, k)
	local tip = body:FindFirstChild("Tip")
	local zt = (tip and tip.Position.Z or body.Size.Z * 0.5) / k
	return zt, zt - 0.56, 0.56
end

-- o.ev = "pulse"|"accent" (Rate 0, Emit по таймлайну), o.n = {min,max}, o.delay; o.full = true → слой не создаётся в lite
local function mkEmitter(o, parent)
	local p = Instance.new("ParticleEmitter")
	p.Name = o.name or "P"
	p.Texture = o.tex
	if o.fb then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout["Grid" .. o.fb]
		p.FlipbookMode = o.fbLoop and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		if o.fbLoop then p.FlipbookFramerate = NR(o.fps or 20) end
	end
	p.Rate = o.ev and 0 or (o.rate or 0)
	p.Lifetime = type(o.life) == "table" and NR(o.life[1], o.life[2]) or NR(o.life or 0.4)
	p.Size = o.size or NS({ { 0, 0.1 }, { 1, 0 } })
	p.Transparency = o.tr or NS({ { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } })
	p.Color = o.col or ColorSequence.new(Color3.new(1, 1, 1))
	p.Speed = type(o.speed) == "table" and NR(o.speed[1], o.speed[2]) or NR(o.speed or 0)
	p.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
	p.Acceleration = o.acc or Vector3.zero
	p.Drag = o.drag or 0
	p.Rotation = NR(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360)
	p.RotSpeed = NR(o.rs and o.rs[1] or 0, o.rs and o.rs[2] or 0)
	p.LightEmission = o.le or 1
	p.LightInfluence = 0
	p.Brightness = o.br or 1
	p.ZOffset = o.z or 0
	p.LockedToPart = o.lock ~= false
	p.VelocityInheritance = 0
	p.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	if o.sq then p.Squash = o.sq end
	if o.shape then
		p.Shape = Enum.ParticleEmitterShape.Box
		p.ShapeStyle = o.shape == "volume" and Enum.ParticleEmitterShapeStyle.Volume or Enum.ParticleEmitterShapeStyle.Surface
		p.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end
	if o.ev then
		p:SetAttribute("Ev", o.ev)
		p:SetAttribute("N", o.n and o.n[1] or 1)
		p:SetAttribute("N2", o.n and (o.n[2] or o.n[1]) or 1)
		p:SetAttribute("Delay", o.delay or 0)
	end
	if o.full then p:SetAttribute("Full", true) end
	p.Parent = parent
	return p
end

local function volume(body, folder, zc, size, name)
	local v = Instance.new("Part")
	v.Name = name or "BladeVolume"
	v.Size = size
	v.Transparency = 1
	v.CanCollide, v.CanQuery, v.CanTouch, v.CastShadow, v.Massless = false, false, false, false, true
	v:SetAttribute("Zc", zc)
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = body, v
	w.Parent = v
	v.Parent = folder
	return v
end
local UP_Z = CFrame.Angles(math.rad(90), 0, 0) -- +Y аттача смотрит к острию → VelocityPerpendicular = кольцо вокруг клинка
local function att(body, folder, name, pos, rotZ)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = rotZ and (CFrame.new(pos) * UP_Z) or CFrame.new(pos)
	a.Parent = body
	local ref = Instance.new("ObjectValue"); ref.Name = "AttRef"; ref.Value = a; ref.Parent = folder
	return a
end
local function mkBeam(f, name, a0, a1, o)
	local b = Instance.new("Beam")
	b.Name = name
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = o.tex or TX.BoltBeam
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.Width0, b.Width1 = o.w0 or 0.2, o.w1 or o.w0 or 0.2
	b.FaceCamera = true
	b.LightEmission, b.LightInfluence, b.Brightness = o.le or 1, 0, o.br or 2
	b.Color = o.col
	b.Transparency = NS({ { 0, 1 }, { 1, 1 } })
	b.Segments = o.seg or 12
	b.ZOffset = o.z or 0.05
	b:SetAttribute("Ev", o.ev or "always")
	b:SetAttribute("Dur", o.dur or 0.2)
	b:SetAttribute("Delay", o.delay or 0)
	b:SetAttribute("Jit", o.jit or 0.12) -- изгиб молнии (нативные ед.)
	b:SetAttribute("Gap", o.gap or 0.15) -- шанс «погаснуть» на тик
	b:SetAttribute("Alpha", o.alpha or 0.1)
	if o.ring then b:SetAttribute("RingArc", true) end
	if o.full then b:SetAttribute("Full", true) end
	b.Parent = f
	return b
end
-- орбитальный аттач: позиция считается в run() по атрибутам (нативные единицы)
local function orbitAtt(body, f, name, o)
	local a = att(body, f, name, V(0, 0, o.z or 0))
	for k2, v in { R = o.r or 0.2, W = o.w or 3, Ph = o.ph or 0, Z = o.z or 0, ZA = o.za or 0, ZF = o.zf or 1,
		Ell = o.ell or 0.8, RA = o.ra or 0, RF = o.rf or 2, Dth = o.dth or 0 } do
		a:SetAttribute("O_" .. k2, v)
	end
	a:SetAttribute("Orbit", true)
	return a
end
-- кольцо из N дуг-молний, которое на каждом пульсе бежит от гарды к острию (Violet Storm)
local function ringOfBolts(body, f, n, z0, zt, r, col, dur)
	local a = {}
	for i = 1, n do
		a[i] = att(body, f, "FxV5_Ring" .. i, V(0, 0, z0))
		a[i]:SetAttribute("RingI", i); a[i]:SetAttribute("RingN", n)
	end
	f:SetAttribute("RingZ0", z0); f:SetAttribute("RingZ1", zt); f:SetAttribute("RingR", r); f:SetAttribute("RingTravel", dur)
	for i = 1, n do
		mkBeam(f, "RingArc" .. i, a[i], a[i % n + 1], { col = col, w0 = 0.075, ev = "pulse", dur = dur, jit = 0.05, gap = 0.12,
			alpha = 0.05, ring = true, br = 2.5, seg = 8, full = true })
	end
end
local function recolor(body, glow, gem)
	for n, c in { Glow = glow, Gem = gem } do
		local p = body:FindFirstChild(n)
		if p and c then
			if p:GetAttribute("FxV5Base") == nil then p:SetAttribute("FxV5Base", p.Color) end
			p.Color = c
		end
	end
end

---------------------------------------------------------------- 5 составных рецептов (нативный масштаб Kunai)
local R = {}

-- 1. VIOLET STORM — пламя + электричество (пример Daniil). Схема: белый-сиреневый → фиолет → индиго; молнии белый → лаванда.
R.VioletStorm = function(body, f, zt, z0)
	f:SetAttribute("Pulse", 1.6); f:SetAttribute("Accent", 3.6)
	local vol = volume(body, f, zt - 0.3, V(0.13, 0.05, 0.58))
	local flame = CS({ { 0, rgb(245, 215, 255) }, { 0.3, rgb(190, 100, 255) }, { 0.7, rgb(115, 45, 230) }, { 1, rgb(55, 15, 140) } })
	local bolt = CS({ { 0, rgb(255, 255, 255) }, { 0.5, rgb(215, 180, 255) }, { 1, rgb(140, 95, 255) } })
	-- БАЗА: языки пламени по клинку (за клинком, чтобы нож читался)
	mkEmitter({ name = "L1_Flame", tex = TX.FireAnime, fb = "4x4", rate = 24, life = { 0.36, 0.5 }, shape = "surface",
		size = NS({ { 0, 0.07, 0.02 }, { 0.3, 0.2, 0.04 }, { 1, 0.08 } }), tr = NS({ { 0, 0.25 }, { 0.55, 0.4 }, { 1, 1 } }),
		col = flame, speed = { 0.15, 0.3 }, acc = V(0, 1.2, 0), drag = 3, rot = { -25, 25 }, le = 0.45, br = 1.5, z = -0.1 }, vol)
	-- БАЗА-2: тяжёлый дым у рукояти (не светится)
	local hilt = volume(body, f, z0 - 0.22, V(0.12, 0.08, 0.36), "HiltVolume")
	mkEmitter({ name = "L5_HiltSmoke", tex = TX.Smoke, fb = "4x4", rate = 4, life = { 0.9, 1.2 }, shape = "volume",
		size = NS({ { 0, 0.12 }, { 1, 0.34 } }), tr = NS({ { 0, 0.5 }, { 0.3, 0.45 }, { 1, 1 } }),
		col = CS({ { 0, rgb(70, 30, 120) }, { 1, rgb(25, 10, 45) } }), speed = 0.05, acc = V(0, 0.35, 0), le = 0, z = -0.2, lock = false }, hilt)
	-- ДВИЖЕНИЕ+ПУЛЬС: кольцо из 6 дуг-молний бежит гарда → острие и сужается (0.55 с, каждые 1.6 с)
	ringOfBolts(body, f, 6, z0 - 0.02, zt - 0.03, 0.2, bolt, 0.55)
	-- ПУЛЬС: 2 Beam-разряда от гарды к острию (вспыхивают, когда кольцо доходит до острия)
	local tip = att(body, f, "FxV5_Tip", V(0, 0, zt))
	for i, sx in { 1, -1 } do
		local a0 = att(body, f, "FxV5_D" .. i, V(0.07 * sx, 0, z0 + 0.03))
		mkBeam(f, "L3_Discharge" .. i, a0, tip, { col = bolt, w0 = 0.2, w1 = 0.1, ev = "pulse", delay = 0.45 + i * 0.04, dur = 0.2, jit = 0.13, full = true })
	end
	mkEmitter({ name = "L3_TipCrackle", tex = TX.Bolt2, fb = "2x2", life = { 0.1, 0.15 }, size = NS({ { 0, 0.22 }, { 1, 0.3 } }),
		tr = NS({ { 0, 0 }, { 1, 0.5 } }), col = bolt, le = 1, z = 0.15, ev = "pulse", n = { 2, 3 }, delay = 0.5 }, tip)
	-- АКЦЕНТ (3.6 с): выброс искр из острия + шипастое шок-кольцо вокруг клинка + звезда-блик
	mkEmitter({ name = "L4_Burst", tex = TX.Spark, life = { 0.25, 0.4 }, size = NS({ { 0, 0.07 }, { 1, 0 } }), col = bolt,
		speed = { 1.4, 2.4 }, spread = 55, drag = 6, acc = V(0, -1, 0), orient = Enum.ParticleOrientation.VelocityParallel,
		sq = NS({ { 0, 1.6 }, { 1, 0.5 } }), le = 1, lock = false, ev = "accent", n = { 9, 12 } }, tip)
	local ringA = att(body, f, "FxV5_Shock", V(0, 0, zt - 0.12), true)
	mkEmitter({ name = "L4_ShockRing", tex = TX.RingSpiky, life = 0.32, size = NS({ { 0, 0.1 }, { 1, 0.55 } }),
		tr = NS({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), col = CS({ { 0, rgb(240, 220, 255) }, { 1, rgb(150, 80, 255) } }),
		speed = 0.001, rot = { 0, 360 }, orient = Enum.ParticleOrientation.VelocityPerpendicular, le = 1, ev = "accent", n = { 1 } }, ringA)
	mkEmitter({ name = "L4_Glint", tex = TX.Sparkle, life = 0.4, size = NS({ { 0, 0 }, { 0.15, 0.42 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 1, 0 } }), col = ColorSequence.new(rgb(250, 235, 255)), rot = { 0, 0 }, rs = { 120, 120 }, le = 1, z = 0.2,
		ev = "accent", n = { 1 } }, tip)
	recolor(body, rgb(200, 120, 255), rgb(255, 235, 255))
end

-- 2. GALE STAR — ветер-дуги + звёздные блики + шлейф. Схема: белый → мята → циан, акцент тёплый бело-золотой (звёзды).
R.GaleStar = function(body, f, zt, z0)
	f:SetAttribute("Pulse", 1.4); f:SetAttribute("Accent", 3.2)
	local vol = volume(body, f, zt - 0.3, V(0.14, 0.05, 0.6))
	local wind = CS({ { 0, rgb(255, 255, 255) }, { 0.4, rgb(160, 255, 230) }, { 1, rgb(40, 195, 255) } })
	local star = rgb(255, 244, 205)
	-- ДВИЖЕНИЕ: 2 ленты-дуги ветра кружат вокруг клинка в противофазе и ходят вдоль него
	local zc = (zt + z0) / 2
	for i = 1, 2 do
		local ph = (i - 1) * math.pi
		local a0 = orbitAtt(body, f, "FxV5_O" .. i .. "a", { r = 0.18, w = 7.5, ph = ph, z = zc, za = 0.18, zf = 1.7, ra = 0.04, rf = 2.3 })
		local a1 = orbitAtt(body, f, "FxV5_O" .. i .. "b", { r = 0.24, w = 7.5, ph = ph, z = zc, za = 0.18, zf = 1.7, ra = 0.04, rf = 2.3 })
		local t = Instance.new("Trail")
		t.Name = "L1_Arc" .. i
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.24
		t.MinLength = 0
		t.FaceCamera = false
		t.LightEmission, t.LightInfluence, t.Brightness = 1, 0, 1.6
		t.Color = wind
		t.Transparency = NS({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } })
		t.WidthScale = NS({ { 0, 1 }, { 1, 0 } })
		t.Parent = f
	end
	-- БАЗА: штрихи ветра с клинка + бирюзовое гало
	mkEmitter({ name = "L2_Gust", tex = TX.Streak, rate = 8, life = { 0.15, 0.25 }, shape = "surface",
		size = NS({ { 0, 0.05 }, { 1, 0 } }), tr = NS({ { 0, 0.2 }, { 1, 1 } }), col = wind, speed = { 0.8, 1.3 }, drag = 4,
		orient = Enum.ParticleOrientation.VelocityParallel, sq = NS({ { 0, 2 }, { 1, 1 } }), le = 1 }, vol)
	mkEmitter({ name = "L2_Halo", tex = TX.Glow, rate = 3, life = { 0.8, 1 }, shape = "volume",
		size = NS({ { 0, 0.5 }, { 1, 0.65 } }), tr = NS({ { 0, 1 }, { 0.3, 0.86 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(70, 220, 230)), le = 1, z = -0.35 }, vol)
	-- ПУЛЬС (1.4 с): 2 полумесяца-смаза прокручиваются вокруг клинка
	mkEmitter({ name = "L3_Crescent", tex = TX.Crescent, fb = "4x4", life = { 0.26, 0.32 }, shape = "volume",
		size = NS({ { 0, 0.32 }, { 1, 0.52 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), col = wind,
		rot = { 0, 360 }, rs = { 350, 550 }, le = 1, z = 0.1, ev = "pulse", n = { 2 }, full = true }, vol)
	-- АКЦЕНТ (3.2 с): звезда-блик на острие + анаморфная игла + звёздный дождь с клинка
	local tip = att(body, f, "FxV5_Tip", V(0, 0, zt))
	mkEmitter({ name = "L4_Star", tex = TX.Sparkle, life = 0.5, size = NS({ { 0, 0 }, { 0.15, 0.5 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 1, 0 } }), col = ColorSequence.new(star), rot = { 0, 0 }, rs = { 90, 90 }, le = 1, z = 0.2, ev = "accent", n = { 1 } }, tip)
	mkEmitter({ name = "L4_Flare", tex = TX.Line, life = 0.3, size = NS({ { 0, 0.2 }, { 0.2, 0.7 }, { 1, 0 } }),
		tr = NS({ { 0, 0.2 }, { 1, 1 } }), col = ColorSequence.new(rgb(200, 255, 245)), rot = { 0, 0 }, le = 1, z = 0.15, ev = "accent", n = { 1 } }, tip)
	mkEmitter({ name = "L4_StarRain", tex = TX.Sparkle, life = { 0.5, 0.8 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.15, 0.14 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 1, 0.1 } }),
		col = CS({ { 0, star }, { 1, rgb(160, 255, 235) } }), speed = { 0.3, 0.7 }, drag = 2, acc = V(0, -0.8, 0),
		rs = { -150, 150 }, le = 1, lock = false, ev = "accent", n = { 6, 8 }, delay = 0.08 }, vol)
	-- ШЛЕЙФ: звёздная пыль остаётся в мире (при движении ножа тянется следом)
	mkEmitter({ name = "L5_Dust", tex = TX.Sparkle, rate = 7, life = { 0.6, 0.9 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.2, 0.06 }, { 1, 0 } }), tr = NS({ { 0, 0.1 }, { 1, 0.4 } }),
		col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(120, 230, 255) } }), speed = { 0.03, 0.1 }, spread = 180, drag = 1,
		rs = { -60, 60 }, le = 1, lock = false }, vol)
	recolor(body, rgb(140, 255, 235), rgb(255, 245, 210))
end

-- 3. INK THUNDER — чернильный дым + электричество + брызги. Схема: тушь (чёрно-фиолет) + маджента/розово-белое ядро.
R.InkThunder = function(body, f, zt, z0)
	f:SetAttribute("Pulse", 1.2); f:SetAttribute("Accent", 3.8)
	local vol = volume(body, f, zt - 0.32, V(0.14, 0.05, 0.64))
	local zap = CS({ { 0, rgb(255, 225, 255) }, { 0.45, rgb(255, 70, 205) }, { 1, rgb(150, 25, 255) } })
	-- БАЗА: чернильный дым по клинку (LightEmission 0 — читается и на светлой карте)
	mkEmitter({ name = "L1_Ink", tex = TX.Smoke, fb = "4x4", rate = 16, life = { 0.45, 0.6 }, shape = "surface",
		size = NS({ { 0, 0.12, 0.03 }, { 0.4, 0.28 }, { 1, 0.36 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
		col = CS({ { 0, rgb(45, 12, 70) }, { 1, rgb(10, 0, 20) } }), speed = { 0.08, 0.18 }, acc = V(0, 0.45, 0), drag = 2, le = 0, z = -0.05 }, vol)
	-- ДВИЖЕНИЕ: молнии ползут по кромкам постоянно (форма меняется каждые 0.045 с, частые провалы)
	for i, sx in { 1, -1 } do
		local a0 = att(body, f, "FxV5_E" .. i .. "a", V(0.07 * sx, 0, z0 + 0.04))
		local a1 = att(body, f, "FxV5_E" .. i .. "b", V(0.012 * sx, 0, zt + 0.02))
		mkBeam(f, "L2_EdgeBolt" .. i, a0, a1, { col = zap, w0 = 0.16, w1 = 0.08, ev = "always", jit = 0.1, gap = 0.4, alpha = 0.15 })
	end
	-- ПУЛЬС (1.2 с): треск flipbook-молний по клинку + маджента-вспышка у гарды
	mkEmitter({ name = "L3_Crackle", tex = TX.Bolt2, fb = "2x2", life = { 0.1, 0.16 }, shape = "surface",
		size = NS({ { 0, 0.24 }, { 1, 0.32 } }), tr = NS({ { 0, 0 }, { 1, 0.6 } }), col = zap, le = 1, z = 0.1, ev = "pulse", n = { 2, 3 } }, vol)
	local gem = att(body, f, "FxV5_Gem", V(0, 0, z0 + 0.02))
	mkEmitter({ name = "L3_Flash", tex = TX.Glow, life = 0.22, size = NS({ { 0, 0.15 }, { 0.2, 0.42 }, { 1, 0.3 } }),
		tr = NS({ { 0, 0.3 }, { 1, 1 } }), col = ColorSequence.new(rgb(255, 80, 210)), le = 1, z = 0.05, ev = "pulse", n = { 1 }, full = true }, gem)
	-- АКЦЕНТ (3.8 с): чернильные брызги разлетаются + капли падают + маджента шип-кольцо + искры разлома
	mkEmitter({ name = "L4_Splash", tex = TX.Smoke, fb = "4x4", life = { 0.35, 0.5 }, shape = "surface",
		size = NS({ { 0, 0.1 }, { 0.3, 0.22 }, { 1, 0.1 } }), tr = NS({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		col = CS({ { 0, rgb(35, 8, 55) }, { 1, rgb(8, 0, 15) } }), speed = { 0.9, 1.5 }, drag = 5, acc = V(0, -1.2, 0),
		le = 0, lock = false, ev = "accent", n = { 6, 8 } }, vol)
	mkEmitter({ name = "L4_Drops", tex = TX.BlackShards, life = { 0.4, 0.6 }, shape = "surface",
		size = NS({ { 0, 0.07 }, { 1, 0.03 } }), col = ColorSequence.new(rgb(40, 0, 50)), speed = { 1, 1.8 }, drag = 2,
		acc = V(0, -3, 0), rs = { -200, 200 }, le = 0, lock = false, ev = "accent", n = { 6, 8 }, full = true }, vol)
	local ringA = att(body, f, "FxV5_Shock", V(0, 0, (zt + z0) / 2), true)
	mkEmitter({ name = "L4_Ring", tex = TX.RingSpiky, life = 0.3, size = NS({ { 0, 0.12 }, { 1, 0.6 } }),
		tr = NS({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), col = zap, speed = 0.001, orient = Enum.ParticleOrientation.VelocityPerpendicular,
		le = 1, ev = "accent", n = { 1 } }, ringA)
	mkEmitter({ name = "L4_Sparks", tex = TX.Spark, life = { 0.2, 0.3 }, shape = "surface", size = NS({ { 0, 0.08 }, { 1, 0 } }),
		col = zap, speed = { 0.8, 1.4 }, drag = 5, orient = Enum.ParticleOrientation.VelocityParallel, sq = NS({ { 0, 1.6 }, { 1, 0.6 } }),
		le = 1, lock = false, ev = "accent", n = { 6, 8 }, delay = 0.03 }, vol)
	-- БАЗА-2: маджента-гало за клинком (контровой свет для тёмного дыма)
	mkEmitter({ name = "L5_Rim", tex = TX.Glow, rate = 3.5, life = { 0.6, 0.8 }, shape = "volume",
		size = NS({ { 0, 0.55 }, { 1, 0.7 } }), tr = NS({ { 0, 1 }, { 0.3, 0.84 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(225, 40, 180)), le = 1, z = -0.4 }, vol)
	recolor(body, rgb(255, 50, 190), rgb(170, 30, 255))
end

-- 4. FROST CRYSTAL — кристаллы на орбите + морозный пар + вспышки. Схема: белый → лёд → циан → глубокий синий.
R.FrostCrystal = function(body, f, zt, z0)
	f:SetAttribute("Pulse", 1.5); f:SetAttribute("Accent", 3.5)
	local vol = volume(body, f, zt - 0.3, V(0.13, 0.05, 0.6))
	local ice = CS({ { 0, rgb(255, 255, 255) }, { 0.4, rgb(185, 240, 255) }, { 1, rgb(70, 160, 255) } })
	-- БАЗА: морозный пар стекает вниз (холодный воздух тяжелее), почти не светится
	mkEmitter({ name = "L1_Vapor", tex = TX.SmokeSoft, fb = "4x4", rate = 7, life = { 0.9, 1.2 }, shape = "surface",
		size = NS({ { 0, 0.1 }, { 1, 0.32 } }), tr = NS({ { 0, 0.55 }, { 0.3, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(225, 248, 255) }, { 1, rgb(140, 200, 255) } }), speed = { 0.03, 0.08 }, acc = V(0, -0.35, 0),
		drag = 1, le = 0.15, lock = false }, vol)
	mkEmitter({ name = "L1_Halo", tex = TX.Glow, rate = 3, life = { 0.8, 1 }, shape = "volume",
		size = NS({ { 0, 0.5 }, { 1, 0.62 } }), tr = NS({ { 0, 1 }, { 0.3, 0.85 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(90, 180, 255)), le = 1, z = -0.35 }, vol)
	-- ДВИЖЕНИЕ: 3 ледяных кристалла (Beam-спрайты) на наклонной орбите, качаются вдоль клинка
	local zc = (zt + z0) / 2
	for i = 1, 3 do
		local ph = (i - 1) * 2 * math.pi / 3
		local o = { r = 0.21, w = 2.6, ph = ph, z = zc, za = 0.12, zf = 1.3, ell = 0.7 }
		local a0 = orbitAtt(body, f, "FxV5_C" .. i .. "a", o)
		o.dth = 0.55 -- второй конец спрайта — чуть впереди по орбите
		local a1 = orbitAtt(body, f, "FxV5_C" .. i .. "b", o)
		mkBeam(f, "L2_Crystal" .. i, a0, a1, { tex = TX.IceShard, col = CS({ { 0, rgb(230, 250, 255) }, { 1, rgb(150, 215, 255) } }),
			w0 = 0.11, w1 = 0.11, ev = "solid", alpha = 0, le = 0.6, br = 1.4, seg = 1, z = 0.1 })
	end
	-- ПУЛЬС (1.5 с): морозное кольцо расходится вокруг клинка + 3 ледяных блика
	local ringA = att(body, f, "FxV5_Frost", V(0, 0, zc), true)
	mkEmitter({ name = "L3_FrostRing", tex = TX.RingCrisp, life = 0.4, size = NS({ { 0, 0.1 }, { 1, 0.5 } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } }), col = ice, speed = 0.001, orient = Enum.ParticleOrientation.VelocityPerpendicular,
		le = 1, ev = "pulse", n = { 1 }, full = true }, ringA)
	mkEmitter({ name = "L3_Glints", tex = TX.Sparkle, life = { 0.3, 0.45 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.2, 0.16 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 1, 0.1 } }), col = ice,
		rs = { -90, 90 }, le = 1, z = 0.12, ev = "pulse", n = { 3 }, delay = 0.08 }, vol)
	-- АКЦЕНТ (3.5 с): ледяной взрыв на острие — shatter + осколки с гравитацией + белая вспышка
	local tip = att(body, f, "FxV5_Tip", V(0, 0, zt))
	mkEmitter({ name = "L4_Flash", tex = TX.Glow, life = 0.18, size = NS({ { 0, 0.2 }, { 0.2, 0.45 }, { 1, 0.3 } }),
		tr = NS({ { 0, 0.1 }, { 1, 1 } }), col = ColorSequence.new(rgb(220, 245, 255)), le = 1, z = 0.1, ev = "accent", n = { 1 } }, tip)
	mkEmitter({ name = "L4_Shatter", tex = TX.ShatterFB, fb = "4x4", life = 0.4, size = NS({ { 0, 0.35 }, { 1, 0.55 } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), col = ice, le = 1, z = 0.15, ev = "accent", n = { 1 }, full = true }, tip)
	mkEmitter({ name = "L4_Shards", tex = TX.IceShard, life = { 0.4, 0.6 }, size = NS({ { 0, 0.1 }, { 1, 0.04 } }),
		col = ice, speed = { 1, 1.8 }, spread = 70, drag = 3, acc = V(0, -2.5, 0), rs = { -300, 300 }, le = 0.6, lock = false,
		ev = "accent", n = { 5, 7 }, delay = 0.02 }, tip)
	recolor(body, rgb(150, 220, 255), rgb(255, 255, 255))
end

-- 5. SOLAR CROWN — золотое пламя + кометы-спирали + венец + разряды. Схема: бело-золотой → золото → оранж → тёмно-красные угли.
R.SolarCrown = function(body, f, zt, z0)
	f:SetAttribute("Pulse", 1.3); f:SetAttribute("Accent", 3.4)
	local vol = volume(body, f, zt - 0.3, V(0.13, 0.05, 0.58))
	local gold = CS({ { 0, rgb(255, 250, 225) }, { 0.3, rgb(255, 205, 80) }, { 0.7, rgb(255, 125, 30) }, { 1, rgb(170, 40, 20) } })
	local zap = CS({ { 0, rgb(255, 255, 240) }, { 0.5, rgb(255, 215, 100) }, { 1, rgb(255, 140, 40) } })
	-- БАЗА: невысокие золотые языки + угли вверх
	mkEmitter({ name = "L1_Flame", tex = TX.FireAnime, fb = "4x4", rate = 16, life = { 0.3, 0.42 }, shape = "surface",
		size = NS({ { 0, 0.06, 0.02 }, { 0.3, 0.16, 0.03 }, { 1, 0.06 } }), tr = NS({ { 0, 0.25 }, { 0.55, 0.4 }, { 1, 1 } }),
		col = gold, speed = { 0.12, 0.25 }, acc = V(0, 1, 0), drag = 3, rot = { -25, 25 }, le = 0.5, br = 1.4, z = -0.1 }, vol)
	mkEmitter({ name = "L1_Embers", tex = TX.Embers, rate = 6, life = { 0.6, 0.9 }, shape = "volume",
		size = NS({ { 0, 0.05 }, { 1, 0 } }), col = gold, speed = { 0.1, 0.3 }, spread = 60, acc = V(0, 0.9, 0), drag = 1,
		rs = { -90, 90 }, le = 1, lock = false }, vol)
	-- ДВИЖЕНИЕ: 2 кометы по спирали — эмиттер на орбитальном аттаче оставляет в мире золотой хвост
	local zc = (zt + z0) / 2
	for i = 1, 2 do
		local a = orbitAtt(body, f, "FxV5_K" .. i, { r = 0.2, w = 5, ph = (i - 1) * math.pi, z = zc, za = 0.22, zf = 2.5, ell = 0.75 })
		mkEmitter({ name = "L2_Comet", tex = TX.Glow, rate = 22, life = 0.28, size = NS({ { 0, 0.09 }, { 1, 0 } }),
			tr = NS({ { 0, 0 }, { 1, 0.6 } }), col = gold, le = 1, lock = false }, a)
		mkEmitter({ name = "L2_CometHead", tex = TX.Sparkle, rate = 6, life = 0.18, size = NS({ { 0, 0.12 }, { 1, 0.05 } }),
			tr = NS({ { 0, 0 }, { 1, 0.4 } }), col = ColorSequence.new(rgb(255, 245, 210)), rs = { 200, 200 }, le = 1, z = 0.1 }, a)
	end
	-- ДВИЖЕНИЕ-2: солнечный венец (лучи) медленно вращается за острием
	local tip = att(body, f, "FxV5_Tip", V(0, 0, zt - 0.02))
	mkEmitter({ name = "L3_Crown", tex = TX.Rays, rate = 1.2, life = { 1.3, 1.5 }, size = NS({ { 0, 0.3 }, { 0.5, 0.42 }, { 1, 0.3 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.55 }, { 1, 1 } }), col = ColorSequence.new(rgb(255, 200, 90)), rs = { 25, 40 },
		le = 1, z = -0.3, full = true }, tip)
	-- ПУЛЬС (1.3 с): 2 золотых разряда гарда → острие
	for i, sx in { 1, -1 } do
		local a0 = att(body, f, "FxV5_D" .. i, V(0.07 * sx, 0, z0 + 0.03))
		mkBeam(f, "L4_Discharge" .. i, a0, tip, { col = zap, w0 = 0.17, w1 = 0.08, ev = "pulse", delay = i * 0.05, dur = 0.18, jit = 0.11, full = true })
	end
	-- АКЦЕНТ (3.4 с): белый starburst на острие + сноп искр + золотое шип-кольцо
	mkEmitter({ name = "L5_Impact", tex = TX.Impact, life = 0.25, size = NS({ { 0, 0.15 }, { 0.25, 0.5 }, { 1, 0.35 } }),
		tr = NS({ { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }), col = ColorSequence.new(rgb(255, 235, 170)), le = 1, z = 0.2, ev = "accent", n = { 1 } }, tip)
	mkEmitter({ name = "L5_Sparks", tex = TX.Spark, life = { 0.25, 0.4 }, size = NS({ { 0, 0.07 }, { 1, 0 } }), col = gold,
		speed = { 1.4, 2.4 }, spread = 60, drag = 6, acc = V(0, -1.5, 0), orient = Enum.ParticleOrientation.VelocityParallel,
		sq = NS({ { 0, 1.6 }, { 1, 0.5 } }), le = 1, lock = false, ev = "accent", n = { 10, 12 } }, tip)
	local ringA = att(body, f, "FxV5_Shock", V(0, 0, zt - 0.1), true)
	mkEmitter({ name = "L5_Ring", tex = TX.RingSpiky, life = 0.3, size = NS({ { 0, 0.1 }, { 1, 0.55 } }),
		tr = NS({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), col = gold, speed = 0.001, orient = Enum.ParticleOrientation.VelocityPerpendicular,
		le = 1, ev = "accent", n = { 1 }, full = true }, ringA)
	recolor(body, rgb(255, 200, 80), rgb(255, 250, 220))
end

---------------------------------------------------------------- API
function M.clear(knife)
	local body = knife:FindFirstChild("Body"); if not body then return end
	local f = body:FindFirstChild(FOLDER)
	if f then
		for _, r in f:GetChildren() do if r.Name == "AttRef" and r.Value then r.Value:Destroy() end end
		f:Destroy()
	end
	for _, n in { "Glow", "Gem" } do
		local p = body:FindFirstChild(n)
		if p and p:GetAttribute("FxV5Base") then p.Color = p:GetAttribute("FxV5Base"); p:SetAttribute("FxV5Base", nil) end
	end
end

function M.apply(knife, name, opts)
	opts = opts or {}
	local recipe = R[name]; assert(recipe, "KnifeFxV5: no variant " .. tostring(name))
	M.clear(knife)
	local body = knife:FindFirstChild("Body"); assert(body, "KnifeFxV5: no Body")
	local k = knifeScale(body)
	local f = Instance.new("Folder")
	f.Name = FOLDER
	f:SetAttribute("Variant", name)
	local zt, z0 = blade(body, k)
	f:SetAttribute("Zt", zt); f:SetAttribute("Z0", z0)
	recipe(body, f, zt, z0)
	if opts.lite then
		f:SetAttribute("Lite", true)
		for _, d in f:GetDescendants() do
			if d:GetAttribute("Full") then d:Destroy() end
		end
	end
	local function sc(seq) local kp = {} for _, p in seq.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end return NumberSequence.new(kp) end
	for _, d in f:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.Size = sc(d.Size)
			d.Speed = NumberRange.new(d.Speed.Min * k, d.Speed.Max * k)
			d.Acceleration *= k
			d.ZOffset *= k
			if opts.lite then
				d.Rate *= 0.5
				if d:GetAttribute("N") then d:SetAttribute("N", math.max(1, math.ceil(d:GetAttribute("N") * 0.5))); d:SetAttribute("N2", math.max(1, math.ceil(d:GetAttribute("N2") * 0.5))) end
			end
		elseif d:IsA("Beam") then
			d.Width0 *= k; d.Width1 *= k; d.ZOffset *= k
		elseif d:IsA("BasePart") then
			local zc = (d:GetAttribute("Zc") or 0) * k
			d.Size *= k
			d.CFrame = body.CFrame * CFrame.new(0, 0, zc)
			local w = d:FindFirstChildOfClass("Weld"); if w then w.C0 = CFrame.new(0, 0, zc) end
		elseif d:IsA("ObjectValue") and d.Value and d.Value:IsA("Attachment") then
			d.Value.Position *= k
		end
	end
	f:SetAttribute("FxScale", k)
	f.Parent = body
	return f
end

local function fxItems(knife)
	local body = knife:FindFirstChild("Body"); if not body then return nil end
	return body:FindFirstChild(FOLDER), body
end

function M.setVisible(knife, on)
	local f = fxItems(knife); if not f then return end
	f:SetAttribute("Hidden", not on)
	for _, d in f:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then d.Enabled = on end
	end
end

local acc = setmetatable({}, { __mode = "k" })
function M.editEmit(root, dt)
	for _, p in root:GetDescendants() do
		if p:IsA("ParticleEmitter") and p.Enabled and p.Rate > 0 then
			local a = (acc[p] or math.random()) + p.Rate * dt
			local n = math.floor(a)
			if n > 0 then p:Emit(n) end
			acc[p] = a - n
		end
	end
end

-- ТАЙМЛАЙН одного ножа: пульс / акцент / орбиты / кольцо молний / мерцание Beam
function M.run(knife)
	local f = fxItems(knife); if not f then return nil end
	local s = f:GetAttribute("FxScale") or 1
	local P, A = f:GetAttribute("Pulse") or 1.5, f:GetAttribute("Accent") or 3.5
	local orbit, ring, beams, evEm = {}, {}, {}, { pulse = {}, accent = {} }
	for _, r in f:GetChildren() do
		local a = r.Name == "AttRef" and r.Value
		if a and a:GetAttribute("Orbit") then table.insert(orbit, a) end
		if a and a:GetAttribute("RingI") then table.insert(ring, a) end
	end
	for _, d in f:GetDescendants() do
		if d:IsA("Beam") then table.insert(beams, d) end
		if d:IsA("ParticleEmitter") and d:GetAttribute("Ev") then table.insert(evEm[d:GetAttribute("Ev")], d) end
	end
	local rz0, rz1, rr, rtr = f:GetAttribute("RingZ0"), f:GetAttribute("RingZ1"), f:GetAttribute("RingR"), f:GetAttribute("RingTravel")
	local rng = Random.new()
	local t = 0
	local nextP, nextA = rng:NextNumber(0, P), rng:NextNumber(0.6, A) -- разные ножи не синхронны
	local lastStart = { pulse = -99, accent = -99 }
	local queue = {}
	local nextFlick = 0
	local function fire(ev)
		lastStart[ev] = t
		for _, e in evEm[ev] do
			table.insert(queue, { t + (e:GetAttribute("Delay") or 0), e })
		end
	end
	local function beamVis(b)
		local ev = b:GetAttribute("Ev")
		if ev == "always" or ev == "solid" then return 1 end
		local t0 = lastStart[ev] + (b:GetAttribute("Delay") or 0)
		local dur = b:GetAttribute("Dur") or 0.2
		local u = (t - t0) / dur
		if u < 0 or u > 1 then return 0 end
		return u < 0.7 and 1 or (1 - u) / 0.3
	end
	return RunService.Heartbeat:Connect(function(dt)
		if not f.Parent then return end
		dt = math.min(dt, 0.1)
		t += dt
		if f:GetAttribute("Hidden") then return end
		if t >= nextP then nextP = t + P * rng:NextNumber(0.9, 1.1); fire("pulse") end
		if t >= nextA then nextA = t + A * rng:NextNumber(0.85, 1.2); fire("accent") end
		for i = #queue, 1, -1 do
			local q = queue[i]
			if t >= q[1] then
				table.remove(queue, i)
				local e = q[2]
				if e.Parent and e.Enabled then e:Emit(rng:NextInteger(e:GetAttribute("N") or 1, e:GetAttribute("N2") or 1)) end
			end
		end
		-- орбиты (кристаллы, дуги ветра, кометы)
		for _, a in orbit do
			local th = t * a:GetAttribute("O_W") + a:GetAttribute("O_Ph") + a:GetAttribute("O_Dth")
			local r = a:GetAttribute("O_R") + a:GetAttribute("O_RA") * math.sin(t * a:GetAttribute("O_RF") + a:GetAttribute("O_Ph"))
			local z = a:GetAttribute("O_Z") + a:GetAttribute("O_ZA") * math.sin(t * a:GetAttribute("O_ZF") + a:GetAttribute("O_Ph"))
			a.Position = V(math.cos(th) * r, math.sin(th) * r * a:GetAttribute("O_Ell"), z) * s
		end
		-- кольцо молний: на пульсе бежит от гарды к острию, сужается, крутится
		if #ring > 0 then
			local u = math.clamp((t - lastStart.pulse) / rtr, 0, 1)
			local e = 1 - (1 - u) ^ 2
			local z = rz0 + (rz1 - rz0) * e
			local r = rr * (1 - 0.55 * e)
			for _, a in ring do
				local n = a:GetAttribute("RingN")
				local th = (a:GetAttribute("RingI") - 1) / n * 2 * math.pi + t * 6
				local pos = V(math.cos(th) * r, math.sin(th) * r, z) * s
				local tan = V(-math.sin(th), math.cos(th), 0)
				a.CFrame = CFrame.fromMatrix(pos, tan, V(0, 0, 1))
			end
		end
		-- мерцание/видимость Beam (молнии, разряды, дуги кольца, кристаллы)
		if t >= nextFlick then
			nextFlick = t + 0.045
			for _, b in beams do
				local vis = beamVis(b)
				if b:GetAttribute("Ev") == "solid" then
					if b.Transparency.Keypoints[1].Value ~= 0 then b.Transparency = NumberSequence.new(0) end
				elseif vis <= 0 or rng:NextNumber() < (b:GetAttribute("Gap") or 0.15) then
					b.Transparency = NumberSequence.new(1)
				else
					local j = (b:GetAttribute("Jit") or 0.12) * s
					if b:GetAttribute("RingArc") then
						local c = 0.3 * rr * s
						b.CurveSize0 = c + rng:NextNumber(-j, j); b.CurveSize1 = c + rng:NextNumber(-j, j)
					else
						b.CurveSize0 = rng:NextNumber(-j, j); b.CurveSize1 = rng:NextNumber(-j, j)
					end
					local al = 1 - (1 - (b:GetAttribute("Alpha") or 0.1)) * vis
					b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, al), NumberSequenceKeypoint.new(0.8, al),
						NumberSequenceKeypoint.new(1, math.min(1, al + 0.5)) })
				end
			end
		end
	end)
end

return M
