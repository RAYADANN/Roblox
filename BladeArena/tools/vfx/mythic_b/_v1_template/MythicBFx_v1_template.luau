--!nocheck
-- MythicBFx (vfx-mythicB, 24.11.2026): Mythic-эффекты для Hunter «Vampire», «Honeyhunter», «Antler»,
-- RoyalStiletto «Gargoyle», Fang «SpiderQueen». В игре НЕ включён.
-- Подход = Sugar Rush 4n / Frost Demon F1 / Boo B2 (утверждён Daniil): частицы РОЖДАЮТСЯ на ноже / в его объёме и мерцают
-- на месте, плотно и дымчато; главное — ТЕМАТИЧЕСКИЕ частицы (летучие мыши и капли крови, пчёлы и соты, листья и светлячки,
-- каменная крошка и каменные мыши, паучки и паутина). Зоны-эмиттеры сняты с НАСТОЯЩЕЙ геометрии каждого скина
-- (EditableMesh, 1500 точек на меш, k-means → эллипсоиды; tools/vfx/mythic_b/measure_zones.luau).
-- Варианты: <K>1, <K>2 — только частицы; <K>3 — меш-оболочка (клон меша ножа, ForceField, чуть раздут; меш не двигается,
-- «дышит» прозрачностью, ВНУТРИ рождаются и бегут частицы). K: V Vampire, H Honeyhunter, A Antler, G Gargoyle, S SpiderQueen.
-- API: st = build(body, "V1".."S3", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st); budget(st).
-- Масштаб: зоны, размеры и скорости частиц масштабируются по body.Size.Z (витрина = скин ×3, в руке ×1).
-- Частицы эмитятся вручную (Rate = 0) — одинаково в Edit и Play.
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), Glow = id(1075864321), SmokeSoft = id(14006773822),
	-- атласы 2x2 (Python/PIL, gen_atlases.py); ячейка 0 берётся как одиночная частица (cell0)
	VampireA = id(98340833090719), HoneyA = id(131396164476269), AntlerA = id(97244205690022), GargoyleA = id(133121827224192), SpiderA = id(132337878093155),
	-- одиночные (ячейки атласов)
	Drop = id(78048928045448), Petal = id(86258419356560), Heart = id(74417737338057), Hex = id(70994472356227), HoneyDrop = id(88671823612537), Flower = id(134080886371627),
	Leaf2 = id(78659613279201), Seed = id(131988699078121), Fairy = id(93063002537705), StoneBat = id(73835037132130), Ember = id(133618901661960), Web = id(77526427105318),
	Venom = id(90992403200206), Bubble = id(131411046495366),
	-- маски ForceField
	FFBlood = id(112720026248761), FFHoney = id(139741791165221), FFLeaf = id(102349968504758), FFStone = id(71097193259735), FFWeb = id(84181573307205),
}
M.LITE = 0.35
M.DENS = 1.4
M.OBJS = 1.6 -- проход 2: тематические объекты крупнее (на витрине в проходе 1 не читались)
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local function GROW(s) return NS({ { 0, 0 }, { 0.35, s }, { 1, s * 1.1 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local FADE = NS({ { 0, 1 }, { 0.15, 0.05 }, { 0.7, 0.15 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()
local function scaleNS(ns, m)
	local k = {}
	for _, p in ns.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * m, p.Envelope * m)) end
	return NumberSequence.new(k)
end

-- ЗОНЫ: body-space, натуральный масштаб скина (Body.Size.Z = REFZ). {x,y,z, sx,sy,sz}. Острие = +Z, рукоять = −Z.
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
local KN = { V = "Vampire", H = "Honeyhunter", A = "Antler", G = "Gargoyle", S = "SpiderQueen" }
M.KNIFE = KN
-- выборка зон: список {cf, size, w, z}. grow — множитель размера эллипсоида
local function pick(st, list, cond, grow)
	local k, g = st.k, grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * k * g
			table.insert(zl, { cf = CFrame.new(r[1] * k, r[2] * k, r[3] * k), size = size, w = size.X * size.Z + size.Y * size.Z, z = r[3] * k })
		end
	end
	return zl
end
local function cat(...) local t = {} for _, l in { ... } do for _, v in l do table.insert(t, v) end end return t end
local function zLE(v) return function(r) return r[3] <= v end end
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
-- набор зон-эмиттеров. o.wfn(st, zone) → множитель веса зоны (бегунок)
local function zoneList(st, name, o, zl)
	local sm = st.sm * (o.big and M.OBJS or 1)
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MB_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, sm),
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1] * sm, o.speed[2] * sm),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * sm, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = o.atlas ~= "cell0"
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
-- оболочка: клон меша ножа с ForceField, чуть раздутый (pad — прибавка, доля REFZ)
local function shell(st, part, col, tex, tr, pad, mul)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MB_Shell_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	local pd = pad * st.k
	p.Size = part.Size * (mul or 1) + V3(pd, pd, pd)
	local h = { p = p, rel = st.body.CFrame:ToObjectSpace(part.CFrame), base = tr }
	p.CFrame = st.body.CFrame * h.rel
	p.Parent = st.f
	table.insert(st.shells, h)
	return h
end

-- общие слои рецепта 4n
local function dust(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = le or 0.7, z = 0.1 }, zl)
end
local function wisp(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Wisp", { tex = M.TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.28 }, { 0.7, 0.4 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.5, c2 }, { 1, c3 } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, ay, 0), rs = { -25, 25 }, le = le or 0.45, z = -0.15 }, zl)
end
local function glints(st, k, zl, c, size, wfn, tex)
	return zoneList(st, "Glint", { tex = tex or M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = tex and { 0, 360 } or { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn }, zl)
end
local function orbs(st, k, zl, c, size, life, wfn)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25, wfn = wfn }, zl)
end
local function haze(st, k, zl, c1, c2)
	return zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false, nodens = true }, zl)
end
-- тематический объект: появляется на поверхности ножа и медленно отходит (o: tex, rate, size, speed, acc, drag, life, ...)
local function obj(st, name, zl, o)
	o.style = o.style or SURF; o.locked = o.locked or false; o.big = true
	o.life = o.life or { 1.3, 1.7 }; o.speed = o.speed or { 0.2, 0.35 }; o.drag = o.drag or 1.1
	o.rot = o.rot or { -20, 20 }; o.rs = o.rs or { -40, 40 }; o.le = o.le or 0.1; o.z = o.z or -0.05
	return zoneList(st, name, o, zl)
end
-- бегунок: вес зоны по близости к точке u∈[0,1] вдоль z (z0 → z1 в натуральных единицах), ширина w
local function runW(z0, z1, w, period, pause)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = (st.t % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		return math.exp(-((zone.z - zr) / (w * st.k)) ^ 2) * 3
	end
end

local VARS = {}
---------------------------------------------------------------- VAMPIRE (алый клинок с кровостоком, сердце-гем, крылья-плащ, летучие мыши)
local CRIM, BLOOD, WINE, ROSE, GOLDV, PLUMV = rgb(235, 25, 65), rgb(150, 0, 30), rgb(60, 8, 30), rgb(255, 110, 150), rgb(255, 205, 130), rgb(90, 20, 80)
-- V1 «Кровавая луна»: с кровостока клинка выступают и стекают капли крови, с крыльев-плаща вспархивают летучие мыши,
-- тяжёлый винный туман сползает вниз, сердце-гем пульсирует, по кровостоку вспыхивают алые звёзды.
VARS.V1 = function(st)
	local Zk = Z.Vampire
	local all = pick(st, Zk.Body)
	local blade = pick(st, Zk.Glow, zGE(0.05))
	dust(st, 1.1, all, WHITE, ROSE, WINE, -0.05)
	wisp(st, 1.0, cat(pick(st, Zk.Body, zGE(-0.2)), blade), ROSE, CRIM, WINE, -0.14, 0.35)
	glints(st, 1.0, pick(st, Zk.Glow, zGE(0.05), 0.9), CRIM)
	orbs(st, 0.6, cat(pick(st, Zk.Heart), pick(st, Zk.Gem)), CRIM, 0.3, { 0.3, 0.45 })
	obj(st, "BloodDrop", cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), { tex = M.TX.Drop, rate = 3, life = { 0.9, 1.2 },
		size = NS({ { 0, 0 }, { 0.25, 0.11 }, { 0.85, 0.12 }, { 1, 0 } }), speed = { 0, 0.02 }, drag = 0, acc = V3(0, -1.3, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.25 })
	obj(st, "Bats", cat(pick(st, Zk.Cape), pick(st, Zk.Bats)), { tex = M.TX.VampireA, atlas = "cell0", rate = 1.8, life = { 1.4, 1.8 },
		size = POP(0.24), speed = { 0.3, 0.45 }, acc = V3(0, 0.12, 0), rs = { -15, 15 }, le = 0.15 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(200, 30, 70), WINE)
end
-- V2 «Бал вампира»: аристократичная романтика — лепестки алых роз и сердечки отлетают от плаща и клинка,
-- золотая пыль-блёстки, розовые завитки всплывают, золотые блики по кромке, сердце-гем горит.
VARS.V2 = function(st)
	local Zk = Z.Vampire
	local all = pick(st, Zk.Body)
	local blade = pick(st, Zk.Body, zGE(0.05))
	wisp(st, 1.1, pick(st, Zk.Body, zGE(-0.2)), ROSE, CRIM, PLUMV, 0.12, 0.5)
	dust(st, 1.0, all, WHITE, GOLDV, CRIM, -0.03)
	obj(st, "Petals", cat(pick(st, Zk.Cape), blade), { tex = M.TX.Petal, rate = 4, size = POP(0.14), speed = { 0.2, 0.35 }, acc = V3(0, -0.12, 0),
		rs = { -120, 120 }, rot = { 0, 360 }, le = 0.15 })
	obj(st, "Hearts", cat(pick(st, Zk.Heart, nil, 1.5), pick(st, Zk.Cape)), { tex = M.TX.Heart, rate = 1.8, life = { 1.4, 1.8 }, size = POP(0.12),
		speed = { 0.08, 0.15 }, acc = V3(0, 0.3, 0), rot = { -15, 15 }, rs = { -10, 10 }, le = 0.45 })
	glints(st, 0.9, pick(st, Zk.Body, zGE(0.05), 0.8), GOLDV, 0.3)
	orbs(st, 0.6, pick(st, Zk.Heart), CRIM, 0.36, { 0.35, 0.5 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(220, 60, 120), PLUMV)
end
-- V3 (меш) «Кровавая корка»: клон меша ножа в ForceField с маской вен — нож будто налит кровью.
-- Внутри от гарды к острию по кровостоку бежит алая волна бликов, мерцает алая пыль, с острия срываются капли,
-- изредка вспархивает летучая мышь.
VARS.V3 = function(st)
	local Zk = Z.Vampire
	shell(st, st.body, rgb(255, 30, 70), M.TX.FFBlood, 0, 0.035)
	shell(st, st.body, rgb(255, 120, 150), "", 0.4, 0.06)
	local all = pick(st, Zk.Body, nil, 0.9)
	local blade = pick(st, Zk.Glow, zGE(0.05), 0.9)
	dust(st, 0.7, all, WHITE, ROSE, CRIM, -0.03)
	glints(st, 1.4, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), CRIM, 0.3, runW(0.0, 0.62, 0.08, 1.4, 0.5))
	orbs(st, 1.1, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), CRIM, 0.24, nil, runW(0.0, 0.62, 0.07, 1.4, 0.5))
	orbs(st, 0.4, pick(st, Zk.Heart), CRIM, 0.3, { 0.35, 0.5 })
	obj(st, "BloodDrop", pick(st, Zk.Body, zGE(0.4), 0.5), { tex = M.TX.Drop, rate = 1.5, life = { 0.9, 1.2 },
		size = NS({ { 0, 0 }, { 0.25, 0.1 }, { 0.85, 0.11 }, { 1, 0 } }), speed = { 0, 0.02 }, drag = 0, acc = V3(0, -1.3, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.25 })
	obj(st, "Bats", pick(st, Zk.Cape), { tex = M.TX.VampireA, atlas = "cell0", rate = 0.7, life = { 1.4, 1.8 }, size = POP(0.2), speed = { 0.3, 0.45 }, acc = V3(0, 0.12, 0), rs = { -15, 15 }, le = 0.15 })
end
---------------------------------------------------------------- HONEYHUNTER (гарда-соты, золотые точки на клинке, пчёлы у навершия, капля мёда)
local HONEY, AMBER, GOLDH, CREAM, BROWN, PINK = rgb(255, 185, 30), rgb(230, 120, 0), rgb(255, 225, 120), rgb(255, 245, 215), rgb(110, 55, 10), rgb(255, 110, 150)
-- H1 «Медовые соты»: на гарде и клинке нарастают и тают медовые ячейки-соты, из сот сочится и тянется вниз мёд,
-- золотая пыльца, тёплая медовая дымка, блики на золотых точках клинка.
VARS.H1 = function(st)
	local Zk = Z.Honeyhunter
	local all = pick(st, Zk.Body)
	local guard = cat(pick(st, Zk.Glow, zIn(-0.1, 0.05)), pick(st, Zk.Drop))
	dust(st, 1.1, all, WHITE, GOLDH, AMBER, -0.03)
	wisp(st, 0.9, pick(st, Zk.Body, zGE(-0.2)), CREAM, HONEY, BROWN, 0.08, 0.4)
	zoneList(st, "Hex", { tex = M.TX.Hex, rate = 5, life = { 0.6, 0.9 }, size = POP(0.12), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.35, z = 0.22, big = true }, cat(guard, pick(st, Zk.Glow, zGE(0.05), 0.9)))
	obj(st, "HoneyDrip", cat(guard, pick(st, Zk.Glow, zGE(0.05))), { tex = M.TX.HoneyDrop, rate = 2.5, life = { 1.3, 1.7 },
		size = NS({ { 0, 0 }, { 0.3, 0.11 }, { 0.85, 0.12 }, { 1, 0 } }), speed = { 0, 0.01 }, drag = 1.5, acc = V3(0, -0.7, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.3 })
	glints(st, 1.0, pick(st, Zk.Glow, zGE(0.05), 0.9), GOLDH)
	orbs(st, 0.5, pick(st, Zk.Gem), PINK, 0.3, { 0.3, 0.45 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(255, 170, 40), BROWN)
end
-- H2 «Рой»: пчёлы вылетают с навершия и гарды и кружат рядом, цветы-ромашки отлетают с клинка,
-- густая пыльца, розовые блики гема, золотые звёзды на клинке.
VARS.H2 = function(st)
	local Zk = Z.Honeyhunter
	local all = pick(st, Zk.Body)
	dust(st, 1.2, all, WHITE, CREAM, HONEY, 0.02)
	wisp(st, 0.8, pick(st, Zk.Body, zGE(-0.2)), CREAM, GOLDH, AMBER, 0.1, 0.4)
	obj(st, "Bees", cat(pick(st, Zk.Bees, nil, 1.3), pick(st, Zk.Body, zIn(-0.15, 0.4))), { tex = M.TX.HoneyA, atlas = "cell0", rate = 3, life = { 1.4, 2.0 },
		size = POP(0.16), speed = { 0.3, 0.5 }, drag = 0.7, acc = V3(0, 0.05, 0), rot = { -25, 25 }, rs = { -60, 60 }, le = 0.1 })
	obj(st, "Flowers", pick(st, Zk.Body, zGE(0.05)), { tex = M.TX.Flower, rate = 1.6, size = POP(0.12), speed = { 0.15, 0.28 }, acc = V3(0, -0.1, 0),
		rot = { 0, 360 }, rs = { -90, 90 }, le = 0.15 })
	glints(st, 1.0, pick(st, Zk.Glow, zGE(0.05), 0.9), GOLDH)
	orbs(st, 0.6, pick(st, Zk.Gem), PINK, 0.32, { 0.3, 0.45 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(255, 200, 80), AMBER)
end
-- H3 (меш) «Медовая оболочка»: клон меша в ForceField с маской сот — нож покрыт светящимися сотами.
-- Внутри от гарды к острию по золотым точкам бежит медовый свет, в сотах загораются ячейки, с гарды тянется мёд.
VARS.H3 = function(st)
	local Zk = Z.Honeyhunter
	shell(st, st.body, rgb(255, 180, 30), M.TX.FFHoney, 0, 0.035)
	local blade = pick(st, Zk.Glow, zGE(0.05), 0.9)
	dust(st, 0.7, pick(st, Zk.Body, nil, 0.9), WHITE, GOLDH, AMBER, -0.02)
	glints(st, 1.4, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), GOLDH, 0.3, runW(0.0, 0.62, 0.08, 1.4, 0.5))
	orbs(st, 1.1, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), HONEY, 0.24, nil, runW(0.0, 0.62, 0.07, 1.4, 0.5))
	zoneList(st, "Hex", { tex = M.TX.Hex, rate = 4, life = { 0.6, 0.9 }, size = POP(0.1), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.35, z = 0.3, big = true }, pick(st, Zk.Body, nil, 0.8))
	obj(st, "HoneyDrip", cat(pick(st, Zk.Glow, zIn(-0.1, 0.05)), pick(st, Zk.Drop)), { tex = M.TX.HoneyDrop, rate = 1.5, life = { 1.3, 1.7 },
		size = NS({ { 0, 0 }, { 0.3, 0.1 }, { 0.85, 0.11 }, { 1, 0 } }), speed = { 0, 0.01 }, drag = 1.5, acc = V3(0, -0.7, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.3 })
end
---------------------------------------------------------------- ANTLER (костяной нож-лесной дух, рога-гарда, синие руны, светлячки, лаймовый гем)
local BLUE, MINT, LIME, LEAFG, TEAL, MOSS = rgb(80, 165, 255), rgb(160, 255, 220), rgb(190, 255, 70), rgb(90, 210, 120), rgb(30, 90, 110), rgb(40, 80, 50)
-- A1 «Лесной дух»: вокруг рогов и светлячков-гарды роятся мерцающие огоньки, феи-мотыльки вспархивают,
-- с рогов падают листья, по синим рунам клинка вспыхивают звёзды, мятная пыль и лёгкий туман.
VARS.A1 = function(st)
	local Zk = Z.Antler
	local all = pick(st, Zk.Body)
	local antlers = pick(st, Zk.Body, ax(0.15), 1.2)
	dust(st, 1.1, all, WHITE, MINT, BLUE, 0.02)
	wisp(st, 0.9, pick(st, Zk.Body, zGE(-0.2)), MINT, rgb(90, 200, 190), TEAL, 0.08, 0.4)
	zoneList(st, "Firefly", { tex = M.TX.Glow, rate = 7, life = { 0.8, 1.4 }, size = NS({ { 0, 0 }, { 0.2, 0.12 }, { 0.5, 0.07 }, { 0.7, 0.13 }, { 1, 0 } }),
		speed = { 0.02, 0.06 }, drag = 0.5, col = CS({ { 0, rgb(240, 255, 200) }, { 1, LIME } }), tr = NS({ { 0, 0.05 }, { 1, 0.3 } }), le = 1, z = 0.3, locked = false }, cat(antlers, pick(st, Zk.Fireflies, nil, 2)))
	obj(st, "Fairy", pick(st, Zk.Fireflies, nil, 1.3), { tex = M.TX.Fairy, rate = 1.3, size = POP(0.16), speed = { 0.15, 0.25 }, acc = V3(0, 0.08, 0), rs = { -20, 20 }, le = 0.6 })
	obj(st, "Leaves", antlers, { tex = M.TX.AntlerA, atlas = "cell0", rate = 2.2, life = { 1.5, 1.9 }, size = POP(0.13), speed = { 0.08, 0.16 },
		drag = 0.8, acc = V3(0, -0.25, 0), rot = { 0, 360 }, rs = { -120, 120 }, le = 0.1 })
	glints(st, 1.0, pick(st, Zk.Glow, zGE(0.05), 0.9), BLUE)
	orbs(st, 0.5, pick(st, Zk.Gem), LIME, 0.3, { 0.3, 0.45 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(90, 200, 170), TEAL)
end
-- A2 «Весеннее пробуждение»: с ножа поднимаются семена одуванчика, кружат листья двух оттенков,
-- лаймовые завитки, лаймовый гем пульсирует, синие руны мерцают.
VARS.A2 = function(st)
	local Zk = Z.Antler
	local all = pick(st, Zk.Body)
	dust(st, 1.0, all, WHITE, LIME, LEAFG, 0.02)
	wisp(st, 1.0, pick(st, Zk.Body, zGE(-0.2)), rgb(230, 255, 190), LIME, MOSS, 0.1, 0.4)
	obj(st, "Seeds", pick(st, Zk.Body, zGE(-0.15)), { tex = M.TX.Seed, rate = 2.8, life = { 1.6, 2.0 }, size = POP(0.16), speed = { 0.1, 0.18 },
		drag = 0.6, acc = V3(0, 0.15, 0), rot = { -25, 25 }, rs = { -20, 20 }, le = 0.35 })
	obj(st, "Leaves", cat(pick(st, Zk.Body, ax(0.15), 1.2), pick(st, Zk.Body, zGE(0.05))), { tex = M.TX.AntlerA, atlas = "cell0", rate = 1.4, size = POP(0.13),
		speed = { 0.18, 0.3 }, acc = V3(0, -0.1, 0), rot = { 0, 360 }, rs = { -150, 150 }, le = 0.1 })
	obj(st, "Leaves2", pick(st, Zk.Body, zGE(0.05)), { tex = M.TX.Leaf2, rate = 1.2, size = POP(0.12), speed = { 0.18, 0.3 }, acc = V3(0, -0.1, 0),
		rot = { 0, 360 }, rs = { -150, 150 }, le = 0.15 })
	glints(st, 0.9, pick(st, Zk.Glow, zGE(0.05), 0.9), BLUE)
	orbs(st, 0.6, pick(st, Zk.Gem), LIME, 0.34, { 0.35, 0.5 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(150, 230, 110), MOSS)
end
-- A3 (меш) «Мох и руны»: клон меша в ForceField с маской прожилок листа — нож оплетён живым мхом.
-- Внутри по синим рунам от гарды к острию бежит свет, в оболочке мерцают светлячки, с рогов изредка падает лист.
VARS.A3 = function(st)
	local Zk = Z.Antler
	shell(st, st.body, rgb(110, 255, 180), M.TX.FFLeaf, 0, 0.035)
	local blade = pick(st, Zk.Glow, zGE(0.05), 0.9)
	dust(st, 0.7, pick(st, Zk.Body, nil, 0.9), WHITE, MINT, BLUE, 0.02)
	glints(st, 1.4, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), BLUE, 0.3, runW(0.0, 0.6, 0.08, 1.4, 0.5))
	orbs(st, 1.1, cat(blade, pick(st, Zk.Body, zGE(0.4), 0.6)), BLUE, 0.24, nil, runW(0.0, 0.6, 0.07, 1.4, 0.5))
	zoneList(st, "Firefly", { tex = M.TX.Glow, rate = 5, life = { 0.6, 1.0 }, size = tw(0.1), speed = { 0, 0.02 },
		col = CS({ { 0, rgb(240, 255, 200) }, { 1, LIME } }), tr = NS({ { 0, 0.05 }, { 1, 0.3 } }), le = 1, z = 0.3 }, cat(pick(st, Zk.Body, ax(0.15)), pick(st, Zk.Fireflies)))
	obj(st, "Leaves", pick(st, Zk.Body, ax(0.15), 1.2), { tex = M.TX.AntlerA, atlas = "cell0", rate = 0.9, life = { 1.5, 1.9 }, size = POP(0.12),
		speed = { 0.08, 0.16 }, drag = 0.8, acc = V3(0, -0.25, 0), rot = { 0, 360 }, rs = { -120, 120 } })
end
---------------------------------------------------------------- GARGOYLE (каменная горгулья-стилет, крылья, красные жилы и глаза)
local STONE, STONED, RED, EMBER, NIGHT = rgb(160, 168, 195), rgb(70, 75, 100), rgb(255, 40, 55), rgb(255, 130, 70), rgb(40, 30, 70)
-- G1 «Оживший камень»: горгулья просыпается — от ножа откалывается и падает каменная крошка, сыплется серая
-- каменная пыль (не светится), по красным жилам пробегают искры-трещины, глаза горят, из крыльев вылетают тлеющие осколки.
VARS.G1 = function(st)
	local Zk = Z.Gargoyle
	local all = pick(st, Zk.Body)
	dust(st, 1.0, all, rgb(220, 225, 240), STONE, STONED, -0.08, 0.25)
	dust(st, 0.5, pick(st, Zk.Glow, zGE(-0.2)), WHITE, RED, rgb(90, 10, 20), 0.02)
	obj(st, "Crumbs", all, { tex = M.TX.GargoyleA, atlas = "cell0", rate = 4, life = { 0.8, 1.1 }, size = POP(0.09), speed = { 0.05, 0.15 },
		drag = 0.3, acc = V3(0, -1.3, 0), rot = { 0, 360 }, rs = { -200, 200 }, le = 0 })
	glints(st, 1.1, pick(st, Zk.Glow, nil, 0.9), RED)
	orbs(st, 0.7, pick(st, Zk.Glow, nil, 0.9), RED, 0.22)
	orbs(st, 0.5, pick(st, Zk.Eyes), RED, 0.32, { 0.35, 0.5 })
	obj(st, "Ember", pick(st, Zk.Wings), { tex = M.TX.Ember, rate = 2, life = { 0.9, 1.2 }, size = POP(0.09), speed = { 0.08, 0.15 },
		acc = V3(0, 0.35, 0), rot = { -30, 30 }, rs = { -60, 60 }, le = 0.6 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(110, 60, 110), NIGHT)
end
-- G2 «Ночная стража»: с каменных крыльев срываются каменные летучие мыши с красными глазами, ночной
-- фиолетово-серый дым с красным отсветом поднимается, красные угольки летят вверх, жилы и глаза мерцают.
VARS.G2 = function(st)
	local Zk = Z.Gargoyle
	local all = pick(st, Zk.Body)
	wisp(st, 1.1, pick(st, Zk.Body, zGE(-0.25)), rgb(255, 110, 100), rgb(120, 70, 130), NIGHT, 0.1, 0.25)
	dust(st, 0.9, all, WHITE, rgb(200, 170, 210), STONED, -0.04, 0.5)
	obj(st, "StoneBats", cat(pick(st, Zk.Wings), pick(st, Zk.Body, zIn(-0.15, 0.1))), { tex = M.TX.StoneBat, rate = 2.2, life = { 1.4, 1.8 },
		size = POP(0.22), speed = { 0.3, 0.45 }, acc = V3(0, 0.12, 0), rs = { -15, 15 }, le = 0.05 })
	zoneList(st, "Embers", { tex = M.TX.Glow, rate = 6, life = { 0.6, 0.9 }, size = tw(0.08), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 220, 180) }, { 1, RED } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, pick(st, Zk.Glow))
	glints(st, 0.9, pick(st, Zk.Glow, nil, 0.9), RED)
	orbs(st, 0.5, pick(st, Zk.Eyes), RED, 0.34, { 0.35, 0.5 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(130, 60, 140), NIGHT)
end
-- G3 (меш) «Раскол»: клон меша в ForceField с маской трещин — по камню расходятся светящиеся красные трещины.
-- Внутри от гарды к острию бежит лавовый свет по жилам, сыплется крошка, глаза горят.
VARS.G3 = function(st)
	local Zk = Z.Gargoyle
	shell(st, st.body, rgb(255, 50, 60), M.TX.FFStone, 0, 0.035)
	local veins = pick(st, Zk.Glow, zGE(-0.2), 0.9)
	dust(st, 0.6, pick(st, Zk.Body, nil, 0.9), rgb(220, 225, 240), STONE, STONED, -0.06, 0.25)
	glints(st, 1.4, veins, EMBER, 0.3, runW(-0.15, 0.68, 0.09, 1.4, 0.5))
	orbs(st, 1.1, veins, RED, 0.24, nil, runW(-0.15, 0.68, 0.08, 1.4, 0.5))
	orbs(st, 0.5, pick(st, Zk.Eyes), RED, 0.32, { 0.35, 0.5 })
	obj(st, "Crumbs", pick(st, Zk.Body), { tex = M.TX.GargoyleA, atlas = "cell0", rate = 2.2, life = { 0.8, 1.1 }, size = POP(0.08), speed = { 0.05, 0.15 },
		drag = 0.3, acc = V3(0, -1.3, 0), rot = { 0, 360 }, rs = { -200, 200 }, le = 0 })
end
---------------------------------------------------------------- SPIDERQUEEN (фиолетовая королева-паук, лаймовые прожилки-паутина на клинке, красные гемы)
local PURP, LIMEs, REDs, DARKP, LILAC = rgb(160, 70, 240), rgb(185, 255, 40), rgb(255, 35, 70), rgb(40, 15, 60), rgb(215, 170, 255)
-- S1 «Логово королевы»: на гарде и лапах проявляется и тает паутина, паучки спускаются с ножа на нитях,
-- фиолетовая пыль, лаймовые звёзды на прожилках клинка, красные гемы-глаза мерцают.
VARS.S1 = function(st)
	local Zk = Z.SpiderQueen
	local all = pick(st, Zk.Body)
	dust(st, 1.1, all, WHITE, LILAC, PURP, -0.03)
	wisp(st, 0.8, pick(st, Zk.Body, zGE(-0.25)), LILAC, PURP, DARKP, 0.08, 0.4)
	zoneList(st, "Webs", { tex = M.TX.Web, rate = 2.5, life = { 1.0, 1.4 }, size = GROW(0.3), speed = { 0, 0 }, rot = { 0, 360 }, rs = { 0, 0 },
		tr = FADE, le = 0.6, z = 0.05, big = true }, cat(pick(st, Zk.Legs), pick(st, Zk.Web, nil, 1.3), pick(st, Zk.Body, zLE(-0.15), 0.8)))
	obj(st, "Spiders", cat(pick(st, Zk.Legs), pick(st, Zk.Body, zGE(-0.15))), { tex = M.TX.SpiderA, atlas = "cell0", rate = 2.2, life = { 1.4, 1.8 },
		size = POP(0.13), speed = { 0.04, 0.1 }, drag = 0.5, acc = V3(0, -0.2, 0), rot = { -12, 12 }, rs = { 0, 0 }, le = 0.25 })
	glints(st, 1.0, pick(st, Zk.Glow, zGE(-0.1), 0.9), LIMEs)
	orbs(st, 0.6, pick(st, Zk.Gem), REDs, 0.26, { 0.3, 0.45 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(130, 60, 200), DARKP)
end
-- S2 «Королевский яд»: с лаймовых прожилок клинка проступают и капают капли яда, пузыри яда поднимаются и лопаются,
-- ядовитые лаймово-фиолетовые завитки, лаймовая пыль, красные гемы мерцают.
VARS.S2 = function(st)
	local Zk = Z.SpiderQueen
	local blade = pick(st, Zk.Glow, zGE(-0.1))
	dust(st, 1.0, pick(st, Zk.Body), WHITE, LIMEs, PURP, -0.02)
	wisp(st, 1.1, pick(st, Zk.Body, zGE(-0.25)), rgb(220, 255, 140), LIMEs, DARKP, 0.1, 0.45)
	obj(st, "Venom", cat(blade, pick(st, Zk.Body, zGE(0.35), 0.6)), { tex = M.TX.Venom, rate = 3, life = { 0.9, 1.2 },
		size = NS({ { 0, 0 }, { 0.25, 0.11 }, { 0.85, 0.12 }, { 1, 0 } }), speed = { 0, 0.02 }, drag = 0, acc = V3(0, -1.2, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.4 })
	obj(st, "Bubbles", blade, { tex = M.TX.Bubble, rate = 3, life = { 0.9, 1.3 }, size = NS({ { 0, 0 }, { 0.8, 0.11 }, { 0.92, 0.15 }, { 1, 0 } }),
		tr = NS({ { 0, 0.1 }, { 0.9, 0.15 }, { 1, 1 } }), speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, 0.25, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.35 })
	glints(st, 0.9, pick(st, Zk.Glow, zGE(-0.1), 0.9), LIMEs)
	orbs(st, 0.5, pick(st, Zk.Gem), REDs, 0.26, { 0.3, 0.45 })
	haze(st, 1.0, pick(st, Zk.Body, zIn(-0.3, 0.5), 1.3), rgb(140, 220, 60), DARKP)
end
-- S3 (меш) «Шёлковый кокон»: клон меша в ForceField с маской паутины — нож оплетён светящимся шёлком.
-- Внутри по лаймовым прожилкам от гарды к острию бежит яд, проявляются паучки, на лапах — паутинки.
VARS.S3 = function(st)
	local Zk = Z.SpiderQueen
	shell(st, st.body, rgb(200, 140, 255), M.TX.FFWeb, 0, 0.035)
	local blade = pick(st, Zk.Glow, zGE(-0.1), 0.9)
	dust(st, 0.7, pick(st, Zk.Body, nil, 0.9), WHITE, LILAC, PURP, -0.02)
	glints(st, 1.4, cat(blade, pick(st, Zk.Body, zGE(0.35), 0.6)), LIMEs, 0.3, runW(-0.1, 0.6, 0.08, 1.4, 0.5))
	orbs(st, 1.1, cat(blade, pick(st, Zk.Body, zGE(0.35), 0.6)), LIMEs, 0.24, nil, runW(-0.1, 0.6, 0.07, 1.4, 0.5))
	zoneList(st, "SpiderIn", { tex = M.TX.SpiderA, atlas = "cell0", rate = 1.6, life = { 0.9, 1.3 }, size = POP(0.11), speed = { 0, 0.02 },
		rot = { -15, 15 }, rs = { 0, 0 }, le = 0.3, z = 0.3, big = true }, pick(st, Zk.Body, zIn(-0.2, 0.3), 0.8))
	zoneList(st, "Webs", { tex = M.TX.Web, rate = 1.6, life = { 1.0, 1.4 }, size = GROW(0.26), speed = { 0, 0 }, rot = { 0, 360 }, rs = { 0, 0 },
		tr = FADE, le = 0.6, z = 0.05, big = true }, cat(pick(st, Zk.Legs), pick(st, Zk.Web, nil, 1.3)))
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicBFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicBFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local k = body.Size.Z / Z[knife].REFZ
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, shells = {}, t = 0, k = k, sm = k / 3 }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for i, h in st.shells do -- оболочка не двигается, только «дышит» прозрачностью (2.6 с)
		h.p.CFrame = cf * h.rel
		h.p.Transparency = math.clamp(h.base + 0.12 * (0.5 + 0.5 * math.sin(t * math.pi * 2 / 2.6 + i)), 0, 1)
	end
	if dt <= 0 then return end
	for _, s in st.srcs do
		for _, z in s.zones do z.p.CFrame = cf * z.cf end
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
