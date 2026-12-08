-- vfx-idle: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_Idle_v1 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicIdleFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.
-- Запуск эффектов: _G.MIDriver = require(workspace.VFX_Showcase.Mythic_Idle_v1.PreviewDriver:Clone()); _G.MIDriver.start(workspace.VFX_Showcase.Mythic_Idle_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicIdleFx v1 (vfx-idle, 26.11.2026): Mythic-эффекты «живое состояние» для Kunai Oni, Kunai Void, Tactical Mummy,
-- Hunter Honeyhunter, RoyalStiletto Gargoyle. В игре НЕ включён.
-- ПРИНЦИП (Daniil 26.11): непрерывный стационарный процесс без сюжета/цикла/кульминации; много мелких независимых событий со
-- своим случайным таймингом (Пуассон по каждой зоне, шум со своим сидом); эффект рождается на поверхности/деталях ножа и там живёт;
-- нож не трансформируется (детали не двигаются), меняется максимум мягкое свечение Neon; читается мгновенно и в движении.
--   Oni   O3 «Дыхание Они»     — аниме-пламя лижет рога (каждый язык сам по себе), угольки отрываются и поднимаются, глаза-угли тлеют
--         O4 «Тлеющая маска»   — дымные струйки из рогов, по маске ползают искры-угольки, пепел поднимается; без пламени
--   Void  V5 «Звёздный сток»   — со всего ножа к ядру летят звёзды-штрихи (поток внутрь, LockedToPart), обломки поблёскивают
--         V6 «Спираль распада» — звёзды-спрайты по сужающимся спиралям падают в ядро, за каждой след пыли
--   Mummy M3 «Ветхие бинты»    — 3 рваных конца бинта полощутся (ткань EditableMesh, шум), песок струйками сыплется из щелей, зелёные огоньки в прорезях
--         M4 «Нити и души»     — 6 тонких нитей полощутся, зелёное пламя душ в прорезях, песок сдувает ветром
--   Honey H5 «Медовые подтёки» — 3D-подтёки мёда ползут по плоскости клинка по мировой гравитации, 2 пчелы лениво кружат вокруг клинка
--         H6 «Сочащиеся соты»  — мёд сочится из сот и сползает тягучими каплями, соты вспыхивают по одной ячейке, 3 пчелы снуют
--   Garg  G5 «Тлеющие трещины» — в жиле лава мерцает пятнами, искры жара поднимаются, каменная пыль осыпается
--         G6 «Лава в жилах»    — светящиеся сгустки лавы текут по жиле в обе стороны, струйки жара, отколотые камешки падают
-- API: st = build(body, "O3".."G6", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st) (возвращает цвета Neon).
-- Координаты/размеры — в «студах стенда» (нож ×3), масштаб st.k = Body.Size.Z / REFZ. Без Attachment (невидимые части-«булавки»).
local M = {}
local AS = game:GetService("AssetService")
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Glow = id(1075864321), Star4 = id(123734606274734), Dust = id(74232493728813), FireAnime = id(16676544947), Streak = id(78272244895448),
	SmokeSoft = id(14006773822), HoneyDrop = id(88671823612537), Hex = id(70994472356227), BeeR = id(110603364680154), BeeL = id(88477406536350),
	Wing = id(125363092140726), Chips = id(91794570696858), Band = id(105614410651200), Ring = id(74905868937775),
}
M.LITE = 0.35
local V3, rgb = Vector3.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()
local TAU = math.pi * 2
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.25, s }, { 1, 0 } }) end
local function scaleNS(ns, k)
	local kp = {}
	for _, p in ns.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end
	return NumberSequence.new(kp)
end
local function sm(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
-- неравномерное мерцание 0..1 со своим сидом (две октавы шума)
local function fl(t, sd, sp) sp = sp or 1; return math.clamp(0.55 + 0.95 * math.noise(t * 1.6 * sp, sd, 0.3) + 0.5 * math.noise(t * 5.1 * sp, sd + 7.1, 0.7), 0, 1) end
local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
local function x3(list) local r = {} for _, z in list do table.insert(r, { z[1] * 3, z[2] * 3, z[3] * 3, z[4] * 3, z[5] * 3, z[6] * 3 }) end return r end

-- ЗОНЫ (body-space, студы стенда = натуральные ×3; +Z к острию, плоскость клинка XZ, толщина по Y). Сняты EditableMesh (mythic_a/b, замер 26.11).
local Z = {
	Oni = { REFZ = 4.5287,
		hornTips = { V3(0.513, 0.09, 0.93), V3(-0.513, 0.09, 0.93) }, hornMid = { V3(0.4, 0.06, 0.72), V3(-0.4, 0.06, 0.72) },
		gem = V3(0, 0, 0.51),
		mask = { { -0.119, 0, 0.561, 0.438, 0.296, 0.401 }, { 0.371, 0, 0.636, 0.474, 0.213, 0.561 }, { -0.439, -0.001, 0.746, 0.378, 0.216, 0.565 },
			{ 0.023, -0.002, 0.293, 0.363, 0.435, 0.286 } },
		line = { 1.0, 1.25, 1.5, 1.72 },
	},
	Void = { REFZ = 2.6486, core = V3(0, 0, 0.816),
		-- полуширина ножа по z (натуральные): клинок-кристалл Glow до 0.85
		width = { { -0.4, 0.08 }, { -0.13, 0.05 }, { 0.04, 0.05 }, { 0.22, 0.115 }, { 0.31, 0.17 }, { 0.41, 0.083 }, { 0.53, 0.085 }, { 0.66, 0.061 }, { 0.8, 0.012 } },
	},
	Mummy = { REFZ = 3.5898,
		glow = { { -0.009, -0.001, -0.098, 0.126, 0.139, 0.176 }, { -0.014, -0.001, 0.085, 0.137, 0.139, 0.191 }, { -0.008, 0, 0.296, 0.136, 0.144, 0.19 },
			{ -0.006, 0.001, 0.494, 0.141, 0.136, 0.205 }, { -0.009, 0.003, 0.704, 0.136, 0.145, 0.202 }, { -0.007, 0.001, 0.917, 0.136, 0.143, 0.21 },
			{ -0.017, 0.006, 1.135, 0.321, 0.137, 0.286 }, { -0.019, 0, 1.526, 0.246, 0.15, 0.41 } },
		blade = { { -0.024, -0.006, 0.18, 0.297, 0.142, 0.314 }, { -0.011, 0, 0.503, 0.301, 0.142, 0.344 }, { -0.023, 0, 0.876, 0.281, 0.147, 0.375 },
			{ -0.026, 0.007, 1.372, 0.242, 0.122, 0.581 } },
		crev = { V3(-0.171, -0.17, -0.456), V3(0.188, 0.172, -0.429), V3(-0.172, 0.185, -0.401), V3(0.188, -0.181, -0.379), V3(0.1, 0.06, -0.15), V3(-0.1, -0.06, -0.13) },
		tails = { V3(0.546, 0.01, -1.371), V3(0.361, 0.01, -1.092), V3(-0.25, 0.01, -0.55) },
	},
	Honey = { REFZ = 3.7977,
		comb = x3({ { -0.034, 0.005, -0.549, 0.020, 0.201, 0.020 }, { -0.019, 0.001, -0.329, 0.045, 0.083, 0.020 }, { 0.022, 0, -0.328, 0.040, 0.082, 0.020 },
			{ -0.089, -0.005, -0.085, 0.026, 0.100, 0.027 }, { 0.066, -0.030, -0.047, 0.081, 0.020, 0.047 }, { 0.071, 0.030, -0.046, 0.079, 0.020, 0.051 },
			{ 0.001, 0.027, -0.014, 0.050, 0.020, 0.085 }, { 0, -0.027, -0.014, 0.051, 0.020, 0.080 }, { -0.011, 0.003, 0.088, 0.041, 0.089, 0.110 },
			{ 0.006, -0.004, 0.272, 0.020, 0.086, 0.117 } }),
		-- контур клинка (натуральные): z, xmin, xmax; лицевая плоскость y = ±0.027
		edge = { { 0.02, -0.065, 0.052 }, { 0.19, -0.067, 0.052 }, { 0.32, -0.067, 0.052 }, { 0.44, -0.062, 0.051 }, { 0.57, -0.033, 0.038 }, { 0.63, -0.004, -0.004 } },
		face = 0.087,
	},
	Garg = { REFZ = 4.2123,
		glow = x3({ { -0.042, -0.022, -0.659, 0.055, 0.047, 0.020 }, { -0.049, 0.025, -0.659, 0.059, 0.035, 0.020 }, { -0.081, -0.005, -0.659, 0.034, 0.061, 0.020 },
			{ -0.050, -0.048, -0.130, 0.075, 0.020, 0.068 }, { -0.053, 0.045, -0.126, 0.074, 0.020, 0.070 }, { -0.054, -0.003, 0.091, 0.020, 0.089, 0.096 },
			{ -0.054, 0, 0.184, 0.020, 0.080, 0.093 }, { -0.054, -0.002, 0.277, 0.020, 0.073, 0.099 }, { -0.055, 0.001, 0.383, 0.020, 0.062, 0.109 },
			{ -0.054, -0.005, 0.502, 0.020, 0.048, 0.132 } }),
		body = x3({ { -0.091, -0.009, -0.136, 0.082, 0.125, 0.085 }, { 0.018, -0.025, -0.085, 0.101, 0.081, 0.111 }, { 0.059, 0.007, -0.010, 0.134, 0.118, 0.079 },
			{ -0.099, -0.001, 0.015, 0.080, 0.096, 0.097 }, { -0.030, -0.003, 0.062, 0.084, 0.092, 0.121 }, { -0.056, -0.003, 0.230, 0.056, 0.066, 0.203 },
			{ -0.054, -0.002, 0.458, 0.040, 0.042, 0.289 }, { -0.158, -0.001, -0.129, 0.102, 0.047, 0.105 }, { 0.167, -0.001, -0.112, 0.126, 0.053, 0.115 } }),
		chanX = -0.162, chanZ0 = 0.08, chanZ1 = 1.66,
		eyes = { V3(-0.015, 0.17, 0), V3(-0.015, -0.17, 0) },
	},
}
M.ZONES = Z
local KN = { O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Garg" }

---------------------------------------------------------------- БАЗА
-- источник частиц: невидимые части-зоны с ParticleEmitter (Rate = 0). Выпуск — независимый Пуассон по каждой зоне (свой случайный тайминг).
local function src(st, name, o, zl)
	local k = st.k
	local s = { zones = {}, rate = (o.rate or 0) * (st.lite and M.LITE or 1), avg = (o.life[1] + o.life[2]) / 2, cnt = 0, tot = 0, gate = o.gate }
	if st.lite and #zl > 3 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local rel = CFrame.new(z.pos * k) * (z.rot or CFrame.identity)
		local p = inst("Part", { Name = "MI_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = (z.size or V3(0.04, 0.04, 0.04)) * k, CFrame = st.body.CFrame * rel }, st.f)
		local life = z.life or o.life
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(life[1], life[2]), Size = scaleNS(o.size, k),
			Transparency = o.tr or NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), Color = o.col or ColorSequence.new(WHITE),
			Speed = NumberRange.new(o.speed[1] * k, o.speed[2] * k), SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180),
			Acceleration = (o.acc or Vector3.zero) * k, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360), RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30),
			LightEmission = o.le or 0, LightInfluence = o.li or 0, Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked == true,
			VelocityInheritance = 0, Squash = o.squash or NumberSequence.new(0), Shape = o.shape or Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			EmissionDirection = o.dir or Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		if o.grid then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		table.insert(s.zones, { p = p, e = e, rel = rel, w = z.w or 1 })
		s.tot += z.w or 1
	end
	table.insert(st.srcs, s)
	return s
end
local function zl(list, grow) -- таблица эллипсоидов {x,y,z,sx,sy,sz} → зоны
	local r = {}
	for _, z in list do table.insert(r, { pos = V3(z[1], z[2], z[3]), size = V3(z[4], z[5], z[6]) * (grow or 1), w = z[4] * z[6] + z[5] * z[6] }) end
	return r
end
local function pts(list, size) local r = {} for _, p in list do table.insert(r, { pos = p, size = V3(size, size, size) }) end return r end
-- свободный источник: одна зона, которую переносят в точку перед выпуском
local function freeSrc(st, name, o) return src(st, name, o, { { pos = Vector3.zero, size = V3(o.r or 0.03, o.r or 0.03, o.r or 0.03) } }) end
local function emitAt(st, s, pos, n)
	local z = s.zones[1]
	z.rel = CFrame.new(pos * st.k); z.p.CFrame = st.body.CFrame * z.rel
	z.e:Emit(n or 1); s.cnt += n or 1
end
-- «булавка»: невидимая часть, которую step держит в body-space (вместо Attachment — без зелёных гизмо в Edit)
local function pin(st, pos, part)
	local p = part or inst("Part", { Name = "MI_Pin", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.02, 0.02, 0.02) }, st.f)
	local r = { p = p, rel = CFrame.new(pos * st.k) }
	p.CFrame = st.body.CFrame * r.rel
	table.insert(st.pins, r)
	return r
end
local function sprite(st, pos, img, size, col, br)
	local r = pin(st, pos)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, Brightness = br or 1.5,
		MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, r.p)
	local l = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = img, ImageColor3 = col or WHITE }, g)
	return { r = r, g = g, l = l }
end
local function setSpr(st, s, pos, size, tr)
	if pos then s.r.rel = CFrame.new(pos * st.k) end
	if size then s.g.Size = UDim2.fromScale(size * st.k, size * st.k) end
	if tr then s.l.ImageTransparency = tr; s.g.Enabled = tr < 0.99 end
end
local function light(st, pos, col, range)
	if st.lite then return { Brightness = 0 } end
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, pin(st, pos).p)
end
local function neon(st, names)
	local l = {}
	for i, n in names do
		local p = st.body.Parent and st.body.Parent:FindFirstChild(n) or st.body:FindFirstChild(n)
		if p and p:IsA("BasePart") then st.restore[p] = st.restore[p] or p.Color; table.insert(l, { p = p, c0 = st.restore[p], sd = i * 13.7 + st.seed }) end
	end
	return l
end
-- мягкое неравномерное мерцание Neon: каждая деталь своим шумом между a и b
local function flickNeon(l, t, a, b, sp) for _, n in l do n.p.Color = a:Lerp(b, fl(t, n.sd, sp)) end end
local function down(st) return st.body.CFrame:VectorToObjectSpace(V3(0, -1, 0)) end
-- пчела: составной Billboard (тело + 2 машущих крыла), разворот по движению относительно камеры
local function bee(st, size)
	local r = pin(st, Vector3.zero)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, nil)
	local function wing(zi, tr)
		local w = inst("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.9), Position = UDim2.fromScale(0.5, 0.4), ZIndex = zi }, g)
		inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.5), Image = M.TX.Wing, ImageTransparency = tr, ZIndex = zi }, w)
		return w
	end
	local wb = wing(1, 0.35)
	local body = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = M.TX.BeeR, ZIndex = 2 }, g)
	local wf = wing(3, 0.1)
	g.Parent = r.p
	local B = { right = true, sd = rng:NextNumber() * 100 }
	function B.set(pos, t)
		local wp = st.body.CFrame:PointToWorldSpace(pos * st.k)
		if B.last then
			local cam = workspace.CurrentCamera
			local d = (wp - B.last):Dot(cam and cam.CFrame.RightVector or Vector3.xAxis)
			if math.abs(d) > 0.003 * st.k then B.right = d > 0 end
		end
		B.last = wp
		r.rel = CFrame.new(pos * st.k)
		local s = B.right and 1 or -1
		body.Image = B.right and M.TX.BeeR or M.TX.BeeL
		local f = math.sin(t * 70 + B.sd)
		wb.Position = UDim2.fromScale(0.5 - 0.08 * s, 0.4); wf.Position = UDim2.fromScale(0.5 - 0.02 * s, 0.42)
		wb.Rotation = s * (-25 + 30 * f); wf.Rotation = s * (-5 + 30 * f)
	end
	return B
end
-- лента ткани EditableMesh (из mythic_a_v3): pts — центры узлов, wv — полуширина-вектор (body-space, уже × k)
local function cloth(st, n, texRepeat, col)
	local k = st.k
	local em = AS:CreateEditableMesh()
	local B = 8 * k
	local Lv, Rv = {}, {}
	for i = 1, n do Lv[i] = em:AddVertex(V3(0, 0, i * 0.01)); Rv[i] = em:AddVertex(V3(0.01, 0, i * 0.01)) end
	local d1, d2, d3 = em:AddVertex(V3(-B, -B, -B)), em:AddVertex(V3(B, B, B)), em:AddVertex(V3(B, B, B + 0.001))
	em:AddTriangle(d1, d2, d3)
	local uL, uR = {}, {}
	for i = 1, n do local u = (i - 1) / (n - 1) * texRepeat; uL[i] = em:AddUV(Vector2.new(u, 0)); uR[i] = em:AddUV(Vector2.new(u, 1)) end
	for i = 1, n - 1 do
		local f = em:AddTriangle(Lv[i], Rv[i], Lv[i + 1]); em:SetFaceUVs(f, { uL[i], uR[i], uL[i + 1] })
		f = em:AddTriangle(Rv[i], Rv[i + 1], Lv[i + 1]); em:SetFaceUVs(f, { uR[i], uR[i + 1], uL[i + 1] })
		f = em:AddTriangle(Lv[i], Lv[i + 1], Rv[i]); em:SetFaceUVs(f, { uL[i], uL[i + 1], uR[i] })
		f = em:AddTriangle(Rv[i], Lv[i + 1], Rv[i + 1]); em:SetFaceUVs(f, { uR[i], uL[i + 1], uR[i + 1] })
	end
	local mp = AS:CreateMeshPartAsync(Content.fromObject(em))
	mp.Name = "MI_Cloth"; mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false; mp.CastShadow = false
	mp.Material = Enum.Material.SmoothPlastic; mp.Color = col or rgb(255, 238, 200); mp.TextureID = M.TX.Band; mp.Archivable = false
	mp.CFrame = CFrame.new(st.body.Position); mp.Parent = st.f
	local c = { em = em, mp = mp, L = Lv, R = Rv, n = n }
	table.insert(st.meshes, c)
	return c
end
local function setCloth(st, c, p3, wv)
	local cf = st.body.CFrame
	c.mp.CFrame = CFrame.new(cf.Position)
	for i = 1, c.n do
		local p = cf:VectorToWorldSpace(p3[i]); local w = cf:VectorToWorldSpace(wv[i])
		c.em:SetPosition(c.L[i], p - w); c.em:SetPosition(c.R[i], p + w)
	end
end
-- развевающаяся лента: корень, направление, длина, полуширина; движение — только шум со своим сидом + ветер (без общего ритма)
local function flutter(st, c, r, t, N)
	local k = st.k
	local wind = st.body.CFrame:VectorToObjectSpace(V3(-1, 0.25, 0)) -- «ветер» в мире: в движении ленты тянутся назад
	local dir = (r.dir + wind * r.windK)
	dir = dir.Magnitude > 1e-3 and dir.Unit or r.dir
	local perp = dir:Cross(V3(0, 1, 0)); perp = perp.Magnitude > 1e-3 and perp.Unit or V3(1, 0, 0)
	local Yb = dir:Cross(perp).Unit
	local amp = 0.6 + 0.6 * math.noise(t * 0.4, r.sd, 1.3) -- порывы у каждой ленты свои
	local p3, wv = {}, {}
	for i = 1, N do
		local s = (i - 1) / (N - 1)
		local wave = math.sin(t * r.f - s * 5.2 + r.sd) * (0.03 + 0.3 * s) * amp + math.noise(t * 1.3, r.sd, s * 2.2) * 0.35 * s
		local lift = math.noise(t * 1.1, r.sd + 3, s * 1.7) * 0.3 * s
		local p = r.root + dir * (r.len * s) + perp * wave + Yb * lift
		local twist = (0.3 + 1.2 * s) * math.noise(t * 1.7, r.sd + 9, s * 1.5) * 2
		p3[i] = p * k
		wv[i] = (perp * math.cos(twist) + Yb * math.sin(twist)) * (r.hw * (1 - 0.45 * s) * k)
	end
	setCloth(st, c, p3, wv)
	return p3[N] / k
end

-- палитры
local CRIM, FIRE_O, FIRE_Y, DARKRED = rgb(255, 40, 50), rgb(255, 120, 30), rgb(255, 225, 110), rgb(120, 10, 20)
local VIO, VIO_L, MAG, VOID_D = rgb(170, 70, 255), rgb(225, 195, 255), rgb(255, 70, 220), rgb(60, 10, 110)
local CURSE, CURSE_D, SAND, SAND_D = rgb(90, 255, 110), rgb(20, 120, 50), rgb(232, 200, 135), rgb(170, 130, 75)
local HONEY, HONEY_L, HONEY_D = rgb(255, 170, 25), rgb(255, 225, 120), rgb(200, 100, 10)
local LAVA_Y, LAVA_O, LAVA_R, STONE, STONE_D = rgb(255, 235, 140), rgb(255, 120, 25), rgb(200, 30, 10), rgb(150, 145, 140), rgb(90, 86, 84)

local VARS = {}
---------------------------------------------------------------- ONI
-- O3 «Дыхание Они»: с концов и середины рогов маски постоянно срываются языки аниме-пламени (флипбук, каждый язык — отдельное
-- случайное событие, по мировому «вверх»); угольки отрываются от рогов и маски и поднимаются, глаза-угли и красная жила тлеют шумом.
VARS.O3 = function(st)
	local Zk = Z.Oni
	local gem, line = neon(st, { "Gem" }), neon(st, { "Glow" })
	local L = light(st, Zk.gem, FIRE_O, 8)
	local eye = sprite(st, Zk.gem + V3(0, 0.15, 0), M.TX.Glow, 0.55, FIRE_O, 2)
	src(st, "Flame", { tex = M.TX.FireAnime, fb4 = true, rate = 22, life = { 0.45, 0.65 }, size = NS({ { 0, 0.3 }, { 0.25, 0.62 }, { 1, 0.12 } }), br = 2,
		speed = { 0.15, 0.4 }, drag = 1.5, acc = V3(0, 3.4, 0), col = CS({ { 0, FIRE_Y }, { 0.45, FIRE_O }, { 1, CRIM } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } }), le = 1, z = 0.4, rot = { -25, 25 }, rs = { -60, 60 } },
		{ { pos = Zk.hornTips[1], size = V3(0.1, 0.1, 0.1), w = 1.3 }, { pos = Zk.hornTips[2], size = V3(0.1, 0.1, 0.1), w = 1.3 },
			{ pos = Zk.hornMid[1], size = V3(0.12, 0.1, 0.12), w = 0.7 }, { pos = Zk.hornMid[2], size = V3(0.12, 0.1, 0.12), w = 0.7 } })
	src(st, "Ember", { tex = M.TX.Glow, rate = 10, life = { 1.1, 1.7 }, size = NS({ { 0, 0 }, { 0.1, 0.11, 0.04 }, { 1, 0 } }), speed = { 0.4, 1.0 },
		spread = 180, drag = 0.9, acc = V3(0, 1.5, 0), col = CS({ { 0, FIRE_Y }, { 0.5, FIRE_O }, { 1, CRIM } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
		le = 1, z = 0.45 }, { { pos = Zk.hornTips[1], size = V3(0.15, 0.1, 0.15), w = 1 }, { pos = Zk.hornTips[2], size = V3(0.15, 0.1, 0.15), w = 1 },
		{ pos = Zk.gem, size = V3(0.35, 0.3, 0.3), w = 0.8 } })
	-- редкие искры с красной жилы клинка (каждая точка жилы — своё событие)
	local lz = {}
	for _, z in Zk.line do table.insert(lz, { pos = V3(0, 0, z), size = V3(0.05, 0.12, 0.2) }) end
	src(st, "LineSpark", { tex = M.TX.Star4, rate = 5, life = { 0.2, 0.32 }, size = tw(0.16), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, FIRE_O } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.5, locked = true }, lz)
	st.upd = function(st, t)
		flickNeon(gem, t, rgb(255, 90, 20), rgb(255, 235, 170), 1.3)
		flickNeon(line, t, rgb(200, 15, 30), rgb(255, 90, 60), 0.7)
		local f = fl(t, st.seed, 1.2)
		setSpr(st, eye, nil, 0.42 + 0.3 * f, 0.55 - 0.4 * f)
		L.Brightness = 0.8 + 1.6 * fl(t, st.seed + 3, 2)
	end
end
-- O4 «Тлеющая маска»: без пламени — маска тлеет как уголь. Из рогов постоянно вьются красноватые струйки дыма, по поверхности
-- маски вспыхивают и гаснут крошечные угольки (каждый сам по себе), пепел с искрой поднимается и кружит; глаза разгораются/тускнеют шумом.
VARS.O4 = function(st)
	local Zk = Z.Oni
	local gem, line = neon(st, { "Gem" }), neon(st, { "Glow" })
	local L = light(st, Zk.gem, CRIM, 7)
	local eye = sprite(st, Zk.gem + V3(0, 0.15, 0), M.TX.Glow, 0.5, CRIM, 2)
	src(st, "Smoke", { tex = M.TX.Dust, grid = true, rate = 7, life = { 1.4, 2.0 }, size = NS({ { 0, 0.12 }, { 0.4, 0.45 }, { 1, 0.8 } }), speed = { 0.15, 0.35 },
		drag = 0.8, acc = V3(0, 1.3, 0), col = CS({ { 0, rgb(255, 120, 60) }, { 0.35, rgb(200, 45, 45) }, { 1, rgb(80, 30, 35) } }),
		tr = NS({ { 0, 1 }, { 0.12, 0.1 }, { 0.6, 0.45 }, { 1, 1 } }), le = 0.4, z = 0.1, rs = { -45, 45 } },
		{ { pos = Zk.hornTips[1], size = V3(0.08, 0.08, 0.08) }, { pos = Zk.hornTips[2], size = V3(0.08, 0.08, 0.08) } })
	src(st, "Coal", { tex = M.TX.Glow, rate = 30, life = { 0.3, 0.6 }, size = NS({ { 0, 0 }, { 0.3, 0.2 }, { 0.7, 0.15 }, { 1, 0 } }), br = 1.6, speed = { 0, 0 },
		col = CS({ { 0, FIRE_Y }, { 0.5, FIRE_O }, { 1, CRIM } }), le = 1, z = 0.5, locked = true, style = Enum.ParticleEmitterShapeStyle.Surface },
		zl(Zk.mask, 0.75))
	src(st, "Ash", { tex = M.TX.Glow, rate = 8, life = { 1.6, 2.2 }, size = NS({ { 0, 0.04 }, { 0.2, 0.08 }, { 1, 0.02 } }), speed = { 0.2, 0.6 },
		drag = 1.2, acc = V3(0.25, 1.0, 0), rs = { -90, 90 }, col = CS({ { 0, FIRE_Y }, { 0.4, FIRE_O }, { 1, rgb(90, 70, 70) } }),
		tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), le = 0.8, z = 0.4 }, zl(Zk.mask, 0.8))
	st.upd = function(st, t)
		flickNeon(gem, t, rgb(220, 30, 20), rgb(255, 170, 90), 0.6)
		flickNeon(line, t, rgb(150, 10, 25), rgb(240, 50, 50), 0.4)
		local f = fl(t, st.seed, 0.6)
		setSpr(st, eye, nil, 0.38 + 0.3 * f, 0.6 - 0.45 * f)
		L.Brightness = 0.5 + 1.4 * fl(t, st.seed + 5, 0.8)
	end
end
---------------------------------------------------------------- VOID
local function voidHalfW(zs) -- zs — студы стенда
	local W = Z.Void.width
	local zn = zs / 3
	if zn <= W[1][1] then return W[1][2] * 3 end
	for i = 1, #W - 1 do
		if zn <= W[i + 1][1] then local a = (zn - W[i][1]) / (W[i + 1][1] - W[i][1]); return (W[i][2] + (W[i + 1][2] - W[i][2]) * a) * 3 end
	end
	return W[#W][2] * 3
end
local function voidPoint(r) -- случайная точка на ноже (обе грани), не ближе 0.3 к ядру
	local core = Z.Void.core
	for _ = 1, 30 do
		local z = -1.2 + r:NextNumber() * 3.55
		local x = (r:NextNumber() * 2 - 1) * (voidHalfW(z) + 0.14)
		local p = V3(x, (r:NextNumber() < 0.5 and -1 or 1) * (0.12 + 0.06 * r:NextNumber()), z)
		if (p - core).Magnitude > 0.35 then return p end
	end
	return V3(0, 0.11, -0.8)
end
local function shardZones(st)
	local r = {}
	for _, n in { "ShardMid", "ShardTip", "Splinters" } do
		local p = st.body.Parent and st.body.Parent:FindFirstChild(n) or st.body:FindFirstChild(n)
		if p and p:IsA("BasePart") then table.insert(r, { pos = st.body.CFrame:PointToObjectSpace(p.Position) / st.k, size = p.Size / st.k * 0.9 }) end
	end
	return r
end
-- V5 «Звёздный сток»: из случайных точек по всему ножу звёзды-штрихи летят прямо в ядро и гаснут в нём (жизнь = путь/скорость),
-- LockedToPart — поток не отстаёт от ножа в беге и полёте. В точках рождения — микровспышка, обломки поблёскивают, ядро дышит шумом.
VARS.V5 = function(st)
	local core = Z.Void.core
	local glow, cn = neon(st, { "Glow" }), neon(st, { "Core" })
	local L = light(st, core, VIO, 7)
	local halo = sprite(st, core + V3(0, 0.12, 0), M.TX.Glow, 0.9, VIO, 2)
	local r = Random.new(7)
	local zs, tw0 = {}, {}
	local v = 1.35
	for _ = 1, 11 do
		local p = voidPoint(r)
		local d = (core - p).Magnitude
		table.insert(zs, { pos = p, rot = CFrame.lookAt(p, core).Rotation, size = V3(0.06, 0.06, 0.06), life = { d / v * 0.92, d / v * 0.97 }, w = 0.6 + d * 0.4 })
		table.insert(tw0, { pos = p, size = V3(0.05, 0.05, 0.05) })
	end
	src(st, "InStar", { tex = M.TX.Star4, rate = 14, life = { 1, 1 }, size = NS({ { 0, 0.08 }, { 0.15, 0.24 }, { 0.85, 0.16 }, { 1, 0 } }), br = 2.5,
		speed = { v, v }, spread = 3, dir = Enum.NormalId.Front, shape = Enum.ParticleEmitterShape.Box, rs = { -200, 200 },
		col = CS({ { 0, WHITE }, { 0.5, VIO_L }, { 1, MAG } }), tr = NS({ { 0, 0.3 }, { 0.15, 0 }, { 1, 0 } }), le = 1, z = 0.55, locked = true }, zs)
	src(st, "Inflow", { tex = M.TX.Streak, rate = 26, life = { 1, 1 }, size = NS({ { 0, 0.08 }, { 0.15, 0.4 }, { 0.8, 0.3 }, { 1, 0 } }), br = 3,
		speed = { v, v }, spread = 3, dir = Enum.NormalId.Front, shape = Enum.ParticleEmitterShape.Box, orient = Enum.ParticleOrientation.VelocityParallel,
		col = CS({ { 0, WHITE }, { 0.4, VIO_L }, { 1, MAG } }), tr = NS({ { 0, 0.4 }, { 0.15, 0 }, { 1, 0.1 } }), le = 1, z = 0.5, locked = true,
		rot = { 0, 0 }, rs = { 0, 0 } }, zs)
	src(st, "Twinkle", { tex = M.TX.Star4, rate = 9, life = { 0.2, 0.3 }, size = tw(0.3), speed = { 0, 0 }, rot = { 0, 90 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, VIO_L } }), le = 1, z = 0.5, locked = true }, tw0)
	src(st, "ShardGlint", { tex = M.TX.Star4, rate = 6, life = { 0.2, 0.35 }, size = tw(0.22), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, MAG } }), le = 1, z = 0.5, locked = true, style = Enum.ParticleEmitterShapeStyle.Surface }, shardZones(st))
	st.upd = function(st, t)
		flickNeon(glow, t, rgb(130, 50, 230), rgb(210, 150, 255), 0.5)
		flickNeon(cn, t, MAG, rgb(255, 220, 255), 1.4)
		local f = fl(t, st.seed, 1.1)
		setSpr(st, halo, nil, 0.75 + 0.3 * f, 0.35 - 0.25 * f)
		halo.l.Rotation = t * 25
		L.Brightness = 0.8 + 1.4 * f
	end
end
-- V6 «Спираль распада»: ~12 звёзд-спрайтов, каждая со своего места на ноже, по сужающейся эллиптической спирали в плоскости клинка
-- падает в ядро (ускоряется к центру, краснеет в мадженту) и тут же рождается снова в другой случайной точке; за каждой — след пыли.
VARS.V6 = function(st)
	local core = Z.Void.core
	local glow, cn = neon(st, { "Glow" }), neon(st, { "Core" })
	local L = light(st, core, MAG, 7)
	local halo = sprite(st, core + V3(0, 0.12, 0), M.TX.Ring, 0.7, VIO_L, 2)
	local dust = freeSrc(st, "SpiralDust", { tex = M.TX.Glow, life = { 0.3, 0.45 }, size = NS({ { 0, 0.15 }, { 1, 0 } }), speed = { 0, 0.05 },
		col = CS({ { 0, VIO_L }, { 1, VIO } }), tr = NS({ { 0, 0.2 }, { 1, 1 } }), le = 1, z = 0.4 })
	local stars = {}
	local function respawn(s, t, first)
		local p = voidPoint(rng)
		local off = p - core
		s.r0 = math.max(off.Magnitude, 0.4); s.a = math.atan2(off.Z, off.X / 0.42); s.y = off.Y
		s.dur = 1.3 + rng:NextNumber() * 1.3; s.t0 = t - (first and rng:NextNumber() * s.dur or 0); s.sign = rng:NextNumber() < 0.5 and -1 or 1
		s.acc = rng:NextNumber()
	end
	for i = 1, (st.lite and 5 or 12) do
		local s = { sp = sprite(st, core, M.TX.Star4, 0.2, WHITE, 2) }
		respawn(s, 0, true)
		table.insert(stars, s)
	end
	st.upd = function(st, t, dt)
		for _, s in stars do
			local u = (t - s.t0) / s.dur
			if u >= 1 then respawn(s, t); u = 0 end
			local rr = s.r0 * (1 - u) ^ 1.25
			s.a += dt * s.sign * 2.2 / (rr + 0.3)
			local pos = core + V3(math.cos(s.a) * rr * 0.42, s.y * (1 - u), math.sin(s.a) * rr)
			local size = (0.2 + 0.16 * sm(u / 0.15)) * (1 - sm((u - 0.8) / 0.2) * 0.9)
			setSpr(st, s.sp, pos, size, 0)
			s.sp.l.ImageColor3 = WHITE:Lerp(MAG, sm(u))
			s.sp.l.Rotation = t * 120 * s.sign
			if not st.lite then
				s.acc += dt * 9
				if s.acc >= 1 then s.acc -= 1; emitAt(st, dust, pos, 1) end
			end
		end
		flickNeon(glow, t, rgb(130, 50, 230), rgb(210, 150, 255), 0.5)
		flickNeon(cn, t, MAG, rgb(255, 220, 255), 1.4)
		local f = fl(t, st.seed, 0.9)
		setSpr(st, halo, nil, 0.6 + 0.2 * f, 0.45 - 0.3 * f)
		halo.l.Rotation = -t * 40
		L.Brightness = 0.6 + 1.2 * f
	end
end
---------------------------------------------------------------- MUMMY
-- песок струйками из щелей: у каждой щели свой «кран» (шум открывает/закрывает струйку), падает по мировой гравитации
local function sandStreams(st, rate, list)
	local sd = {}
	for i = 1, #list do sd[i] = rng:NextNumber() * 50 end
	return src(st, "Sand", { tex = M.TX.Dust, grid = true, rate = rate, life = { 0.55, 0.8 }, size = NS({ { 0, 0.2 }, { 1, 0.13 } }), speed = { 0.05, 0.2 },
		drag = 0.4, acc = V3(0, -6, 0), col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.35, z = 0.1,
		gate = function(i, t) return math.clamp(0.5 + 2.2 * math.noise(t * 0.6, sd[i] or 1, 0.2), 0, 1) * 1.6 end }, pts(list, 0.05))
end
-- M3 «Ветхие бинты»: 3 рваных конца бинта полощутся на ветру (ткань EditableMesh, у каждой ленты свой шум и порывы),
-- из щелей обмотки песок сыплется струйками, которые сами открываются и иссякают; в прорезях клинка вспыхивают зелёные проклятые огоньки.
VARS.M3 = function(st)
	local Zk = Z.Mummy
	local eyes, glow, gem = neon(st, { "Eyes_Glow" }), neon(st, { "Glow" }), neon(st, { "Gem" })
	local L = light(st, V3(0.03, 0.2, -0.42), CURSE, 4)
	local N = st.lite and 6 or 10
	local defs = { { Zk.tails[1], V3(0.8, 0, -0.55), 0.95, 0.17 }, { Zk.tails[2], V3(1, 0, -0.1), 0.75, 0.14 }, { Zk.tails[3], V3(-0.9, 0, -0.45), 0.85, 0.15 } }
	local rbs = {}
	for i, d in defs do
		if st.lite and i > 1 then break end
		table.insert(rbs, { c = cloth(st, N, d[3] / 1.1, rgb(230, 214, 170)), root = d[1], dir = d[2].Unit, len = d[3], hw = d[4], sd = i * 17.3 + st.seed, f = 3.4 + i * 0.7, windK = 0.5 })
	end
	local crev = table.clone(Zk.crev)
	sandStreams(st, 30, crev)
	src(st, "Curse", { tex = M.TX.Glow, rate = 12, life = { 0.7, 1.1 }, size = NS({ { 0, 0 }, { 0.25, 0.3 }, { 1, 0 } }), speed = { 0.1, 0.25 }, drag = 1,
		acc = V3(0, 0.8, 0), col = CS({ { 0, WHITE }, { 0.3, CURSE }, { 1, CURSE_D } }), le = 1, br = 1.6, z = 0.4 }, zl(Zk.glow, 0.7))
	st.upd = function(st, t)
		for _, r in rbs do flutter(st, r.c, r, t, N) end
		flickNeon(eyes, t, CURSE_D, rgb(200, 255, 190), 0.9)
		flickNeon(glow, t, rgb(40, 170, 70), rgb(150, 255, 150), 0.6)
		flickNeon(gem, t, rgb(40, 170, 70), rgb(150, 255, 150), 0.45)
		L.Brightness = 0.6 + 1.3 * fl(t, st.seed + 2, 1)
	end
end
-- M4 «Нити и души»: из обмотки торчат 6 тонких истрёпанных нитей, каждая полощется по-своему; в прорезях клинка горит
-- зелёное пламя душ (язычки срываются независимо), песок с клинка сдувает ветром в сторону мелкой позёмкой.
VARS.M4 = function(st)
	local Zk = Z.Mummy
	local eyes, glow = neon(st, { "Eyes_Glow" }), neon(st, { "Glow" })
	local L = light(st, V3(0.03, 0.2, -0.42), CURSE, 4)
	local N = st.lite and 6 or 11
	-- 3 длинные узкие ленты «по ветру» (сильный ветер — все тянутся в одну сторону, как вымпелы), каждая со своим шумом
	local defs = { { Zk.tails[1], V3(0.6, 0, -0.8), 1.45, 0.075 }, { Zk.tails[2], V3(0.9, 0, -0.4), 1.2, 0.06 }, { Zk.tails[3], V3(-0.5, 0, -0.85), 1.3, 0.07 } }
	local rbs = {}
	for i, d in defs do
		if st.lite and i > 1 then break end
		table.insert(rbs, { c = cloth(st, N, d[3] / 0.8, rgb(225, 205, 160)), root = d[1], dir = d[2].Unit, len = d[3], hw = d[4],
			sd = i * 11.1 + st.seed, f = 5.5 + i * 0.8, windK = 1.7 })
	end
	src(st, "SoulFire", { tex = M.TX.FireAnime, fb4 = true, rate = 10, life = { 0.4, 0.6 }, size = NS({ { 0, 0.12 }, { 0.3, 0.28 }, { 1, 0.05 } }),
		speed = { 0.1, 0.3 }, drag = 1.5, acc = V3(0, 2.6, 0), col = CS({ { 0, rgb(230, 255, 220) }, { 0.4, CURSE }, { 1, CURSE_D } }),
		tr = NS({ { 0, 0.15 }, { 0.6, 0.25 }, { 1, 1 } }), le = 1, z = 0.4, rot = { -20, 20 }, rs = { -50, 50 } }, zl(Zk.glow, 0.6))
	src(st, "Drift", { tex = M.TX.Dust, grid = true, rate = 11, life = { 1.0, 1.5 }, size = NS({ { 0, 0.05 }, { 0.2, 0.1 }, { 1, 0.04 } }), speed = { 0.1, 0.3 },
		drag = 0.7, acc = V3(-2.2, -0.45, 0), rs = { -120, 120 }, col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
		le = 0, z = 0.1 }, zl(Zk.blade, 0.9))
	st.upd = function(st, t)
		for _, r in rbs do flutter(st, r.c, r, t, N) end
		flickNeon(eyes, t, CURSE_D, rgb(200, 255, 190), 1.2)
		flickNeon(glow, t, rgb(40, 170, 70), rgb(150, 255, 150), 0.8)
		L.Brightness = 0.6 + 1.3 * fl(t, st.seed + 2, 1.3)
	end
end
---------------------------------------------------------------- HONEYHUNTER
local function honeyEdge(zs) -- zs студы стенда → xmin, xmax (студы)
	local E = Z.Honey.edge
	local zn = zs / 3
	if zn <= E[1][1] then return E[1][2] * 3, E[1][3] * 3 end
	for i = 1, #E - 1 do
		if zn <= E[i + 1][1] then local a = (zn - E[i][1]) / (E[i + 1][1] - E[i][1]); return (E[i][2] + (E[i + 1][2] - E[i][2]) * a) * 3, (E[i][3] + (E[i + 1][3] - E[i][3]) * a) * 3 end
	end
	return E[#E][2] * 3, E[#E][3] * 3
end
local function bodyPart(st, props)
	local p = inst("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
		Color = rgb(215, 120, 12), Transparency = 1, Size = V3(0.1, 0.1, 0.1) }, st.f)
	for k, v in props do p[k] = v end
	return p
end
-- H5 «Медовые подтёки»: по плоскостям клинка ползут 3D-подтёки мёда (капля-голова + тянущийся хвост), направление — проекция
-- мировой гравитации на клинок, скорость тягучая (останавливается и снова ползёт по шуму); у края клинка подтёк замирает и впитывается.
-- Каждый подтёк живёт своё случайное время. Вокруг клинка лениво кружат 2 пчелы, соты тёпло мерцают.
VARS.H5 = function(st)
	local Zk = Z.Honey
	local comb, gem = neon(st, { "Glow" }), neon(st, { "Gem", "Drop_Glow" })
	local L = light(st, V3(0, 0.2, 0.4), HONEY, 6)
	local riv = {}
	local function spawn(r, t)
		local z = 0.15 + rng:NextNumber() * 1.45
		local x0, x1 = honeyEdge(z)
		r.s = V3(x0 + (x1 - x0) * (0.2 + 0.6 * rng:NextNumber()), (rng:NextNumber() < 0.6 and 1 or -1) * Zk.face, z)
		r.h = r.s; r.age = 0; r.life = 2.6 + rng:NextNumber() * 2.4; r.v = 0.1 + rng:NextNumber() * 0.12; r.sd = rng:NextNumber() * 100
		r.w = 0.075 + rng:NextNumber() * 0.035; r.stuck = false
	end
	for i = 1, (st.lite and 2 or 6) do
		local r = { tail = bodyPart(st, { Name = "MI_HoneyTail", Shape = Enum.PartType.Cylinder }), head = bodyPart(st, { Name = "MI_HoneyHead", Shape = Enum.PartType.Ball }) }
		r.tp, r.hp = pin(st, Vector3.zero, r.tail), pin(st, Vector3.zero, r.head)
		spawn(r, 0); r.age = rng:NextNumber() * r.life * 0.8
		r.h = r.s
		table.insert(riv, r)
	end
	local glint = freeSrc(st, "HoneyGlint", { tex = M.TX.Star4, life = { 0.18, 0.3 }, size = tw(0.15), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, HONEY_L } }), le = 1, z = 0.6 })
	local bees = {}
	for i = 1, (st.lite and 1 or 2) do table.insert(bees, { b = bee(st, 0.42), ph = rng:NextNumber() * TAU, w = 1.1 + 0.4 * i, sd = i * 31 + st.seed, R = 0.55 + 0.15 * i }) end
	local pollen = freeSrc(st, "Pollen", { tex = M.TX.Glow, life = { 0.8, 1.2 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.02, 0.1 }, acc = V3(0, -0.3, 0),
		col = ColorSequence.new(HONEY_L), le = 0.8, z = 0.3 })
	local pacc = 0
	st.upd = function(st, t, dt)
		local g = down(st)
		local gp = V3(g.X, 0, g.Z)
		local mag = gp.Magnitude
		local dir = mag > 1e-3 and gp.Unit or V3(0, 0, -1)
		for _, r in riv do
			r.age += dt
			if r.age > r.life then spawn(r, t) end
			if not r.stuck then
				local go = math.clamp(0.35 + 1.2 * math.noise(t * 0.9, r.sd, 0.4), 0.05, 1.2) -- тягуче: замирает и снова ползёт
				local nh = r.h + dir * (r.v * go * (0.3 + 0.7 * mag) * dt)
				local x0, x1 = honeyEdge(nh.Z)
				if nh.Z < 0.05 or nh.Z > 1.85 or nh.X < x0 + 0.02 or nh.X > x1 - 0.02 then r.stuck = true else r.h = nh end
			end
			local fin = sm((r.age - (r.life - 0.7)) / 0.7) -- впитывается
			local born = sm(r.age / 0.35)
			local len = (r.h - r.s).Magnitude
			local w = r.w * born
			r.head.Size = V3(w * 1.45, w * 1.45, w * 1.45) * st.k
			r.hp.rel = CFrame.new(r.h * st.k)
			if len > 0.01 then
				local mid = (r.s + r.h) / 2
				r.tail.Size = V3(len, w, w) * st.k
				r.tp.rel = CFrame.lookAt(mid * st.k, r.h * st.k) * CFrame.Angles(0, math.pi / 2, 0)
				r.tail.Transparency = 0.08 + 0.92 * fin
			else
				r.tail.Transparency = 1
			end
			r.head.Transparency = 0.05 + 0.95 * fin
			if fin < 0.5 and rng:NextNumber() < dt * 1.2 then emitAt(st, glint, r.h + V3(0, (r.h.Y > 0 and 0.03 or -0.03), 0), 1) end
		end
		for _, b in bees do
			local a = t * b.w + b.ph + 0.6 * math.noise(t * 0.5, b.sd, 0)
			local z = 0.75 + 0.55 * math.sin(t * 0.37 + b.sd) + 0.2 * math.noise(t * 0.8, b.sd, 2)
			local pos = V3(math.cos(a) * b.R, math.sin(a) * b.R * 0.8, z) + V3(0, 0, 0.08 * math.sin(t * 9 + b.sd))
			b.b.set(pos, t)
			pacc += dt * 2.5
			if pacc >= 1 then pacc -= 1; emitAt(st, pollen, pos, 1) end
		end
		flickNeon(comb, t, rgb(230, 130, 10), rgb(255, 215, 90), 0.5)
		flickNeon(gem, t, rgb(230, 130, 10), rgb(255, 230, 120), 0.7)
		L.Brightness = 0.6 + 0.9 * fl(t, st.seed + 1, 0.6)
	end
end
-- H6 «Сочащиеся соты»: из сот постоянно выступает мёд — тягучие глянцевые капли медленно сползают по мировой гравитации и
-- вытягиваются; отдельные ячейки сот сами по себе вспыхивают тёплым светом; 3 пчелы снуют у сот короткими перелётами (каждая своим ритмом).
VARS.H6 = function(st)
	local Zk = Z.Honey
	local comb, gem = neon(st, { "Glow" }), neon(st, { "Gem", "Drop_Glow" })
	local L = light(st, V3(0, 0.2, 0), HONEY, 6)
	local combZ = {}
	for _, z in Zk.comb do if z[3] > -0.4 then table.insert(combZ, z) end end
	src(st, "Ooze", { tex = M.TX.HoneyDrop, rate = 7, life = { 1.8, 2.6 }, size = NS({ { 0, 0 }, { 0.2, 0.14 }, { 0.85, 0.12 }, { 1, 0 } }), speed = { 0, 0.04 },
		drag = 2.5, acc = V3(0, -0.55, 0), squash = NS({ { 0, 0 }, { 0.3, -0.1 }, { 1, -0.7 } }), rot = { 0, 0 }, rs = { 0, 0 },
		col = ColorSequence.new(WHITE), tr = NS({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), le = 0.15, z = 0.5 }, zl(combZ, 1.2))
	src(st, "Cell", { tex = M.TX.Hex, rate = 9, life = { 0.9, 1.4 }, size = NS({ { 0, 0 }, { 0.3, 0.2 }, { 0.7, 0.2 }, { 1, 0 } }), speed = { 0, 0 },
		rot = { 0, 0 }, rs = { 0, 0 }, col = CS({ { 0, HONEY_L }, { 1, HONEY } }), tr = NS({ { 0, 0.2 }, { 1, 0.5 } }), le = 0.9, z = 0.45, locked = true },
		zl(Zk.comb, 1))
	local bees = {}
	for i = 1, (st.lite and 1 or 3) do
		table.insert(bees, { b = bee(st, 0.36), pos = V3(0.4 * (i - 2), 0.4, 0.3 * i), tgt = V3(0, 0.4, 0.5), next = 0, sd = i * 19 + st.seed })
	end
	local pollen = freeSrc(st, "Pollen", { tex = M.TX.Glow, life = { 0.6, 1.0 }, size = NS({ { 0, 0.05 }, { 1, 0 } }), speed = { 0.02, 0.1 }, acc = V3(0, -0.3, 0),
		col = ColorSequence.new(HONEY_L), le = 0.8, z = 0.3 })
	st.upd = function(st, t, dt)
		for _, b in bees do
			if t >= b.next then -- новая точка у сот: короткий перелёт
				local a = rng:NextNumber() * TAU
				b.tgt = V3(math.cos(a) * (0.3 + 0.35 * rng:NextNumber()), math.sin(a) * (0.3 + 0.3 * rng:NextNumber()), -0.6 + rng:NextNumber() * 1.9)
				b.next = t + 0.45 + rng:NextNumber() * 0.9
			end
			b.pos = b.pos:Lerp(b.tgt, 1 - math.exp(-dt * 5))
			local jit = V3(math.noise(t * 4, b.sd, 0), math.noise(t * 4, b.sd, 3), math.noise(t * 4, b.sd, 6)) * 0.08
			b.b.set(b.pos + jit, t)
			if rng:NextNumber() < dt * 2 then emitAt(st, pollen, b.pos, 1) end
		end
		flickNeon(comb, t, rgb(220, 120, 10), rgb(255, 210, 80), 0.8)
		flickNeon(gem, t, rgb(230, 130, 10), rgb(255, 230, 120), 1)
		L.Brightness = 0.6 + 0.9 * fl(t, st.seed + 1, 0.9)
	end
end
---------------------------------------------------------------- GARGOYLE
local LAVA_CS = CS({ { 0, LAVA_Y }, { 0.35, LAVA_O }, { 1, LAVA_R } })
-- G5 «Тлеющие трещины»: в жиле клинка и рунах рукояти лава тлеет пятнами — каждое пятно само загорается и гаснет (неравномерно),
-- Neon-жила мерцает шумом; из жилы поднимаются искры жара, с камня постоянно осыпается серая пыль.
VARS.G5 = function(st)
	local Zk = Z.Garg
	local glow, wings, eyes = neon(st, { "Glow" }), neon(st, { "WingU_Glow", "WingD_Glow" }), neon(st, { "Eyes" })
	local L = light(st, V3(-0.16, 0.2, 0.7), LAVA_O, 7)
	src(st, "LavaSpot", { tex = M.TX.Glow, rate = 20, life = { 0.5, 1.1 }, size = NS({ { 0, 0 }, { 0.3, 0.24, 0.06 }, { 0.7, 0.18 }, { 1, 0 } }), speed = { 0, 0 },
		col = LAVA_CS, tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), le = 1, z = 0.4, locked = true }, zl(Zk.glow, 0.9))
	src(st, "HeatSpark", { tex = M.TX.Glow, rate = 8, life = { 0.6, 1.0 }, size = NS({ { 0, 0.07 }, { 1, 0 } }), speed = { 0.5, 1.2 }, drag = 1.2,
		acc = V3(0, 2.4, 0), col = CS({ { 0, LAVA_Y }, { 1, LAVA_O } }), le = 1, z = 0.4 }, zl(Zk.glow, 0.8))
	src(st, "StoneDust", { tex = M.TX.Dust, grid = true, rate = 9, life = { 1.0, 1.5 }, size = NS({ { 0, 0.16 }, { 1, 0.45 } }), speed = { 0.02, 0.1 },
		drag = 0.6, acc = V3(0, -1.6, 0), rs = { -40, 40 }, col = CS({ { 0, rgb(205, 200, 195) }, { 1, STONE } }), tr = NS({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
		le = 0.15, z = 0.1 }, zl(Zk.body, 0.9))
	st.upd = function(st, t)
		flickNeon(glow, t, rgb(180, 35, 10), rgb(255, 170, 60), 1.1)
		flickNeon(wings, t, rgb(180, 35, 10), rgb(255, 150, 50), 0.8)
		flickNeon(eyes, t, rgb(220, 60, 10), rgb(255, 220, 120), 1.5)
		L.Brightness = 0.6 + 1.6 * fl(t, st.seed, 1.4)
	end
end
-- G6 «Лава в жилах»: по жиле клинка текут светящиеся сгустки лавы — каждый своим ходом, туда и обратно, с остановками;
-- за ними тянется остывающий след; из жилы поднимаются струйки жара, от камня откалываются и падают крошки.
VARS.G6 = function(st)
	local Zk = Z.Garg
	local glow, wings, eyes = neon(st, { "Glow" }), neon(st, { "WingU_Glow", "WingD_Glow" }), neon(st, { "Eyes" })
	local L = light(st, V3(-0.16, 0.2, 0.7), LAVA_O, 7)
	local trail = freeSrc(st, "LavaTrail", { tex = M.TX.Glow, life = { 0.35, 0.5 }, size = NS({ { 0, 0.16 }, { 1, 0.02 } }), speed = { 0, 0 },
		col = CS({ { 0, LAVA_O }, { 1, LAVA_R } }), tr = NS({ { 0, 0.1 }, { 1, 0.8 } }), le = 1, z = 0.45 })
	local heads = {}
	for i = 1, (st.lite and 2 or 4) do
		table.insert(heads, { sp = sprite(st, V3(), M.TX.Glow, 0.26, LAVA_Y, 2.5), u = rng:NextNumber(), sd = i * 23 + st.seed,
			face = (i % 2 == 0) and -1 or 1, acc = rng:NextNumber() })
	end
	src(st, "Heat", { tex = M.TX.Dust, grid = true, rate = 5, life = { 1.0, 1.4 }, size = NS({ { 0, 0.1 }, { 1, 0.45 } }), speed = { 0.2, 0.4 }, drag = 0.6,
		acc = V3(0, 1.4, 0), col = CS({ { 0, LAVA_O }, { 1, rgb(80, 30, 20) } }), tr = NS({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }), le = 0.5, z = 0.1, rs = { -40, 40 } },
		zl(Zk.glow, 0.8))
	src(st, "Chip", { tex = M.TX.Chips, grid = true, rate = 4, life = { 0.8, 1.1 }, size = NS({ { 0, 0.2 }, { 1, 0.16 } }), speed = { 0.2, 0.5 },
		acc = V3(0, -6, 0), rs = { -300, 300 }, col = ColorSequence.new(rgb(170, 165, 160)), tr = NS({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), le = 0, li = 0, z = 0.1 },
		zl(Zk.body, 0.9))
	st.upd = function(st, t, dt)
		for _, h in heads do
			local v = 0.22 * math.noise(t * 0.35, h.sd, 0.5) * 2.2 -- скорость со знаком: течёт туда-обратно, замирает
			h.u = (h.u + v * dt) % 1
			local z = Zk.chanZ0 + (Zk.chanZ1 - Zk.chanZ0) * h.u
			local yf = 0.085 - 0.035 * h.u
			local pos = V3(Zk.chanX, h.face * yf, z)
			local f = fl(t, h.sd, 2)
			setSpr(st, h.sp, pos, 0.2 + 0.12 * f, 0.15 - 0.1 * f)
			if not st.lite then
				h.acc += dt * 12
				if h.acc >= 1 then h.acc -= 1; emitAt(st, trail, pos, 1) end
			end
		end
		flickNeon(glow, t, rgb(160, 30, 10), rgb(255, 130, 40), 0.6)
		flickNeon(wings, t, rgb(160, 30, 10), rgb(255, 130, 40), 0.7)
		flickNeon(eyes, t, rgb(220, 60, 10), rgb(255, 220, 120), 1.2)
		L.Brightness = 0.6 + 1.3 * fl(t, st.seed, 1)
	end
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicIdleFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicIdleFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, pins = {}, meshes = {}, restore = {}, t = 0,
		k = body.Size.Z / Z[knife].REFZ, seed = rng:NextNumber() * 100 }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	if st.upd then st.upd(st, t, dt) end
	local cf = st.body.CFrame
	for _, h in st.pins do h.p.CFrame = cf * h.rel end
	for _, s in st.srcs do for _, z in s.zones do z.p.CFrame = cf * z.rel end end
	if dt <= 0 then return end
	dt = math.min(dt, 0.1)
	for _, s in st.srcs do
		if s.rate > 0 then
			for i, z in s.zones do
				local x = s.rate * z.w / s.tot * dt * (s.gate and s.gate(i, t) or 1)
				local n = math.floor(x + rng:NextNumber())
				if n > 0 then z.e:Emit(n); s.cnt += n end
			end
		end
	end
end
-- замер по факту: средне живых частиц = Σ выпущено за T / T × средняя жизнь
function M.live(st, T)
	local n = 0
	for _, s in st.srcs do n += s.cnt / T * s.avg end
	return n
end
function M.resetCount(st) for _, s in st.srcs do s.cnt = 0 end end
function M.destroy(st)
	for p, c in st.restore do pcall(function() p.Color = c end) end
	for _, c in st.meshes do pcall(function() c.em:Destroy() end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_Idle_v1 (vfx-idle). Запуск: _G.MIDriver = require(show.PreviewDriver:Clone()); _G.MIDriver.start(show)
-- Остановка: _G.MIDriver.stop() (цвета Neon возвращаются). Атрибут TimeScale на стенде замедляет. Атрибут Lite на слоте = LOD.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
D.built = built
function D.start(show)
	D.stop()
	local M = require(show.MythicIdleFx:Clone())
	D.M = M
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MIVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local lite = slot:GetAttribute("Lite") == true
			local ok, st = pcall(M.build, body, var, { lite = lite })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = lite }) else warn("[MI] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			if not b.dead then
				local ok, err = pcall(b.M.step, b.st, t, dt)
				if not ok then warn("[MI] step " .. b.var .. ": " .. tostring(err)); b.dead = true end
			end
		end
	end))
end
-- замер живых частиц за T секунд по каждому варианту
function D.measure(T)
	for _, b in built do b.M.resetCount(b.st) end
	task.wait(T)
	local r = {}
	for _, b in built do table.insert(r, string.format("%s%s=%.0f", b.var, b.lite and "L" or "", b.M.live(b.st, T))) end
	return table.concat(r, " ")
end
function D.stop()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
]=====]
local TITLES = {
	O3 = "Дыхание Они", O4 = "Тлеющая маска",
	V5 = "Звёздный сток", V6 = "Спираль распада",
	M3 = "Ветхие бинты", M4 = "Нити и души",
	H5 = "Медовые подтёки", H6 = "Сочащиеся соты",
	G5 = "Тлеющие трещины", G6 = "Лава в жилах",
}
-- vfx-idle: скелет витрины Workspace.VFX_Showcase.Mythic_Idle_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_Idle_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_Idle_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(85, 470, -80)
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
part("Backdrop", Vector3.new(74, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(66, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic Idle v1 — «живое состояние» ножа: непрерывно, без цикла · Oni · Void · Mummy · Honeyhunter · Gargoyle")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", H = "Honeyhunter", G = "Gargoyle" }
local ORDER = { { "O", 3 }, { "V", 5 }, { "M", 3 }, { "H", 5 }, { "G", 5 } }
local slots = {}
local i = 0
for _, kv in ORDER do
	for v = kv[2], kv[2] + 1 do
		local id = kv[1] .. v
		table.insert(slots, { id, -31.5 + i * 7, "I-" .. NAMES[kv[1]] .. "-" .. (v - kv[2] + 1) .. "  " .. TITLES[id] }); i += 1
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, s in slots do
	local m = Instance.new("Model"); m.Name = "Slot" .. s[1]; m:SetAttribute("MIVariant", s[1])
	local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(knife:GetScale() * 3)
	for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p:Destroy() end end -- копия стенда: без зелёных гизмо Attachment
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], -2.7, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m), s[3])
	m.Parent = show
end
if MODULE_SRC then
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicIdleFx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
