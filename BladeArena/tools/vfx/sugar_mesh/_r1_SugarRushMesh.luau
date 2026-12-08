--!nocheck
-- SugarRushMesh (vfx-sugarmesh, 24.11.2026): mesh-VFX для Dragon «Sugar Rush», 3 варианта. В игре НЕ включён.
-- Принцип: МЕШ задаёт форму и движение (лента / вихрь / облако + радужный виток), ВДОЛЬ и С ПОВЕРХНОСТИ меша идут частицы,
-- по траектории меша бегут Trail/Beam. Частицы эмитятся вручную из точек на поверхности меша (Rate = 0, своя частота),
-- поэтому работает одинаково в Edit и в Play. API: st = build(body, "A"|"B"|"C", {lite=bool}); step(st, t, dt); destroy(st).
-- Оси: Blender X,Y,Z = Body X,Y,Z (Body Z — от навершия к острию). SpecialMesh: origin меша Roblox = центр bbox (M.CEN).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.MESH = { Ribbon = id(106957650776563), Vortex = id(138309989159250), Twist = id(136194263025640), Cloud = id(116961464911623) } -- model 73008459069145 / 134868847396834 / 111203557596142 / 96035509841830
M.CLOUD_MODEL = 96035509841830 -- MeshPart-шаблон (ForceField + TextureID требуют MeshPart)
M.CEN = { Ribbon = Vector3.new(0, 0, 0.5), Vortex = Vector3.new(0.0326, 0.1027, 0.163), Twist = Vector3.new(0, 0, 0.4985), Cloud = Vector3.new(0.0083, 0.0342, 0.5), RibbonW = Vector3.new(0, 0, 0.4988) }
M.BOX = { Cloud = Vector3.new(1.4582, 0.9441, 1.0), RibbonW = Vector3.new(0.8324, 0.9482, 1.0064), Vortex = Vector3.new(1.9655, 1.7935, 0.3728) }
-- MeshPart-шаблоны (дети модуля): CloudTemplate (96035509841830), RibbonWTemplate (70452348955817), VortexTemplate (134868847396834)
M.TEX = { Ribbon = id(75282720248590), Caramel = id(132704548970015), Rainbow = id(126295537535398), CottonFF = id(82466367268678), Floss = id(100282785048465) } -- decals 72846064916025 / 119084441653255 / 113377031297878 / 98422235354116
M.TX = { Sweets = id(111354019526872), Gummy = id(109995455186729), Sprinkles = id(82978067716712), Heart = id(243134865),
	Sparkle = id(1053546634), SmokeSoft = id(14006773822), Glow = id(1075864321) }
M.LITE = 0.35 -- множитель частот частиц для чужих ножей
local AX = CFrame.Angles(math.pi / 2, 0, 0)
local TAU = math.pi * 2
local V3, rgb = Vector3.new, Color3.fromRGB
local PINK, CYAN, CREAM, CARAMEL, LILAC = rgb(255, 79, 180), rgb(56, 225, 240), rgb(255, 246, 220), rgb(255, 182, 72), rgb(190, 150, 255)
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function sm(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function prof(t) -- радиус силуэта ножа (Blender-единицы), как в build_sr.py
	local h = 0.17 + 0.36 * math.exp(-((t - 0.49) / 0.09) ^ 2)
	if t >= 0.52 then h -= 0.09 * (t - 0.52) / 0.48 end
	return h
end
M.prof = prof
local POP = function(s) return NS({ { 0, 0 }, { 0.12, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
local function meshPart(st, name, key, tex, vc)
	local p = inst("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Size = V3(0.05, 0.05, 0.05) }, nil)
	local m = inst("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = M.MESH[key], TextureId = tex or "", VertexColor = vc or Vector3.one }, p)
	p:SetAttribute("Key", key)
	p.Parent = st.f
	return { p = p, m = m, key = key }
end
local function cloudPart(st, tpl, name, col, tex, tr)
	local p = tpl:Clone()
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Parent = st.f
	return { p = p, key = "Cloud", mp = true }
end
-- поставить меш: origin Blender (0,0,0) в body-space CFrame o; Lx/Ly/Lz — studs на Blender-единицу по осям Body
local function place(st, h, o, Lx, Ly, Lz)
	local c = M.CEN[h.key]
	h.p.CFrame = st.body.CFrame * o * CFrame.new(c.X * Lx, c.Y * Ly, c.Z * Lz) * AX
	if h.mp then
		local b = M.BOX[h.key]; h.p.Size = V3(b.X * Lx, b.Z * Lz, b.Y * Ly)
	else
		h.m.Scale = V3(Lx, Lz, Ly) / 100
	end
end
local function att(st, name)
	local a = inst("Attachment", { Name = "SRM_" .. name }, st.body)
	table.insert(st.atts, a)
	return a
end
-- источник частиц: emitter на своём Attachment; where(st) -> pos, dir (body-space). Перед каждой частицей аттач ставится в точку меша.
local function src(st, name, o, where)
	local a = inst("Part", { Name = "SRM_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.02, 0.02, 0.02) }, st.f) -- точка-источник (Part, а не Attachment: без гизмо в Edit)
	local p = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]),
		Size = o.size, Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(Color3.new(1, 1, 1)),
		Speed = NumberRange.new(o.speed[1], o.speed[2]), SpreadAngle = Vector2.new(o.spread or 12, o.spread or 12),
		Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0, Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
		RotSpeed = NumberRange.new(o.rs and o.rs[1] or 0, o.rs and o.rs[2] or 0), LightEmission = o.le or 0, LightInfluence = 0,
		Brightness = o.br or 1, ZOffset = o.z or 0, LockedToPart = false, VelocityInheritance = 0, EmissionDirection = Enum.NormalId.Top }, a)
	if o.atlas then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		p.FlipbookFramerate = NumberRange.new(0); p.FlipbookStartRandom = true
	elseif o.fb4 then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; p.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	local s = { a = a, e = p, rate = (o.rate or 0) * (st.lite and M.LITE or 1), acc = math.random(), where = where, avg = (o.life[1] + o.life[2]) / 2 }
	table.insert(st.srcs, s)
	return s
end
local RX = CFrame.Angles(-math.pi / 2, 0, 0)
local function shoot(s, n, st)
	for _ = 1, n do
		local pos, dir = s.where(st)
		if pos then
			s.a.CFrame = st.body.CFrame * CFrame.lookAt(pos, pos + (dir.Magnitude > 1e-3 and dir or V3(0, 0, 1))) * RX
			s.e:Emit(1)
		end
	end
end
local function trail(st, name, o)
	local a0, a1 = att(st, name .. "0"), att(st, name .. "1")
	local t = inst("Trail", { Attachment0 = a0, Attachment1 = a1, Texture = o.tex, TextureMode = Enum.TextureMode.Stretch, Lifetime = o.life,
		LightEmission = o.le or 0.5, LightInfluence = 0, Color = o.col, Transparency = o.tr, WidthScale = o.ws or NS({ { 0, 1 }, { 1, 0.1 } }),
		FaceCamera = o.face or false, MinLength = 0.01, Brightness = o.br or 1 }, st.f)
	return { a0 = a0, a1 = a1, t = t }
end
local rng = Random.new()
local function rnd(a, b) return rng:NextNumber(a, b) end

---------------------------------------------------------------- ВАРИАНТ A: «Карамельная лента»
-- Двойная лента-спираль (розовая и бирюзовая полоска леденца) обвивает весь нож от навершия до острия и крутится:
-- полоски «текут» к острию (эффект парикмахерского столба). По каждой нити бежит сахарная «комета» (Trail), с неё
-- осыпается посыпка; с поверхности ленты отрываются конфеты; из леденца-гарды выпрыгивают мишки, всплывают сердечки.
local A = {}
function A.build(st)
	st.rib = meshPart(st, "Ribbon", "Ribbon", M.TEX.Ribbon, V3(1, 1, 1)); st.rib.p.Transparency = 0.06
	st.Kr = 0.95
	local function strandPos(k, tau, out)
		local a = k * math.pi + tau * 2.6 * TAU + st.spin
		local R = (prof(tau) + 0.05) * st.Kr * st.br + (out or 0)
		return V3(R * math.cos(a), R * 0.8 * math.sin(a), st.zP - 0.04 + tau * st.Lz), V3(math.cos(a), 0.8 * math.sin(a), 0)
	end
	st.strandPos = strandPos
	st.comets = {}
	for k = 0, (st.lite and 0 or 1) do
		local col = k == 0 and PINK or CYAN
		local c = { k = k, prev = 0 }
		if not st.lite then
			c.tr = trail(st, "Comet" .. k, { tex = "", life = 0.3, le = 0.8, br = 1.3,
				col = CS({ { 0, Color3.new(1, 1, 1) }, { 0.3, col }, { 1, col } }), tr = NS({ { 0, 0.05 }, { 0.6, 0.45 }, { 1, 1 } }) })
		end
		c.spr = src(st, "Sprinkles" .. k, { tex = M.TX.Sprinkles, atlas = true, rate = 13, life = { 0.7, 1.0 }, size = POP(0.085),
			speed = { 0.7, 1.1 }, spread = 35, drag = 3.2, acc = V3(0, -1.6, 0), rs = { -400, 400 }, z = 0.05 },
			function(s) return c.pos, c.dir end)
		table.insert(st.comets, c)
	end
	src(st, "Candies", { tex = M.TX.Sweets, atlas = true, rate = 2.4, life = { 1.1, 1.4 }, size = POP(0.2), speed = { 0.9, 1.3 },
		spread = 20, drag = 2.6, acc = V3(0, -1.2, 0), rs = { -260, 260 }, z = -0.1 }, function(s)
		local tau = rnd(0.12, 0.95); local p, d = strandPos(rng:NextInteger(0, 1), tau, 0.02); return p, d + V3(0, 0, 0.35) end)
	src(st, "Hearts", { tex = M.TX.Heart, rate = 1.3, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.15 }, { 1, 0.1 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.25, 0.4 },
		spread = 25, drag = 1.5, acc = V3(0, 0.5, 0), rot = { -20, 20 }, rs = { -30, 30 }, le = 0.4, z = -0.2 }, function(s)
		local th = rnd(0, TAU); return V3(0.46 * math.cos(th), 0, st.zL + 0.46 * math.sin(th)), V3(math.cos(th), 0, math.sin(th)) end)
	src(st, "Gummies", { tex = M.TX.Gummy, atlas = true, rate = 0.8, life = { 1.1, 1.3 }, size = POP(0.2), speed = { 1.0, 1.3 },
		spread = 25, drag = 1.2, acc = V3(0, -2.2, 0), rot = { -25, 25 }, rs = { -120, 120 }, z = -0.2 }, function(s)
		local th = rnd(0, TAU); return V3(0.4 * math.cos(th), 0, st.zL + 0.4 * math.sin(th)), V3(math.cos(th), 0.3, math.sin(th)) end)
end
function A.step(st, t, dt)
	st.spin = -t * TAU * 0.42
	st.br = 1 + 0.035 * math.sin(t * TAU / 2.4)
	place(st, st.rib, CFrame.new(0, 0, st.zP - 0.04) * CFrame.Angles(0, 0, st.spin), st.Kr * st.br, st.Kr * st.br, st.Lz)
	for _, c in st.comets do
		local u = (t / 1.5 + c.k * 0.5) % 1
		local tau = 0.03 + 0.95 * u
		local p, d = st.strandPos(c.k, tau, 0.025)
		c.pos, c.dir = p, d + V3(0, 0, 0.25)
		if c.tr then
			if u < c.prev then c.tr.t:Clear() end
			c.tr.a0.Position = p + V3(0, 0, 0.06); c.tr.a1.Position = p - V3(0, 0, 0.06)
		end
		c.spr.on = sm(u / 0.08) * (1 - sm((u - 0.92) / 0.08))
		c.prev = u
	end
end

---------------------------------------------------------------- ВАРИАНТ B: «Карамельный вихрь»
-- Три карамельных серпа-вихря рождаются у навершия, обхватывают нож и поднимаются к острию, повторяя силуэт
-- (шире всего вокруг леденца, уже на клинке), всё время вращаясь. С головы каждого серпа сыплются сахарные искры,
-- у леденца серп «швыряет» конфету по касательной. Внутри ножа по Beam к острию текут карамельные капли.
local B = {}
function B.build(st)
	st.arcs = {}
	local n = st.lite and 2 or 3
	for i = 1, n do
		local h = meshPart(st, "Vortex" .. i, "Vortex", M.TEX.Caramel, V3(1.15, 1.15, 1.15))
		local a = { h = h, i = i, ph = (i - 1) / n, th = (i - 1) * TAU / n, prev = 0 }
		a.spr = src(st, "Sugar" .. i, { tex = M.TX.Sparkle, rate = 9, life = { 0.45, 0.7 }, size = NS({ { 0, 0.11 }, { 1, 0 } }),
			col = CS({ { 0, CREAM }, { 0.5, CARAMEL }, { 1, PINK } }), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), speed = { 0.35, 0.6 },
			spread = 25, drag = 2.5, acc = V3(0, -0.5, 0), rs = { -200, 200 }, le = 1, z = 0.05 }, function(s) return a.head, a.back end)
		if not st.lite then
			a.spk = src(st, "Sprinkles" .. i, { tex = M.TX.Sprinkles, atlas = true, rate = 4, life = { 0.7, 0.9 }, size = POP(0.08),
				speed = { 0.4, 0.7 }, spread = 30, drag = 2.5, acc = V3(0, -1.4, 0), rs = { -400, 400 } }, function(s) return a.head, a.back end)
		end
		a.candy = src(st, "Fling" .. i, { tex = M.TX.Sweets, atlas = true, rate = 0, life = { 1.0, 1.2 }, size = POP(0.2), speed = { 1.6, 2.0 },
			spread = 10, drag = 2.8, acc = V3(0, -1.0, 0), rs = { -300, 300 }, z = -0.1 }, function(s) return a.head, a.fwd end)
		table.insert(st.arcs, a)
	end
	local a0, a1 = att(st, "Core0"), att(st, "Core1")
	st.core = inst("Beam", { Attachment0 = a0, Attachment1 = a1, Texture = M.TEX.Caramel, TextureMode = Enum.TextureMode.Wrap, TextureLength = 1.3,
		TextureSpeed = 0.9, Width0 = 0.5, Width1 = 0.22, FaceCamera = true, LightEmission = 0.35, LightInfluence = 0, Segments = 12,
		Transparency = NS({ { 0, 1 }, { 0.15, 0.55 }, { 0.85, 0.55 }, { 1, 1 } }), ZOffset = -0.05 }, st.f)
	st.coreA = { a0, a1 }
	src(st, "Hearts", { tex = M.TX.Heart, rate = 1.0, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.14 }, { 1, 0.1 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.2, 0.35 },
		spread = 30, drag = 1.5, acc = V3(0, 0.45, 0), le = 0.4, z = -0.2 }, function(s)
		local th = rnd(0, TAU); return V3(0.46 * math.cos(th), 0, st.zL + 0.46 * math.sin(th)), V3(math.cos(th), 0, math.sin(th)) end)
end
function B.step(st, t, dt)
	st.coreA[1].Position = V3(0, 0, st.zP + 0.25); st.coreA[2].Position = V3(0, 0, st.zT)
	local T = 2.2
	for _, a in st.arcs do
		local u = (t / T + a.ph) % 1
		local zc = st.zP + 0.05 + u * (st.Lk - 0.1)
		local tz = (zc - st.zP) / st.Lk
		local R = prof(tz) * 1.7 + 0.16
		local spin = a.th + t * TAU * 1.15 + u * TAU * 0.4
		local Lz = 1.5 * R
		local oz = zc - 0.15 * Lz
		place(st, a.h, CFrame.new(0, 0, oz) * CFrame.Angles(0, 0, spin), R, R * 0.8, Lz)
		local vis = sm(u / 0.12) * (1 - sm((u - 0.8) / 0.2))
		a.h.p.Transparency = 1 - vis * 0.98
		local ang = spin + math.rad(250)
		local c, s = math.cos(ang), math.sin(ang)
		a.head = V3(0.82 * R * c, 0.82 * R * 0.8 * s, oz + 0.3 * Lz)
		a.back = V3(s, -c * 0.85, -0.25) * 0.7 + V3(c, s * 0.85, 0) * 0.5
		a.fwd = V3(-s, c * 0.85, 0.2) + V3(c, s, 0) * 0.6
		a.spr.on = vis; if a.spk then a.spk.on = vis end
		if a.prev < 0.42 and u >= 0.42 then shoot(a.candy, 1, st) end -- у леденца серп «швыряет» конфету
		a.prev = u
	end
end

---------------------------------------------------------------- ВАРИАНТ C: «Сахарная вата + радужный виток»
-- Нож окутан пухлым облаком сахарной ваты из двух мешей-оболочек (розовая внутри, голубая снаружи) — они медленно
-- проворачиваются навстречу и «дышат». Сквозь облако к острию по спирали поднимаются 2 радужных витка, за головой
-- витка тянется радужный след (Trail), сыплется посыпка. Из поверхности облака выскакивают мишки и сердечки, отрываются клочки ваты.
local C = {}
function C.build(st, tpl)
	st.cin = cloudPart(st, tpl, "CloudIn", rgb(255, 120, 205), M.TEX.CottonFF, -0.15)
	if not st.lite then st.cout = cloudPart(st, tpl, "CloudOut", rgb(140, 225, 255), nil, 0.35) end
	st.tw = {}
	for i = 1, (st.lite and 1 or 2) do
		local h = meshPart(st, "Twist" .. i, "Twist", M.TEX.Rainbow, V3(1.1, 1.1, 1.1))
		local w = { h = h, ph = (i - 1) / 2 }
		if not st.lite then
			w.tr = trail(st, "Rainbow" .. i, { tex = M.TEX.Rainbow, life = 0.35, le = 0.35, br = 1.2, col = ColorSequence.new(Color3.new(1, 1, 1)),
				tr = NS({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }) })
		end
		w.spr = src(st, "Sprinkles" .. i, { tex = M.TX.Sprinkles, atlas = true, rate = 9, life = { 0.7, 0.95 }, size = POP(0.08),
			speed = { 0.4, 0.7 }, spread = 30, drag = 2.6, acc = V3(0, -1.4, 0), rs = { -400, 400 } }, function(s) return w.head, w.out end)
		table.insert(st.tw, w)
	end
	local function surf(out)
		local tau = rnd(0.08, 0.95); local th = rnd(0, TAU)
		local R = (prof(tau) * 1.25 + 0.04) * st.Kc * (out or 1)
		return V3(R * math.cos(th), R * 0.62 * math.sin(th), st.zP - 0.05 + tau * st.Lz), V3(math.cos(th), 0.62 * math.sin(th), 0)
	end
	st.Kc = 0.8
	src(st, "Hearts", { tex = M.TX.Heart, rate = 1.6, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.15 }, { 1, 0.1 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.35, 0.5 },
		spread = 20, drag = 1.6, acc = V3(0, 0.45, 0), rot = { -20, 20 }, le = 0.4, z = -0.2 }, function(s) return surf(1) end)
	src(st, "Gummies", { tex = M.TX.Gummy, atlas = true, rate = 1.0, life = { 1.1, 1.3 }, size = POP(0.2), speed = { 0.9, 1.2 },
		spread = 20, drag = 1.2, acc = V3(0, -2.0, 0), rot = { -25, 25 }, rs = { -120, 120 }, z = -0.2 }, function(s) return surf(1) end)
	src(st, "Floss", { tex = M.TX.SmokeSoft, fb4 = true, rate = 2.6, life = { 1.4, 1.8 }, size = NS({ { 0, 0.3 }, { 1, 0.6 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 175, 225) }, { 1, rgb(170, 225, 255) } }), speed = { 0.1, 0.2 },
		spread = 30, drag = 0.5, acc = V3(0, 0.15, 0), rs = { -15, 15 }, z = -0.4 }, function(s) return surf(0.9) end)
end
function C.step(st, t, dt)
	local b = math.sin(t * TAU / 2.6)
	local k1 = st.Kc * (1 + 0.045 * b)
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05) * CFrame.Angles(0, 0, t * TAU * 0.08), k1, k1, st.Lz)
	if st.cout then
		local k2 = st.Kc * 1.13 * (1 - 0.035 * b)
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2 - t * TAU * 0.06), k2, k2, st.Lz + 0.06)
		st.cout.p.Transparency = 0.3 + 0.12 * b
	end
	local T = 2.0
	for _, w in st.tw do
		local u = (t / T + w.ph) % 1
		local zc = st.zP + 0.1 + u * (st.Lk - 0.25)
		local tz = (zc - st.zP) / st.Lk
		local R = prof(tz) * 1.35 + 0.12
		local spin = -t * TAU * 1.3
		local Lz = 0.6
		place(st, w.h, CFrame.new(0, 0, zc - 0.5 * Lz) * CFrame.Angles(0, 0, spin), R, R * 0.75, Lz)
		local vis = sm(u / 0.12) * (1 - sm((u - 0.8) / 0.2))
		w.h.p.Transparency = 1 - vis * 0.98
		local ang = spin + 1.3 * TAU
		local c, s = math.cos(ang), math.sin(ang)
		w.head = V3(R * c, R * 0.75 * s, zc + 0.5 * Lz)
		w.out = V3(c, s, 0.4)
		if w.tr then
			if u < (w.prev or 0) then w.tr.t:Clear() end
			w.tr.a0.Position = w.head + V3(0, 0, 0.08); w.tr.a1.Position = w.head - V3(0, 0, 0.08)
			w.tr.t.Enabled = vis > 0.3
		end
		w.prev = u
		w.spr.on = vis
	end
end


---------------------------------------------------------------- ВАРИАНТЫ 4b/4c/4d (направление «4: сахарная вата», выбор Daniil)
-- Общее: полупрозрачные нежные ForceField-меши розовый + голубой; частицы РОЖДАЮТСЯ НА ПОВЕРХНОСТИ меша (точка берётся из
-- той же формулы, что и меш) и идут от него: текут по ленте, «дышат» туда-обратно, отрываются волной.
local PINKF, BLUEF = rgb(255, 120, 205), rgb(140, 225, 255)
local function ffPart(st, key, name, col, tex, tr)
	local p = st.tpls:FindFirstChild(key .. "Template"):Clone()
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Parent = st.f
	return { p = p, key = key, mp = true }
end
local SPARK = { tex = M.TX.Sparkle, le = 1, size = NS({ { 0, 0 }, { 0.15, 0.11 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }) }
local function spark(o) for k, v in SPARK do if o[k] == nil then o[k] = v end end return o end
local SPRK = function(o) o.tex = M.TX.Sprinkles; o.atlas = true; o.size = o.size or POP(0.075); o.rs = o.rs or { -400, 400 }; return o end
-- точка на «вате» (профиль оболочки Cloud): tau 0..1 вдоль ножа, th — угол, k — масштаб оболочки
local function floss(st, tau, th, k)
	local R = (prof(tau) * 1.25 + 0.04) * k * (math.sin(math.pi * tau) ^ 0.25)
	return V3(R * math.cos(th), R * 0.62 * math.sin(th), st.zP - 0.05 + tau * st.Lz), V3(math.cos(th), 0.62 * math.sin(th), 0).Unit
end

-- 4b «Ватная лента»: две пары лент-спиралей из той же «ваты» (розовая и голубая, ForceField) переплетены по всему ножу
-- и крутятся с разной скоростью — косички сходятся и расходятся. Посыпка рождается на розовой ленте и ТЕЧЁТ вдоль неё
-- к острию (скорость = касательная спирали), сахарные искры отрываются от голубой ленты наружу.
local F4b = {}
function F4b.build(st)
	st.Kr = 0.95
	st.rp = ffPart(st, "RibbonW", "RibbonPink", PINKF, M.TEX.CottonFF, -0.35)
	if not st.lite then st.rb = ffPart(st, "RibbonW", "RibbonBlue", BLUEF, M.TEX.CottonFF, -0.15) end
	local function P(k, tau, spin, kr)
		local a = k * math.pi + tau * 2.6 * TAU + spin
		local R = (prof(tau) + 0.05) * st.Kr * kr
		return V3(R * math.cos(a), R * 0.8 * math.sin(a), st.zP - 0.04 + tau * st.Lz), V3(math.cos(a), 0.8 * math.sin(a), 0)
	end
	st.P = P
	src(st, "Flow", SPRK({ rate = 18, life = { 0.8, 1.1 }, speed = { 0.9, 1.2 }, spread = 6, drag = 1.4, acc = V3(0, -0.25, 0) }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.03, 0.9)
		local p = P(k, tau, st.s1, 1); local p2 = P(k, tau + 0.01, st.s1, 1)
		return p, (p2 - p).Unit end)
	src(st, "FlowSpark", spark({ rate = 10, life = { 0.5, 0.7 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, PINKF } }), speed = { 0.7, 0.9 }, spread = 8, drag = 1.5 }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.05, 0.9)
		local p = P(k, tau, st.s1, 1); local p2 = P(k, tau + 0.01, st.s1, 1)
		return p, (p2 - p).Unit end)
	src(st, "TearOff", spark({ rate = 12, life = { 0.6, 0.9 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, BLUEF } }), speed = { 0.35, 0.6 }, spread = 25, drag = 2, acc = V3(0, 0.2, 0) }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.05, 0.95)
		local p, d = P(k + 0.5, tau, st.s2, 1.08); return p, d end)
	src(st, "Hearts", { tex = M.TX.Heart, rate = 0.9, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.2, 0.11 }, { 1, 0.07 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.25, 0.4 },
		spread = 20, drag = 1.5, acc = V3(0, 0.4, 0), rot = { -20, 20 }, le = 0.4, z = -0.1 }, function(s)
		local p, d = P(rng:NextInteger(0, 1), rnd(0.3, 0.7), st.s1, 1); return p, d end)
end
function F4b.step(st, t, dt)
	st.s1 = -t * TAU * 0.38
	st.s2 = math.pi / 2 - t * TAU * 0.22
	local b = math.sin(t * TAU / 2.6)
	place(st, st.rp, CFrame.new(0, 0, st.zP - 0.04) * CFrame.Angles(0, 0, st.s1), st.Kr * (1 + 0.03 * b), st.Kr * (1 + 0.03 * b), st.Lz)
	if st.rb then
		place(st, st.rb, CFrame.new(0, 0, st.zP - 0.04) * CFrame.Angles(0, 0, st.s2), st.Kr * 1.08 * (1 - 0.03 * b), st.Kr * 1.08 * (1 - 0.03 * b), st.Lz)
		st.rb.p.Transparency = -0.15 + 0.15 * b
	end
end

-- 4c «Дыхание ваты»: розовая и голубая оболочки (как в 4) глубоко «дышат» в противофазе, период 2.6 с.
-- Выдох: из поверхности голубой оболочки вылетает посыпка и искры. Вдох: искорки слетаются снаружи обратно в вату.
local F4c = {}
function F4c.build(st)
	st.Kc = 0.8
	st.cin = ffPart(st, "Cloud", "CloudIn", PINKF, M.TEX.CottonFF, -0.15)
	if not st.lite then st.cout = ffPart(st, "Cloud", "CloudOut", BLUEF, nil, 0.35) end
	st.exh = src(st, "Exhale", SPRK({ rate = 44, life = { 0.7, 0.9 }, speed = { 0.7, 1.0 }, spread = 15, drag = 2.6, acc = V3(0, -0.6, 0) }), function(s)
		local p, d = floss(st, rnd(0.08, 0.95), rnd(0, TAU), st.ko); return p, d end)
	st.exs = src(st, "ExhaleSpark", spark({ rate = 16, life = { 0.5, 0.7 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, PINKF } }), speed = { 0.5, 0.8 }, spread = 20, drag = 2.4 }), function(s)
		local p, d = floss(st, rnd(0.08, 0.95), rnd(0, TAU), st.ko); return p, d end)
	st.inh = src(st, "Inhale", spark({ rate = 30, life = { 0.55, 0.65 }, col = CS({ { 0, BLUEF }, { 1, Color3.new(1, 1, 1) } }),
		tr = NS({ { 0, 1 }, { 0.35, 0.1 }, { 0.85, 0.1 }, { 1, 1 } }), speed = { 0.75, 0.85 }, spread = 4, drag = 0 }), function(s)
		local tau, th = rnd(0.08, 0.95), rnd(0, TAU)
		local p, d = floss(st, tau, th, st.ko * 1.6); return p, -d end)
end
function F4c.step(st, t, dt)
	local ph = t * TAU / 2.6
	local b = math.sin(ph)
	local db = math.cos(ph) -- > 0 — выдох (вата раздувается)
	local k1 = st.Kc * (1 + 0.09 * b)
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05) * CFrame.Angles(0, 0, t * TAU * 0.08), k1, k1, st.Lz)
	st.ko = st.Kc * 1.13 * (1 + 0.11 * b)
	if st.cout then
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2 - t * TAU * 0.06), st.ko, st.ko, st.Lz + 0.06)
		st.cout.p.Transparency = 0.25 + 0.2 * (1 - b) * 0.5
	end
	st.exh.on = math.max(0, db) ^ 1.5; st.exs.on = st.exh.on
	st.inh.on = math.max(0, -db) ^ 1.5
end

-- 4d «Сахарный прилив»: вата (розовая + голубая) + по ней от навершия к острию бежит волна — два полупрозрачных
-- серпа-вихря (ForceField, розовый и голубой) крутятся на фронте волны, и из поверхности ваты на фронте выплёскивается
-- посыпка и искры. Каждые 1.8 с новая волна.
local F4d = {}
function F4d.build(st)
	st.Kc = 0.8
	st.cin = ffPart(st, "Cloud", "CloudIn", PINKF, M.TEX.CottonFF, -0.05)
	if not st.lite then st.cout = ffPart(st, "Cloud", "CloudOut", BLUEF, nil, 0.4) end
	st.vx = { ffPart(st, "Vortex", "SwirlPink", PINKF, M.TEX.CottonFF, -0.3) }
	if not st.lite then table.insert(st.vx, ffPart(st, "Vortex", "SwirlBlue", BLUEF, nil, -0.1)) end
	st.wave = src(st, "Wave", SPRK({ rate = 40, life = { 0.6, 0.85 }, speed = { 0.8, 1.2 }, spread = 12, drag = 2.8, acc = V3(0, -0.8, 0) }), function(s)
		local p, d = floss(st, math.clamp(st.wt + rnd(-0.03, 0.03), 0.02, 0.98), rnd(0, TAU), st.Kc * 1.1); return p, d + V3(0, 0, 0.7) end)
	st.waveS = src(st, "WaveSpark", spark({ rate = 16, life = { 0.45, 0.6 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, BLUEF } }), speed = { 0.6, 0.9 }, spread = 15, drag = 2.4 }), function(s)
		local p, d = floss(st, math.clamp(st.wt + rnd(-0.03, 0.03), 0.02, 0.98), rnd(0, TAU), st.Kc * 1.1); return p, d + V3(0, 0, 0.5) end)
	src(st, "Hearts", { tex = M.TX.Heart, rate = 0.8, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.2, 0.11 }, { 1, 0.07 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.25, 0.4 },
		spread = 20, drag = 1.5, acc = V3(0, 0.4, 0), rot = { -20, 20 }, le = 0.4, z = -0.1 }, function(s)
		local p, d = floss(st, rnd(0.35, 0.6), rnd(0, TAU), st.Kc); return p, d end)
end
function F4d.step(st, t, dt)
	local b = math.sin(t * TAU / 2.6)
	local k1 = st.Kc * (1 + 0.04 * b)
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05) * CFrame.Angles(0, 0, t * TAU * 0.08), k1, k1, st.Lz)
	if st.cout then
		local k2 = st.Kc * 1.13 * (1 - 0.035 * b)
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2 - t * TAU * 0.06), k2, k2, st.Lz + 0.06)
	end
	local u = (t / 1.8) % 1
	local wt = 0.04 + 0.92 * u
	st.wt = wt
	local vis = sm(u / 0.1) * (1 - sm((u - 0.85) / 0.15))
	local zc = st.zP - 0.05 + wt * st.Lz
	local R = (prof(wt) * 1.25 + 0.04) * st.Kc * 1.55 + 0.1
	for i, h in st.vx do
		local spin = (i == 1 and 1 or -1) * t * TAU * 1.3 + i * 2
		local tilt = CFrame.Angles(0, 0, i * 1.7 + t * 0.9) * CFrame.Angles(0.45, 0, 0)
		local Lz = 1.9 * R
		place(st, h, CFrame.new(0, 0, zc - 0.15 * Lz) * tilt * CFrame.Angles(0, 0, spin), R, R * 0.8, Lz)
		h.p.Transparency = (i == 1 and -0.7 or -0.5) + (1.7 - (i == 1 and -0.7 or -0.5)) * (1 - vis)
	end
	st.wave.on = vis; st.waveS.on = vis
end

---------------------------------------------------------------- 4e/4f/4g: ЭФФЕКТЫ ВНУТРИ ВАТЫ (разбор: docs/reports/vfx_inside_mesh.md)
-- Меши ваты как в варианте 4 (розовая ForceField + голубая), но НЕ крутятся — только мягко дышат. Двигается содержимое:
-- 4e — блёстки рождаются в ОБЪЁМЕ ваты и мерцают на месте (зоны-эмиттеры по точкам меша, LockedToPart);
-- 4f — внутри ваты бегут два светящихся сгустка, за ними остаются стоящие блики и крошки (как у Violet Flame);
-- 4g — звёзды «зажигаются» в самом материале (ForceField с R-маской звёзд) + радужные блики внутри.
M.TEX.StarsFF = id(134021303441192)
M.TX.Rainbow = id(116869660875736)
local function vatBase(st)
	st.Kc = 0.8
	st.cin = ffPart(st, "Cloud", "CloudIn", PINKF, M.TEX.CottonFF, -0.15)
	if not st.lite then st.cout = ffPart(st, "Cloud", "CloudOut", BLUEF, nil, 0.35) end
end
local function vatStep(st, t)
	local b = math.sin(t * TAU / 2.8)
	st.bk = 1 + 0.035 * b
	local k1 = st.Kc * st.bk
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05), k1, k1, st.Lz)
	if st.cout then
		local k2 = st.Kc * 1.13 * (1 - 0.025 * b)
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2), k2, k2, st.Lz + 0.06)
		st.cout.p.Transparency = 0.3 + 0.1 * b
	end
	return b
end
-- «много эмиттеров по точкам меша»: n эллипсоидов-зон вдоль ножа по профилю ваты; частицы рождаются в объёме зоны
-- и едут вместе с ножом (LockedToPart = true) — годится и для руки в FP, и для летящего ножа.
local function zoneSrc(st, name, o, n, fill)
	n = st.lite and math.max(3, math.floor(n / 2)) or n
	local s = { zones = {}, rate = (o.rate or 0) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, fill = fill or 0.9 }
	for i = 1, n do
		local p = inst("Part", { Name = "SRM_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = V3(0.1, 0.1, 0.1) }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = o.size,
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(Color3.new(1, 1, 1)), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(180, 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0, Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -60, o.rs and o.rs[2] or 60), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.22, LockedToPart = true, VelocityInheritance = 0, Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		end
		table.insert(s.zones, { p = p, e = e, tau = (i - 0.5) / n * 0.9 + 0.05, w = 1 })
	end
	table.insert(st.srcs, s)
	return s
end
local function zonesStep(st, s)
	local tot = 0
	for _, z in s.zones do
		local R = (prof(z.tau) * 1.25 + 0.04) * st.Kc * (st.bk or 1) * (math.sin(math.pi * z.tau) ^ 0.25) * s.fill
		z.p.Size = V3(2 * R, 2 * R * 0.62, st.Lz / #s.zones * 1.25)
		z.p.CFrame = st.body.CFrame * CFrame.new(0, 0, st.zP - 0.05 + z.tau * st.Lz)
		z.w = R * R; tot += z.w
	end
	s.tot = tot
end
local TWINKLE = NS({ { 0, 0 }, { 0.35, 1 }, { 1, 0 } })
local function tw(sz) local k = {} for _, p in TWINKLE.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * sz)) end return NumberSequence.new(k) end

local F4e = {}
function F4e.build(st)
	vatBase(st)
	st.gp = zoneSrc(st, "GlitterPink", { tex = M.TX.Sparkle, le = 1, rate = 60, life = { 0.3, 0.5 }, size = tw(0.24), speed = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 160, 220) } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }) }, 7)
	st.gb = zoneSrc(st, "GlitterBlue", { tex = M.TX.Sparkle, le = 1, rate = 45, life = { 0.3, 0.5 }, size = tw(0.2), speed = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(150, 225, 255) } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }) }, 7, 1.0)
	st.si = zoneSrc(st, "SprinkleIn", { tex = M.TX.Sprinkles, atlas = true, le = 0.15, rate = 16, life = { 0.5, 0.8 }, size = POP(0.085), speed = { 0.03, 0.12 },
		tr = NS({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.15 }, { 1, 1 } }), rs = { -120, 120 } }, 7, 0.75)
end
function F4e.step(st, t, dt)
	local b = vatStep(st, t)
	local d = 0.7 + 0.3 * b -- плотность блёсток дышит вместе с ватой
	st.gp.on = d; st.gb.on = d; st.si.on = d
end

local F4f = {}
function F4f.build(st)
	vatBase(st)
	st.run = {}
	for k = 1, (st.lite and 1 or 2) do
		local col = k == 1 and rgb(255, 150, 215) or rgb(150, 225, 255)
		local r = { k = k, pos = V3(), vis = 0 }
		r.glow = src(st, "Glow" .. k, { tex = M.TX.Glow, le = 0.7, rate = 24, life = { 0.2, 0.28 }, size = NS({ { 0, 0.2 }, { 1, 0.1 } }),
			tr = NS({ { 0, 0.55 }, { 1, 1 } }), col = ColorSequence.new(col), speed = { 0, 0 }, rot = { 0, 360 }, z = 0.3 }, function(s) return r.pos, V3(0, 0, 1) end)
		r.glint = src(st, "Glint" .. k, { tex = M.TX.Sparkle, le = 1, rate = 22, life = { 0.4, 0.6 }, size = tw(0.22), speed = { 0, 0 }, z = 0.25,
			tr = NS({ { 0, 0 }, { 1, 0.4 } }), col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, col } }), rot = { 0, 360 }, rs = { -90, 90 } }, function(s)
			return r.pos + V3(rnd(-0.07, 0.07), rnd(-0.05, 0.05), rnd(-0.1, 0.1)), V3(0, 0, 1) end)
		r.crumb = src(st, "Crumb" .. k, { tex = M.TX.Sprinkles, atlas = true, le = 0.15, rate = 9, life = { 0.5, 0.7 }, size = POP(0.08), speed = { 0.02, 0.08 }, z = 0.2,
			spread = 180, rs = { -200, 200 } }, function(s) return r.pos, V3(0, 0, 1) end)
		table.insert(st.run, r)
	end
end
function F4f.step(st, t, dt)
	vatStep(st, t)
	for _, r in st.run do
		local u = (t / 1.6 + (r.k - 1) * 0.5) % 1
		local tau = r.k == 1 and (0.06 + 0.88 * u) or (0.94 - 0.88 * u)
		local th = u * TAU * 1.5 + r.k * 2
		local R = (prof(tau) * 1.25 + 0.04) * st.Kc * (math.sin(math.pi * tau) ^ 0.25) * 0.5
		r.pos = V3(R * math.cos(th), R * 0.62 * math.sin(th), st.zP - 0.05 + tau * st.Lz)
		r.vis = sm(u / 0.1) * (1 - sm((u - 0.9) / 0.1))
		r.glow.on = r.vis; r.glint.on = r.vis; r.crumb.on = r.vis
	end
end

local F4g = {}
function F4g.build(st)
	vatBase(st)
	st.s1 = ffPart(st, "Cloud", "StarsIn", rgb(255, 200, 240), M.TEX.StarsFF, -0.25)
	if not st.lite then st.s2 = ffPart(st, "Cloud", "StarsOut", rgb(170, 235, 255), M.TEX.StarsFF, -0.1) end
	st.rb = zoneSrc(st, "RainbowGlint", { tex = M.TX.Rainbow, le = 0.6, rate = 6, life = { 0.3, 0.45 }, size = tw(0.32), speed = { 0, 0 },
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }) }, 6, 0.8)
	st.sg = zoneSrc(st, "SugarSpark", { tex = M.TX.Sparkle, le = 1, rate = 14, life = { 0.3, 0.5 }, size = tw(0.14), speed = { 0, 0 },
		tr = NS({ { 0, 0 }, { 1, 0.3 } }) }, 6, 1.0)
end
function F4g.step(st, t, dt)
	vatStep(st, t)
	local k1 = st.Kc * 0.93 * st.bk
	place(st, st.s1, CFrame.new(0, 0, st.zP - 0.04), k1, k1, st.Lz - 0.02)
	if st.s2 then
		local k2 = st.Kc * 1.07 * st.bk
		place(st, st.s2, CFrame.new(0, 0, st.zP - 0.06) * CFrame.Angles(0, 0, 2.1), k2, k2, st.Lz + 0.03)
	end
end

local VARS = { A = A, B = B, C = C, ['4b'] = F4b, ['4c'] = F4c, ['4d'] = F4d, ['4e'] = F4e, ['4f'] = F4f, ['4g'] = F4g }
function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("SugarRushMesh"); if old then old:Destroy() end
	for _, a in body:GetChildren() do if a:IsA("Attachment") and a.Name:sub(1, 4) == "SRM_" then a:Destroy() end end
	local f = inst("Folder", { Name = "SugarRushMesh" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local tip = body:FindFirstChild("Tip")
	local zT = tip and tip.Position.Z or body.Size.Z / 2
	local zP = -body.Size.Z / 2
	local st = { body = body, f = f, v = VARS[variant], lite = opts.lite == true, atts = {}, srcs = {}, zP = zP, zT = zT, Lk = zT - zP,
		Lz = zT - zP + 0.08, zL = -0.065, spin = 0, br = 1, s1 = 0, s2 = 0, wt = 0, ko = 0.9, tpls = opts.tpls }
	st.v.build(st, opts.cloudTemplate)
	f.Parent = body
	M.step(st, 0, 0)
	return st
end
function M.step(st, t, dt)
	st.v.step(st, t, dt)
	if dt <= 0 then return end
	for _, s in st.srcs do
		if s.zones then zonesStep(st, s) end
		local r = s.rate * (s.on or 1)
		if r > 0 then
			s.acc += r * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				if s.zones then -- частица в случайной зоне, вес = площадь сечения ваты
					for _ = 1, n do
						local x = rng:NextNumber() * s.tot
						for _, z in s.zones do x -= z.w; if x <= 0 then z.e:Emit(1) break end end
					end
				else shoot(s, n, st) end
			end
		end
	end
end
-- ожидаемое число живых частиц (Σ rate × средняя жизнь)
function M.budget(st)
	local n = 0
	for _, s in st.srcs do n += s.rate * s.avg end
	return n
end
function M.destroy(st)
	for _, a in st.atts do a:Destroy() end
	st.f:Destroy()
end
return M
