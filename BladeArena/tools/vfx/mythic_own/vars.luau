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
