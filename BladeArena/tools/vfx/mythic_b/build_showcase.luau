-- vfx-mythicB: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicB_v1 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicBFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py).
-- Запуск эффекта: _G.MBDriver = require(workspace.VFX_Showcase.MythicB_v1.PreviewDriver:Clone()); _G.MBDriver.start(workspace.VFX_Showcase.MythicB_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicBFx v2 (vfx-mythicB, 24.11.2026): Mythic-эффекты для Hunter «Vampire», «Honeyhunter», «Antler»,
-- RoyalStiletto «Gargoyle», Fang «SpiderQueen». В игре НЕ включён.
-- v2 (после фидбека Daniil по группе A «все одинаковые, один шаблон перекрашен»): у КАЖДОГО ножа своя фирменная механика,
-- своя техника и движение, а не цвет. Частицы 4n (пыль/блики на ноже) — только тонкая подложка.
--   Vampire     — СТАЯ: летучие мыши (BillboardGui) летают по орбитам вокруг клинка, при броске разлетаются (M.burst) и
--                 собираются снова; с острия набухают и падают с гравитацией капли крови (свой расчёт падения).
--   Honeyhunter — ВОСЬМЁРКИ: пчёлы летают по восьмёрке (лемниската) со светящимся следом (Trail); мёд тянется НИТЬЮ (Beam)
--                 от сот и капает (H2) или стекает вытягивающимися каплями (Squash, H1).
--   Antler      — ПРОРАСТАНИЕ: по рогам растут светящиеся лозы (Beam-сегменты с фронтом роста), на узлах вспыхивают руны и
--                 мох, вокруг блуждают светлячки (шум), падают листья.
--   Gargoyle    — СЕРДЦЕБИЕНИЕ ЛАВЫ: Neon-клоны трещин/глаз пульсируют двойным ударом сердца, свет PointLight в такт,
--                 на ударе кольцо-волна и откалываются камни, сыплется каменная пыль.
--   SpiderQueen — НИТИ: паутинки (Beam) выстреливают и натягиваются между точками ножа, провисают и рвутся; паучки ползают
--                 по клинку; королева спускается с острия на нити (S2).
-- Зоны сняты с НАСТОЯЩЕЙ геометрии каждого скина (EditableMesh, measure_zones.luau). Всё в body-space × k (k = Body.Size.Z/REFZ).
-- API: st = build(body, "V1".."S2", { lite = bool, demo = bool }); step(st, t, dt) каждый Heartbeat; burst(st) — бросок
-- (разлёт стаи/пчёл/паучков); destroy(st); budget(st) — частицы (спрайты/лучи считаются отдельно: st.nSprites, st.nBeams).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), Glow = id(1075864321), SmokeSoft = id(14006773822),
	Runes = id(10713705343), Ring = id(1084952073),
	VampireA = id(98340833090719), HoneyA = id(131396164476269), AntlerA = id(97244205690022), GargoyleA = id(133121827224192), SpiderA = id(132337878093155),
	Drop = id(78048928045448), Petal = id(86258419356560), Heart = id(74417737338057), Hex = id(70994472356227), HoneyDrop = id(88671823612537), Flower = id(134080886371627),
	Leaf2 = id(78659613279201), Seed = id(131988699078121), Fairy = id(93063002537705), StoneBat = id(73835037132130), Ember = id(133618901661960), Web = id(77526427105318),
	Venom = id(90992403200206), Bubble = id(131411046495366),
	FFBlood = id(112720026248761), FFHoney = id(139741791165221), FFLeaf = id(102349968504758), FFStone = id(71097193259735), FFWeb = id(84181573307205),
}
local CELL0 = { Vector2.new(0, 0), Vector2.new(256, 256) } -- ячейка 0 атласа 512×512 (ImageRect)
M.LITE = 0.35
M.DENS = 1.2
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()
local TAU = math.pi * 2
local function scaleNS(ns, m)
	local k = {}
	for _, p in ns.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * m, p.Envelope * m)) end
	return NumberSequence.new(k)
end
local function sm01(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
-- ЗОНЫ: body-space, натуральный масштаб скина (Body.Size.Z = REFZ). {x,y,z, sx,sy,sz}. Острие = +Z, рукоять = −Z, плоскость клинка = XZ.
local Z = {
	Vampire = { REFZ = 1.3204,
		Glow = {{0.021,-0.029,-0.330,0.063,0.049,0.020},{-0.011,0.007,-0.330,0.038,0.067,0.020},{0.031,0.025,-0.330,0.054,0.059,0.020},{0.012,0.003,0.098,0.020,0.093,0.064},{0.011,-0.001,0.160,0.020,0.095,0.062},{0.012,-0.010,0.227,0.020,0.088,0.073},{0.012,0.007,0.293,0.020,0.090,0.073},{0.011,-0.001,0.368,0.020,0.094,0.071}},
		Gem = {{0.016,-0.048,-0.596,0.020,0.020,0.020},{0.017,0.048,-0.596,0.020,0.020,0.020},{-0.129,0.011,0.002,0.020,0.020,0.020},{-0.117,0.010,0.002,0.020,0.020,0.020},{-0.123,-0.011,0.002,0.024,0.020,0.020}},
		Heart = {{0.029,0.001,-0.056,0.070,0.185,0.080}},
		Cape = {{-0.073,-0.000,-0.092,0.093,0.064,0.090},{0.102,0.001,-0.090,0.092,0.064,0.090},{0.189,0.000,-0.072,0.094,0.064,0.077},{-0.163,0.002,-0.071,0.090,0.063,0.076}},
		Bats = {{0.143,0.033,0.145,0.026,0.020,0.053},{0.150,0.035,0.198,0.038,0.020,0.057},{-0.115,-0.035,0.230,0.032,0.020,0.091}},
		Body = {{0.011,0.009,-0.626,0.103,0.116,0.086},{0.015,0.002,-0.531,0.103,0.112,0.088},{0.010,0.005,-0.434,0.076,0.101,0.094},{0.017,0.003,-0.347,0.085,0.098,0.084},{0.017,-0.003,-0.260,0.080,0.105,0.094},{0.017,-0.007,-0.169,0.086,0.089,0.092},{0.011,0.034,-0.103,0.091,0.045,0.087},{-0.005,-0.033,-0.086,0.089,0.048,0.083},{0.071,0.002,-0.068,0.049,0.108,0.088},{-0.040,0.002,-0.006,0.071,0.085,0.120},{0.031,0.004,0.001,0.075,0.105,0.075},{0.016,0.000,0.145,0.111,0.078,0.138},{0.013,-0.001,0.295,0.117,0.074,0.154},{0.016,0.002,0.481,0.090,0.058,0.231}},
	},
	Honeyhunter = { REFZ = 1.2659,
		Glow = {{-0.034,0.005,-0.549,0.020,0.201,0.020},{-0.019,0.001,-0.329,0.045,0.083,0.020},{0.022,-0.000,-0.328,0.040,0.082,0.020},{-0.089,-0.005,-0.085,0.026,0.100,0.027},{0.066,-0.030,-0.047,0.081,0.020,0.047},{0.071,0.030,-0.046,0.079,0.020,0.051},{0.001,0.027,-0.014,0.050,0.020,0.085},{-0.000,-0.027,-0.014,0.051,0.020,0.080},{-0.011,0.003,0.088,0.041,0.089,0.110},{0.006,-0.004,0.272,0.020,0.086,0.117}},
		Gem = {{-0.000,-0.001,-0.086,0.028,0.124,0.029}},
		Drop = {{-0.137,-0.000,-0.038,0.056,0.042,0.037}},
		Bees = {{0.059,0.103,-0.599,0.039,0.055,0.066},{-0.118,-0.000,-0.570,0.057,0.029,0.067},{0.059,-0.103,-0.540,0.041,0.052,0.066}},
		Body = {{0.003,-0.002,-0.580,0.109,0.124,0.072},{-0.006,-0.001,-0.506,0.087,0.103,0.094},{0.000,-0.003,-0.375,0.093,0.099,0.114},{0.000,0.004,-0.257,0.087,0.102,0.122},{0.006,-0.006,-0.133,0.077,0.077,0.079},{-0.067,0.003,-0.096,0.082,0.079,0.061},{0.073,0.002,-0.083,0.087,0.077,0.063},{-0.077,0.002,-0.034,0.067,0.076,0.064},{0.001,-0.001,-0.032,0.061,0.078,0.072},{0.078,0.004,-0.025,0.076,0.074,0.058},{0.002,0.003,0.070,0.100,0.076,0.099},{0.005,0.005,0.180,0.115,0.072,0.129},{-0.000,0.001,0.332,0.127,0.072,0.147},{0.008,0.001,0.488,0.093,0.048,0.183}},
	},
	Antler = { REFZ = 1.2708,
		Fireflies = {{0.065,0.112,0.187,0.037,0.060,0.048},{-0.129,-0.000,0.234,0.066,0.020,0.049},{0.065,-0.113,0.292,0.038,0.059,0.049}},
		Glow = {{-0.003,0.021,-0.327,0.080,0.044,0.020},{0.002,-0.021,-0.327,0.076,0.043,0.020},{-0.002,-0.015,-0.096,0.059,0.046,0.025},{-0.001,0.025,-0.079,0.063,0.032,0.060},{0.002,-0.015,-0.063,0.062,0.047,0.028},{-0.014,-0.003,0.080,0.020,0.086,0.101},{-0.014,0.001,0.191,0.020,0.088,0.111},{-0.014,-0.000,0.311,0.020,0.087,0.115}},
		Gem = {{-0.000,-0.000,-0.079,0.033,0.147,0.034}},
		Body = {{-0.001,0.001,-0.547,0.088,0.099,0.110},{-0.000,-0.006,-0.449,0.090,0.097,0.106},{0.002,-0.000,-0.326,0.089,0.085,0.088},{0.003,0.007,-0.218,0.083,0.098,0.101},{-0.009,-0.001,-0.122,0.069,0.083,0.067},{0.032,0.006,-0.060,0.081,0.075,0.068},{-0.065,-0.001,-0.043,0.110,0.066,0.088},{0.065,-0.001,-0.008,0.132,0.073,0.099},{-0.176,0.002,0.024,0.081,0.066,0.141},{0.183,0.005,0.031,0.084,0.062,0.152},{0.004,-0.004,0.094,0.105,0.075,0.111},{0.003,0.002,0.213,0.116,0.076,0.115},{0.001,0.002,0.342,0.129,0.069,0.138},{0.006,0.000,0.499,0.097,0.045,0.174}},
	},
	Gargoyle = { REFZ = 1.4041,
		Eyes = {{-0.005,-0.001,-0.006,0.026,0.179,0.045}},
		Glow = {{-0.042,-0.022,-0.659,0.055,0.047,0.020},{-0.049,0.025,-0.659,0.059,0.035,0.020},{-0.081,-0.005,-0.659,0.034,0.061,0.020},{-0.050,-0.048,-0.130,0.075,0.020,0.068},{-0.053,0.045,-0.126,0.074,0.020,0.070},{-0.054,-0.003,0.091,0.020,0.089,0.096},{-0.054,-0.000,0.184,0.020,0.080,0.093},{-0.054,-0.002,0.277,0.020,0.073,0.099},{-0.055,0.001,0.383,0.020,0.062,0.109},{-0.054,-0.005,0.502,0.020,0.048,0.132}},
		Wings = {{-0.158,-0.001,-0.129,0.102,0.047,0.105},{-0.262,-0.001,-0.106,0.115,0.052,0.106},{0.052,-0.001,-0.129,0.110,0.048,0.099},{0.167,-0.001,-0.112,0.126,0.053,0.115}},
		Body = {{-0.051,0.008,-0.636,0.078,0.085,0.090},{-0.053,-0.015,-0.592,0.080,0.077,0.064},{-0.055,-0.007,-0.497,0.082,0.121,0.101},{-0.055,0.007,-0.401,0.086,0.101,0.084},{-0.060,-0.013,-0.299,0.088,0.104,0.106},{-0.056,0.004,-0.202,0.096,0.101,0.071},{-0.091,-0.009,-0.136,0.082,0.125,0.085},{0.018,-0.025,-0.085,0.101,0.081,0.111},{-0.052,0.020,-0.077,0.100,0.082,0.092},{0.059,0.007,-0.010,0.134,0.118,0.079},{-0.099,-0.001,0.015,0.080,0.096,0.097},{-0.030,-0.003,0.062,0.084,0.092,0.121},{-0.056,-0.003,0.230,0.056,0.066,0.203},{-0.054,-0.002,0.458,0.040,0.042,0.289}},
	},
	SpiderQueen = { REFZ = 1.2267,
		Web = {{-0.005,-0.000,-0.667,0.112,0.038,0.113}},
		Glow = {{-0.011,0.032,-0.421,0.064,0.048,0.020},{-0.018,-0.029,-0.421,0.056,0.054,0.020},{0.024,-0.004,-0.420,0.038,0.065,0.020},{-0.004,-0.002,-0.040,0.050,0.089,0.065},{-0.005,-0.003,0.029,0.063,0.090,0.061},{-0.015,0.006,0.088,0.071,0.088,0.058},{-0.008,-0.007,0.139,0.076,0.088,0.059},{-0.017,0.003,0.212,0.059,0.090,0.077},{-0.027,-0.002,0.287,0.041,0.087,0.081},{-0.039,0.001,0.392,0.020,0.062,0.096}},
		Gem = {{0.002,-0.058,-0.123,0.085,0.020,0.038},{0.001,0.058,-0.122,0.085,0.020,0.039},{-0.005,0.047,-0.031,0.056,0.020,0.032},{-0.003,-0.047,-0.031,0.055,0.020,0.027},{-0.035,-0.000,0.216,0.020,0.086,0.213}},
		Legs = {{-0.090,-0.000,-0.133,0.128,0.034,0.096},{-0.118,-0.000,-0.052,0.114,0.029,0.092},{-0.104,0.000,0.061,0.063,0.021,0.156},{0.057,-0.001,-0.117,0.061,0.036,0.126},{0.128,-0.000,-0.107,0.072,0.026,0.143},{0.103,-0.000,0.031,0.080,0.024,0.182}},
		Body = {{-0.003,-0.001,-0.583,0.086,0.096,0.070},{-0.008,0.017,-0.509,0.079,0.095,0.078},{0.003,-0.026,-0.438,0.081,0.059,0.075},{-0.008,0.024,-0.405,0.084,0.060,0.081},{0.003,-0.011,-0.348,0.089,0.088,0.069},{-0.009,0.007,-0.285,0.087,0.102,0.069},{-0.010,-0.027,-0.204,0.094,0.068,0.072},{-0.003,0.031,-0.198,0.100,0.058,0.079},{0.045,-0.014,-0.102,0.073,0.132,0.095},{-0.045,-0.003,-0.094,0.066,0.121,0.096},{0.001,0.003,-0.023,0.103,0.090,0.095},{0.004,0.000,0.114,0.139,0.073,0.142},{-0.012,0.000,0.260,0.100,0.076,0.144},{-0.035,0.001,0.432,0.071,0.041,0.229}},
	},
}
M.ZONES = Z
local TIP = { Vampire = V3(-0.005, 0, 0.66), Honeyhunter = V3(-0.02, 0, 0.633), Antler = V3(-0.02, 0, 0.635), Gargoyle = V3(-0.054, 0, 0.702), SpiderQueen = V3(-0.068, 0, 0.613) }
local KN = { V = "Vampire", H = "Honeyhunter", A = "Antler", G = "Gargoyle", S = "SpiderQueen" }
M.KNIFE = KN
local function pick(st, list, cond, grow)
	local k, g = st.k, grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * k * g
			table.insert(zl, { cf = CFrame.new(r[1] * k, r[2] * k, r[3] * k), size = size, w = size.X * size.Z + size.Y * size.Z, z = r[3] * k, x = r[1] * k })
		end
	end
	return zl
end
local function cat(...) local t = {} for _, l in { ... } do for _, v in l do table.insert(t, v) end end return t end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end
local function ax(v) return function(r) return math.abs(r[1]) >= v end end
local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
---------------------------------------------------------------- ЧАСТИЦЫ (подложка 4n и тематические добавки)
local function zoneList(st, name, o, zl)
	local sm = st.sm
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MB_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, sm),
			Transparency = o.tr or NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }), Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1] * sm, o.speed[2] * sm),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * sm, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0, Squash = o.squash or NumberSequence.new(0),
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = o.atlas ~= "cell0"
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			if o.fb4 == "loop" then e.FlipbookMode = Enum.ParticleFlipbookMode.Loop; e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
			else e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot end
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z, x = z.x })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
local function dust(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = le or 0.7, z = 0.1 }, zl)
end
local function glints(st, k, zl, c, size, wfn)
	return zoneList(st, "Glint", { tex = M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.3), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn }, zl)
end
local function orbs(st, k, zl, c, size, life)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.26), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25 }, zl)
end
local function runW(z0, z1, w, period, pause, useX)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = (st.t % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		local v = useX and math.abs(zone.x) or zone.z
		return math.exp(-((v - zr) / (w * st.k)) ^ 2) * 3
	end
end
---------------------------------------------------------------- СПРАЙТЫ / ЛУЧИ / СВЕТ (всё крепится к Anchor = копия CFrame ножа)
-- sprite: BillboardGui на Attachment якоря. size — натуральные единицы (× k). rect — {offset, size} ячейки атласа
local function sprite(st, img, size, rect, col)
	local a = inst("Attachment", { Name = "MB_Spr" }, st.anchor)
	local g = Instance.new("BillboardGui"); g.Size = UDim2.fromScale(size * st.k, size * st.k); g.LightInfluence = 0; g.MaxDistance = st.lite and 60 or 250
	g.ResetOnSpawn = false; g.Archivable = false
	local l = Instance.new("ImageLabel"); l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(1, 1); l.AnchorPoint = Vector2.new(0.5, 0.5); l.Position = UDim2.fromScale(0.5, 0.5)
	l.Image = img; l.ImageColor3 = col or WHITE
	if rect then l.ImageRectOffset = rect[1]; l.ImageRectSize = rect[2] end
	l.Parent = g; g.Parent = a
	st.nSprites += 1
	return { a = a, g = g, l = l, s = size * st.k }
end
local function setSpr(sp, pos, sx, sy, tr, rot)
	sp.a.Position = pos
	sp.g.Size = UDim2.fromScale(sp.s * sx, sp.s * (sy or sx))
	sp.l.ImageTransparency = tr or 0
	if rot then sp.l.Rotation = rot end
	sp.g.Enabled = (tr or 0) < 0.99
end
local function trail(st, sp, col, life, width, le)
	if st.lite then return end
	local a0 = inst("Attachment", { Position = V3(0, width * st.k / 2, 0) }, sp.a)
	local a1 = inst("Attachment", { Position = V3(0, -width * st.k / 2, 0) }, sp.a)
	inst("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = life, Color = col, LightEmission = le or 1, LightInfluence = 0, FaceCamera = true,
		Transparency = NS({ { 0, 0.25 }, { 1, 1 } }), WidthScale = NS({ { 0, 1 }, { 1, 0.1 } }), MinLength = 0 }, sp.a)
end
local function att(st, pos) return inst("Attachment", { Name = "MB_Pt", Position = pos }, st.anchor) end
local function beam(st, a0, a1, col, w0, w1, le, tr)
	st.nBeams += 1
	return inst("Beam", { Attachment0 = a0, Attachment1 = a1, Color = col, Width0 = w0 * st.k, Width1 = (w1 or w0) * st.k, LightEmission = le or 1, LightInfluence = 0,
		FaceCamera = true, Segments = 12, Transparency = NumberSequence.new(tr or 0.1), TextureMode = Enum.TextureMode.Stretch }, st.anchor)
end
local function light(st, pos, col, range)
	if st.lite then return nil end
	local a = att(st, pos)
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 1, Shadows = false }, a)
end
-- оболочка / Neon-клон части ножа
local function clonePart(st, part, mat, col, tr, pad, tex)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MB_Clone_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = mat; p.Color = col; p.Transparency = tr; p.Archivable = false
	if p:IsA("MeshPart") then p.TextureID = tex or "" end
	local pd = pad * st.k
	p.Size = part.Size + V3(pd, pd, pd)
	local h = { p = p, rel = st.body.CFrame:ToObjectSpace(part.CFrame) }
	p.CFrame = st.body.CFrame * h.rel
	p.Parent = st.f
	table.insert(st.shells, h)
	return h
end
local function down(st) return st.body.CFrame:VectorToObjectSpace(V3(0, -1, 0)) end
local function upd(st, fn) table.insert(st.upd, fn) end
-- общая «капля с гравитацией»: набухает в точке p0 (grow с), отрывается и падает вниз по миру, гаснет
local function gravityDrops(st, img, p0, n, size, T, grow, g)
	local drops = {}
	for i = 1, n do drops[i] = sprite(st, img, size) end
	upd(st, function(t)
		local dn = down(st)
		for i, sp in drops do
			local ph = ((t / T) + (i - 1) / n) % 1 * T
			if ph < grow then
				local u = sm01(ph / grow)
				setSpr(sp, p0 * st.k + dn * (0.015 * u * st.k), 0.25 + 0.75 * u, 0.25 + 0.95 * u, 0)
			else
				local f = ph - grow
				local d = 0.5 * g * f * f
				setSpr(sp, p0 * st.k + dn * ((0.015 + d) * st.k), 0.85, 1.35, math.clamp((f - (T - grow) * 0.55) / ((T - grow) * 0.45), 0, 1))
			end
		end
	end)
end
-- «бросок»: разлёт (0–1 с), пусто (1–1.6), сборка (1.6–2.4). Возвращает (mode, u)
local function burstPhase(st, t)
	if not st.burstT then return 0, 0 end
	local b = t - st.burstT
	if b < 0 or b > 2.4 then return 0, 0 end
	if b < 1 then return 1, b end
	if b < 1.6 then return 2, 0 end
	return 3, (b - 1.6) / 0.8
end

local VARS = {}
---------------------------------------------------------------- VAMPIRE — стая летучих мышей + капли крови
local CRIM, WINE, ROSE, GOLDV = rgb(235, 25, 65), rgb(60, 8, 30), rgb(255, 110, 150), rgb(255, 205, 130)
local function batFlock(st, n, pathFn, trailCol)
	local bats = {}
	for i = 1, (st.lite and math.ceil(n / 2) or n) do
		local sp = sprite(st, M.TX.VampireA, 0.15 + 0.04 * ((i * 37) % 5) / 4, CELL0)
		if trailCol then trail(st, sp, trailCol, 0.35, 0.03, 0.6) end
		bats[i] = { sp = sp, ph = i / n * TAU, fl = rng:NextNumber() * TAU }
	end
	upd(st, function(t)
		local mode, u = burstPhase(st, t)
		local cape = V3(0.02, 0, -0.08) * st.k
		for i, b in bats do
			local p = pathFn(t, b.ph, i) * st.k
			local flap = 0.45 + 0.55 * math.abs(math.sin(t * 13 + b.fl))
			local tr = 0
			if mode == 1 then
				local dir = (p - V3(0, 0, p.Z)); dir = dir.Magnitude > 1e-3 and dir.Unit or V3(1, 0, 0)
				p += (dir + V3(0, 0, 0.3)) * (u * u * 1.2 + u * 0.5) * st.k
				tr = sm01((u - 0.4) / 0.6)
			elseif mode == 2 then tr = 1
			elseif mode == 3 then p = cape:Lerp(p, sm01(u)); tr = 1 - sm01(u * 2) end
			setSpr(b.sp, p, 1, flap, tr, math.sin(t * 3 + b.fl) * 12)
		end
	end)
end
-- V1 «Стая»: 7 мышей кружат по наклонённым орбитам вокруг клинка (разные радиусы, скорость, направление), машут крыльями;
-- при броске стая разлетается и собирается из-под гарды. С острия набухают и падают капли крови.
VARS.V1 = function(st)
	local Zk = Z.Vampire
	batFlock(st, 7, function(t, ph, i)
		local r = 0.14 + 0.03 * (i % 3); local w = (i % 2 == 0 and 1.9 or -1.6) * (1 + 0.08 * (i % 4))
		local th = t * w + ph; local zc = 0.05 + 0.4 * ((i * 0.37) % 1)
		return V3(r * math.cos(th), r * 0.75 * math.sin(th), zc + 0.07 * math.sin(2 * th + i))
	end)
	gravityDrops(st, M.TX.Drop, TIP.Vampire, 2, 0.09, 1.7, 0.8, 2.6)
	dust(st, 0.6, pick(st, Zk.Body), WHITE, ROSE, WINE, -0.04)
	glints(st, 0.7, pick(st, Zk.Glow, zGE(0.05), 0.9), CRIM)
	orbs(st, 0.4, pick(st, Zk.Heart), CRIM, 0.3, { 0.3, 0.45 })
end
-- V2 «Кровавый вихрь»: 9 мышей вьются спиралью-воронкой от гарды к острию и обратно, за каждой тянется тёмно-алый след
-- (Trail); сердце-гем бьётся алым светом (PointLight, двойной удар), с острия падают капли крови. Бросок — разлёт.
VARS.V2 = function(st)
	local Zk = Z.Vampire
	batFlock(st, 9, function(t, ph, i)
		local s = 0.5 - 0.5 * math.cos(t * 0.7 + ph * 1.3)
		local z = -0.05 + 0.6 * s
		local r = 0.21 - 0.12 * s
		local th = t * 2.6 + ph
		return V3(r * math.cos(th), r * 0.8 * math.sin(th), z)
	end, CS({ { 0, rgb(255, 60, 90) }, { 1, rgb(90, 0, 30) } }))
	gravityDrops(st, M.TX.Drop, TIP.Vampire, 2, 0.1, 1.5, 0.7, 2.6)
	local L = light(st, V3(0.03, 0, -0.056), rgb(255, 30, 70), 1.4)
	if L then upd(st, function(t) local p = t % 1.1; L.Brightness = 0.3 + 2.2 * (math.exp(-(p / 0.07) ^ 2) + 0.6 * math.exp(-((p - 0.22) / 0.07) ^ 2)) end) end
	dust(st, 0.5, pick(st, Zk.Body), WHITE, GOLDV, CRIM, -0.03)
	orbs(st, 0.5, pick(st, Zk.Heart), CRIM, 0.34, { 0.3, 0.45 })
end
---------------------------------------------------------------- HONEYHUNTER — пчёлы по восьмёрке + мёд
local HONEY, AMBER, GOLDH, CREAM, PINK = rgb(255, 185, 30), rgb(230, 120, 0), rgb(255, 225, 120), rgb(255, 245, 215), rgb(255, 110, 150)
local function bees(st, n, pathFn, trailCol)
	local bs = {}
	for i = 1, (st.lite and math.ceil(n / 2) or n) do
		local sp = sprite(st, M.TX.HoneyA, 0.11, CELL0)
		if trailCol then trail(st, sp, trailCol, 0.55, 0.02, 1) end
		bs[i] = { sp = sp, ph = i / n }
	end
	upd(st, function(t)
		local mode, u = burstPhase(st, t)
		for i, b in bs do
			local p = pathFn(t, b.ph, i) * st.k
			local tr = 0
			if mode == 1 then p += p.Unit * u * 1.0 * st.k; tr = sm01((u - 0.5) / 0.5) elseif mode == 2 then tr = 1 elseif mode == 3 then tr = 1 - sm01(u) end
			setSpr(b.sp, p, 1 + 0.08 * math.sin(t * 45 + i), 1, tr, math.sin(t * 6 + i) * 10)
		end
	end)
end
-- H1 «Большая восьмёрка»: 3 пчелы облетают весь нож по восьмёрке (петля вокруг клинка, петля вокруг рукояти),
-- оставляя золотой след; густые капли мёда вытягиваются (Squash) и стекают с сот и клинка.
VARS.H1 = function(st)
	local Zk = Z.Honeyhunter
	bees(st, 3, function(t, ph)
		local th = t * TAU / 3.6 + ph * TAU
		local s, c = math.sin(th), math.cos(th)
		return V3(0.24 * s * c, 0.12 * c, -0.02 + 0.56 * s)
	end, CS({ { 0, rgb(255, 230, 120) }, { 1, AMBER } }))
	zoneList(st, "HoneyDrip", { tex = M.TX.HoneyDrop, rate = 3, life = { 1.0, 1.3 }, size = NS({ { 0, 0 }, { 0.35, 0.13 }, { 0.9, 0.12 }, { 1, 0 } }),
		squash = NS({ { 0, 0 }, { 0.35, 0.1 }, { 0.7, 0.9 }, { 1, 1.4 } }), speed = { 0, 0 }, acc = V3(0, -1.6, 0), drag = 0.4, rot = { 0, 0 }, rs = { 0, 0 },
		le = 0.3, z = 0.1, locked = false }, cat(pick(st, Zk.Glow, zIn(-0.1, 0.05)), pick(st, Zk.Drop), pick(st, Zk.Glow, zGE(0.05))))
	dust(st, 0.6, pick(st, Zk.Body), WHITE, GOLDH, AMBER, -0.03)
	glints(st, 0.8, pick(st, Zk.Glow, zGE(0.05), 0.9), GOLDH)
	orbs(st, 0.4, pick(st, Zk.Gem), PINK, 0.3, { 0.3, 0.45 })
end
-- H2 «Рой у сот»: 6 пчёл крутят маленькие восьмёрки вокруг гарды-сот (у каждой свой наклон и темп);
-- от сот тянется медовая НИТЬ (Beam) с каплей на конце — капля тяжелеет, нить рвётся, капля падает; соты вспыхивают.
VARS.H2 = function(st)
	local Zk = Z.Honeyhunter
	bees(st, 6, function(t, ph, i)
		local th = t * TAU / (1.5 + 0.25 * (i % 3)) + ph * TAU
		local s, c = math.sin(th), math.cos(th)
		local tilt = (i % 3 - 1) * 0.5
		local x, z = 0.2 * s, 0.08 * s * c
		return V3(x * math.cos(tilt) - z * math.sin(tilt), 0.09 * c, -0.06 + x * math.sin(tilt) + z * math.cos(tilt))
	end)
	local src = V3(-0.137, 0, -0.045)
	local a0 = att(st, src * st.k); local a1 = att(st, src * st.k)
	local thread = beam(st, a0, a1, CS({ { 0, rgb(255, 200, 60) }, { 1, rgb(255, 160, 20) } }), 0.035, 0.018, 0.6, 0.15)
	local drop = sprite(st, M.TX.HoneyDrop, 0.1)
	upd(st, function(t)
		local dn = down(st)
		local ph = t % 2.4
		if ph < 1.8 then
			local L = 0.03 + 0.2 * sm01(ph / 1.8)
			a1.Position = (src + dn * L) * st.k; thread.Transparency = NumberSequence.new(0.15)
			setSpr(drop, (src + dn * (L + 0.02)) * st.k, 0.5 + 0.5 * sm01(ph / 1.2), 0.6 + 0.8 * sm01(ph / 1.8), 0)
		else
			local f = ph - 1.8
			local L = 0.23 + 0.5 * 3 * f * f
			a1.Position = (src + dn * math.max(0.03, 0.23 - f * 0.8)) * st.k; thread.Transparency = NumberSequence.new(math.clamp(0.15 + f * 2, 0, 1))
			setSpr(drop, (src + dn * (L + 0.02)) * st.k, 0.9, 1.3, sm01((f - 0.3) / 0.3))
		end
	end)
	zoneList(st, "Hex", { tex = M.TX.Hex, rate = 4, life = { 0.6, 0.9 }, size = POP(0.16), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.35, z = 0.22 }, pick(st, Zk.Glow, zIn(-0.1, 0.05)))
	dust(st, 0.6, pick(st, Zk.Body), WHITE, CREAM, HONEY, 0.02)
	glints(st, 0.7, pick(st, Zk.Glow, zGE(0.05), 0.9), GOLDH)
end
---------------------------------------------------------------- ANTLER — прорастание по рогам + светлячки
local BLUE, MINT, LIME, TEAL = rgb(80, 165, 255), rgb(160, 255, 220), rgb(190, 255, 70), rgb(30, 90, 110)
-- пути по рогам (натуральные единицы, от центра наружу; по замеру зон рогов x ±0.07…0.22, z −0.04…0.11)
local ANTLER_PATH = { { 0.05, -0.03 }, { 0.1, -0.015 }, { 0.15, 0.005 }, { 0.19, 0.035 }, { 0.215, 0.08 }, { 0.205, 0.125 } }
local function fireflies(st, n, center, rad, swirl, trailCol)
	local ff = {}
	for i = 1, (st.lite and math.ceil(n / 2) or n) do
		local sp = sprite(st, M.TX.Glow, 0.07, nil, i % 2 == 0 and LIME or rgb(255, 250, 170))
		if trailCol then trail(st, sp, trailCol, 0.4, 0.012, 1) end
		ff[i] = { sp = sp, seed = i * 7.3 }
	end
	upd(st, function(t)
		for i, f in ff do
			local p
			if swirl then
				local th = t * 0.6 + i / #ff * TAU
				p = V3(rad.X * math.cos(th), rad.Y * math.sin(th), center.Z + rad.Z * math.sin(t * 0.35 + i * 1.7))
			else
				local c = center[(i - 1) % #center + 1]
				p = c + V3(math.noise(t * 0.4, f.seed, 0) * rad.X, math.noise(0, t * 0.4, f.seed) * rad.Y, math.noise(f.seed, 0, t * 0.4) * rad.Z) * 2
			end
			local fl = 0.5 + 0.5 * math.sin(t * (3 + i % 3) + f.seed)
			setSpr(f.sp, p * st.k, 0.6 + 0.6 * fl, nil, 0.55 - 0.5 * fl)
		end
	end)
end
-- A1 «Прорастание»: по обоим рогам от центра к кончикам РАСТУТ светящиеся лозы (Beam-сегменты с фронтом роста),
-- на каждом узле вспыхивает руна, лозы держатся, гаснут и прорастают снова; у рогов блуждают светлячки, падают листья.
VARS.A1 = function(st)
	local Zk = Z.Antler
	local segs = {}
	for _, s in { 1, -1 } do
		for j = 1, #ANTLER_PATH - 1 do
			local pA, pB = ANTLER_PATH[j], ANTLER_PATH[j + 1]
			local A = V3(s * pA[1], 0.03, pA[2]) * st.k; local B = V3(s * pB[1], 0.03, pB[2]) * st.k
			local a0 = att(st, A); local a1 = att(st, A)
			local bm = beam(st, a0, a1, CS({ { 0, rgb(200, 255, 140) }, { 1, MINT } }), 0.03 - j * 0.003, 0.027 - j * 0.003, 1, 1)
			bm.CurveSize0 = 0.02 * s * st.k
			table.insert(segs, { a1 = a1, A = A, B = B, j = j, bm = bm })
		end
	end
	local nodes = {}
	for _, s in { 1, -1 } do for j = 2, #ANTLER_PATH do local p = ANTLER_PATH[j]; table.insert(nodes, { s * p[1], 0.02, p[2], 0.04, 0.03, 0.04, j = j }) end end
	local runeSrc = zoneList(st, "Rune", { tex = M.TX.Runes, fb4 = "loop", rate = 0, life = { 0.7, 0.9 }, size = NS({ { 0, 0 }, { 0.2, 0.16 }, { 1, 0.12 } }),
		tr = NS({ { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, MINT } }), speed = { 0.03, 0.05 }, acc = V3(0, 0.15, 0),
		rot = { -10, 10 }, rs = { 0, 0 }, le = 1, z = 0.35 }, pick(st, nodes))
	local T, stepT = 4.2, 0.35
	local last = -1
	upd(st, function(t)
		local ph = t % T
		local fade = math.clamp((ph - 3.3) / 0.6, 0, 1)
		for _, sg in segs do
			local u = math.clamp((ph - (sg.j - 1) * stepT) / stepT, 0, 1)
			sg.a1.Position = sg.A:Lerp(sg.B, sm01(u))
			sg.bm.Transparency = NumberSequence.new(u <= 0 and 1 or (0.05 + 0.9 * fade))
		end
		local idx = math.floor(ph / stepT)
		if idx ~= last and idx >= 1 and idx <= #ANTLER_PATH - 1 then
			for _, z in runeSrc.zones do if math.abs(z.z - ANTLER_PATH[idx + 1][2] * st.k) < 1e-3 then z.e:Emit(1) end end
		end
		last = idx
	end)
	fireflies(st, 5, { V3(0.2, 0.06, 0.06), V3(-0.2, 0.06, 0.06), V3(0.12, -0.05, 0.12), V3(-0.12, -0.05, 0.12), V3(0, 0.08, 0.2) }, V3(0.05, 0.04, 0.05))
	zoneList(st, "Leaves", { tex = M.TX.AntlerA, atlas = "cell0", rate = 1.6, life = { 1.5, 1.9 }, size = POP(0.2), speed = { 0.08, 0.16 }, drag = 0.8,
		acc = V3(0, -0.25, 0), rot = { 0, 360 }, rs = { -120, 120 }, le = 0.1, z = -0.05, locked = false, style = SURF }, pick(st, Zk.Body, ax(0.15), 1.2))
	glints(st, 0.7, pick(st, Zk.Glow, zGE(0.05), 0.9), BLUE)
	dust(st, 0.5, pick(st, Zk.Body), WHITE, MINT, BLUE, 0.02)
end
-- A2 «Дух леса»: 8 светлячков с короткими световыми следами медленно кружат вокруг всего ножа; по рогам от центра
-- к кончикам волной прорастает мох (листики вырастают и держатся) и поднимаются руны; лаймовый гем дышит светом.
VARS.A2 = function(st)
	local Zk = Z.Antler
	fireflies(st, 8, V3(0, 0, 0.1), V3(0.3, 0.2, 0.35), true, CS({ { 0, rgb(230, 255, 160) }, { 1, LIME } }))
	local antl = pick(st, Zk.Body, ax(0.04), 1.0)
	local an2 = {}
	for _, z in antl do if z.z > -0.08 * st.k and z.z < 0.16 * st.k then table.insert(an2, z) end end
	zoneList(st, "Moss", { tex = M.TX.Leaf2, rate = 9, life = { 1.4, 1.8 }, size = NS({ { 0, 0 }, { 0.3, 0.12 }, { 0.85, 0.12 }, { 1, 0 } }), speed = { 0, 0 },
		rot = { 0, 360 }, rs = { 0, 0 }, le = 0.25, z = 0.3, wfn = runW(0.03, 0.24, 0.05, 1.8, 0.6, true) }, an2)
	zoneList(st, "Rune", { tex = M.TX.Runes, fb4 = "loop", rate = 2.2, life = { 1.0, 1.3 }, size = NS({ { 0, 0 }, { 0.2, 0.15 }, { 1, 0.1 } }),
		tr = NS({ { 0, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, BLUE } }), speed = { 0.03, 0.06 }, acc = V3(0, 0.2, 0),
		rot = { -10, 10 }, rs = { 0, 0 }, le = 1, z = 0.35, locked = false }, an2)
	local L = light(st, V3(0, 0, -0.079), LIME, 1.3)
	if L then upd(st, function(t) L.Brightness = 0.6 + 1.2 * (0.5 + 0.5 * math.sin(t * 2.2)) end) end
	orbs(st, 0.5, pick(st, Zk.Gem), LIME, 0.32, { 0.35, 0.5 })
	glints(st, 0.7, pick(st, Zk.Glow, zGE(0.05), 0.9), BLUE)
	dust(st, 0.5, pick(st, Zk.Body), WHITE, LIME, TEAL, 0.02)
end
---------------------------------------------------------------- GARGOYLE — сердцебиение лавы в трещинах
local STONE, STONED, RED, EMBER = rgb(160, 168, 195), rgb(70, 75, 100), rgb(255, 40, 55), rgb(255, 130, 70)
local function beat(t, T) local p = t % T return math.exp(-(p / 0.07) ^ 2) + 0.65 * math.exp(-((p - 0.24) / 0.08) ^ 2) + math.exp(-((p - T) / 0.07) ^ 2), p end
local COLD, HOT = rgb(110, 8, 12), rgb(255, 175, 90)
-- G1 «Лавовое сердце»: Neon-клоны трещин клинка, крыльев и глаз бьются двойным ударом сердца (тёмно-красный → раскалённый),
-- свет PointLight у гарды бьётся в такт, по жилам к острию бежит лавовая искра, от камня откалывается крошка, вверх — угольки.
VARS.G1 = function(st)
	local Zk = Z.Gargoyle
	local cl = {}
	for _, n in { "Glow", "WingU_Glow", "WingD_Glow", "Eyes" } do local p = st.body:FindFirstChild(n); if p then table.insert(cl, clonePart(st, p, Enum.Material.Neon, COLD, 0, 0.006)) end end
	local L = light(st, V3(-0.05, 0, -0.05), rgb(255, 90, 40), 1.6)
	local T = 1.3
	local crumbs = zoneList(st, "Crumbs", { tex = M.TX.GargoyleA, atlas = "cell0", rate = 2.5, life = { 0.8, 1.1 }, size = POP(0.13), speed = { 0.05, 0.15 },
		drag = 0.3, acc = V3(0, -1.3, 0), rot = { 0, 360 }, rs = { -200, 200 }, le = 0, z = -0.05, locked = false, style = SURF }, pick(st, Zk.Body))
	upd(st, function(t)
		local h = math.min(beat(t, T), 1)
		local c = COLD:Lerp(HOT, h)
		for _, x in cl do x.p.Color = c end
		if L then L.Brightness = 0.2 + 3 * h end
	end)
	glints(st, 1.2, pick(st, Zk.Glow, zGE(-0.2), 0.9), EMBER, 0.3, runW(-0.15, 0.68, 0.09, T, 0))
	zoneList(st, "Embers", { tex = M.TX.Glow, rate = 5, life = { 0.6, 0.9 }, size = tw(0.08), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 220, 180) }, { 1, RED } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, pick(st, Zk.Glow))
	dust(st, 0.8, pick(st, Zk.Body), rgb(220, 225, 240), STONE, STONED, -0.08, 0.2)
end
-- G2 «Раскол»: каменная оболочка-клон ножа (ForceField, маска трещин) раскаляется на каждом ударе, от глаз расходится
-- кольцо-волна, на ударе откалываются крупные камни и разлетаются с гравитацией, светятся глаза; между ударами камень остывает.
VARS.G2 = function(st)
	local Zk = Z.Gargoyle
	local sh = clonePart(st, st.body, Enum.Material.ForceField, COLD, 0, 0.035 * 3 / 3, M.TX.FFStone)
	local eyes = st.body:FindFirstChild("Eyes"); local ec = eyes and clonePart(st, eyes, Enum.Material.Neon, COLD, 0, 0.006)
	local L = light(st, V3(-0.005, 0, -0.006), rgb(255, 90, 40), 1.4)
	local T = 1.6
	local ring = zoneList(st, "Ring", { tex = M.TX.Ring, rate = 0, life = { 0.45, 0.45 }, size = NS({ { 0, 0.1 }, { 1, 1.4 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.1 }, { 0.6, 0.5 }, { 1, 1 } }), col = CS({ { 0, HOT }, { 1, RED } }), le = 1, z = 0.4, nodens = true }, pick(st, Zk.Eyes, nil, 0.3))
	local chunks = zoneList(st, "Chunks", { tex = M.TX.GargoyleA, atlas = "cell0", rate = 0, life = { 0.9, 1.2 }, size = POP(0.17), speed = { 0.5, 0.8 },
		drag = 0.4, acc = V3(0, -2.2, 0), rot = { 0, 360 }, rs = { -250, 250 }, le = 0, z = -0.05, locked = false, style = SURF, nodens = true }, pick(st, Zk.Body, zIn(-0.2, 0.3)))
	local lastB = -1
	upd(st, function(t)
		local h, p = beat(t, T); h = math.min(h, 1)
		sh.p.Color = COLD:Lerp(HOT, h); sh.p.Transparency = 0.05 + 0.5 * (1 - h)
		if ec then ec.p.Color = COLD:Lerp(HOT, h) end
		if L then L.Brightness = 0.2 + 3 * h end
		local b = math.floor(t / T)
		if b ~= lastB then
			lastB = b
			for _, z in ring.zones do z.e:Emit(1) end
			local nz = #chunks.zones
			if nz > 0 then for _ = 1, (st.lite and 1 or 3) do chunks.zones[rng:NextInteger(1, nz)].e:Emit(1) end end
		end
	end)
	zoneList(st, "Embers", { tex = M.TX.Glow, rate = 4, life = { 0.6, 0.9 }, size = tw(0.08), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 220, 180) }, { 1, RED } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, pick(st, Zk.Glow))
	dust(st, 0.9, pick(st, Zk.Body), rgb(220, 225, 240), STONE, STONED, -0.1, 0.15)
end
---------------------------------------------------------------- SPIDERQUEEN — нити паутины + ползающие паучки
local PURP, LIMEs, REDs, DARKP, LILAC, SILK = rgb(160, 70, 240), rgb(185, 255, 40), rgb(255, 35, 70), rgb(40, 15, 60), rgb(215, 170, 255), rgb(240, 230, 255)
-- паучки ползут по клинку туда-обратно (по центральной линии клинка, на обеих гранях), с паузами и подёргиванием
local function crawlers(st, n)
	local sps = {}
	for i = 1, (st.lite and 1 or n) do sps[i] = { sp = sprite(st, M.TX.SpiderA, 0.1, CELL0), off = i * 2.1, side = i % 2 == 0 and -1 or 1 } end
	upd(st, function(t)
		local mode, u = burstPhase(st, t)
		for _, s in sps do
			local ph = (t * 0.22 + s.off * 0.13) % 2
			local v = ph < 1 and ph or 2 - ph
			v = v + 0.03 * math.sin(t * 9 + s.off) * (1 - math.abs(2 * v - 1))
			local z = -0.02 + 0.52 * v
			local x = -0.005 - 0.06 * v + 0.02 * math.sin(t * 2 + s.off)
			local tr = 0
			if mode == 1 then tr = sm01(u * 2) elseif mode == 2 then tr = 1 elseif mode == 3 then tr = 1 - sm01(u) end
			setSpr(s.sp, V3(x, s.side * 0.045, z) * st.k, 1, 1, tr, (ph < 1 and -40 or 140) + 8 * math.sin(t * 14 + s.off))
		end
	end)
end
-- S1 «Паутина»: нити (Beam) по очереди ВЫСТРЕЛИВАЮТ из лап гарды к клинку, острию и навершию, натягиваются,
-- провисают и колышутся, рвутся и выстреливают снова; 3 паучка ползают по клинку; лаймовые блики на прожилках.
VARS.S1 = function(st)
	local Zk = Z.SpiderQueen
	local P = {
		{ V3(-0.2, 0.01, -0.12), V3(-0.03, 0, 0.3) }, { V3(0.2, 0.01, -0.12), V3(-0.01, 0, 0.2) }, { V3(-0.17, 0.01, 0.12), V3(-0.06, 0, 0.55) },
		{ V3(0.18, 0.01, 0.1), V3(-0.04, 0, 0.42) }, { V3(-0.2, 0.01, -0.12), V3(0, 0, -0.62) }, { V3(0.2, 0.01, -0.12), V3(-0.17, 0.01, 0.12) },
	}
	local th = {}
	for i, pr in P do
		if not st.lite or i <= 3 then
			local a0 = att(st, pr[1] * st.k); local a1 = att(st, pr[1] * st.k)
			local b = beam(st, a0, a1, ColorSequence.new(SILK), 0.012, 0.008, 0.8, 1)
			table.insert(th, { a1 = a1, A = pr[1] * st.k, B = pr[2] * st.k, b = b, off = (i - 1) * 0.55 })
		end
	end
	upd(st, function(t)
		for _, x in th do
			local ph = (t + x.off) % 4.2
			if ph < 0.3 then
				x.a1.Position = x.A:Lerp(x.B, sm01(ph / 0.3)); x.b.CurveSize0 = 0; x.b.Transparency = NumberSequence.new(0.1)
			elseif ph < 3.4 then
				x.a1.Position = x.B; x.b.CurveSize0 = (0.03 + 0.015 * math.sin(t * 2.5 + x.off)) * st.k; x.b.CurveSize1 = -x.b.CurveSize0
				x.b.Transparency = NumberSequence.new(0.1 + 0.1 * math.sin(t * 3 + x.off))
			else
				local u = (ph - 3.4) / 0.8
				x.a1.Position = x.B:Lerp(x.A, sm01(u) * 0.5); x.b.Transparency = NumberSequence.new(0.2 + 0.8 * u)
			end
		end
	end)
	crawlers(st, 3)
	glints(st, 0.9, pick(st, Zk.Glow, zGE(-0.1), 0.9), LIMEs)
	orbs(st, 0.4, pick(st, Zk.Gem), REDs, 0.26, { 0.3, 0.45 })
	dust(st, 0.6, pick(st, Zk.Body), WHITE, LILAC, PURP, -0.03)
end
-- S2 «Королева на нити»: от гарды натянута светящаяся радиальная паутина (лучи + кольца из Beam), мерцает лаймом;
-- с острия на нити спускается и поднимается паук-королева, по клинку ползают 2 паучка, капает яд.
VARS.S2 = function(st)
	local Zk = Z.SpiderQueen
	local c = V3(-0.005, 0.02, -0.08) * st.k
	local ca = att(st, c)
	local spokes = { V3(-0.2, 0.02, -0.12), V3(0.2, 0.02, -0.12), V3(-0.17, 0.02, 0.1), V3(0.18, 0.02, 0.1), V3(-0.01, 0.02, 0.2), V3(0, 0.02, -0.3) }
	local ring = {}
	local web = {}
	for i, p in spokes do
		local a = att(st, p * st.k)
		table.insert(web, beam(st, ca, a, ColorSequence.new(SILK), 0.01, 0.008, 0.9, 0.15))
		ring[i] = { att(st, c:Lerp(p * st.k, 0.45)), att(st, c:Lerp(p * st.k, 0.8)) }
	end
	local order = { 1, 3, 5, 4, 2, 6 }
	if not st.lite then
		for j = 1, #order do
			local a, b = ring[order[j]], ring[order[j % #order + 1]]
			for r = 1, 2 do local bm = beam(st, a[r], b[r], ColorSequence.new(rgb(225, 255, 160)), 0.008, 0.008, 1, 0.3); bm.CurveSize0 = -0.01 * st.k; bm.CurveSize1 = 0.01 * st.k; table.insert(web, bm) end
		end
	end
	local tipA = att(st, TIP.SpiderQueen * st.k); local qA = att(st, TIP.SpiderQueen * st.k)
	local thread = beam(st, tipA, qA, ColorSequence.new(SILK), 0.01, 0.01, 0.9, 0.1)
	local queen = sprite(st, M.TX.SpiderA, 0.15, CELL0)
	upd(st, function(t)
		local g = 0.5 + 0.5 * math.sin(t * 1.8)
		for _, b in web do b.Color = ColorSequence.new(SILK:Lerp(LIMEs, g * 0.6)) end
		local dn = down(st)
		local L = 0.12 + 0.22 * (0.5 - 0.5 * math.cos(t * 0.9)) + 0.015 * math.sin(t * 6)
		local p = TIP.SpiderQueen * st.k + dn * (L * st.k)
		qA.Position = p
		setSpr(queen, p + dn * 0.04 * st.k, 1, 1, 0, 180 + 6 * math.sin(t * 5))
	end)
	crawlers(st, 2)
	zoneList(st, "Venom", { tex = M.TX.Venom, rate = 2, life = { 0.9, 1.2 }, size = NS({ { 0, 0 }, { 0.25, 0.14 }, { 0.85, 0.15 }, { 1, 0 } }), speed = { 0, 0.02 },
		acc = V3(0, -1.2, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.4, z = -0.05, locked = false, style = SURF }, pick(st, Zk.Glow, zGE(0.05)))
	glints(st, 0.7, pick(st, Zk.Glow, zGE(-0.1), 0.9), LIMEs)
	dust(st, 0.5, pick(st, Zk.Body), WHITE, LILAC, PURP, -0.03)
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicBFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicBFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local k = body.Size.Z / Z[knife].REFZ
	local st = { body = body, f = f, lite = opts.lite == true, demo = opts.demo == true, srcs = {}, shells = {}, upd = {}, t = 0, k = k, sm = k / 3, nSprites = 0, nBeams = 0 }
	st.anchor = inst("Part", { Name = "MB_Anchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V3(0.05, 0.05, 0.05), CFrame = body.CFrame }, f)
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.burst(st) st.burstT = st.t end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	local moved = st.lastCF ~= cf
	st.lastCF = cf
	if moved then
		st.anchor.CFrame = cf
		for _, h in st.shells do h.p.CFrame = cf * h.rel end
	end
	if st.demo and (not st.burstT or t - st.burstT > 7) and t > 3 then st.burstT = t end -- витрина: «бросок» раз в 7 с
	for _, fn in st.upd do fn(t) end
	if dt <= 0 then return end
	for _, s in st.srcs do
		if moved then for _, z in s.zones do z.p.CFrame = cf * z.cf end end
		if s.rate > 0 then
			s.acc += s.rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				local tot = s.tot
				local ws
				if s.wfn then ws = {}; tot = 0; for j, z in s.zones do ws[j] = z.w * s.wfn(st, z); tot += ws[j] end end
				if tot > 1e-6 then
					for _ = 1, n do
						local x = rng:NextNumber() * tot
						for j, z in s.zones do x -= ws and ws[j] or z.w; if x <= 0 then z.e:Emit(1) break end end
					end
				end
			end
		end
	end
end
function M.budget(st)
	local n = 0
	for _, s in st.srcs do n += s.rate * s.avg end
	return n
end
function M.destroy(st) st.f:Destroy() end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicB_v1 (плагин BA VFX Preview в Edit, MBRun в Play).
-- Строит варианты MythicBFx на ножах слотов (атрибут MBVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicBFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MBVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M }) else warn("[MB] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do b.M.step(b.st, t, dt) end
	end))
end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
]=====]
-- vfx-mythicB: пересборка витрины Workspace.VFX_Showcase.MythicB_v1 (place не сохраняется — запускать после перезапуска Studio).
-- Источник ножей: ReplicatedStorage.Assets.KnifeSkins.{Hunter.Vampire, Hunter.Honeyhunter, Hunter.Antler, RoyalStiletto.Gargoyle,
-- Fang.SpiderQueen} — клоны ×3. Чужие витрины не трогает. Ряд y 470.6. Эффекты НЕ запускаются сами: включать на время снимков.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicB_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicB_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, -80)
local function part(name, size, cf, col, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false; p.Parent = parent; return p
end
local function label(p, text)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.CanvasSize = Vector2.new(p.Size.X * 50, p.Size.Y * 50); g.LightInfluence = 0; g.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(236, 240, 255)
	l.Font = Enum.Font.GothamBold; l.TextScaled = true; l.Text = text; l.TextStrokeTransparency = 0.4; l.Parent = g
end
local stage = Instance.new("Model"); stage.Name = "Stage"; stage.Parent = show
local DARK = Color3.fromRGB(18, 16, 34)
part("Backdrop", Vector3.new(74, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(60, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic B v1 — у каждого ножа своя механика: стая · восьмёрки пчёл · прорастание · сердцебиение лавы · нити паутины")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { V = KS.Hunter.Vampire, H = KS.Hunter.Honeyhunter, A = KS.Hunter.Antler, G = KS.RoyalStiletto.Gargoyle, S = KS.Fang.SpiderQueen }
local NAMES = { V = "Vampire", H = "Honeyhunter", A = "Antler", G = "Gargoyle", S = "SpiderQueen" }
local TITLES = {
	V1 = "Стая", V2 = "Кровавый вихрь", H1 = "Большая восьмёрка", H2 = "Рой у сот", A1 = "Прорастание", A2 = "Дух леса",
	G1 = "Лавовое сердце", G2 = "Раскол", S1 = "Паутина", S2 = "Королева на нити",
}
local ORDER = { "V1", "V2", "H1", "H2", "A1", "A2", "G1", "G2", "S1", "S2" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false } do -- LOD-ряд выключен (лёгкий стенд после падения Studio); LOD = build(..., {lite=true}), см. отчёт
	for i, v in ORDER do
		local x = -29.25 + (i - 1) * 6.5
		local key = v:sub(1, 1)
		local nm = "B-" .. NAMES[key] .. "-" .. v:sub(2, 2)
		local m = Instance.new("Model"); m.Name = nm .. (lite and "_LOD" or ""); m:SetAttribute("MBVariant", v); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[key]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(3)
		for _, a in knife:GetDescendants() do if a:IsA("Attachment") then a:Destroy() end end -- гизмо Grip/Tip мешают кадру
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.2, 1.1, 0.2), CFrame.new(C0 + Vector3.new(x, y - 3.0, -1.0)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (nm .. " · LOD") or (nm .. "\n" .. TITLES[v]))
		m.Parent = show
	end
	task.wait()
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicBFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "MBRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина MythicB_v1 крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('MythicBFx'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Disabled = true -- включать вручную (лёгкий стенд)
run.Parent = show
show.Parent = SC
return "ok"
