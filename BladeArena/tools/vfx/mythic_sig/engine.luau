--!nocheck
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

--@@ZONES@@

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
