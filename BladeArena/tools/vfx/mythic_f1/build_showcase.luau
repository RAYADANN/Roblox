-- vfx-f1: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_F1_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.
-- Запуск эффектов: _G.MFDriver = require(workspace.VFX_Showcase.Mythic_F1_v1.PreviewDriver:Clone()); _G.MFDriver.start(workspace.VFX_Showcase.Mythic_F1_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicF1Fx v1 (vfx-f1, 26.11.2026): Mythic-эффекты Kunai Oni / Kunai Void / Tactical Mummy / Hunter Honeyhunter / RoyalStiletto Gargoyle
-- В СИСТЕМЕ одобренных Frost Demon F1 / Boo B2 (рецепт Sugar Rush 4n): весь нож окутан — пыль-кластеры, дымные завитки,
-- звёзды/шары-блики на деталях, мерцание на месте (LockedToPart), фоновая дымка; ручной Emit по зонам, снятым с меша
-- (measure_zones.luau: EditableMesh → k-means). Индивидуальность ножа = комбинация одобренных блоков: B2 объекты-частицы,
-- X2 Neon-капли с Trail, T1 пульс Neon, S2 вихрь со следом, V2 стая воронкой, A2 светлячки со следами. Движок = MythicCFx.
-- Слот F1 — эталон (код FrostBooFx.F1 без изменений). В игре НЕ включён.
-- API: st = build(body, "F1"|"OA"|"OB"|"VA"|"VB"|"MA"|"MB"|"HA"|"HB"|"GA"|"GB", { lite = bool }); step(st, t, dt); destroy(st); budget(st).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_* (Sugar Rush r2)
	Glow = id(1075864321), SmokeSoft = id(14006773822), FireAnime = id(16676544947), Snowflake = id(1190797289), Crystal = id(80860087099484),
	OniSeal = id(101942282819419), VoidShard = id(129243682873694), StarG = id(105247013799788), MummyGlyph = id(77336865164182),
	HoneyA = id(131396164476269), Hex = id(70994472356227), GargoyleA = id(133121827224192), StoneBat = id(73835037132130), -- уже загруженные (vfx_mythic_b_v1 / mythic_c)
}
M.LITE = 0.35
M.DENS = 1.4
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local function GROW(s) return NS({ { 0, 0 }, { 0.7, s }, { 0.85, s * 1.15 }, { 1, 0 } }) end -- пузырь растёт и лопается
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local SOFT = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.25 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()


-- ЗОНЫ (body-space, studs при Body.Size.Z = REFZ): {x,y,z, sx,sy,sz}. +Z = к острию.
local Z = {
	FrostDemon = { REFZ = 3.9458,
		body = { { 0.008, 0, -1.633, 0.25, 0.204, 0.418 }, { -0.016, 0.008, -1.271, 0.271, 0.316, 0.327 }, { -0.004, 0.003, -0.942, 0.271, 0.323, 0.285 },
			{ 0.003, -0.005, -0.676, 0.256, 0.333, 0.259 }, { -0.006, 0.007, -0.389, 0.272, 0.345, 0.266 }, { 0.443, 0.002, -0.13, 0.273, 0.263, 0.353 },
			{ -0.216, 0.002, -0.124, 0.372, 0.358, 0.335 }, { 0.153, -0.001, -0.121, 0.289, 0.38, 0.307 }, { 0.012, 0, 0.158, 0.32, 0.32, 0.294 },
			{ -0.58, 0.008, 0.192, 0.258, 0.236, 0.545 }, { 0.603, 0.01, 0.271, 0.227, 0.213, 0.374 }, { 0.027, 0.003, 0.551, 0.307, 0.208, 0.407 },
			{ -0.008, 0.005, 1.036, 0.282, 0.2, 0.5 }, { 0, -0.002, 1.516, 0.21, 0.192, 0.608 } },
		glow = { { -0.024, 0.002, -1.695, 0.231, 0.227, 0.319 }, { 0.003, 0.007, -0.811, 0.261, 0.333, 0.06 }, { -0.011, -0.007, -0.422, 0.215, 0.249, 0.06 },
			{ 0.556, -0.003, 0.179, 0.062, 0.313, 0.206 }, { -0.008, 0.003, 0.213, 0.257, 0.197, 0.214 }, { -0.588, -0.001, 0.241, 0.204, 0.317, 0.392 },
			{ 0.655, 0.028, 0.371, 0.153, 0.305, 0.156 }, { -0.003, 0.001, 0.423, 0.294, 0.2, 0.202 }, { 0.022, -0.004, 0.625, 0.268, 0.198, 0.2 },
			{ -0.018, 0.003, 0.834, 0.227, 0.202, 0.193 }, { -0.025, -0.001, 1.016, 0.239, 0.201, 0.178 }, { 0.009, -0.003, 1.2, 0.234, 0.199, 0.183 },
			{ -0.004, -0.002, 1.402, 0.183, 0.198, 0.203 }, { -0.004, 0.008, 1.629, 0.104, 0.196, 0.297 } },
		shards = { { 0.303, -0.002, 0.705, 0.089, 0.171, 0.214 }, { -0.28, 0, 0.707, 0.06, 0.172, 0.106 }, { -0.242, 0.001, 0.814, 0.06, 0.171, 0.123 } },
		eye = { { 0, 0.003, -0.113, 0.26, 0.42, 0.19 } },
	},
}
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
local KN = { F = "FrostDemon", O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Gargoyle" }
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
local function tex(t) return M.RES and M.RES[t] or t end
local function zoneList(st, name, o, zl)
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS * (st.dm or 1)) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn, peak = o.peak or 1,
		onEmit = o.onEmit, accBody = o.accBody, accWorld = o.acc or Vector3.zero, name = name }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MF_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf * (o.dirCF or CFrame.identity) }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = tex(o.tex), Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = o.size,
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = o.fb4 == "loop" and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
			if o.fb4 == "loop" then e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true end
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf * (o.dirCF or CFrame.identity), w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
-- оболочка: клон меша ножа с ForceField, pad — прибавка к размеру (studs)
local function shell(st, part, col, mask, tr, pad, mul)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MF_Shell_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = mask and tex(mask) or ""; p.Transparency = tr; p.Archivable = false
	p.Size = part.Size * (mul or 1) + V3(pad, pad, pad)
	local h = { p = p, rel = st.body.CFrame:ToObjectSpace(part.CFrame), base = tr }
	p.CFrame = st.body.CFrame * h.rel
	p.Parent = st.f
	table.insert(st.shells, h)
	return h
end
-- общие слои рецепта 4n
local function dust(st, k, zl, c1, c2, c3, ay)
	return zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = 0.7, z = 0.1 }, zl)
end
local function wisp(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Wisp", { tex = M.TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.5, c2 }, { 1, c3 } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, ay, 0), rs = { -25, 25 }, le = le or 0.45, z = -0.15 }, zl)
end
local function glints(st, k, zl, c, tx, size, wfn, peak)
	return zoneList(st, "Glint", { tex = tx or M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = (tx and tx ~= M.TX.Star4) and { -20, 20 } or { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn, peak = peak }, zl)
end
local function orbs(st, k, zl, c, size, life, wfn, peak)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25, wfn = wfn, peak = peak }, zl)
end
local function haze(st, k, zl, c1, c2)
	return zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false, nodens = true }, zl)
end
-- бегунок по z (от z0 к z1), ширина w; пиковый множитель 3 (бюджет считается по peak/среднему)
local function runW(z0, z1, w, period, pause, phase)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = ((st.t + (phase or 0) * T) % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		return math.exp(-((zone.z - zr) / (w * st.k)) ^ 2) * 3
	end
end
-- сердцебиение «тук-тук … пауза»: два удара за period
local function beat(t, period)
	local u = t % period
	return math.exp(-((u - 0.0) / 0.07) ^ 2) + 0.75 * math.exp(-((u - 0.24) / 0.07) ^ 2) + math.exp(-((u - period) / 0.07) ^ 2)
end
local function beatW(period, base) return function(st) return (base or 0.1) + 3 * beat(st.t, period) end end
-- «треск Гейгера»: случайные пачки
local function geigerW() return function(st) local n = math.noise(st.t * 2.3, st.seed) return n > 0.15 and 3 or 0.25 end end

---------------------------------------------------------------- инструменты фирменных механик
local function lerpC(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
local function nb(st, n) return st.lite and math.max(1, math.floor(n * 0.4 + 0.5)) or n end
-- мгновенный выброс n частиц из источника s (зона j или случайная по весу)
local function burst(st, s, n, j)
	for _ = 1, nb(st, n) do
		local z
		if j then z = s.zones[j] else
			local x = rng:NextNumber() * s.tot
			for _, zz in s.zones do x -= zz.w; if x <= 0 then z = zz; break end end
			z = z or s.zones[1]
		end
		if z then z.e:Emit(1); s.cnt = (s.cnt or 0) + 1 end
	end
end
local function later(st, dt, fn) table.insert(st.events, { t = st.t + dt, fn = fn }) end
-- Neon-части ножа: запоминаем исходный цвет, анимируем, при destroy возвращаем
local function neon(st, names)
	local l = {}
	for _, n in names do
		local p = st.body:FindFirstChild(n)
		if p then st.restore[p] = st.restore[p] or { Color = p.Color, CFrame = st.body.CFrame:ToObjectSpace(p.CFrame) }; table.insert(l, { p = p, c0 = st.restore[p].Color }) end
	end
	return l
end
local function setNeon(l, col, k) for _, n in l do n.p.Color = lerpC(n.c0, col, k) end end
-- держатель (невидимая часть, едет с ножом) для света, Beam и Trail
local function holder(st, name, cfLocal)
	local p = inst("Part", { Name = "MF_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame * (cfLocal or CFrame.identity) }, st.f)
	table.insert(st.holders, { p = p, cf = cfLocal or CFrame.identity })
	return p
end
local function light(st, pos, col, range)
	local h = holder(st, "Light", CFrame.new(pos * st.k))
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, h)
end
-- точечный эмиттер (зона-точка) в body-координатах
local function point(st, name, o, pos, r)
	r = r or 0.03
	return zoneList(st, name, o, { { cf = CFrame.new(pos * st.k), size = V3(r, r, r) * st.k, w = 1, z = pos.Z * st.k } })
end
local function phaseCross(prev, cur, mark) return (prev < mark and cur >= mark) end

local VARS = {}
---------------------------------------------------------------- БЛОКИ ОДОБРЕННЫХ ТЕХНИК (код из mythic_b / mythic_c, обобщён)
local TAU = math.pi * 2
local function sm01(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function ups(st, fn) table.insert(st.ups, fn) end
local CELL0 = { Vector2.new(0, 0), Vector2.new(256, 256) }
-- микро-«булавка» вместо Attachment (без зелёных гизмо в Edit): невидимая часть, step держит её в body-space
local function pin(st, name)
	local p = inst("Part", { Name = "MF_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame }, st.f)
	return p
end
-- след без Trail/Attachment: частицы-«хвост», выпускаются вручную за движущейся точкой (одобренный вид следа A2/S2/X2)
local function streak(st, p, col, size, life, le)
	if st.lite then return nil end
	return { e = inst("ParticleEmitter", { Name = "Streak", Texture = M.TX.Glow, Rate = 0, Lifetime = NumberRange.new(life, life), Size = NS({ { 0, size }, { 1, size * 0.15 } }),
		Transparency = NS({ { 0, 0.15 }, { 1, 1 } }), Color = col, Speed = NumberRange.new(0, 0), LightEmission = le or 1, LightInfluence = 0, ZOffset = 0.1,
		LockedToPart = false, Rotation = NumberRange.new(0, 0), RotSpeed = NumberRange.new(0, 0) }, p), acc = 0 }
end
local function pump(s, dt, rate) if not s then return end s.acc += dt * rate; local n = math.floor(s.acc); if n > 0 then s.acc -= n; s.e:Emit(n) end end
-- A2/V2: спрайт (BillboardGui на булавке), размер в studs при k = 1
local function sprite(st, img, size, rect, col)
	local p = pin(st, "Spr")
	local g = Instance.new("BillboardGui"); g.Size = UDim2.fromScale(size * st.k, size * st.k); g.LightInfluence = 0; g.MaxDistance = st.lite and 60 or 250
	g.ResetOnSpawn = false; g.Archivable = false; g.Adornee = p
	local l = Instance.new("ImageLabel"); l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(1, 1); l.AnchorPoint = Vector2.new(0.5, 0.5); l.Position = UDim2.fromScale(0.5, 0.5)
	l.Image = img; l.ImageColor3 = col or WHITE
	if rect then l.ImageRectOffset = rect[1]; l.ImageRectSize = rect[2] end
	l.Parent = g; g.Parent = p
	return { p = p, g = g, l = l, s = size * st.k, st = st }
end
local function setSpr(sp, pos, sx, sy, tr, rot)
	sp.p.CFrame = sp.st.body.CFrame * CFrame.new(pos)
	sp.g.Size = UDim2.fromScale(sp.s * sx, sp.s * (sy or sx))
	sp.l.ImageTransparency = tr or 0
	if rot then sp.l.Rotation = rot end
	sp.g.Enabled = (tr or 0) < 0.99
end
local function trail(st, sp, col, life, width, le) sp.tr = streak(st, sp.p, col, width * 2.2, life, le) end
-- A2 «светлячки со следами кружат вокруг ножа»: center (body), rad (studs), col1/col2 — два цвета огоньков
local function fireflies(st, n, center, rad, size, col1, col2, trailCol, speed)
	local ff = {}
	for i = 1, (st.lite and math.ceil(n / 2) or n) do
		local sp = sprite(st, M.TX.Glow, size, nil, i % 2 == 0 and col1 or col2)
		if trailCol then trail(st, sp, trailCol, 0.4, size * 0.2, 1) end
		ff[i] = { sp = sp, seed = i * 7.3 }
	end
	ups(st, function(t, dt)
		for i, f in ff do
			local th = t * (speed or 0.6) + i / #ff * TAU
			local p = V3(center.X + rad.X * math.cos(th), center.Y + rad.Y * math.sin(th), center.Z + rad.Z * math.sin(t * 0.35 + i * 1.7))
			local fl = 0.5 + 0.5 * math.sin(t * (3 + i % 3) + f.seed)
			setSpr(f.sp, p * st.k, 0.6 + 0.6 * fl, nil, 0.55 - 0.5 * fl)
			pump(f.sp.tr, dt, 40)
		end
	end)
end
-- V2 «стая объектов вьётся воронкой со следами»: pathFn(t, ph, i) → позиция (body, k = 1)
local function flock(st, n, img, rect, size, pathFn, trailCol, flapHz)
	local fl = {}
	for i = 1, (st.lite and math.ceil(n / 2) or n) do
		local sp = sprite(st, img, size * (0.85 + 0.3 * ((i * 37) % 5) / 4), rect)
		if trailCol then trail(st, sp, trailCol, 0.35, size * 0.2, 0.6) end
		fl[i] = { sp = sp, ph = i / n * TAU, f = rng:NextNumber() * TAU }
	end
	ups(st, function(t, dt)
		for i, b in fl do
			local flap = flapHz and (0.45 + 0.55 * math.abs(math.sin(t * flapHz + b.f))) or (1 + 0.08 * math.sin(t * 45 + i))
			setSpr(b.sp, pathFn(t, b.ph, i) * st.k, 1, flap, 0, math.sin(t * 3 + b.f) * 12)
			pump(b.sp.tr, dt, 35)
		end
	end)
end
-- T1 «мягкий пульс свечения Neon-частей» (+ PointLight): fn(t) → 0..1
local function pulse(st, names, hot, amt, lpos, lcol, range, fn)
	local nl = neon(st, names)
	local L = not st.lite and light(st, lpos, lcol, range) or nil
	ups(st, function(t)
		local b = math.clamp(fn(t), 0, 1)
		setNeon(nl, hot, b * amt)
		if L then L.Brightness = 0.3 + 2.6 * b end
	end)
end
local function breath(P) return function(t) return 0.5 - 0.5 * math.cos(t * TAU / P) end end
local function heart(P) return function(t) return math.min(1, beat(t, P)) end end
-- X2 «Neon-капли набухают на кромке, падают с гравитацией и тягучим Trail»: spots — точки body-space (k = 1)
local function drops(st, spots, col, colL, n, r, fall)
	local splash = zoneList(st, "Splash", { tex = M.TX.Glow, life = { 0.3, 0.4 }, size = NS({ { 0, r * 1.3 }, { 1, r * 0.4 } }), speed = { 0.7, 1.1 }, acc = V3(0, -5, 0),
		col = CS({ { 0, colL }, { 1, col } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.8, z = 0.3, locked = false, spread = 60 },
		{ { cf = CFrame.identity, size = V3(0.05, 0.05, 0.05), w = 1, z = 0 } })
	splash.free = true
	local ds = {}
	for i = 1, st.lite and 1 or n do
		local rr = r * st.k
		local p = inst("Part", { Name = "MF_Drop" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = col, Size = V3(rr, rr, rr),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f)
		local tr = streak(st, p, CS({ { 0, colL }, { 1, col } }), rr * 0.9, 0.22, 0.8)
		table.insert(ds, { p = p, tr = tr, r = rr, ph = "wait", tt = i * 0.45 })
	end
	local G = 9 * st.k / 3.9
	ups(st, function(t, dt)
		local cf = st.body.CFrame
		for _, d in ds do
			if d.ph == "wait" and t >= d.tt then
				d.ph = "form"; d.tt = t; d.spot = spots[math.random(#spots)] * st.k; d.p.Transparency = 0.05
			end
			if d.ph == "form" then
				local k = math.clamp((t - d.tt) / 0.7, 0, 1)
				local w = cf:PointToWorldSpace(d.spot)
				d.p.Size = V3(d.r, d.r * (1 + 0.6 * k), d.r) * (0.2 + 0.8 * k)
				d.p.CFrame = CFrame.new(w - V3(0, d.p.Size.Y * 0.5 * k, 0))
				if k >= 1 then d.ph = "fall"; d.y = 0; d.v = 0; d.w0 = d.p.Position; d.p.Size = V3(d.r, d.r * 1.3, d.r) end
			elseif d.ph == "fall" then
				d.v += G * dt; d.y += d.v * dt
				d.p.CFrame = CFrame.new(d.w0 - V3(0, d.y, 0))
				pump(d.tr, dt, 70)
				if d.y > fall * st.k then
					splash.zones[1].p.CFrame = d.p.CFrame; burst(st, splash, 5, 1)
					d.ph = "wait"; d.tt = t + 0.2 + math.random() * 0.6; d.p.Transparency = 1
				end
			end
		end
	end)
end
-- S2 «вихрь: порывы со следом идут спиралью вокруг клинка и сыплют частицы»: от z0 к z1, радиус R0 → R1, центр c (x,y)
local function vortex(st, n, z0s, z1, R0, R1, turns, per, trCol, width, shedOpts, shedRate, c)
	local k = st.k
	c = c or Vector2.zero
	local shed = zoneList(st, "Shed", shedOpts, { { cf = CFrame.identity, size = V3(0.05, 0.05, 0.05), w = 1, z = 0 } })
	shed.free = true
	local os = {}
	for i = 1, st.lite and 1 or n do
		local p = pin(st, "Gust")
		local tr = streak(st, p, trCol, width * 1.6, 0.5, 0.5) or { e = inst("ParticleEmitter", { Texture = M.TX.Glow, Rate = 0, Lifetime = NumberRange.new(0.3), Color = trCol,
			Size = NumberSequence.new(width), LightEmission = 0.5, LockedToPart = false, Speed = NumberRange.new(0) }, p), acc = 0 }
		table.insert(os, { p = p, tr = tr, ph = (i - 1) / n, last = 0, acc = 0, z0 = z0s[(i - 1) % #z0s + 1], dir = i % 2 == 0 and -1 or 1 })
	end
	ups(st, function(t, dt)
		for _, o in os do
			local u = ((t / per) + o.ph) % 1
			o.last = u
			local z = (o.z0 + (z1 - o.z0) * u) * k
			local R = (R0 + (R1 - R0) * u) * k
			local ang = o.dir * (u * TAU * turns + o.ph * TAU)
			local pos = V3(c.X * k + math.cos(ang) * R, c.Y * k + math.sin(ang) * R * 0.6, z)
			o.p.CFrame = st.body.CFrame * CFrame.new(pos)
			pump(o.tr, dt, 70)
			o.acc += dt * (st.lite and shedRate * 0.5 or shedRate)
			if o.acc >= 1 then o.acc -= 1
				shed.zones[1].p.CFrame = st.body.CFrame * CFrame.new(pos); burst(st, shed, 1, 1)
			end
		end
	end)
end
-- B2: тематические объекты-частицы мягко разлетаются с ножа (атлас 2×2)
local function objects(st, tx, k, zl, size, opt)
	opt = opt or {}
	return zoneList(st, "Obj", { tex = tx, atlas = opt.single == nil, rate = 3.6 * k, life = opt.life or { 1.4, 1.8 }, size = POP(size), speed = opt.speed or { 0.3, 0.45 },
		drag = opt.drag or 1.2, acc = opt.acc or V3(0, 0.05, 0), rot = { -20, 20 }, rs = opt.rs or { -60, 60 }, le = opt.le or 0.05, br = opt.br,
		col = opt.col, tr = opt.tr, z = -0.1, locked = false, style = SURF }, zl)
end
local function embers(st, k, zl, c1, c2, up)
	return zoneList(st, "Embers", { tex = M.TX.Glow, rate = 5 * k, life = { 0.6, 0.9 }, size = tw(0.08), speed = { 0.08, 0.16 }, acc = V3(0, up or 0.3, 0), drag = 0.5,
		col = CS({ { 0, c1 }, { 1, c2 } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, zl)
end
local function flames(st, k, zl, c1, c2, size)
	return zoneList(st, "Flame", { tex = M.TX.FireAnime, fb4 = true, rate = 4 * k, life = { 0.45, 0.6 }, size = NS({ { 0, size * 0.75 }, { 0.3, size }, { 1, 0 } }),
		speed = { 0, 0.03 }, acc = V3(0, 0.45, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = CS({ { 0, c1 }, { 1, c2 } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), le = 0.9, br = 1.4, z = 0.15, style = SURF }, zl)
end
local function twinkle(st, k, zl, tx, c, size, le) -- мерцание на месте (как Flake у F1)
	return zoneList(st, "Twinkle", { tex = tx, rate = 8 * k, life = { 0.35, 0.55 }, size = tw(size), speed = { 0, 0 }, rs = { -40, 40 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.15 } }), le = le or 1, br = 1.4, z = 0.32 }, zl)
end
local function spots(st, list, cond, dx)
	local t = {}
	for _, r in list do if not cond or cond(r) then table.insert(t, V3(r[1] + (dx or 0), r[2], r[3])) end end
	return t
end

---------------------------------------------------------------- ЭТАЛОН: Frost Demon F1 (код FrostBooFx без изменений)
local ICE_W, ICE, ICE_M, ICE_D, DEEP = rgb(235, 250, 255), rgb(46, 216, 255), rgb(140, 225, 255), rgb(60, 120, 230), rgb(30, 45, 120)
local VIOLET = rgb(200, 60, 255)
VARS.F1 = function(st)
	local Zk = Z.FrostDemon
	local all = pick(st, Zk.body)
	local blade = pick(st, Zk.glow, zGE(0.15))
	local cracks = pick(st, Zk.glow, zGE(0.15), 0.8)
	dust(st, 1.15, all, WHITE, ICE_M, ICE_D, -0.06)
	wisp(st, 1.0, cat(pick(st, Zk.body, zGE(-0.45)), blade), ICE_W, ICE_M, DEEP, -0.16, 0.35)
	zoneList(st, "Flake", { tex = M.TX.Snowflake, rate = 8, life = { 0.35, 0.55 }, size = tw(0.22), speed = { 0, 0 }, rs = { -40, 40 },
		col = CS({ { 0, WHITE }, { 1, ICE_M } }), tr = NS({ { 0, 0 }, { 1, 0.15 } }), le = 1, br = 1.4, z = 0.32 }, cracks)
	glints(st, 1.0, cracks, ICE)
	orbs(st, 0.8, cracks, ICE)
	zoneList(st, "IceChip", { tex = M.TX.Crystal, atlas = true, rate = 4, life = { 1.0, 1.4 }, size = POP(0.12), speed = { 0.12, 0.25 },
		drag = 1.2, acc = V3(0, -0.5, 0), rs = { -200, 200 }, col = CS({ { 0, ICE_W }, { 1, ICE } }), le = 0.3, z = -0.05, locked = false, style = SURF }, blade)
	zoneList(st, "SnowFall", { tex = M.TX.Snowflake, rate = 2.5, life = { 1.6, 2.0 }, size = POP(0.1), speed = { 0.03, 0.07 }, acc = V3(0, -0.25, 0),
		rs = { -45, 45 }, col = CS({ { 0, WHITE }, { 1, ICE_M } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.8, z = -0.2, locked = false }, all)
	zoneList(st, "DemonSpark", { tex = M.TX.Glow, rate = 4, life = { 0.5, 0.8 }, size = tw(0.12), speed = { 0.05, 0.12 }, acc = V3(0, 0.35, 0),
		col = CS({ { 0, rgb(255, 220, 255) }, { 1, VIOLET } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25, locked = false }, pick(st, Zk.eye))
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.5, 1.2), 1.3), rgb(110, 170, 255), DEEP)
end

---------------------------------------------------------------- KUNAI ONI (красно-чёрный)
local O_RED, O_HOT, O_DK, O_PALE, O_MAG = rgb(255, 40, 45), rgb(255, 205, 170), rgb(28, 4, 8), rgb(255, 215, 200), rgb(255, 60, 140)
-- OA «Пепел Они»: F1-слои (красно-чёрный дым вверх, угольки и пепел по всему ножу, блики на красной линии и кольцах)
-- + A2 огоньки-кицунэ со следами кружат вокруг ножа + T1 мягкий пульс глаза-маски и красных Neon-линий.
VARS.OA = function(st)
	local Zk = Z.Oni
	local all = pick(st, Zk.body)
	local lines = pick(st, Zk.glow, nil, 0.85)
	dust(st, 1.5, all, WHITE, rgb(255, 110, 90), rgb(200, 20, 30), 0.04)
	wisp(st, 1.2, pick(st, Zk.body, zGE(-0.6)), rgb(255, 160, 130), rgb(235, 40, 40), rgb(60, 5, 10), 0.15, 0.45)
	twinkle(st, 0.6, all, M.TX.Star4, O_RED, 0.18)
	embers(st, 1.6, all, O_HOT, O_RED, 0.35)
	glints(st, 1.0, lines, O_RED)
	orbs(st, 0.8, cat(pick(st, Zk.eye), pick(st, Zk.glow, zLE(-1.3))), O_RED, 0.32)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.4), 1.3), rgb(200, 30, 40), rgb(30, 5, 10))
	fireflies(st, 6, V3(0, 0, 0.2), V3(0.75, 0.55, 1.4), 0.3, rgb(255, 150, 90), rgb(255, 70, 60), CS({ { 0, O_HOT }, { 1, O_RED } }), 0.7)
	pulse(st, { "Glow", "Gem" }, O_HOT, 0.8, V3(0, 0, 0.51), O_RED, 6, heart(1.6))
end
-- OB «Печати и лисий огонь»: F1-слои (тяжёлый багровый дым стекает вниз, алая пыль, блики на линии)
-- + B2 печати 鬼/炎/魔 и лепестки-огоньки разлетаются с ножа + лисье пламя (кицунэ-би) горит на рогах и кольце-навершии.
VARS.OB = function(st)
	local Zk = Z.Oni
	local all = pick(st, Zk.body)
	local lines = pick(st, Zk.glow, nil, 0.85)
	dust(st, 1.5, all, WHITE, rgb(255, 120, 170), rgb(200, 30, 90), -0.04)
	wisp(st, 1.2, pick(st, Zk.body, zGE(-0.6)), rgb(255, 180, 205), rgb(230, 50, 110), rgb(60, 5, 25), -0.14, 0.45)
	twinkle(st, 0.6, all, M.TX.Star4, O_MAG, 0.18)
	flames(st, 1.2, cat(pick(st, Zk.body, zIn(0.5, 0.8)), pick(st, Zk.glow, zLE(-1.3))), rgb(255, 225, 235), O_MAG, 0.2)
	objects(st, M.TX.OniSeal, 0.8, pick(st, Zk.body, zGE(-0.6)), 0.32, { col = CS({ { 0, rgb(255, 235, 235) }, { 1, rgb(255, 160, 160) } }), le = 0.6 })
	embers(st, 1.1, all, rgb(255, 210, 230), O_MAG, 0.3)
	glints(st, 1.0, lines, rgb(255, 80, 120))
	orbs(st, 0.6, pick(st, Zk.eye), O_RED, 0.34, { 0.35, 0.5 })
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.4), 1.3), rgb(180, 30, 80), rgb(30, 5, 15))
end

---------------------------------------------------------------- KUNAI VOID (фиолетово-чёрный)
local V_VIO, V_PINK, V_DK, V_LAV, V_CY = rgb(170, 80, 255), rgb(255, 110, 230), rgb(18, 6, 40), rgb(225, 200, 255), rgb(130, 200, 255)
-- VA «Туманность-воронка»: F1-слои (звёздная пыль и фиолетовая туманность по всему ножу, блики на ядре и осколках)
-- + S2 вихрь: светящиеся порывы спиралью стягиваются к ядру с обоих концов и сыплют звёздную пыль + T1 пульс ядра.
VARS.VA = function(st)
	local Zk = Z.Void
	local all = pick(st, Zk.body)
	dust(st, 1.4, all, WHITE, rgb(210, 150, 255), rgb(120, 50, 220), 0.0)
	wisp(st, 1.1, all, V_LAV, V_VIO, V_DK, 0.04, 0.5)
	twinkle(st, 0.8, all, M.TX.Star4, V_PINK, 0.18)
	glints(st, 1.0, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.shards, nil, 0.8)), V_PINK)
	orbs(st, 0.8, pick(st, Zk.core, nil, 1.4), V_VIO, 0.36)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.8, 2.0), 1.3), rgb(140, 60, 230), V_DK)
	vortex(st, 3, { -1.0, 2.5, -1.0 }, 0.815, 0.6, 0.06, 1.4, 1.8, CS({ { 0, WHITE }, { 1, V_VIO } }), 0.07,
		{ tex = M.TX.Star4, life = { 0.5, 0.8 }, size = tw(0.12), speed = { 0, 0.04 }, rot = { 0, 0 }, rs = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, V_PINK } }),
			tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.3, locked = false }, 6)
	pulse(st, { "Core", "Glow" }, rgb(255, 230, 255), 0.7, V3(0, 0, 0.815), V_VIO, 5, breath(2.2))
end
-- VB «Звёздная бездна»: F1-слои (тёмная звёздная дымка стекает вниз, сине-фиолетовая пыль, звёзды мерцают на месте)
-- + A2 звёзды-огоньки со следами кружат вокруг клинка + B2 осколки пустоты откалываются и уплывают.
VARS.VB = function(st)
	local Zk = Z.Void
	local all = pick(st, Zk.body)
	dust(st, 1.4, all, WHITE, V_CY, rgb(90, 60, 230), -0.03)
	wisp(st, 1.1, all, rgb(190, 210, 255), rgb(110, 80, 240), V_DK, -0.13, 0.5)
	twinkle(st, 1.0, all, M.TX.StarG, V_CY, 0.16)
	glints(st, 0.9, cat(pick(st, Zk.core, nil, 1.3), pick(st, Zk.shards, nil, 0.8)), V_PINK)
	orbs(st, 0.6, pick(st, Zk.glow, nil, 0.85), V_CY, 0.24)
	objects(st, M.TX.VoidShard, 0.7, pick(st, Zk.body, zGE(0.5)), 0.2, { acc = V3(0, -0.1, 0), le = 0.4, col = CS({ { 0, WHITE }, { 1, V_LAV } }) })
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.8, 2.0), 1.3), rgb(80, 70, 220), V_DK)
	fireflies(st, 6, V3(0, 0, 0.9), V3(0.55, 0.45, 1.1), 0.18, rgb(200, 230, 255), V_PINK, CS({ { 0, WHITE }, { 1, V_CY } }), 0.9)
end

---------------------------------------------------------------- TACTICAL MUMMY (песок + зелёное проклятие)
local M_SAND, M_SAND_L, M_SAND_D, M_GRN, M_GRN_D = rgb(225, 190, 120), rgb(255, 240, 205), rgb(120, 88, 50), rgb(80, 255, 120), rgb(15, 50, 25)
-- MA «Песчаная буря»: F1-слои (песчаная пыль по всему ножу, зелёная проклятая дымка вверх, блики в прорезях и глазах)
-- + S2 вихрь песка вокруг клинка (порывы со следом сыплют песчинки) + B2 скарабеи/анкхи разлетаются с ножа.
VARS.MA = function(st)
	local Zk = Z.Mummy
	local all = pick(st, Zk.body)
	dust(st, 1.5, cat(all, pick(st, Zk.tails, nil, 1.2)), WHITE, rgb(255, 225, 150), rgb(200, 150, 70), -0.05)
	wisp(st, 1.2, pick(st, Zk.body, zGE(-0.7)), rgb(210, 255, 200), rgb(110, 255, 140), M_GRN_D, 0.12, 0.5)
	twinkle(st, 0.6, pick(st, Zk.glow, nil, 0.8), M.TX.Star4, M_GRN, 0.2)
	glints(st, 1.0, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.eye, nil, 0.6)), M_GRN)
	orbs(st, 0.6, pick(st, Zk.gems), M_GRN, 0.26)
	objects(st, M.TX.MummyGlyph, 0.8, pick(st, Zk.body, zGE(-0.7)), 0.24)
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(150, 200, 90), rgb(40, 35, 20))
	vortex(st, 3, { -1.6 }, 1.8, 0.55, 0.22, 1.6, 1.7, CS({ { 0, M_SAND_L }, { 1, M_SAND } }), 0.08,
		{ tex = M.TX.Glow, life = { 0.8, 1.1 }, size = POP(0.06), speed = { 0.05, 0.12 }, acc = V3(0, -0.6, 0), col = CS({ { 0, M_SAND_L }, { 1, M_SAND } }),
			tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.5, z = 0.2, locked = false }, 7)
end
-- MB «Проклятие гробницы»: F1-слои (тяжёлая песчаная пыль стекает вниз, песок и зелёные блики по всему ножу)
-- + X2 зелёные проклятые капли набухают на клинке и падают со следом + T1 пульс глаз и прорезей + зелёное пламя душ на глазах.
VARS.MB = function(st)
	local Zk = Z.Mummy
	local all = pick(st, Zk.body)
	dust(st, 1.5, cat(all, pick(st, Zk.tails, nil, 1.2)), WHITE, rgb(255, 225, 150), rgb(200, 150, 70), -0.06)
	wisp(st, 1.2, all, rgb(255, 240, 200), rgb(215, 185, 120), rgb(60, 45, 25), -0.14, 0.4)
	twinkle(st, 0.7, pick(st, Zk.glow, nil, 0.8), M.TX.Star4, M_GRN, 0.2)
	glints(st, 0.8, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.gems)), M_GRN)
	flames(st, 1.2, pick(st, Zk.eye, nil, 0.7), rgb(220, 255, 230), M_GRN, 0.16)
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(90, 200, 90), rgb(40, 35, 20))
	drops(st, spots(st, Zk.glow, zGE(0.2), -0.1), M_GRN, rgb(210, 255, 210), 3, 0.075, 0.7)
	pulse(st, { "Glow", "Eyes_Glow", "Gem" }, rgb(220, 255, 200), 0.75, V3(0, 0, -0.4), M_GRN, 6, heart(1.8))
end

---------------------------------------------------------------- HUNTER HONEYHUNTER (золото и мёд)
local H_GOLD, H_HONEY, H_AMBER, H_CREAM, H_DK = rgb(255, 215, 80), rgb(255, 175, 30), rgb(215, 110, 0), rgb(255, 245, 210), rgb(90, 45, 5)
-- HA «Пыльца и мёд»: F1-слои (золотая пыльца по всему ножу, тёплая медовая дымка, блики на сотах)
-- + X2 медовые капли набухают на сотах/клинке и падают тягучим следом + V2/A2 пчёлки летают по орбите с золотым следом.
VARS.HA = function(st)
	local Zk = Z.Honey
	local all = pick(st, Zk.body)
	dust(st, 1.5, all, WHITE, rgb(255, 225, 90), rgb(255, 150, 20), 0.03)
	wisp(st, 1.2, pick(st, Zk.body, zGE(-0.7)), H_CREAM, H_HONEY, H_DK, 0.1, 0.55)
	twinkle(st, 0.7, pick(st, Zk.combs, nil, 1.2), M.TX.Star4, H_GOLD, 0.2)
	glints(st, 0.9, cat(pick(st, Zk.glow, zGE(0.1), 0.85), pick(st, Zk.combs)), H_GOLD)
	orbs(st, 0.6, pick(st, Zk.combs), H_HONEY, 0.26)
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(255, 170, 40), H_DK)
	drops(st, cat(spots(st, Zk.combs), spots(st, Zk.glow, zGE(0.2), -0.12)), H_HONEY, rgb(255, 235, 150), 3, 0.08, 0.75)
	flock(st, 4, M.TX.HoneyA, CELL0, 0.3, function(t, ph, i)
		local th = t * 1.6 + ph
		local z = 0.1 + 1.2 * math.sin(t * 0.5 + ph * 0.7)
		return V3(0.6 * math.cos(th), 0.45 * math.sin(th), z)
	end, CS({ { 0, H_CREAM }, { 1, H_GOLD } }))
end
-- HB «Медовое сияние»: F1-слои (медовый пар стекает вниз, янтарная пыль, блики на сотах)
-- + T1 соты и медовые линии мягко «дышат» светом + на сотах вспыхивают шестигранные ячейки + B2 пчёлы/соты/капли/цветки разлетаются.
VARS.HB = function(st)
	local Zk = Z.Honey
	local all = pick(st, Zk.body)
	dust(st, 1.5, all, WHITE, rgb(255, 230, 140), rgb(255, 150, 20), -0.02)
	wisp(st, 1.2, all, rgb(255, 235, 170), rgb(250, 170, 40), H_DK, -0.12, 0.55)
	zoneList(st, "HexPop", { tex = M.TX.Hex, rate = 7, life = { 0.5, 0.8 }, size = POP(0.13), speed = { 0, 0 }, rs = { 0, 0 }, rot = { 0, 0 },
		col = CS({ { 0, H_CREAM }, { 1, H_HONEY } }), tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.6, z = 0.22 }, cat(pick(st, Zk.combs, nil, 1.1), pick(st, Zk.glow, zGE(0.1), 0.8)))
	glints(st, 0.9, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.bees)), H_GOLD)
	objects(st, M.TX.HoneyA, 0.9, pick(st, Zk.body, zGE(-0.8)), 0.24)
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(255, 170, 40), H_DK)
	pulse(st, { "Glow", "Gem", "Drop_Glow" }, rgb(255, 250, 210), 0.8, V3(0, 0, -0.2), H_HONEY, 6, breath(2.4))
end

---------------------------------------------------------------- ROYALSTILETTO GARGOYLE (камень + лава)
local G_ST, G_ST_L, G_ST_D, G_LAVA, G_HOT, G_COLD = rgb(160, 150, 180), rgb(235, 230, 245), rgb(60, 55, 75), rgb(255, 120, 30), rgb(255, 225, 150), rgb(120, 25, 10)
-- GA «Тлеющий камень»: F1-слои (каменная пыль, тёмный дым и угли поднимаются по всему ножу, блики на трещинах и глазах)
-- + T1 лава в трещинах, глазах и жилах крыльев бьётся «сердцем» + X2 капли лавы набухают на клинке и падают.
VARS.GA = function(st)
	local Zk = Z.Gargoyle
	local all = pick(st, Zk.body)
	dust(st, 1.5, all, WHITE, rgb(215, 205, 235), rgb(140, 130, 170), -0.06)
	wisp(st, 1.1, pick(st, Zk.body, zGE(-1.0)), rgb(255, 200, 150), rgb(255, 110, 50), rgb(60, 30, 30), 0.14, 0.45)
	embers(st, 1.6, all, G_HOT, G_LAVA, 0.35)
	glints(st, 1.0, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.eye)), G_LAVA)
	orbs(st, 0.6, pick(st, Zk.eye, nil, 1.2), G_LAVA, 0.3)
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(170, 80, 60), rgb(30, 25, 35))
	drops(st, spots(st, Zk.glow, zGE(0.2), -0.07), G_LAVA, G_HOT, 3, 0.075, 0.7)
	pulse(st, { "Glow", "Eyes", "WingU_Glow", "WingD_Glow" }, G_HOT, 0.85, V3(-0.15, 0, -0.1), G_LAVA, 7, heart(1.5))
end
-- GB «Каменные стражи»: F1-слои (холодный лунный туман стекает вниз, сиреневая каменная пыль, золотые блики на глазах и жилах)
-- + V2 стая каменных мышей вьётся воронкой вокруг клинка со следами + B2 камешки и осколки откалываются и падают.
VARS.GB = function(st)
	local Zk = Z.Gargoyle
	local all = pick(st, Zk.body)
	dust(st, 1.5, all, WHITE, rgb(200, 185, 245), rgb(130, 115, 200), -0.05)
	wisp(st, 1.2, all, rgb(230, 222, 255), rgb(150, 130, 220), rgb(30, 25, 50), -0.12, 0.5)
	twinkle(st, 0.7, pick(st, Zk.glow, nil, 0.8), M.TX.Star4, rgb(255, 200, 90), 0.2)
	glints(st, 0.9, cat(pick(st, Zk.glow, nil, 0.85), pick(st, Zk.eye)), rgb(255, 190, 70))
	embers(st, 0.7, all, G_HOT, rgb(255, 170, 60), 0.3)
	objects(st, M.TX.GargoyleA, 0.8, pick(st, Zk.body, zGE(-1.0)), 0.18, { acc = V3(0, -1.0, 0), speed = { 0.15, 0.3 }, rs = { -150, 150 } })
	haze(st, 1.0, pick(st, Zk.body, zIn(-1.2, 1.4), 1.3), rgb(130, 110, 200), rgb(30, 25, 45))
	flock(st, 6, M.TX.StoneBat, nil, 0.4, function(t, ph, i)
		local s = 0.5 - 0.5 * math.cos(t * 0.7 + ph * 1.3)
		local z = -0.4 + 1.9 * s
		local r = 0.75 - 0.4 * s
		local th = t * 2.4 + ph
		return V3(-0.16 + r * math.cos(th), r * 0.8 * math.sin(th), z)
	end, CS({ { 0, rgb(255, 200, 120) }, { 1, rgb(110, 80, 160) } }), 13)
end

M.VARIANTS = VARS
M.NEWDENS = 1.25 -- новые ножи темнее/меньше эталона: +25% частоты, чтобы плотность на глаз совпала с F1

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicF1Fx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicF1Fx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, shells = {}, holders = {}, events = {}, restore = {}, t = 0,
		k = body.Size.Z / Z[knife].REFZ, seed = math.random() * 100, dm = variant == "F1" and 1 or M.NEWDENS }
	st.ups = {}
	st.upd = function(st, t, dt) for _, fn in st.ups do fn(t, dt) end end
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for i, h in st.shells do
		h.p.CFrame = cf * h.rel
		if not h.noBreath then h.p.Transparency = math.clamp(h.base + 0.12 * (0.5 + 0.5 * math.sin(t * math.pi * 2 / 2.6 + i)), 0, 1) end
	end
	for _, h in st.holders do h.p.CFrame = cf * h.cf end
	for _, s in st.srcs do
		if not s.free then for _, z in s.zones do z.p.CFrame = cf * z.cf end end
		if s.accBody then local a = cf:VectorToWorldSpace(s.accBody * st.k) + s.accWorld for _, z in s.zones do z.e.Acceleration = a end end
	end
	if st.upd then st.upd(st, t, dt) end
	if #st.events > 0 then
		local keep = {}
		for _, e in st.events do if t >= e.t then e.fn() else table.insert(keep, e) end end
		st.events = keep
	end
	if dt <= 0 then return end
	for _, s in st.srcs do
		if s.rate > 0 then
			s.acc += s.rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				local tot = s.tot
				local ws
				if s.wfn then ws = {}; tot = 0; for j, z in s.zones do ws[j] = z.w * s.wfn(st, z); tot += ws[j] end end
				if s.wfn then n = math.floor(n * math.min(1, tot / math.max(s.tot, 1e-4)) + rng:NextNumber()) end
				if tot > 1e-4 then
					for _ = 1, n do
						local x = rng:NextNumber() * tot
						for j, z in s.zones do
							x -= ws and ws[j] or z.w
							if x <= 0 then z.e:Emit(1); s.cnt = (s.cnt or 0) + 1; if s.onEmit then s.onEmit(st, j) end; break end
						end
					end
				end
			end
		end
	end
end
function M.budget(st)
	local n = 0
	for _, s in st.srcs do n += s.rate * s.avg * (s.wfn and s.peak or 1) end
	return n
end
-- замер по факту: средне живых частиц (Σ выпущено за T / T × средняя жизнь), включая выбросы на ударах
function M.live(st, T)
	local n = 0
	for _, s in st.srcs do n += (s.cnt or 0) / T * s.avg end
	return n
end
function M.resetCount(st) for _, s in st.srcs do s.cnt = 0 end end
function M.destroy(st)
	for p, r in st.restore do pcall(function() p.Color = r.Color; p.CFrame = st.body.CFrame * r.CFrame end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_F1_v1 (vfx-f1). Запуск: _G.MFDriver = require(show.PreviewDriver:Clone()); _G.MFDriver.start(show).
-- Строит варианты MythicF1Fx на ножах слотов (атрибут MFVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicF1Fx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MFVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M }) else warn("[MF] build " .. var .. ": " .. tostring(st)) end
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
-- vfx-f1: скелет витрины Workspace.VFX_Showcase.Mythic_F1_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3, как у FrostBoo/Idle).
-- Первый слот — эталон: Dragon Frost Demon с эффектом F1 (тот же код FrostBooFx). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_F1_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_F1_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(85, 470, -20)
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
part("Backdrop", Vector3.new(84, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(70, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic F1 v1 — система Frost Demon F1 / Boo B2 (рецепт Sugar Rush 4n)  ·  слева эталон F1")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { F = KS.Dragon.FrostDemon, O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local TITLES = {
	F1 = "ЭТАЛОН · Frost Demon F1", OA = "Oni A · Пепел Они", OB = "Oni B · Печати и лисий огонь",
	VA = "Void A · Туманность-воронка", VB = "Void B · Звёздная бездна", MA = "Mummy A · Песчаная буря", MB = "Mummy B · Проклятие гробницы",
	HA = "Honey A · Пыльца и мёд", HB = "Honey B · Медовое сияние", GA = "Gargoyle A · Тлеющий камень", GB = "Gargoyle B · Каменные стражи",
}
local ORDER = { "F1", "OA", "OB", "VA", "VB", "MA", "MB", "HA", "HB", "GA", "GB" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -35 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id; m:SetAttribute("MFVariant", id)
	local knife = SRC[id:sub(1, 1)]:Clone(); knife.Name = "Knife"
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
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicF1Fx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
