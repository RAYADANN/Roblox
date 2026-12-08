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
