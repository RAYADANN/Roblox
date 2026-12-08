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
