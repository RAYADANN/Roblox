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
