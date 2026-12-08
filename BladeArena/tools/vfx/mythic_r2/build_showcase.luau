-- vfx-mythicR2: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_R_v2 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.
-- Запуск эффектов: _G.MR2Driver = require(workspace.VFX_Showcase.Mythic_R_v2.PreviewDriver:Clone()); _G.MR2Driver.start(workspace.VFX_Showcase.Mythic_R_v2)
local MODULE_SRC = [=====[--!nocheck
-- MythicR2Fx v2 (vfx-mythicR2, 26.11.2026; база MythicRFx v1): Mythic-эффекты Kunai Oni / Kunai Void / Tactical Mummy / Hunter Honeyhunter / RoyalStiletto Gargoyle.
-- Правило Daniil (разбор Toxic X2 / Vampire V2): эффект = ДЕТАЛЬ НОЖА ОЖИЛА (линия горит, соты сочатся мёдом, трещины текут лавой),
-- а не объекты вокруг. Мало элементов, качественно; постоянно, без сценки; детали ножа не двигаются (только мягкое свечение Neon).
--   Oni O1 горящая жила / O2 глаза Они;  Void V1 осколки кристалла / V2 искрящие жилы;  Mummy M1 проклятый туман / M2 дыхание проклятия;
--   Honey H1 сочащиеся соты / H2 пчёлы из сот;  Gargoyle G1 лава в трещинах / G2 крошащийся камень.
-- Движок (зоны, булавки без Attachment, хвосты, спрайты) — из mythic_sig/engine.luau; эмиттеры на Rate, выбросы — pulse() (Rate на доли секунды).
-- API: st = build(body, "O1".."G2", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st); budget(st).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Glow = id(1075864321), Star4 = id(123734606274734), FireAnime = id(16676544947), Ring = id(74905868937775), StarG = id(105247013799788),
	HoneyA = id(131396164476269), Hex = id(70994472356227), HoneyDrop = id(88671823612537), GargoyleA = id(133121827224192), Dust = id(74232493728813),
}
M.LITE = 0.35
M.SPR = 1.5 -- общий множитель спрайтов (крупнее, читается с 5–6 studs)
M.PSZ = 1.35 -- общий множитель размеров частиц
local V3, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function scaleNS(ns, m)
	local k = {}
	for _, p in ns.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * m, p.Envelope * m)) end
	return NumberSequence.new(k)
end
local function sm01(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local CELL = function(i) return { Vector2.new((i % 2) * 256, math.floor(i / 2) * 256), Vector2.new(256, 256) } end

local Z = {}
-- ЗОНЫ 5 Mythic-ножей (vfx-f1, 26.11): сняты тем же measure_zones.luau (EditableMesh 2500 точек → k-means) с клонов ×3 на стенде Mythic_F1_v1.
Z.Oni = { REFZ = 4.5287,
	body = { { -0.073, 0.003, -1.825, 0.405, 0.164, 0.626 }, { 0.183, 0.005, -1.6, 0.25, 0.193, 0.35 }, { -0.086, 0, -1.354, 0.365, 0.224, 0.371 },
		{ 0.026, -0.015, -1.092, 0.298, 0.404, 0.286 }, { -0.022, 0.035, -0.777, 0.293, 0.395, 0.299 }, { 0.005, -0.048, -0.55, 0.328, 0.338, 0.26 },
		{ 0.005, 0.019, -0.34, 0.309, 0.417, 0.236 }, { -0.009, 0.009, -0.095, 0.312, 0.38, 0.275 }, { 0.023, -0.002, 0.293, 0.363, 0.435, 0.286 },
		{ -0.119, 0, 0.561, 0.438, 0.296, 0.401 }, { 0.371, 0, 0.636, 0.474, 0.213, 0.561 }, { -0.439, -0.001, 0.746, 0.378, 0.216, 0.565 },
		{ 0.013, -0.008, 1.145, 0.545, 0.186, 0.523 }, { 0.002, 0.001, 1.692, 0.307, 0.129, 0.734 } },
	glow = { { -0.079, 0, -1.533, 0.247, 0.119, 0.31 }, { 0.087, 0.002, -1.43, 0.214, 0.116, 0.307 }, { -0.093, -0.043, -0.407, 0.155, 0.25, 0.06 },
		{ 0.003, 0.127, -0.406, 0.25, 0.17, 0.06 }, { 0.073, -0.077, -0.405, 0.179, 0.253, 0.06 }, { -0.107, -0.036, 0.279, 0.172, 0.292, 0.06 },
		{ 0.072, -0.111, 0.28, 0.225, 0.25, 0.06 }, { 0.021, 0.136, 0.28, 0.271, 0.219, 0.06 }, { -0.001, -0.006, 1.058, 0.064, 0.264, 0.456 },
		{ -0.001, 0, 1.562, 0.06, 0.2, 0.516 } },
	eye = { { 0.003, 0.004, 0.511, 0.06, 0.458, 0.269 } },
}
Z.Void = { REFZ = 2.6486,
	body = { { 0.007, -0.003, -1.093, 0.541, 0.227, 0.465 }, { 0.001, -0.011, -0.703, 0.316, 0.372, 0.272 }, { -0.001, 0.013, -0.449, 0.303, 0.399, 0.249 },
		{ -0.017, -0.049, -0.205, 0.301, 0.343, 0.271 }, { 0.021, 0.022, 0.019, 0.304, 0.369, 0.231 }, { -0.007, 0.003, 0.276, 0.292, 0.401, 0.257 },
		{ 0.003, -0.003, 0.642, 0.309, 0.392, 0.248 }, { -0.203, -0.003, 0.826, 0.345, 0.248, 0.297 }, { 0.203, -0.001, 0.83, 0.363, 0.248, 0.287 },
		{ 0.003, 0.004, 1.09, 0.474, 0.214, 0.406 },
		-- осколки клинка (ShardMid/ShardTip/Splinters) — часть силуэта, пыль и по ним
		{ -0.144, 0, 1.592, 0.318, 0.176, 0.548 }, { 0.16, 0.002, 1.6, 0.317, 0.165, 0.645 }, { 0.011, 0, 2.096, 0.32, 0.132, 0.286 }, { -0.002, -0.001, 2.401, 0.178, 0.097, 0.353 } },
	glow = { { -0.082, -0.002, -1.128, 0.223, 0.148, 0.296 }, { 0.078, -0.002, -1.023, 0.22, 0.149, 0.291 }, { -0.001, 0.001, -0.03, 0.305, 0.374, 0.06 },
		{ -0.009, 0.05, 0.762, 0.269, 0.159, 0.168 }, { 0.015, -0.08, 0.816, 0.266, 0.1, 0.225 }, { -0.001, 0.023, 0.947, 0.164, 0.23, 0.243 },
		{ 0.107, 0, 1.281, 0.269, 0.174, 0.276 }, { -0.082, 0, 1.345, 0.278, 0.193, 0.356 }, { 0.003, -0.002, 1.906, 0.259, 0.149, 0.349 },
		{ -0.001, -0.002, 2.322, 0.06, 0.134, 0.405 } },
	core = { { -0.001, 0, 0.815, 0.165, 0.352, 0.167 } },
	shards = { { -0.144, 0, 1.592, 0.318, 0.176, 0.548 }, { 0.16, 0.002, 1.6, 0.317, 0.165, 0.645 }, { 0.011, 0, 2.096, 0.32, 0.132, 0.286 },
		{ 0.436, 0.183, 1.098, 0.089, 0.124, 0.221 }, { -0.321, 0.079, 1.244, 0.398, 0.4, 0.412 }, { 0.221, -0.418, 1.435, 0.118, 0.075, 0.157 } },
}
Z.Mummy = { REFZ = 3.5898,
	body = { { -0.002, 0.005, -1.501, 0.226, 0.257, 0.397 }, { 0.003, 0, -1.086, 0.248, 0.292, 0.398 }, { 0.104, -0.038, -0.638, 0.243, 0.314, 0.354 },
		{ -0.099, 0.045, -0.638, 0.255, 0.345, 0.316 }, { -0.177, -0.161, -0.432, 0.283, 0.321, 0.385 }, { 0.1, 0.206, -0.383, 0.47, 0.187, 0.362 },
		{ 0.193, -0.176, -0.335, 0.206, 0.252, 0.334 }, { -0.121, 0.028, -0.142, 0.212, 0.34, 0.328 }, { 0.069, -0.001, -0.098, 0.224, 0.245, 0.311 },
		{ -0.02, -0.001, 0.357, 0.3, 0.142, 0.438 }, { -0.014, -0.002, 0.807, 0.283, 0.147, 0.424 }, { -0.037, 0.004, 1.288, 0.26, 0.125, 0.683 } },
	glow = { { -0.011, 0, -0.048, 0.129, 0.142, 0.273 }, { -0.011, -0.003, 0.236, 0.138, 0.139, 0.256 }, { -0.005, 0.002, 0.478, 0.139, 0.139, 0.262 },
		{ -0.01, 0.003, 0.756, 0.135, 0.146, 0.28 }, { -0.012, 0.003, 1.045, 0.249, 0.137, 0.317 }, { -0.019, 0.001, 1.502, 0.264, 0.15, 0.455 } },
	eye = { { 0.02, 0, -0.511, 0.13, 1.029, 0.156 }, { 0.014, -0.001, -0.279, 0.092, 1.009, 0.12 } },
	gems = { { 0.001, -0.001, -1.72, 0.06, 0.106, 0.06 }, { 0.234, 0.234, -0.416, 0.065, 0.06, 0.06 }, { 0.227, -0.234, -0.399, 0.072, 0.06, 0.073 } },
	tails = { { 0.389, 0, -1.21, 0.252, 0.06, 0.402 }, { 0.293, 0, -0.758, 0.147, 0.06, 0.454 }, { 0.209, 0, -0.871, 0.213, 0.06, 0.471 } },
}
Z.Honey = { REFZ = 3.7977,
	body = { { -0.007, -0.011, -1.745, 0.313, 0.37, 0.232 }, { -0.001, 0.004, -1.516, 0.285, 0.294, 0.333 }, { 0.007, 0.006, -1.033, 0.279, 0.295, 0.461 },
		{ -0.012, -0.003, -0.621, 0.273, 0.278, 0.342 }, { 0.094, 0.013, -0.347, 0.194, 0.229, 0.233 }, { -0.072, -0.001, -0.345, 0.191, 0.248, 0.249 },
		{ -0.236, 0.005, -0.174, 0.238, 0.235, 0.267 }, { 0.242, 0.003, -0.169, 0.235, 0.238, 0.265 }, { 0.004, 0.002, -0.027, 0.249, 0.229, 0.336 },
		{ 0.001, 0.003, 0.395, 0.322, 0.225, 0.445 }, { 0.018, 0.006, 0.89, 0.364, 0.215, 0.475 }, { 0.03, 0.001, 1.405, 0.296, 0.159, 0.657 } },
	glow = { { -0.102, 0.007, -1.646, 0.06, 0.601, 0.06 }, { -0.005, -0.063, -0.986, 0.243, 0.136, 0.06 }, { 0.008, 0.066, -0.986, 0.235, 0.128, 0.06 },
		{ -0.272, 0.004, -0.253, 0.085, 0.306, 0.084 }, { 0.197, -0.089, -0.143, 0.244, 0.06, 0.154 }, { 0.209, 0.09, -0.141, 0.241, 0.06, 0.156 },
		{ 0, 0.082, -0.043, 0.143, 0.06, 0.252 }, { 0.001, -0.081, -0.034, 0.154, 0.06, 0.258 }, { -0.032, -0.004, 0.269, 0.128, 0.27, 0.323 },
		{ 0.015, 0.013, 0.835, 0.06, 0.253, 0.338 } },
	combs = { { 0.197, -0.089, -0.143, 0.244, 0.08, 0.154 }, { 0.209, 0.09, -0.141, 0.241, 0.08, 0.156 }, { 0, 0.082, -0.043, 0.143, 0.08, 0.252 },
		{ 0.001, -0.081, -0.034, 0.154, 0.08, 0.258 }, { 0, 0.001, -0.258, 0.084, 0.375, 0.086 }, { -0.413, 0, -0.113, 0.169, 0.127, 0.109 } },
	bees = { { 0.177, 0.305, -1.799, 0.119, 0.156, 0.198 }, { -0.353, -0.001, -1.714, 0.173, 0.092, 0.206 }, { 0.176, -0.309, -1.611, 0.12, 0.164, 0.197 } },
}
Z.Gargoyle = { REFZ = 4.2123,
	body = { { -0.158, -0.015, -1.945, 0.248, 0.253, 0.245 }, { -0.149, 0.008, -1.775, 0.244, 0.27, 0.208 }, { -0.19, -0.004, -1.462, 0.262, 0.326, 0.292 },
		{ -0.145, 0.007, -1.182, 0.26, 0.311, 0.215 }, { -0.17, -0.029, -0.903, 0.276, 0.322, 0.287 }, { -0.17, 0.015, -0.602, 0.275, 0.322, 0.24 },
		{ 0.046, -0.006, -0.318, 0.28, 0.284, 0.264 }, { -0.247, -0.029, -0.316, 0.279, 0.357, 0.295 }, { -0.064, 0.07, -0.103, 0.267, 0.289, 0.319 },
		{ 0.156, -0.025, -0.035, 0.391, 0.353, 0.265 }, { -0.302, -0.006, 0.033, 0.236, 0.309, 0.309 }, { -0.119, 0.004, 0.223, 0.271, 0.246, 0.413 },
		{ -0.168, -0.002, 0.774, 0.201, 0.164, 0.531 }, { -0.164, -0.005, 1.431, 0.116, 0.122, 0.863 },
		{ 0.376, -0.004, -0.349, 0.662, 0.151, 0.34 }, { -0.657, -0.003, -0.354, 0.603, 0.151, 0.348 } }, -- + крылья гарды
	glow = { { -0.191, -0.074, -1.978, 0.167, 0.123, 0.06 }, { -0.212, 0.055, -1.977, 0.161, 0.142, 0.06 }, { -0.083, 0.004, -1.977, 0.103, 0.175, 0.06 },
		{ -0.157, 0.139, -0.386, 0.201, 0.06, 0.203 }, { -0.154, -0.144, -0.384, 0.209, 0.06, 0.209 }, { -0.162, -0.005, 0.264, 0.06, 0.268, 0.279 },
		{ -0.162, -0.001, 0.566, 0.06, 0.243, 0.296 }, { -0.162, -0.013, 0.871, 0.06, 0.214, 0.296 }, { -0.163, -0.007, 1.17, 0.06, 0.186, 0.317 },
		{ -0.162, -0.005, 1.539, 0.06, 0.144, 0.371 },
		{ -0.622, -0.005, -0.382, 0.275, 0.173, 0.179 }, { 0.338, -0.003, -0.382, 0.298, 0.174, 0.179 } }, -- + светящиеся жилы крыльев
	eye = { { -0.014, -0.002, -0.015, 0.076, 0.538, 0.139 } },
}
M.ZONES = Z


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
local function spots(list, cond, dx)
	local t = {}
	for _, r in list do if not cond or cond(r) then table.insert(t, V3(r[1] + (dx or 0), r[2], r[3])) end end
	return t
end
local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
local function count(st, n, life) st.ps += n * life end
local function setFb(e, o)
	if o.atlas then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
	elseif o.fb4 then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
end
-- эмиттер-зоны с ручным Emit (размеры/скорости × k). o.dirCF — поворот направления (Top), o.inward — сфера «внутрь»
local function zoneList(st, name, o, zl)
	local sm = st.k
	local s = { zones = {}, rate = (o.rate or 0) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn, free = o.free, manual = o.manual }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local cf = z.cf * (o.dirCF or CFrame.identity)
		local p = inst("Part", { Name = "MR_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, sm * (o.nosc and 1 or M.PSZ)),
			Transparency = o.tr or NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1] * sm, o.speed[2] * sm),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * sm, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked == true, VelocityInheritance = 0, Squash = o.squash or NumberSequence.new(0),
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			ShapeInOut = o.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward,
			EmissionDirection = Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		setFb(e, o)
		table.insert(s.zones, { p = p, e = e, cf = cf, w = z.w, z = z.z })
		s.tot += z.w
	end
	if not o.manual then for _, z in s.zones do z.e.Rate = s.rate * z.w / math.max(s.tot, 1e-6) end end
	st.bud += s.rate * s.avg
	table.insert(st.srcs, s)
	return s
end
local function point(st, name, o, pos, r)
	r = r or 0.05
	return zoneList(st, name, o, { { cf = CFrame.new(pos * st.k), size = V3(r, r, r) * st.k, w = 1, z = pos.Z * st.k } })
end
local function burst(st, s, n, j)
	for _ = 1, n do
		local z = s.zones[j or rng:NextInteger(1, #s.zones)]
		if z then z.e:Emit(1); count(st, 1, s.avg) end
	end
end
-- Neon-части ножа: мягкое свечение (цвет), при destroy возвращаем
local function neon(st, names)
	local l = {}
	for _, n in names do
		local p = st.body:FindFirstChild(n)
		if p then st.restore[p] = st.restore[p] or p.Color; table.insert(l, { p = p, c0 = st.restore[p] }) end
	end
	return l
end
local function ups(st, fn) table.insert(st.ups, fn) end
-- «булавка» вместо Attachment: невидимая микро-часть
local function pin(st, name)
	return inst("Part", { Name = "MR_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame }, st.f)
end
local function light(st, pos, col, range)
	if st.lite then return nil end
	local p = pin(st, "Light")
	table.insert(st.holders, { p = p, cf = CFrame.new(pos * st.k) })
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, p)
end
local function glow(st, names, hot, amt, lpos, lcol, range, P)
	local nl = neon(st, names)
	local L = light(st, lpos, lcol, range)
	ups(st, function(t)
		local b = 0.5 - 0.5 * math.cos(t * TAU / P)
		for _, n in nl do n.p.Color = n.c0:Lerp(hot, b * amt) end
		if L then L.Brightness = 0.6 + 1.6 * b end
	end)
end
-- спрайт: BillboardGui на булавке; size — studs при k = 1
local function sprite(st, img, size, rect, col)
	size *= M.SPR
	local p = pin(st, "Spr")
	local g = Instance.new("BillboardGui"); g.Size = UDim2.fromScale(size * st.k, size * st.k); g.LightInfluence = 0; g.MaxDistance = st.lite and 60 or 250
	g.ResetOnSpawn = false; g.Archivable = false; g.Adornee = p
	local l = Instance.new("ImageLabel"); l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(1, 1); l.AnchorPoint = Vector2.new(0.5, 0.5); l.Position = UDim2.fromScale(0.5, 0.5)
	l.Image = img; l.ImageColor3 = col or WHITE
	if rect then l.ImageRectOffset = rect[1]; l.ImageRectSize = rect[2] end
	l.Parent = g; g.Parent = p
	st.nSpr += 1
	return { p = p, g = g, l = l, s = size * st.k }
end
local function setSpr(st, sp, pos, sx, sy, tr, rot)
	sp.p.CFrame = st.body.CFrame * CFrame.new(pos)
	sp.g.Size = UDim2.fromScale(sp.s * sx, sp.s * (sy or sx))
	sp.l.ImageTransparency = tr or 0
	if rot then sp.l.Rotation = rot end
	sp.g.Enabled = (tr or 0) < 0.99
end
-- хвост: частицы, выпускаемые вручную за движущейся булавкой (LockedToPart = false → остаются в мире = след)
-- T = { tex, size(NS), life, rate, col, acc(world), le, fb4, tr, rot, z }
local function tail(st, p, T)
	if st.lite and not T.keepLite then return nil end
	local e = inst("ParticleEmitter", { Name = "Tail", Texture = T.tex or M.TX.Glow, Rate = 0, Lifetime = NumberRange.new(T.life * 0.85, T.life), Size = scaleNS(T.size, st.k * M.PSZ),
		Transparency = T.tr or NS({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }), Color = T.col, Speed = NumberRange.new(T.speed or 0, T.speed or 0),
		SpreadAngle = Vector2.new(180, 180), Acceleration = (T.acc or Vector3.zero) * st.k, Drag = T.drag or 0,
		LightEmission = T.le or 1, LightInfluence = 0, Brightness = T.br or 1, ZOffset = T.z or 0.05, LockedToPart = false, VelocityInheritance = 0,
		Rotation = NumberRange.new(-(T.rot or 0), T.rot or 0), RotSpeed = NumberRange.new(0, 0) }, p)
	setFb(e, T)
	local r = T.rate * (st.lite and M.LITE or 1)
	e.Rate = T.gated and 0 or r
	st.bud += r * T.life * 0.92 * (T.gated or 1)
	return { e = e, acc = math.random(), rate = r, life = T.life * 0.92 }
end
local function pump(st, tl, dt, mul)
	if not tl or not mul then return end
	tl.e.Rate = tl.rate * mul
end
-- КАПЛИ (техника одобренного X2): Neon-капля набухает в точке, срывается вниз по миру, тянет хвост, внизу брызги
-- o = { spots (body, k=1), col, colL, n, r, fall, form, stretch, tailCol, splashN }
local function drops(st, o)
	local splash = zoneList(st, "Splash", { tex = M.TX.Glow, life = { 0.3, 0.45 }, size = NS({ { 0, o.r * 1.4 }, { 1, o.r * 0.3 } }), speed = { 0.8, 1.3 }, acc = V3(0, -6, 0),
		col = CS({ { 0, o.colL }, { 1, o.col } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.8, z = 0.3, spread = 65, free = true },
		{ { cf = CFrame.identity, size = V3(0.05, 0.05, 0.05), w = 1, z = 0 } })
	local ds = {}
	for i = 1, st.lite and 1 or o.n do
		local rr = o.r * st.k * 1.5
		local p = inst("Part", { Name = "MR_Drop" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = o.col, Size = V3(rr, rr, rr),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f)
		local tr = tail(st, p, { size = NS({ { 0, o.r * 0.95 }, { 1, o.r * 0.2 } }), life = o.tailLife or 0.25, rate = 45, col = o.tailCol or CS({ { 0, o.colL }, { 1, o.col } }), le = 0.8, gated = 0.3 })
		table.insert(ds, { p = p, tr = tr, r = rr, ph = "wait", tt = (i - 1) * (o.gap or 0.4) + 0.1 })
	end
	st.nParts += #ds
	local G = 9 * st.k / 3.9
	local form, stretch = o.form or 0.7, o.stretch or 0.6
	ups(st, function(t, dt)
		local cf = st.body.CFrame
		for _, d in ds do
			if d.ph == "wait" and t >= d.tt then
				d.ph = "form"; d.tt = t; d.spot = o.spots[math.random(#o.spots)] * st.k; d.p.Transparency = 0.02
			end
			if d.ph == "form" then
				local k = math.clamp((t - d.tt) / form, 0, 1)
				local w = cf:PointToWorldSpace(d.spot)
				d.p.Size = V3(d.r, d.r * (1 + stretch * k), d.r) * (0.25 + 0.75 * k)
				d.p.CFrame = CFrame.new(w - V3(0, d.p.Size.Y * 0.5 * k, 0))
				if k >= 1 then d.ph = "fall"; d.y = 0; d.v = 0; d.w0 = d.p.Position; if d.tr then d.tr.e.Rate = d.tr.rate end end
			elseif d.ph == "fall" then
				d.v += G * dt; d.y += d.v * dt
				d.p.Size = V3(d.r * 0.85, d.r * (1.3 + stretch * 0.5) + d.v * 0.12 * st.k, d.r * 0.85)
				d.p.CFrame = CFrame.new(d.w0 - V3(0, d.y, 0) + V3(0, d.p.Size.Y * 0.3, 0))
				if d.y > o.fall * st.k then
					splash.zones[1].p.CFrame = d.p.CFrame; burst(st, splash, st.lite and 2 or (o.splashN or 5), 1)
					d.ph = "wait"; d.tt = t + 0.15 + math.random() * 0.5; d.p.Transparency = 1; if d.tr then d.tr.e.Rate = 0 end
				end
			end
		end
	end)
end
-- ЛЕНТА (бинт): цепочка тонких частей по кривой pathFn(t, u) → body-space (k = 1), u = 0..1; ширина в плоскости, лицом к body-Y
local function ribbon(st, n, width, col, pathFn, twistFn)
	local segs = {}
	for i = 1, n do
		local shade = (i % 3 == 0) and 0.88 or 1
		local c = Color3.new(col.R * shade, col.G * shade, col.B * shade)
		segs[i] = inst("Part", { Name = "MR_Rib", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.SmoothPlastic, Color = c, Size = V3(width * st.k, 0.02 * st.k, 0.1), Transparency = i >= n - 1 and 0.35 or 0 }, st.f)
	end
	st.nParts += n
	local pts = table.create(n + 1)
	ups(st, function(t)
		local cf = st.body.CFrame
		for i = 0, n do pts[i + 1] = cf:PointToWorldSpace(pathFn(t, i / n) * st.k) end
		local up = cf.UpVector
		for i = 1, n do
			local a, b = pts[i], pts[i + 1]
			local d = b - a
			local L = d.Magnitude
			if L > 1e-4 then
				local tw = twistFn and twistFn(t, (i - 0.5) / n) or 0
				local s = segs[i]
				s.Size = V3(s.Size.X, s.Size.Y, L * 1.12)
				s.CFrame = CFrame.lookAt((a + b) * 0.5, b, up) * CFrame.Angles(0, 0, tw)
			end
		end
	end)
	return segs, pts
end

-- «призрачный след»: цепочка спрайтов по истории позиций головы (без Attachment; одинаково видно в Edit и в игре)
local function evalCS(cs, x)
	local k = cs.Keypoints
	for i = 1, #k - 1 do
		if x <= k[i + 1].Time then local a, b = k[i], k[i + 1]; return a.Value:Lerp(b.Value, (x - a.Time) / math.max(b.Time - a.Time, 1e-4)) end
	end
	return k[#k].Value
end
local function ghost(st, n, img, size, cs, lag, rect)
	if st.lite then n = math.max(1, math.floor(n / 2)) end
	local g = { hist = {}, sps = {}, lag = lag, n = n }
	for j = 1, n do g.sps[j] = sprite(st, img, size * (1 - 0.7 * j / (n + 1)), rect, evalCS(cs, j / (n + 1))) end
	return g
end
local function ghostStep(st, g, t, pos, trMul)
	local h = g.hist
	table.insert(h, { t, pos })
	local horizon = t - g.lag * (g.n + 1)
	while #h > 2 and h[2][1] < horizon do table.remove(h, 1) end
	for j, sp in g.sps do
		local tj = t - g.lag * j
		local p = h[1][2]
		for i = #h, 2, -1 do
			if h[i - 1][1] <= tj then local a, b = h[i - 1], h[i]; p = a[2]:Lerp(b[2], math.clamp((tj - a[1]) / math.max(b[1] - a[1], 1e-4), 0, 1)); break end
		end
		local tr = 0.1 + 0.8 * j / (g.n + 1)
		if trMul then tr = 1 - (1 - tr) * trMul end
		setSpr(st, sp, p, 1, 1, tr)
	end
end

local VARS = {}

---------------------------------------------------------------- MythicRFx: общие инструменты (из mythic_own)
-- Правило Daniil 26.11 (Toxic X2 / Vampire V2): эффект ВЫРАСТАЕТ из конкретной детали ножа (светящаяся линия, глаза,
-- соты, трещины, кристалл), а не добавлен вокруг. Мало элементов, но качественных. Без колец, роёв, лент вокруг ножа.
-- Эмиттеры работают на Rate (ручной Emit пропадает без фокуса Studio); короткие выбросы — pulse(): Rate на доли секунды.
M.PSZ = 2.0 -- MythicOwn: частицы крупнее (читается с 5–6 studs)
M.TX.Wisp = "rbxassetid://79070312260217"; M.TX.SmokeSoft = "rbxassetid://14006773822"
local function pulse(st, e, rate, dur, life)
	if not e then return end
	e.Rate = rate * (st.lite and M.LITE or 1)
	table.insert(st.pulses, { e = e, t = st.t + dur })
	count(st, rate * dur, life or 0.4)
end
-- эмиттер прямо на части (капля, осколок, булавка); Rate = 0 → включается pulse() или вручную
local function emitterOn(st, part, o)
	local sm = st.k
	local e = inst("ParticleEmitter", { Name = o.name or "E", Texture = o.tex or M.TX.Glow, Rate = o.rate or 0, Lifetime = NumberRange.new(o.life[1], o.life[2]),
		Size = scaleNS(o.size, sm * M.PSZ), Transparency = o.tr or NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), Color = o.col or ColorSequence.new(WHITE),
		Speed = NumberRange.new(o.speed[1] * sm, o.speed[2] * sm), SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * sm,
		Drag = o.drag or 0, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 1,
		LightInfluence = 0, Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = false, VelocityInheritance = 0, Shape = Enum.ParticleEmitterShape.Sphere,
		EmissionDirection = Enum.NormalId.Top }, part)
	setFb(e, o)
	return e
end
local function mirrorY(list) local t = {} for _, v in list do table.insert(t, v); table.insert(t, V3(v.X, -v.Y, v.Z)) end return t end
local function ptZones(list, r) local t = {} for _, v in list do table.insert(t, { v.X, v.Y, v.Z, r, r, r }) end return t end
local function PZ(st, list, r) return pick(st, ptZones(list, r)) end
local function rnd(a, b) return a + (b - a) * rng:NextNumber() end
local function sgn() return rng:NextNumber() < 0.5 and -1 or 1 end
local FIRE_TR = NS({ { 0, 0.05 }, { 0.55, 0.2 }, { 1, 1 } })
local function softGlow(st, names, hot, amt, lpos, lcol, range, P, base)
	local nl = neon(st, names)
	local L = light(st, lpos, lcol, range)
	ups(st, function(t)
		local b = 0.5 - 0.5 * math.cos(t * TAU / P)
		b = b * 0.75 + 0.25 * (math.noise(t * 3.1, #names) * 0.5 + 0.5)
		for _, n in nl do n.p.Color = (base or n.c0):Lerp(hot, b * amt) end
		if L then L.Brightness = 0.5 + 1.8 * b end
	end)
	return nl, L
end

-- КАПЛИ (техника одобренного X2): Neon-капля набухает на детали, (опц.) тянет за собой нить, срывается вниз по миру,
-- тянет светящийся хвост, внизу — брызги (pulse). o = { spots (body, k = 1), col, colL, n, r, fall, form, stretch, sag, gap, tailCol, tailLife, thread }
local function drip(st, o)
	local ds = {}
	local n = st.lite and 1 or o.n
	for i = 1, n do
		local rr = o.r * st.k
		local p = inst("Part", { Name = "MR_Drop" .. i, Material = Enum.Material.Neon, Color = o.col, Size = V3(rr, rr, rr),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f)
		inst("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
		local tr = tail(st, p, { size = NS({ { 0, o.r * 0.62 }, { 1, o.r * 0.12 } }), life = o.tailLife or 0.3, rate = o.tailRate or 50, col = o.tailCol, le = 0.85, br = o.br or 1.3, gated = 0.3 })
		local sp = emitterOn(st, p, { name = "Splash", life = { 0.28, 0.42 }, size = NS({ { 0, o.r * 0.55 }, { 1, o.r * 0.12 } }), speed = { 0.9, 1.4 }, spread = 60,
			acc = V3(0, -6, 0), col = CS({ { 0, o.colL }, { 1, o.col } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.85, br = o.br or 1.3, z = 0.3 })
		local th = o.thread and inst("Part", { Name = "MR_Thread" .. i, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = o.col,
			Size = V3(0.1, 0.02, 0.02), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f) or nil
		table.insert(ds, { p = p, tr = tr, sp = sp, th = th, r = rr, ph = "wait", tt = (i - 1) * (o.gap or 0.5) + 0.1 })
	end
	st.nParts += n * (o.thread and 2 or 1)
	local G = 9 * st.k / 3.9
	local form, stretch, sag = o.form or 0.7, o.stretch or 0.6, (o.sag or 0) * st.k
	local function thread(d, a, b, w, tr)
		local L = (b - a).Magnitude
		if L < 1e-3 or tr >= 0.99 then d.th.Transparency = 1 return end
		d.th.Size = V3(L, w, w)
		d.th.CFrame = CFrame.lookAt((a + b) * 0.5, b, V3(1, 0, 0.3)) * CFrame.Angles(0, math.pi / 2, 0)
		d.th.Transparency = tr
	end
	ups(st, function(t, dt)
		local cf = st.body.CFrame
		for _, d in ds do
			if d.ph == "wait" and t >= d.tt then
				d.ph = "form"; d.tt = t; d.spot = o.spots[math.random(#o.spots)] * st.k; d.p.Transparency = 0.02
			end
			if d.ph == "form" then
				local k = math.clamp((t - d.tt) / form, 0, 1)
				local w = cf:PointToWorldSpace(d.spot)
				d.p.Size = V3(d.r, d.r * (1 + stretch * k), d.r) * (0.25 + 0.75 * k)
				d.p.CFrame = CFrame.new(w - V3(0, d.p.Size.Y * 0.5 * k + sag * k * k, 0))
				if d.th then thread(d, w, d.p.Position + V3(0, d.p.Size.Y * 0.35, 0), d.r * (0.42 - 0.12 * k), 0.02) end
				if k >= 1 then d.ph = "fall"; d.y = 0; d.v = 0; d.w0 = d.p.Position; d.top = w; d.tf = t; if d.tr then d.tr.e.Rate = d.tr.rate end end
			elseif d.ph == "fall" then
				d.v += G * dt; d.y += d.v * dt
				d.p.Size = V3(d.r * 0.85, d.r * (1.3 + stretch * 0.5) + d.v * 0.12 * st.k, d.r * 0.85)
				d.p.CFrame = CFrame.new(d.w0 - V3(0, d.y, 0) + V3(0, d.p.Size.Y * 0.3, 0))
				if d.th then
					local u = math.clamp((t - d.tf) / 0.3, 0, 1)
					thread(d, d.top - V3(0, d.y * 0.55, 0), d.p.Position + V3(0, d.p.Size.Y * 0.35, 0), d.r * 0.3 * (1 - u), u * u)
				end
				if d.y > o.fall * st.k then
					pulse(st, d.sp, st.lite and 30 or 75, 0.07, 0.35)
					d.ph = "wait"; d.tt = t + (o.pause and rnd(o.pause[1], o.pause[2]) or rnd(0.15, 0.6)); d.p.Transparency = 1
					if d.tr then d.tr.e.Rate = 0 end
					if d.th then d.th.Transparency = 1 end
				end
			end
		end
	end)
	return ds
end


---------------------------------------------------------------- MythicRFx: фирменные механики (vfx-mythicR)
-- Правило Daniil: у каждого Mythic-ножа СВОЯ механика (техника/движение/форма), тематические частицы — дополнение.
local CORE_V = V3(0, 0, 0.815)
local function setRate(e, r) if e then e.Rate = r end end
-- «стример»: цепочка спрайтов из точки p0 назад по клинку (-Z ножа) с бегущей волной; при движении ножа тянется по истории
local function streamer(st, n, size, cs, rect, img)
	if st.lite then n = math.max(2, math.floor(n / 2)) end
	local s = { sps = {}, hist = {}, n = n }
	for j = 1, n do s.sps[j] = sprite(st, img or M.TX.Glow, size * (1 - 0.75 * (j - 1) / n), rect, evalCS(cs, (j - 1) / n)) end
	return s
end
local function streamerStep(st, s, t, p0, back, spacing, amp, wfreq, ph, trMul, lag)
	local cf = st.body.CFrame
	local wp = cf:PointToWorldSpace(p0 * st.k)
	local h = s.hist
	table.insert(h, { t, wp })
	while #h > 2 and h[2][1] < t - lag * (s.n + 1) do table.remove(h, 1) end
	local side = V3(back.Z, 0, -back.X)
	for j, sp in s.sps do
		local tj = t - lag * j
		local p = h[1][2]
		for i = #h, 2, -1 do
			if h[i - 1][1] <= tj then local a, b = h[i - 1], h[i]; p = a[2]:Lerp(b[2], math.clamp((tj - a[1]) / math.max(b[1] - a[1], 1e-4), 0, 1)); break end
		end
		local u = j / s.n
		local off = back * spacing * j + side * amp * u * math.sin(t * wfreq - j * 0.9 + ph)
		local wpos = p + cf:VectorToWorldSpace(off * st.k)
		sp.p.CFrame = CFrame.new(wpos)
		local tr = 0.05 + 0.9 * u ^ 1.3
		if trMul then tr = 1 - (1 - tr) * trMul end
		sp.l.ImageTransparency = tr
		sp.g.Enabled = tr < 0.99
	end
end
-- сдвиг детали ножа (бинты): поворот вокруг оси Y ножа через точку крепления; при destroy возвращаем
local function swingPart(st, name, pivot)
	local p = st.body:FindFirstChild(name)
	if not p then return nil end
	local rel = st.body.CFrame:ToObjectSpace(p.CFrame)
	st.restoreCF[p] = st.restoreCF[p] or p.CFrame
	return { p = p, rel = rel, pv = pivot }
end
local function swingSet(st, sw, ang, twist)
	if not sw then return end
	local pv = sw.pv * st.k
	sw.p.CFrame = st.body.CFrame * CFrame.new(pv) * CFrame.Angles(twist or 0, ang, 0) * CFrame.new(-pv) * sw.rel
end
local function rotY(v, pv, a) local d = v - pv; local c, s = math.cos(a), math.sin(a); return pv + V3(d.X * c + d.Z * s, d.Y, -d.X * s + d.Z * c) end
local function doublebeat(t, P) local x = t % P; return math.exp(-(x / 0.07) ^ 2) + 0.7 * math.exp(-((x - 0.27) / 0.08) ^ 2) + math.exp(-((x - P) / 0.07) ^ 2) end

---------------------------------------------------------------- KUNAI ONI — маска с глазами, рога, красная линия
local ONI_FIRE = CS({ { 0, rgb(255, 225, 150) }, { 0.2, rgb(255, 120, 40) }, { 0.5, rgb(240, 30, 40) }, { 0.85, rgb(120, 0, 25) }, { 1, rgb(30, 0, 8) } })
local ONI_EYES = { V3(0.002, 0.139, 0.433), V3(0.002, 0.139, 0.589) }
local function hornPts(s) return { V3(0.31 * s, 0, 0.43), V3(0.45 * s, 0, 0.53), V3(0.54 * s, 0, 0.68), V3(0.53 * s, 0, 0.84), V3(0.45 * s, 0, 0.98), V3(0.34 * s, 0, 1.12) } end
local ONI_HORNS = cat(hornPts(1), hornPts(-1))
local EYE_TRAIL = CS({ { 0, rgb(255, 245, 210) }, { 0.15, rgb(255, 150, 60) }, { 0.45, rgb(255, 30, 40) }, { 1, rgb(90, 0, 15) } })
-- O1 «Взгляд Они» (частицы): из глаз маски непрерывно рвутся назад к навершию алые шлейфы (частицы летят по -Z ножа, при взмахе
-- остаются в мире и рисуют дугу); по рогам лижут языки аниме-пламени; глаза горят (Neon + свет), летят угли.
VARS.O1 = function(st)
	local eyes = pick(st, ptZones(mirrorY(ONI_EYES), 0.035))
	zoneList(st, "EyeTrail", { tex = M.TX.Glow, rate = 44, life = { 0.42, 0.5 }, size = NS({ { 0, 0.085 }, { 0.3, 0.07 }, { 1, 0.0 } }), speed = { 2.0, 2.4 }, spread = 4,
		drag = 1.2, dirCF = CFrame.Angles(-math.pi / 2, 0, 0), col = EYE_TRAIL, tr = NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }), le = 1, br = 1.8, z = 0.35, rs = { 0, 0 } }, eyes)
	zoneList(st, "EyeCore", { tex = M.TX.Glow, rate = 10, life = { 0.3, 0.4 }, size = tw(0.12), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, rgb(255, 170, 60) } }),
		tr = NS({ { 0, 0.05 }, { 1, 0.4 } }), le = 1, br = 1.6, z = 0.4, locked = true }, eyes)
	zoneList(st, "HornFire", { tex = M.TX.FireAnime, fb4 = true, rate = 24, life = { 0.4, 0.5 }, size = NS({ { 0, 0.1 }, { 0.3, 0.15 }, { 1, 0.03 } }),
		speed = { 0.05, 0.12 }, acc = V3(0, 3.6, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = ONI_FIRE, tr = FIRE_TR, le = 0.75, br = 1.7, z = 0.15 }, PZ(st, ONI_HORNS, 0.05))
	zoneList(st, "Ember", { tex = M.TX.Glow, rate = 6, life = { 0.7, 1.0 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.1, 0.3 }, drag = 1, acc = V3(0, 1.8, 0),
		col = CS({ { 0, rgb(255, 235, 200) }, { 0.4, rgb(255, 110, 50) }, { 1, rgb(200, 20, 30) } }), le = 1, br = 1.6, z = 0.3 }, PZ(st, ONI_HORNS, 0.06))
	softGlow(st, { "Gem" }, rgb(255, 250, 220), 0.8, V3(0, 0.25, 0.51), rgb(255, 60, 40), 3.5, 1.1)
	softGlow(st, { "Glow" }, rgb(255, 110, 100), 0.4, V3(0, 0, 1.3), rgb(255, 50, 50), 2.5, 2.2)
end
-- O2 «Ярость Они» (спрайты-ленты + вспышка): из каждого глаза тянется извивающаяся лента света (цепочка спрайтов, волна бежит
-- по ней; при взмахе лента отстаёт и изгибается). Раз в 1.8 с — ЯРОСТЬ: глаза вспыхивают белым, по рогам от основания к кончику
-- прокатывается волна пламени, клинок вспыхивает красным, вылетает сноп углей. Между вспышками рога тлеют.
VARS.O2 = function(st)
	local eyesAll = mirrorY(ONI_EYES)
	local ss = {}
	for i, e in eyesAll do if not st.lite or e.Y > 0 then table.insert(ss, { s = streamer(st, 7, 0.16, EYE_TRAIL), p = e, ph = i * 1.7 }) end end
	local flash = {}
	for _, e in eyesAll do local sp = sprite(st, M.TX.Star4, 0.5, nil, rgb(255, 235, 200)); table.insert(flash, { sp = sp, p = e }) end
	local hz = {}
	for _, s in { 1, -1 } do for j, p in hornPts(s) do table.insert(hz, { p.X, p.Y, p.Z, 0.05, 0.05, 0.05, j }) end end
	local fire = zoneList(st, "HornWave", { tex = M.TX.FireAnime, fb4 = true, rate = 1, life = { 0.38, 0.48 }, size = NS({ { 0, 0.12 }, { 0.3, 0.19 }, { 1, 0.03 } }),
		speed = { 0.05, 0.15 }, acc = V3(0, 4.2, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = ONI_FIRE, tr = FIRE_TR, le = 0.8, br = 1.9, z = 0.15, manual = true }, pick(st, hz))
	for i, z in fire.zones do z.j = ((i - 1) % 6) + 1 end
	local emb = point(st, "RageEmber", { tex = M.TX.Glow, rate = 0, life = { 0.6, 0.9 }, size = NS({ { 0, 0.06 }, { 1, 0 } }), speed = { 1.2, 2.0 }, drag = 2.2, acc = V3(0, 1.5, 0),
		col = CS({ { 0, rgb(255, 240, 200) }, { 0.4, rgb(255, 90, 40) }, { 1, rgb(160, 0, 20) } }), le = 1, br = 1.8, z = 0.3, manual = true }, V3(0, 0, 0.55), 0.15)
	local eyeNeon = neon(st, { "Gem" })
	local blade = neon(st, { "Glow" })
	local L = light(st, V3(0, 0.25, 0.55), rgb(255, 50, 40), 4.5)
	local P = 1.8
	st.bud += 26 * 0.43 * 0.5 + 4
	local fired = -1
	ups(st, function(t)
		local x = t % P
		local cyc = math.floor(t / P)
		if cyc ~= fired and x < 0.1 then fired = cyc; pulse(st, emb.zones[1].e, 120, 0.08, 0.75) end
		local rage = math.exp(-(x / 0.12) ^ 2) + math.exp(-((x - P) / 0.12) ^ 2)
		for _, z in fire.zones do
			local front = x / 0.45 * 6
			local w = math.exp(-((z.j - front) / 1.2) ^ 2)
			z.e.Rate = (st.lite and 10 or 28) * w + 2.2
		end
		for _, n in eyeNeon do n.p.Color = n.c0:Lerp(WHITE, 0.35 + 0.65 * rage) end
		for _, n in blade do n.p.Color = n.c0:Lerp(rgb(255, 170, 150), 0.7 * rage) end
		if L then L.Brightness = 0.8 + 4 * rage end
		for _, f in flash do setSpr(st, f.sp, f.p * st.k + st.body.CFrame:VectorToObjectSpace(Vector3.zero), 0.4 + 0.9 * rage, 0.4 + 0.9 * rage, 1 - 0.95 * rage, x * 120) end
		for _, s in ss do streamerStep(st, s.s, t, s.p, V3(0.18, 0, -1).Unit, 0.085, 0.07, 9, s.ph, 0.75 + 0.25 * rage, 0.03) end
	end)
end

---------------------------------------------------------------- KUNAI VOID — ядро-сингулярность, кристаллы
local V_VIO, V_PINK, V_LAV = rgb(165, 80, 255), rgb(255, 120, 235), rgb(235, 215, 255)
local DISK_N = V3(0, 0.36, 0.933).Unit
local DISK_U = V3(1, 0, 0)
local DISK_V = DISK_N:Cross(DISK_U)
local function diskPt(r, a) return CORE_V + (DISK_U * math.cos(a) + DISK_V * math.sin(a)) * r end
-- затягивание: зоны тела → летят к ядру с ускорением (ускорение пересчитывается в мир каждый кадр)
local function infall(st, list, T, rate, col, size)
	local es = {}
	local zl = {}
	for _, r in list do
		local c = V3(r[1], r[2], r[3]); local d = CORE_V - c
		if d.Magnitude > 0.32 then table.insert(zl, { c = c, d = d }) end
	end
	if st.lite then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local L = z.d.Magnitude; local dir = z.d.Unit
		local dirCF = CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		local s = zoneList(st, "Infall" .. i, { tex = M.TX.Glow, rate = rate / #zl / (st.lite and M.LITE or 1) * (st.lite and M.LITE or 1), life = { T, T }, size = size,
			speed = { 0.45 * L / T, 0.55 * L / T }, spread = 6, dirCF = dirCF, col = col, tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.85, 0 }, { 1, 1 } }), le = 1, br = 1.8, z = 0.3,
			rs = { 0, 0 }, orient = Enum.ParticleOrientation.VelocityParallel },
			{ { cf = CFrame.new(z.c * st.k), size = V3(0.08, 0.06, 0.12) * st.k, w = 1, z = z.c.Z * st.k } })
		table.insert(es, { e = s.zones[1].e, a = dir * (L / (T * T)) })
	end
	ups(st, function()
		local cf = st.body.CFrame
		for _, x in es do x.e.Acceleration = cf:VectorToWorldSpace(x.a) * st.k end
	end)
end
local INF_COL = CS({ { 0, V_VIO }, { 0.6, V_PINK }, { 1, WHITE } })
-- V1 «Кеплеров диск»: вокруг ядра по наклонному плоскому диску носятся 4 сгустка (чем ближе к ядру — тем быстрее, по Кеплеру),
-- за каждым остаётся дуга-шлейф — вместе они рисуют вращающийся аккреционный диск. Со всего клинка, кристаллов и рукояти искры
-- затягиваются в ядро с ускорением (спагеттификация). Ядро бьётся, вокруг него дышит кольцо горизонта событий.
VARS.V1 = function(st)
	local orb = {}
	local R = { 0.3, 0.4, 0.5, 0.62 }
	local COLS = { CS({ { 0, WHITE }, { 0.4, V_LAV }, { 1, V_PINK } }), CS({ { 0, WHITE }, { 0.5, V_PINK }, { 1, V_VIO } }),
		CS({ { 0, V_LAV }, { 0.5, V_VIO }, { 1, rgb(90, 30, 180) } }), CS({ { 0, V_PINK }, { 0.5, V_VIO }, { 1, rgb(60, 20, 140) } }) }
	for i, r in R do
		if not st.lite or i % 2 == 1 then
			local p = pin(st, "Orb")
			local tl = tail(st, p, { size = NS({ { 0, 0.09 - i * 0.008 }, { 1, 0.0 } }), life = 0.32, rate = 26, col = COLS[i], le = 1, br = 1.8, keepLite = true })
			table.insert(orb, { p = p, r = r, w = 7.5 * (0.3 / r) ^ 1.5, a0 = i * 1.9 })
		end
	end
	infall(st, cat(Z.Void.body, Z.Void.shards), 0.6, 26, INF_COL, NS({ { 0, 0.05 }, { 0.7, 0.04 }, { 1, 0.015 } }))
	local ring = sprite(st, M.TX.Ring, 0.4, nil, V_LAV)
	local nl = neon(st, { "Core" })
	local gl = neon(st, { "Glow" })
	local L = light(st, CORE_V, V_PINK, 4)
	ups(st, function(t)
		local cf = st.body.CFrame
		for _, o in orb do o.p.CFrame = cf * CFrame.new(diskPt(o.r, o.a0 + o.w * t) * st.k) end
		local b = doublebeat(t, 1.25)
		setSpr(st, ring, CORE_V * st.k, 0.75 + 0.25 * b, 0.75 + 0.25 * b, 0.45 - 0.35 * b)
		for _, n in nl do n.p.Color = n.c0:Lerp(WHITE, b) end
		for _, n in gl do n.p.Color = n.c0:Lerp(rgb(255, 200, 250), 0.3 * b) end
		if L then L.Brightness = 0.6 + 2.5 * b end
	end)
end
-- V2 «Горизонт событий» (плоский диск частиц): ядро окружает НАСТОЯЩИЙ плоский аккреционный диск — завитки, лежащие в плоскости
-- диска (VelocityPerpendicular), быстро вращаются и сжимаются к ядру; по диску бегут кольца-волны внутрь. Со всего ножа к ядру
-- по спирали стягиваются звёздочки (спрайты, ускоряются и сжимаются). На каждом ударе ядра — вспышка.
VARS.V2 = function(st)
	local dcf = CFrame.fromMatrix(CORE_V * st.k, DISK_U, DISK_N)
	local function flat(name, o) return zoneList(st, name, o, { { cf = dcf, size = V3(0.04, 0.04, 0.04) * st.k, w = 1, z = CORE_V.Z * st.k } }) end
	flat("DiskSwirl", { tex = M.TX.Wisp, rate = 9, life = { 0.9, 1.1 }, size = NS({ { 0, 0.62 }, { 1, 0.1 } }), speed = { 0.01, 0.01 }, spread = 0, rot = { 0, 360 }, rs = { 260, 320 },
		col = CS({ { 0, V_VIO }, { 0.5, V_PINK }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.25, 0.35 }, { 0.8, 0.3 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.1,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, nosc = false })
	flat("DiskRing", { tex = M.TX.Ring, rate = 2.2, life = { 0.9, 0.9 }, size = NS({ { 0, 0.55 }, { 1, 0.06 } }), speed = { 0.01, 0.01 }, spread = 0, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, V_VIO }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.3, 0.3 }, { 1, 0.6 } }), le = 1, br = 1.6, z = 0.12, orient = Enum.ParticleOrientation.VelocityPerpendicular })
	local stars = {}
	for i = 1, st.lite and 3 or 7 do stars[i] = { sp = sprite(st, M.TX.Star4, 0.22, nil, (i % 2 == 0) and V_PINK or V_LAV), t0 = -i * 0.33, T = 1.2 } end
	local starts = {}
	for _, r in cat(Z.Void.body, Z.Void.shards) do local c = V3(r[1], r[2], r[3]); if (c - CORE_V).Magnitude > 0.45 then table.insert(starts, c) end end
	local nl = neon(st, { "Core" })
	local L = light(st, CORE_V, V_VIO, 4.5)
	local flare = point(st, "CoreFlare", { tex = M.TX.Glow, rate = 0, life = { 0.25, 0.3 }, size = NS({ { 0, 0.35 }, { 1, 0.6 } }), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, V_PINK } }),
		tr = NS({ { 0, 0.1 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.5, locked = true, manual = true }, CORE_V, 0.02)
	local P, last = 1.4, -1
	ups(st, function(t)
		for _, s in stars do
			local u = (t - s.t0) / s.T
			if u >= 1 or not s.c then
				s.t0 = t; s.c = starts[math.random(#starts)]; s.dir = sgn(); u = 0
			end
			local d = s.c - CORE_V
			local r = d.Magnitude * (1 - u * u)
			local a = math.atan2(d.X, d.Z) + s.dir * u * u * 4.5
			local pos = CORE_V + V3(math.sin(a) * r, d.Y * (1 - u), math.cos(a) * r)
			local sc = 0.4 + 0.6 * math.sin(math.pi * math.min(u * 1.4, 1))
			setSpr(st, s.sp, pos * st.k, sc * (1 - 0.6 * u), sc * (1 - 0.6 * u), 0.05 + 0.8 * u ^ 3, t * 90)
		end
		local cyc = math.floor(t / P)
		if cyc ~= last and t % P < 0.1 then last = cyc; pulse(st, flare.zones[1].e, 40, 0.06, 0.28) end
		local b = math.exp(-((t % P) / 0.12) ^ 2)
		for _, n in nl do n.p.Color = n.c0:Lerp(WHITE, b) end
		if L then L.Brightness = 0.8 + 3 * b end
	end)
	st.bud += #stars * 0
end

---------------------------------------------------------------- TACTICAL MUMMY — бинты, зелёные щели, хвосты бинтов
local M_GRN, M_GRN_L = rgb(80, 255, 110), rgb(215, 255, 205)
local BAND = rgb(236, 222, 190)
local SAND = CS({ { 0, rgb(245, 215, 150) }, { 1, rgb(185, 145, 90) } })
local M_EYES = { V3(0.019, 0.302, -0.509), V3(0.013, 0.297, -0.277) }
local TAILS = { { name = "TailA", pv = V3(0.26, 0, -0.51), e = V3(0.48, 0, -1.44), ph = 0 }, { name = "TailB", pv = V3(0.13, 0, -0.63), e = V3(0.30, 0, -1.15), ph = 1.3 } }
local function mummyTails(st, amp, freq, strands)
	local tl = {}
	for _, T in TAILS do
		local x = { sw = swingPart(st, T.name, T.pv), so = swingPart(st, T.name .. "_Outline", T.pv), T = T, ang = 0 }
		table.insert(tl, x)
	end
	ups(st, function(t)
		for _, x in tl do
			x.ang = amp * math.sin(t * freq + x.T.ph) + amp * 0.35 * math.sin(t * freq * 2.7 + x.T.ph * 2)
			swingSet(st, x.sw, x.ang); swingSet(st, x.so, x.ang)
			x.endP = rotY(x.T.e, x.T.pv, x.ang)
			x.dir = (x.endP - x.T.pv).Unit
		end
	end)
	for _, s in strands do
		local x = tl[s.tail]
		ribbon(st, s.n, s.w, BAND, function(t, u)
			local e = x.endP or x.T.e
			local d = x.dir or (x.T.e - x.T.pv).Unit
			local side = V3(-d.Z, 0, d.X)
			local wv = math.sin(t * s.f - u * 5 + s.ph) * s.a * u
			return e - d * 0.02 + d * s.L * u + side * (s.off + wv) + (s.wind or Vector3.zero) * u * u
		end)
	end
	return tl
end
-- M1 «Проклятые бинты»: истрёпанные концы бинтов на рукояти (настоящие части ножа) колышутся, как на ветру, из них свисают
-- рваные нити бинта и колышутся волной; с бинтов сыплется песок; в зелёных прорезях клинка мерцают проклятые огоньки
-- и поднимаются язычки зелёного призрачного пламени; глаза мумии тлеют.
VARS.M1 = function(st)
	local tl = mummyTails(st, 0.16, 2.4, {
		{ tail = 1, n = 7, w = 0.045, L = 0.34, f = 6, a = 0.06, ph = 0, off = 0.03 },
		{ tail = 1, n = 6, w = 0.035, L = 0.26, f = 7, a = 0.07, ph = 1.5, off = -0.05 },
		{ tail = 2, n = 6, w = 0.04, L = 0.28, f = 6.5, a = 0.06, ph = 0.7, off = 0 } })
	zoneList(st, "Sand", { tex = M.TX.Dust, atlas = true, rate = 12, life = { 0.8, 1.1 }, size = NS({ { 0, 0.035 }, { 1, 0.02 } }), speed = { 0.05, 0.15 }, acc = V3(0, -3.2, 0), drag = 0.3,
		col = SAND, tr = NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), le = 0, z = 0.2 }, pick(st, Z.Mummy.body, nil, 0.8))
	local ends = {}
	for _, x in tl do local p = pin(st, "TailEnd"); table.insert(ends, { p = p, x = x })
		emitterOn(st, p, { name = "TailSand", tex = M.TX.Dust, rate = (st.lite and 2 or 6), life = { 0.7, 0.9 }, size = NS({ { 0, 0.03 }, { 1, 0.015 } }), speed = { 0, 0.05 },
			acc = V3(0, -3.5, 0), col = SAND, le = 0, z = 0.2 }) end
	st.bud += 2 * 6 * 0.8
	ups(st, function() for _, e in ends do e.p.CFrame = st.body.CFrame * CFrame.new((e.x.endP or e.x.T.e) * st.k) end end)
	zoneList(st, "CurseWisp", { tex = M.TX.Glow, rate = 10, life = { 0.35, 0.5 }, size = tw(0.12), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }), le = 1, br = 1.5, z = 0.3, locked = true }, pick(st, Z.Mummy.glow, nil, 0.5))
	zoneList(st, "CurseFlame", { tex = M.TX.FireAnime, fb4 = true, rate = 12, life = { 0.4, 0.5 }, size = NS({ { 0, 0.08 }, { 0.3, 0.12 }, { 1, 0.02 } }), speed = { 0.05, 0.1 },
		acc = V3(0, 2.6, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = CS({ { 0, rgb(240, 255, 235) }, { 0.25, rgb(150, 255, 150) }, { 0.6, M_GRN }, { 1, rgb(5, 40, 15) } }),
		tr = FIRE_TR, le = 0.9, br = 1.7, z = 0.15 }, pick(st, Z.Mummy.glow, nil, 0.7))
	zoneList(st, "EyeGlow", { tex = M.TX.Glow, rate = 4, life = { 0.4, 0.6 }, size = tw(0.13), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, pick(st, ptZones(mirrorY(M_EYES), 0.04)))
	softGlow(st, { "Glow", "Eyes_Glow" }, rgb(170, 255, 170), 0.45, V3(0, 0, 0.6), M_GRN, 3.5, 2.6)
end
-- M2 «Ветер пустыни»: бинты не просто колышутся — их рвёт сухой ветер: хвосты бинтов отклоняются сильнее, из них тянутся ДЛИННЫЕ
-- рваные ленты, сносимые ветром в сторону; с нижней кромки клинка песок струится тонкими струйками, как в песочных часах;
-- из прорезей выскальзывают зелёные проклятые души — огоньки со шлейфом взлетают по спирали и тают.
VARS.M2 = function(st)
	local W = V3(0.25, 0, 0.12)
	mummyTails(st, 0.22, 1.7, {
		{ tail = 1, n = 10, w = 0.05, L = 0.55, f = 5, a = 0.09, ph = 0, off = 0.02, wind = W },
		{ tail = 1, n = 8, w = 0.035, L = 0.42, f = 6, a = 0.1, ph = 1.4, off = -0.05, wind = W },
		{ tail = 2, n = 9, w = 0.045, L = 0.5, f = 5.5, a = 0.09, ph = 0.6, off = 0, wind = W } })
	local SFALL = { V3(-0.13, 0, 0.35), V3(-0.13, 0, 0.8), V3(-0.12, 0, 1.25) }
	zoneList(st, "SandFall", { tex = M.TX.Dust, atlas = true, rate = 30, life = { 0.55, 0.7 }, size = NS({ { 0, 0.03 }, { 1, 0.022 } }), speed = { 0, 0.03 }, spread = 3,
		acc = V3(0, -4, 0), col = SAND, tr = NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), le = 0, z = 0.2 }, PZ(st, SFALL, 0.02))
	zoneList(st, "SandHaze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 3, life = { 1.2, 1.5 }, size = NS({ { 0, 0.12 }, { 1, 0.3 } }), speed = { 0.05, 0.1 }, acc = V3(-0.4, -0.2, 0),
		col = SAND, tr = NS({ { 0, 1 }, { 0.25, 0.75 }, { 1, 1 } }), le = 0, z = -0.1 }, pick(st, Z.Mummy.body, zGE(0.2), 0.7))
	local souls = {}
	local slits = {}
	for _, r in Z.Mummy.glow do table.insert(slits, V3(r[1], 0.05, r[3])) end
	for i = 1, st.lite and 1 or 3 do
		souls[i] = { head = sprite(st, M.TX.Glow, 0.16, nil, M_GRN_L), gh = ghost(st, 6, M.TX.Glow, 0.12, CS({ { 0, rgb(170, 255, 170) }, { 1, rgb(20, 120, 40) } }), 0.04),
			t0 = -i * 0.6, T = 1.6 }
	end
	ups(st, function(t)
		for i, s in souls do
			local u = (t - s.t0) / s.T
			if u >= 1 or not s.c then s.t0 = t; u = 0; s.c = slits[math.random(#slits)]; s.sx = sgn(); s.gh.hist = {} end
			local a = u * 7 * s.sx
			local pos = s.c + V3(math.sin(a) * 0.12 * u + 0.25 * u * u, math.cos(a) * 0.1 * u, 0.12 * u)
			local wp = pos * st.k + st.body.CFrame:VectorToObjectSpace(V3(0, 0.6 * u, 0)) * st.k
			local fade = math.sin(math.pi * u)
			setSpr(st, s.head, wp, 0.6 + 0.4 * fade, 0.6 + 0.4 * fade, 1 - fade)
			ghostStep(st, s.gh, t, wp, fade)
		end
	end)
	zoneList(st, "Slit", { tex = M.TX.Glow, rate = 8, life = { 0.35, 0.5 }, size = tw(0.12), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.15 }, { 1, 0.5 } }), le = 1, z = 0.3, locked = true }, pick(st, Z.Mummy.glow, nil, 0.5))
	softGlow(st, { "Glow", "Eyes_Glow" }, rgb(190, 255, 190), 0.5, V3(0, 0, 0.6), M_GRN, 3.5, 1.9)
end

---------------------------------------------------------------- HUNTER HONEYHUNTER — соты, капля, пчёлы на навершии
local H_GOLD, H_HONEY, H_AMBER = rgb(255, 215, 80), rgb(235, 130, 5), rgb(190, 80, 0)
local H_CELLS = { V3(-0.27, 0.09, -0.257), V3(0.026, 0.085, -0.147), V3(0.236, 0.09, -0.127), V3(0.04, 0.084, 0.01) }
local H_DROP = V3(-0.434, 0.051, -0.113)
local function bee(st, size) return sprite(st, M.TX.HoneyA, size, CELL(0)) end
local function honeyDrops(st, o)
	local sp = mirrorY(H_CELLS)
	table.insert(sp, H_DROP); table.insert(sp, V3(H_DROP.X, -H_DROP.Y, H_DROP.Z))
	return drip(st, { spots = o.spots or sp, col = H_HONEY, colL = rgb(255, 235, 150), n = o.n, r = o.r or 0.16, fall = o.fall or 1.0, form = o.form or 1.15, stretch = o.stretch or 1.0,
		sag = o.sag or 0.12, gap = o.gap or 0.6, tailCol = CS({ { 0, rgb(255, 225, 120) }, { 1, H_AMBER } }), tailLife = 0.3, tailRate = 45, thread = true, br = 1.2, pause = o.pause or { 0.3, 0.9 } })
end
-- H1 «Стража улья»: 4 пчелы кружат ВОКРУГ ножа по наклонным орбитам вокруг клинка (пролетают спереди и сзади, у каждой золотой
-- шлейф), орбиты разной высоты и скорости; из сот на гарде набухают и тянутся на нити капли мёда, отрываются и падают; соты блестят.
VARS.H1 = function(st)
	local bs = {}
	local ORB = { { 0.55, -0.6, 0.9, 0.25, 0 }, { 0.48, 0.3, -1.15, 0.3, 2 }, { 0.62, 0.9, 0.8, 0.2, 4 }, { 0.5, -1.2, -1.0, 0.25, 1 } }
	for i, o in ORB do
		if not st.lite or i <= 2 then
			table.insert(bs, { sp = bee(st, 0.3), gh = ghost(st, 5, M.TX.Glow, 0.085, CS({ { 0, rgb(255, 240, 170) }, { 0.5, H_GOLD }, { 1, H_AMBER } }), 0.035), o = o })
		end
	end
	ups(st, function(t)
		for i, b in bs do
			local R, zc, w, amp, ph = b.o[1], b.o[2], b.o[3], b.o[4], b.o[5]
			local a = t * w + ph
			local P = V3(R * math.cos(a), R * 0.75 * math.sin(a), zc + amp * math.sin(2 * a) + 0.05 * math.sin(t * 9 + i))
			P += V3(math.noise(t * 5, i) * 0.04, 0, math.noise(t * 5, i + 9) * 0.04)
			local behind = math.sin(a) < -0.2
			setSpr(st, b.sp, P * st.k, (math.floor(t * 30 + i) % 2 == 0) and 1 or 0.86, 1, 0)
			ghostStep(st, b.gh, t, P * st.k, 0.8)
		end
	end)
	honeyDrops(st, { n = 2 })
	zoneList(st, "CombGlint", { tex = M.TX.Star4, rate = 3.5, life = { 0.25, 0.35 }, size = tw(0.2), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, H_GOLD } }), le = 1, z = 0.4, locked = true }, PZ(st, mirrorY(H_CELLS), 0.07))
	softGlow(st, { "Glow", "Drop_Glow" }, rgb(255, 245, 200), 0.5, V3(0, 0.2, -0.15), H_HONEY, 3.5, 2.2)
end
-- H2 «Живой улей»: рой из 6 мелких пчёл гудит облаком вокруг сот на гарде (дрожащий полёт без шлейфов, пчёлы то садятся
-- на соты — ячейка вспыхивает, — то взлетают); мёд ПЕРЕПОЛНЯЕТ соты: густые тяжёлые капли медленно набухают, долго тянутся на
-- нити и падают; по клинку сползают медовые блики; сыплется пыльца.
VARS.H2 = function(st)
	local cells = mirrorY(H_CELLS)
	local bs = {}
	for i = 1, st.lite and 3 or 6 do
		local pinp = pin(st, "Cell")
		bs[i] = { sp = bee(st, 0.22), ph = i * 1.37, land = -1, pin = pinp,
			flash = emitterOn(st, pinp, { name = "CellFlash", life = { 0.25, 0.35 }, size = tw(0.18), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, H_GOLD } }), le = 1, br = 1.6 }) }
	end
	st.nParts += #bs
	ups(st, function(t)
		local cf = st.body.CFrame
		for i, b in bs do
			local cyc = math.floor((t + b.ph) / 2.3)
			local x = ((t + b.ph) % 2.3) / 2.3
			local c = cells[(cyc * 3 + i) % #cells + 1]
			local P
			if x < 0.22 then
				P = c + V3(0, math.sign(c.Y) * 0.03, 0)
				if b.land ~= cyc then b.land = cyc; b.pin.CFrame = cf * CFrame.new(c * st.k); pulse(st, b.flash, 25, 0.08, 0.3) end
			else
				local a = (x - 0.22) / 0.78
				local s = math.sin(math.pi * a)
				P = c + V3(0.35 * s * math.sin(a * 9 + i), math.sign(c.Y) * 0.3 * s, 0.4 * s * math.cos(a * 7 + i))
			end
			P += V3(math.noise(t * 11, i) * 0.03, math.noise(t * 11, i + 4) * 0.03, math.noise(t * 11, i + 8) * 0.03)
			setSpr(st, b.sp, P * st.k, (math.floor(t * 34 + i) % 2 == 0) and 1 or 0.85, 1, 0)
		end
	end)
	honeyDrops(st, { n = 3, r = 0.2, form = 1.7, stretch = 1.4, sag = 0.26, gap = 0.7, fall = 1.1, pause = { 0.2, 0.6 } })
	zoneList(st, "HoneySlide", { tex = M.TX.Glow, rate = 6, life = { 1.0, 1.3 }, size = NS({ { 0, 0.06 }, { 0.5, 0.09 }, { 1, 0.03 } }), speed = { 0, 0 }, acc = V3(0, -0.45, 0),
		col = CS({ { 0, rgb(255, 240, 170) }, { 1, H_HONEY } }), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }), le = 0.9, br = 1.3, z = 0.3 }, pick(st, Z.Honey.body, zGE(0.2), 0.6))
	zoneList(st, "Pollen", { tex = M.TX.Glow, rate = 6, life = { 0.8, 1.1 }, size = tw(0.05), speed = { 0.05, 0.12 }, acc = V3(0, -0.25, 0), drag = 0.6,
		col = CS({ { 0, WHITE }, { 1, H_GOLD } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25 }, PZ(st, cells, 0.1))
	softGlow(st, { "Glow", "Drop_Glow" }, rgb(255, 245, 200), 0.45, V3(0, 0.2, -0.15), H_HONEY, 3, 2.0)
end

---------------------------------------------------------------- ROYALSTILETTO GARGOYLE — трещины, крылья, глаза
local G_LAVA, G_HOT, G_DEEP, G_RED = rgb(255, 120, 25), rgb(255, 235, 170), rgb(150, 25, 10), rgb(255, 50, 40)
local G_COLD = rgb(110, 18, 12)
local G_CRACK = { V3(-0.162, 0.06, 0.35), V3(-0.162, 0.055, 0.6), V3(-0.162, 0.05, 0.85), V3(-0.162, 0.05, 1.1), V3(-0.162, 0.045, 1.35), V3(-0.162, 0.04, 1.6) }
local G_WING = { V3(0.281, 0.048, -0.422), V3(0.464, 0.048, -0.38), V3(0.184, 0.048, -0.316), V3(-0.622, 0.0, -0.382), V3(-0.45, 0.0, -0.39) }
local G_EYES = { V3(-0.001, 0.161, -0.06), V3(-0.029, 0.161, 0.028) }
local STONE = CS({ { 0, rgb(170, 165, 175) }, { 1, rgb(110, 105, 120) } })
-- G1 «Сердце статуи»: камень ожил — трещины и жилы крыльев бьются, как сердце (двойной удар): между ударами остывают до тёмно-
-- красного, на ударе раскаляются до бело-жёлтого, свет мигает в такт; на каждом ударе из трещин вверх летит сноп искр и
-- осыпается каменная пыль; глаза тлеют и курятся дымком; непрерывно поднимаются угольки.
VARS.G1 = function(st)
	local cracks = mirrorY(cat(G_CRACK, G_WING))
	local spark = zoneList(st, "BeatSpark", { tex = M.TX.Glow, rate = 0, life = { 0.6, 0.9 }, size = NS({ { 0, 0.06 }, { 0.6, 0.045 }, { 1, 0 } }), speed = { 1.0, 1.8 }, spread = 30,
		drag = 1.5, acc = V3(0, 2.5, 0), col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } }), le = 1, br = 1.8, z = 0.3, manual = true }, PZ(st, cracks, 0.05))
	local dust = zoneList(st, "BeatDust", { tex = M.TX.Dust, atlas = true, rate = 0, life = { 0.8, 1.1 }, size = NS({ { 0, 0.05 }, { 1, 0.03 } }), speed = { 0.2, 0.5 },
		acc = V3(0, -3.5, 0), col = STONE, le = 0, z = 0.2, manual = true }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 5, life = { 0.9, 1.2 }, size = NS({ { 0, 0.04 }, { 1, 0.025 } }), speed = { 0.03, 0.1 }, acc = V3(0, -2.5, 0),
		col = STONE, le = 0, z = 0.2 }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "Ember", { tex = M.TX.Glow, rate = 6, life = { 0.9, 1.2 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.1, 0.3 }, drag = 0.8, acc = V3(0, 1.8, 0),
		col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_RED } }), le = 1, br = 1.6, z = 0.3 }, PZ(st, cracks, 0.06))
	zoneList(st, "EyeSmoke", { tex = M.TX.SmokeSoft, fb4 = true, rate = 3, life = { 1.0, 1.3 }, size = NS({ { 0, 0.06 }, { 1, 0.22 } }), speed = { 0.1, 0.2 }, spread = 25, drag = 0.5,
		acc = V3(0, 0.8, 0), col = CS({ { 0, rgb(255, 110, 70) }, { 0.3, rgb(160, 25, 25) }, { 1, rgb(30, 5, 8) } }), tr = NS({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }), le = 0.3, z = 0.1 },
		PZ(st, mirrorY(G_EYES), 0.03))
	local nl = neon(st, { "Glow", "WingU_Glow", "WingD_Glow" })
	local eyes = neon(st, { "Eyes" })
	local L = light(st, V3(-0.15, 0, 0.4), G_LAVA, 5)
	local P, last = 1.3, -1
	st.bud += 14
	ups(st, function(t)
		local b = math.min(doublebeat(t, P), 1)
		local x = t % P
		local cyc = math.floor(t / P)
		if cyc ~= last and x < 0.1 then last = cyc; for _, z in spark.zones do pulse(st, z.e, st.lite and 3 or 9, 0.08, 0.75) end; for _, z in dust.zones do pulse(st, z.e, 14, 0.08, 0.9) end end
		local c = b < 0.5 and G_COLD:Lerp(G_LAVA, b * 2) or G_LAVA:Lerp(G_HOT, (b - 0.5) * 2)
		for _, n in nl do n.p.Color = c end
		for _, n in eyes do n.p.Color = n.c0:Lerp(rgb(255, 190, 120), 0.3 + 0.4 * b) end
		if L then L.Brightness = 0.3 + 3.5 * b end
	end)
end
-- G2 «Пробуждение»: статуя просыпается волнами — раз в 2.4 с вспыхивают глаза, и от гарды к острию по трещине бежит фронт
-- раскалённой лавы (яркое ядро-спрайт + свет едут по трещине, за фронтом трещина остывает); там, где прошёл фронт, от камня
-- откалываются куски (кувыркаются и падают), вверх бьёт столб искр; крылья тлеют; непрерывно сыплется каменная пыль.
VARS.G2 = function(st)
	local fz = {}
	for _, p in mirrorY(G_CRACK) do table.insert(fz, { p.X, p.Y, p.Z, 0.05, 0.05, 0.12 }) end
	local spark = zoneList(st, "FrontSpark", { tex = M.TX.Glow, rate = 1, life = { 0.5, 0.75 }, size = NS({ { 0, 0.06 }, { 1, 0 } }), speed = { 0.6, 1.2 }, spread = 20, drag = 1,
		acc = V3(0, 3, 0), col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } }), le = 1, br = 1.8, z = 0.3, manual = true }, pick(st, fz))
	local chip = zoneList(st, "Chip", { tex = M.TX.GargoyleA, atlas = true, rate = 1, life = { 0.9, 1.1 }, size = NS({ { 0, 0.08 }, { 0.85, 0.07 }, { 1, 0 } }), speed = { 0.3, 0.6 },
		acc = V3(0, -4, 0), rs = { -300, 300 }, col = CS({ { 0, rgb(255, 220, 200) }, { 1, rgb(200, 170, 160) } }), le = 0.1, z = 0.2, manual = true }, pick(st, fz))
	zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 7, life = { 0.9, 1.2 }, size = NS({ { 0, 0.04 }, { 1, 0.025 } }), speed = { 0.03, 0.1 }, acc = V3(0, -2.5, 0),
		col = STONE, le = 0, z = 0.2 }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "WingEmber", { tex = M.TX.Glow, rate = 5, life = { 0.8, 1.1 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.1, 0.25 }, drag = 0.8, acc = V3(0, 1.6, 0),
		col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_RED } }), le = 1, br = 1.5, z = 0.3 }, PZ(st, mirrorY(G_WING), 0.06))
	local front = sprite(st, M.TX.Glow, 0.55, nil, G_HOT)
	local front2 = sprite(st, M.TX.Glow, 0.3, nil, WHITE)
	local eyeFl = {}
	for _, e in mirrorY(G_EYES) do table.insert(eyeFl, { sp = sprite(st, M.TX.Star4, 0.4, nil, rgb(255, 120, 90)), p = e }) end
	local nl = neon(st, { "Glow" })
	local wing = neon(st, { "WingU_Glow", "WingD_Glow" })
	local eyes = neon(st, { "Eyes" })
	local L = light(st, V3(-0.15, 0, 0.3), G_LAVA, 4)
	local holder = L and L.Parent
	local P, RUN, z0, z1 = 2.4, 1.1, 0.2, 1.75
	st.bud += 18
	ups(st, function(t)
		local x = t % P
		local u = x / RUN
		local on = u <= 1
		local zf = z0 + (z1 - z0) * math.min(u, 1)
		for _, z in spark.zones do local w = on and math.exp(-((z.z - zf * st.k) / (0.18 * st.k)) ^ 2) or 0; z.e.Rate = (st.lite and 10 or 30) * w end
		for _, z in chip.zones do local w = on and math.exp(-((z.z - zf * st.k) / (0.15 * st.k)) ^ 2) or 0; z.e.Rate = (st.lite and 3 or 7) * w end
		local fp = V3(-0.162, 0.07, zf)
		local fa = on and math.sin(math.pi * math.min(u, 1)) ^ 0.5 or 0
		setSpr(st, front, fp * st.k, 0.8 + 0.3 * fa, 1.2 + 0.4 * fa, 1 - 0.9 * fa)
		setSpr(st, front2, fp * st.k, 1, 1.3, 1 - 0.95 * fa)
		if holder then for _, h in st.holders do if h.p == holder then h.cf = CFrame.new(fp * st.k) end end; L.Brightness = 0.4 + 3.2 * fa end
		local eb = math.exp(-(x / 0.18) ^ 2) + math.exp(-((x - P) / 0.18) ^ 2)
		for _, f in eyeFl do setSpr(st, f.sp, f.p * st.k, 0.5 + 0.8 * eb, 0.5 + 0.8 * eb, 1 - 0.95 * eb, 45) end
		for _, n in eyes do n.p.Color = n.c0:Lerp(rgb(255, 230, 180), eb) end
		local hot = 0.15 + 0.85 * fa
		for _, n in nl do n.p.Color = G_COLD:Lerp(G_LAVA, hot):Lerp(G_HOT, fa * fa * 0.6) end
		for _, n in wing do n.p.Color = G_COLD:Lerp(G_LAVA, 0.45 + 0.25 * math.sin(t * 2.3)) end
	end)
end


---------------------------------------------------------------- MythicR2 v2 (vfx-mythicR2, 26.11.2026): R v1 + слои деталей
-- Фидбек Daniil по R v1: «слишком просто, мало деталей, недобор». Эталоны красочности: Toxic X2 (7 слоёв), Vampire V2 (6),
-- Frost Demon F1 (9), Boo B2 (8). Здесь у каждого ножа фирменная механика R v1 остаётся главным слоем, к ней 5–7 поддерживающих
-- слоёв: блики на деталях (зоны с меша), вторичные частицы от главного движения, мягкая тематическая дымка у ключевой детали,
-- мерцающий PointLight, разброс размеров (крупные + средние + мелкие, envelope), тематические акценты.
-- Без сценок «раз в N секунд»: всё постоянно, а события — независимые случайные (every()).
local R1 = table.clone(VARS)
M.TX.Crystal = "rbxassetid://80860087099484" -- кристаллы 2x2 (из FrostBooFx), тонируются

-- независимое случайное событие: fn(t) каждые rnd(a, b) с
local function every(st, a, b, fn)
	local nt = rnd(0.05, b)
	ups(st, function(t) if t >= nt then nt = t + rnd(a, b); fn(t) end end)
end
-- мерцающий свет: шум + случайные всплески (spike), lift() — внешний подъём (вспышка события)
local function flicker(st, pos, col, range, base, amp, spd, spikeRate)
	local L = light(st, pos, col, range)
	if not L then return { lift = function() end } end
	local seed, spike = rng:NextNumber() * 50, 0
	local o = {}
	function o.lift(v) spike = math.max(spike, v) end
	ups(st, function(t, dt)
		if rng:NextNumber() < dt * (spikeRate or 1.5) then spike = math.max(spike, rnd(0.4, 0.9)) end
		spike = math.max(0, spike - dt * 5)
		local n = math.noise(t * spd, seed) * 0.5 + 0.5
		L.Brightness = base + amp * n + amp * 1.2 * spike
	end)
	return o
end
-- блики на деталях (Star4 и т. п.), стоят на ноже; size — studs (k = 1), разброс ±35 %
local function glintL(st, name, zl, col, size, rate, o)
	o = o or {}
	return zoneList(st, name, { tex = o.tex or M.TX.Star4, rate = rate, life = o.life or { 0.18, 0.32 }, size = NS({ { 0, 0 }, { 0.3, size, size * 0.35 }, { 1, 0 } }),
		speed = { 0, 0 }, rot = o.rot or { 0, 0 }, rs = o.rs or { 0, 0 }, col = CS({ { 0, WHITE }, { 1, col } }), tr = NS({ { 0, 0 }, { 1, 0.15 } }),
		le = 1, br = o.br or 1.7, z = o.z or 0.5, locked = true, nosc = true }, zl)
end
-- вторичные частицы (угольки, пыльца, искры, песчинки): разброс размеров через envelope
local function motes(st, name, zl, o)
	local s = o.s or 0.05
	return zoneList(st, name, { tex = o.tex or M.TX.Glow, atlas = o.atlas, fb4 = o.fb4, rate = o.rate, life = o.life,
		size = o.size or NS({ { 0, s, s * 0.45 }, { 0.7, s * 0.7, s * 0.3 }, { 1, 0 } }),
		speed = o.speed or { 0.1, 0.3 }, spread = o.spread, acc = o.acc, drag = o.drag or 0.8, col = o.col, tr = o.tr or NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
		le = o.le or 1, br = o.br or 1.6, z = o.z or 0.3, rot = o.rot, rs = o.rs, dirCF = o.dirCF, orient = o.orient, squash = o.squash, nosc = true, locked = o.locked }, zl)
end
-- мягкое облако: дым (le 0), туманность/свечение (le > 0)
local function cloud(st, name, zl, o)
	return zoneList(st, name, { tex = o.tex or M.TX.SmokeSoft, atlas = o.atlas, fb4 = o.tex == nil, rate = o.rate, life = o.life,
		size = NS({ { 0, o.s0, o.s0 * 0.25 }, { 1, o.s1, o.s1 * 0.2 } }), speed = o.speed or { 0.03, 0.08 }, acc = o.acc, drag = o.drag or 0.5, col = o.col,
		tr = o.tr or NS({ { 0, 1 }, { 0.25, 0.6 }, { 0.7, 0.7 }, { 1, 1 } }), le = o.le or 0, br = o.br or 1, z = o.z or -0.2, rs = o.rs or { -25, 25 },
		locked = o.locked, nosc = true }, zl)
end
-- искорка-вспышка в случайной точке детали (звезда + сноп искр), события случайные
local function sparkFlash(st, pts, o)
	local p = pin(st, "Flash")
	local star = emitterOn(st, p, { name = "FStar", tex = M.TX.Star4, life = { 0.2, 0.28 }, size = NS({ { 0, 0 }, { 0.25, o.s * 0.5 }, { 1, 0 } }), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, o.c } }), le = 1, br = 2, z = 0.6, rs = { 0, 0 } })
	local sp = emitterOn(st, p, { name = "FSpark", life = { 0.3, 0.45 }, size = NS({ { 0, o.s * 0.13, o.s * 0.05 }, { 1, 0 } }), speed = { 0.6, 1.2 }, drag = 3,
		acc = o.acc, col = CS({ { 0, WHITE }, { 1, o.c } }), le = 1, br = 1.9 })
	every(st, o.gap[1], o.gap[2], function()
		p.CFrame = st.body.CFrame * CFrame.new(pts[math.random(#pts)] * st.k)
		pulse(st, star, 25, 0.05, 0.25); pulse(st, sp, (o.n or 5) * 14, 0.07, 0.4)
		if o.onFlash then o.onFlash() end
	end)
end
-- глаза/детали вспыхивают звездой в случайные моменты (каждая точка сама по себе) + сноп искр
local function eyeFlares(st, pts, col, size, gap, sparkCol, onFlash)
	for _, e in pts do
		local sp = sprite(st, M.TX.Star4, size, nil, col)
		local p = pin(st, "EyeFl")
		local em = emitterOn(st, p, { name = "EyeBurst", life = { 0.3, 0.5 }, size = NS({ { 0, 0.028, 0.01 }, { 1, 0 } }), speed = { 0.7, 1.3 }, drag = 3, col = sparkCol, le = 1, br = 2 })
		local t0 = -10
		every(st, gap[1], gap[2], function(t)
			t0 = t; p.CFrame = st.body.CFrame * CFrame.new(e * st.k); pulse(st, em, 80, 0.06, 0.4)
			if onFlash then onFlash(e) end
		end)
		ups(st, function(t)
			local x = t - t0
			local b = x < 0.04 and x / 0.04 or math.exp(-(x - 0.04) / 0.14)
			setSpr(st, sp, e * st.k, 0.3 + 0.9 * b, 0.3 + 0.9 * b, 1 - 0.95 * b, t * 60)
		end)
	end
end
-- шлейф мелких частиц за спрайтами указанной текстуры (пчёлы R v1): находит их булавки в st.f
local function spriteTails(st, img, T)
	if st.lite then return end
	for _, p in st.f:GetChildren() do
		local g = p:FindFirstChildOfClass("BillboardGui")
		local l = g and g:FindFirstChildOfClass("ImageLabel")
		if l and l.Image == img then tail(st, p, T) end
	end
end

---------------------------------------------------------------- ONI
local ONI_RED, ONI_HOT = rgb(255, 45, 35), rgb(255, 240, 215)
local SPARK_RED = CS({ { 0, ONI_HOT }, { 0.3, rgb(255, 90, 60) }, { 1, rgb(160, 0, 20) } })
local ASH = CS({ { 0, rgb(95, 75, 75) }, { 1, rgb(35, 28, 30) } })
local function oniDetails(st, o)
	local line = pick(st, Z.Oni.glow, zGE(0.9), 0.9)
	local mask = pick(st, Z.Oni.body, zIn(0.3, 0.8), 0.75)
	-- красные искры трещат на линии клинка + блики на линии
	motes(st, "LineSpark", line, { rate = o.spark or 10, life = { 0.25, 0.45 }, s = 0.075, speed = { 0.5, 1.1 }, drag = 3.5, acc = V3(0, 0.6, 0), col = SPARK_RED, br = 2 })
	glintL(st, "LineGlint", line, ONI_RED, 0.28, 3)
	glintL(st, "HornTip", PZ(st, { V3(0.34, 0, 1.12), V3(-0.34, 0, 1.12), V3(0.54, 0, 0.68), V3(-0.54, 0, 0.68) }, 0.04), rgb(255, 150, 60), 0.22, 2.5)
	-- пепел (не светится) с рогов и маски
	motes(st, "Ash", cat(PZ(st, ONI_HORNS, 0.07), mask), { tex = M.TX.Dust, atlas = true, rate = 5, life = { 1.2, 1.6 }, s = 0.09, speed = { 0.08, 0.2 },
		acc = V3(0.15, 0.45, 0), drag = 0.6, rs = { -90, 90 }, col = ASH, le = 0, br = 1, tr = NS({ { 0, 1 }, { 0.15, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), z = 0.1 })
	-- тёмный дым от маски
	cloud(st, "MaskSmoke", mask, { rate = 2.6, life = { 1.4, 1.8 }, s0 = 0.18, s1 = 0.55, acc = V3(0, 0.55, 0),
		col = CS({ { 0, rgb(120, 20, 25) }, { 0.4, rgb(45, 8, 12) }, { 1, rgb(10, 4, 6) } }), tr = NS({ { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.6 }, { 1, 1 } }) })
	-- крупные раскалённые угли (крупные + мелкие)
	motes(st, "Coal", PZ(st, ONI_HORNS, 0.05), { rate = o.coal or 4, life = { 1.0, 1.4 }, s = 0.11, speed = { 0.15, 0.35 }, acc = V3(0, 1.4, 0), drag = 1,
		col = CS({ { 0, ONI_HOT }, { 0.35, rgb(255, 120, 40) }, { 1, rgb(150, 10, 20) } }), br = 1.8 })
	-- мягкое алое свечение у маски (не заливает нож)
	cloud(st, "MaskAura", PZ(st, { V3(0, 0, 0.51) }, 0.08), { tex = M.TX.Glow, rate = 2.2, life = { 0.9, 1.2 }, s0 = 0.75, s1 = 0.95, speed = { 0, 0 },
		col = CS({ { 0, rgb(255, 80, 50) }, { 1, rgb(200, 0, 30) } }), tr = NS({ { 0, 1 }, { 0.4, 0.8 }, { 1, 1 } }), le = 1, locked = true, z = -0.3 })
	return flicker(st, V3(0, 0.3, 0.6), ONI_RED, 6, 0.6, 1.4, 5, 1.2)
end
-- O1 «Взгляд Они» v2: шлейфы частиц из глаз + пламя по рогам (R v1) + искры на линии, пепел, дым маски, угли, аура, вспышки глаз, свет
VARS.O1 = function(st)
	R1.O1(st)
	local fl = oniDetails(st, {})
	local eyes = mirrorY(ONI_EYES)
	if st.lite then eyes = ONI_EYES end
	eyeFlares(st, eyes, rgb(255, 225, 190), 0.42, { 1.0, 3.2 }, SPARK_RED, function() fl.lift(1) end)
end
-- O2 «Ярость Они» v2: ленты света из глаз; по каждому рогу СВОЯ волна пламени в случайный момент; глаза вспыхивают независимо,
-- на вспышке — сноп углей и клинок разгорается; + искры на линии, пепел, дым маски, угли, аура, мерцающий свет
VARS.O2 = function(st)
	local eyesAll = mirrorY(ONI_EYES)
	local ss = {}
	for i, e in eyesAll do if not st.lite or e.Y > 0 then table.insert(ss, { s = streamer(st, 7, 0.16, EYE_TRAIL), p = e, ph = i * 1.7 }) end end
	local hz = {}
	for _, s in { 1, -1 } do for _, p in hornPts(s) do table.insert(hz, { p.X, p.Y, p.Z, 0.05, 0.05, 0.05 }) end end
	local fire = zoneList(st, "HornWave", { tex = M.TX.FireAnime, fb4 = true, rate = 1, life = { 0.38, 0.48 }, size = NS({ { 0, 0.12 }, { 0.3, 0.19 }, { 1, 0.03 } }),
		speed = { 0.05, 0.15 }, acc = V3(0, 4.2, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = ONI_FIRE, tr = FIRE_TR, le = 0.8, br = 1.9, z = 0.15, manual = true }, pick(st, hz))
	for _, z in fire.zones do
		local p = z.cf.Position / st.k
		z.side = p.X > 0 and 1 or 2; z.j = 1 + 5 * (p.Z - 0.43) / 0.69
	end
	local wave = { -9, -9 }
	for s = 1, 2 do every(st, 0.8, 2.4, function(t) wave[s] = t end) end
	st.bud += 12 * 2.2 * 0.43 + 8
	local emb = point(st, "RageEmber", { tex = M.TX.Glow, rate = 0, life = { 0.6, 0.9 }, size = NS({ { 0, 0.06, 0.025 }, { 1, 0 } }), speed = { 1.2, 2.0 }, drag = 2.2, acc = V3(0, 1.5, 0),
		col = CS({ { 0, rgb(255, 240, 200) }, { 0.4, rgb(255, 90, 40) }, { 1, rgb(160, 0, 20) } }), le = 1, br = 1.8, z = 0.3, manual = true }, V3(0, 0, 0.55), 0.15)
	local blade = neon(st, { "Glow" })
	local eyeNeon = neon(st, { "Gem" })
	local rage = 0
	local fl = oniDetails(st, { spark = 8, coal = 3 })
	eyeFlares(st, st.lite and ONI_EYES or eyesAll, rgb(255, 235, 200), 0.5, { 0.9, 2.8 }, SPARK_RED, function()
		rage = 1; fl.lift(1.2); pulse(st, emb.zones[1].e, 90, 0.07, 0.75)
	end)
	ups(st, function(t, dt)
		rage = math.max(0, rage - dt * 3)
		for _, z in fire.zones do
			local front = (t - wave[z.side]) / 0.45 * 6
			local w = (front > -1 and front < 9) and math.exp(-((z.j - front) / 1.2) ^ 2) or 0
			z.e.Rate = (st.lite and 8 or 26) * w + 2.2
		end
		local n = math.noise(t * 4, 3.3) * 0.5 + 0.5
		for _, e in eyeNeon do e.p.Color = e.c0:Lerp(WHITE, 0.3 + 0.25 * n + 0.45 * rage) end
		for _, b in blade do b.p.Color = b.c0:Lerp(rgb(255, 170, 150), 0.15 * n + 0.6 * rage) end
		for _, s in ss do streamerStep(st, s.s, t, s.p, V3(0.18, 0, -1).Unit, 0.085, 0.07, 9, s.ph, 0.8 + 0.2 * rage, 0.03) end
	end)
end

---------------------------------------------------------------- VOID
local V_DEEP = rgb(40, 15, 95)
local function voidPts() local t = {} for _, r in cat(Z.Void.shards, Z.Void.glow) do if r[3] > 0.7 then table.insert(t, V3(r[1], r[2], r[3])) end end return t end
local function voidDetails(st, o)
	local crystals = cat(pick(st, Z.Void.shards, nil, 0.9), pick(st, Z.Void.glow, zGE(0.7), 0.8))
	-- звёздная крошка мерцает по кристаллам (мелкая) + крупные блики на гранях
	glintL(st, "StarDust", crystals, V_LAV, 0.13, o.dust or 12, { life = { 0.25, 0.45 } })
	glintL(st, "Facet", pick(st, Z.Void.shards, nil, 0.7), V_PINK, 0.36, 2.2, { rot = { -20, 20 } })
	-- фиолетовая туманность у ядра (лёгкая, на ноже)
	cloud(st, "Nebula", PZ(st, { CORE_V }, 0.12), { tex = M.TX.Wisp, atlas = true, rate = o.neb or 3, life = { 1.4, 1.8 }, s0 = 0.35, s1 = 0.72, speed = { 0.02, 0.05 },
		col = CS({ { 0, V_PINK }, { 0.5, V_VIO }, { 1, V_DEEP } }), tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } }), le = 0.6, locked = true, rs = { -60, 60 } })
	-- пылинки пустоты висят вокруг клинка (средние, мягкие)
	motes(st, "VoidMote", pick(st, Z.Void.body, nil, 0.9), { rate = 5, life = { 0.9, 1.3 }, s = 0.055, speed = { 0.05, 0.12 }, drag = 0.5, col = CS({ { 0, V_LAV }, { 1, V_VIO } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), br = 1.4 })
	-- искорки-вспышки на кристаллах (случайно) + пульсирующий свет кристаллов
	local fl = flicker(st, V3(0, 0, 1.7), V_VIO, 4.5, 0.3, 0.9, 3, 1)
	sparkFlash(st, voidPts(), { c = V_PINK, s = 0.42, gap = { 0.25, 0.8 }, n = 5, onFlash = function() fl.lift(0.7) end })
	return fl
end
-- V1 «Кеплеров диск» v2: орбиты-шлейфы + затягивание в ядро + кольцо (R v1) + звёздная крошка, блики граней, туманность, пылинки, вспышки, свет
VARS.V1 = function(st)
	R1.V1(st)
	voidDetails(st, {})
end
-- V2 «Горизонт событий» v2: плоский диск + звёзды по спирали (R v1), удары ядра в случайном ритме; + затягивание искр,
-- осколки-кристаллики дрейфуют прочь от граней, глубокая индиго-дымка, звёздная крошка, блики, туманность, вспышки, свет
VARS.V2 = function(st)
	local dcf = CFrame.fromMatrix(CORE_V * st.k, DISK_U, DISK_N)
	local function flat(name, o) return zoneList(st, name, o, { { cf = dcf, size = V3(0.04, 0.04, 0.04) * st.k, w = 1, z = CORE_V.Z * st.k } }) end
	flat("DiskSwirl", { tex = M.TX.Wisp, rate = 11, life = { 0.9, 1.1 }, size = NS({ { 0, 0.62 }, { 1, 0.1 } }), speed = { 0.01, 0.01 }, spread = 0, rot = { 0, 360 }, rs = { 260, 320 },
		col = CS({ { 0, V_VIO }, { 0.5, V_PINK }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.25, 0.35 }, { 0.8, 0.3 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.1,
		orient = Enum.ParticleOrientation.VelocityPerpendicular })
	flat("DiskRing", { tex = M.TX.Ring, rate = 2.2, life = { 0.9, 0.9 }, size = NS({ { 0, 0.55 }, { 1, 0.06 } }), speed = { 0.01, 0.01 }, spread = 0, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, V_VIO }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.3, 0.3 }, { 1, 0.6 } }), le = 1, br = 1.6, z = 0.12, orient = Enum.ParticleOrientation.VelocityPerpendicular })
	local stars = {}
	for i = 1, st.lite and 3 or 7 do stars[i] = { sp = sprite(st, M.TX.Star4, 0.22, nil, (i % 2 == 0) and V_PINK or V_LAV), t0 = -i * 0.33, T = rnd(1.0, 1.4) } end
	local starts = {}
	for _, r in cat(Z.Void.body, Z.Void.shards) do local c = V3(r[1], r[2], r[3]); if (c - CORE_V).Magnitude > 0.45 then table.insert(starts, c) end end
	local nl = neon(st, { "Core" })
	local flare = point(st, "CoreFlare", { tex = M.TX.Glow, rate = 0, life = { 0.25, 0.3 }, size = NS({ { 0, 0.35 }, { 1, 0.6 } }), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, V_PINK } }),
		tr = NS({ { 0, 0.1 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.5, locked = true, manual = true }, CORE_V, 0.02)
	infall(st, cat(Z.Void.body, Z.Void.shards), 0.6, 13, INF_COL, NS({ { 0, 0.045 }, { 0.7, 0.035 }, { 1, 0.012 } }))
	motes(st, "Shardlet", pick(st, Z.Void.shards, nil, 0.8), { tex = M.TX.Crystal, atlas = true, rate = 3.5, life = { 1.1, 1.5 }, s = 0.09, speed = { 0.12, 0.25 }, drag = 1.2,
		rs = { -160, 160 }, col = CS({ { 0, V_LAV }, { 1, V_VIO } }), le = 0.5, br = 1.3, tr = NS({ { 0, 1 }, { 0.15, 0 }, { 0.75, 0.2 }, { 1, 1 } }) })
	cloud(st, "DeepHaze", PZ(st, { CORE_V, V3(0, 0, 1.4) }, 0.15), { rate = 1.6, life = { 1.8, 2.2 }, s0 = 0.5, s1 = 0.9, col = CS({ { 0, rgb(120, 60, 220) }, { 1, V_DEEP } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.75 }, { 0.7, 0.8 }, { 1, 1 } }), le = 0.3, z = -0.5 })
	local L = light(st, CORE_V, V_VIO, 4.5)
	voidDetails(st, { dust = 14, neb = 3.5 })
	local beat = -9
	every(st, 0.8, 2.0, function(t) beat = t; pulse(st, flare.zones[1].e, 40, 0.06, 0.28) end)
	ups(st, function(t)
		for _, s in stars do
			local u = (t - s.t0) / s.T
			if u >= 1 or not s.c then s.t0 = t; s.c = starts[math.random(#starts)]; s.dir = sgn(); s.T = rnd(1.0, 1.4); u = 0 end
			local d = s.c - CORE_V
			local r = d.Magnitude * (1 - u * u)
			local a = math.atan2(d.X, d.Z) + s.dir * u * u * 4.5
			local pos = CORE_V + V3(math.sin(a) * r, d.Y * (1 - u), math.cos(a) * r)
			local sc = 0.4 + 0.6 * math.sin(math.pi * math.min(u * 1.4, 1))
			setSpr(st, s.sp, pos * st.k, sc * (1 - 0.6 * u), sc * (1 - 0.6 * u), 0.05 + 0.8 * u ^ 3, t * 90)
		end
		local x = t - beat
		local b = math.exp(-(x / 0.12) ^ 2)
		local n = math.noise(t * 2.5, 7.1) * 0.5 + 0.5
		for _, e in nl do e.p.Color = e.c0:Lerp(WHITE, 0.2 * n + 0.8 * b) end
		if L then L.Brightness = 0.6 + 0.6 * n + 3 * b end
	end)
end

---------------------------------------------------------------- MUMMY
local M_DARK = rgb(10, 40, 18)
local function mummyDetails(st, o)
	local slits = pick(st, Z.Mummy.glow, nil, 0.6)
	local band = cat(pick(st, Z.Mummy.tails, nil, 1.0), pick(st, Z.Mummy.body, zLE(-0.3), 0.8))
	local wind = o.wind or V3(0.4, 0, 0)
	-- песчинки срываются с бинтов (мелкие, разные), сухая пыль клубится
	motes(st, "Grain", band, { tex = M.TX.Dust, atlas = true, rate = o.grain or 9, life = { 0.8, 1.1 }, s = 0.045, speed = { 0.1, 0.3 }, acc = wind + V3(0, -2.2, 0), drag = 0.4,
		col = SAND, le = 0, br = 1, rs = { -120, 120 }, z = 0.2 })
	cloud(st, "DustPuff", band, { tex = M.TX.Dust, atlas = true, rate = o.puff or 2.2, life = { 1.2, 1.5 }, s0 = 0.16, s1 = 0.42, speed = { 0.05, 0.12 }, acc = wind * 0.5 + V3(0, -0.1, 0),
		col = CS({ { 0, rgb(235, 210, 160) }, { 1, rgb(170, 140, 95) } }), tr = NS({ { 0, 1 }, { 0.25, 0.55 }, { 1, 1 } }), z = -0.1 })
	-- проклятый зелёный дымок из прорезей + зелёные души-завитки поднимаются
	cloud(st, "CurseSmoke", slits, { rate = 2, life = { 1.4, 1.8 }, s0 = 0.15, s1 = 0.45, acc = V3(0, 0.4, 0), col = CS({ { 0, rgb(60, 170, 70) }, { 1, M_DARK } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.5 }, { 0.7, 0.65 }, { 1, 1 } }), le = 0.2 })
	cloud(st, "SoulWisp", slits, { tex = M.TX.Wisp, atlas = true, rate = o.souls or 2.4, life = { 1.2, 1.5 }, s0 = 0.16, s1 = 0.32, speed = { 0.1, 0.2 }, acc = V3(0, 0.7, 0),
		col = CS({ { 0, M_GRN_L }, { 0.5, M_GRN }, { 1, rgb(20, 90, 35) } }), tr = NS({ { 0, 1 }, { 0.25, 0.3 }, { 0.7, 0.45 }, { 1, 1 } }), le = 0.85, rs = { -80, 80 } })
	-- зелёные огоньки-искорки поднимаются (мелкие + средние)
	motes(st, "GreenMote", slits, { rate = 6, life = { 0.7, 1.0 }, s = 0.055, speed = { 0.1, 0.25 }, acc = V3(0, 0.9, 0), drag = 1,
		col = CS({ { 0, WHITE }, { 0.4, M_GRN_L }, { 1, M_GRN } }), br = 1.7 })
	-- блики на иероглифах (прорези), глазах и камнях
	glintL(st, "SlitGlint", slits, M_GRN, 0.22, 3)
	glintL(st, "EyeGlint", cat(pick(st, ptZones(mirrorY(M_EYES), 0.03)), pick(st, Z.Mummy.gems, nil, 1)), rgb(200, 255, 120), 0.3, 2.4)
	return flicker(st, V3(0, 0.2, 0.3), M_GRN, 5, 0.4, 1.2, 4, 1)
end
-- M1 «Проклятые бинты» v2: хвосты бинтов колышутся + нити + песок + огоньки и пламя в прорезях (R v1) + песчинки, пыль, дымок, души, огоньки, блики, свет
VARS.M1 = function(st)
	R1.M1(st)
	mummyDetails(st, {})
end
-- M2 «Ветер пустыни» v2: длинные ленты на ветру, струйки песка, души со шлейфом (R v1) + песок несёт ветром, пыль, дымок, завитки, огоньки, блики, свет
VARS.M2 = function(st)
	R1.M2(st)
	mummyDetails(st, { wind = V3(1.1, 0, 0.3), grain = 11, puff = 2.6, souls = 1.6 })
end

---------------------------------------------------------------- HONEYHUNTER
local function honeyDetails(st, o)
	local combs = pick(st, Z.Honey.combs, nil, 1)
	local around = cat(PZ(st, mirrorY(H_CELLS), 0.12), PZ(st, { H_DROP }, 0.1))
	-- пыльца висит и медленно оседает (крупная + мелкая)
	motes(st, "Pollen", cat(around, pick(st, Z.Honey.body, zIn(-1.9, 0.6), 0.9)), { rate = o.pollen or 9, life = { 1.1, 1.5 }, s = 0.05, speed = { 0.05, 0.15 },
		acc = V3(0, -0.15, 0), drag = 0.6, col = CS({ { 0, WHITE }, { 0.4, rgb(255, 235, 140) }, { 1, H_GOLD } }), tr = NS({ { 0, 1 }, { 0.15, 0 }, { 0.8, 0.2 }, { 1, 1 } }), br = 1.4 })
	-- золотые блики на сотах (крупные) + шестиугольники-акценты вспыхивают на ячейках
	glintL(st, "CombGlintL", combs, H_GOLD, 0.34, 2.5, { rot = { -15, 15 } })
	glintL(st, "HexPop", PZ(st, mirrorY(H_CELLS), 0.06), H_GOLD, 0.2, 2, { tex = M.TX.Hex, life = { 0.6, 0.8 }, br = 1.2 })
	-- тёплое свечение у сот (лёгкое)
	cloud(st, "WarmGlow", PZ(st, { V3(0, 0, -0.15) }, 0.12), { tex = M.TX.Glow, rate = 2.4, life = { 0.9, 1.2 }, s0 = 0.75, s1 = 0.95, speed = { 0, 0 },
		col = CS({ { 0, rgb(255, 210, 90) }, { 1, H_HONEY } }), tr = NS({ { 0, 1 }, { 0.4, 0.8 }, { 1, 1 } }), le = 1, locked = true, z = -0.3 })
	-- медовые искры капают с сот и капли-навершия
	motes(st, "HoneySpark", around, { tex = M.TX.Star4, rate = o.spark or 5, life = { 0.5, 0.8 }, s = 0.09, speed = { 0.1, 0.3 }, acc = V3(0, -1.2, 0), drag = 0.6,
		rot = { 0, 0 }, rs = { 0, 0 }, col = CS({ { 0, WHITE }, { 0.4, rgb(255, 220, 110) }, { 1, H_HONEY } }), br = 1.8 })
	-- медовая тёплая дымка у гарды
	cloud(st, "HoneyHaze", pick(st, Z.Honey.body, zIn(-0.8, 0.5), 0.9), { rate = 1.2, life = { 1.8, 2.2 }, s0 = 0.45, s1 = 0.8, col = CS({ { 0, rgb(255, 200, 90) }, { 1, rgb(140, 60, 5) } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.8 }, { 0.7, 0.85 }, { 1, 1 } }), le = 0.35, z = -0.5 })
	-- шлейф пыльцы за пчёлами
	spriteTails(st, M.TX.HoneyA, { size = NS({ { 0, 0.03 }, { 1, 0 } }), life = 0.5, rate = o.beeTail or 7, col = CS({ { 0, rgb(255, 245, 190) }, { 1, H_GOLD } }), le = 1, br = 1.6 })
	return flicker(st, V3(0, 0.3, -0.2), rgb(255, 170, 40), 5, 0.5, 1.1, 3.5, 1)
end
-- H1 «Стража улья» v2: пчёлы на орбитах + капли мёда на нитях (R v1) + шлейфы пыльцы, пыльца, блики сот, шестиугольники, свечение, медовые искры, дымка, свет
VARS.H1 = function(st)
	R1.H1(st)
	honeyDetails(st, {})
	zoneList(st, "HoneySlide", { tex = M.TX.Glow, rate = 5, life = { 1.0, 1.3 }, size = NS({ { 0, 0.06 }, { 0.5, 0.09 }, { 1, 0.03 } }), speed = { 0, 0 }, acc = V3(0, -0.45, 0),
		col = CS({ { 0, rgb(255, 240, 170) }, { 1, H_HONEY } }), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }), le = 0.9, br = 1.3, z = 0.3 }, pick(st, Z.Honey.body, zGE(0.2), 0.6))
end
-- H2 «Живой улей» v2: рой садится на соты + густой мёд (R v1) + шлейфы пыльцы за пчёлами и прочие слои деталей
VARS.H2 = function(st)
	R1.H2(st)
	honeyDetails(st, { pollen = 6, spark = 4, beeTail = 4 })
end

---------------------------------------------------------------- GARGOYLE
local HEAT = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } })
local function gargDetails(st, o)
	local cracks = mirrorY(cat(G_CRACK, G_WING))
	-- мелкие искры постоянно трещат из трещин
	motes(st, "CrackSpark", PZ(st, cracks, 0.04), { rate = o.spark or 6, life = { 0.35, 0.55 }, s = 0.06, speed = { 0.5, 1.0 }, drag = 3, acc = V3(0, 1.5, 0), col = HEAT, br = 2 })
	-- каменная крошка откалывается и кувыркается (не светится) + пыль
	motes(st, "Crumb", pick(st, Z.Gargoyle.body, nil, 0.8), { tex = M.TX.GargoyleA, atlas = true, rate = o.crumb or 2, life = { 0.9, 1.2 }, s = 0.08, speed = { 0.15, 0.35 },
		acc = V3(0, -4, 0), drag = 0.2, rs = { -300, 300 }, col = CS({ { 0, rgb(225, 215, 215) }, { 1, rgb(170, 160, 165) } }), le = 0.05, br = 1, z = 0.2 })
	-- раскалённые угли (крупные, медленные)
	motes(st, "HotCoal", PZ(st, cracks, 0.05), { rate = 3.5, life = { 1.0, 1.4 }, s = 0.1, speed = { 0.1, 0.25 }, acc = V3(0, 1.2, 0), drag = 1, col = HEAT, br = 1.8 })
	-- жар-марево над трещинами (очень прозрачные тёплые завитки)
	cloud(st, "HeatHaze", PZ(st, mirrorY(G_CRACK), 0.06), { tex = M.TX.Wisp, atlas = true, rate = 3, life = { 1.0, 1.3 }, s0 = 0.22, s1 = 0.5, speed = { 0.08, 0.15 },
		acc = V3(0, 0.9, 0), col = CS({ { 0, rgb(255, 170, 90) }, { 1, rgb(120, 30, 10) } }), tr = NS({ { 0, 1 }, { 0.3, 0.72 }, { 0.7, 0.8 }, { 1, 1 } }), le = 0.35, rs = { -60, 60 } })
	-- блики на жилах крыльев и трещине
	glintL(st, "VeinGlint", PZ(st, cracks, 0.04), rgb(255, 190, 90), 0.26, 3)
	-- мягкие огоньки-сгустки лавы в трещинах
	zoneList(st, "LavaOrb", { tex = M.TX.Glow, rate = 4, life = { 0.4, 0.6 }, size = NS({ { 0, 0 }, { 0.3, 0.3, 0.08 }, { 1, 0 } }), speed = { 0, 0 },
		col = CS({ { 0, G_HOT }, { 1, G_LAVA } }), tr = NS({ { 0, 0.3 }, { 1, 0.7 } }), le = 1, z = 0.25, locked = true, nosc = true }, PZ(st, mirrorY(G_CRACK), 0.05))
	return flicker(st, V3(-0.15, 0.3, 0.6), rgb(255, 120, 40), 5, 0.3, 1.0, 4, 1)
end
-- G1 «Сердце статуи» v2: трещины бьются двойным ударом (интервалы случайные 0.9–1.8 с) + искры, пыль, угли, дым глаз (R v1)
-- + постоянные искры, крошка, раскалённые угли, жар-марево, блики жил, сгустки лавы, капли лавы с клинка, мерцающий свет
VARS.G1 = function(st)
	local cracks = mirrorY(cat(G_CRACK, G_WING))
	local spark = zoneList(st, "BeatSpark", { tex = M.TX.Glow, rate = 0, life = { 0.6, 0.9 }, size = NS({ { 0, 0.06, 0.02 }, { 0.6, 0.045 }, { 1, 0 } }), speed = { 1.0, 1.8 }, spread = 30,
		drag = 1.5, acc = V3(0, 2.5, 0), col = HEAT, le = 1, br = 1.8, z = 0.3, manual = true }, PZ(st, cracks, 0.05))
	local dust = zoneList(st, "BeatDust", { tex = M.TX.Dust, atlas = true, rate = 0, life = { 0.8, 1.1 }, size = NS({ { 0, 0.05 }, { 1, 0.03 } }), speed = { 0.2, 0.5 },
		acc = V3(0, -3.5, 0), col = STONE, le = 0, z = 0.2, manual = true }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 5, life = { 0.9, 1.2 }, size = NS({ { 0, 0.04 }, { 1, 0.025 } }), speed = { 0.03, 0.1 }, acc = V3(0, -2.5, 0),
		col = STONE, le = 0, z = 0.2 }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "EyeSmoke", { tex = M.TX.SmokeSoft, fb4 = true, rate = 3, life = { 1.0, 1.3 }, size = NS({ { 0, 0.06 }, { 1, 0.22 } }), speed = { 0.1, 0.2 }, spread = 25, drag = 0.5,
		acc = V3(0, 0.8, 0), col = CS({ { 0, rgb(255, 110, 70) }, { 0.3, rgb(160, 25, 25) }, { 1, rgb(30, 5, 8) } }), tr = NS({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }), le = 0.3, z = 0.1 },
		PZ(st, mirrorY(G_EYES), 0.03))
	local nl = neon(st, { "Glow", "WingU_Glow", "WingD_Glow" })
	local eyes = neon(st, { "Eyes" })
	local L = light(st, V3(-0.15, 0, 0.4), G_LAVA, 5)
	st.bud += 14
	local beatT = -9
	every(st, 0.9, 1.8, function(t)
		beatT = t
		for _, z in spark.zones do pulse(st, z.e, st.lite and 3 or 9, 0.08, 0.75) end
		for _, z in dust.zones do pulse(st, z.e, 14, 0.08, 0.9) end
	end)
	gargDetails(st, {})
	local spots = {}
	for _, p in mirrorY(G_CRACK) do if p.Z > 0.8 then table.insert(spots, V3(p.X, p.Y * 0.4, p.Z)) end end
	drip(st, { spots = spots, col = G_LAVA, colL = G_HOT, n = 2, r = 0.07, fall = 1.0, form = 0.9, stretch = 0.7, gap = 0.9, tailCol = HEAT, tailLife = 0.25, br = 1.5, pause = { 0.5, 1.6 } })
	ups(st, function(t)
		local x = t - beatT
		local b = math.min(math.exp(-(x / 0.07) ^ 2) + 0.7 * math.exp(-((x - 0.27) / 0.08) ^ 2), 1)
		local n = math.noise(t * 3, 5.5) * 0.5 + 0.5
		local h = math.max(b, 0.12 * n)
		local c = h < 0.5 and G_COLD:Lerp(G_LAVA, h * 2) or G_LAVA:Lerp(G_HOT, (h - 0.5) * 2)
		for _, e in nl do e.p.Color = c end
		for _, e in eyes do e.p.Color = e.c0:Lerp(rgb(255, 190, 120), 0.3 + 0.4 * b) end
		if L then L.Brightness = 0.3 + 0.4 * n + 3.2 * b end
	end)
end
-- G2 «Пробуждение» v2: по трещине бегут фронты раскалённой лавы в СЛУЧАЙНЫЕ моменты (иногда два подряд), за фронтом откалывается
-- камень и бьёт столб искр; глаза вспыхивают сами по себе; + искры, крошка, угли, марево, блики жил, сгустки лавы, свет
VARS.G2 = function(st)
	local fz = {}
	for _, p in mirrorY(G_CRACK) do table.insert(fz, { p.X, p.Y, p.Z, 0.05, 0.05, 0.12 }) end
	local spark = zoneList(st, "FrontSpark", { tex = M.TX.Glow, rate = 1, life = { 0.5, 0.75 }, size = NS({ { 0, 0.06, 0.02 }, { 1, 0 } }), speed = { 0.6, 1.2 }, spread = 20, drag = 1,
		acc = V3(0, 3, 0), col = HEAT, le = 1, br = 1.8, z = 0.3, manual = true }, pick(st, fz))
	local chip = zoneList(st, "Chip", { tex = M.TX.GargoyleA, atlas = true, rate = 1, life = { 0.9, 1.1 }, size = NS({ { 0, 0.08, 0.03 }, { 0.85, 0.07 }, { 1, 0 } }), speed = { 0.3, 0.6 },
		acc = V3(0, -4, 0), rs = { -300, 300 }, col = CS({ { 0, rgb(255, 220, 200) }, { 1, rgb(200, 170, 160) } }), le = 0.1, z = 0.2, manual = true }, pick(st, fz))
	zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 6, life = { 0.9, 1.2 }, size = NS({ { 0, 0.04 }, { 1, 0.025 } }), speed = { 0.03, 0.1 }, acc = V3(0, -2.5, 0),
		col = STONE, le = 0, z = 0.2 }, pick(st, Z.Gargoyle.body, nil, 0.7))
	zoneList(st, "EyeSmoke", { tex = M.TX.SmokeSoft, fb4 = true, rate = 2.5, life = { 1.0, 1.3 }, size = NS({ { 0, 0.06 }, { 1, 0.22 } }), speed = { 0.1, 0.2 }, spread = 25, drag = 0.5,
		acc = V3(0, 0.8, 0), col = CS({ { 0, rgb(255, 110, 70) }, { 0.3, rgb(160, 25, 25) }, { 1, rgb(30, 5, 8) } }), tr = NS({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }), le = 0.3, z = 0.1 },
		PZ(st, mirrorY(G_EYES), 0.03))
	local front = sprite(st, M.TX.Glow, 0.55, nil, G_HOT)
	local front2 = sprite(st, M.TX.Glow, 0.3, nil, WHITE)
	local nl = neon(st, { "Glow" })
	local wing = neon(st, { "WingU_Glow", "WingD_Glow" })
	local eyes = neon(st, { "Eyes" })
	local L = light(st, V3(-0.15, 0, 0.3), G_LAVA, 4)
	local holder = L and L.Parent
	local RUN, z0, z1 = 1.0, 0.2, 1.75
	local runT = -9
	st.bud += 16
	local eyeHot = 0
	every(st, 1.0, 2.6, function(t) if t - runT > RUN then runT = t end end)
	gargDetails(st, { spark = 5, crumb = 2.5 })
	eyeFlares(st, st.lite and { G_EYES[1] } or mirrorY(G_EYES), rgb(255, 130, 90), 0.36, { 1.2, 3.4 }, HEAT, function() eyeHot = 1 end)
	ups(st, function(t, dt)
		eyeHot = math.max(0, eyeHot - dt * 3)
		local u = (t - runT) / RUN
		local on = u >= 0 and u <= 1
		local zf = z0 + (z1 - z0) * math.clamp(u, 0, 1)
		for _, z in spark.zones do local w = on and math.exp(-((z.z - zf * st.k) / (0.18 * st.k)) ^ 2) or 0; z.e.Rate = (st.lite and 10 or 30) * w end
		for _, z in chip.zones do local w = on and math.exp(-((z.z - zf * st.k) / (0.15 * st.k)) ^ 2) or 0; z.e.Rate = (st.lite and 3 or 7) * w end
		local fp = V3(-0.162, 0.07, zf)
		local fa = on and math.sin(math.pi * u) ^ 0.5 or 0
		setSpr(st, front, fp * st.k, 0.8 + 0.3 * fa, 1.2 + 0.4 * fa, 1 - 0.9 * fa)
		setSpr(st, front2, fp * st.k, 1, 1.3, 1 - 0.95 * fa)
		if holder then for _, h in st.holders do if h.p == holder then h.cf = CFrame.new(fp * st.k) end end; L.Brightness = 0.5 + 3.2 * fa end
		local n = math.noise(t * 2.2, 9.4) * 0.5 + 0.5
		for _, e in eyes do e.p.Color = e.c0:Lerp(rgb(255, 230, 180), eyeHot) end
		local hot = 0.2 + 0.15 * n + 0.65 * fa
		for _, e in nl do e.p.Color = G_COLD:Lerp(G_LAVA, hot):Lerp(G_HOT, fa * fa * 0.6) end
		for _, e in wing do e.p.Color = G_COLD:Lerp(G_LAVA, 0.4 + 0.3 * n) end
	end)
end

M.VARIANTS = VARS
local KN = { O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Gargoyle" }
M.KNIFE = KN
function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicRFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicRFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, holders = {}, restore = {}, restoreCF = {}, ups = {}, pulses = {}, t = 0, ps = 0, bud = 0, nSpr = 0, nParts = 0,
		k = body.Size.Z / Z[knife].REFZ }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for _, h in st.holders do h.p.CFrame = cf * h.cf end
	for _, s in st.srcs do if not s.free then for _, z in s.zones do z.p.CFrame = cf * z.cf end end end
	if #st.pulses > 0 then
		local keep = {}
		for _, p in st.pulses do if t >= p.t then p.e.Rate = 0 else table.insert(keep, p) end end
		st.pulses = keep
	end
	for _, fn in st.ups do fn(t, dt) end
end
function M.budget(st) return st.bud end
function M.destroy(st)
	for p, c in st.restore do pcall(function() p.Color = c end) end
	for p, c in st.restoreCF do pcall(function() p.CFrame = c end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_R_v2 (vfx-mythicR2). Запуск в Edit:
--   _G.MR2Driver = require(workspace.VFX_Showcase.Mythic_R_v2.PreviewDriver:Clone()); _G.MR2Driver.start(workspace.VFX_Showcase.Mythic_R_v2)
-- Слоты MR2Variant — MythicR2Fx; слоты-эталоны (RefMod/RefVar) — одобренные MythicCFx X2 / MythicBFx V2.
-- Атрибуты стенда: TimeScale (замедление), Sway (false = ножи не покачиваются). stop() возвращает цвета, бинты и положение ножей.
local RunService = game:GetService("RunService")
local D = {}
local conns, built, sway = {}, {}, {}
function D.start(show)
	D.stop()
	local mods = {}
	local function mod(name) if not mods[name] then mods[name] = require(show[name]:Clone()) end return mods[name] end
	for _, slot in show:GetChildren() do
		local var, M = slot:GetAttribute("MR2Variant"), nil
		if var then M = mod("MythicR2Fx") elseif slot:GetAttribute("RefMod") and show:FindFirstChild(slot:GetAttribute("RefMod")) then
			M = mod(slot:GetAttribute("RefMod")); var = slot:GetAttribute("RefVar") end
		local knife = M and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			table.insert(sway, { m = knife, cf = knife:GetPivot(), ph = #sway * 0.7 })
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M, var = var, slot = slot.Name }) else warn("[MR2] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		if show:GetAttribute("Sway") ~= false then
			for _, s in sway do
				local a = math.rad(7) * math.sin(t * 2.2 + s.ph)
				local c = s.cf
				s.m:PivotTo(CFrame.new(c.Position) * CFrame.fromAxisAngle(Vector3.new(0, 0, 1), a) * c.Rotation)
			end
		end
		for _, b in built do
			local ok, err = pcall(b.M.step, b.st, t, dt)
			if not ok and not b.err then b.err = true; warn("[MR2] step " .. b.var .. ": " .. tostring(err)) end
		end
	end))
	return #built
end
function D.built() return built end
function D.stop()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
	for _, s in sway do pcall(function() s.m:PivotTo(s.cf) end) end
	table.clear(sway)
end
return D
]=====]
-- vfx-mythicR2: скелет витрины Workspace.VFX_Showcase.Mythic_R_v2 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3), центр (0, 470, 100).
-- Первые два слота — одобренные эталоны для сравнения: Toxic X2 (MythicCFx) и Vampire V2 (MythicBFx); модули копируются со стенда
-- Mythic_Sig_v1 (или MythicC_v1 / MythicB_v1). Чужие витрины (в т. ч. Mythic_R_v1) не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_R_v2"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_R_v2"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, 100)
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
label(part("Title", Vector3.new(80, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic R v2 — механика R v1 + слои деталей  ·  слева эталоны Toxic X2 и Vampire V2")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle,
	RV = KS.Hunter.Vampire, RX = KS.Dragon.Toxic }
local TITLES = {
	RX = "ЭТАЛОН · Toxic X2", RV = "ЭТАЛОН · Vampire V2",
	O1 = "Oni 1 · Взгляд Они v2", O2 = "Oni 2 · Ярость Они v2",
	V1 = "Void 1 · Кеплеров диск v2", V2 = "Void 2 · Горизонт событий v2",
	M1 = "Mummy 1 · Проклятые бинты v2", M2 = "Mummy 2 · Ветер пустыни v2",
	H1 = "Honey 1 · Стража улья v2", H2 = "Honey 2 · Живой улей v2",
	G1 = "Gargoyle 1 · Сердце статуи v2", G2 = "Gargoyle 2 · Пробуждение v2",
}
local ORDER = { "RX", "RV", "O1", "O2", "V1", "V2", "M1", "M2", "H1", "H2", "G1", "G2" }
local REF = { RV = { "MythicBFx", "V2", { "Mythic_Sig_v1", "MythicB_v1" } }, RX = { "MythicCFx", "X2", { "Mythic_Sig_v1", "MythicC_v1" } } }
for _, r in REF do
	for _, standName in r[3] do
		local src = SC:FindFirstChild(standName) and SC[standName]:FindFirstChild(r[1])
		if src and not show:FindFirstChild(r[1]) then src:Clone().Parent = show end
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -38.5 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id
	if REF[id] then m:SetAttribute("RefMod", REF[id][1]); m:SetAttribute("RefVar", REF[id][2]) else m:SetAttribute("MR2Variant", id) end
	local knife = SRC[REF[id] and id or id:sub(1, 1)]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(knife:GetScale() * 3)
	for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p:Destroy() end end
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(x, -2.7, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m), TITLES[id] or id)
	m.Parent = show
end
if MODULE_SRC then
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicR2Fx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
