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
