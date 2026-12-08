-- vfx-sig: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_Sig_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.
-- Эталоны V2/X2 берут модули со стендов MythicB_v1 / MythicC_v1 (если их нет — слоты эталонов без эффекта).
-- Запуск эффектов: _G.MSDriver = require(workspace.VFX_Showcase.Mythic_Sig_v1.PreviewDriver:Clone()); _G.MSDriver.start(workspace.VFX_Showcase.Mythic_Sig_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicSigFx v1 (vfx-sig, 26.11.2026): Mythic-эффекты «сигнатура» для Kunai Oni / Kunai Void / Tactical Mummy /
-- Hunter Honeyhunter / RoyalStiletto Gargoyle. Эталон Daniil 26.11: «как Vampire / Toxic / Sakura» — у ножа ОДНО крупное,
-- сразу понятное движение-сигнатура (стая воронкой, капли со следом, вихрь лепестков), всё время, без сценария,
-- детали ножа не двигаются (только мягкое свечение Neon). Дымки/пыли нет.
--   Oni  — O1 хоровод огней-кицунэ (сине-красные огни с огненным хвостом кружат вокруг клинка) / O2 клинок в огне Они.
--   Void — V1 звёздный сток (полосы света со всех сторон летят в ядро, вокруг ядра крутится кольцо) / V2 спиральные рукава.
--   Mummy — M1 бинты на ветру (ленты струятся вдоль ножа) / M2 спираль бинтов (ленты обвивают клинок); песок сыплется струями.
--   Honey — H1 рой восьмёрок (пчёлы со следом) + густые капли мёда / H2 гудящее облако пчёл + тягучие медовые нити-капли.
--   Gargoyle — G1 лавовые подтёки (капли лавы, искры вверх) / G2 каменный пояс (осколки кружат с огненным следом).
-- Без Attachment (нет зелёных гизмо): спрайты и хвосты висят на невидимых микро-частях («булавках»), ленты — цепочки частей.
-- API: st = build(body, "O1".."G2", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st); live(st, T) — замер частиц.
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
		local p = inst("Part", { Name = "MS_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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
	return inst("Part", { Name = "MS_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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
		local p = inst("Part", { Name = "MS_Drop" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = o.col, Size = V3(rr, rr, rr),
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
		segs[i] = inst("Part", { Name = "MS_Rib", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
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

---------------------------------------------------------------- KUNAI ONI — огни-кицунэ
local FOX_B = { head = rgb(190, 235, 255), tail = CS({ { 0, rgb(235, 250, 255) }, { 0.3, rgb(80, 190, 255) }, { 0.7, rgb(40, 70, 255) }, { 1, rgb(20, 10, 80) } }) }
local FOX_R = { head = rgb(255, 215, 180), tail = CS({ { 0, rgb(255, 245, 220) }, { 0.3, rgb(255, 120, 50) }, { 0.7, rgb(235, 25, 40) }, { 1, rgb(70, 5, 15) } }) }
local FIRE_TR = NS({ { 0, 0.05 }, { 0.55, 0.2 }, { 1, 1 } })
-- огонь-кицунэ: светящаяся голова (спрайт) + огненный хвост (FireAnime, остаётся в мире = язык пламени за огнём)
local function foxFire(st, pal, size, tailRate)
	local sp = sprite(st, M.TX.Glow, size, nil, pal.head)
	local tl = tail(st, sp.p, { tex = M.TX.FireAnime, fb4 = true, size = NS({ { 0, size * 1.25 }, { 0.35, size * 1.05 }, { 1, size * 0.15 } }), life = 0.42,
		rate = tailRate or 16, col = pal.tail, acc = V3(0, 1.4, 0), le = 0.85, br = 1.6, tr = FIRE_TR, rot = 15, keepLite = true })
	return sp, tl, ghost(st, 6, M.TX.Glow, size * 1.05, pal.tail, 0.04)
end
local function embersTip(st, pos, rate, c1, c2, c3)
	return point(st, "Ember", { tex = M.TX.Glow, rate = rate, life = { 0.6, 1.0 }, size = NS({ { 0, 0.16 }, { 0.5, 0.12 }, { 1, 0 } }), speed = { 1.2, 2.2 },
		spread = 40, drag = 1.6, acc = V3(0, 1.4, 0), col = CS({ { 0, c1 }, { 0.4, c2 }, { 1, c3 } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
		le = 1, br = 1.5, z = 0.3, dirCF = CFrame.Angles(math.pi / 2, 0, 0) }, pos, 0.12)
end
local ONI_TIP = V3(0, 0, 2.2)
-- O1 «Хоровод кицунэ-би»: 6 огней-кицунэ (по очереди синие и красные) кружат хороводом вокруг клинка на трёх высотах,
-- каждый тянет язык пламени; с острия всё время срываются угли; красная линия и глаз-маска мягко дышат светом.
VARS.O1 = function(st)
	local fires = {}
	for i = 1, (st.lite and 3 or 6) do
		local sp, tl, gh = foxFire(st, i % 2 == 1 and FOX_B or FOX_R, 0.34, 16)
		fires[i] = { sp = sp, tl = tl, gh = gh, ph = i * 1.9, dir = (i % 2 == 0) and -1 or 1, ring = (i - 1) % 3 }
	end
	ups(st, function(t, dt)
		for i, f in fires do
			local zc = -0.1 + 0.9 * f.ring
			local R = 0.95 - 0.17 * f.ring
			local th = f.dir * t * 2.3 + f.ph
			local z = zc + 0.35 * math.sin(2 * th + i) + 0.25 * math.sin(t * 0.8 + i * 1.3)
			local fl = 1 + 0.12 * math.sin(t * 17 + i * 3)
			local P = V3(R * math.cos(th), 0.7 * R * math.sin(th), z) * st.k
			setSpr(st, f.sp, P, fl, fl, 0)
			ghostStep(st, f.gh, t, P)
		end
	end)
	embersTip(st, ONI_TIP, 14, rgb(255, 245, 220), rgb(255, 120, 60), rgb(230, 30, 40))
	point(st, "EyeGlow", { tex = M.TX.Glow, rate = 4, life = { 0.4, 0.6 }, size = tw(0.55), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, rgb(255, 60, 70) } }),
		tr = NS({ { 0, 0.3 }, { 1, 0.7 } }), le = 1, z = 0.25, locked = true }, V3(0, 0, 0.51), 0.1)
	glow(st, { "Glow", "Gem" }, rgb(255, 210, 190), 0.6, V3(0, 0, 0.8), rgb(255, 70, 60), 7, 2.2)
end
-- O2 «Клинок в огне Они»: весь клинок горит крупными аниме-языками пламени (снаружи красное, по красной линии — синее),
-- языки рвутся вверх по миру; с острия сыплются угли; у острия кружат два огня-кицунэ с хвостами.
VARS.O2 = function(st)
	local Zk = Z.Oni
	zoneList(st, "FlameR", { tex = M.TX.FireAnime, fb4 = true, rate = 40, life = { 0.42, 0.55 }, size = NS({ { 0, 0.5 }, { 0.3, 0.68 }, { 1, 0.1 } }),
		speed = { 0.1, 0.3 }, acc = V3(0, 2.6, 0), rot = { -12, 12 }, rs = { 0, 0 }, col = FOX_R.tail, tr = FIRE_TR, le = 0.85, br = 1.6, z = 0.1,
		style = Enum.ParticleEmitterShapeStyle.Surface }, pick(st, Zk.body, zGE(0.5), 0.9))
	zoneList(st, "FlameB", { tex = M.TX.FireAnime, fb4 = true, rate = 18, life = { 0.38, 0.5 }, size = NS({ { 0, 0.36 }, { 0.3, 0.5 }, { 1, 0.08 } }),
		speed = { 0, 0.1 }, acc = V3(0, 2.2, 0), rot = { -12, 12 }, rs = { 0, 0 }, col = FOX_B.tail, tr = FIRE_TR, le = 0.9, br = 1.8, z = 0.25 },
		pick(st, Zk.glow, zGE(0.8), 0.8))
	local fires = {}
	for i = 1, (st.lite and 1 or 2) do
		local sp, tl, gh = foxFire(st, i == 1 and FOX_B or FOX_R, 0.3, 14)
		fires[i] = { sp = sp, tl = tl, gh = gh, ph = i * math.pi }
	end
	ups(st, function(t, dt)
		for i, f in fires do
			local th = t * 3.0 + f.ph
			local P = V3(0.75 * math.cos(th), 0.55 * math.sin(th), 1.5 + 0.45 * math.sin(th * 0.5 + i)) * st.k
			setSpr(st, f.sp, P, 1, 1, 0)
			ghostStep(st, f.gh, t, P)
		end
	end)
	embersTip(st, ONI_TIP, 12, rgb(255, 245, 220), rgb(255, 120, 60), rgb(230, 30, 40))
	glow(st, { "Glow", "Gem" }, rgb(255, 220, 200), 0.7, V3(0, 0, 1.3), rgb(255, 90, 50), 8, 1.6)
end

---------------------------------------------------------------- KUNAI VOID — поток звёзд в ядро
local CORE = V3(0, 0, 0.815)
local V_VIO, V_PINK, V_LAV, V_CY = rgb(165, 80, 255), rgb(255, 120, 235), rgb(230, 210, 255), rgb(140, 210, 255)
local DISC = CFrame.new(CORE) * CFrame.Angles(math.rad(-58), 0, math.rad(12)) -- плоскость кольца/диска: наклон к камере
local function ringP(R, th) return (DISC * CFrame.new(R * math.cos(th), 0, R * math.sin(th))).Position end
local function accretionRing(st, size, rate, col, spin)
	return zoneList(st, "Ring", { tex = M.TX.Ring, rate = rate, life = { 1.1, 1.4 }, size = NS({ { 0, size * 0.92 }, { 1, size * 1.04 } }), speed = { 0.01, 0.01 }, spread = 0,
		rot = { 0, 360 }, rs = { spin, spin }, col = col, tr = NS({ { 0, 1 }, { 0.25, 0.15 }, { 0.75, 0.2 }, { 1, 1 } }), le = 1, br = 1.6, z = 0.2, locked = true, nosc = true,
		orient = Enum.ParticleOrientation.VelocityPerpendicular },
		{ { cf = CFrame.new(CORE * st.k) * DISC.Rotation, size = V3(0.05, 0.05, 0.05), w = 1, z = CORE.Z } })
end
local function inflow(st, R, rate, c)
	return zoneList(st, "Inflow", { tex = M.TX.Glow, rate = rate, life = { 0.5, 0.58 }, size = NS({ { 0, 0.1 }, { 0.75, 0.2 }, { 1, 0.04 } }), speed = { 2.0, 2.4 },
		drag = -0.35, spread = 0, inward = true, style = Enum.ParticleEmitterShapeStyle.Surface, orient = Enum.ParticleOrientation.VelocityParallel,
		squash = NS({ { 0, 1.2 }, { 1, 2.4 } }), rot = { 0, 0 }, rs = { 0, 0 }, col = c, tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.9, 0 }, { 1, 1 } }), le = 1, br = 2, z = 0.15, locked = true, nosc = true },
		{ { cf = CFrame.new(CORE * st.k), size = V3(2 * R, 2 * R, 2 * R) * st.k, w = 1, z = CORE.Z } })
end
-- V1 «Звёздный сток»: со всех сторон к ядру всё время летят полосы света (разгоняются и вытягиваются у ядра),
-- вокруг ядра крутится светящееся кольцо-диск, по нему бегут 4 звезды со следом; ядро бьётся светом.
VARS.V1 = function(st)
	inflow(st, 2.4, 48, CS({ { 0, V_VIO }, { 0.6, V_PINK }, { 1, WHITE } }))
	accretionRing(st, 1.9, 2.6, CS({ { 0, V_LAV }, { 1, V_VIO } }), 140)
	accretionRing(st, 1.25, 2.2, CS({ { 0, WHITE }, { 1, V_PINK } }), -200)
	local stars = {}
	for i = 1, (st.lite and 2 or 4) do
		local sp = sprite(st, M.TX.Star4, 0.32, nil, i % 2 == 0 and V_PINK or V_CY)
		stars[i] = { sp = sp, tl = tail(st, sp.p, { size = NS({ { 0, 0.16 }, { 1, 0.02 } }), life = 0.22, rate = 22, col = CS({ { 0, WHITE }, { 1, V_VIO } }) }), gh = ghost(st, 5, M.TX.Glow, 0.26, CS({ { 0, WHITE }, { 1, V_VIO } }), 0.035), ph = i / 4 * TAU }
	end
	ups(st, function(t, dt)
		for i, s in stars do
			local P = ringP(0.85 + 0.12 * (i % 2), t * 3.2 + s.ph) * st.k
			setSpr(st, s.sp, P, 1, 1, 0, t * 200)
			ghostStep(st, s.gh, t, P)
		end
	end)
	point(st, "Core", { tex = M.TX.Glow, rate = 5, life = { 0.35, 0.5 }, size = tw(0.85), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, V_VIO } }),
		tr = NS({ { 0, 0.15 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, CORE, 0.05)
	glow(st, { "Core", "Glow" }, rgb(255, 235, 255), 0.7, CORE, V_VIO, 7, 1.4)
end
-- V2 «Спиральные рукава»: три рукава звёзд закручиваются галактикой и втягиваются в ядро (звёзды разгоняются и
-- светлеют к центру, за каждой — хвост), поверх — тонкий приток света со всех сторон, кольцо-горизонт у ядра.
VARS.V2 = function(st)
	local arms = {}
	local nA, nS = 3, (st.lite and 1 or 3)
	for a = 1, nA do
		for j = 1, nS do
			local sp = sprite(st, M.TX.Star4, 0.36, nil, j % 2 == 0 and V_CY or V_PINK)
			table.insert(arms, { sp = sp, a = a, j = j, tl = tail(st, sp.p, { size = NS({ { 0, 0.2 }, { 1, 0.02 } }), life = 0.32, rate = 14,
				col = CS({ { 0, WHITE }, { 0.5, V_PINK }, { 1, V_VIO } }) }), gh = ghost(st, 4, M.TX.Glow, 0.26, CS({ { 0, WHITE }, { 0.5, V_PINK }, { 1, V_VIO } }), 0.05) })
		end
	end
	ups(st, function(t, dt)
		for _, s in arms do
			local u = (t / 2.6 + s.j / nS + s.a * 0.11) % 1
			local r = 0.12 + 2.3 * (1 - u) ^ 1.3
			local th = s.a / nA * TAU - t * 0.5 + 4.2 * (1 - u) ^ 0.7
			local sc = 0.55 + 0.6 * u
			local tr = u < 0.12 and (1 - u / 0.12) or (u > 0.94 and (u - 0.94) / 0.06 or 0)
			local P = ringP(r, -th) * st.k
			setSpr(st, s.sp, P, sc, sc, tr, t * 160)
			if u < 0.04 then table.clear(s.gh.hist) end
			ghostStep(st, s.gh, t, P, 1 - tr)
		end
	end)
	inflow(st, 2.0, 14, CS({ { 0, V_CY }, { 1, WHITE } }))
	accretionRing(st, 1.0, 2.4, CS({ { 0, WHITE }, { 1, V_VIO } }), 260)
	point(st, "Core", { tex = M.TX.Glow, rate = 5, life = { 0.35, 0.5 }, size = tw(1.0), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, V_PINK } }),
		tr = NS({ { 0, 0.15 }, { 1, 0.6 } }), le = 1, z = 0.3, locked = true }, CORE, 0.05)
	glow(st, { "Core", "Glow" }, rgb(255, 235, 255), 0.7, CORE, V_PINK, 7, 1.8)
end

---------------------------------------------------------------- TACTICAL MUMMY — бинты и песок
local BAND = rgb(242, 214, 160)
local SAND_C = CS({ { 0, rgb(255, 240, 200) }, { 0.5, rgb(230, 190, 115) }, { 1, rgb(170, 125, 65) } })
local M_GRN = rgb(90, 255, 130)
-- струя песка: узкий конус вниз по миру из точки (свободный эмиттер, позиция задаётся извне или стоит на ноже)
local function sandStream(st, pos, rate, spread)
	return point(st, "Sand", { tex = M.TX.Glow, rate = rate, life = { 0.75, 0.95 }, size = NS({ { 0, 0.09 }, { 1, 0.07 } }), speed = { 0.15, 0.35 }, spread = spread or 12,
		acc = V3(0, -6.5, 0), drag = 0.3, col = SAND_C, tr = NS({ { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } }), le = 0.15, br = 1.3, z = 0.15, rot = { 0, 0 }, rs = { 0, 0 },
		dirCF = CFrame.Angles(math.pi, 0, 0) }, pos, 0.06)
end
local function curse(st)
	local Zk = Z.Mummy
	zoneList(st, "Curse", { tex = M.TX.Glow, rate = 6, life = { 0.4, 0.6 }, size = tw(0.32), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, M_GRN } }),
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }), le = 1, z = 0.3, locked = true }, cat(pick(st, Zk.eye, nil, 0.6), pick(st, Zk.gems)))
	glow(st, { "Glow", "Eyes_Glow", "Gem" }, rgb(220, 255, 210), 0.6, V3(0, 0, -0.3), M_GRN, 1.5, 2.4)
end
-- M1 «Бинты на ветру»: от рукояти три длинных бинта струятся вдоль клинка к острию и дальше, полощутся волной
-- как на сильном ветру; с концов бинтов и из-под гарды сыплются струйки песка.
VARS.M1 = function(st)
	local RIB = {
		{ root = V3(0.22, 0.02, -1.0), L = 3.3, side = 0.32, ph = 0, amp = 0.36 },
		{ root = V3(-0.16, -0.03, -0.55), L = 2.8, side = -0.3, ph = 2.1, amp = 0.3 },
		{ root = V3(0.05, 0.04, -1.45), L = 3.7, side = 0.05, ph = 4.0, amp = 0.42 },
	}
	local tipPins = {}
	for i, R in RIB do
		if st.lite and i == 3 then break end
		local function path(t, u)
			local s = u * R.L
			local a = 0.05 + R.amp * u ^ 1.2
			local x = R.side * u ^ 0.8 + a * math.sin(3.4 * s - 6.0 * t + R.ph)
			local y = 0.6 * a * math.cos(2.6 * s - 4.6 * t + R.ph)
			return R.root + V3(x, y + 0.18 * u, s)
		end
		local _, pts = ribbon(st, 18, 0.17, BAND, path, function(t, u) return 0.7 * u * math.sin(2.2 * u * R.L - 5 * t + R.ph) end)
		tipPins[i] = { pts = pts, s = point(st, "SandTip", { tex = M.TX.Glow, rate = 7, life = { 0.75, 0.95 }, size = NS({ { 0, 0.09 }, { 1, 0.07 } }), speed = { 0.05, 0.2 },
			acc = V3(0, -6.5, 0), col = SAND_C, tr = NS({ { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } }), le = 0.15, br = 1.3, z = 0.15, rs = { 0, 0 }, free = true }, V3(0, 0, 0), 0.08) }
	end
	ups(st, function()
		for _, tp in tipPins do tp.s.zones[1].p.CFrame = CFrame.new(tp.pts[#tp.pts]) end
	end)
	sandStream(st, V3(0.12, 0, -0.45), 16)
	sandStream(st, V3(-0.05, 0, 0.9), 10)
	curse(st)
end
-- M2 «Спираль бинтов»: два бинта обвивают клинок спиралью от рукояти до острия и медленно вьются (виток бежит по ножу),
-- свободные концы за острием полощутся; на концах горит зелёное проклятое пламя; из рукояти и с клинка сыплется песок.
VARS.M2 = function(st)
	local ends = {}
	for i = 1, (st.lite and 1 or 2) do
		local ph = (i - 1) * math.pi
		local function path(t, u)
			local z = -1.5 + 3.9 * u
			local free = math.max(0, (u - 0.8) / 0.2)
			local th = ph + u * 2.6 * TAU - t * 1.7
			local r = 0.34 + 0.05 * math.sin(u * 9 + t * 2) + 0.35 * free
			local fl = 0.3 * free * math.sin(9 * u - 7 * t + ph)
			return V3(r * math.cos(th) + fl, 0.75 * r * math.sin(th), z)
		end
		local _, pts = ribbon(st, 20, 0.15, BAND, path, function(t, u) return 0.5 * math.sin(u * 6 - 3 * t + ph) end)
		local sp = sprite(st, M.TX.Glow, 0.3, nil, rgb(200, 255, 210))
		ends[i] = { pts = pts, sp = sp, tl = tail(st, sp.p, { tex = M.TX.FireAnime, fb4 = true, size = NS({ { 0, 0.42 }, { 0.35, 0.36 }, { 1, 0.05 } }), life = 0.42, rate = 16,
			col = CS({ { 0, rgb(235, 255, 235) }, { 0.35, M_GRN }, { 0.8, rgb(20, 120, 60) }, { 1, rgb(10, 40, 20) } }), acc = V3(0, 1.4, 0), le = 0.85, br = 1.6, tr = FIRE_TR, rot = 15, keepLite = true }),
			gh = ghost(st, 5, M.TX.Glow, 0.3, CS({ { 0, rgb(220, 255, 225) }, { 0.5, M_GRN }, { 1, rgb(20, 120, 60) } }), 0.045) }
	end
	ups(st, function(t, dt)
		for _, e in ends do
			local w = e.pts[#e.pts]
			e.sp.p.CFrame = CFrame.new(w)
			e.sp.g.Enabled = true
			ghostStep(st, e.gh, t, st.body.CFrame:PointToObjectSpace(w))
		end
	end)
	sandStream(st, V3(0.0, 0, -1.75), 14, 10)
	sandStream(st, V3(0.1, 0, 0.3), 9)
	sandStream(st, V3(-0.05, 0, 1.2), 8)
	curse(st)
end

---------------------------------------------------------------- HUNTER HONEYHUNTER — пчёлы и мёд
local H_GOLD, H_HONEY, H_AMBER, H_CREAM = rgb(255, 215, 80), rgb(255, 170, 20), rgb(215, 105, 0), rgb(255, 245, 210)
local function bee(st, size)
	return sprite(st, M.TX.HoneyA, size, CELL(0))
end
local function honeyDrops(st, n, r, stretch, form, fall)
	local Zk = Z.Honey
	drops(st, { spots = cat(spots(Zk.combs), spots(Zk.glow, zGE(0.2), -0.12)), col = H_HONEY, colL = rgb(255, 235, 150), n = n, r = r, fall = fall or 0.9,
		form = form, stretch = stretch, gap = 0.35, tailCol = CS({ { 0, rgb(255, 225, 120) }, { 1, H_AMBER } }), tailLife = 0.3 })
end
-- H1 «Рой восьмёрок»: 6 пчёл носятся по крупным восьмёркам вокруг всего ножа (у каждой своя плоскость и темп, мелкая дрожь
-- полёта), за каждой — золотой след; с сот и клинка набухают и падают густые капли мёда с тягучим хвостом.
VARS.H1 = function(st)
	local bs = {}
	for i = 1, (st.lite and 3 or 6) do
		local sp = bee(st, 0.42)
		bs[i] = { sp = sp, tl = tail(st, sp.p, { size = NS({ { 0, 0.12 }, { 1, 0.02 } }), life = 0.3, rate = 16, col = CS({ { 0, H_CREAM }, { 1, H_GOLD } }) }),
			gh = ghost(st, 4, M.TX.Glow, 0.16, CS({ { 0, H_CREAM }, { 1, H_HONEY } }), 0.04),
			ph = i * 1.37, w = 1.5 + 0.18 * (i % 3), tilt = (i - 3.5) * 0.55, zc = (i % 2 == 0) and 0.9 or 0.0, seed = i * 3.1 }
	end
	ups(st, function(t, dt)
		for i, b in bs do
			local th = t * b.w + b.ph
			local s, c = math.sin(th), math.cos(th)
			local lat, dep = 0.62 * s * c * 2, 0.35 * c
			local jit = V3(math.noise(t * 6, b.seed), math.noise(b.seed, t * 6), math.noise(t * 6, 0, b.seed)) * 0.09
			local p = V3(lat * math.cos(b.tilt) - dep * math.sin(b.tilt), lat * math.sin(b.tilt) + dep * math.cos(b.tilt), b.zc + 1.15 * s) + jit
			setSpr(st, b.sp, p * st.k, 1, 0.82 + 0.18 * math.abs(math.sin(t * 40 + i)), 0, (c > 0 and -1 or 1) * 20)
			ghostStep(st, b.gh, t, p * st.k)
		end
	end)
	honeyDrops(st, 4, 0.13, 0.7, 0.75, 0.9)
	zoneList(st, "Hex", { tex = M.TX.Hex, rate = 5, life = { 0.6, 0.85 }, size = NS({ { 0, 0 }, { 0.15, 0.2 }, { 0.8, 0.18 }, { 1, 0 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, H_CREAM }, { 1, H_HONEY } }), tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.6, z = 0.22, locked = true }, pick(st, Z.Honey.combs, nil, 1.1))
	glow(st, { "Glow", "Gem", "Drop_Glow" }, rgb(255, 250, 210), 0.55, V3(0, 0, -0.2), H_HONEY, 6, 2.4)
end
-- H2 «Гудящий рой»: облако из 11 пчёл гудит хаотично вокруг ножа и медленно переползает от сот к острию и обратно
-- (каждая пчела мечется по шуму, 3 крупные со следом); с острия и сот тянутся густые медовые нити-капли и падают.
VARS.H2 = function(st)
	local bs = {}
	for i = 1, (st.lite and 5 or 11) do
		local big = i <= 3
		local sp = bee(st, big and 0.42 or 0.3)
		bs[i] = { sp = sp, seed = i * 5.7, big = big, tl = big and tail(st, sp.p, { size = NS({ { 0, 0.11 }, { 1, 0.02 } }), life = 0.3, rate = 16, col = CS({ { 0, H_CREAM }, { 1, H_GOLD } }) }) or nil,
			gh = big and ghost(st, 4, M.TX.Glow, 0.15, CS({ { 0, H_CREAM }, { 1, H_HONEY } }), 0.04) or nil }
	end
	ups(st, function(t, dt)
		local zc = 0.45 + 0.85 * math.sin(t * 0.45)
		for i, b in bs do
			local sp = b.big and 1.0 or 0.75
			local q = V3(math.noise(t * 0.9, b.seed, 1.3), math.noise(b.seed, t * 0.9, 2.1), math.noise(3.7, b.seed, t * 0.9)) * 2.2
			local th = t * (3 + i % 4) + b.seed
			local orbit = V3(math.cos(th), 0.7 * math.sin(th), 0.4 * math.sin(th * 1.3)) * (b.big and 0.55 or 0.32)
			local p = V3(q.X * 1.0, q.Y * 0.7, zc + q.Z * 1.2) * sp + orbit
			setSpr(st, b.sp, p * st.k, 1, 0.8 + 0.2 * math.abs(math.sin(t * 42 + i)), 0, math.sin(th) * 25)
			if b.gh then ghostStep(st, b.gh, t, p * st.k) end
		end
	end)
	honeyDrops(st, 5, 0.14, 1.6, 1.1, 1.0)
	zoneList(st, "Pollen", { tex = M.TX.Star4, rate = 7, life = { 0.35, 0.55 }, size = tw(0.26), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, H_GOLD } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.3, locked = true }, cat(pick(st, Z.Honey.combs), pick(st, Z.Honey.glow, zGE(0.1), 0.8)))
	glow(st, { "Glow", "Gem", "Drop_Glow" }, rgb(255, 250, 210), 0.55, V3(0, 0, -0.2), H_HONEY, 6, 2.0)
end

---------------------------------------------------------------- ROYALSTILETTO GARGOYLE — лава и камень
local G_LAVA, G_HOT, G_DEEP = rgb(255, 115, 25), rgb(255, 230, 160), rgb(150, 25, 10)
local G_CRACK = spots(Z.Gargoyle.glow, zGE(0.2))
local function sparksUp(st, rate)
	local Zk = Z.Gargoyle
	return zoneList(st, "Spark", { tex = M.TX.Glow, rate = rate, life = { 0.7, 1.1 }, size = NS({ { 0, 0.15 }, { 0.6, 0.1 }, { 1, 0 } }), speed = { 0.3, 0.7 }, spread = 180,
		drag = 0.8, acc = V3(0, 2.4, 0), col = CS({ { 0, G_HOT }, { 0.4, G_LAVA }, { 1, G_DEEP } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), le = 1, br = 1.6, z = 0.3,
		style = Enum.ParticleEmitterShapeStyle.Surface }, cat(pick(st, Zk.glow, nil, 0.9), pick(st, Zk.eye)))
end
local function lavaGlow(st, P) glow(st, { "Glow", "Eyes", "WingU_Glow", "WingD_Glow" }, G_HOT, 0.75, V3(-0.15, 0, 0.3), G_LAVA, 7, P) end
-- осколки камня по орбите: R, наклон, число
local function stoneBelt(st, n, R0, size, trails, center)
	local ss = {}
	for i = 1, n do
		local cell = (i % 3 == 0) and 3 or (i % 2)
		local sz = size * (0.8 + 0.4 * ((i * 37) % 5) / 4)
		local halo = sprite(st, M.TX.Glow, sz * 1.6, nil, G_LAVA)
		local sp = sprite(st, M.TX.GargoyleA, sz, CELL(cell), cell == 3 and WHITE or rgb(255, 196, 160))
		ss[i] = { sp = sp, halo = halo, ph = i / n * TAU + (i % 2) * 0.3, R = R0 * (0.85 + 0.3 * ((i * 53) % 7) / 6), w = 1.1 + 0.15 * (i % 3), spin = (i % 2 == 0 and 1 or -1) * (70 + 15 * i),
			tl = trails and tail(st, sp.p, { size = NS({ { 0, size * 0.4 }, { 1, 0.02 } }), life = 0.3, rate = 14, col = CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }) }) or nil,
			gh = trails and ghost(st, 4, M.TX.Glow, size * 0.55, CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }), 0.05) or nil }
	end
	local belt = CFrame.new(center) * CFrame.Angles(math.rad(-62), 0, math.rad(-8))
	ups(st, function(t, dt)
		for i, s in ss do
			local th = t * s.w + s.ph
			local p = (belt * CFrame.new(s.R * math.cos(th), 0.12 * math.sin(th * 2 + i), s.R * math.sin(th))).Position
			setSpr(st, s.halo, p * st.k - V3(0, 0.06, 0) * st.k, 1, 1, 0.3 + 0.2 * math.sin(t * 5 + i))
			setSpr(st, s.sp, p * st.k, 1, 1, 0, t * s.spin)
			if s.gh then ghostStep(st, s.gh, t, p * st.k) end
		end
	end)
end
-- G1 «Лавовые подтёки»: из трещины на клинке и жил крыльев всё время набухают и падают капли лавы с огненным хвостом,
-- по трещине стекает раскалённая струйка, вверх летят искры, трещины дышат жаром; вокруг лениво кружат 4 камешка.
VARS.G1 = function(st)
	local Zk = Z.Gargoyle
	drops(st, { spots = cat(G_CRACK, spots(Zk.glow, function(r) return math.abs(r[1]) > 0.3 end)), col = G_LAVA, colL = G_HOT, n = 6, r = 0.16, fall = 1.3,
		form = 0.6, stretch = 0.8, gap = 0.3, tailCol = CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }), tailLife = 0.3, splashN = 6 })
	zoneList(st, "Trickle", { tex = M.TX.Glow, rate = 8, life = { 0.7, 0.9 }, size = NS({ { 0, 0.24 }, { 1, 0.08 } }), speed = { 0, 0.05 }, acc = V3(0, -1.0, 0), drag = 1.5,
		col = CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), le = 1, br = 1.5, z = 0.25 }, pick(st, Zk.glow, zGE(0.2), 0.9))
	sparksUp(st, 20)
	stoneBelt(st, st.lite and 2 or 4, 1.05, 0.34, false, V3(-0.1, 0, 0.4))
	lavaGlow(st, 1.8)
end
-- G2 «Каменный пояс»: вокруг клинка поясом кружат 8 раскалённых каменных осколков (кувыркаются, за каждым огненный хвост),
-- из трещины падают редкие капли лавы, вверх летят искры, трещины дышат жаром.
VARS.G2 = function(st)
	stoneBelt(st, st.lite and 4 or 8, 1.15, 0.44, true, V3(-0.1, 0, 0.35))
	drops(st, { spots = G_CRACK, col = G_LAVA, colL = G_HOT, n = 2, r = 0.11, fall = 0.9, form = 0.7, stretch = 0.7, gap = 0.8,
		tailCol = CS({ { 0, G_HOT }, { 0.5, G_LAVA }, { 1, G_DEEP } }), tailLife = 0.28 })
	sparksUp(st, 12)
	lavaGlow(st, 1.5)
end

M.VARIANTS = VARS
local KN = { O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Gargoyle" }
M.KNIFE = KN
function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicSigFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicSigFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, holders = {}, restore = {}, ups = {}, t = 0, ps = 0, bud = 0, nSpr = 0, nParts = 0,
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
	for _, fn in st.ups do fn(t, dt) end
	if dt <= 0 then return end
	for _, s in st.srcs do
		if s.manual and s.rate > 0 then
			s.acc += s.rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				for _ = 1, n do
					local x = rng:NextNumber() * s.tot
					for _, z in s.zones do
						x -= z.w
						if x <= 0 then z.e:Emit(1); break end
					end
				end
				count(st, n, s.avg)
			end
		end
	end
end
-- замер: средне живых частиц за окно (частице-секунды / время)
function M.resetCount(st) st.ps = 0 end
function M.live(st, T) return st.ps / T end
function M.budget(st) return st.bud end -- средне живых частиц: Σ rate × жизнь (хвосты капель — с долей времени падения)
function M.destroy(st)
	for p, c in st.restore do pcall(function() p.Color = c end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_Sig_v1 (vfx-sig). Запуск в Edit:
--   _G.MSDriver = require(workspace.VFX_Showcase.Mythic_Sig_v1.PreviewDriver:Clone()); _G.MSDriver.start(workspace.VFX_Showcase.Mythic_Sig_v1)
-- Слоты с атрибутом MSVariant — MythicSigFx; слоты-эталоны (RefMod/RefVar) — одобренные модули MythicBFx (V2) / MythicCFx (X2).
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show)
	D.stop()
	local mods = {}
	local function mod(name) if not mods[name] then mods[name] = require(show[name]:Clone()) end return mods[name] end
	for _, slot in show:GetChildren() do
		local var, M = slot:GetAttribute("MSVariant"), nil
		if var then M = mod("MythicSigFx") elseif slot:GetAttribute("RefMod") and show:FindFirstChild(slot:GetAttribute("RefMod")) then
			M = mod(slot:GetAttribute("RefMod")); var = slot:GetAttribute("RefVar") end
		local knife = M and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M, var = var }) else warn("[MS] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			local ok, err = pcall(b.M.step, b.st, t, dt)
			if not ok and not b.err then b.err = true; warn("[MS] step " .. b.var .. ": " .. tostring(err)) end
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
-- vfx-sig: скелет витрины Workspace.VFX_Showcase.Mythic_Sig_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3).
-- Первые два слота — эталоны Daniil: Vampire V2 «Кровавый вихрь» (MythicBFx) и Toxic X2 «Кислотные капли» (MythicCFx);
-- их модули копируются со стендов MythicB_v1 / MythicC_v1. Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_Sig_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_Sig_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(170, 470, -20)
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
part("Backdrop", Vector3.new(90, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(76, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic Sig v1 — одно крупное движение-сигнатура на нож  ·  слева эталоны Vampire V2 и Toxic X2")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle,
	RV = KS.Hunter.Vampire, RX = KS.Dragon.Toxic }
local TITLES = {
	RV = "ЭТАЛОН · Vampire V2 «Кровавый вихрь»", RX = "ЭТАЛОН · Toxic X2 «Кислотные капли»",
	O1 = "Oni 1 · Хоровод кицунэ-би", O2 = "Oni 2 · Клинок в огне Они",
	V1 = "Void 1 · Звёздный сток", V2 = "Void 2 · Спиральные рукава",
	M1 = "Mummy 1 · Бинты на ветру", M2 = "Mummy 2 · Спираль бинтов",
	H1 = "Honey 1 · Рой восьмёрок", H2 = "Honey 2 · Гудящий рой",
	G1 = "Gargoyle 1 · Лавовые подтёки", G2 = "Gargoyle 2 · Каменный пояс",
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
	if REF[id] then m:SetAttribute("RefMod", REF[id][1]); m:SetAttribute("RefVar", REF[id][2]) else m:SetAttribute("MSVariant", id) end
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
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicSigFx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
