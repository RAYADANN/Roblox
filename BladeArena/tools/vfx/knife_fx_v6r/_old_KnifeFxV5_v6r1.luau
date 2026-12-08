-- KnifeFxV5 — СОСТАВНЫЕ эффекты под конкретные легендарные ножи (vfx-v5, 21.11). docs/reports/vfx_knife_v5.md
-- Отзыв Daniil на v4: «по одному эффекту на нож — неправильно, нужны составные: несколько слоёв, которые дополняют
-- друг друга по цветам». Правка 2: слои на рукояти, гарде и клинке; только непрерывная эмиссия, мягкие орбиты и
-- плавное «дыхание» яркости — без вспышек (механизм pulse/accent + M.trigger оставлен для событий игры, напр. убийства).
-- Только текстуры художников из Creator Store (VFX PACK Euphoric Games 112672322113504 + Roblox Particle Pack, те же id,
-- что в Snowboard FxPro). Своих картинок нет, загрузок нет, без Highlight/Neon-оболочек. В игру по умолчанию НЕ подключено.
-- API (клиент):
--   M.apply(knifeModel, name, opts?) -> folder   opts.lite = true: LOD для чужих/летящих ножей (без слоёв Full, частиц ×0.5)
--   M.clear(knifeModel)
--   M.setVisible(knifeModel, bool)
--   M.run(knifeModel) -> RBXScriptConnection    -- таймлайн: орбиты, кольца, пульсы, акценты, мерцание молний (Edit и Play)
--   M.trigger(knifeModel, "pulse"|"accent"|"both") -- внешний запуск слоя (напр. акцент на убийство)
--   M.editEmit(root, dt)                        -- только превью в Edit: ручной Emit по Rate
local RunService = game:GetService("RunService")
local M = {}
M.VERSION = 5
-- Эффекты ПОД КОНКРЕТНЫЙ легендарный нож (решение Daniil 21.11): каждый подчёркивает характер своего ножа.
M.VARIANTS = { "Grave", "Galaxy", "Whirlwind", "Unicorn" }
M.VARIANTS_V6 = { "Ripper", "Chandelier", "Rift", "Legion", "Prism_AmethystFrost", "Prism_RoseOpal", "Prism_Aurora",
	"Prism_BlackOpal", "FrostDemon", "SugarRush", "Boo" }
-- Привязка к скину: ключ модели KnifeModel.key(knifeId, skinId) = "Kunai@Grave" → вариант эффекта.
-- Перекрыть можно атрибутом KnifeFxV5 = "<вариант>" на модели скина (Assets.KnifeSkins.<нож>.<скин>).
M.SKIN_FX = {
	["Kunai@Grave"] = "Grave",
	["Kunai@Galaxy"] = "Galaxy",
	["Kunai@Whirlwind"] = "Whirlwind",
	["RoyalStiletto@Unicorn"] = "Unicorn",
}
M.ENABLED = true -- включено (Daniil одобрил ревизию 2, 21.11; привязка — KnifeFxBind, docs/reports/vfx_enable.md)
-- v6 (vfx-b2, 23.11, docs/reports/vfx_knife_v6.md): эффекты для 8 одобренных скинов. В ИГРЕ ВЫКЛЮЧЕНЫ до «да» Daniil:
-- V6_ENABLED = false → forSkin их не отдаёт (витрина KnifeFx_v6 вызывает apply напрямую и работает всегда).
-- Включить: V6_ENABLED = true (или атрибут KnifeFxV5 = "<вариант>" на модели скина — перекрывает флаг).
M.V6_ENABLED = false
M.SKIN_FX_V6 = {
	["Tactical@Ripper"] = "Ripper",
	["RoyalStiletto@Chandelier"] = "Chandelier",
	["Fang@Rift"] = "Rift",
	["Fang@Legion"] = "Legion",
	["TwinFang@AmethystFrost"] = "Prism_AmethystFrost", -- Rainbow Crystal: один рецепт «Призма», цвет по расцветке
	["TwinFang@RoseOpal"] = "Prism_RoseOpal",
	["TwinFang@Aurora"] = "Prism_Aurora",
	["TwinFang@BlackOpal"] = "Prism_BlackOpal",
	["Dragon@FrostDemon"] = "FrostDemon",
	["Dragon@SugarRush"] = "SugarRush",
	["Dragon@Boo"] = "Boo",
}
function M.forSkin(knifeId, skinId, model)
	local over = model and model:GetAttribute("KnifeFxV5")
	if over then return over end
	local key = tostring(knifeId) .. "@" .. tostring(skinId)
	return M.SKIN_FX[key] or (M.V6_ENABLED and M.SKIN_FX_V6[key] or nil)
end
-- Первый проход v5 (5 универсальных составных пресетов VioletStorm/GaleStar/InkThunder/FrostCrystal/SolarCrown) заменён
-- решением «эффект под конкретный нож»; его код — tools/vfx/knife_fx_v5/_old_KnifeFxV5_r1.luau.
M.INFO = {
	Grave = { Display = "Grave", Knife = "Kunai",
		Layers = "клинок: языки лайм→фиолет · весь нож: дымка зелёный↔фиолетовый + аура по силуэту · мелкие кресты и черепки по лезвию · 2 тонкие ленты-души" },
	Galaxy = { Display = "Galaxy", Knife = "Kunai",
		Layers = "3 плана глубины: дальняя туманность · розовая дымка у силуэта · мерцающие звёзды (клинок, рукоять) · космическая пыль · звёздная лента" },
	Whirlwind = { Display = "Whirlwind", Knife = "Kunai",
		Layers = "тонкие штрихи ветра вдоль всего ножа к острию · 2 текучие ленты · мятная аура по силуэту · алые и золотые лепестки в потоке · марево у рукояти" },
	Unicorn = { Display = "Unicorn", Knife = "RoyalStiletto",
		Layers = "рог: перламутр 4 цветов + гало + 2 радужные спирали (как в 1-й версии) · голова: тонкая дымка гривы + пыльца · рукоять: редкие искорки" },
	-- v6 (23.11)
	Ripper = { Display = "Ripper · «раскалённая пила»", Knife = "Tactical",
		Layers = "весь нож: жаркая аура · цепь: огоньки бегут по шине к носу и обратно · нос: сноп искр · мотор: тёмный выхлоп · рукоять: угольки · стекло шины: бирюзовые блики" },
	Chandelier = { Display = "Chandelier · «бал при свечах»", Knife = "RoyalStiletto",
		Layers = "свечи: живые язычки пламени + тонкие нити дыма · клинок: хрустальная аура лёд→фиолет + мерцание · подвески: капли света · рукоять: золотые пылинки + винная дымка" },
	Rift = { Display = "Rift · «разлом»", Knife = "Fang",
		Layers = "кольцо-гарда: тьма и звёзды затягиваются в разлом · клинок: токи энергии к острию · весь нож: аура бирюза→фиолет + 2 ленты · рукоять: пыль разлома" },
	Legion = { Display = "Legion · «знамя легиона»", Knife = "Fang",
		Layers = "весь нож: аура золото→багрянец · клинок: искры-угли + блики стали к острию · алое знамя и золотая лента вдоль ножа · щит: золотые блики · рукоять: пепел и золотая пыль" },
	Prism = { Display = "Rainbow Crystal · «призма»", Knife = "TwinFang",
		Layers = "оба клинка: грани вспыхивают мягким мерцанием + аура в цветах расцветки · 2 призменные ленты от острия до острия · центр: плавающие осколки кристалла · рукоять: призменная пыль" },
	FrostDemon = { Display = "Frost Demon · «ледяной демон»", Knife = "Dragon",
		Layers = "клинок: холодный туман стекает вниз + ледяные чешуйки + блики инея · рога: фиолетовая аура демона · весь нож: ледяная лента · рукоять: иней" },
	SugarRush = { Display = "Sugar Rush · «сахарный взрыв»", Knife = "Dragon",
		Layers = "клинок и леденец: посыпка 3 цветов кружится и падает + сахарные блёстки · леденец: сахарная вата · 2 ленты-полоски карамели · рукоять: мятный сахар" },
	Boo = { Display = "Boo · «привидение»", Knife = "Dragon",
		Layers = "клинок: эктоплазма поднимается + блики · 2 призрачных хвоста вдоль ножа · голова: лавандовая аура · по всему ножу: блуждающие огоньки · рукоять: оседающая дымка" },
}
for _, n in { "AmethystFrost", "RoseOpal", "Aurora", "BlackOpal" } do M.INFO["Prism_" .. n] = M.INFO.Prism end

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
	Twirl = id(14426232568), -- VFX PACK: вихрь/спираль (галактика, вихрь ветра)
	Skull = id(128423845243530), -- alsoaguy «death-skull» (game-icons.net, CC BY), белый силуэт, альфа (как в Snowboard)
	SkullBones = id(116729942), -- «череп и кости» (из модели Creator Store «skull particles», 14032357204) — в стиле гарды Grave
	Petal = id(243344623), -- pikatwo64 «Sakura Petal» (альфа) — лепестки в вихре Whirlwind (как в Snowboard)
	Specs = id(9997556038), -- VFX PACK: мелкие пылинки (космическая пыль Galaxy)
	Cross = id(15088735979), -- The_Statuesque «transparent cross (white)» (decal 15088736021), готический крест, альфа
}
M.TX = TX

local V = Vector3.new
local rgb = Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end

local FOLDER = "FxV5"
M.SIZE_MUL = 1.3 -- общий масштаб частиц (после проверки в Play: эффекты читались слишком мелко)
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
		p.ShapeInOut = o.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward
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
		mkBeam(f, "RingArc" .. i, a[i], a[i % n + 1], { col = col, w0 = 0.16, ev = "pulse", dur = dur, jit = 0.05, gap = 0.12,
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

local R = {}

---------------------------------------------------------------- ЭФФЕКТЫ ПОД КОНКРЕТНЫЙ НОЖ (решение Daniil 21.11, ревизия 2)
-- Нож всегда главный: частицы мелкие, позади модели (ZOffset < 0), прозрачнее у силуэта; «вау» — качеством, не количеством.
-- Запрещено: круглые формы (кольца, диски, круглые волны ветра) и шары-фонарики. Только непрерывная эмиссия, мягкие ленты,
-- аура по силуэту и плавное дыхание яркости (атрибут Breath, см. run()). Слои на клинке, гарде и рукояти.
-- Геометрия в нативных ед. Kunai: острие zt, корень клинка/гарда z0 = zt − 0.56, рукоять z0 … z0 − 0.62.
local HILT = 0.62
local function zones(body, f, zt, z0, bw, hw)
	local blade = volume(body, f, zt - 0.3, V(bw or 0.12, 0.04, 0.58))
	local hilt = volume(body, f, z0 - HILT / 2 - 0.02, V(hw or 0.08, 0.06, HILT), "HiltVolume")
	local whole = volume(body, f, (zt + z0 - HILT) / 2, V(0.16, 0.06, zt - z0 + HILT), "KnifeVolume")
	local guard = att(body, f, "FxV5_Guard", V(0, 0, z0 + 0.01))
	return blade, hilt, whole, guard
end
local function breath(e, period, amp, ph)
	e:SetAttribute("Breath", period); e:SetAttribute("BreathAmp", amp or 0.35); e:SetAttribute("BreathPh", ph or 0)
	e:SetAttribute("Br0", e.Brightness)
	return e
end
-- тонкая лента (Trail между двумя орбитальными аттачами): «текучая» линия вместо шара-фонарика
local function ribbon(body, f, name, o, col, width, life, trans)
	local a0 = orbitAtt(body, f, name .. "a", o)
	local o2 = table.clone(o); o2.r = o.r + width
	local a1 = orbitAtt(body, f, name .. "b", o2)
	for _, a in { a0, a1 } do
		if o.hz0 then
			a:SetAttribute("O_HZ0", o.hz0); a:SetAttribute("O_HLen", o.hlen); a:SetAttribute("O_HSpd", o.hspd)
			a:SetAttribute("O_HTw", o.htw); a:SetAttribute("O_HTaper", o.htaper or 0.5)
		end
	end
	local t = Instance.new("Trail")
	t.Name = name
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = life or 0.35
	t.MinLength = 0
	t.FaceCamera = false
	t.LightEmission, t.LightInfluence, t.Brightness = 1, 0, 1.2
	t.Color = col
	t.Transparency = trans or NS({ { 0, 0.12 }, { 0.5, 0.45 }, { 1, 1 } })
	t.WidthScale = NS({ { 0, 1 }, { 1, 0.15 } })
	t.Parent = f
	return t
end
-- аура по силуэту: мелкие мягкие частицы с поверхности, позади ножа, низкая альфа
local function aura(vol, name, col, rate, size, alpha, z)
	return mkEmitter({ name = name, tex = TX.Glow, rate = rate, life = { 0.6, 0.9 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.4, size }, { 1, size * 0.6 } }), tr = NS({ { 0, 1 }, { 0.35, alpha }, { 1, 1 } }),
		col = col, speed = { 0.02, 0.05 }, le = 1, z = z or -0.4 }, vol)
end
local SOFT = NS({ { 0, 1 }, { 0.3, 0.35 }, { 0.7, 0.5 }, { 1, 1 } })

-- GRAVE. Схема: расщеплённо-комплементарная — ядовитый зелёный (неон #58FF2A) ↔ фиолетовый (полоса клинка), смешаны по всему ножу;
-- аналоги бирюза/мята — ленты душ; тёплая «кость» — кресты и черепки. Ступени: айвори → лайм → зелёный/фиолет → тёмная бирюза/индиго.
R.Grave = function(body, f, zt, z0)
	local blade, hilt, whole, guard = zones(body, f, zt, z0, 0.18)
	local g2v = CS({ { 0, rgb(200, 255, 150) }, { 0.3, rgb(110, 240, 80) }, { 0.65, rgb(130, 80, 210) }, { 1, rgb(40, 20, 70) } })
	local v2g = CS({ { 0, rgb(185, 140, 255) }, { 0.35, rgb(120, 70, 200) }, { 0.7, rgb(70, 190, 110) }, { 1, rgb(15, 50, 45) } })
	-- КЛИНОК: невысокие языки — лайм → зелёный → фиолетовый хвост (позади ножа)
	breath(mkEmitter({ name = "L1_SoulFire", tex = TX.FireAnime, fb = "4x4", rate = 30, life = { 0.4, 0.55 }, shape = "surface",
		size = NS({ { 0, 0.05, 0.015 }, { 0.35, 0.16, 0.03 }, { 1, 0.05 } }), tr = NS({ { 0, 0.35 }, { 0.5, 0.4 }, { 1, 1 } }),
		col = g2v, speed = { 0.06, 0.14 }, acc = V(0, 0.7, 0), drag = 3, rot = { -20, 20 }, le = 0.45, br = 1.3, z = -0.35 }, blade), 2.4, 0.3)
	-- ВЕСЬ НОЖ: дымка, где зелёный и фиолетовый перемешаны (две эмиссии на одной области, градиенты навстречу) — без резкой границы
	mkEmitter({ name = "L2_MistGreen", tex = TX.Smoke, fb = "4x4", rate = 4, life = { 1.1, 1.5 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 0.4, 0.22 }, { 1, 0.32 } }), tr = NS({ { 0, 1 }, { 0.3, 0.45 }, { 0.7, 0.55 }, { 1, 1 } }),
		col = g2v, speed = 0.03, acc = V(0, 0.15, 0), le = 0.2, z = -0.45, lock = false }, whole)
	mkEmitter({ name = "L2_MistViolet", tex = TX.Smoke, fb = "4x4", rate = 4, life = { 1.1, 1.5 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 0.4, 0.22 }, { 1, 0.32 } }), tr = NS({ { 0, 1 }, { 0.3, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }),
		col = v2g, speed = 0.03, acc = V(0, 0.15, 0), le = 0.2, z = -0.45, lock = false }, whole)
	-- ВЕСЬ НОЖ: тонкая аура по силуэту (зелёная на клинке, фиолетовая на рукояти — зоны перекрываются через KnifeVolume)
	aura(whole, "L3_Aura", CS({ { 0, rgb(130, 255, 110) }, { 1, rgb(150, 100, 240) } }), 9, 0.16, 0.62)
	-- КЛИНОК: мелкие кресты-айвори рассыпаны по всей длине лезвия, мягко проявляются и тают (позади ножа)
	mkEmitter({ name = "L4_Crosses", tex = TX.Cross, rate = 2.6, life = { 1.3, 1.7 }, shape = "volume",
		size = NS({ { 0, 0.04 }, { 0.5, 0.075 }, { 1, 0.06 } }), tr = SOFT, col = CS({ { 0, rgb(255, 250, 230) }, { 1, rgb(210, 235, 200) } }),
		speed = { 0.03, 0.06 }, acc = V(0, 0.08, 0), rot = { -10, 10 }, rs = { -8, 8 }, le = 0.35, br = 1.2, z = -0.2, lock = false }, blade)
	-- КЛИНОК/ГАРДА: маленькие мягкие «череп и кости» (в стиле гарды), всплывают невысоко
	mkEmitter({ name = "L4_SkullWisps", tex = TX.SkullBones, rate = 1, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0.04 }, { 0.5, 0.07 }, { 1, 0.06 } }), tr = NS({ { 0, 1 }, { 0.3, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(240, 255, 225) }, { 1, rgb(200, 180, 255) } }), speed = { 0.03, 0.06 }, acc = V(0, 0.08, 0),
		rot = { -10, 10 }, le = 0.2, z = -0.3, lock = false, full = true }, blade)
	-- ДВИЖЕНИЕ: 2 тонкие ленты-души (бирюза и лайм) медленно обвивают нож от навершия к острию
	local z1, len = z0 - HILT, zt - (z0 - HILT)
	for i, c in { CS({ { 0, rgb(170, 255, 230) }, { 1, rgb(60, 200, 170) } }), CS({ { 0, rgb(210, 255, 160) }, { 1, rgb(150, 110, 230) } }) } do
		ribbon(body, f, "L5_Soul" .. i, { r = 0.13, w = 1.5, ph = (i - 1) * math.pi, z = z1, hz0 = z1, hlen = len, hspd = 0.35,
			htw = 2 * math.pi * 0.9 / len, htaper = 0.5 }, c, 0.045, 0.45)
	end
end

-- GALAXY (основа — бывший LOD: меньше, мягче). Глубина тремя планами: дальний — тусклая фиолетовая туманность позади;
-- средний — мягкая розово-фиолетовая дымка у силуэта; ближний — редкие мелкие звёзды с тонким мерцанием (двойной пик размера).
R.Galaxy = function(body, f, zt, z0)
	local blade, hilt, whole, guard = zones(body, f, zt, z0, 0.18)
	local pink, violet, cyan = rgb(255, 74, 216), rgb(140, 80, 255), rgb(120, 220, 255)
	-- ДАЛЬНИЙ ПЛАН: туманность позади всего ножа, медленная, очень мягкая
	breath(mkEmitter({ name = "L1_NebulaFar", tex = TX.SmokeSoft, fb = "4x4", rate = 4, life = { 2, 2.6 }, shape = "volume",
		size = NS({ { 0, 0.3 }, { 1, 0.46 } }), tr = NS({ { 0, 1 }, { 0.35, 0.42 }, { 0.65, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(110, 70, 235) }, { 0.5, rgb(170, 90, 255) }, { 1, rgb(240, 90, 220) } }), speed = 0.015, rs = { -8, 8 }, le = 0.9, br = 1.2, z = -0.6 }, whole), 4, 0.3)
	-- СРЕДНИЙ ПЛАН: розовая дымка у силуэта клинка (тоньше, ближе к модели)
	breath(mkEmitter({ name = "L2_NebulaNear", tex = TX.SmokeSoft, fb = "4x4", rate = 4, life = { 1.4, 1.8 }, shape = "surface",
		size = NS({ { 0, 0.12 }, { 1, 0.24 } }), tr = NS({ { 0, 1 }, { 0.35, 0.4 }, { 1, 1 } }),
		col = CS({ { 0, pink }, { 1, violet } }), speed = 0.02, le = 0.9, z = -0.35 }, blade), 3, 0.35, 1.2)
	-- БЛИЖНИЙ ПЛАН: звёзды с тонким мерцанием (размер дважды «вспыхивает» и гаснет за жизнь — мерцание, а не вспышка)
	local TW = function(s) return NS({ { 0, 0 }, { 0.2, s }, { 0.35, s * 0.45 }, { 0.55, s * 0.9 }, { 1, 0 } }) end
	for i, c in { rgb(255, 255, 255), rgb(255, 170, 235), cyan } do
		mkEmitter({ name = "L3_Star" .. i, tex = TX.Sparkle, rate = 3.5, life = { 1.2, 1.6 }, shape = "volume",
			size = TW(i == 1 and 0.11 or 0.08), tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = ColorSequence.new(c),
			speed = { 0.01, 0.03 }, rs = { -20, 20 }, le = 1, z = -0.05 }, i == 3 and hilt or blade)
	end
	-- КОСМИЧЕСКАЯ ПЫЛЬ: очень мелкие пылинки по всему ножу, медленно дрейфуют (тонкая фактура вместо крупных шаров)
	mkEmitter({ name = "L4_Dust", tex = TX.Specs, rate = 3, life = { 1.5, 2 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.14 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.3, 0.35 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 210, 245) }, { 1, cyan } }), speed = { 0.01, 0.03 }, rot = { 0, 360 }, rs = { -10, 10 }, le = 1, z = -0.2,
		lock = false }, whole)
	-- ДВИЖЕНИЕ: одна тонкая звёздная лента (розовый → голубой) медленно обвивает нож
	local z1, len = z0 - HILT, zt - (z0 - HILT)
	ribbon(body, f, "L5_StarRibbon", { r = 0.12, w = 1.2, ph = 0, z = z1, hz0 = z1, hlen = len, hspd = 0.3,
		htw = 2 * math.pi * 1.1 / len, htaper = 0.5 }, CS({ { 0, rgb(255, 230, 250) }, { 0.5, pink }, { 1, cyan } }), 0.04, 0.5)
end

-- WHIRLWIND: ветер без кругов — тонкие вытянутые штрихи текут вдоль ножа от навершия к острию, 2 текучие ленты,
-- мятная аура по силуэту; алые и золотые лепестки уносит потоком. Схема: холодный ветер (белый → мята → бирюза → лазурь)
-- против тёплого акцента (алый лак, золото сюрикена и шарфа).
R.Whirlwind = function(body, f, zt, z0)
	local blade, hilt, whole = zones(body, f, zt, z0)
	local wind = CS({ { 0, rgb(255, 255, 255) }, { 0.35, rgb(170, 255, 230) }, { 0.7, rgb(70, 215, 235) }, { 1, rgb(40, 140, 255) } })
	local z1, len = z0 - HILT, zt - (z0 - HILT)
	-- ПОТОК: тонкие длинные штрихи текут от навершия к острию; 4 струи вокруг оси (смещены от силуэта, чтобы нож читался)
	local base = att(body, f, "FxV5_Flow0", V(0, 0, z1 + 0.02), true)
	for i = 1, 4 do
		local th = (i - 0.5) * math.pi / 2
		local jet = att(body, f, "FxV5_Jet" .. i, V(math.cos(th) * 0.09, math.sin(th) * 0.07, z1 + 0.04), true)
		mkEmitter({ name = "L1_Streaks", tex = TX.Streak, rate = 3.5, life = { 0.45, 0.6 },
			size = NS({ { 0, 0 }, { 0.15, 0.08 }, { 0.8, 0.06 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.15, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }),
			col = wind, speed = { 1.9, 2.5 }, spread = 3, orient = Enum.ParticleOrientation.VelocityParallel,
			le = 1, br = 1.4, z = -0.15, full = i > 2 }, jet)
	end
	-- ЛЕНТЫ: 2 текучие ленты вдоль ножа (почти прямые, лёгкий изгиб — поток, а не кольцо)
	for i = 1, 2 do
		ribbon(body, f, "L2_Stream" .. i, { r = 0.11, w = 0.8, ph = (i - 1) * math.pi, z = z1, hz0 = z1, hlen = len, hspd = 0.9,
			htw = 2 * math.pi * 0.55 / len, htaper = 0.35 }, wind, 0.04, 0.3, NS({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } }))
	end
	-- АУРА: мятная по силуэту всего ножа (позади модели)
	breath(aura(whole, "L3_Aura", CS({ { 0, rgb(190, 255, 240) }, { 1, rgb(70, 200, 240) } }), 10, 0.18, 0.5), 2.2, 0.35)
	-- ЛЕПЕСТКИ: алые и золотые уносит потоком к острию, кружатся
	for i, warm in { CS({ { 0, rgb(255, 120, 110) }, { 1, rgb(215, 35, 60) } }), CS({ { 0, rgb(255, 225, 140) }, { 1, rgb(240, 170, 60) } }) } do
		mkEmitter({ name = "L4_Petal" .. i, tex = TX.Petal, rate = i == 1 and 3 or 2, life = { 1, 1.3 },
			size = NS({ { 0, 0 }, { 0.2, 0.1 }, { 1, 0.07 } }), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), col = warm,
			speed = { 0.6, 0.9 }, spread = 40, drag = 1, rot = { 0, 360 }, rs = { -260, 260 }, le = 0.4, z = 0.05,
			lock = false, full = i == 2 }, base)
	end
	-- РУКОЯТЬ: лёгкое мятное марево (ветер «рождается» у навершия)
	mkEmitter({ name = "L5_HiltAir", tex = TX.SmokeSoft, fb = "4x4", rate = 2, life = { 1, 1.3 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 1, 0.16 } }), tr = NS({ { 0, 1 }, { 0.35, 0.72 }, { 1, 1 } }),
		col = CS({ { 0, rgb(200, 255, 240) }, { 1, rgb(90, 200, 230) } }), speed = 0.04, le = 0.5, z = -0.4 }, hilt)
end

-- UNICORN: размеры и плотность — как в первой версии v5 (её похвалил Daniil): SizeMul 1.0 вместо 1.3; рукоять и гарда — тоньше.
R.Unicorn = function(body, f, zt, z0)
	f:SetAttribute("SizeMul", 1)
	local blade, hilt, whole, guard = zones(body, f, zt, z0, 0.11)
	local rainbow = CS({ { 0, rgb(255, 150, 215) }, { 0.3, rgb(205, 160, 255) }, { 0.6, rgb(140, 210, 255) }, { 1, rgb(150, 255, 215) } })
	-- РОГ: перламутровые блёстки 4 цветов (как в первой версии)
	for i, c in { rgb(255, 160, 220), rgb(205, 165, 255), rgb(150, 215, 255), rgb(160, 255, 220) } do
		mkEmitter({ name = "L1_Pearl" .. i, tex = TX.Sparkle, rate = 3, life = { 0.4, 0.6 }, shape = "surface",
			size = NS({ { 0, 0 }, { 0.2, 0.1 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 1, 0.1 } }), col = ColorSequence.new(c),
			rs = { -120, 120 }, le = 1, z = 0.05 }, blade)
	end
	-- РОГ: мягкое перламутровое гало (первая версия), дышит
	breath(mkEmitter({ name = "L1_Halo", tex = TX.Glow, rate = 3, life = { 0.9, 1.1 }, shape = "volume",
		size = NS({ { 0, 0.45 }, { 1, 0.58 } }), tr = NS({ { 0, 1 }, { 0.3, 0.84 }, { 1, 1 } }), col = rainbow, le = 1, z = -0.35 }, blade), 2.6, 0.3)
	-- ДВИЖЕНИЕ: 2 радужные спирали по виткам рога (первая версия)
	for i = 1, 2 do
		local a = orbitAtt(body, f, "FxV5_H" .. i, { r = 0.1, w = 0, ph = (i - 1) * math.pi, z = z0 })
		a:SetAttribute("O_HZ0", z0 + 0.02); a:SetAttribute("O_HLen", zt - z0 - 0.04); a:SetAttribute("O_HSpd", 0.8)
		a:SetAttribute("O_HTw", 2 * math.pi * 2.5 / (zt - z0))
		mkEmitter({ name = "L2_Helix", tex = TX.Glow, rate = 26, life = 0.45, size = NS({ { 0, 0.07 }, { 1, 0 } }),
			tr = NS({ { 0, 0.05 }, { 1, 0.6 } }), col = rainbow, le = 1, lock = false }, a)
		mkEmitter({ name = "L2_HelixHead", tex = TX.Sparkle, rate = 7, life = 0.14, size = NS({ { 0, 0.1 }, { 1, 0.06 } }),
			col = ColorSequence.new(rgb(255, 255, 255)), rs = { 150, 150 }, le = 1, z = 0.1, full = true }, a)
	end
	-- ГОЛОВА-ГАРДА (тонко): лёгкая радужная дымка гривы + редкая золотая пыльца
	mkEmitter({ name = "L3_ManeMist", tex = TX.SmokeSoft, fb = "4x4", rate = 2, life = { 1, 1.3 }, size = NS({ { 0, 0.08 }, { 1, 0.16 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }), col = rainbow, speed = { 0.04, 0.08 }, spread = 60, acc = V(0, 0.08, 0),
		rot = { 0, 360 }, rs = { -20, 20 }, le = 0.7, z = -0.35, lock = false }, guard)
	mkEmitter({ name = "L3_Pollen", tex = TX.Sparkle, rate = 2, life = { 0.9, 1.2 }, size = NS({ { 0, 0 }, { 0.3, 0.05 }, { 1, 0 } }),
		col = CS({ { 0, rgb(255, 245, 200) }, { 1, rgb(255, 205, 120) } }), speed = { 0.08, 0.15 }, spread = 120, drag = 1.5,
		acc = V(0, -0.2, 0), rs = { -90, 90 }, le = 1, z = -0.1, lock = false }, guard)
	-- РУКОЯТЬ (тонко): редкие сиреневые и золотые искорки в обмотке
	for i, c in { rgb(190, 150, 255), rgb(255, 215, 130) } do
		mkEmitter({ name = "L4_HiltGlitter" .. i, tex = TX.Sparkle, rate = 1.5, life = { 0.5, 0.8 }, shape = "surface",
			size = NS({ { 0, 0 }, { 0.4, 0.055 }, { 1, 0 } }), col = ColorSequence.new(c), rs = { -90, 90 }, le = 1, z = -0.05 }, hilt)
	end
end

---------------------------------------------------------------- v6: ЭФФЕКТЫ ДЛЯ 8 ОДОБРЕННЫХ СКИНОВ (vfx-b2, 23.11, docs/reports/vfx_knife_v6.md)
-- Те же правила, что в ревизии 2: слои на клинке, гарде и рукояти; только непрерывная эмиссия и мягкое дыхание;
-- никаких колец/дисков/шаров; частицы позади модели (ZOffset < 0), мелкие, по всей длине; бюджет ≤ ~60 живых частиц.
-- Геометрия ножей разная, поэтому зоны заданы в studs ШАБЛОНА скина (Assets.KnifeSkins.<нож>.<скин>, Body-local) и делятся
-- на K0 = (Tip.Z − Grip.Z) шаблона / 0.8968 → нативные ед.; apply() умножает на масштаб реального ножа (витрина ×3, вьюмодель).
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
-- лента вдоль всего ножа (спираль от навершия к острию), z0/z1 — концы ножа в studs шаблона
local function ribbonT(body, f, u, name, zA, zB, o, col, width, life, trans)
	local z1, len = u(zA), u(zB - zA)
	return ribbon(body, f, name, { r = o.r or 0.11, w = o.w or 1, ph = o.ph or 0, z = z1, hz0 = z1, hlen = len, hspd = o.spd or 0.35,
		htw = 2 * math.pi * (o.turns or 1) / len, htaper = o.taper or 0.5 }, col, width or 0.04, life or 0.45, trans)
end
-- мерцание звезды/блика: два мягких пика размера за жизнь (мерцает, но не вспыхивает)
local function TW(s) return NS({ { 0, 0 }, { 0.2, s }, { 0.35, s * 0.45 }, { 0.55, s * 0.9 }, { 1, 0 } }) end
local VP = Enum.ParticleOrientation.VelocityParallel

-- RIPPER (Tactical): «раскалённая пила». Схема: комплементарная — горячий оранжевый/янтарь (неон #FF6A10, #FFD040) ведущий,
-- холодная бирюза стекла шины — малый акцент; тёмный сине-серый выхлоп — тень. Ступени: белое ядро → янтарь → оранжевый → ржаво-красный.
R.Ripper = function(body, f)
	local u = T(0.950)
	local orange, amber = rgb(255, 106, 16), rgb(255, 208, 64)
	local heat = CS({ { 0, rgb(255, 245, 200) }, { 0.3, amber }, { 0.7, orange }, { 1, rgb(160, 40, 10) } })
	local bladeV = zoneT(body, f, u, -0.022, 0.24, 0.12, 0.04, 0.56, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.02, -0.42, 0.08, 0.05, 0.3, "HiltVolume")
	local whole = zoneT(body, f, u, -0.02, 0, 0.2, 0.05, 1.1, "KnifeVolume")
	-- ВЕСЬ НОЖ: жаркая аура по силуэту, дышит как работающий мотор
	breath(aura(whole, "L1_HeatAura", CS({ { 0, amber }, { 1, orange } }), 9, 0.15, 0.62), 1.6, 0.3)
	-- ЦЕПЬ: огоньки бегут по шине — вперёд по верхней ветке, назад по нижней (движение цепи)
	for i, a in { attT(body, f, u, "FxV6_ChainUp", 0.03, -0.04, "tip"), attT(body, f, u, "FxV6_ChainDn", -0.07, 0.4, "back") } do
		mkEmitter({ name = "L2_ChainRun" .. i, tex = TX.Streak, rate = 7, life = { 0.3, 0.36 },
			size = NS({ { 0, 0 }, { 0.15, 0.035 }, { 0.85, 0.03 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.15, 0.15 }, { 0.85, 0.3 }, { 1, 1 } }),
			col = heat, speed = { u(1.25), u(1.35) }, orient = VP, le = 1, br = 1.5, z = -0.05, full = i == 2 }, a)
	end
	-- НОС ШИНЫ: непрерывный сноп мелких искр слетает с цепи вперёд и падает (направленный, не во все стороны)
	mkEmitter({ name = "L3_NoseSparks", tex = TX.Spark, rate = 12, life = { 0.22, 0.32 }, size = NS({ { 0, 0.05 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 250, 220) }, { 0.4, amber }, { 1, orange } }),
		speed = { u(1.6), u(2.4) }, spread = 40, acc = V(0, -3, 0), drag = 2, orient = VP, le = 1, br = 1.6, z = -0.1, lock = false },
		attT(body, f, u, "FxV6_Nose", -0.02, 0.44, "tip"))
	-- ГАРДА-МОТОР: тонкий тёмный выхлоп (дым не светится)
	mkEmitter({ name = "L4_Exhaust", tex = TX.Smoke, fb = "4x4", rate = 2.5, life = { 1.1, 1.4 },
		size = NS({ { 0, 0.05 }, { 0.4, 0.14 }, { 1, 0.22 } }), tr = NS({ { 0, 1 }, { 0.25, 0.55 }, { 0.7, 0.7 }, { 1, 1 } }),
		col = CS({ { 0, rgb(110, 95, 85) }, { 1, rgb(40, 60, 70) } }), speed = { 0.03, 0.06 }, spread = 30, acc = V(0, 0.25, 0),
		rs = { -15, 15 }, le = 0, z = -0.4, lock = false }, attT(body, f, u, "FxV6_Drive", -0.02, -0.12))
	-- РУКОЯТЬ: тлеющие угольки поднимаются
	mkEmitter({ name = "L5_HiltEmbers", tex = TX.Embers, rate = 2.5, life = { 1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.06 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, amber }, { 1, orange } }), speed = { 0.02, 0.05 },
		acc = V(0, 0.18, 0), rs = { -40, 40 }, le = 1, z = -0.15, lock = false }, hiltV)
	-- СТЕКЛО ШИНЫ: холодные бирюзовые блики (комплементарный акцент)
	mkEmitter({ name = "L6_GlassGlint", tex = TX.Sparkle, rate = 3, life = { 0.5, 0.7 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.4, 0.07 }, { 1, 0 } }), tr = NS({ { 0, 0.2 }, { 1, 0.5 } }),
		col = CS({ { 0, rgb(220, 255, 250) }, { 1, rgb(60, 200, 200) } }), rs = { -60, 60 }, le = 1, z = -0.02, full = true }, bladeV)
end

-- CHANDELIER (Royal Stiletto): «бал при свечах». Схема: тёплое пламя свечей (неон #FF7A12) + рубин/вино (#FF1A4E) против
-- холодного хрусталя клинка (лёд → фиолет). Ступени: кремово-белое ядро → оранжевый → рубин; лёд → сирень → фиолет.
M.CHANDELIER_FLAMES = { { -0.19, 0.042 }, { -0.11, 0.08 }, { 0.11, 0.08 }, { 0.19, 0.042 } } -- (x, z) огоньков свечей, studs шаблона (Body-local). assemble 23.11: было z 0.09/0.12 — язычки висели на ~0.05 дальше огня, к острию
R.Chandelier = function(body, f)
	local u = T(1.132)
	local bladeV = zoneT(body, f, u, 0, 0.42, 0.08, 0.04, 0.58, "BladeVolume")
	local hiltV = zoneT(body, f, u, 0, -0.45, 0.07, 0.05, 0.5, "HiltVolume")
	local prismV = zoneT(body, f, u, 0, -0.16, 0.36, 0.04, 0.08, "PrismVolume")
	local flame = CS({ { 0, rgb(255, 245, 210) }, { 0.35, rgb(255, 170, 60) }, { 0.75, rgb(255, 90, 30) }, { 1, rgb(200, 20, 70) } })
	for i, p in M.CHANDELIER_FLAMES do
		local a = attT(body, f, u, "FxV6_Candle" .. i, p[1], p[2])
		-- СВЕЧИ: живые язычки пламени за огнём модели, мягкое мерцание (у каждой свечи свой период)
		breath(mkEmitter({ name = "L1_Candle" .. i, tex = TX.FireAnime, fb = "4x4", rate = 7, life = { 0.3, 0.4 },
			size = NS({ { 0, 0.03 }, { 0.35, 0.07 }, { 1, 0.02 } }), tr = NS({ { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } }), col = flame,
			speed = { 0.02, 0.05 }, acc = V(0, 0.6, 0), rot = { -10, 10 }, le = 0.8, br = 1.3, z = -0.15 }, a), 0.37 + i * 0.06, 0.3, i)
		-- СВЕЧИ: тонкая нить дыма над пламенем
		mkEmitter({ name = "L2_Wick" .. i, tex = TX.Smoke, fb = "4x4", rate = 1.2, life = { 1.1, 1.4 },
			size = NS({ { 0, 0.02 }, { 0.5, 0.06 }, { 1, 0.1 } }), tr = NS({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			col = CS({ { 0, rgb(160, 140, 170) }, { 1, rgb(90, 70, 120) } }), speed = 0.04, acc = V(0, 0.3, 0), rs = { -10, 10 },
			le = 0, z = -0.3, lock = false, full = i == 2 or i == 3 }, a)
	end
	-- КЛИНОК: хрустальная аура лёд → фиолет, дышит
	breath(aura(bladeV, "L3_CrystalAura", CS({ { 0, rgb(200, 235, 255) }, { 0.5, rgb(170, 150, 255) }, { 1, rgb(130, 70, 230) } }), 8, 0.12, 0.62), 3, 0.3)
	-- КЛИНОК: мерцание хрусталя по всей длине (белый и сиреневый)
	for i, c in { rgb(240, 250, 255), rgb(200, 170, 255) } do
		mkEmitter({ name = "L4_Glint" .. i, tex = TX.Sparkle, rate = 2.5, life = { 1, 1.3 }, shape = "volume", size = TW(i == 1 and 0.08 or 0.06),
			tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = ColorSequence.new(c), rs = { -20, 20 }, le = 1, z = -0.05 }, bladeV)
	end
	-- ПОДВЕСКИ: капли света медленно падают с хрустальных подвесок
	mkEmitter({ name = "L5_PrismDrops", tex = TX.Sparkle, rate = 3, life = { 0.8, 1 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.25, 0.045 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 200, 220) }, { 1, rgb(190, 220, 255) } }),
		acc = V(0, -0.5, 0), rs = { -60, 60 }, le = 1, z = -0.1, lock = false }, prismV)
	-- РУКОЯТЬ: золотые пылинки поднимаются + винно-красная бархатная дымка
	mkEmitter({ name = "L6_GoldMotes", tex = TX.Specs, rate = 2.5, life = { 1.3, 1.7 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 235, 170) }, { 1, rgb(255, 180, 80) } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.12, 0), le = 1, z = -0.2, lock = false }, hiltV)
	mkEmitter({ name = "L6_Velvet", tex = TX.SmokeSoft, fb = "4x4", rate = 1.6, life = { 1.1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0.06 }, { 1, 0.14 } }), tr = NS({ { 0, 1 }, { 0.35, 0.72 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 80, 120) }, { 1, rgb(120, 20, 60) } }), speed = 0.03, le = 0.3, z = -0.4, full = true }, hiltV)
end

-- RIFT (Fang): «разлом». Схема: расщеплённо-комплементарная — бирюза (неон #1EFFD2) ↔ фиолет (камень кольца #B04CFF),
-- тень — глубокий индиго «пустоты». Ступени: белое ядро → бирюза → фиолет → индиго.
R.Rift = function(body, f)
	local u = T(1.113)
	local cyan, violet = rgb(30, 255, 210), rgb(176, 76, 255)
	local bladeV = zoneT(body, f, u, 0.01, 0.3, 0.1, 0.04, 0.62, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.01, -0.45, 0.07, 0.05, 0.42, "HiltVolume")
	local ringV = zoneT(body, f, u, 0, -0.1, 0.36, 0.1, 0.36, "RiftVolume")
	local whole = zoneT(body, f, u, 0, 0, 0.14, 0.05, 1.3, "KnifeVolume")
	-- ГАРДА: тьма затягивается в разлом (частицы летят ВНУТРЬ к центру кольца) — не кольцо, а всасывание
	mkEmitter({ name = "L1_VoidPull", tex = TX.Smoke, fb = "4x4", rate = 5, life = { 1, 1.2 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.06 }, { 0.5, 0.12 }, { 1, 0.03 } }), tr = NS({ { 0, 1 }, { 0.3, 0.45 }, { 0.8, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(120, 60, 200) }, { 1, rgb(30, 15, 70) } }), speed = { 0.13, 0.17 }, rs = { -30, 30 }, le = 0.25, z = -0.4 }, ringV)
	mkEmitter({ name = "L1_VoidStars", tex = TX.Sparkle, rate = 3, life = { 0.8, 1 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.05 }, { 1, 0 } }), col = CS({ { 0, rgb(230, 255, 250) }, { 1, cyan } }), speed = { 0.16, 0.2 },
		rs = { -60, 60 }, le = 1, z = -0.3, full = true }, ringV)
	-- КЛИНОК: токи энергии бегут от гарды к острию
	for i, x in { -0.03, 0.04 } do
		mkEmitter({ name = "L2_Current" .. i, tex = TX.Spark, rate = 5, life = { 0.34, 0.4 },
			size = NS({ { 0, 0 }, { 0.2, 0.035 }, { 1, 0 } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }),
			col = CS({ { 0, rgb(240, 255, 255) }, { 0.5, cyan }, { 1, violet } }), speed = { u(1.5), u(1.7) }, orient = VP,
			le = 1, br = 1.5, z = -0.05, full = i == 2 }, attT(body, f, u, "FxV6_Cur" .. i, x, 0.02, "tip"))
	end
	-- ВЕСЬ НОЖ: аура бирюза → фиолет, дышит
	breath(aura(whole, "L3_Aura", CS({ { 0, cyan }, { 1, violet } }), 9, 0.14, 0.62), 2.6, 0.3)
	-- ДВИЖЕНИЕ: 2 ленты (бирюза, фиолет) обвивают нож от крюка-навершия к острию
	for i, c in { CS({ { 0, rgb(200, 255, 245) }, { 1, cyan } }), CS({ { 0, rgb(220, 180, 255) }, { 1, violet } }) } do
		ribbonT(body, f, u, "L4_Rift" .. i, -0.669, 0.669, { r = 0.11, ph = (i - 1) * math.pi, spd = 0.35, turns = 1 }, c, 0.04, 0.45)
	end
	-- РУКОЯТЬ: пыль разлома
	mkEmitter({ name = "L5_Dust", tex = TX.Specs, rate = 2.5, life = { 1.3, 1.7 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.12 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, cyan }, { 1, violet } }),
		speed = { 0.01, 0.03 }, rs = { -10, 10 }, le = 1, z = -0.2, lock = false }, hiltV)
end

-- LEGION (Fang): «знамя легиона». Схема: аналоговая тёплая — багрянец (неон #FF2A3C) + золото (#FFC21E),
-- тень — бронза и тёплый пепел. Ступени: белое золото → золото → багрянец → тёмное вино.
R.Legion = function(body, f)
	local u = T(1.113)
	local crimson, gold = rgb(255, 42, 60), rgb(255, 194, 30)
	local bladeV = zoneT(body, f, u, -0.02, 0.33, 0.1, 0.04, 0.66, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.04, -0.45, 0.08, 0.05, 0.45, "HiltVolume")
	local shieldV = zoneT(body, f, u, -0.05, -0.09, 0.2, 0.06, 0.2, "ShieldVolume")
	local whole = zoneT(body, f, u, -0.03, 0, 0.14, 0.05, 1.32, "KnifeVolume")
	-- ВЕСЬ НОЖ: аура золото → багрянец, дышит
	breath(aura(whole, "L1_Aura", CS({ { 0, rgb(255, 220, 120) }, { 0.5, gold }, { 1, crimson } }), 9, 0.14, 0.62), 2.4, 0.3)
	-- КЛИНОК: искры-угли поднимаются по всей длине
	mkEmitter({ name = "L2_Embers", tex = TX.Embers, rate = 3.5, life = { 0.9, 1.2 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.06 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 230, 150) }, { 0.5, gold }, { 1, crimson } }),
		speed = { 0.02, 0.05 }, acc = V(0, 0.3, 0), rs = { -40, 40 }, le = 1, z = -0.15, lock = false }, bladeV)
	-- КЛИНОК: блики стали бегут от щита к острию
	mkEmitter({ name = "L3_Sheen", tex = TX.Streak, rate = 2.5, life = { 0.38, 0.42 },
		size = NS({ { 0, 0 }, { 0.2, 0.04 }, { 0.8, 0.035 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.35 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 250, 230) }, { 1, gold } }), speed = { u(1.6), u(1.8) }, orient = VP, le = 1, br = 1.4, z = -0.05 },
		attT(body, f, u, "FxV6_Sheen", -0.02, 0.02, "tip"))
	-- ДВИЖЕНИЕ: алое знамя (широкая лента) и тонкая золотая лента вдоль ножа
	ribbonT(body, f, u, "L4_Banner", -0.69, 0.691, { r = 0.12, spd = 0.25, turns = 0.7, taper = 0.6 },
		CS({ { 0, rgb(255, 90, 90) }, { 0.5, crimson }, { 1, rgb(140, 10, 30) } }), 0.065, 0.6, NS({ { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }))
	ribbonT(body, f, u, "L4_GoldThread", -0.69, 0.691, { r = 0.1, ph = math.pi, spd = 0.25, turns = 0.7, taper = 0.6 },
		CS({ { 0, rgb(255, 240, 180) }, { 1, gold } }), 0.025, 0.45)
	-- ЩИТ-ГАРДА: золотые блики
	mkEmitter({ name = "L5_ShieldGlint", tex = TX.Sparkle, rate = 2.5, life = { 0.8, 1 }, shape = "surface", size = TW(0.07),
		tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, rgb(255, 250, 220) }, { 1, gold } }), rs = { -30, 30 }, le = 1, z = -0.05 }, shieldV)
	-- РУКОЯТЬ: тёплый пепел (не светится) и золотая пыль
	mkEmitter({ name = "L6_Ash", tex = TX.Smoke, fb = "4x4", rate = 2, life = { 1.2, 1.5 }, shape = "volume",
		size = NS({ { 0, 0.05 }, { 0.5, 0.12 }, { 1, 0.18 } }), tr = NS({ { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.7 }, { 1, 1 } }),
		col = CS({ { 0, rgb(150, 110, 90) }, { 1, rgb(70, 45, 40) } }), speed = 0.03, acc = V(0, 0.2, 0), rs = { -15, 15 }, le = 0, z = -0.4,
		lock = false, full = true }, hiltV)
	mkEmitter({ name = "L6_GoldDust", tex = TX.Specs, rate = 2, life = { 1.2, 1.6 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 240, 180) }, { 1, gold } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.1, 0), le = 1, z = -0.2, lock = false }, hiltV)
end

-- RAINBOW CRYSTAL (Twin Fang, 4 расцветки): «призма». Один рецепт, цвета — из неона расцветки (Glow, Gem) + светлая ступень.
-- Схема каждой расцветки — её собственная пара неонов (комплементарная/аналоговая), белый — светлая ступень, тень — индиго.
M.PRISM_PAL = {
	AmethystFrost = { glow = rgb(160, 96, 255), gem = rgb(138, 58, 255), light = rgb(190, 235, 255) }, -- аметист + морозный лёд
	RoseOpal = { glow = rgb(255, 58, 168), gem = rgb(42, 232, 192), light = rgb(255, 225, 240) },
	Aurora = { glow = rgb(42, 240, 208), gem = rgb(138, 64, 255), light = rgb(220, 255, 245) },
	BlackOpal = { glow = rgb(255, 74, 200), gem = rgb(34, 200, 255), light = rgb(235, 230, 255) },
}
local function prism(body, f, pal)
	local u = T(0.901)
	local W = rgb(255, 255, 255)
	-- assemble 23.11: центр Body ≠ центр ножа. Сердце/рукоять на z −0.074, верхний клинок 0.226…0.734, нижний −0.374…−0.734 (короче).
	-- Было: клинки ±0.46 × 0.52 и рукоять на 0 — зоны съезжали к острию, нижняя вылезала за конец ножа.
	local blades = { zoneT(body, f, u, 0, 0.48, 0.09, 0.04, 0.5, "BladeVolume"), zoneT(body, f, u, 0, -0.555, 0.09, 0.04, 0.36, "BladeVolumeB") }
	local hiltV = zoneT(body, f, u, 0, -0.074, 0.08, 0.05, 0.36, "HiltVolume")
	for i, bv in blades do
		-- ОБА КЛИНКА: грани мерцают (белый → неон и белый → камень)
		mkEmitter({ name = "L1_FacetA" .. i, tex = TX.Sparkle, rate = 2, life = { 0.8, 1 }, shape = "surface", size = TW(0.075),
			tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, W }, { 1, pal.glow } }), rs = { -30, 30 }, le = 1, z = -0.03 }, bv)
		mkEmitter({ name = "L1_FacetB" .. i, tex = TX.Sparkle, rate = 2, life = { 0.8, 1 }, shape = "surface", size = TW(0.06),
			tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, pal.light }, { 1, pal.gem } }), rs = { -30, 30 }, le = 1, z = -0.03, full = true }, bv)
		-- ОБА КЛИНКА: аура неон → камень; клинки дышат в противофазе
		breath(aura(bv, "L2_Aura" .. i, CS({ { 0, pal.glow }, { 1, pal.gem } }), 6, 0.13, 0.62), 2.8, 0.3, (i - 1) * math.pi)
	end
	-- ДВИЖЕНИЕ: 2 призменные ленты от острия до острия
	ribbonT(body, f, u, "L3_PrismA", -0.734, 0.734, { r = 0.09, spd = 0.3, turns = 1.2, taper = 0.2 },
		CS({ { 0, pal.glow }, { 0.5, pal.light }, { 1, pal.gem } }), 0.035, 0.45)
	ribbonT(body, f, u, "L3_PrismB", -0.734, 0.734, { r = 0.09, ph = math.pi, spd = 0.3, turns = 1.2, taper = 0.2 },
		CS({ { 0, pal.gem }, { 0.5, W }, { 1, pal.glow } }), 0.035, 0.45)
	-- ЦЕНТР: осколки кристалла медленно отплывают от сердца и тают
	mkEmitter({ name = "L4_Shards", tex = TX.IceShard, rate = 2, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.25, 0.05 }, { 1, 0.03 } }),
		tr = SOFT, col = CS({ { 0, pal.light }, { 1, pal.glow } }), speed = { 0.05, 0.1 }, spread = 180, drag = 1, rs = { -40, 40 },
		le = 1, z = -0.1, lock = false }, attT(body, f, u, "FxV6_Heart", 0, -0.074)) -- le 1: у IceShard тёмный квадрат фона, при le < 1 он виден
	-- РУКОЯТЬ: призменная пыль
	mkEmitter({ name = "L5_Dust", tex = TX.Specs, rate = 2, life = { 1.3, 1.6 }, shape = "volume", size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }),
		tr = SOFT, col = CS({ { 0, W }, { 1, pal.gem } }), speed = { 0.01, 0.03 }, le = 1, z = -0.2, lock = false }, hiltV)
end
for n, pal in M.PRISM_PAL do R["Prism_" .. n] = function(body, f) prism(body, f, pal) end end

-- FROST DEMON (Dragon): «ледяной демон». Схема: комплементарная по силе — ледяной голубой (неон #2ED8FF) ведущий,
-- фиолетовый глаз демона (#C83CFF) — акцент на рогах; белый иней — светлая ступень, тень — глубокий синий.
R.FrostDemon = function(body, f)
	local u = T(1.041)
	local ice, violet = rgb(46, 216, 255), rgb(200, 60, 255)
	local bladeV = zoneT(body, f, u, 0, 0.35, 0.12, 0.04, 0.6, "BladeVolume")
	local hornV = zoneT(body, f, u, 0, 0, 0.46, 0.05, 0.16, "HornVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.08, 0.05, 0.46, "HiltVolume")
	-- КЛИНОК: холодный туман стекает вниз (тяжёлый холодный воздух)
	mkEmitter({ name = "L1_ColdMist", tex = TX.SmokeSoft, fb = "4x4", rate = 3.5, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 0.4, 0.2 }, { 1, 0.28 } }), tr = NS({ { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.7 }, { 1, 1 } }),
		col = CS({ { 0, rgb(240, 252, 255) }, { 0.5, rgb(170, 230, 255) }, { 1, ice } }), speed = 0.02, acc = V(0, -0.25, 0),
		rs = { -10, 10 }, le = 0.4, z = -0.45, lock = false }, bladeV)
	-- КЛИНОК: ледяные чешуйки отслаиваются и кружатся вниз
	-- le 1 (assemble 23.11): у IceShard тёмный квадрат фона — при le 0.8 на кадре был виден квадрат
	mkEmitter({ name = "L2_Flakes", tex = TX.IceShard, rate = 2.5, life = { 1, 1.3 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.2, 0.045 }, { 1, 0.03 } }), tr = SOFT, col = CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }),
		speed = { 0.02, 0.05 }, acc = V(0, -0.3, 0), rs = { -90, 90 }, le = 1, z = -0.1, lock = false }, bladeV)
	-- КЛИНОК: блики инея
	mkEmitter({ name = "L3_Frost", tex = TX.Sparkle, rate = 4, life = { 0.5, 0.7 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.3, 0.07 }, { 1, 0 } }), tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }),
		rs = { -60, 60 }, le = 1, z = -0.03 }, bladeV)
	breath(aura(bladeV, "L4_IceAura", CS({ { 0, rgb(200, 245, 255) }, { 1, ice } }), 7, 0.13, 0.62), 2.8, 0.3)
	-- РОГА: фиолетовая аура демона (в противофазе с клинком)
	breath(aura(hornV, "L5_DemonAura", CS({ { 0, rgb(230, 150, 255) }, { 1, violet } }), 6, 0.12, 0.6), 2.8, 0.35, math.pi)
	-- ДВИЖЕНИЕ: ледяная лента голубой → фиолет
	ribbonT(body, f, u, "L6_IceRibbon", -0.66, 0.658, { r = 0.12, spd = 0.3, turns = 0.9 },
		CS({ { 0, rgb(230, 250, 255) }, { 0.5, ice }, { 1, violet } }), 0.04, 0.45)
	-- РУКОЯТЬ: иней
	mkEmitter({ name = "L7_HiltFrost", tex = TX.Specs, rate = 2, life = { 1.3, 1.6 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 255, 255) }, { 1, ice } }),
		speed = { 0.01, 0.02 }, acc = V(0, -0.08, 0), le = 1, z = -0.2, lock = false, full = true }, hiltV)
end

-- SUGAR RUSH (Dragon): «сахарный взрыв». Схема: комплементарная — карамельно-розовый (неон #FF3FAE) ↔ мята (#2CFFC8),
-- лимонный и кремовый — светлая ступень. Мягкие округлые формы — «добро и сладость».
R.SugarRush = function(body, f)
	local u = T(1.041)
	local pink, mint, lemon = rgb(255, 63, 174), rgb(44, 255, 200), rgb(255, 235, 120)
	local bladeV = zoneT(body, f, u, 0, 0.39, 0.07, 0.04, 0.5, "BladeVolume")
	local lollyV = zoneT(body, f, u, 0, -0.022, 0.3, 0.06, 0.3, "LollyVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.07, 0.05, 0.42, "HiltVolume")
	local sweetV = zoneT(body, f, u, 0, 0.2, 0.2, 0.05, 0.9, "SweetVolume")
	-- КЛИНОК + ЛЕДЕНЕЦ: посыпка 3 цветов (вытянутые капсулы) медленно кружится и падает
	for i, c in { pink, mint, lemon } do
		-- assemble 23.11: было size 0.05 + Squash 1.6 + LightEmission 0.6 → длинные светящиеся лучи «звездой» поперёк клинка (вспышка).
		mkEmitter({ name = "L1_Sprinkle" .. i, tex = TX.Glow, rate = 1.8, life = { 1.2, 1.5 }, shape = "volume",
			size = NS({ { 0, 0 }, { 0.15, 0.028 }, { 0.85, 0.028 }, { 1, 0 } }), tr = NS({ { 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 } }),
			col = ColorSequence.new(c), speed = { 0.01, 0.03 }, acc = V(0, -0.18, 0), rs = { -90, 90 }, le = 0.2, z = -0.1,
			sq = NS({ { 0, 0.9 }, { 1, 0.9 } }), lock = false, full = i == 3 }, sweetV)
	end
	-- КЛИНОК: сахарные блёстки
	mkEmitter({ name = "L2_Sugar", tex = TX.Sparkle, rate = 4, life = { 0.5, 0.7 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.3, 0.06 }, { 1, 0 } }), tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(255, 170, 220) } }),
		rs = { -60, 60 }, le = 1, z = -0.03 }, bladeV)
	-- ЛЕДЕНЕЦ: облачко сахарной ваты, дышит
	breath(mkEmitter({ name = "L3_CottonCandy", tex = TX.SmokeSoft, fb = "4x4", rate = 2.5, life = { 1.2, 1.5 }, shape = "surface",
		size = NS({ { 0, 0.06 }, { 1, 0.14 } }), tr = NS({ { 0, 1 }, { 0.35, 0.6 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 190, 230) }, { 1, rgb(200, 170, 255) } }), speed = 0.03, le = 0.6, z = -0.4 }, lollyV), 2.4, 0.3)
	-- ДВИЖЕНИЕ: 2 ленты-полоски карамели (розовая и мятная), как спираль леденца
	for i, c in { CS({ { 0, rgb(255, 200, 235) }, { 1, pink } }), CS({ { 0, rgb(200, 255, 240) }, { 1, mint } }) } do
		ribbonT(body, f, u, "L4_Candy" .. i, -0.635, 0.635, { r = 0.1, ph = (i - 1) * math.pi, spd = 0.4, turns = 1.6 }, c, 0.035, 0.4)
	end
	breath(aura(bladeV, "L5_Aura", CS({ { 0, pink }, { 1, mint } }), 6, 0.12, 0.62), 2.4, 0.3, 1.5)
	-- РУКОЯТЬ: мятный сахар
	mkEmitter({ name = "L6_MintSugar", tex = TX.Specs, rate = 2, life = { 1.2, 1.5 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(230, 255, 245) }, { 1, mint } }),
		speed = { 0.01, 0.03 }, le = 1, z = -0.2, lock = false }, hiltV)
end

-- BOO (Dragon): «привидение». Схема: аналоговая холодная — лаванда (неон #A86CFF) + бирюзовые глаза (#3CF2FF),
-- белый «эктоплазменный» — светлая ступень, тень — тёмный фиолет. Мягкие волнистые формы — «милое страшное».
R.Boo = function(body, f)
	local u = T(1.0415)
	local lav, cyan = rgb(168, 108, 255), rgb(60, 242, 255)
	local bladeV = zoneT(body, f, u, 0, 0.36, 0.1, 0.04, 0.6, "BladeVolume")
	local headV = zoneT(body, f, u, 0, -0.02, 0.22, 0.06, 0.26, "HeadVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.07, 0.05, 0.44, "HiltVolume")
	local whole = zoneT(body, f, u, 0, 0, 0.18, 0.05, 1.3, "KnifeVolume")
	-- КЛИНОК: эктоплазма мягко поднимается
	mkEmitter({ name = "L1_Ecto", tex = TX.SmokeSoft, fb = "4x4", rate = 3.5, life = { 1.3, 1.6 }, shape = "volume",
		size = NS({ { 0, 0.06 }, { 0.4, 0.16 }, { 1, 0.22 } }), tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(245, 240, 255) }, { 0.5, rgb(200, 170, 255) }, { 1, lav } }), speed = 0.02, acc = V(0, 0.2, 0),
		rs = { -15, 15 }, le = 0.55, z = -0.45, lock = false }, bladeV)
	-- ДВИЖЕНИЕ: 2 призрачных хвоста — волнистые ленты вдоль ножа
	for i, c in { CS({ { 0, rgb(245, 235, 255) }, { 1, lav } }), CS({ { 0, rgb(220, 255, 255) }, { 1, cyan } }) } do
		ribbonT(body, f, u, "L2_Tail" .. i, -0.683, 0.683, { r = 0.12, ph = (i - 1) * math.pi, spd = 0.3, turns = 0.8, taper = 0.6 },
			c, 0.045, 0.55, NS({ { 0, 0.15 }, { 0.5, 0.5 }, { 1, 1 } }))
	end
	-- ПО ВСЕМУ НОЖУ: блуждающие огоньки (мелкие, мерцают)
	mkEmitter({ name = "L3_Wisps", tex = TX.Specs, rate = 3, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.12 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(220, 255, 255) }, { 1, cyan } }),
		speed = { 0.01, 0.03 }, acc = V(0, 0.05, 0), rs = { -10, 10 }, le = 1, z = -0.2, lock = false }, whole)
	-- ГОЛОВА-ГАРДА: лавандовая аура
	breath(aura(headV, "L4_HeadAura", CS({ { 0, rgb(230, 210, 255) }, { 1, lav } }), 6, 0.12, 0.6), 2.2, 0.35)
	-- КЛИНОК: бледные блики
	mkEmitter({ name = "L5_Glint", tex = TX.Sparkle, rate = 3, life = { 0.6, 0.8 }, shape = "surface", size = TW(0.065),
		tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(210, 190, 255) } }), rs = { -30, 30 }, le = 1, z = -0.03 }, bladeV)
	-- РУКОЯТЬ: фиолетовая дымка оседает
	mkEmitter({ name = "L6_HiltMist", tex = TX.SmokeSoft, fb = "4x4", rate = 1.5, life = { 1.1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0.06 }, { 1, 0.14 } }), tr = NS({ { 0, 1 }, { 0.35, 0.7 }, { 1, 1 } }),
		col = CS({ { 0, rgb(190, 150, 255) }, { 1, rgb(90, 50, 160) } }), speed = 0.02, acc = V(0, -0.1, 0), le = 0.4, z = -0.4,
		lock = false, full = true }, hiltV)
end

---------------------------------------------------------------- API
-- всё созданное: содержимое папки + эмиттеры, висящие на аттачах (аттачи живут на Body, ссылки AttRef в папке)
local function allItems(f)
	local list = f:GetDescendants()
	for _, r in f:GetChildren() do
		if r.Name == "AttRef" and r.Value then
			for _, d in r.Value:GetDescendants() do table.insert(list, d) end
		end
	end
	return list
end
M.allItems = allItems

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
		for _, d in allItems(f) do
			if d:GetAttribute("Full") then d:Destroy() end
		end
	end
	local sm = f:GetAttribute("SizeMul") or M.SIZE_MUL -- рецепт может задать свой масштаб (Unicorn = 1.0, как в первой версии)
	local function sc(seq) local kp = {} for _, p in seq.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k * sm, p.Envelope * k * sm)) end return NumberSequence.new(kp) end
	for _, d in allItems(f) do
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
			local zc, xc = (d:GetAttribute("Zc") or 0) * k, (d:GetAttribute("Xc") or 0) * k -- Xc: смещение зоны поперёк (v6)
			d.Size *= k
			d.CFrame = body.CFrame * CFrame.new(xc, 0, zc)
			local w = d:FindFirstChildOfClass("Weld"); if w then w.C0 = CFrame.new(xc, 0, zc) end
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
	for _, d in allItems(f) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then d.Enabled = on end
	end
end

-- внешний запуск слоя: "pulse" | "accent" | "both" (например, акцент на убийство). Нужен активный M.run.
function M.trigger(knife, which)
	local f = fxItems(knife); if f then f:SetAttribute("Fire", which or "accent") end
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
	local breathers = {}
	for _, d in allItems(f) do
		if d:IsA("ParticleEmitter") and d:GetAttribute("Breath") then table.insert(breathers, d) end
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
		local forced = f:GetAttribute("Fire") -- M.trigger: внешний запуск («pulse»/«accent»/«both»), напр. на убийство
		if forced then
			f:SetAttribute("Fire", nil)
			if forced ~= "accent" then nextP = t + P; fire("pulse") end
			if forced ~= "pulse" then nextA = t + A; fire("accent") end
		end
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
		-- плавное дыхание яркости (вместо вспышек)
		for _, e in breathers do
			local amp = e:GetAttribute("BreathAmp") or 0.35
			local w = 0.5 + 0.5 * math.sin(t * 2 * math.pi / e:GetAttribute("Breath") + (e:GetAttribute("BreathPh") or 0))
			e.Brightness = (e:GetAttribute("Br0") or 1) * (1 - amp + amp * w)
		end
		-- орбиты (души, спутники, смерч, спирали)
		for _, a in orbit do
			local hz0 = a:GetAttribute("O_HZ0")
			if hz0 then -- спираль вдоль клинка (Unicorn): точка бежит от основания к острию по виткам и сужается
				local u = (t * a:GetAttribute("O_HSpd") + a:GetAttribute("O_Ph") / (2 * math.pi)) % 1
				local z = hz0 + u * a:GetAttribute("O_HLen")
				local th = (z - hz0) * a:GetAttribute("O_HTw") + a:GetAttribute("O_Ph") + t * (a:GetAttribute("O_W") or 0)
				local r = a:GetAttribute("O_R") * (1 - (a:GetAttribute("O_HTaper") or 0.7) * u)
				a.Position = V(math.cos(th) * r, math.sin(th) * r, z) * s
				continue
			end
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
