-- vfx-own: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_Own_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.
-- Эталоны V2/X2 берут модули со стендов MythicB_v1 / MythicC_v1 (если их нет — слоты эталонов без эффекта).
-- Запуск эффектов: _G.MODriver = require(workspace.VFX_Showcase.Mythic_Own_v1.PreviewDriver:Clone()); _G.MODriver.start(workspace.VFX_Showcase.Mythic_Own_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicOwnFx v1 (vfx-own, 26.11.2026): Mythic-эффекты Kunai Oni / Kunai Void / Tactical Mummy / Hunter Honeyhunter / RoyalStiletto Gargoyle.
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
		local p = inst("Part", { Name = "MO_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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
	return inst("Part", { Name = "MO_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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
		local p = inst("Part", { Name = "MO_Drop" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = o.col, Size = V3(rr, rr, rr),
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
		segs[i] = inst("Part", { Name = "MO_Rib", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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

---------------------------------------------------------------- MythicOwnFx: общие инструменты «элемент ножа ожил»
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
		local p = inst("Part", { Name = "MO_Drop" .. i, Material = Enum.Material.Neon, Color = o.col, Size = V3(rr, rr, rr),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f)
		inst("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
		local tr = tail(st, p, { size = NS({ { 0, o.r * 0.62 }, { 1, o.r * 0.12 } }), life = o.tailLife or 0.3, rate = o.tailRate or 50, col = o.tailCol, le = 0.85, br = o.br or 1.3, gated = 0.3 })
		local sp = emitterOn(st, p, { name = "Splash", life = { 0.28, 0.42 }, size = NS({ { 0, o.r * 0.55 }, { 1, o.r * 0.12 } }), speed = { 0.9, 1.4 }, spread = 60,
			acc = V3(0, -6, 0), col = CS({ { 0, o.colL }, { 1, o.col } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.85, br = o.br or 1.3, z = 0.3 })
		local th = o.thread and inst("Part", { Name = "MO_Thread" .. i, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = o.col,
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

---------------------------------------------------------------- KUNAI ONI — красная линия клинка, глаза маски
local ONI_FIRE = CS({ { 0, rgb(255, 225, 150) }, { 0.2, rgb(255, 120, 40) }, { 0.5, rgb(240, 30, 40) }, { 0.85, rgb(120, 0, 25) }, { 1, rgb(30, 0, 8) } })
local ONI_LINE = { { 0, 0, 0.8, 0.07, 0.2, 0.3 }, { 0, 0, 1.1, 0.07, 0.2, 0.3 }, { 0, 0, 1.4, 0.06, 0.18, 0.3 }, { 0, 0, 1.7, 0.05, 0.16, 0.3 }, { 0, 0, 1.98, 0.04, 0.12, 0.22 } }
local ONI_EYES = { V3(0.002, 0.139, 0.433), V3(0.002, 0.139, 0.589) }
-- O1 «Горящая жила»: красная светящаяся линия клинка — это огонь. По всей линии с неё срываются тонкие аниме-языки пламени
-- (белое ядро → красный → тёмный), по линии бегает раскалённое белое мерцание, вверх летят угли; глаза маски тлеют угольками.
VARS.O1 = function(st)
	zoneList(st, "LineFire", { tex = M.TX.FireAnime, fb4 = true, rate = 20, life = { 0.45, 0.58 }, size = NS({ { 0, 0.17 }, { 0.3, 0.24 }, { 1, 0.05 } }),
		speed = { 0.05, 0.15 }, acc = V3(0, 4.0, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = ONI_FIRE, tr = FIRE_TR, le = 0.7, br = 1.6, z = 0.15 }, pick(st, ONI_LINE))
	zoneList(st, "LineHeat", { tex = M.TX.Glow, rate = 14, life = { 0.22, 0.32 }, size = tw(0.12), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, rgb(255, 120, 120) } }),
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }), le = 1, br = 1.5, z = 0.3, locked = true }, pick(st, ONI_LINE, nil, 0.6))
	zoneList(st, "Ember", { tex = M.TX.Glow, rate = 8, life = { 0.7, 1.0 }, size = NS({ { 0, 0.06 }, { 0.6, 0.045 }, { 1, 0 } }), speed = { 0.1, 0.3 }, drag = 1,
		acc = V3(0, 1.6, 0), col = CS({ { 0, rgb(255, 235, 200) }, { 0.4, rgb(255, 110, 50) }, { 1, rgb(200, 20, 30) } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), le = 1, br = 1.6, z = 0.3 },
		pick(st, ONI_LINE))
	local eyes = ptZones(mirrorY(ONI_EYES), 0.05)
	zoneList(st, "EyeCoal", { tex = M.TX.Glow, rate = 8, life = { 0.3, 0.45 }, size = tw(0.13), speed = { 0, 0 }, col = CS({ { 0, rgb(255, 240, 170) }, { 1, rgb(255, 110, 20) } }),
		tr = NS({ { 0, 0.15 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, pick(st, eyes))
	zoneList(st, "EyeAsh", { tex = M.TX.Glow, rate = 4, life = { 0.7, 0.9 }, size = NS({ { 0, 0.045 }, { 1, 0 } }), speed = { 0.05, 0.15 }, acc = V3(0, 1.0, 0), drag = 0.8,
		col = CS({ { 0, rgb(255, 220, 120) }, { 1, rgb(255, 80, 20) } }), le = 1, z = 0.3 }, pick(st, eyes))
	softGlow(st, { "Glow" }, rgb(255, 120, 110), 0.6, V3(0, 0, 1.3), rgb(255, 60, 50), 3.5, 1.3)
	softGlow(st, { "Gem" }, rgb(255, 240, 190), 0.7, V3(0, 0.2, 0.5), rgb(255, 140, 40), 2, 0.9)
end
-- O2 «Глаза Они»: глаза маски вспыхивают демоническим огнём — из каждого глаза рвётся вверх тонкий язык пламени
-- (жёлто-белое ядро → оранжевый → красный), глаза светятся; красная линия клинка тлеет: по ней пробегают искры-блики.
VARS.O2 = function(st)
	local eyes = ptZones(mirrorY(ONI_EYES), 0.04)
	zoneList(st, "EyeFire", { tex = M.TX.FireAnime, fb4 = true, rate = 30, life = { 0.4, 0.5 }, size = NS({ { 0, 0.13 }, { 0.3, 0.18 }, { 1, 0.03 } }),
		speed = { 0.05, 0.1 }, acc = V3(0, 4.2, 0), rot = { -8, 8 }, rs = { 0, 0 },
		col = CS({ { 0, rgb(255, 215, 120) }, { 0.2, rgb(255, 160, 50) }, { 0.5, rgb(255, 90, 30) }, { 0.8, rgb(200, 10, 30) }, { 1, rgb(50, 0, 10) } }),
		tr = FIRE_TR, le = 0.75, br = 1.6, z = 0.25 }, pick(st, eyes))
	zoneList(st, "EyeCore", { tex = M.TX.Glow, rate = 10, life = { 0.25, 0.35 }, size = tw(0.09), speed = { 0, 0 }, col = CS({ { 0, rgb(255, 235, 170) }, { 1, rgb(255, 130, 30) } }),
		tr = NS({ { 0, 0.05 }, { 1, 0.4 } }), le = 1, br = 1.5, z = 0.35, locked = true }, pick(st, eyes))
	zoneList(st, "LineGlint", { tex = M.TX.Star4, rate = 5, life = { 0.25, 0.35 }, size = tw(0.2), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, rgb(255, 90, 90) } }), le = 1, z = 0.35, locked = true }, pick(st, ONI_LINE, nil, 0.5))
	zoneList(st, "LineEmber", { tex = M.TX.Glow, rate = 7, life = { 0.7, 1.0 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.05, 0.2 }, acc = V3(0, 1.3, 0), drag = 1,
		col = CS({ { 0, rgb(255, 220, 200) }, { 0.5, rgb(255, 60, 60) }, { 1, rgb(150, 0, 20) } }), le = 1, br = 1.4, z = 0.3 }, pick(st, ONI_LINE))
	softGlow(st, { "Gem" }, rgb(255, 250, 220), 0.45, V3(0, 0.25, 0.5), rgb(255, 150, 40), 3, 0.8)
	softGlow(st, { "Glow" }, rgb(255, 110, 100), 0.5, V3(0, 0, 1.3), rgb(255, 50, 50), 3, 2.2)
end

---------------------------------------------------------------- KUNAI VOID — кристаллы, ядро, магнетовые жилы
local V_VIO, V_PINK, V_LAV = rgb(165, 80, 255), rgb(255, 120, 235), rgb(235, 215, 255)
local V_SPOTS = { V3(0.213, 0.042, 1.44), V3(-0.201, 0.043, 1.503), V3(0.013, 0.042, 1.841), V3(0, 0.032, 2.13), V3(0.12, 0.04, 1.2), V3(-0.11, 0.04, 1.25), V3(0.08, 0.035, 1.68) }
-- V1 «Осколки кристалла»: от кристаллов клинка откалываются маленькие копии его же кристалла (меш ShardTip с обводкой):
-- со вспышкой-бликом выскакивают, медленно отплывают и кувыркаются у поверхности, тают в фиолетово-розовую пыль.
VARS.V1 = function(st)
	local knife = st.body.Parent
	local src, srcO = knife:FindFirstChild("ShardTip"), knife:FindFirstChild("ShardTip_Outline")
	local rel = srcO and src.CFrame:ToObjectSpace(srcO.CFrame)
	local function mk(part, sc)
		local c = part:Clone(); c:ClearAllChildren(); c.Name = "MO_Chip"; c.Anchored = true; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false
		c.CastShadow = false; c.Archivable = false; c.Size = part.Size * sc; c.Transparency = 1; c.Parent = st.f; return c
	end
	local cs = {}
	for i = 1, st.lite and 2 or 5 do
		local sc = 0.62 * (0.75 + 0.5 * ((i * 37) % 5) / 4)
		local c = { main = mk(src, sc), sc = sc, ph = "wait", tt = 0.15 + i * 0.45 }
		c.main.Material = Enum.Material.Neon; c.main.Color = (i % 2 == 0) and rgb(235, 70, 225) or rgb(150, 80, 255); pcall(function() c.main.TextureID = "" end)
		c.out = srcO and mk(srcO, sc)
		c.dust = emitterOn(st, c.main, { name = "Dust", tex = M.TX.Dust, atlas = true, life = { 0.6, 0.9 }, size = NS({ { 0, 0.07 }, { 1, 0.03 } }), speed = { 0.05, 0.15 },
			drag = 1, acc = V3(0, 0.25, 0), col = CS({ { 0, WHITE }, { 0.35, V_PINK }, { 1, V_VIO } }), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), le = 1, br = 1.4 })
		c.glint = emitterOn(st, c.main, { name = "Glint", tex = M.TX.Star4, life = { 0.18, 0.25 }, size = tw(0.22), speed = { 0, 0 }, rs = { 0, 0 },
			col = CS({ { 0, WHITE }, { 1, V_LAV } }), le = 1, br = 2, z = 0.4 })
		c.glint.Rotation = NumberRange.new(0, 0)
		cs[i] = c
	end
	st.nParts += #cs * 2
	st.bud += #cs * 22 * 0.35 * 0.75
	ups(st, function(t, dt)
		local cf = st.body.CFrame
		for i, c in cs do
			if c.ph == "wait" and t >= c.tt then
				c.ph = "fly"; c.t0 = t; c.T = rnd(1.9, 2.5)
				local s = V_SPOTS[math.random(#V_SPOTS)]
				local sy = sgn()
				c.spot = V3(s.X + rnd(-0.05, 0.05), s.Y * sy, s.Z + rnd(-0.08, 0.08))
				c.dir = V3((s.X ~= 0 and math.sign(s.X) or sgn()) * rnd(0.3, 0.8), sy * rnd(0.7, 1.0), rnd(-0.2, 0.5)).Unit
				c.D = rnd(0.28, 0.45)
				c.rot0 = CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU))
				c.axis = V3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).Unit; c.w = math.rad(rnd(45, 95))
				pulse(st, c.glint, 45, 0.06, 0.22)
			end
			if c.ph == "fly" then
				local u = (t - c.t0) / c.T
				if u >= 1 then
					c.ph = "wait"; c.tt = t + rnd(0.2, 0.7); c.main.Transparency = 1; if c.out then c.out.Transparency = 1 end; c.dust.Rate = 0
				else
					local e = 1 - (1 - u) ^ 2
					local pos = c.spot + c.dir * c.D * e + V3(0, 0.03 * math.sin(t * 2.6 + i), 0)
					local grow = math.clamp(u / 0.07, 0, 1)
					local f = math.clamp((u - 0.55) / 0.45, 0, 1)
					local s = c.sc * (0.45 + 0.55 * grow) * (1 - 0.65 * f)
					local ccf = cf * CFrame.new(pos * st.k) * c.rot0 * CFrame.fromAxisAngle(c.axis, c.w * (t - c.t0))
					c.main.Size = src.Size * s; c.main.CFrame = ccf; c.main.Transparency = f ^ 1.4
					if c.out then c.out.Size = srcO.Size * s; c.out.CFrame = ccf * CFrame.new(rel.Position * (s / 1)) * rel.Rotation; c.out.Transparency = f ^ 1.4 end
					c.dust.Rate = (u > 0.5 and u < 0.97) and (st.lite and 8 or 22) or 0
				end
			end
		end
	end)
	zoneList(st, "FaceGlint", { tex = M.TX.Star4, rate = 3, life = { 0.25, 0.35 }, size = tw(0.22), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, V_LAV } }), le = 1, z = 0.4, locked = true }, PZ(st, V_SPOTS, 0.12))
	softGlow(st, { "Core", "Glow" }, rgb(255, 190, 250), 0.35, V3(0, 0, 0.82), V_PINK, 3.5, 2.4)
end
-- V2 «Искрящие жилы»: магентовые жилы клинка — живая энергия. Между точками жил (и от ядра к клинку) проскакивают
-- короткие ломаные разряды-молнии (Neon-сегменты: розовая оболочка + белое ядро), дрожат 0.15–0.2 с; на конце — сноп
-- искр; ядро и жилы вспыхивают вместе с разрядом.
VARS.V2 = function(st)
	local SEG = 5
	local as = {}
	local nA = st.lite and 1 or 2
	local function seg(col, tr)
		return inst("Part", { Name = "MO_Arc", Material = Enum.Material.Neon, Color = col, Size = V3(0.05, 0.05, 0.1), Anchored = true, CanCollide = false,
			CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f), tr
	end
	for i = 1, nA do
		local a = { o = {}, c = {}, on = false, tt = 0.2 + 0.35 * i, nj = 0 }
		for j = 1, SEG do a.o[j] = seg(rgb(255, 70, 235)); a.c[j] = seg(WHITE) end
		a.pin = pin(st, "ArcEnd")
		a.sp = emitterOn(st, a.pin, { name = "Spark", life = { 0.25, 0.4 }, size = NS({ { 0, 0.06 }, { 1, 0 } }), speed = { 1.0, 2.0 }, drag = 3, acc = V3(0, -2, 0),
			col = CS({ { 0, WHITE }, { 1, V_PINK } }), le = 1, br = 2 })
		a.fl = sprite(st, M.TX.Glow, 0.26, nil, V_PINK); a.fl.g.Enabled = false
		as[i] = a
	end
	st.nParts += nA * (SEG * 2 + 1)
	local nl = neon(st, { "Core", "Glow" })
	local L = light(st, V3(0, 0, 1.2), V_PINK, 4)
	local function path()
		if rng:NextNumber() < 0.3 then
			local sy = sgn()
			return V3(0, 0.11 * sy, 0.83), V3(rnd(-0.1, 0.1), 0.06 * sy, rnd(1.1, 1.35))
		end
		local sy = sgn()
		local z0 = rnd(0.95, 1.9)
		local z1 = math.min(z0 + rnd(0.35, 0.6), 2.3)
		local hw = math.max(0.05, (2.45 - z1) * 0.2)
		local sx = sgn()
		return V3(rnd(-0.03, 0.03), 0.055 * sy, z0), V3(sx * (hw + rnd(0.2, 0.4)), 0.05 * sy, z1)
	end
	local pts = table.create(SEG + 1)
	ups(st, function(t, dt)
		local cf = st.body.CFrame
		local any = 0
		for _, a in as do
			if not a.on and t >= a.tt then
				a.on = true; a.A, a.B = path(); a.tt = t + rnd(0.2, 0.3); a.nj = 0
				a.pin.CFrame = cf * CFrame.new(a.B * st.k)
				pulse(st, a.sp, 40, 0.1, 0.32)
			end
			if a.on then
				any = 1
				if t >= a.nj then
					a.nj = t + 0.045
					local d = a.B - a.A
					local perp = V3(d.Z, 0, -d.X).Unit
					for j = 0, SEG do
						local u = j / SEG
						local off = (j == 0 or j == SEG) and 0 or rnd(-0.13, 0.13)
						pts[j + 1] = cf:PointToWorldSpace((a.A:Lerp(a.B, u) + perp * off + V3(0, math.sign(a.A.Y) * rnd(0.06, 0.1), 0)) * st.k)
					end
					for j = 1, SEG do
						local p0, p1 = pts[j], pts[j + 1]
						local L2 = (p1 - p0).Magnitude * 1.08
						local c = CFrame.lookAt((p0 + p1) * 0.5, p1)
						a.o[j].Size = V3(0.075 * st.k, 0.075 * st.k, L2); a.o[j].CFrame = c; a.o[j].Transparency = 0.15
						a.c[j].Size = V3(0.04 * st.k, 0.04 * st.k, L2); a.c[j].CFrame = c; a.c[j].Transparency = 0
					end
					setSpr(st, a.fl, a.A:Lerp(a.B, 0.5) * st.k, 1, 1, rnd(0.3, 0.6))
				end
				if t >= a.tt then
					a.on = false; a.tt = t + rnd(0.08, 0.35)
					for j = 1, SEG do a.o[j].Transparency = 1; a.c[j].Transparency = 1 end
					setSpr(st, a.fl, a.B * st.k, 1, 1, 1)
				end
			end
		end
		local b = 0.15 + 0.15 * math.sin(t * TAU / 2.2) + 0.7 * any
		for _, n in nl do n.p.Color = n.c0:Lerp(rgb(255, 210, 255), b * 0.45) end
		if L then L.Brightness = 0.4 + 2.4 * any + 0.4 * b end
	end)
	zoneList(st, "CoreGlint", { tex = M.TX.Star4, rate = 2.5, life = { 0.3, 0.4 }, size = tw(0.32), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, V_LAV } }), le = 1, z = 0.4, locked = true }, PZ(st, { V3(0, 0.12, 0.816), V3(0, -0.12, 0.816) }, 0.03))
end

---------------------------------------------------------------- TACTICAL MUMMY — зелёные щели между бинтами
local M_GRN, M_GRN_L, M_GRN_D = rgb(80, 255, 110), rgb(215, 255, 205), rgb(10, 55, 25)
local M_EYES = { V3(0.019, 0.302, -0.509), V3(0.013, 0.297, -0.277) }
-- M1 «Проклятый туман»: из зелёных щелей между бинтами сочится тяжёлый светящийся туман — рождается тонкой струйкой
-- в щели, разбухает и стекает вниз с клинка, растворяясь; в щелях мерцает зелёный свет, глаза тлеют.
VARS.M1 = function(st)
	local Zk = Z.Mummy
	local slits = pick(st, Zk.glow, zGE(-0.1), 0.85)
	zoneList(st, "Mist", { tex = M.TX.SmokeSoft, fb4 = true, rate = 16, life = { 1.4, 1.8 }, size = NS({ { 0, 0.1 }, { 0.35, 0.28 }, { 1, 0.45 } }),
		tr = NS({ { 0, 1 }, { 0.15, 0.4 }, { 0.6, 0.6 }, { 1, 1 } }), col = CS({ { 0, M_GRN_L }, { 0.3, rgb(120, 255, 140) }, { 1, rgb(30, 120, 50) } }),
		speed = { 0.05, 0.12 }, drag = 0.9, acc = V3(0, -0.5, 0), rs = { -25, 25 }, le = 0.7, br = 1.3, z = -0.05 }, slits)
	zoneList(st, "SlitLight", { tex = M.TX.Glow, rate = 9, life = { 0.3, 0.45 }, size = tw(0.15), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }), le = 1, z = 0.3, locked = true }, pick(st, Zk.glow, zGE(-0.1), 0.5))
	zoneList(st, "EyeGlow", { tex = M.TX.Glow, rate = 4, life = { 0.4, 0.6 }, size = tw(0.15), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, pick(st, ptZones(mirrorY(M_EYES), 0.04)))
	softGlow(st, { "Glow", "Eyes_Glow" }, rgb(170, 255, 170), 0.45, V3(0, 0, 0.6), M_GRN, 3.5, 2.6)
end
-- M2 «Дыхание проклятия»: проклятие дышит — раз в ~2 с по щелям от гарды к острию пробегает волна: щели вспыхивают
-- и выдыхают зелёное призрачное пламя (языки вверх); на старте волны вспыхивают глаза мумии. Между вдохами щели тлеют.
VARS.M2 = function(st)
	local Zk = Z.Mummy
	local slits = pick(st, Zk.glow, zGE(-0.1), 0.85)
	local fire = zoneList(st, "GhostFire", { tex = M.TX.FireAnime, fb4 = true, rate = 1, life = { 0.42, 0.55 }, size = NS({ { 0, 0.14 }, { 0.3, 0.22 }, { 1, 0.04 } }),
		speed = { 0.05, 0.15 }, acc = V3(0, 2.4, 0), rot = { -10, 10 }, rs = { 0, 0 },
		col = CS({ { 0, rgb(240, 255, 235) }, { 0.2, rgb(150, 255, 150) }, { 0.5, M_GRN }, { 0.8, rgb(20, 130, 50) }, { 1, rgb(5, 30, 10) } }),
		tr = FIRE_TR, le = 0.9, br = 1.8, z = 0.15 }, slits)
	local eyes = zoneList(st, "EyeFlare", { tex = M.TX.Glow, rate = 1, life = { 0.3, 0.45 }, size = tw(0.24), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.05 }, { 1, 0.5 } }), le = 1, br = 1.5, z = 0.35, locked = true }, pick(st, ptZones(mirrorY(M_EYES), 0.04)))
	zoneList(st, "Smoulder", { tex = M.TX.Glow, rate = 6, life = { 0.3, 0.45 }, size = tw(0.12), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, pick(st, Zk.glow, zGE(-0.1), 0.5))
	local nl = neon(st, { "Glow", "Eyes_Glow" })
	local L = light(st, V3(0, 0, 0.6), M_GRN, 3.5)
	local P, RUN = 2.1, 0.85
	local zMin, zMax = -0.1 * st.k, 1.6 * st.k
	st.bud += 30 * 0.48 * 0.6
	ups(st, function(t)
		local u = (t % P) / RUN
		local zr = zMin + (zMax - zMin) * math.min(u, 1)
		local on = u <= 1.15 and 1 or 0
		local mx = 0
		for _, z in fire.zones do
			local w = on * math.exp(-((z.z - zr) / (0.28 * st.k)) ^ 2)
			mx = math.max(mx, w)
			z.e.Rate = (st.lite and 8 or 24) * w + 1.2
		end
		local eu = (t % P)
		local ew = math.exp(-(eu / 0.18) ^ 2)
		for _, z in eyes.zones do z.e.Rate = 18 * ew + 1.5 end
		local b = math.max(mx, ew) * 0.8 + 0.12
		for _, n in nl do n.p.Color = n.c0:Lerp(rgb(190, 255, 190), b * 0.5) end
		if L then L.Brightness = 0.4 + 2.2 * b end
	end)
end

---------------------------------------------------------------- HUNTER HONEYHUNTER — соты на гарде, капля, пчёлы
local H_GOLD, H_HONEY, H_AMBER = rgb(255, 215, 80), rgb(235, 130, 5), rgb(190, 80, 0)
local H_CELLS = { V3(-0.27, 0.09, -0.257), V3(0.026, 0.085, -0.147), V3(0.236, 0.09, -0.127), V3(0.04, 0.084, 0.01) }
local H_DROP = V3(-0.434, 0.051, -0.113)
local function bee(st, size) return sprite(st, M.TX.HoneyA, size, CELL(0)) end
local function honeyDrip(st, n, gap)
	local sp = mirrorY(H_CELLS)
	table.insert(sp, H_DROP); table.insert(sp, H_DROP); table.insert(sp, V3(H_DROP.X, -H_DROP.Y, H_DROP.Z))
	return drip(st, { spots = sp, col = H_HONEY, colL = rgb(255, 235, 150), n = n, r = 0.16, fall = 1.0, form = 1.15, stretch = 1.0, sag = 0.12, gap = gap or 0.6,
		tailCol = CS({ { 0, rgb(255, 225, 120) }, { 1, H_AMBER } }), tailLife = 0.3, tailRate = 45, thread = true, br = 1.2, pause = { 0.3, 0.9 } })
end
-- H1 «Сочащиеся соты»: из ячеек сот на гарде и с медовой капли сбоку набухают густые капли мёда — тянутся на тягучей
-- нити, отрываются, падают со светящимся следом и брызгают внизу. Соты переливаются, у сот лениво кружит одна пчела.
VARS.H1 = function(st)
	honeyDrip(st, 3, 0.55)
	zoneList(st, "CombGlint", { tex = M.TX.Star4, rate = 3.5, life = { 0.25, 0.35 }, size = tw(0.2), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, H_GOLD } }), le = 1, z = 0.4, locked = true }, PZ(st, mirrorY(H_CELLS), 0.07))
	softGlow(st, { "Glow", "Drop_Glow" }, rgb(255, 245, 200), 0.5, V3(0, 0.2, -0.15), H_HONEY, 3.5, 2.2)
	local b = bee(st, 0.3)
	local g = ghost(st, 4, M.TX.Glow, 0.09, CS({ { 0, H_GOLD }, { 1, H_AMBER } }), 0.04)
	ups(st, function(t)
		local w = 1.5
		local P = V3(0.05 + 0.42 * math.sin(t * w), 0.32 + 0.08 * math.sin(t * w * 2.3), -0.1 + 0.22 * math.sin(t * w * 2)) * st.k
		P += V3(math.noise(t * 6, 1) * 0.03, math.noise(t * 6, 2) * 0.03, 0) * st.k
		setSpr(st, b, P, (math.floor(t * 30) % 2 == 0) and 1 or 0.88, 1, 0)
		ghostStep(st, g, t, P, 0.7)
	end)
end
-- H2 «Пчёлы из сот»: из ячеек сот по очереди выползают пчёлы (2), делают петлю вдоль клинка с золотым следом и ныряют
-- обратно в другую ячейку; ячейка вспыхивает на вылете/влёте, из сот сыплется пыльца, с медовой капли изредка капает мёд.
VARS.H2 = function(st)
	local cells = mirrorY(H_CELLS)
	local bs = {}
	for i = 1, st.lite and 1 or 2 do
		local pinp = pin(st, "Cell")
		bs[i] = { sp = bee(st, 0.32), gh = ghost(st, 6, M.TX.Glow, 0.1, CS({ { 0, rgb(255, 245, 190) }, { 0.5, H_GOLD }, { 1, H_AMBER } }), 0.035),
			ph = "wait", tt = 0.2 + (i - 1) * 1.6, pin = pinp,
			flash = emitterOn(st, pinp, { name = "CellFlash", life = { 0.25, 0.35 }, size = tw(0.22), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, H_GOLD } }), le = 1, br = 1.6 }) }
		setSpr(st, bs[i].sp, V3(), 1, 1, 1)
		for _, q in bs[i].gh.sps do q.g.Enabled = false end
	end
	st.nParts += #bs
	ups(st, function(t)
		local cf = st.body.CFrame
		for i, b in bs do
			if b.ph == "wait" and t >= b.tt then
				b.ph = "fly"; b.t0 = t; b.T = rnd(2.6, 3.2)
				b.c1 = cells[math.random(#cells)]; b.c2 = cells[math.random(#cells)]
				b.side = sgn(); b.fy = math.sign(b.c1.Y); b.gh.hist = {}
				b.pin.CFrame = cf * CFrame.new(b.c1 * st.k); pulse(st, b.flash, 25, 0.08, 0.3)
			end
			if b.ph == "fly" then
				local u = (t - b.t0) / b.T
				if u >= 1 then
					b.ph = "wait"; b.tt = t + rnd(0.2, 0.5); setSpr(st, b.sp, V3(), 1, 1, 1)
					for _, s in b.gh.sps do s.g.Enabled = false end
					b.pin.CFrame = cf * CFrame.new(b.c2 * st.k); pulse(st, b.flash, 25, 0.08, 0.3)
				else
					local s = math.sin(math.pi * u)
					local P = b.c1:Lerp(b.c2, sm01(u)) + V3(b.side * (0.25 * s + 0.12 * math.sin(TAU * 2 * u)), b.fy * 0.38 * s, 1.25 * s + 0.12 * math.sin(TAU * 3 * u))
					P += V3(math.noise(t * 7, i) * 0.04, math.noise(t * 7, i + 5) * 0.04, 0)
					local sc = math.clamp(math.min(u, 1 - u) / 0.07, 0, 1)
					setSpr(st, b.sp, P * st.k, sc * ((math.floor(t * 30) % 2 == 0) and 1 or 0.88), sc, 0)
					ghostStep(st, b.gh, t, P * st.k, sc)
				end
			end
		end
	end)
	zoneList(st, "Pollen", { tex = M.TX.Glow, rate = 6, life = { 0.8, 1.1 }, size = tw(0.06), speed = { 0.05, 0.12 }, acc = V3(0, -0.25, 0), drag = 0.6,
		col = CS({ { 0, WHITE }, { 1, H_GOLD } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25 }, PZ(st, cells, 0.08))
	softGlow(st, { "Glow", "Drop_Glow" }, rgb(255, 245, 200), 0.45, V3(0, 0.2, -0.15), H_HONEY, 3, 2.0)
	drip(st, { spots = { H_DROP, V3(H_DROP.X, -H_DROP.Y, H_DROP.Z) }, col = H_HONEY, colL = rgb(255, 235, 150), n = 1, r = 0.15, fall = 1.0, form = 1.3, stretch = 1.0,
		sag = 0.12, tailCol = CS({ { 0, rgb(255, 225, 120) }, { 1, H_AMBER } }), thread = true, pause = { 0.8, 1.6 } })
end

---------------------------------------------------------------- ROYALSTILETTO GARGOYLE — трещины, глаза
local G_LAVA, G_HOT, G_DEEP, G_RED = rgb(255, 120, 25), rgb(255, 235, 170), rgb(150, 25, 10), rgb(255, 50, 40)
local G_CRACK = { V3(-0.162, 0.06, 0.35), V3(-0.162, 0.055, 0.6), V3(-0.162, 0.05, 0.85), V3(-0.162, 0.05, 1.1), V3(-0.162, 0.045, 1.35) }
local G_WING = { V3(0.281, 0.048, -0.422), V3(0.464, 0.048, -0.38), V3(0.184, 0.048, -0.316), V3(-0.622, 0.0, -0.382) }
local G_EYES = { V3(-0.001, 0.161, -0.06), V3(-0.029, 0.161, 0.028) }
-- G1 «Лава в трещинах»: трещины горгульи раскалились до жёлто-оранжевой лавы (Neon дышит жаром); из трещины клинка
-- и жил крыльев набухают яркие капли лавы и падают с огненным хвостом и брызгами; по трещине медленно ползут раскалённые
-- капельки; из глаз вверх летят искры.
VARS.G1 = function(st)
	drip(st, { spots = mirrorY(cat(G_CRACK, G_CRACK, G_WING)), col = G_LAVA, colL = G_HOT, n = 3, r = 0.17, fall = 1.3, form = 0.7, stretch = 0.9, gap = 0.45,
		tailCol = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } }), tailLife = 0.35, tailRate = 55, br = 1.6, pause = { 0.15, 0.5 } })
	zoneList(st, "Trickle", { tex = M.TX.Glow, rate = 9, life = { 0.7, 0.9 }, size = NS({ { 0, 0.11 }, { 1, 0.04 } }), speed = { 0, 0.04 }, acc = V3(0, -0.9, 0), drag = 1.5,
		col = CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.25 }, PZ(st, mirrorY(G_CRACK), 0.06))
	zoneList(st, "EyeSpark", { tex = M.TX.Glow, rate = 10, life = { 0.7, 1.0 }, size = NS({ { 0, 0.07 }, { 0.6, 0.05 }, { 1, 0 } }), speed = { 0.2, 0.5 }, spread = 35,
		drag = 0.8, acc = V3(0, 2.2, 0), col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), le = 1, br = 1.6, z = 0.3 },
		PZ(st, mirrorY(G_EYES), 0.04))
	softGlow(st, { "Glow", "WingU_Glow", "WingD_Glow" }, G_HOT, 0.55, V3(-0.15, 0, 0.5), G_LAVA, 4, 1.8, G_LAVA)
	softGlow(st, { "Eyes" }, G_HOT, 0.6, V3(0, 0.25, 0), G_LAVA, 2, 1.1)
end
-- G2 «Крошащийся камень»: камень горгульи остывает и крошится — с краёв раскалённых трещин (клинок, крылья) отваливаются
-- мелкие каменные крошки и падают, кувыркаясь; из трещин вылетают тлеющие хлопья; из глаз поднимается тёмно-красный дым.
VARS.G2 = function(st)
	zoneList(st, "Crumb", { tex = M.TX.GargoyleA, atlas = true, rate = 8, life = { 0.9, 1.2 }, size = NS({ { 0, 0.09 }, { 0.8, 0.08 }, { 1, 0 } }), speed = { 0.2, 0.45 },
		acc = V3(0, -3.5, 0), drag = 0.2, rs = { -260, 260 }, col = CS({ { 0, rgb(255, 210, 180) }, { 1, rgb(200, 160, 150) } }), tr = NS({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
		le = 0.1, z = 0.2 }, PZ(st, mirrorY(cat(G_CRACK, G_WING)), 0.08))
	zoneList(st, "Flake", { tex = M.TX.Glow, rate = 14, life = { 0.9, 1.3 }, size = NS({ { 0, 0.06 }, { 0.5, 0.05 }, { 1, 0 } }), speed = { 0.1, 0.3 }, drag = 1.2,
		acc = V3(0, 0.9, 0), col = CS({ { 0, G_HOT }, { 0.35, G_LAVA }, { 1, G_RED } }), tr = NS({ { 0, 0 }, { 0.3, 0.3 }, { 0.5, 0 }, { 0.75, 0.4 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.3 },
		PZ(st, mirrorY(cat(G_CRACK, G_WING)), 0.06))
	zoneList(st, "EyeSmoke", { tex = M.TX.SmokeSoft, fb4 = true, rate = 4, life = { 1.1, 1.4 }, size = NS({ { 0, 0.08 }, { 1, 0.3 } }), speed = { 0.1, 0.2 }, spread = 25,
		drag = 0.5, acc = V3(0, 0.9, 0), col = CS({ { 0, rgb(255, 120, 80) }, { 0.3, rgb(200, 30, 30) }, { 1, rgb(40, 5, 10) } }),
		tr = NS({ { 0, 1 }, { 0.15, 0.5 }, { 0.7, 0.7 }, { 1, 1 } }), rs = { -30, 30 }, le = 0.4, z = 0.1 }, PZ(st, mirrorY(G_EYES), 0.03))
	softGlow(st, { "Glow", "WingU_Glow", "WingD_Glow" }, G_HOT, 0.45, V3(-0.15, 0, 0.3), G_LAVA, 3.5, 2.6, G_LAVA)
	softGlow(st, { "Eyes" }, rgb(255, 200, 160), 0.5, V3(0, 0.25, 0), G_RED, 2, 1.6)
end

M.VARIANTS = VARS
local KN = { O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Gargoyle" }
M.KNIFE = KN
function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicOwnFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicOwnFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, holders = {}, restore = {}, ups = {}, pulses = {}, t = 0, ps = 0, bud = 0, nSpr = 0, nParts = 0,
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
function M.resetCount(st) st.ps = 0 end
function M.live(st, T) return st.ps / T end
function M.budget(st) return st.bud end -- средне живых частиц: Σ rate × жизнь (+ доли выбросов)
function M.destroy(st)
	for p, c in st.restore do pcall(function() p.Color = c end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_Own_v1 (vfx-own). Запуск в Edit:
--   _G.MODriver = require(workspace.VFX_Showcase.Mythic_Own_v1.PreviewDriver:Clone()); _G.MODriver.start(workspace.VFX_Showcase.Mythic_Own_v1)
-- Слоты с атрибутом MOVariant — MythicOwnFx; слоты-эталоны (RefMod/RefVar) — одобренные модули MythicBFx (V2) / MythicCFx (X2).
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show)
	D.stop()
	local mods = {}
	local function mod(name) if not mods[name] then mods[name] = require(show[name]:Clone()) end return mods[name] end
	for _, slot in show:GetChildren() do
		local var, M = slot:GetAttribute("MOVariant"), nil
		if var then M = mod("MythicOwnFx") elseif slot:GetAttribute("RefMod") and show:FindFirstChild(slot:GetAttribute("RefMod")) then
			M = mod(slot:GetAttribute("RefMod")); var = slot:GetAttribute("RefVar") end
		local knife = M and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M, var = var }) else warn("[MO] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			local ok, err = pcall(b.M.step, b.st, t, dt)
			if not ok and not b.err then b.err = true; warn("[MO] step " .. b.var .. ": " .. tostring(err)) end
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
end
return D
]=====]
-- vfx-own: скелет витрины Workspace.VFX_Showcase.Mythic_Own_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3).
-- Первые два слота — эталоны Daniil: Vampire V2 «Кровавый вихрь» (MythicBFx) и Toxic X2 «Кислотные капли» (MythicCFx);
-- их модули копируются со стендов MythicB_v1 / MythicC_v1. Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_Own_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_Own_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(170, 470, 40)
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
part("Backdrop", Vector3.new(100, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(76, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic Own v1 — эффект вырастает из детали ножа (деталь ожила)  ·  слева эталоны Vampire V2 и Toxic X2")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle,
	RV = KS.Hunter.Vampire, RX = KS.Dragon.Toxic }
local TITLES = {
	RV = "ЭТАЛОН · Vampire V2 «Кровавый вихрь»", RX = "ЭТАЛОН · Toxic X2 «Кислотные капли»",
	O1 = "Oni 1 · Горящая жила", O2 = "Oni 2 · Глаза Они",
	V1 = "Void 1 · Осколки кристалла", V2 = "Void 2 · Искрящие жилы",
	M1 = "Mummy 1 · Проклятый туман", M2 = "Mummy 2 · Дыхание проклятия",
	H1 = "Honey 1 · Сочащиеся соты", H2 = "Honey 2 · Пчёлы из сот",
	G1 = "Gargoyle 1 · Лава в трещинах", G2 = "Gargoyle 2 · Крошащийся камень",
}
local ORDER = { "RV", "RX", "O1", "O2", "V1", "V2", "M1", "M2", "H1", "H2", "G1", "G2" }
local REF = { RV = { "MythicBFx", "V2", "MythicB_v1" }, RX = { "MythicCFx", "X2", "MythicC_v1" } }
for _, r in REF do
	local src = SC:FindFirstChild(r[3]) and SC[r[3]]:FindFirstChild(r[1])
	if src and not show:FindFirstChild(r[1]) then src:Clone().Parent = show end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -38.5 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id
	if REF[id] then m:SetAttribute("RefMod", REF[id][1]); m:SetAttribute("RefVar", REF[id][2]) else m:SetAttribute("MOVariant", id) end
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
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicOwnFx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
