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
