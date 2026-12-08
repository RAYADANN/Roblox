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
M.VERSION = 7
-- Эффекты ПОД КОНКРЕТНЫЙ легендарный нож (решение Daniil 21.11): каждый подчёркивает характер своего ножа.
M.VARIANTS = { "Grave", "Galaxy", "Whirlwind", "Unicorn", "SugarRush_4n", "FrostDemon_F1", "Boo_B2" }
-- vfx-integrate (24.11, docs/reports/vfx_integrate_v1.md): «зонные» эффекты Dragon, утверждены Daniil 24.11 — модуль KnifeFxZones
-- (Sugar Rush 4n, Frost Demon F1, Boo B2). apply() отдаёт их KnifeFxZones.build, остальное (run/clear/setVisible/LOD) общее.
local Zones = require(script.Parent.KnifeFxZones)
-- vfx-integrate2 (25.11, docs/reports/vfx_integrate_v2.md): Mythic-эффекты со своей механикой (MythicCFx/MythicBFx через
-- KnifeFxMythic), утверждены Daniil 25.11. apply/run/clear отдают их KnifeFxMythic, остальное (Bind, LOD, Skin effects) общее.
local Mythic = require(script.Parent.KnifeFxMythic)
M.VARIANTS_V6 = { "Ripper", "Chandelier", "Rift", "Legion", "Prism_AmethystFrost", "Prism_RoseOpal", "Prism_Aurora",
	"Prism_BlackOpal", "FrostDemon", "SugarRush", "Boo" }
-- Привязка к скину: ключ модели KnifeModel.key(knifeId, skinId) = "Kunai@Grave" → вариант эффекта.
-- Перекрыть можно атрибутом KnifeFxV5 = "<вариант>" на модели скина (Assets.KnifeSkins.<нож>.<скин>).
M.SKIN_FX = {
	["Kunai@Grave"] = "Grave",
	["Kunai@Galaxy"] = "Galaxy",
	["Kunai@Whirlwind"] = "Whirlwind",
	["RoyalStiletto@Unicorn"] = "Unicorn",
	-- утверждены Daniil 24.11 (vfx-integrate): перекрывают v7-рецепты этих скинов из SKIN_FX_V6
	["Dragon@SugarRush"] = "SugarRush_4n",
	["Dragon@FrostDemon"] = "FrostDemon_F1",
	["Dragon@Boo"] = "Boo_B2",
	-- Mythic, утверждены Daniil 25.11 (vfx-integrate2, KnifeFxMythic). Honeyhunter, Gargoyle, Oni, Void, Mummy —
	-- НЕ включены (переделываются). Christmas Tree T2 — утверждён Daniil 26.11 (vfx-integrate3).
	["Fang@SweetTeddy"] = "SweetTeddy_T1", -- Sweet Teddy лежит в Fang
	["Dragon@Toxic"] = "Toxic_X2",
	["Dragon@Sakura"] = "Sakura_S2",
	["Dragon@JingleBells"] = "JingleBells_J2",
	["Hunter@Vampire"] = "Vampire_V2",
	["Hunter@Antler"] = "Antler_A2",
	["Fang@SpiderQueen"] = "SpiderQueen_S2", -- Spider Queen лежит в Fang
	["Tanto@ChristmasTree"] = "ChristmasTree_T2", -- vfx-integrate3, 26.11: T2 «Зажжение ёлки» (MythicA3Fx)
}
M.ENABLED = true -- включено (Daniil одобрил ревизию 2, 21.11; привязка — KnifeFxBind, docs/reports/vfx_enable.md)
-- v6 (vfx-b2, 23.11, docs/reports/vfx_knife_v6.md): эффекты для 8 одобренных скинов. В ИГРЕ ВЫКЛЮЧЕНЫ до «да» Daniil:
-- V6_ENABLED = false → forSkin их не отдаёт (витрина KnifeFx_v6 вызывает apply напрямую и работает всегда).
-- Включить: V6_ENABLED = true (или атрибут KnifeFxV5 = "<вариант>" на модели скина — перекрывает флаг).
M.V6_ENABLED = false
-- Решение Daniil 24.11: Ripper (он же Reaper), Chandelier, Rift, Legion — БЕЗ эффектов (анимации KnifeSkinAnim остаются).
-- Привязка снята из SKIN_FX_V6 (не включится даже при V6_ENABLED = true); рецепты R.* в коде оставлены (витрина v7).
M.SKIN_FX_OFF = {
	["Tactical@Ripper"] = "Ripper",
	["RoyalStiletto@Chandelier"] = "Chandelier",
	["Fang@Rift"] = "Rift",
	["Fang@Legion"] = "Legion",
}
M.SKIN_FX_V6 = {
	["TwinFang@AmethystFrost"] = "Prism_AmethystFrost", -- Rainbow Crystal: один рецепт «Призма», цвет по расцветке
	["TwinFang@RoseOpal"] = "Prism_RoseOpal",
	["TwinFang@Aurora"] = "Prism_Aurora",
	["TwinFang@BlackOpal"] = "Prism_BlackOpal",
	["Dragon@FrostDemon"] = "FrostDemon",
	["Dragon@SugarRush"] = "SugarRush",
	["Dragon@Boo"] = "Boo",
}
-- Тест-переключатель (только Studio): workspace.BA_VfxV7 = true включает эффекты v7 на скинах как при V6_ENABLED = true.
-- По умолчанию true в Studio. В опубликованной игре (IsStudio() = false) не действует и не создаётся.
if RunService:IsStudio() and workspace:GetAttribute("BA_VfxV7") == nil then
	workspace:SetAttribute("BA_VfxV7", true)
end
function M.v7Test()
	return RunService:IsStudio() and workspace:GetAttribute("BA_VfxV7") == true
end
function M.forSkin(knifeId, skinId, model)
	local over = model and model:GetAttribute("KnifeFxV5")
	if over then return over end
	local key = tostring(knifeId) .. "@" .. tostring(skinId)
	if M.SKIN_FX_OFF[key] then return nil end -- решение Daniil 24.11: без эффектов
	return M.SKIN_FX[key] or ((M.V6_ENABLED or M.v7Test()) and M.SKIN_FX_V6[key] or nil)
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
	-- v7 (24.11): тематические частицы-объекты
	Ripper = { Display = "Ripper · «бензопила»", Knife = "Tactical",
		Layers = "цепь: щепки и стружка летят вперёд к носу · нос: веер опилок + искры от металла · мотор: клубы выхлопа толчками + капли масла · шина: жар по цепи" },
	Chandelier = { Display = "Chandelier · «люстра»", Knife = "RoyalStiletto",
		Layers = "свечи: огоньки + капли воска падают · хрусталь: подвески-призмы кружат + радужные преломления + блики · рукоять и рожки: золотая пыль" },
	Rift = { Display = "Rift · «разлом»", Knife = "Fang",
		Layers = "гарда: осколки реальности затягивает в кольцо (+ «вдох» по пульсу) · клинок: откалываются осколки · весь нож: светящиеся руны · звёзды и тьма стекают в разлом" },
	Legion = { Display = "Legion · «спарта»", Knife = "Fang",
		Layers = "за клинком: золотые шлемы и щиты всплывают и тают · щит: обрывки алого знамени уносит ветром · лавровые ветви · угли битвы · пепел · удар стали — искры по пульсу" },
	Prism = { Display = "Rainbow Crystal · «призма»", Knife = "TwinFang",
		Layers = "оба клинка: гало + блики граней + радужные преломления + осколки в цвет расцветки · сердце: кружат крупные осколки · спираль · рукоять: блёстки" },
	FrostDemon = { Display = "Frost Demon · «ледяной демон»", Knife = "Dragon",
		Layers = "весь нож: снежинки кружат и падают · клинок: ледяные осколки + морозный пар · рога: холодное пламя + фиолетовые руны всплывают" },
	SugarRush = { Display = "Sugar Rush · «сахарный залп»", Knife = "Dragon",
		Layers = "клинок: конфеты в фантиках и леденцы кувыркаются · леденец: залп конфет по пульсу + мармеладные мишки · посыпка · сердечки · сладкая дымка" },
	Boo = { Display = "Boo · «привидение»", Knife = "Dragon",
		Layers = "клинок и голова: призрачки всплывают и тают · голова: «BOO!» по пульсу + капает эктоплазма · 2 блуждающих огонька · призрачная дымка" },
}
for _, n in { "AmethystFrost", "RoseOpal", "Aurora", "BlackOpal" } do M.INFO["Prism_" .. n] = M.INFO.Prism end
-- утверждённые 24.11 (KnifeFxZones)
M.INFO.SugarRush_4n = { Display = "Sugar Rush · 4n «только частицы»", Knife = "Dragon",
	Layers = "по всему ножу: дымные завитки + пыль-блёстки · звёзды и блики-шары мерцают у поверхности · посыпка и конфеты плывут наружу · сердечки всплывают · фоновая дымка" }
M.INFO.FrostDemon_F1 = { Display = "Frost Demon · F1 «Иней и холодный пар»", Knife = "Dragon",
	Layers = "пыль-иней по ножу · холодный пар стекает вниз · снежинки и звёзды на трещинах клинка · ледяная крошка · падающий снег · фиолетовые искры у глаза · дымка" }
M.INFO.Boo_B2 = { Display = "Boo · B2 «Хэллоуин-ночь»", Knife = "Dragon",
	Layers = "тыквы, летучие мыши, candy corn разлетаются · фиолетово-оранжевые завитки · золотая пыль · зелёные огоньки у головы · оранжевые искры · дымка" }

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
		local tr = ribbon(body, f, "L5_Soul" .. i, { r = 0.13, w = 1.5, ph = (i - 1) * math.pi, z = z1, hz0 = z1, hlen = len, hspd = 0.35,
			htw = 2 * math.pi * 0.9 / len, htaper = 0.5 }, c, 0.045, 0.45)
		tr:SetAttribute("NoJump", true) -- как у лент v6: без прямой линии на перескоке острие→навершие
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
	local t = ribbon(body, f, name, { r = (o.r or 0.11) * 1.4, w = o.w or 1, ph = o.ph or 0, z = z1, hz0 = z1, hlen = len, hspd = o.spd or 0.55,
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
	b.Width0, b.Width1 = u((o.w0 or 0.06) * 1.4), u((o.w1 or 0.03) * 1.4)
	b.FaceCamera = true
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, o.br or 1.6
	b.Color = o.col
	b.Transparency = o.tr or NS({ { 0, 1 }, { 0.12, o.a or 0.3 }, { 0.8, o.a or 0.3 }, { 1, 1 } })
	b.Segments = 24
	b.ZOffset = o.z or -0.02
	b:SetAttribute("Wave", u((o.amp or 0.14) * 2)) -- ×2 после 1-го прогона: при амплитуде 0.1–0.16 волна пряталась за клинком -- амплитуда изгиба (нативные ед.)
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
		size = NS({ { 0, size }, { 1, size * 1.25 } }), tr = NS({ { 0, 1 }, { 0.3, alpha - 0.18 }, { 1, 1 } }), col = col, le = 1, br = 1.3, z = -0.4 }, vol)
end
-- туманность (как L1_NebulaFar Galaxy): дымка с мягким цветом, светится
local function nebula(vol, name, col, size, alpha, rate, o)
	o = o or {}
	return mkEmitter({ name = name, tex = TX.SmokeSoft, fb = "4x4", rate = rate, life = o.life or { 1.5, 1.9 }, shape = "volume",
		size = NS({ { 0, size * 0.75 }, { 0.4, size * 1.25 }, { 1, size * 1.6 } }), tr = NS({ { 0, 1 }, { 0.3, alpha - 0.1 }, { 0.7, alpha }, { 1, 1 } }),
		col = col, speed = 0.02, acc = o.acc or Vector3.zero, rs = { -12, 12 }, le = o.le or 0.85, br = o.br or 1.2, z = o.z or -0.5,
		lock = false, full = o.full }, vol)
end
-- блик-звезда + игла (анаморфный блик): видимые «искры граней»
local function glints(vol, name, col, rate, size, o)
	o = o or {}
	mkEmitter({ name = name, tex = TX.Sparkle, rate = rate, life = o.life or { 0.8, 1 }, shape = o.shape or "surface", size = TW(size),
		tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = col, rs = { -30, 30 }, le = 1, br = o.br or 1.6, z = o.z or 0.25, full = o.full }, vol)
	if o.needle then
		mkEmitter({ name = name .. "Needle", tex = TX.Line, rate = o.needle, life = { 0.6, 0.8 }, shape = o.shape or "surface",
			size = TW(size * 2.4), tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = col, rot = { -15, 15 }, le = 1, br = 2, z = o.z or 0.25,
			full = o.needleFull }, vol)
	end
end

---------------------------------------------------------------- v7: ТЕМАТИЧЕСКИЕ ЧАСТИЦЫ-ОБЪЕКТЫ (vfx-v7, 24.11, docs/reports/vfx_knife_v7.md)
-- Вердикт Daniil на v6: «слабо, все похожи, те же партиклы, что раньше». Секрет одобренных v5 (Grave — черепа и кресты, Galaxy —
-- звёзды и туманность, Unicorn — радужные блёстки, Whirlwind — лепестки): ТЕМА ножа видна в самих частицах-объектах.
-- v7: у каждого ножа свои объекты — Blender-рендеры в нашем мультяшном стиле (ink-обводка, 2x2 атласы со случайным кадром)
-- + 3 текстуры Creator Store (снежинка, руны, сердце). Общие для v6 слои (аура, гало, Trail-спирали, Beam-волны) убраны.
-- У каждого ножа свой ритм: конфеты кувыркаются и разлетаются, щепки летят из-под цепи вперёд, призраки всплывают и тают.
-- Правила: нож главный (объекты за ножом или вокруг, ZOffset < 0 у крупных), без вспышек и колец, плавно; ≤ ~60 живых; LOD = lite.
local TX7 = {
	Sweets = id(111354019526872), -- фантики ×3 + леденец-спираль (2x2, Blender)
	Gummy = id(109995455186729), -- мармеладные мишки ×4 (2x2, Blender)
	Sprinkles = id(82978067716712), -- посыпка ×4 цвета (2x2, Blender)
	Wood = id(124562535335530), -- стружка ×2 + щепки ×2 (2x2, Blender)
	Oil = id(109331154710968), -- капля масла (Blender)
	Wax = id(101506075137754), -- капля воска, белая под тонировку (Blender)
	Relics = id(132978503433572), -- шлемы-коринфы ×2 + щиты-аспис ×2 (2x2, Blender)
	Banner = id(123861985921305), -- обрывки алого знамени с золотой каймой ×4 (2x2, Blender)
	Laurel = id(99237570838271), -- золотая лавровая ветвь (Blender)
	Crystal = id(80860087099484), -- осколки кристалла ×4, белые под тонировку (2x2, Blender)
	RiftShard = id(87631205911451), -- осколки реальности: тёмное стекло со звёздами и бирюзовой кромкой ×4 (2x2, Blender)
	Ghosts = id(105306292428068), -- призрачки ×4 (2x2, Blender)
	Boo = id(97743287965027), -- надпись «BOO!» (Blender)
	Ecto = id(77838381253758), -- капля эктоплазмы (Blender)
	Rainbow = id(116869660875736), -- спектральный блик-преломление (Blender)
	Snowflake = id(1190797289), -- SeeMoreHearts «Detailed Elegant Snowflake Particle Emitter» (Creator Store, decal 1190797293)
	Runes = id(10713705343), -- kirbyzaz «Stravant's lightning runes» 4x4 flipbook (decal 10713705401)
	Heart = id(243134865), -- dragonome «PARTICLE Heart» (decal 243134866), объёмное белое сердце
}
M.TX7 = TX7
local W = ColorSequence.new(Color3.new(1, 1, 1))
-- объект появляется «щелчком» (без вспышки), держит размер и сжимается в конце
local function POP(s, e) return NS({ { 0, 0, 0 }, { 0.12, s, e or s * 0.25 }, { 0.8, s * 0.9, e or s * 0.25 }, { 1, 0, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }) -- объект плотный, тает в последние 20%
local FADE = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.25 }, { 1, 1 } }) -- проявляется и тает (руны)
local GHOST = NS({ { 0, 1 }, { 0.25, 0.35 }, { 0.7, 0.45 }, { 1, 1 } }) -- полупрозрачный призрак: проявляется и тает
-- тематический объект: атлас 2x2, у каждой частицы случайный кадр (FlipbookStartRandom, кадр не меняется)
local function thing(o, parent)
	o.le = o.le or 0
	o.lock = o.lock == true
	local p = mkEmitter(o, parent)
	if o.atlas then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout[o.atlas == "4x4" and "Grid4x4" or "Grid2x2"]
		p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		p.FlipbookFramerate = NumberRange.new(0)
		p.FlipbookStartRandom = true
	end
	return p
end

-- RIPPER (Tactical, бензопила): опилки и щепки летят из-под цепи ВПЕРЁД к носу шины, искры от металла на носу,
-- клубы выхлопа из мотора толчками (ритм мотора), капли масла падают. Палитра: дерево, горячий янтарь, сизый выхлоп.
R.Ripper = function(body, f)
	local u = T(0.950)
	local amber, orange = rgb(255, 208, 64), rgb(255, 106, 16)
	f:SetAttribute("Pulse", 0.75) -- «тарахтение» мотора
	-- ЦЕПЬ (нижняя ветка): щепки и стружка срываются вперёд к носу, кувыркаются и падают (герой)
	for i, z in { 0.02, 0.22 } do
		local a = attT(body, f, u, "FxV7_Cut" .. i, -0.085, z, "tip")
		thing({ name = "L1_Chips" .. i, tex = TX7.Wood, atlas = "2x2", rate = 5, life = { 0.7, 0.95 }, size = POP(0.07),
			tr = OBJ, col = CS({ { 0, rgb(255, 220, 175) }, { 1, rgb(230, 170, 110) } }), speed = { 0.9, 1.4 }, spread = 22, drag = 1.6, acc = V(0, -1.6, 0), rot = { 0, 360 }, rs = { -500, 500 },
			z = -0.05, full = i == 2 }, a)
	end
	-- НОС ШИНЫ: веер опилок (мелкие щепки) + сноп искр от металла
	local nose = attT(body, f, u, "FxV7_Nose", -0.04, 0.44, "tip")
	thing({ name = "L2_Sawdust", tex = TX7.Wood, atlas = "2x2", rate = 18, life = { 0.45, 0.6 }, size = POP(0.035),
		tr = OBJ, col = CS({ { 0, rgb(255, 235, 200) }, { 1, rgb(215, 170, 120) } }), speed = { 0.8, 1.3 }, spread = 40, drag = 2,
		acc = V(0, -1.4, 0), rs = { -600, 600 }, z = -0.05 }, nose)
	mkEmitter({ name = "L3_Sparks", tex = TX.Spark, rate = 9, life = { 0.22, 0.32 }, size = NS({ { 0, 0.07 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 250, 220) }, { 0.4, amber }, { 1, orange } }),
		speed = { 1.4, 2.2 }, spread = 30, acc = V(0, -3, 0), drag = 2, orient = VP, le = 1, br = 2, z = -0.1, lock = false },
		attT(body, f, u, "FxV7_NoseTop", 0.03, 0.44, "tip"))
	-- МОТОР: клубы выхлопа толчками (пульс) + лёгкий постоянный дымок; дым не светится
	local drive = attT(body, f, u, "FxV7_Exhaust", -0.05, -0.12, "back")
	mkEmitter({ name = "L4_ExhaustPuff", tex = TX.Smoke, fb = "4x4", ev = "pulse", n = { 1, 2 }, life = { 0.9, 1.2 },
		size = NS({ { 0, 0.05 }, { 0.3, 0.15 }, { 1, 0.24 } }), tr = NS({ { 0, 0.35 }, { 0.6, 0.55 }, { 1, 1 } }),
		col = CS({ { 0, rgb(185, 175, 168) }, { 1, rgb(105, 110, 122) } }), speed = { 0.25, 0.4 }, spread = 25, drag = 2.5,
		acc = V(0, 0.3, 0), rs = { -30, 30 }, le = 0, z = -0.45, lock = false }, drive)
	mkEmitter({ name = "L4_ExhaustHaze", tex = TX.SmokeSoft, fb = "4x4", rate = 1.5, life = { 1, 1.3 },
		size = NS({ { 0, 0.04 }, { 1, 0.14 } }), tr = NS({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }), col = CS({ { 0, rgb(140, 132, 128) }, { 1, rgb(80, 86, 96) } }),
		speed = { 0.06, 0.1 }, spread = 30, acc = V(0, 0.2, 0), le = 0, z = -0.5, lock = false, full = true }, drive)
	-- МОТОР/РУКОЯТЬ: капли масла срываются и падают
	thing({ name = "L5_Oil", tex = TX7.Oil, rate = 2, life = { 0.7, 0.9 }, size = POP(0.05), tr = OBJ, col = W,
		speed = { 0.1, 0.25 }, spread = 60, acc = V(0, -2.2, 0), rot = { 170, 190 }, z = -0.1 }, attT(body, f, u, "FxV7_OilDrip", -0.06, -0.2))
	-- ЦЕПЬ: жар бежит по шине (оставлено из v6 — это сама пила, тоньше)
	mkEmitter({ name = "L6_ChainRun", tex = TX.Streak, rate = 8, life = { 0.3, 0.36 },
		size = NS({ { 0, 0 }, { 0.15, 0.045 }, { 0.85, 0.04 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.15, 0.15 }, { 0.85, 0.3 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 245, 200) }, { 0.5, amber }, { 1, orange } }), speed = { u(1.25), u(1.35) }, orient = VP, le = 1, br = 1.6,
		z = -0.05, full = true }, attT(body, f, u, "FxV7_ChainUp", 0.03, -0.04, "tip"))
end

-- CHANDELIER (Royal Stiletto, люстра): живые огоньки свечей, капли воска стекают и падают, хрустальные подвески-призмы
-- медленно кружат у клинка, радужные блики-преломления на хрустале, золотая пыль. Ритм — неспешный бал.
M.CHANDELIER_FLAMES = { { -0.19, 0.042 }, { -0.11, 0.08 }, { 0.11, 0.08 }, { 0.19, 0.042 } } -- (x, z) огоньков свечей, studs шаблона (Body-local)
R.Chandelier = function(body, f)
	local u = T(1.132)
	local bladeV = zoneT(body, f, u, 0, 0.42, 0.1, 0.05, 0.58, "BladeVolume")
	local hiltV = zoneT(body, f, u, 0, -0.45, 0.07, 0.05, 0.5, "HiltVolume")
	local armsV = zoneT(body, f, u, 0, 0.0, 0.42, 0.05, 0.16, "ArmsVolume")
	local flame = CS({ { 0, rgb(255, 245, 210) }, { 0.35, rgb(255, 170, 60) }, { 0.75, rgb(255, 90, 30) }, { 1, rgb(200, 20, 70) } })
	for i, p in M.CHANDELIER_FLAMES do
		local a = attT(body, f, u, "FxV7_Candle" .. i, p[1], p[2])
		-- СВЕЧИ: огоньки (свои периоды мерцания)
		breath(mkEmitter({ name = "L1_Candle" .. i, tex = TX.FireAnime, fb = "4x4", rate = 9, life = { 0.3, 0.4 },
			size = NS({ { 0, 0.03 }, { 0.35, 0.08 }, { 1, 0.02 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.25 }, { 1, 1 } }), col = flame,
			speed = { 0.02, 0.05 }, acc = V(0, 0.7, 0), rot = { -10, 10 }, le = 0.8, br = 1.5, z = -0.15 }, a), 0.37 + i * 0.06, 0.3, i)
		-- СВЕЧИ: капля воска набухает и падает
		thing({ name = "L2_Wax" .. i, tex = TX7.Wax, rate = 1.1, life = { 0.9, 1.1 }, size = NS({ { 0, 0 }, { 0.3, 0.05 }, { 0.85, 0.05 }, { 1, 0 } }),
			tr = OBJ, col = CS({ { 0, rgb(255, 248, 230) }, { 1, rgb(255, 225, 180) } }), speed = 0, acc = V(0, -0.7, 0), rot = { 175, 185 },
			le = 0.15, z = -0.05, full = i == 2 or i == 3 }, attT(body, f, u, "FxV7_Drip" .. i, p[1], p[2] - 0.05))
	end
	-- ХРУСТАЛЬ: подвески-призмы кружат у клинка и рожков, медленно вращаются (герой)
	thing({ name = "L3_Prisms", tex = TX7.Crystal, atlas = "2x2", rate = 4.5, life = { 1.6, 2 }, shape = "volume", size = POP(0.085),
		tr = NS({ { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } }), col = CS({ { 0, rgb(150, 215, 255) }, { 1, rgb(185, 130, 255) } }),
		speed = { 0.04, 0.08 }, spread = 180, drag = 0.6, acc = V(0, -0.08, 0), rot = { 0, 360 }, rs = { -70, 70 }, le = 0.2, br = 1.5, z = -0.3 }, bladeV)
	thing({ name = "L3_PrismsArms", tex = TX7.Crystal, atlas = "2x2", rate = 3, life = { 1.4, 1.8 }, shape = "volume", size = POP(0.075),
		tr = NS({ { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 170, 205) }, { 1, rgb(200, 150, 255) } }),
		speed = { 0.02, 0.05 }, spread = 180, acc = V(0, -0.15, 0), rot = { 0, 360 }, rs = { -60, 60 }, le = 0.35, br = 1.3, z = -0.2, full = true }, armsV)
	-- ХРУСТАЛЬ: радужные преломления (спектральные блики) на клинке
	mkEmitter({ name = "L4_Refraction", tex = TX7.Rainbow, rate = 3.5, life = { 0.6, 0.8 }, shape = "volume", size = TW(0.26),
		tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = W, rot = { -60, 60 }, rs = { -20, 20 }, le = 1, br = 1.6, z = 0.1 }, bladeV)
	glints(bladeV, "L4_Glint", CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(255, 235, 200) } }), 1.2, 0.08, { shape = "volume", life = { 0.9, 1.1 } })
	-- РУКОЯТЬ и ВЕСЬ НОЖ: золотая пыль оседает
	mkEmitter({ name = "L5_GoldDust", tex = TX.Specs, rate = 4, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.13 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 240, 180) }, { 1, rgb(255, 185, 80) } }),
		speed = { 0.01, 0.03 }, acc = V(0, -0.05, 0), le = 1, z = -0.2, lock = false }, hiltV)
	mkEmitter({ name = "L5_GoldDustArms", tex = TX.Specs, rate = 3, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.11 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 240, 180) }, { 1, rgb(255, 185, 80) } }),
		speed = { 0.01, 0.03 }, acc = V(0, -0.06, 0), le = 1, z = -0.2, lock = false, full = true }, armsV)
end

-- RIFT (Fang, разлом): осколки реальности и звёзды ЗАТЯГИВАЕТ в кольцо-гарду, клинок крошится осколками, вокруг плывут
-- светящиеся руны; тьма стекает в разлом. Ритм: раз в ~2.6 с разлом «вдыхает» — горсть осколков и рун.
R.Rift = function(body, f)
	local u = T(1.113)
	local cyan, violet = rgb(30, 255, 210), rgb(176, 76, 255)
	f:SetAttribute("Pulse", 2.6)
	local bladeV = zoneT(body, f, u, 0.01, 0.3, 0.12, 0.05, 0.62, "BladeVolume")
	local ringV = zoneT(body, f, u, 0, -0.1, 0.42, 0.12, 0.42, "RiftVolume")
	local whole = zoneT(body, f, u, 0, 0.05, 0.3, 0.06, 1.3, "KnifeVolume")
	-- ГАРДА: осколки реальности затягивает внутрь кольца, они кружатся и исчезают (герой)
	thing({ name = "L1_ShardPull", tex = TX7.RiftShard, atlas = "2x2", rate = 4.5, life = { 1, 1.2 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.03 }, { 0.2, 0.09 }, { 0.75, 0.07 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.15, 0 }, { 0.85, 0.1 }, { 1, 1 } }),
		col = W, speed = { 0.17, 0.22 }, rs = { -260, 260 }, le = 0.25, br = 1.5, z = -0.2 }, ringV)
	thing({ name = "L1_ShardGulp", tex = TX7.RiftShard, atlas = "2x2", ev = "pulse", n = { 3, 4 }, life = { 0.9, 1.1 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.04 }, { 0.2, 0.1 }, { 1, 0 } }), tr = NS({ { 0, 1 }, { 0.1, 0 }, { 1, 0.6 } }), col = W, speed = { 0.28, 0.35 },
		rs = { -400, 400 }, le = 0.25, z = -0.15, full = true }, ringV)
	-- КЛИНОК: от лезвия откалываются осколки и уплывают к разлому/в стороны
	thing({ name = "L2_ShardFlake", tex = TX7.RiftShard, atlas = "2x2", rate = 2, life = { 1.2, 1.5 }, shape = "volume", size = POP(0.06),
		tr = OBJ, col = W, speed = { 0.05, 0.1 }, spread = 180, drag = 0.5, rs = { -120, 120 }, le = 0.25, z = -0.1 }, bladeV)
	-- ВЕСЬ НОЖ: светящиеся руны проявляются, плывут и гаснут (Stravant runes, 16 знаков)
	thing({ name = "L3_Runes", tex = TX7.Runes, atlas = "4x4", rate = 2.5, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0.05 }, { 0.3, 0.08 }, { 1, 0.07 } }), tr = FADE, col = CS({ { 0, rgb(200, 255, 245) }, { 0.5, cyan }, { 1, violet } }),
		speed = { 0.02, 0.04 }, spread = 180, rot = { -15, 15 }, le = 1, br = 1.5, z = -0.25 }, whole)
	-- ГАРДА: звёзды и тьма стекают в разлом
	mkEmitter({ name = "L4_StarPull", tex = TX.Sparkle, rate = 4, life = { 0.8, 1 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.07 }, { 1, 0 } }), col = CS({ { 0, rgb(230, 255, 250) }, { 1, cyan } }), speed = { 0.18, 0.22 },
		rs = { -60, 60 }, le = 1, br = 1.5, z = -0.3 }, ringV)
	mkEmitter({ name = "L4_VoidPull", tex = TX.Smoke, fb = "4x4", rate = 4, life = { 1, 1.2 }, shape = "surface", inward = true,
		size = NS({ { 0, 0.1 }, { 0.5, 0.16 }, { 1, 0.03 } }), tr = NS({ { 0, 1 }, { 0.3, 0.45 }, { 0.8, 0.5 }, { 1, 1 } }),
		col = CS({ { 0, rgb(110, 60, 200) }, { 1, rgb(25, 12, 60) } }), speed = { 0.14, 0.17 }, rs = { -30, 30 }, le = 0.2, z = -0.5, full = true }, ringV)
end

-- LEGION (Fang, знамя легиона / «спарта»): угли и пепел битвы поднимаются, обрывки алого знамени срываются ветром,
-- золотые шлемы и щиты-призраки проступают за клинком, кружат лавровые ветви; раз в ~2.2 с — искры удара стали.
R.Legion = function(body, f)
	local u = T(1.113)
	local crimson, gold = rgb(255, 42, 60), rgb(255, 194, 30)
	f:SetAttribute("Pulse", 2.2)
	local bladeV = zoneT(body, f, u, -0.02, 0.33, 0.12, 0.05, 0.66, "BladeVolume")
	local hiltV = zoneT(body, f, u, -0.04, -0.45, 0.08, 0.05, 0.45, "HiltVolume")
	local shieldV = zoneT(body, f, u, -0.05, -0.09, 0.22, 0.06, 0.22, "ShieldVolume")
	local whole = zoneT(body, f, u, -0.03, 0.05, 0.3, 0.06, 1.3, "KnifeVolume")
	-- ЗА КЛИНКОМ: золотые шлемы и щиты медленно всплывают и тают (призраки легиона, герой)
	thing({ name = "L1_Relics", tex = TX7.Relics, atlas = "2x2", rate = 1.1, life = { 2, 2.4 }, shape = "volume", size = POP(0.15, 0.03),
		tr = GHOST, col = CS({ { 0, rgb(255, 240, 200) }, { 1, rgb(255, 210, 140) } }), speed = { 0.02, 0.04 }, acc = V(0, 0.08, 0), rot = { -12, 12 }, rs = { -10, 10 },
		le = 0.35, br = 1.2, z = -0.6 }, bladeV)
	-- ЩИТ-ГАРДА: обрывки алого знамени срываются и уносятся ветром, трепещут
	thing({ name = "L2_Banner", tex = TX7.Banner, atlas = "2x2", rate = 2.4, life = { 1.5, 1.9 }, shape = "volume", size = POP(0.085),
		tr = OBJ, col = W, speed = { 0.12, 0.22 }, spread = 70, drag = 1, acc = V(0.18, 0.05, 0), rot = { 0, 360 }, rs = { -160, 160 }, z = -0.15 }, shieldV)
	-- ВЕСЬ НОЖ: лавровые ветви кружат и опадают
	thing({ name = "L3_Laurel", tex = TX7.Laurel, rate = 2.2, life = { 1.6, 2 }, shape = "volume", size = POP(0.085),
		tr = OBJ, col = CS({ { 0, rgb(255, 245, 215) }, { 1, rgb(255, 225, 160) } }), speed = { 0.05, 0.1 }, spread = 180, drag = 0.8,
		acc = V(0.05, -0.08, 0), rot = { 0, 360 }, rs = { -90, 90 }, le = 0.15, z = -0.1 }, whole)
	-- КЛИНОК: угли битвы поднимаются
	mkEmitter({ name = "L4_Embers", tex = TX.Embers, rate = 8, life = { 0.9, 1.3 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 1, 0 } }), tr = SOFT, col = CS({ { 0, rgb(255, 230, 150) }, { 0.5, gold }, { 1, crimson } }),
		speed = { 0.03, 0.06 }, acc = V(0, 0.35, 0), rs = { -40, 40 }, le = 1, z = -0.15, lock = false }, bladeV)
	-- РУКОЯТЬ: тёплый пепел (не светится)
	mkEmitter({ name = "L5_Ash", tex = TX.Smoke, fb = "4x4", rate = 1.8, life = { 1.2, 1.5 }, shape = "volume",
		size = NS({ { 0, 0.05 }, { 0.5, 0.13 }, { 1, 0.2 } }), tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(150, 110, 90) }, { 1, rgb(70, 45, 40) } }), speed = 0.03, acc = V(0, 0.2, 0), rs = { -15, 15 }, le = 0, z = -0.45,
		lock = false, full = true }, hiltV)
	-- КЛИНОК: удар стали — горсть искр с кромки (по пульсу, без вспышки)
	mkEmitter({ name = "L6_Clash", tex = TX.Spark, ev = "pulse", n = { 6, 8 }, life = { 0.25, 0.4 }, size = NS({ { 0, 0.07 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 255, 235) }, { 0.4, gold }, { 1, rgb(255, 120, 40) } }),
		speed = { 1.2, 2 }, spread = 55, acc = V(0, -2.5, 0), drag = 2, orient = VP, le = 1, br = 2, z = -0.05, lock = false },
		attT(body, f, u, "FxV7_Clash", 0.04, 0.42, "tip"))
end

-- RAINBOW CRYSTAL (Twin Fang, 4 расцветки): v6 «почти норм» — оставлены гало, грани и спирали, усилены тематические объекты:
-- осколки кристалла в цвет расцветки кружат у сердца и откалываются от клинков, радужные преломления на гранях, блёстки.
M.PRISM_PAL = {
	AmethystFrost = { glow = rgb(160, 96, 255), gem = rgb(138, 58, 255), light = rgb(190, 235, 255) }, -- аметист + морозный лёд
	RoseOpal = { glow = rgb(255, 58, 168), gem = rgb(42, 232, 192), light = rgb(255, 225, 240) },
	Aurora = { glow = rgb(42, 240, 208), gem = rgb(138, 64, 255), light = rgb(220, 255, 245) },
	BlackOpal = { glow = rgb(255, 74, 200), gem = rgb(34, 200, 255), light = rgb(235, 230, 255) },
}
local function prism(body, f, pal)
	local u = T(0.901)
	local Wc = rgb(255, 255, 255)
	-- центр Body ≠ центр ножа: сердце/рукоять z −0.074, верхний клинок 0.226…0.734, нижний −0.374…−0.734 (assemble 23.11)
	local blades = { zoneT(body, f, u, 0, 0.48, 0.09, 0.04, 0.5, "BladeVolume"), zoneT(body, f, u, 0, -0.555, 0.09, 0.04, 0.36, "BladeVolumeB") }
	local hiltV = zoneT(body, f, u, 0, -0.074, 0.08, 0.05, 0.36, "HiltVolume")
	local rainbow = CS({ { 0, pal.light }, { 0.5, pal.glow }, { 1, pal.gem } })
	for i, bv in blades do
		breath(halo(bv, "L1_PrismHalo" .. i, rainbow, i == 1 and 0.32 or 0.26, 0.82, 2.2), 2.8, 0.3, (i - 1) * math.pi)
		glints(bv, "L2_FacetA" .. i, CS({ { 0, Wc }, { 1, pal.light } }), 3, 0.1) -- v7: без игл (на кадре читались как вспышки)
		-- v7: радужные преломления на гранях
		mkEmitter({ name = "L2_Refraction" .. i, tex = TX7.Rainbow, rate = 2, life = { 0.6, 0.8 }, shape = "volume", size = TW(0.19),
			tr = NS({ { 0, 0 }, { 1, 0.3 } }), col = W, rot = { -60, 60 }, rs = { -20, 20 }, le = 1, br = 1.6, z = 0.2, full = i == 2 }, bv)
		-- v7: осколки кристалла в цвет расцветки откалываются от клинка
		thing({ name = "L3_Chips" .. i, tex = TX7.Crystal, atlas = "2x2", rate = 3, life = { 1.1, 1.4 }, shape = "volume", size = POP(0.085),
			tr = OBJ, col = CS({ { 0, pal.light }, { 0.5, pal.glow }, { 1, pal.gem } }), speed = { 0.08, 0.14 }, spread = 180, drag = 0.8, acc = V(0, -0.15, 0),
			rot = { 0, 360 }, rs = { -150, 150 }, le = 0.15, br = 1.5, z = -0.25, full = i == 2 }, bv)
	end
	ribbonT(body, f, u, "L4_PrismA", -0.734, 0.734, { r = 0.09, spd = 0.6, turns = 2.2, taper = 0.2 },
		CS({ { 0, pal.glow }, { 0.5, pal.light }, { 1, pal.gem } }), 0.04, 0.5)
	-- СЕРДЦЕ: крупные осколки кристалла медленно кружат вокруг и отплывают (v6 IceShard → свои кристаллы в цвет)
	thing({ name = "L5_HeartShards", tex = TX7.Crystal, atlas = "2x2", rate = 3.5, life = { 1.4, 1.8 }, size = POP(0.1),
		tr = OBJ, col = CS({ { 0, pal.light }, { 0.4, pal.glow }, { 1, pal.gem } }), speed = { 0.1, 0.16 }, spread = 180, drag = 1,
		rot = { 0, 360 }, rs = { -60, 60 }, le = 0.15, br = 1.5, z = -0.3 }, attT(body, f, u, "FxV7_Heart", 0, -0.074))
	-- РУКОЯТЬ: блёстки цвета расцветки
	for i, c in { pal.glow, pal.gem } do
		mkEmitter({ name = "L6_Glitter" .. i, tex = TX.Sparkle, rate = 2.5, life = { 0.5, 0.8 }, shape = "volume",
			size = NS({ { 0, 0 }, { 0.3, 0.06 }, { 1, 0 } }), col = ColorSequence.new(c), rs = { -90, 90 }, le = 1, z = 0.05 }, hiltV)
	end
end
for n, pal in M.PRISM_PAL do R["Prism_" .. n] = function(body, f) prism(body, f, pal) end end

-- FROST DEMON (Dragon, ледяной демон): снежинки кружат и падают, ледяные осколки откалываются, морозный пар стекает
-- с клинка; на рогах — фиолетовые демонические руны всплывают над холодным пламенем.
R.FrostDemon = function(body, f)
	local u = T(1.041)
	local ice, violet = rgb(46, 216, 255), rgb(200, 60, 255)
	local bladeV = zoneT(body, f, u, 0, 0.35, 0.14, 0.05, 0.6, "BladeVolume")
	local hornV = zoneT(body, f, u, 0, 0, 0.46, 0.05, 0.16, "HornVolume")
	local whole = zoneT(body, f, u, 0, 0.1, 0.34, 0.06, 1.2, "KnifeVolume")
	-- ВЕСЬ НОЖ: снежинки (герой) — разного размера, медленно вращаются и опускаются
	thing({ name = "L1_Snow", tex = TX7.Snowflake, rate = 6, life = { 1.6, 2 }, shape = "volume",
		size = NS({ { 0, 0, 0 }, { 0.15, 0.065, 0.025 }, { 0.85, 0.06, 0.025 }, { 1, 0, 0 } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }),
		col = CS({ { 0, rgb(235, 250, 255) }, { 1, rgb(150, 225, 255) } }), speed = { 0.02, 0.05 }, spread = 180, acc = V(0, -0.14, 0),
		rot = { 0, 360 }, rs = { -45, 45 }, le = 0.9, br = 1.8, z = -0.2 }, whole)
	-- КЛИНОК: ледяные осколки откалываются и падают
	thing({ name = "L2_IceChips", tex = TX7.Crystal, atlas = "2x2", rate = 3, life = { 0.9, 1.2 }, shape = "volume", size = POP(0.065),
		tr = OBJ, col = CS({ { 0, rgb(235, 250, 255) }, { 1, rgb(120, 220, 255) } }), speed = { 0.1, 0.18 }, spread = 180, drag = 1,
		acc = V(0, -0.6, 0), rot = { 0, 360 }, rs = { -240, 240 }, le = 0.35, br = 1.2, z = -0.1 }, bladeV)
	-- КЛИНОК: морозный пар стекает вниз (не светится сильно)
	breath(mkEmitter({ name = "L3_FrostVapor", tex = TX.SmokeSoft, fb = "4x4", rate = 3, life = { 1.3, 1.6 }, shape = "volume",
		size = NS({ { 0, 0.08 }, { 1, 0.22 } }), tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
		col = CS({ { 0, rgb(245, 252, 255) }, { 1, rgb(160, 220, 255) } }), speed = 0.02, acc = V(0, -0.22, 0), rs = { -12, 12 },
		le = 0.3, z = -0.45, lock = false }, bladeV), 3, 0.25)
	-- РОГА: холодное демоническое пламя (меньше, чем в v6) + фиолетовые руны всплывают
	breath(tongues(hornV, "L4_DemonFire", CS({ { 0, rgb(250, 225, 255) }, { 0.35, rgb(220, 120, 255) }, { 0.75, violet }, { 1, rgb(60, 10, 110) } }),
		10, 0.09, { life = { 0.35, 0.5 }, le = 0.6, up = 0.6 }), 2.8, 0.3, math.pi)
	thing({ name = "L5_DemonRunes", tex = TX7.Runes, atlas = "4x4", rate = 3, life = { 1.2, 1.6 }, shape = "volume",
		size = NS({ { 0, 0.05 }, { 0.3, 0.095 }, { 1, 0.08 } }), tr = FADE, col = CS({ { 0, rgb(240, 200, 255) }, { 0.5, violet }, { 1, rgb(120, 30, 200) } }),
		speed = { 0.03, 0.05 }, acc = V(0, 0.2, 0), rot = { -15, 15 }, le = 1, br = 1.6, z = -0.2 }, hornV)
end

-- SUGAR RUSH (Dragon, леденец): конфеты в фантиках и леденцы кувыркаются и разлетаются от клинка, мармеладные мишки
-- выпрыгивают из леденца-гарды, посыпка сыплется, сердечки всплывают, сладкая дымка. Ритм: раз в ~1.8 с «сахарный залп».
R.SugarRush = function(body, f)
	local u = T(1.041)
	f:SetAttribute("Pulse", 1.8)
	local bladeV = zoneT(body, f, u, 0, 0.39, 0.1, 0.05, 0.5, "BladeVolume")
	local lollyV = zoneT(body, f, u, 0, -0.022, 0.3, 0.06, 0.3, "LollyVolume")
	local hiltV = zoneT(body, f, u, 0, -0.42, 0.07, 0.05, 0.42, "HiltVolume")
	local sweetV = zoneT(body, f, u, 0, 0.2, 0.2, 0.05, 0.9, "SweetVolume")
	-- КЛИНОК: конфеты в фантиках и леденцы кувыркаются и разлетаются (герой)
	thing({ name = "L1_Candies", tex = TX7.Sweets, atlas = "2x2", rate = 4.5, life = { 1.3, 1.7 }, shape = "volume", size = POP(0.085),
		tr = OBJ, col = W, speed = { 0.18, 0.3 }, spread = 180, drag = 1.2, acc = V(0, -0.25, 0), rot = { 0, 360 }, rs = { -220, 220 },
		le = 0.05, z = -0.35 }, sweetV)
	-- ЛЕДЕНЕЦ-ГАРДА: «сахарный залп» — горсть конфет выстреливает в стороны
	thing({ name = "L1_CandyBurst", tex = TX7.Sweets, atlas = "2x2", ev = "pulse", n = { 3, 4 }, life = { 1.1, 1.4 }, shape = "volume",
		size = POP(0.08), tr = OBJ, col = W, speed = { 0.45, 0.65 }, spread = 180, drag = 2.4, acc = V(0, -0.35, 0), rot = { 0, 360 },
		rs = { -320, 320 }, le = 0.05, z = -0.3 }, lollyV)
	-- ЛЕДЕНЕЦ: мармеладные мишки выпрыгивают и падают
	thing({ name = "L2_Gummies", tex = TX7.Gummy, atlas = "2x2", rate = 2.2, life = { 1.2, 1.5 }, shape = "volume", size = POP(0.075),
		tr = OBJ, col = W, speed = { 0.25, 0.35 }, spread = 60, drag = 0.8, acc = V(0, -0.7, 0), rot = { -30, 30 }, rs = { -160, 160 },
		le = 0.1, z = -0.35 }, lollyV)
	-- ВЕСЬ КЛИНОК: посыпка кувыркается и сыплется
	thing({ name = "L3_Sprinkles", tex = TX7.Sprinkles, atlas = "2x2", rate = 9, life = { 1, 1.3 }, shape = "volume", size = POP(0.038),
		tr = OBJ, col = W, speed = { 0.06, 0.14 }, spread = 180, drag = 1, acc = V(0, -0.4, 0), rot = { 0, 360 }, rs = { -400, 400 },
		le = 0.1, z = -0.05 }, sweetV)
	-- РУКОЯТЬ/ЛЕДЕНЕЦ: сердечки всплывают
	mkEmitter({ name = "L4_Hearts", tex = TX7.Heart, rate = 2, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0 }, { 0.2, 0.065 }, { 1, 0.045 } }), tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 165, 215) } }), speed = { 0.02, 0.05 }, spread = 40, acc = V(0, 0.22, 0),
		rot = { -20, 20 }, rs = { -25, 25 }, le = 0.7, br = 2, z = -0.1, lock = false }, hiltV)
	-- ПОЗАДИ: сладкая дымка розовый → мята
	breath(mkEmitter({ name = "L5_SweetHaze", tex = TX.SmokeSoft, fb = "4x4", rate = 2.2, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0.12 }, { 1, 0.26 } }), tr = NS({ { 0, 1 }, { 0.35, 0.62 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 190, 230) }, { 1, rgb(190, 255, 235) } }), speed = 0.02, le = 0.45, z = -0.5, lock = false, full = true }, sweetV), 2.4, 0.3)
end

-- BOO (Dragon, призрак): маленькие призраки вылетают из клинка, всплывают, покачиваются и тают; раз в ~2.8 с из головы
-- выскакивает «BOO!»; капает эктоплазма; вокруг ножа бродят 2 блуждающих огонька с хвостами.
R.Boo = function(body, f)
	local u = T(1.0415)
	local lav, cyan = rgb(168, 108, 255), rgb(60, 242, 255)
	f:SetAttribute("Pulse", 2.8)
	local bladeV = zoneT(body, f, u, 0, 0.36, 0.12, 0.05, 0.6, "BladeVolume")
	local headV = zoneT(body, f, u, 0, -0.02, 0.22, 0.06, 0.26, "HeadVolume")
	-- КЛИНОК и ГОЛОВА: призрачки всплывают и тают (герой)
	thing({ name = "L1_Ghosts", tex = TX7.Ghosts, atlas = "2x2", rate = 1.7, life = { 2, 2.4 }, shape = "volume",
		size = NS({ { 0, 0.03 }, { 0.2, 0.095 }, { 1, 0.085 } }), tr = GHOST, col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(220, 205, 255) } }),
		speed = { 0.04, 0.08 }, spread = 50, acc = V(0, 0.13, 0), rot = { -14, 14 }, rs = { -18, 18 }, le = 0.35, br = 1.2, z = -0.4 }, bladeV)
	thing({ name = "L1_GhostsHead", tex = TX7.Ghosts, atlas = "2x2", rate = 0.8, life = { 1.8, 2.2 }, shape = "volume",
		size = NS({ { 0, 0.03 }, { 0.2, 0.085 }, { 1, 0.075 } }), tr = GHOST, col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(205, 245, 255) } }),
		speed = { 0.05, 0.09 }, spread = 60, acc = V(0, 0.12, 0), rot = { -14, 14 }, rs = { -18, 18 }, le = 0.35, z = -0.4, full = true }, headV)
	-- ГОЛОВА: «BOO!» выскакивает (по пульсу), подпрыгивает и тает
	thing({ name = "L2_Boo", tex = TX7.Boo, ev = "pulse", n = { 1, 1 }, life = { 1.1, 1.3 },
		size = NS({ { 0, 0 }, { 0.12, 0.13 }, { 0.22, 0.105 }, { 0.8, 0.11 }, { 1, 0.09 } }), tr = NS({ { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(230, 215, 255) } }), speed = { 0.12, 0.16 }, spread = 25, drag = 2, rot = { -12, 12 },
		le = 0.15, z = 0.05 }, attT(body, f, u, "FxV7_BooMouth", 0.1, 0.02))
	-- ГОЛОВА: эктоплазма капает
	thing({ name = "L3_Ecto", tex = TX7.Ecto, rate = 1.6, life = { 0.8, 1 }, shape = "volume", size = POP(0.045),
		tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(225, 255, 250) }, { 1, rgb(180, 160, 255) } }), speed = 0,
		acc = V(0, -1, 0), rot = { -10, 10 }, le = 0.5, br = 1.2, z = -0.05 }, headV)
	-- ВОКРУГ НОЖА: 2 блуждающих огонька (призрачное пламя, не шар) бродят по орбитам, за ними тает хвост
	for i, c in { CS({ { 0, rgb(230, 255, 255) }, { 1, cyan } }), CS({ { 0, rgb(240, 225, 255) }, { 1, lav } }) } do
		local a = orbitAtt(body, f, "FxV7_Wisp" .. i, { r = 0.2, w = i == 1 and 1.1 or -0.8, ph = (i - 1) * math.pi, z = 0.1,
			za = 0.32, zf = i == 1 and 0.7 or 0.9, ell = 0.75, ra = 0.05, rf = 1.7 })
		mkEmitter({ name = "L4_Wisp" .. i, tex = TX.FireAnime, fb = "4x4", rate = 14, life = { 0.4, 0.5 }, size = NS({ { 0, 0.05 }, { 0.3, 0.055 }, { 1, 0 } }),
			tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), col = c, acc = V(0, 0.4, 0), rot = { -10, 10 }, le = 0.9, br = 1.5, z = -0.1, lock = false, full = i == 2 }, a)
	end
	-- ПОЗАДИ: лавандовая призрачная дымка
	breath(mkEmitter({ name = "L5_GhostMist", tex = TX.SmokeSoft, fb = "4x4", rate = 2, life = { 1.4, 1.8 }, shape = "volume",
		size = NS({ { 0, 0.1 }, { 1, 0.24 } }), tr = NS({ { 0, 1 }, { 0.35, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(225, 210, 255) }, { 1, lav } }), speed = 0.02, acc = V(0, 0.08, 0), le = 0.5, z = -0.5, lock = false, full = true }, bladeV), 2.6, 0.3)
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
		if f:GetAttribute("Mythic") then Mythic.destroy(f) end -- вернуть цвета/бубенцы, убрать детали эффекта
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
	if Mythic.has(name) then -- Mythic со своей механикой (KnifeFxMythic): строится и живёт в своём step
		M.clear(knife)
		local mb = knife:FindFirstChild("Body"); assert(mb, "KnifeFxV5: no Body")
		local mf = Instance.new("Folder")
		mf.Name = FOLDER
		mf:SetAttribute("Variant", name)
		if opts.lite then mf:SetAttribute("Lite", true) end
		mf.Parent = mb
		Mythic.build(mb, mf, name, opts.lite == true)
		return mf
	end
	if Zones.has(name) then -- зонные эффекты (KnifeFxZones): свой масштаб по Body.Size.Z, Rate по зонам
		M.clear(knife)
		local zb = knife:FindFirstChild("Body"); assert(zb, "KnifeFxV5: no Body")
		local zf = Instance.new("Folder")
		zf.Name = FOLDER
		zf:SetAttribute("Variant", name)
		if opts.lite then zf:SetAttribute("Lite", true) end
		zf:SetAttribute("FxScale", Zones.build(zb, zf, name, opts.lite))
		zf.Parent = zb
		return zf
	end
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
	if f:GetAttribute("Mythic") then return Mythic.run(knife, f) end
	local s = f:GetAttribute("FxScale") or 1
	local P, A = f:GetAttribute("Pulse") or 1.5, f:GetAttribute("Accent") or 3.5
	local orbit, ring, beams, evEm = {}, {}, {}, { pulse = {}, accent = {} }
	for _, r in f:GetChildren() do
		local a = r.Name == "AttRef" and r.Value
		if a and a:GetAttribute("Orbit") then table.insert(orbit, a) end
		if a and a:GetAttribute("RingI") then table.insert(ring, a) end
	end
	local breathers = {}
	local waves, noJump, prevU, reEnable = {}, {}, {}, {} -- v6r2: волновые Beam; Trail без линии на перескоке спирали
	for _, d in allItems(f) do
		if d:IsA("ParticleEmitter") and d:GetAttribute("Breath") then table.insert(breathers, d) end
		if d:IsA("Beam") then table.insert(d:GetAttribute("Wave") and waves or beams, d) end
		if d:IsA("Trail") and d:GetAttribute("NoJump") and d.Attachment0 then noJump[d.Attachment0] = d end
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
		for tr, at in reEnable do
			if t >= at then reEnable[tr] = nil; if tr.Parent then tr:Clear(); tr.Enabled = true end end
		end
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
				local tr = noJump[a]
				if tr then -- перескок острие → навершие: Trail на кадр выключен, прямой линии через нож нет
					if prevU[a] and u < prevU[a] and tr.Enabled then tr.Enabled = false; reEnable[tr] = t + 0.1 end
					prevU[a] = u
				end
				a.Position = V(math.cos(th) * r, math.sin(th) * r, z) * s
				continue
			end
			local th = t * a:GetAttribute("O_W") + a:GetAttribute("O_Ph") + a:GetAttribute("O_Dth")
			local r = a:GetAttribute("O_R") + a:GetAttribute("O_RA") * math.sin(t * a:GetAttribute("O_RF") + a:GetAttribute("O_Ph"))
			local z = a:GetAttribute("O_Z") + a:GetAttribute("O_ZA") * math.sin(t * a:GetAttribute("O_ZF") + a:GetAttribute("O_Ph"))
			a.Position = V(math.cos(th) * r, math.sin(th) * r * a:GetAttribute("O_Ell"), z) * s
		end
		-- волновые ленты (v6r2): бегущая S-волна (CurveSize) + закрутка оси аттачей вокруг ножа
		for _, b in waves do
			local a0, a1 = b.Attachment0, b.Attachment1
			if a0 and a1 then
				local w = t * b:GetAttribute("WaveF") + b:GetAttribute("WavePh")
				local amp = b:GetAttribute("Wave") * s
				b.CurveSize0 = amp * math.sin(w)
				b.CurveSize1 = amp * math.sin(w + (b:GetAttribute("WaveK") or 2.2))
				local th = t * (b:GetAttribute("WaveTw") or 0) + b:GetAttribute("WavePh")
				local rot = CFrame.Angles(0, 0, 0.6 * math.sin(th)) -- ось качается ±35°: волна «дышит» в 3D, но остаётся в плоскости ножа
				a0.CFrame = CFrame.new(a0.Position) * rot
				a1.CFrame = CFrame.new(a1.Position) * rot
			end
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
