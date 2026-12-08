---------------------------------------------------------------- v6: ЭФФЕКТЫ ДЛЯ 8 ОДОБРЕННЫХ СКИНОВ (vfx-v6r, ревизия 2, 23.11, docs/reports/vfx_knife_v6.md)
-- Ревизия 2 (вердикт Daniil на v6: «слишком слабые»). Каждый рецепт поднят до уровня эталонов v5 (Grave/Galaxy/Whirlwind/Unicorn):
--  · у каждого ножа есть ГЕРОЙ-слой с крупной мягкой формой (языки пламени / туманность / гало 0.3–0.5), как SoulFire Grave,
--    NebulaFar Galaxy, Halo Unicorn; в v6 1-й ревизии самый крупный элемент был 0.07–0.15 и почти не читался на ярком ноже;
--  · аура по силуэту плотнее (alpha 0.5–0.55, size 0.16–0.18 — как Whirlwind), блики-звёзды крупнее (TW 0.1–0.14);
--  · ленты не прямые: Trail-спирали с 1.5–2.6 витками и скоростью 0.5–0.7 + ВОЛНОВЫЕ Beam (CurveSize и поворот оси
--    анимирует run(): лента изгибается S-волной и закручивается вокруг ножа); у Trail убран «прыжок» острие→навершие
--    (атрибут NoJump: на перескоке Trail на кадр выключается — раньше это и рисовало прямую линию через весь нож).
-- Те же правила: нож главный (всё позади модели, ZOffset < 0), без колец/дисков/шаров/вспышек, только непрерывная эмиссия
-- и дыхание; слои на клинке, гарде и рукояти; живых частиц ≤ ~60 (полный), LOD (lite) — без слоёв Full и Rate ×0.5.
-- Геометрия: зоны в studs ШАБЛОНА скина (Body-local), делятся на K0 = (Tip.Z − Grip.Z) шаблона / 0.8968 → нативные ед.
local function T(K0) return function(x) return x / K0 end end
local function zoneT(body, f, u, x, z, sx, sy, sz, name)
	local v = volume(body, f, u(z), V(u(sx), u(sy), u(sz)), name)
	if x ~= 0 then v:SetAttribute("Xc", u(x)) end
	return v
end
local DIR = { tip = CFrame.Angles(math.rad(90), 0, 0), back = CFrame.Angles(math.rad(-90), 0, 0) }
local function attT(body, f, u, name, x, z, dir) -- dir: nil | "tip" (+Y аттача → к острию) | "back" (→ к навершию)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = CFrame.new(u(x), 0, u(z)) * (dir and DIR[dir] or CFrame.identity)
	a.Parent = body
	local ref = Instance.new("ObjectValue"); ref.Name = "AttRef"; ref.Value = a; ref.Parent = f
	return a
end
-- лента-спираль вдоль ножа (Trail), zA/zB — концы в studs шаблона. NoJump: без прямой линии на перескоке острие→навершие.
local function ribbonT(body, f, u, name, zA, zB, o, col, width, life, trans)
	local z1, len = u(zA), u(zB - zA)
	local t = ribbon(body, f, name, { r = o.r or 0.11, w = o.w or 1, ph = o.ph or 0, z = z1, hz0 = z1, hlen = len, hspd = o.spd or 0.55,
		htw = 2 * math.pi * (o.turns or 1.8) / len, htaper = o.taper or 0.45 }, col, width or 0.05, life or 0.5, trans)
	t.Brightness = o.br or 1.6
	t:SetAttribute("NoJump", true)
	if o.full then t:SetAttribute("Full", true) end
	return t
end
-- волновая лента (Beam): мягкая полоса из Glow, run() качает CurveSize0/1 (бегущая S-волна) и крутит ось аттачей вокруг ножа
local function waveT(body, f, u, name, zA, zB, o)
	local a0 = attT(body, f, u, name .. "a", o.xA or 0, zA)
	local a1 = attT(body, f, u, name .. "b", o.xB or 0, zB)
	local b = Instance.new("Beam")
	b.Name = name
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = o.tex or TX.Glow
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.Width0, b.Width1 = u(o.w0 or 0.06), u(o.w1 or 0.03)
	b.FaceCamera = true
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, o.br or 1.6
	b.Color = o.col
	b.Transparency = o.tr or NS({ { 0, 1 }, { 0.12, o.a or 0.3 }, { 0.8, o.a or 0.3 }, { 1, 1 } })
	b.Segments = 24
	b.ZOffset = o.z or -0.15
	b:SetAttribute("Wave", u(o.amp or 0.14)) -- амплитуда изгиба (нативные ед.)
	b:SetAttribute("WaveF", o.f or 2.2) -- рад/с
	b:SetAttribute("WavePh", o.ph or 0)
	b:SetAttribute("WaveK", o.k or 2.2) -- сдвиг фазы между концами → бегущая S-волна, а не «качели»
	b:SetAttribute("WaveTw", o.tw or 0.9) -- скорость закрутки оси вокруг ножа, рад/с
	if o.full then b:SetAttribute("Full", true) end
	b.Parent = f
	return b
end
-- мерцание звезды/блика: два мягких пика размера за жизнь (мерцает, но не вспыхивает)
local function TW(s) return NS({ { 0, 0 }, { 0.2, s }, { 0.35, s * 0.45 }, { 0.55, s * 0.9 }, { 1, 0 } }) end
local VP = Enum.ParticleOrientation.VelocityParallel
-- языки пламени по поверхности (как L1_SoulFire Grave): герой-слой «огненных» ножей
local function tongues(vol, name, col, rate, size, o)
	o = o or {}
	return mkEmitter({ name = name, tex = TX.FireAnime, fb = "4x4", rate = rate, life = o.life or { 0.4, 0.55 }, shape = "surface",
		size = NS({ { 0, size * 0.3, size * 0.1 }, { 0.35, size, size * 0.2 }, { 1, size * 0.3 } }), tr = NS({ { 0, 0.3 }, { 0.5, 0.38 }, { 1, 1 } }),
		col = col, speed = { 0.06, 0.14 }, acc = V(0, o.up or 0.7, 0), drag = 3, rot = { -20, 20 }, le = o.le or 0.5, br = o.br or 1.4,
		z = o.z or -0.35, full = o.full }, vol)
end
-- мягкое гало вокруг клинка (как L1_Halo Unicorn): крупная прозрачная форма, дышит
local function halo(vol, name, col, size, alpha, rate)
	return mkEmitter({ name = name, tex = TX.Glow, rate = rate or 3, life = { 0.9, 1.1 }, shape = "volume",
		size = NS({ { 0, size }, { 1, size * 1.25 } }), tr = NS({ { 0, 1 }, { 0.3, alpha }, { 1, 1 } }), col = col, le = 1, z = -0.4 }, vol)
end
-- туманность (как L1_NebulaFar Galaxy): дымка с мягким цветом, светится
local function nebula(vol, name, col, size, alpha, rate, o)
	o = o or {}
	return mkEmitter({ name = name, tex = TX.SmokeSoft, fb = "4x4", rate = rate, life = o.life or { 1.5, 1.9 }, shape = "volume",
		size = NS({ { 0, size * 0.6 }, { 0.4, size }, { 1, size * 1.3 } }), tr = NS({ { 0, 1 }, { 0.3, alpha }, { 0.7, alpha + 0.1 }, { 1, 1 } }),
		col = col, speed = 0.02, acc = o.acc or Vector3.zero, rs = { -12, 12 }, le = o.le or 0.85, br = o.br or 1.2, z = o.z or -0.5,
		lock = false, full = o.full }, vol)
end
-- блик-звезда + игла (анаморфный блик): видимые «искры граней»
local function glints(vol, name, col, rate, size, o)
	o = o or {}
	mkEmitter({ name = name, tex = TX.Sparkle, rate = rate, life = o.life or { 0.8, 1 }, shape = o.shape or "surface", size = TW(size),
		tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = col, rs = { -30, 30 }, le = 1, br = o.br or 1.6, z = -0.03, full = o.full }, vol)
	if o.needle then
		mkEmitter({ name = name .. "Needle", tex = TX.Line, rate = o.needle, life = { 0.6, 0.8 }, shape = o.shape or "surface",
			size = TW(size * 2.4), tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = col, rot = { -15, 15 }, le = 1, br = 2, z = -0.02,
			full = o.needleFull }, vol)
	end
end

-- RIPPER (Tactical): «раскалённая пила». Схема: комплементарная — горячий оранжевый/янтарь (неон #FF6A10, #FFD040) ведущий,
-- холодная бирюза стекла шины — малый акцент; тёмный сине-серый выхлоп — тень. Ступени: белое ядро → янтарь → оранжевый → ржаво-красный.
-- Герой: языки жара по всей шине (как SoulFire Grave) + плотная жаркая аура.
R.Ripper = function(body, f)
	local u = T(0.950)
	local orange, amber = rgb(255, 106, 16), rgb(255, 208, 64)
	local heat = CS({ { 0, rgb(255, 245, 200) }, { 0.3, amber }, { 0.7, orange }, { 1, rgb(160, 40, 10) } })
	local bladeV = zoneT(body, f, u, -0.022, 0.24, 0.12, 0.04, 0.56, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.02, -0.42, 0.08, 0.05, 0.3, "HiltVolume")
	local whole = zoneT(body, f, u, -0.02, 0, 0.2, 0.05, 1.1, "KnifeVolume")
	-- ШИНА: языки жара (герой-слой), дышат как мотор
	breath(tongues(bladeV, "L1_HeatTongues", heat, 22, 0.15), 1.6, 0.3)
	-- ВЕСЬ НОЖ: жаркая аура по силуэту
	breath(aura(whole, "L2_HeatAura", CS({ { 0, amber }, { 1, orange } }), 10, 0.18, 0.5), 1.6, 0.3, 0.8)
	-- ЦЕПЬ: огоньки бегут по шине — вперёд по верхней ветке, назад по нижней
	for i, a in { attT(body, f, u, "FxV6_ChainUp", 0.03, -0.04, "tip"), attT(body, f, u, "FxV6_ChainDn", -0.07, 0.4, "back") } do
		mkEmitter({ name = "L3_ChainRun" .. i, tex = TX.Streak, rate = 10, life = { 0.3, 0.36 },
			size = NS({ { 0, 0 }, { 0.15, 0.06 }, { 0.85, 0.05 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.15, 0.05 }, { 0.85, 0.2 }, { 1, 1 } }),
			col = heat, speed = { u(1.25), u(1.35) }, orient = VP, le = 1, br = 2, z = -0.05, full = i == 2 }, a)
	end
	-- НОС ШИНЫ: направленный сноп искр (вперёд и вниз)
	mkEmitter({ name = "L4_NoseSparks", tex = TX.Spark, rate = 14, life = { 0.3, 0.45 }, size = NS({ { 0, 0.085 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 250, 220) }, { 0.4, amber }, { 1, orange } }),
		speed = { u(1.6), u(2.6) }, spread = 35, acc = V(0, -3, 0), drag = 2, orient = VP, le = 1, br = 2, z = -0.1, lock = false },
		attT(body, f, u, "FxV6_Nose", -0.02, 0.44, "tip"))
	-- ДВИЖЕНИЕ: жаркая волна вдоль шины + раскалённая спираль по всему ножу
	waveT(body, f, u, "L5_HeatWave", -0.1, 0.5, { xA = -0.02, xB = -0.02, w0 = 0.07, w1 = 0.035, amp = 0.1, f = 3, tw = 1.3, a = 0.3,
		col = CS({ { 0, orange }, { 0.5, amber }, { 1, rgb(255, 240, 200) } }) })
	ribbonT(body, f, u, "L5_SparkSpiral", -0.55, 0.5, { r = 0.11, spd = 0.6, turns = 1.6 },
		CS({ { 0, rgb(255, 120, 40) }, { 0.5, amber }, { 1, rgb(255, 250, 220) } }), 0.045, 0.45)
	-- ГАРДА-МОТОР: тёмный выхлоп (дым не светится)
	mkEmitter({ name = "L6_Exhaust", tex = TX.Smoke, fb = "4x4", rate = 2.5, life = { 1.1, 1.4 },
		size = NS({ { 0, 0.06 }, { 0.4, 0.17 }, { 1, 0.26 } }), tr = NS({ { 0, 1 }, { 0.25, 0.5 }, { 0.7, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(110, 95, 85) }, { 1, rgb(40, 60, 70) } }), speed = { 0.03, 0.06 }, spread = 30, acc = V(0, 0.25, 0),
		rs = { -15, 15 }, le = 0, z = -0.45, lock = false, full = true }, attT(body, f, u, "FxV6_Drive", -0.02, -0.12))
	-- РУКОЯТЬ: тлеющие угольки
	mkEmitter({ name = "L7_HiltEmbers", tex = TX.Embers, rate = 3, life = { 1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.09 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, amber }, { 1, orange } }), speed = { 0.02, 0.05 },
		acc = V(0, 0.18, 0), rs = { -40, 40 }, le = 1, z = -0.15, lock = false }, hiltV)
	-- СТЕКЛО ШИНЫ: бирюзовые блики (комплементарный акцент)
	glints(bladeV, "L8_GlassGlint", CS({ { 0, rgb(220, 255, 250) }, { 1, rgb(60, 200, 200) } }), 3, 0.11, { shape = "volume", full = true })
end

-- CHANDELIER (Royal Stiletto): «бал при свечах». Схема: тёплое пламя свечей (неон #FF7A12) + рубин/вино (#FF1A4E) против
-- холодного хрусталя клинка (лёд → фиолет). Герой: хрустальное гало клинка (как Halo Unicorn) + живые свечи крупнее.
M.CHANDELIER_FLAMES = { { -0.19, 0.042 }, { -0.11, 0.08 }, { 0.11, 0.08 }, { 0.19, 0.042 } } -- (x, z) огоньков свечей, studs шаблона (Body-local)
R.Chandelier = function(body, f)
	local u = T(1.132)
	local bladeV = zoneT(body, f, u, 0, 0.42, 0.08, 0.04, 0.58, "BladeVolume")
	local hiltV = zoneT(body, f, u, 0, -0.45, 0.07, 0.05, 0.5, "HiltVolume")
	local prismV = zoneT(body, f, u, 0, -0.16, 0.36, 0.04, 0.08, "PrismVolume")
	local crystal = CS({ { 0, rgb(210, 240, 255) }, { 0.5, rgb(175, 150, 255) }, { 1, rgb(135, 70, 235) } })
	local flame = CS({ { 0, rgb(255, 245, 210) }, { 0.35, rgb(255, 170, 60) }, { 0.75, rgb(255, 90, 30) }, { 1, rgb(200, 20, 70) } })
	for i, p in M.CHANDELIER_FLAMES do
		local a = attT(body, f, u, "FxV6_Candle" .. i, p[1], p[2])
		-- СВЕЧИ: живые язычки (крупнее, чем в 1-й ревизии), у каждой свой период мерцания
		breath(mkEmitter({ name = "L1_Candle" .. i, tex = TX.FireAnime, fb = "4x4", rate = 10, life = { 0.35, 0.45 },
			size = NS({ { 0, 0.04 }, { 0.35, 0.11 }, { 1, 0.03 } }), tr = NS({ { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } }), col = flame,
			speed = { 0.02, 0.05 }, acc = V(0, 0.7, 0), rot = { -10, 10 }, le = 0.8, br = 1.5, z = -0.15 }, a), 0.37 + i * 0.06, 0.3, i)
		-- СВЕЧИ: тонкая нить дыма
		mkEmitter({ name = "L2_Wick" .. i, tex = TX.Smoke, fb = "4x4", rate = 1.2, life = { 1.1, 1.4 },
			size = NS({ { 0, 0.025 }, { 0.5, 0.07 }, { 1, 0.12 } }), tr = NS({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
			col = CS({ { 0, rgb(160, 140, 170) }, { 1, rgb(90, 70, 120) } }), speed = 0.04, acc = V(0, 0.3, 0), rs = { -10, 10 },
			le = 0, z = -0.3, lock = false, full = i == 2 or i == 3 }, a)
	end
	-- КЛИНОК: хрустальное гало (герой) + плотная аура лёд → фиолет
	breath(halo(bladeV, "L3_CrystalHalo", crystal, 0.36, 0.8), 3, 0.3)
	breath(aura(bladeV, "L3_CrystalAura", crystal, 8, 0.16, 0.52), 3, 0.3, 1.5)
	-- КЛИНОК: хрусталь искрится — звёзды и иглы-блики
	glints(bladeV, "L4_Glint", CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(200, 230, 255) } }), 3, 0.13, { shape = "volume", life = { 1, 1.3 }, needle = 1.2, needleFull = true })
	glints(bladeV, "L4_GlintLilac", ColorSequence.new(rgb(205, 175, 255)), 2.5, 0.1, { shape = "volume", life = { 1, 1.3 }, full = true })
	-- ДВИЖЕНИЕ: золотая и винная спирали по ножу + хрустальная волна вдоль клинка
	ribbonT(body, f, u, "L5_GoldRibbon", -0.7, 0.71, { r = 0.1, spd = 0.55, turns = 1.6 },
		CS({ { 0, rgb(255, 240, 190) }, { 1, rgb(255, 180, 70) } }), 0.045, 0.5)
	ribbonT(body, f, u, "L5_WineRibbon", -0.7, 0.71, { r = 0.1, ph = math.pi, spd = 0.55, turns = 1.6, full = true },
		CS({ { 0, rgb(255, 120, 160) }, { 1, rgb(200, 20, 80) } }), 0.045, 0.5)
	waveT(body, f, u, "L5_CrystalWave", -0.12, 0.72, { w0 = 0.06, w1 = 0.02, amp = 0.09, f = 2, tw = 0.8, a = 0.35, col = crystal })
	-- ПОДВЕСКИ: капли света падают
	mkEmitter({ name = "L6_PrismDrops", tex = TX.Sparkle, rate = 3.5, life = { 0.8, 1 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.25, 0.07 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 200, 220) }, { 1, rgb(190, 220, 255) } }),
		acc = V(0, -0.5, 0), rs = { -60, 60 }, le = 1, br = 1.5, z = -0.1, lock = false }, prismV)
	-- РУКОЯТЬ: золотые пылинки + винная бархатная дымка
	mkEmitter({ name = "L7_GoldMotes", tex = TX.Specs, rate = 3, life = { 1.3, 1.7 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.14 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 235, 170) }, { 1, rgb(255, 180, 80) } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.12, 0), le = 1, z = -0.2, lock = false }, hiltV)
	mkEmitter({ name = "L7_Velvet", tex = TX.SmokeSoft, fb = "4x4", rate = 1.8, life = { 1.1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 1, 0.18 } }), tr = NS({ { 0, 1 }, { 0.35, 0.62 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 80, 120) }, { 1, rgb(120, 20, 60) } }), speed = 0.03, le = 0.4, z = -0.4, full = true }, hiltV)
end

-- RIFT (Fang): «разлом». Схема: расщеплённо-комплементарная — бирюза (неон #1EFFD2) ↔ фиолет (камень кольца #B04CFF),
-- тень — глубокий индиго «пустоты». Герой: туманность разлома вдоль клинка (как NebulaFar Galaxy) + всасывание в кольцо.
R.Rift = function(body, f)
	local u = T(1.113)
	local cyan, violet = rgb(30, 255, 210), rgb(176, 76, 255)
	local bladeV = zoneT(body, f, u, 0.01, 0.3, 0.1, 0.04, 0.62, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.01, -0.45, 0.07, 0.05, 0.42, "HiltVolume")
	local ringV = zoneT(body, f, u, 0, -0.1, 0.36, 0.1, 0.36, "RiftVolume")
	local whole = zoneT(body, f, u, 0, 0, 0.14, 0.05, 1.3, "KnifeVolume")
	-- КЛИНОК: туманность разлома (герой), дышит
	breath(nebula(bladeV, "L1_RiftNebula", CS({ { 0, rgb(120, 255, 230) }, { 0.45, rgb(130, 110, 255) }, { 1, rgb(90, 30, 170) } }), 0.3, 0.45, 4), 3.4, 0.3)
	-- ГАРДА: тьма и звёзды затягиваются в разлом (внутрь, не кольцо)
	mkEmitter({ name = "L2_VoidPull", tex = TX.Smoke, fb = "4x4", rate = 7, life = { 1, 1.2 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.1 }, { 0.5, 0.18 }, { 1, 0.04 } }), tr = NS({ { 0, 1 }, { 0.3, 0.4 }, { 0.8, 0.45 }, { 1, 1 } }),
		col = CS({ { 0, rgb(130, 70, 220) }, { 1, rgb(30, 15, 70) } }), speed = { 0.13, 0.17 }, rs = { -30, 30 }, le = 0.3, z = -0.4 }, ringV)
	mkEmitter({ name = "L2_VoidStars", tex = TX.Sparkle, rate = 5, life = { 0.8, 1 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.09 }, { 1, 0 } }), col = CS({ { 0, rgb(230, 255, 250) }, { 1, cyan } }), speed = { 0.16, 0.2 },
		rs = { -60, 60 }, le = 1, br = 1.6, z = -0.3 }, ringV)
	-- КЛИНОК: токи энергии к острию + мерцающие звёзды
	for i, x in { -0.03, 0.04 } do
		mkEmitter({ name = "L3_Current" .. i, tex = TX.Spark, rate = 8, life = { 0.34, 0.4 },
			size = NS({ { 0, 0 }, { 0.2, 0.06 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
			col = CS({ { 0, rgb(240, 255, 255) }, { 0.5, cyan }, { 1, violet } }), speed = { u(1.5), u(1.7) }, orient = VP,
			le = 1, br = 2, z = -0.05, full = i == 2 }, attT(body, f, u, "FxV6_Cur" .. i, x, 0.02, "tip"))
	end
	glints(bladeV, "L3_Stars", CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(190, 255, 245) } }), 3, 0.11, { shape = "volume", life = { 1.2, 1.6 } })
	-- ВЕСЬ НОЖ: аура бирюза → фиолет
	breath(aura(whole, "L4_Aura", CS({ { 0, cyan }, { 1, violet } }), 10, 0.17, 0.52), 2.6, 0.3)
	-- ДВИЖЕНИЕ: 2 спирали (бирюза, фиолет) + волна разлома вдоль клинка
	for i, c in { CS({ { 0, rgb(200, 255, 245) }, { 1, cyan } }), CS({ { 0, rgb(220, 180, 255) }, { 1, violet } }) } do
		ribbonT(body, f, u, "L5_Rift" .. i, -0.669, 0.669, { r = 0.11, ph = (i - 1) * math.pi, spd = 0.6, turns = 1.8, full = i == 2 }, c, 0.045, 0.5)
	end
	waveT(body, f, u, "L5_RiftWave", -0.05, 0.72, { w0 = 0.07, w1 = 0.025, amp = 0.11, f = 2.6, tw = 1.1, a = 0.3,
		col = CS({ { 0, violet }, { 0.5, rgb(120, 180, 255) }, { 1, cyan } }) })
	-- РУКОЯТЬ: пыль разлома
	mkEmitter({ name = "L6_Dust", tex = TX.Specs, rate = 3, life = { 1.3, 1.7 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.15 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, cyan }, { 1, violet } }),
		speed = { 0.01, 0.03 }, rs = { -10, 10 }, le = 1, z = -0.2, lock = false }, hiltV)
end

-- LEGION (Fang): «знамя легиона». Схема: аналоговая тёплая — багрянец (неон #FF2A3C) + золото (#FFC21E),
-- тень — бронза и тёплый пепел. Герой: боевое пламя по клинку + знамя-волна (Beam реально развевается).
R.Legion = function(body, f)
	local u = T(1.113)
	local crimson, gold = rgb(255, 42, 60), rgb(255, 194, 30)
	local bladeV = zoneT(body, f, u, -0.02, 0.33, 0.1, 0.04, 0.66, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.04, -0.45, 0.08, 0.05, 0.45, "HiltVolume")
	local shieldV = zoneT(body, f, u, -0.05, -0.09, 0.2, 0.06, 0.2, "ShieldVolume")
	local whole = zoneT(body, f, u, -0.03, 0, 0.14, 0.05, 1.32, "KnifeVolume")
	-- КЛИНОК: боевое пламя золото → багрянец (герой)
	breath(tongues(bladeV, "L1_WarFire", CS({ { 0, rgb(255, 245, 200) }, { 0.3, gold }, { 0.7, crimson }, { 1, rgb(110, 10, 30) } }), 22, 0.15), 2.2, 0.3)
	-- ВЕСЬ НОЖ: аура золото → багрянец
	breath(aura(whole, "L2_Aura", CS({ { 0, rgb(255, 220, 120) }, { 0.5, gold }, { 1, crimson } }), 10, 0.17, 0.52), 2.4, 0.3, 1)
	-- КЛИНОК: искры-угли поднимаются + блики стали к острию
	mkEmitter({ name = "L3_Embers", tex = TX.Embers, rate = 5, life = { 0.9, 1.2 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.09 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 230, 150) }, { 0.5, gold }, { 1, crimson } }),
		speed = { 0.02, 0.05 }, acc = V(0, 0.3, 0), rs = { -40, 40 }, le = 1, z = -0.15, lock = false }, bladeV)
	mkEmitter({ name = "L3_Sheen", tex = TX.Streak, rate = 3, life = { 0.38, 0.42 },
		size = NS({ { 0, 0 }, { 0.2, 0.065 }, { 0.8, 0.055 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.25 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 250, 230) }, { 1, gold } }), speed = { u(1.6), u(1.8) }, orient = VP, le = 1, br = 2, z = -0.05, full = true },
		attT(body, f, u, "FxV6_Sheen", -0.02, 0.02, "tip"))
	-- ДВИЖЕНИЕ: алое знамя развевается (широкая волна) + золотая нить спиралью
	waveT(body, f, u, "L4_Banner", -0.6, 0.72, { xA = -0.04, xB = -0.02, w0 = 0.11, w1 = 0.05, amp = 0.16, f = 2.4, k = 2.6, tw = 0.6, a = 0.25,
		br = 1.3, col = CS({ { 0, rgb(140, 10, 30) }, { 0.4, crimson }, { 1, rgb(255, 110, 90) } }) })
	ribbonT(body, f, u, "L4_GoldThread", -0.69, 0.691, { r = 0.1, spd = 0.55, turns = 1.5 },
		CS({ { 0, rgb(255, 240, 180) }, { 1, gold } }), 0.04, 0.5)
	-- ЩИТ-ГАРДА: золотые блики
	glints(shieldV, "L5_ShieldGlint", CS({ { 0, rgb(255, 250, 220) }, { 1, gold } }), 3, 0.12, { needle = 0.8, needleFull = true })
	-- РУКОЯТЬ: тёплый пепел (не светится) и золотая пыль
	mkEmitter({ name = "L6_Ash", tex = TX.Smoke, fb = "4x4", rate = 2, life = { 1.2, 1.5 }, shape = "volume",
		size = NS({ { 0, 0.06 }, { 0.5, 0.15 }, { 1, 0.22 } }), tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(150, 110, 90) }, { 1, rgb(70, 45, 40) } }), speed = 0.03, acc = V(0, 0.2, 0), rs = { -15, 15 }, le = 0, z = -0.45,
		lock = false, full = true }, hiltV)
	mkEmitter({ name = "L6_GoldDust", tex = TX.Specs, rate = 3, life = { 1.2, 1.6 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.14 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 240, 180) }, { 1, gold } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.1, 0), le = 1, z = -0.2, lock = false }, hiltV)
end

-- RAINBOW CRYSTAL (Twin Fang, 4 расцветки): «призма». Один рецепт, цвета — из неона расцветки (Glow, Gem) + светлая ступень.
-- Герой: призменное гало на каждом клинке (как Halo Unicorn) + ВИДИМЫЕ блики граней: звёзды TW 0.14 + иглы (анаморфный блик).
M.PRISM_PAL = {
	AmethystFrost = { glow = rgb(160, 96, 255), gem = rgb(138, 58, 255), light = rgb(190, 235, 255) }, -- аметист + морозный лёд
	RoseOpal = { glow = rgb(255, 58, 168), gem = rgb(42, 232, 192), light = rgb(255, 225, 240) },
	Aurora = { glow = rgb(42, 240, 208), gem = rgb(138, 64, 255), light = rgb(220, 255, 245) },
	BlackOpal = { glow = rgb(255, 74, 200), gem = rgb(34, 200, 255), light = rgb(235, 230, 255) },
}
local function prism(body, f, pal)
	local u = T(0.901)
	local W = rgb(255, 255, 255)
	-- центр Body ≠ центр ножа: сердце/рукоять z −0.074, верхний клинок 0.226…0.734, нижний −0.374…−0.734 (assemble 23.11)
	local blades = { zoneT(body, f, u, 0, 0.48, 0.09, 0.04, 0.5, "BladeVolume"), zoneT(body, f, u, 0, -0.555, 0.09, 0.04, 0.36, "BladeVolumeB") }
	local hiltV = zoneT(body, f, u, 0, -0.074, 0.08, 0.05, 0.36, "HiltVolume")
	local rainbow = CS({ { 0, pal.light }, { 0.5, pal.glow }, { 1, pal.gem } })
	for i, bv in blades do
		-- ОБА КЛИНКА: призменное гало (герой), клинки дышат в противофазе
		breath(halo(bv, "L1_PrismHalo" .. i, rainbow, i == 1 and 0.34 or 0.28, 0.8, 2.5), 2.8, 0.3, (i - 1) * math.pi)
		-- ОБА КЛИНКА: грани вспыхивают мягко — крупные звёзды + иглы-блики (видимые)
		glints(bv, "L2_FacetA" .. i, CS({ { 0, W }, { 1, pal.light } }), 3, 0.14, { needle = 1.5, needleFull = i == 2 })
		glints(bv, "L2_FacetB" .. i, CS({ { 0, pal.light }, { 1, pal.glow } }), 2.5, 0.1, { full = true })
		-- ОБА КЛИНКА: аура неон → камень
		breath(aura(bv, "L3_Aura" .. i, CS({ { 0, pal.glow }, { 1, pal.gem } }), 7, 0.16, 0.52), 2.8, 0.3, (i - 1) * math.pi + 1)
	end
	-- ДВИЖЕНИЕ: 2 призменные спирали от острия до острия + призменная волна
	ribbonT(body, f, u, "L4_PrismA", -0.734, 0.734, { r = 0.09, spd = 0.6, turns = 2.2, taper = 0.2 },
		CS({ { 0, pal.glow }, { 0.5, pal.light }, { 1, pal.gem } }), 0.04, 0.5)
	ribbonT(body, f, u, "L4_PrismB", -0.734, 0.734, { r = 0.09, ph = math.pi, spd = 0.6, turns = 2.2, taper = 0.2, full = true },
		CS({ { 0, pal.gem }, { 0.5, W }, { 1, pal.glow } }), 0.04, 0.5)
	waveT(body, f, u, "L4_PrismWave", -0.74, 0.74, { w0 = 0.05, w1 = 0.05, amp = 0.12, f = 2.2, tw = 1, a = 0.35,
		tr = NS({ { 0, 1 }, { 0.15, 0.35 }, { 0.4, 0.6 }, { 0.6, 0.6 }, { 0.85, 0.35 }, { 1, 1 } }), -- у сердца прозрачнее: нож главный
		col = CS({ { 0, pal.glow }, { 0.5, pal.light }, { 1, pal.gem } }) })
	-- ЦЕНТР: осколки кристалла отплывают от сердца (le 1: у IceShard тёмный фон)
	mkEmitter({ name = "L5_Shards", tex = TX.IceShard, rate = 3, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.25, 0.08 }, { 1, 0.05 } }),
		tr = SOFT, col = CS({ { 0, pal.light }, { 1, pal.glow } }), speed = { 0.05, 0.1 }, spread = 180, drag = 1, rs = { -40, 40 },
		le = 1, z = -0.1, lock = false }, attT(body, f, u, "FxV6_Heart", 0, -0.074))
	-- РУКОЯТЬ: призменная пыль
	mkEmitter({ name = "L6_Dust", tex = TX.Specs, rate = 3, life = { 1.3, 1.6 }, shape = "volume", size = NS({ { 0, 0 }, { 0.3, 0.13 }, { 1, 0 } }),
		tr = SOFT, col = CS({ { 0, W }, { 1, pal.gem } }), speed = { 0.01, 0.03 }, le = 1, z = -0.2, lock = false }, hiltV)
end
for n, pal in M.PRISM_PAL do R["Prism_" .. n] = function(body, f) prism(body, f, pal) end end

-- FROST DEMON (Dragon): «ледяной демон». Схема: ледяной голубой (неон #2ED8FF) ведущий, фиолетовый глаз демона (#C83CFF) —
-- акцент на рогах; белый иней — светлая ступень. Герой: светящийся холодный туман стекает с клинка + демонический огонь на рогах.
R.FrostDemon = function(body, f)
	local u = T(1.041)
	local ice, violet = rgb(46, 216, 255), rgb(200, 60, 255)
	local bladeV = zoneT(body, f, u, 0, 0.35, 0.12, 0.04, 0.6, "BladeVolume")
	local hornV = zoneT(body, f, u, 0, 0, 0.46, 0.05, 0.16, "HornVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.08, 0.05, 0.46, "HiltVolume")
	-- КЛИНОК: холодный туман стекает вниз (герой)
	breath(nebula(bladeV, "L1_ColdMist", CS({ { 0, rgb(240, 252, 255) }, { 0.5, rgb(160, 225, 255) }, { 1, ice } }), 0.28, 0.45, 4.5,
		{ acc = V(0, -0.25, 0), le = 0.65, life = { 1.4, 1.8 } }), 3, 0.25)
	-- РОГА: демонический фиолетовый огонь (холодное пламя) + аура
	breath(tongues(hornV, "L2_DemonFire", CS({ { 0, rgb(250, 225, 255) }, { 0.35, rgb(220, 120, 255) }, { 0.75, violet }, { 1, rgb(60, 10, 110) } }),
		14, 0.11, { life = { 0.35, 0.5 }, le = 0.6, up = 0.6 }), 2.8, 0.3, math.pi)
	breath(aura(hornV, "L2_DemonAura", CS({ { 0, rgb(230, 150, 255) }, { 1, violet } }), 6, 0.15, 0.52), 2.8, 0.35, math.pi)
	-- КЛИНОК: ледяные чешуйки (le 1: у IceShard тёмный фон) + блики инея + аура
	mkEmitter({ name = "L3_Flakes", tex = TX.IceShard, rate = 3.5, life = { 1, 1.3 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.2, 0.07 }, { 1, 0.045 } }), tr = SOFT, col = CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }),
		speed = { 0.02, 0.05 }, acc = V(0, -0.3, 0), rs = { -90, 90 }, le = 1, z = -0.1, lock = false }, bladeV)
	glints(bladeV, "L3_Frost", CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }), 4, 0.12, { life = { 0.6, 0.8 }, needle = 1, needleFull = true })
	breath(aura(bladeV, "L4_IceAura", CS({ { 0, rgb(200, 245, 255) }, { 1, ice } }), 8, 0.16, 0.52), 2.8, 0.3)
	-- ДВИЖЕНИЕ: 2 ледяные спирали + морозная волна вдоль клинка
	ribbonT(body, f, u, "L5_IceRibbon", -0.66, 0.658, { r = 0.12, spd = 0.55, turns = 1.6 },
		CS({ { 0, rgb(230, 250, 255) }, { 0.5, ice }, { 1, violet } }), 0.045, 0.5)
	ribbonT(body, f, u, "L5_IceRibbon2", -0.66, 0.658, { r = 0.12, ph = math.pi, spd = 0.55, turns = 1.6, full = true },
		CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }), 0.035, 0.45)
	waveT(body, f, u, "L5_FrostWave", 0.02, 0.7, { w0 = 0.07, w1 = 0.02, amp = 0.1, f = 1.8, tw = 0.7, a = 0.35,
		col = CS({ { 0, violet }, { 0.4, ice }, { 1, rgb(235, 250, 255) } }) })
	-- РУКОЯТЬ: иней
	mkEmitter({ name = "L6_HiltFrost", tex = TX.Specs, rate = 3, life = { 1.3, 1.6 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.13 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }),
		speed = { 0.01, 0.02 }, acc = V(0, -0.08, 0), le = 1, z = -0.2, lock = false, full = true }, hiltV)
end

-- SUGAR RUSH (Dragon): «сахарный взрыв». Схема: карамельно-розовый (неон #FF3FAE) ↔ мята (#2CFFC8), лимонный и кремовый —
-- светлая ступень. Мягкие округлые формы. Герой: сахарное гало клинка + облако сахарной ваты у леденца.
R.SugarRush = function(body, f)
	local u = T(1.041)
	local pink, mint, lemon = rgb(255, 63, 174), rgb(44, 255, 200), rgb(255, 235, 120)
	local bladeV = zoneT(body, f, u, 0, 0.39, 0.07, 0.04, 0.5, "BladeVolume")
	local lollyV = zoneT(body, f, u, 0, -0.022, 0.3, 0.06, 0.3, "LollyVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.07, 0.05, 0.42, "HiltVolume")
	local sweetV = zoneT(body, f, u, 0, 0.2, 0.2, 0.05, 0.9, "SweetVolume")
	-- КЛИНОК: сахарное гало розовый → сирень → мята (герой)
	breath(halo(bladeV, "L1_SugarHalo", CS({ { 0, rgb(255, 150, 215) }, { 0.5, rgb(210, 165, 255) }, { 1, rgb(150, 255, 220) } }), 0.34, 0.8), 2.4, 0.3)
	-- ЛЕДЕНЕЦ: облако сахарной ваты
	breath(mkEmitter({ name = "L2_CottonCandy", tex = TX.SmokeSoft, fb = "4x4", rate = 3.5, life = { 1.2, 1.5 }, shape = "surface",
		size = NS({ { 0, 0.1 }, { 1, 0.22 } }), tr = NS({ { 0, 1 }, { 0.35, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 190, 230) }, { 1, rgb(200, 170, 255) } }), speed = 0.03, le = 0.7, z = -0.45 }, lollyV), 2.4, 0.3, 1.2)
	-- КЛИНОК + ЛЕДЕНЕЦ: посыпка 3 цветов кружится и падает (капсулы, без лучей)
	for i, c in { pink, mint, lemon } do
		mkEmitter({ name = "L3_Sprinkle" .. i, tex = TX.Glow, rate = 3, life = { 1.2, 1.5 }, shape = "volume",
			size = NS({ { 0, 0 }, { 0.15, 0.045 }, { 0.85, 0.045 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 0.8, 0.15 }, { 1, 1 } }),
			col = ColorSequence.new(c), speed = { 0.01, 0.03 }, acc = V(0, -0.18, 0), rs = { -90, 90 }, le = 0.5, br = 1.3, z = -0.1,
			sq = NS({ { 0, 0.9 }, { 1, 0.9 } }), lock = false, full = i == 3 }, sweetV)
	end
	-- КЛИНОК: сахарные блёстки + аура
	glints(bladeV, "L4_Sugar", CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(255, 170, 220) } }), 4, 0.12, { life = { 0.6, 0.8 }, needle = 0.8, needleFull = true })
	breath(aura(bladeV, "L4_Aura", CS({ { 0, pink }, { 1, mint } }), 8, 0.16, 0.52), 2.4, 0.3, 1.5)
	-- ДВИЖЕНИЕ: 2 полоски карамели спиралью (как полосы леденца) + карамельная волна
	for i, c in { CS({ { 0, rgb(255, 200, 235) }, { 1, pink } }), CS({ { 0, rgb(200, 255, 240) }, { 1, mint } }) } do
		ribbonT(body, f, u, "L5_Candy" .. i, -0.635, 0.635, { r = 0.1, ph = (i - 1) * math.pi, spd = 0.7, turns = 2.6, full = i == 2 }, c, 0.045, 0.45)
	end
	waveT(body, f, u, "L5_CandyWave", -0.05, 0.68, { w0 = 0.06, w1 = 0.025, amp = 0.1, f = 2.6, tw = 1.2, a = 0.3,
		col = CS({ { 0, pink }, { 0.5, rgb(255, 230, 245) }, { 1, mint } }) })
	-- РУКОЯТЬ: мятный сахар
	mkEmitter({ name = "L6_MintSugar", tex = TX.Specs, rate = 3, life = { 1.2, 1.5 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.13 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(230, 255, 245) }, { 1, mint } }),
		speed = { 0.01, 0.03 }, le = 1, z = -0.2, lock = false }, hiltV)
end

-- BOO (Dragon): «привидение». Схема: лаванда (неон #A86CFF) + бирюзовые глаза (#3CF2FF), белый эктоплазменный — светлая
-- ступень. Мягкие волнистые формы. Герой: светящаяся эктоплазма + 2 волнистых призрачных хвоста (Beam-волны).
R.Boo = function(body, f)
	local u = T(1.0415)
	local lav, cyan = rgb(168, 108, 255), rgb(60, 242, 255)
	local bladeV = zoneT(body, f, u, 0, 0.36, 0.1, 0.04, 0.6, "BladeVolume")
	local headV = zoneT(body, f, u, 0, -0.02, 0.22, 0.06, 0.26, "HeadVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.07, 0.05, 0.44, "HiltVolume")
	local whole = zoneT(body, f, u, 0, 0, 0.18, 0.05, 1.3, "KnifeVolume")
	-- КЛИНОК: эктоплазма поднимается (герой)
	breath(nebula(bladeV, "L1_Ecto", CS({ { 0, rgb(245, 240, 255) }, { 0.5, rgb(200, 170, 255) }, { 1, lav } }), 0.28, 0.45, 4.5,
		{ acc = V(0, 0.2, 0), le = 0.75, life = { 1.3, 1.6 } }), 2.6, 0.3)
	-- ДВИЖЕНИЕ: 2 призрачных хвоста — волнистые ленты, сужаются к концу + тонкая спираль-дымка
	for i, c in { CS({ { 0, rgb(245, 235, 255) }, { 1, lav } }), CS({ { 0, rgb(220, 255, 255) }, { 1, cyan } }) } do
		waveT(body, f, u, "L2_Tail" .. i, -0.1, 0.75, { xA = 0, xB = (i == 1 and 0.04 or -0.04), w0 = 0.1, w1 = 0.015,
			amp = 0.15, f = 2.4 + i * 0.5, ph = i * 2, k = 2.6, tw = (i == 1 and 0.7 or -0.7), a = 0.3, col = c, full = i == 2 })
	end
	ribbonT(body, f, u, "L2_Wisp", -0.683, 0.683, { r = 0.12, spd = 0.5, turns = 1.6, taper = 0.6 },
		CS({ { 0, rgb(245, 235, 255) }, { 1, lav } }), 0.045, 0.55, NS({ { 0, 0.15 }, { 0.5, 0.45 }, { 1, 1 } }))
	-- ПО ВСЕМУ НОЖУ: блуждающие огоньки (мерцают) + пылинки
	glints(whole, "L3_Wisps", CS({ { 0, rgb(230, 255, 255) }, { 1, cyan } }), 4, 0.1, { shape = "volume", life = { 1.4, 1.8 } })
	mkEmitter({ name = "L3_Motes", tex = TX.Specs, rate = 3, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.15 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(220, 255, 255) }, { 1, cyan } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.05, 0), rs = { -10, 10 }, le = 1, z = -0.2, lock = false }, whole)
	-- ГОЛОВА-ГАРДА: лавандовое гало + аура
	breath(halo(headV, "L4_HeadHalo", CS({ { 0, rgb(230, 210, 255) }, { 1, lav } }), 0.3, 0.82, 2), 2.2, 0.35)
	breath(aura(headV, "L4_HeadAura", CS({ { 0, rgb(230, 210, 255) }, { 1, lav } }), 8, 0.17, 0.5), 2.2, 0.35, 1)
	-- КЛИНОК: бледные блики
	glints(bladeV, "L5_Glint", CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(210, 190, 255) } }), 3, 0.1, { life = { 0.6, 0.8 } })
	-- РУКОЯТЬ: фиолетовая дымка оседает
	mkEmitter({ name = "L6_HiltMist", tex = TX.SmokeSoft, fb = "4x4", rate = 2, life = { 1.1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 1, 0.18 } }), tr = NS({ { 0, 1 }, { 0.35, 0.62 }, { 1, 1 } }),
		col = CS({ { 0, rgb(190, 150, 255) }, { 1, rgb(90, 50, 160) } }), speed = 0.02, acc = V(0, -0.1, 0), le = 0.45, z = -0.4,
		lock = false, full = true }, hiltV)
end

