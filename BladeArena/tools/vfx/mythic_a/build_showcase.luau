local MODULE_SRC = [=====[--!nocheck
-- MythicAFx (vfx-mythicA, 24.11.2026): Mythic-варианты для Kunai «Oni», Kunai «Void», Tactical «Mummy», Tanto «Christmas Tree». В игре НЕ включён.
-- Подход = Sugar Rush 4n / Frost Demon F1 / Boo B2 (утверждён Daniil): частицы РОЖДАЮТСЯ на ноже / в его объёме и мерцают на месте,
-- плотно и дымчато, тематические формы (свои атласы). Зоны-эмиттеры сняты с НАСТОЯЩЕЙ геометрии ножа (EditableMesh, 2500 точек
-- на меш, k-means → эллипсоиды; tools/vfx/frost_boo/measure_zones.luau, замер 24.11 на ножах ScaleTo(3)).
-- Вариант 3 у каждого ножа: меш = клон меша самого ножа (или его Neon-части) в ForceField, чуть раздут; меш не двигается
-- (только «дышит» прозрачностью), ВНУТРИ рождаются и бегут частицы.
-- API: st = build(body, "O1".."T3", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st); budget(st).
-- Частицы эмитятся вручную (Rate = 0): одинаково в Edit и Play. Дым — alpha (не светится), огонь/блики — additive.
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_*: завиток 2x2, пыль-кластер 2x2, звезда
	Glow = id(1075864321), SmokeSoft = id(14006773822), FireAnime = id(16676544947),
	Snowflake = id(1190797289), Crystal = id(80860087099484),
	-- свои (vfx-mythicA, tools/vfx/mythic_a/gen_mythic_a_tex.py, Open Cloud, Approved); image-id в скобках — decal
	OniSeal = id(101942282819419),     -- 鬼 · мицудомоэ · 魔 · 炎 (2x2)          (decal 76269477606675)
	OniPetal = id(102157638651555),   -- 4 лепестка сакуры (2x2)                (decal 127747764030444)
	VoidShard = id(129243682873694), -- 3 осколка + разлом (2x2)               (decal 135422991580567)
	VoidSpiral = id(128790408585542), -- спираль-воронка                      (decal 105615784649519)
	MummyGlyph = id(77336865164182), -- скарабей · анкх · око Гора · анкх    (decal 80378045128556)
	Bandage = id(95487533874164), -- полоска бинта                         (decal 70892541821014)
	Xmas = id(110366459675396),          -- шар · леденец · подарок · остролист   (decal 122442176418718)
	FFOni = id(100600643783287), FFVoid = id(137187547792295), FFMummy = id(123143474235235), FFXmas = id(95395864688505),
}
M.LITE = 0.35
M.DENS = 1.75
M.SIZE = 1.4 -- проход 2: крупнее и плотнее (Mythic)
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local FADE = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.3 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()

-- ЗОНЫ (body-space, studs при Body.Size.Z = REFZ, ножи ScaleTo(3)): {x,y,z, sx,sy,sz}
local Z = {
	Oni = { REFZ = 4.5287,
		body = { { -0.077, 0.003, -1.814, 0.403, 0.165, 0.636 }, { 0.185, 0.004, -1.599, 0.244, 0.194, 0.352 }, { -0.068, 0.007, -1.324, 0.372, 0.235, 0.357 },
			{ 0.028, -0.022, -1.077, 0.299, 0.411, 0.272 }, { -0.023, 0.047, -0.777, 0.295, 0.377, 0.309 }, { 0, -0.058, -0.562, 0.322, 0.33, 0.268 },
			{ 0.008, 0.019, -0.356, 0.313, 0.407, 0.232 }, { -0.009, 0.009, -0.102, 0.311, 0.383, 0.285 }, { 0.023, -0.002, 0.293, 0.363, 0.435, 0.286 },
			{ -0.119, 0, 0.561, 0.438, 0.296, 0.401 }, { 0.371, 0, 0.636, 0.474, 0.213, 0.561 }, { -0.439, -0.001, 0.746, 0.378, 0.216, 0.565 },
			{ 0.013, -0.008, 1.145, 0.545, 0.186, 0.523 }, { 0.002, 0.001, 1.692, 0.307, 0.129, 0.734 } },
		glow = { { -0.079, 0, -1.533, 0.247, 0.119, 0.31 }, { 0.087, 0.002, -1.43, 0.214, 0.116, 0.307 }, { -0.107, 0.016, -0.407, 0.137, 0.251, 0.06 },
			{ 0.039, 0.115, -0.406, 0.218, 0.206, 0.06 }, { 0.035, -0.102, -0.406, 0.235, 0.214, 0.06 }, { -0.113, -0.001, 0.278, 0.165, 0.287, 0.06 },
			{ 0.039, 0.133, 0.28, 0.249, 0.236, 0.06 }, { 0.056, -0.119, 0.28, 0.256, 0.232, 0.06 }, { -0.001, -0.006, 1.058, 0.064, 0.264, 0.456 },
			{ -0.001, 0, 1.562, 0.06, 0.2, 0.516 } },
		eyes = { { 0.003, 0.004, 0.511, 0.12, 0.458, 0.269 } },
		horns = { { 0.371, 0, 0.636, 0.474, 0.213, 0.561 }, { -0.439, -0.001, 0.746, 0.378, 0.216, 0.565 } },
	},
	Void = { REFZ = 2.6486,
		body = { { 0.007, -0.003, -1.093, 0.541, 0.228, 0.465 }, { 0.001, -0.011, -0.703, 0.316, 0.372, 0.272 }, { -0.001, 0.013, -0.449, 0.303, 0.399, 0.249 },
			{ -0.017, -0.049, -0.205, 0.301, 0.343, 0.271 }, { 0.021, 0.022, 0.019, 0.304, 0.369, 0.231 }, { -0.007, 0.003, 0.276, 0.292, 0.401, 0.257 },
			{ 0.003, -0.003, 0.642, 0.309, 0.392, 0.248 }, { -0.203, -0.003, 0.826, 0.345, 0.248, 0.297 }, { 0.203, -0.001, 0.83, 0.363, 0.248, 0.287 },
			{ 0.003, 0.004, 1.09, 0.474, 0.214, 0.406 } },
		glow = { { 0.066, 0.003, -1.143, 0.271, 0.152, 0.265 }, { -0.063, -0.006, -1.022, 0.275, 0.144, 0.284 }, { 0.016, -0.095, -0.031, 0.297, 0.197, 0.06 },
			{ -0.017, 0.092, -0.028, 0.302, 0.198, 0.06 }, { 0.055, -0.015, 0.756, 0.171, 0.248, 0.163 }, { -0.088, 0.008, 0.808, 0.086, 0.248, 0.191 },
			{ 0.018, -0.002, 0.926, 0.156, 0.263, 0.185 }, { -0.063, 0.004, 1.239, 0.27, 0.206, 0.215 }, { 0.144, -0.002, 1.304, 0.204, 0.14, 0.26 },
			{ -0.048, 0.001, 1.454, 0.283, 0.215, 0.313 }, { 0.003, -0.002, 1.915, 0.264, 0.144, 0.314 }, { -0.001, -0.002, 2.322, 0.06, 0.134, 0.405 } },
		core = { { -0.001, 0, 0.815, 0.165, 0.352, 0.167 } },
		shards = { { -0.144, 0, 1.592, 0.318, 0.176, 0.548 }, { 0.16, 0.002, 1.6, 0.317, 0.165, 0.645 }, { 0.011, 0, 2.096, 0.32, 0.132, 0.286 },
			{ -0.002, -0.001, 2.401, 0.178, 0.097, 0.353 } },
		splinters = { { 0.436, 0.183, 1.098, 0.089, 0.124, 0.221 }, { -0.424, -0.211, 1.146, 0.087, 0.121, 0.196 }, { -0.197, 0.429, 1.363, 0.121, 0.079, 0.176 },
			{ 0.221, -0.418, 1.435, 0.118, 0.075, 0.157 } },
	},
	Mummy = { REFZ = 3.5898,
		body = { { -0.001, 0.005, -1.546, 0.227, 0.251, 0.316 }, { -0.001, 0.002, -1.251, 0.242, 0.29, 0.303 }, { 0.013, 0.001, -0.944, 0.241, 0.285, 0.322 },
			{ -0.018, 0.003, -0.638, 0.314, 0.317, 0.256 }, { -0.171, -0.17, -0.456, 0.266, 0.26, 0.387 }, { 0.188, 0.172, -0.429, 0.213, 0.247, 0.367 },
			{ -0.172, 0.185, -0.401, 0.269, 0.242, 0.384 }, { 0.188, -0.181, -0.379, 0.2, 0.216, 0.41 }, { 0.102, 0.02, -0.144, 0.207, 0.297, 0.217 },
			{ -0.092, -0.011, -0.131, 0.207, 0.298, 0.199 }, { -0.024, -0.006, 0.18, 0.297, 0.142, 0.314 }, { -0.011, 0, 0.503, 0.301, 0.142, 0.344 },
			{ -0.023, 0, 0.876, 0.281, 0.147, 0.375 }, { -0.026, 0.007, 1.372, 0.242, 0.122, 0.581 } },
		glow = { { -0.009, -0.001, -0.098, 0.126, 0.139, 0.176 }, { -0.014, -0.001, 0.085, 0.137, 0.139, 0.191 }, { -0.008, 0, 0.296, 0.136, 0.144, 0.19 },
			{ -0.006, 0.001, 0.494, 0.141, 0.136, 0.205 }, { -0.009, 0.003, 0.704, 0.136, 0.145, 0.202 }, { -0.007, 0.001, 0.917, 0.136, 0.143, 0.21 },
			{ -0.017, 0.006, 1.135, 0.321, 0.137, 0.286 }, { -0.019, 0, 1.526, 0.246, 0.15, 0.41 } },
		eyes = { { 0.018, 0, -0.428, 0.118, 1.022, 0.404 } },
		gems = { { 0.001, -0.001, -1.72, 0.06, 0.106, 0.06 }, { 0.234, 0.234, -0.416, 0.065, 0.06, 0.06 }, { 0.227, -0.234, -0.399, 0.072, 0.06, 0.073 } },
		tails = { { 0.424, 0, -1.272, 0.19, 0.06, 0.272 }, { 0.301, 0.001, -0.97, 0.108, 0.06, 0.31 }, { 0.29, 0, -0.675, 0.164, 0.06, 0.295 },
			{ 0.26, 0.001, -1.007, 0.146, 0.06, 0.236 }, { 0.169, 0, -0.765, 0.149, 0.06, 0.232 } },
	},
	Tree = { REFZ = 3.8667,
		body = { { -0.006, 0.005, -1.769, 0.325, 0.349, 0.269 }, { 0.004, 0.002, -1.447, 0.257, 0.273, 0.459 }, { -0.007, 0.003, -0.897, 0.259, 0.265, 0.52 },
			{ 0.042, 0.012, -0.351, 0.358, 0.268, 0.352 }, { -0.207, -0.006, -0.13, 0.355, 0.402, 0.368 }, { 0.277, -0.005, 0.005, 0.36, 0.31, 0.397 },
			{ -0.288, -0.008, 0.158, 0.339, 0.264, 0.324 }, { 0.096, 0.002, 0.265, 0.401, 0.316, 0.322 }, { -0.158, -0.009, 0.584, 0.376, 0.273, 0.351 },
			{ 0.193, 0, 0.608, 0.307, 0.287, 0.301 }, { -0.142, -0.012, 0.946, 0.269, 0.302, 0.359 }, { 0.142, 0.007, 0.95, 0.281, 0.279, 0.319 },
			{ 0.002, 0.002, 1.308, 0.372, 0.304, 0.3 }, { 0.001, -0.004, 1.652, 0.228, 0.303, 0.414 } },
		garA = { { 0.046, 0.009, 0.268, 0.513, 0.379, 0.265 }, { 0.144, 0.011, 0.638, 0.06, 0.407, 0.06 }, { -0.09, 0.009, 0.774, 0.06, 0.407, 0.06 },
			{ 0.102, 0.001, 1.037, 0.062, 0.436, 0.06 }, { -0.08, 0.019, 1.356, 0.185, 0.446, 0.442 } },
		garB = { { -0.092, -0.004, 0.35, 0.45, 0.38, 0.352 }, { 0.018, 0.004, 0.698, 0.06, 0.408, 0.06 }, { -0.108, -0.005, 0.985, 0.267, 0.422, 0.437 },
			{ -0.016, -0.137, 1.489, 0.28, 0.06, 0.276 }, { -0.022, 0.137, 1.492, 0.27, 0.06, 0.271 } },
		star = { { -0.056, 0.004, 1.901, 0.391, 0.182, 0.326 }, { 0.073, -0.002, 2.076, 0.32, 0.18, 0.264 } },
		core = { { 0.001, 0.003, -0.063, 0.212, 0.58, 0.214 } },
	},
}
M.ZONES = Z
local KNIFE = { O = "Oni", V = "Void", M = "Mummy", T = "Tree" }

local function pick(st, list, cond, grow)
	local k, g = st.k, grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * k * g
			table.insert(zl, { cf = CFrame.new(r[1] * k, r[2] * k, r[3] * k), size = size, w = size.X * size.Z, z = r[3] * k })
		end
	end
	return zl
end
local function cat(...) local t = {} for _, l in { ... } do for _, v in l do table.insert(t, v) end end return t end
local function zLE(v) return function(r) return r[3] <= v end end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
function M.scaleNS(ns, k) if k == 1 then return ns end local t = {} for _, p in ns.Keypoints do table.insert(t, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end return NumberSequence.new(t) end
local function zoneList(st, name, o, zl)
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MA_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = M.scaleNS(o.size, o.nosize and 1 or M.SIZE),
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = o.fb4 == "loop" and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
			if o.fb4 == "loop" then e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true end
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
local function shell(st, part, col, tex, tr, pad, mul)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MA_Shell_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Size = part.Size * (mul or 1) + V3(pad, pad, pad)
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
local function wisp(st, k, zl, c1, c2, c3, ay, le, tr)
	return zoneList(st, "Wisp", { tex = M.TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = tr or NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.5, c2 }, { 1, c3 } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, ay, 0), rs = { -25, 25 }, le = le or 0.45, z = -0.15 }, zl)
end
local function glints(st, k, zl, c, tex, size, wfn)
	return zoneList(st, "Glint", { tex = tex or M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = tex and { 0, 360 } or { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn }, zl)
end
local function orbs(st, k, zl, c, size, life, wfn)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25, wfn = wfn }, zl)
end
local function haze(st, k, zl, c1, c2, le)
	return zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = le or 0.3, z = -0.6, locked = false, nodens = true, nosize = true }, zl)
end
-- тематические «печати/символы»: проявляются на поверхности, стоят/чуть дрейфуют, гаснут
local function sigils(st, k, zl, tex, c1, c2, size, o)
	o = o or {}
	return zoneList(st, o.name or "Sigil", { tex = tex, atlas = true, rate = 2.5 * k, life = o.life or { 0.9, 1.3 }, size = NS({ { 0, size * 0.4 }, { 0.2, size }, { 1, size * 0.9 } }),
		tr = o.tr or FADE, col = CS({ { 0, c1 }, { 1, c2 } }), speed = o.speed or { 0, 0.03 }, acc = o.acc or V3(0, 0.08, 0), rot = o.rot or { -15, 15 },
		rs = o.rs or { -8, 8 }, le = o.le or 1, br = o.br or 1.4, z = o.z or 0.28, locked = o.locked, style = o.style }, zl)
end
-- бегунок: вес зоны по близости к точке u∈[0,1] вдоль z
local function runW(z0, z1, w, period, pause)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = (st.t % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		return math.exp(-((zone.z - zr) / (w * st.k)) ^ 2) * 3
	end
end
-- мигание гирлянды: зоны поочерёдно (фаза по индексу)
local function blinkW(period, phase)
	return function(st, zone)
		local i = zone.z * 7 + (phase or 0)
		return 0.15 + math.max(0, math.sin(st.t * 2 * math.pi / period + i)) ^ 3 * 2
	end
end

-- палитры
local CRIMSON, BLOOD, EMBER, OGOLD, SOOT = rgb(255, 40, 60), rgb(120, 0, 20), rgb(255, 120, 40), rgb(255, 200, 70), rgb(25, 6, 12)
local SAKURA = rgb(255, 150, 180)
local MAGENTA, VPURP, VDEEP, VWHITE, VBLACK = rgb(255, 46, 224), rgb(150, 60, 255), rgb(40, 10, 80), rgb(245, 225, 255), rgb(12, 4, 24)
local CURSE, CURSE_L, SAND, SAND_D, GOLDM, LINEN = rgb(60, 255, 75), rgb(190, 255, 120), rgb(235, 200, 130), rgb(150, 110, 60), rgb(255, 210, 80), rgb(240, 230, 205)
local PINE, XRED, XGOLD, XGREEN, SNOW, ICEB = rgb(40, 170, 90), rgb(255, 36, 64), rgb(255, 200, 58), rgb(90, 255, 120), rgb(235, 248, 255), rgb(150, 210, 255)

local VARS = {}
---------------------------------------------------------------- ONI (красный кунай, маска они с жёлтыми глазами, рога-полумесяцы)
-- O1 «Пламя Они»: багровое демоническое пламя поднимается от маски и рогов, по клинку стелется чёрно-багровый дым (alpha),
-- на клинке и рукояти проявляются горящие печати 鬼 / 魔 / 炎 / мицудомоэ, на красной линии клинка вспыхивают блики,
-- из глаз маски сыплются оранжевые искры.
VARS.O1 = function(st)
	local Zk = Z.Oni
	local mask = cat(pick(st, Zk.horns), pick(st, Zk.body, zIn(0.2, 0.6)))
	local blade = pick(st, Zk.body, zGE(0.9))
	local line = pick(st, Zk.glow, zGE(0.9), 0.9)
	zoneList(st, "OniFire", { tex = M.TX.FireAnime, fb4 = true, rate = 10, life = { 0.45, 0.65 }, size = NS({ { 0, 0.18 }, { 0.3, 0.3 }, { 1, 0.05 } }),
		speed = { 0.02, 0.06 }, acc = V3(0, 0.9, 0), rot = { -12, 12 }, rs = { 0, 0 }, col = CS({ { 0, rgb(255, 230, 160) }, { 0.35, CRIMSON }, { 1, BLOOD } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.25 }, { 1, 1 } }), le = 0.85, br = 1.5, z = 0.15, style = SURF }, mask)
	wisp(st, 0.9, cat(blade, pick(st, Zk.body, zIn(-0.9, 0.2))), rgb(90, 20, 30), rgb(45, 8, 16), SOOT, 0.1, 0, NS({ { 0, 1 }, { 0.25, 0.35 }, { 0.7, 0.45 }, { 1, 1 } }))
	sigils(st, 1.0, cat(blade, pick(st, Zk.body, zIn(-1.4, 0))), M.TX.OniSeal, rgb(255, 220, 200), CRIMSON, 0.3)
	glints(st, 0.9, line, CRIMSON)
	orbs(st, 0.6, line, rgb(255, 60, 60), 0.26)
	zoneList(st, "EyeSpark", { tex = M.TX.Glow, rate = 5, life = { 0.5, 0.8 }, size = tw(0.1), speed = { 0.1, 0.25 }, acc = V3(0, 0.4, 0), drag = 0.6,
		col = CS({ { 0, rgb(255, 245, 190) }, { 1, EMBER } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.3, locked = false }, pick(st, Zk.eyes))
	dust(st, 0.7, pick(st, Zk.body), rgb(255, 200, 190), CRIMSON, BLOOD, 0.04)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.4), 1.3), rgb(110, 10, 30), SOOT, 0)
end
-- O2 «Кровавая сакура»: с клинка и рогов срываются багрово-розовые лепестки и медленно кружат вокруг ножа; на красной линии
-- мерцают розово-белые звёзды, по ножу золотая пыль, маска «дышит» оранжевым светом глаз, тёмно-вишнёвая дымка.
VARS.O2 = function(st)
	local Zk = Z.Oni
	local upper = pick(st, Zk.body, zGE(0.2))
	local line = pick(st, Zk.glow, zGE(0.9), 0.9)
	zoneList(st, "Petal", { tex = M.TX.OniPetal, atlas = true, rate = 5, life = { 1.4, 1.9 }, size = POP(0.2), speed = { 0.15, 0.3 }, drag = 1.0,
		acc = V3(0.12, -0.12, 0), rot = { 0, 360 }, rs = { -120, 120 }, col = CS({ { 0, rgb(255, 220, 230) }, { 0.4, SAKURA }, { 1, CRIMSON } }),
		tr = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }), le = 0.35, br = 1.2, z = 0, locked = false, style = SURF }, upper)
	zoneList(st, "PetalIn", { tex = M.TX.OniPetal, atlas = true, rate = 4, life = { 0.7, 1.0 }, size = POP(0.14), speed = { 0, 0.02 }, rot = { 0, 360 }, rs = { -25, 25 },
		col = CS({ { 0, rgb(255, 230, 235) }, { 1, CRIMSON } }), tr = FADE, le = 0.5, z = 0.25 }, pick(st, Zk.body, nil, 0.9))
	glints(st, 1.0, line, SAKURA)
	dust(st, 0.9, pick(st, Zk.body), rgb(255, 240, 200), OGOLD, CRIMSON, -0.03)
	orbs(st, 0.5, pick(st, Zk.eyes), EMBER, 0.38, { 0.35, 0.5 })
	wisp(st, 0.6, pick(st, Zk.body, zIn(-0.9, 0.9)), rgb(255, 120, 150), CRIMSON, rgb(60, 0, 20), 0.12, 0.4)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.4), 1.3), rgb(150, 20, 60), rgb(40, 0, 20))
end
-- O3 (меш) «Аура Они»: клон меша ножа в ForceField с маской языков пламени — нож горит багровой аурой ровно по форме.
-- Внутри ауры проявляются и стоят печати, тлеют угольки; по красной линии от гарды к острию пробегает волна бликов.
VARS.O3 = function(st)
	local Zk = Z.Oni
	st.sh1 = shell(st, st.body, rgb(255, 40, 50), M.TX.FFOni, 0, 0.14 * st.k)
	local all = pick(st, Zk.body, nil, 0.9)
	local line = pick(st, Zk.glow, zGE(0.2), 0.9)
	sigils(st, 1.1, all, M.TX.OniSeal, rgb(255, 230, 210), CRIMSON, 0.24, { acc = V3(0, 0, 0), speed = { 0, 0 }, life = { 0.6, 0.9 } })
	zoneList(st, "Ember", { tex = M.TX.Glow, rate = 7, life = { 0.5, 0.8 }, size = tw(0.1), speed = { 0, 0.04 }, acc = V3(0, 0.12, 0),
		col = CS({ { 0, rgb(255, 230, 170) }, { 1, CRIMSON } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.3 }, all)
	glints(st, 1.4, line, CRIMSON, nil, 0.32, runW(0.2, 2.4, 0.3, 1.3, 0.5))
	orbs(st, 1.0, line, rgb(255, 80, 60), 0.24, nil, runW(0.2, 2.4, 0.25, 1.3, 0.5))
	orbs(st, 0.5, pick(st, Zk.eyes), EMBER, 0.36, { 0.35, 0.5 })
end

---------------------------------------------------------------- VOID (тёмный кунай, маджента-энергия, белое ядро, парящие осколки)
-- V1 «Разлом пустоты»: тёмная материя — чёрно-фиолетовый дым (alpha, «поглощает свет») стелется по клинку, к белому ядру
-- со всех сторон затягиваются искры (сходятся внутрь), осколки пустоты висят у парящих обломков и медленно крутятся,
-- маджента-блики на энергии клинка, ядро пульсирует.
VARS.V1 = function(st)
	local Zk = Z.Void
	local blade = cat(pick(st, Zk.glow, zGE(0.7)), pick(st, Zk.shards))
	wisp(st, 1.0, cat(blade, pick(st, Zk.body, zGE(0.5))), rgb(70, 20, 110), rgb(30, 6, 55), VBLACK, 0.05, 0, NS({ { 0, 1 }, { 0.25, 0.3 }, { 0.7, 0.4 }, { 1, 1 } }))
	zoneList(st, "Suck", { tex = M.TX.Glow, rate = 8, life = { 0.55, 0.7 }, size = NS({ { 0, 0.05 }, { 0.5, 0.09 }, { 1, 0.02 } }), speed = { -0.75, -0.6 },
		col = CS({ { 0, MAGENTA }, { 1, VWHITE } }), tr = NS({ { 0, 1 }, { 0.2, 0.1 }, { 1, 0 } }), le = 1, z = 0.35, style = SURF, rs = { 0, 0 } },
		pick(st, { { -0.001, 0, 0.815, 0.9, 0.9, 0.9 } }))
	zoneList(st, "VShard", { tex = M.TX.VoidShard, atlas = true, rate = 4, life = { 1.0, 1.4 }, size = POP(0.2), speed = { 0.02, 0.06 }, rot = { 0, 360 }, rs = { -40, 40 },
		col = CS({ { 0, VWHITE }, { 0.4, MAGENTA }, { 1, VPURP } }), le = 0.8, br = 1.3, z = 0.2 }, cat(pick(st, Zk.splinters, nil, 2.2), pick(st, Zk.shards, nil, 1.2)))
	glints(st, 1.2, cat(pick(st, Zk.glow, zGE(0.7), 0.9), pick(st, Zk.shards)), MAGENTA)
	orbs(st, 0.8, pick(st, Zk.core), VWHITE, 0.42, { 0.3, 0.45 })
	dust(st, 0.8, pick(st, Zk.body), VWHITE, MAGENTA, VDEEP, -0.02)
	haze(st, 1.0, pick(st, Zk.glow, zGE(0.6), 1.5), rgb(60, 10, 90), VBLACK, 0)
end
-- V2 «Космос пустоты»: внутри ножа открывается космос — на ядре и средних осколках медленно крутятся маджента-воронки,
-- по всему клинку мерцают звёзды (бело-сиреневые), туманность-пыль, крошечные осколки отлетают и тают.
VARS.V2 = function(st)
	local Zk = Z.Void
	local blade = cat(pick(st, Zk.glow, zGE(0.7), 0.9), pick(st, Zk.shards))
	zoneList(st, "Vortex", { tex = M.TX.VoidSpiral, rate = 2.2, life = { 1.0, 1.3 }, size = NS({ { 0, 0.15 }, { 0.3, 0.42 }, { 1, 0.2 } }), speed = { 0, 0 },
		rot = { 0, 360 }, rs = { -260, -200 }, col = CS({ { 0, VWHITE }, { 0.4, MAGENTA }, { 1, VPURP } }), tr = NS({ { 0, 1 }, { 0.25, 0.2 }, { 0.75, 0.35 }, { 1, 1 } }),
		le = 1, br = 1.3, z = 0.15 }, cat(pick(st, Zk.core), pick(st, Zk.shards, zLE(1.7))))
	glints(st, 1.3, blade, rgb(210, 160, 255), nil, 0.26)
	zoneList(st, "StarDot", { tex = M.TX.Glow, rate = 9, life = { 0.35, 0.6 }, size = tw(0.08), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, rgb(200, 170, 255) } }),
		tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.3 }, cat(blade, pick(st, Zk.body, zGE(0.4))))
	dust(st, 1.0, cat(blade, pick(st, Zk.body, zGE(0.4))), rgb(255, 200, 250), MAGENTA, VDEEP, 0)
	zoneList(st, "VShard", { tex = M.TX.VoidShard, atlas = true, rate = 2.5, life = { 0.9, 1.2 }, size = POP(0.13), speed = { 0.15, 0.3 }, drag = 1.2, rot = { 0, 360 },
		rs = { -90, 90 }, col = CS({ { 0, VWHITE }, { 1, MAGENTA } }), le = 0.8, z = 0, locked = false, style = SURF }, pick(st, Zk.splinters, nil, 1.6))
	haze(st, 1.0, pick(st, Zk.glow, zGE(0.6), 1.5), rgb(140, 40, 200), VDEEP)
end
-- V3 (меш) «Сосуд пустоты»: клон меша ножа (Body) + парящих осколков ShardMid/ShardTip в ForceField с маской туманности —
-- нож как стеклянный сосуд с космосом (клон тонкой энергии Glow почти не виден, проход 3). Внутри мерцают звёзды, к ядру затягиваются искры, по энергии к острию бежит волна бликов.
VARS.V3 = function(st)
	local Zk = Z.Void
	st.sh1 = shell(st, st.body, rgb(220, 70, 255), M.TX.FFVoid, 0, 0.14 * st.k) -- проход 3: оболочка всего ножа (на тонкой энергии Glow ForceField почти не виден)
	for _, n in { "ShardMid", "ShardTip" } do local p = st.body:FindFirstChild(n); if p and not st.lite then shell(st, p, rgb(200, 90, 255), M.TX.FFVoid, 0, 0.12 * st.k, 1.1) end end
	local blade = pick(st, Zk.glow, zGE(0.6), 0.85)
	zoneList(st, "StarDot", { tex = M.TX.Star4, rate = 9, life = { 0.3, 0.5 }, size = tw(0.18), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, rgb(220, 180, 255) } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.35 }, blade)
	zoneList(st, "Suck", { tex = M.TX.Glow, rate = 8, life = { 0.55, 0.7 }, size = NS({ { 0, 0.05 }, { 0.5, 0.08 }, { 1, 0.02 } }), speed = { -0.75, -0.6 },
		col = CS({ { 0, MAGENTA }, { 1, VWHITE } }), tr = NS({ { 0, 1 }, { 0.2, 0.1 }, { 1, 0 } }), le = 1, z = 0.35, style = SURF, rs = { 0, 0 } },
		pick(st, { { -0.001, 0, 0.815, 0.85, 0.85, 0.85 } }))
	glints(st, 1.3, blade, MAGENTA, nil, 0.3, runW(0.7, 2.4, 0.22, 1.2, 0.5))
	orbs(st, 1.0, blade, VPURP, 0.24, nil, runW(0.7, 2.4, 0.2, 1.2, 0.5))
	orbs(st, 0.5, pick(st, Zk.core), VWHITE, 0.4, { 0.3, 0.45 })
end

---------------------------------------------------------------- MUMMY (клинок в бинтах, зелёные прорези-проклятие, зелёные глаза, хвосты бинтов)
-- M1 «Проклятие фараона»: зелёное проклятое пламя поднимается от глаз и гарды, на клинке проявляются и всплывают золотые
-- иероглифы (скарабей, анкх, око Гора), песочная пыль (alpha) осыпается вниз, зелёные блики в прорезях клинка, зелёная дымка.
VARS.M1 = function(st)
	local Zk = Z.Mummy
	local guard = cat(pick(st, Zk.eyes), pick(st, Zk.body, zIn(-0.5, -0.1)))
	local blade = pick(st, Zk.body, zGE(0.1))
	local slots = pick(st, Zk.glow, nil, 0.9)
	zoneList(st, "CurseFire", { tex = M.TX.FireAnime, fb4 = true, rate = 6, life = { 0.45, 0.65 }, size = NS({ { 0, 0.15 }, { 0.3, 0.26 }, { 1, 0.04 } }),
		speed = { 0.02, 0.05 }, acc = V3(0, 0.8, 0), rot = { -12, 12 }, rs = { 0, 0 }, col = CS({ { 0, rgb(230, 255, 210) }, { 0.35, CURSE }, { 1, rgb(10, 90, 30) } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), le = 0.85, br = 1.5, z = 0.15, style = SURF }, guard)
	sigils(st, 1.1, blade, M.TX.MummyGlyph, rgb(255, 245, 200), GOLDM, 0.26, { acc = V3(0, 0.12, 0), life = { 1.1, 1.5 }, le = 0.8 })
	zoneList(st, "Sand", { tex = M.TX.Dust, atlas = true, rate = 6, life = { 1.0, 1.4 }, size = NS({ { 0, 0.3 }, { 1, 0.5 } }), speed = { 0.02, 0.05 }, acc = V3(0, -0.35, 0),
		col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.75, 0.35 }, { 1, 1 } }), le = 0.15, rs = { -15, 15 }, z = 0.05 }, pick(st, Zk.body))
	glints(st, 1.0, slots, CURSE)
	orbs(st, 0.7, slots, CURSE, 0.24)
	dust(st, 0.6, cat(slots, guard), rgb(220, 255, 200), CURSE, rgb(10, 70, 30), 0.03)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.2), 1.4), rgb(40, 140, 60), rgb(20, 40, 20))
end
-- M2 «Бинты и песок»: с клинка и хвостов бинтов отслаиваются полоски бинта и плывут, кружась; песок струится вниз,
-- из зелёных прорезей поднимаются искры проклятия, глаза горят, у гарды мерцают маленькие скарабеи.
VARS.M2 = function(st)
	local Zk = Z.Mummy
	local blade = pick(st, Zk.body, zGE(0.1))
	local slots = pick(st, Zk.glow, nil, 0.9)
	zoneList(st, "Bandage", { tex = M.TX.Bandage, rate = 3.2, life = { 1.4, 1.9 }, size = POP(0.32), speed = { 0.12, 0.25 }, drag = 1.0, acc = V3(0.1, 0.08, 0),
		rot = { 0, 360 }, rs = { -70, 70 }, col = CS({ { 0, LINEN }, { 1, rgb(200, 185, 150) } }), tr = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }),
		le = 0, br = 1, z = 0, locked = false, style = SURF }, cat(blade, pick(st, Zk.tails, nil, 1.3)))
	zoneList(st, "Sand", { tex = M.TX.Dust, atlas = true, rate = 8, life = { 1.0, 1.4 }, size = NS({ { 0, 0.3 }, { 1, 0.5 } }), speed = { 0.02, 0.05 }, acc = V3(0, -0.4, 0),
		col = CS({ { 0, rgb(255, 230, 160) }, { 1, SAND_D } }), tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), le = 0.25, rs = { -15, 15 }, z = 0.05 }, pick(st, Zk.body))
	zoneList(st, "CurseSpark", { tex = M.TX.Glow, rate = 7, life = { 0.5, 0.8 }, size = tw(0.1), speed = { 0.05, 0.12 }, acc = V3(0, 0.45, 0),
		col = CS({ { 0, rgb(230, 255, 200) }, { 1, CURSE } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25, locked = false }, slots)
	glints(st, 0.8, slots, CURSE)
	orbs(st, 0.6, pick(st, Zk.eyes), CURSE, 0.36, { 0.35, 0.5 })
	sigils(st, 0.6, pick(st, Zk.body, zIn(-0.7, -0.1)), M.TX.MummyGlyph, rgb(255, 240, 180), GOLDM, 0.18, { acc = V3(0, 0, 0), speed = { 0, 0 } })
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.2), 1.4), rgb(180, 150, 90), rgb(60, 45, 25), 0)
end
-- M3 (меш) «Саван»: клон меша ножа в ForceField с маской косых полос бинтов — нож окутан призрачным зелёным саваном.
-- Внутри стоят и мерцают иероглифы, по прорезям клинка к острию бежит зелёная волна, глаза пульсируют, сыплется песок.
VARS.M3 = function(st)
	local Zk = Z.Mummy
	st.sh1 = shell(st, st.body, rgb(90, 255, 110), M.TX.FFMummy, 0, 0.13 * st.k)
	local all = pick(st, Zk.body, nil, 0.9)
	local slots = pick(st, Zk.glow, nil, 0.9)
	sigils(st, 1.0, all, M.TX.MummyGlyph, rgb(255, 250, 210), GOLDM, 0.2, { acc = V3(0, 0, 0), speed = { 0, 0 }, life = { 0.6, 0.9 } })
	glints(st, 1.4, slots, CURSE, nil, 0.3, runW(-0.1, 1.6, 0.22, 1.2, 0.5))
	orbs(st, 1.1, slots, CURSE, 0.24, nil, runW(-0.1, 1.6, 0.2, 1.2, 0.5))
	orbs(st, 0.5, pick(st, Zk.eyes), CURSE, 0.36, { 0.35, 0.5 })
	zoneList(st, "Sand", { tex = M.TX.Dust, atlas = true, rate = 5, life = { 1.0, 1.4 }, size = NS({ { 0, 0.28 }, { 1, 0.45 } }), speed = { 0.02, 0.05 }, acc = V3(0, -0.35, 0),
		col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.75, 0.35 }, { 1, 1 } }), le = 0.2, rs = { -15, 15 }, z = 0.05 }, all)
end

---------------------------------------------------------------- CHRISTMAS TREE (клинок-ёлка, гирлянды золото+красное, звезда на острие)
-- T1 «Рождественская ночь»: огоньки гирлянд мигают волной (красные и золотые — на своих гирляндах), на звезде вспыхивают
-- золотые лучи-блики и сыплется золотая пыль, по ёлке мерцает иней-снежинки, вокруг падает редкий снег, холодная дымка.
VARS.T1 = function(st)
	local Zk = Z.Tree
	local tree = pick(st, Zk.body, zGE(0.2))
	orbs(st, 1.4, pick(st, Zk.garA, nil, 1.0), XGOLD, 0.3, { 0.3, 0.45 }, blinkW(1.4, 0))
	orbs(st, 1.4, pick(st, Zk.garB, nil, 1.0), XRED, 0.3, { 0.3, 0.45 }, blinkW(1.4, math.pi))
	glints(st, 0.9, pick(st, Zk.star, nil, 1.2), XGOLD, nil, 0.5)
	zoneList(st, "GoldFall", { tex = M.TX.Glow, rate = 6, life = { 0.8, 1.1 }, size = tw(0.08), speed = { 0.05, 0.15 }, acc = V3(0, -0.5, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 250, 210) }, { 1, XGOLD } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25, locked = false }, pick(st, Zk.star, nil, 1.2))
	zoneList(st, "Flake", { tex = M.TX.Snowflake, rate = 5, life = { 0.4, 0.6 }, size = tw(0.18), speed = { 0, 0 }, rs = { -40, 40 },
		col = CS({ { 0, WHITE }, { 1, ICEB } }), tr = NS({ { 0, 0 }, { 1, 0.15 } }), le = 1, br = 1.3, z = 0.32 }, tree)
	zoneList(st, "SnowFall", { tex = M.TX.Snowflake, rate = 3, life = { 1.6, 2.0 }, size = POP(0.1), speed = { 0.03, 0.07 }, acc = V3(0, -0.25, 0),
		rs = { -45, 45 }, col = CS({ { 0, WHITE }, { 1, ICEB } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.8, z = -0.2, locked = false }, pick(st, Zk.body))
	dust(st, 0.8, tree, SNOW, rgb(170, 255, 200), PINE, -0.03, 0.6)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.4, 1.8), 1.3), rgb(80, 140, 200), rgb(20, 40, 70))
end
-- T2 «Подарки»: из ёлки выпрыгивают и плывут ёлочные шары, леденцы, подарки и остролист (свой атлас), сыплется золотое
-- конфетти-сияние, звезда сияет, гирлянды тихо мерцают, снежная пыль.
VARS.T2 = function(st)
	local Zk = Z.Tree
	local tree = pick(st, Zk.body, zGE(0.2))
	zoneList(st, "Gifts", { tex = M.TX.Xmas, atlas = true, rate = 5, life = { 1.4, 1.8 }, size = POP(0.36), speed = { 0.3, 0.45 }, drag = 1.2, acc = V3(0, 0.05, 0),
		rot = { -20, 20 }, rs = { -50, 50 }, le = 0.05, z = -0.1, locked = false, style = SURF }, tree)
	zoneList(st, "Confetti", { tex = M.TX.Star4, rate = 7, life = { 0.6, 0.9 }, size = tw(0.16), speed = { 0.05, 0.15 }, acc = V3(0, -0.2, 0), rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, rgb(255, 250, 200) }, { 1, XGOLD } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.3 }, cat(tree, pick(st, Zk.star)))
	glints(st, 0.8, pick(st, Zk.star, nil, 1.2), XGOLD, nil, 0.5)
	orbs(st, 0.8, cat(pick(st, Zk.garA), pick(st, Zk.garB)), XGOLD, 0.22, { 0.3, 0.45 }, blinkW(1.8, 0))
	dust(st, 0.9, tree, SNOW, ICEB, PINE, -0.03, 0.6)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.4, 1.8), 1.3), rgb(160, 60, 70), rgb(30, 50, 40))
end
-- T3 (меш) «Снежный шар»: клон меша ёлки в ForceField с маской инея и огоньков — ёлка будто в искристом снегу.
-- Внутри стоят снежинки, огоньки гирлянд бегут волной от основания к звезде, звезда сияет.
VARS.T3 = function(st)
	local Zk = Z.Tree
	st.sh1 = shell(st, st.body, rgb(200, 255, 225), M.TX.FFXmas, 0, 0.12 * st.k)
	local tree = pick(st, Zk.body, zGE(0.2), 0.9)
	local gar = cat(pick(st, Zk.garA), pick(st, Zk.garB))
	zoneList(st, "Flake", { tex = M.TX.Snowflake, rate = 8, life = { 0.4, 0.6 }, size = tw(0.16), speed = { 0, 0 }, rs = { -30, 30 },
		col = CS({ { 0, WHITE }, { 1, ICEB } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, br = 1.3, z = 0.35 }, tree)
	orbs(st, 1.4, gar, XGOLD, 0.26, { 0.3, 0.45 }, runW(0.2, 2.1, 0.25, 1.4, 0.4))
	glints(st, 1.0, gar, XRED, nil, 0.26, runW(0.2, 2.1, 0.25, 1.4, 0.4))
	glints(st, 0.8, pick(st, Zk.star, nil, 1.2), XGOLD, nil, 0.5)
	dust(st, 0.5, tree, SNOW, ICEB, PINE, -0.03, 0.6)
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicAFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicAFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KNIFE[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, shells = {}, t = 0, k = body.Size.Z / Z[knife].REFZ }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for i, h in st.shells do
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
				if tot > 1e-4 then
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
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicA_v1 (плагин BA VFX Preview / вручную в Edit, MARun в Play).
-- Строит варианты MythicAFx на ножах слотов (атрибут MAVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicAFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MAVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = slot:GetAttribute("Lite") == true }) else warn("[MA] build " .. var .. ": " .. tostring(st)) end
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
function D.budgets() local o = {} for _, b in built do table.insert(o, b.var .. (b.lite and "L" or "") .. "=" .. string.format("%.0f", b.M.budget(b.st))) end return table.concat(o, " ") end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
]=====]
if _G.MADriver then pcall(_G.MADriver.stop) end
-- vfx-mythicA: пересборка витрины Workspace.VFX_Showcase.MythicA_v1 (place не сохраняется — запускать после перезапуска Studio).
-- Ножи: клоны ReplicatedStorage.Assets.KnifeSkins.<Knife>.<Skin>, ScaleTo(3). Чужое не трогает. Эффекты (MythicAFx) создаются Archivable=false.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicA_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicA_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(-80, 470, -140)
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
part("Backdrop", Vector3.new(92, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(50, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic A — Oni · Void · Mummy · Christmas Tree  |  1–2 только частицы, 3 меш-оболочка (клон ножа, ForceField)  |  снизу LOD")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = { "Kunai", "Oni" }, V = { "Kunai", "Void" }, M = { "Tactical", "Mummy" }, T = { "Tanto", "ChristmasTree" } }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", T = "ChristmasTree" }
local slots = {}
local TITLES = { O1 = "Пламя Они", O2 = "Кровавая сакура", O3 = "меш: Аура Они", V1 = "Разлом пустоты", V2 = "Космос пустоты", V3 = "меш: Сосуд пустоты",
	M1 = "Проклятие фараона", M2 = "Бинты и песок", M3 = "меш: Саван", T1 = "Рождественская ночь", T2 = "Подарки", T3 = "меш: Снежный шар" }
local x = -38.5
for _, k in { "O", "V", "M", "T" } do
	for i = 1, 3 do
		local v = k .. i
		table.insert(slots, { v, x, "A-" .. NAMES[k] .. "-" .. i .. (TITLES[v] and (" · " .. TITLES[v]) or "") })
		x += 7
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false, true } do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MAVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local src = SRC[s[1]:sub(1, 1)]
		local knife = KS[src[1]][src[2]]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (s[3]:match("^A%-[%w]+%-%d") .. " · LOD") or s[3])
		m.Parent = show
	end
end

local mod = Instance.new("ModuleScript"); mod.Name = "MythicAFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "MARun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина MythicA_v1 крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('MythicAFx'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Parent = show
show.Parent = SC
_G.MADriver = require(show.PreviewDriver:Clone()); _G.MADriver.start(show) -- в Edit сразу крутим (повторный запуск скрипта сам остановит прошлый)
return "ok"
