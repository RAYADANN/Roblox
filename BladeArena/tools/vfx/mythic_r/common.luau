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

