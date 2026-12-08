-- vfx-mythicB2: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicB_v2 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicB2Fx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py).
-- Запуск эффектов: _G.MB2Driver = require(workspace.VFX_Showcase.MythicB_v2.PreviewDriver:Clone()); _G.MB2Driver.start(workspace.VFX_Showcase.MythicB_v2)
local MODULE_SRC = [=====[--!nocheck
-- MythicB2Fx v1 (vfx-mythicB2, 25.11.2026): НОВЫЕ Mythic-эффекты Hunter «Honeyhunter» и RoyalStiletto «Gargoyle».
-- Заменяют отклонённые H1/H2 и G1/G2 из MythicBFx. В игре НЕ включён.
--   Honeyhunter — МЕДОВЫЙ НАЛИВ: клинок — сосуд/соты, которые НАПОЛНЯЮТСЯ светящимся мёдом от гарды к острию;
--                 на острие собирается и срывается тягучая капля; одна крупная пчела-страж (крылья машут) охраняет мёд.
--                 Техника: SurfaceGui на гранях клинка (уровень/ячейки), CanvasGroup-маска, Beam-нить, составной Billboard-пчела.
--     H3 «Медовый налив»  — сплошной уровень мёда в желобе клинка (мениск, пузырьки, сотовый узор), пчела сидит на сотах гарды.
--     H4 «Соты-хранилище» — клинок покрыт сотами, ячейки запечатываются мёдом одна за другой; пчела вылетает из улья
--                           на навершии и «заливает» фронт, переполнение стекает каплей с острия.
--   Gargoyle    — ОЖИВАНИЕ (цикл): статуя → загораются глаза → каменная корка трескается и осыпается → светятся руны → снова камень.
--     G3 «Пробуждение»    — корка-клон всего ножа (Slate), трещины-молнии (Beam) бегут от глаз, взрыв каменных осколков.
--     G4 «Живая горгулья» — КРЫЛЬЯ ГАРДЫ ОЖИВАЮТ И МАШУТ; каменные чешуйки слетают с клинка по одной, открывая руны.
-- API: st = build(body, "H3"|"H4"|"G3"|"G4", { lite, demo }); step(st, t, dt) каждый Heartbeat; destroy(st) (возвращает цвета
-- Neon-частей и положения крыльев); budget(st) = Σ rate × life (без выбросов — их см. st.burstEst).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Dust = id(74232493728813), Star4 = id(123734606274734), Glow = id(1075864321), SmokeSoft = id(14006773822), Ring = id(1084952073), Wisp = id(79070312260217),
	HoneyDrop = id(88671823612537), Hex = id(70994472356227),
	CellEmpty = id(80155597012030), CellFull = id(129087911216465), BeeR = id(110603364680154), BeeL = id(88477406536350),
	Wing = id(125363092140726), HexTile = id(116719967143480), Chips = id(91794570696858), Runes = id(87626857549167),
}
M.LITE = 0.35
M.DENS = 1.0
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()
local TAU = math.pi * 2
local function scaleNS(ns, m)
	local k = {}
	for _, p in ns.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * m, p.Envelope * m)) end
	return NumberSequence.new(k)
end
local function sm01(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function cl01(x) return math.clamp(x, 0, 1) end
-- ЗОНЫ (из MythicBFx, сняты EditableMesh): body-space, натуральный масштаб (Body.Size.Z = REFZ). Острие +Z, плоскость клинка XZ.
local Z = {
	Honeyhunter = { REFZ = 1.2659,
		Glow = {{-0.034,0.005,-0.549,0.020,0.201,0.020},{-0.019,0.001,-0.329,0.045,0.083,0.020},{0.022,-0.000,-0.328,0.040,0.082,0.020},{-0.089,-0.005,-0.085,0.026,0.100,0.027},{0.066,-0.030,-0.047,0.081,0.020,0.047},{0.071,0.030,-0.046,0.079,0.020,0.051},{0.001,0.027,-0.014,0.050,0.020,0.085},{-0.000,-0.027,-0.014,0.051,0.020,0.080},{-0.011,0.003,0.088,0.041,0.089,0.110},{0.006,-0.004,0.272,0.020,0.086,0.117}},
		Body = {{0.003,-0.002,-0.580,0.109,0.124,0.072},{-0.006,-0.001,-0.506,0.087,0.103,0.094},{0.000,-0.003,-0.375,0.093,0.099,0.114},{0.000,0.004,-0.257,0.087,0.102,0.122},{0.006,-0.006,-0.133,0.077,0.077,0.079},{-0.067,0.003,-0.096,0.082,0.079,0.061},{0.073,0.002,-0.083,0.087,0.077,0.063},{-0.077,0.002,-0.034,0.067,0.076,0.064},{0.001,-0.001,-0.032,0.061,0.078,0.072},{0.078,0.004,-0.025,0.076,0.074,0.058},{0.002,0.003,0.070,0.100,0.076,0.099},{0.005,0.005,0.180,0.115,0.072,0.129},{-0.000,0.001,0.332,0.127,0.072,0.147},{0.008,0.001,0.488,0.093,0.048,0.183}},
	},
	Gargoyle = { REFZ = 1.4041,
		Glow = {{-0.042,-0.022,-0.659,0.055,0.047,0.020},{-0.049,0.025,-0.659,0.059,0.035,0.020},{-0.081,-0.005,-0.659,0.034,0.061,0.020},{-0.050,-0.048,-0.130,0.075,0.020,0.068},{-0.053,0.045,-0.126,0.074,0.020,0.070},{-0.054,-0.003,0.091,0.020,0.089,0.096},{-0.054,-0.000,0.184,0.020,0.080,0.093},{-0.054,-0.002,0.277,0.020,0.073,0.099},{-0.055,0.001,0.383,0.020,0.062,0.109},{-0.054,-0.005,0.502,0.020,0.048,0.132}},
		Wings = {{-0.158,-0.001,-0.129,0.102,0.047,0.105},{-0.262,-0.001,-0.106,0.115,0.052,0.106},{0.052,-0.001,-0.129,0.110,0.048,0.099},{0.167,-0.001,-0.112,0.126,0.053,0.115}},
		Body = {{-0.051,0.008,-0.636,0.078,0.085,0.090},{-0.053,-0.015,-0.592,0.080,0.077,0.064},{-0.055,-0.007,-0.497,0.082,0.121,0.101},{-0.055,0.007,-0.401,0.086,0.101,0.084},{-0.060,-0.013,-0.299,0.088,0.104,0.106},{-0.056,0.004,-0.202,0.096,0.101,0.071},{-0.091,-0.009,-0.136,0.082,0.125,0.085},{0.018,-0.025,-0.085,0.101,0.081,0.111},{-0.052,0.020,-0.077,0.100,0.082,0.092},{0.059,0.007,-0.010,0.134,0.118,0.079},{-0.099,-0.001,0.015,0.080,0.096,0.097},{-0.030,-0.003,0.062,0.084,0.092,0.121},{-0.056,-0.003,0.230,0.056,0.066,0.203},{-0.054,-0.002,0.458,0.040,0.042,0.289}},
	},
}
M.ZONES = Z
local TIP = { Honeyhunter = V3(-0.004, 0, 0.633), Gargoyle = V3(-0.054, 0, 0.702) }
local KN = { H = "Honeyhunter", G = "Gargoyle" }
local function pick(st, list, cond, grow)
	local k, g = st.k, grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * k * g
			table.insert(zl, { cf = CFrame.new(r[1] * k, r[2] * k, r[3] * k), size = size, w = size.X * size.Z + size.Y * size.Z, z = r[3] * k, x = r[1] * k })
		end
	end
	return zl
end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end
local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	if o:IsA("Instance") then pcall(function() o.Archivable = false end) end
	o.Parent = parent
	return o
end
---------------------------------------------------------------- ЧАСТИЦЫ: зоны с ручным Emit (rate — частота, gate — множитель по фазе)
local function zoneList(st, name, o, zl)
	local sm = st.sm
	local s = { zones = {}, rate = (o.rate or 0) * M.DENS * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, gate = 1 }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MB2_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, sm),
			Transparency = o.tr or NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }), Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1] * sm, o.speed[2] * sm),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * sm, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0, Squash = o.squash or NumberSequence.new(0),
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.FacingCamera }, p)
		if o.grid then
			e.FlipbookLayout = o.grid == 4 and Enum.ParticleFlipbookLayout.Grid4x4 or Enum.ParticleFlipbookLayout.Grid2x2
			e.FlipbookMode = Enum.ParticleFlipbookMode.Loop; e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z, x = z.x })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
local function burst(s, n) -- выброс n частиц по зонам (с учётом LOD)
	local nz = #s.zones
	if nz == 0 then return end
	for _ = 1, math.max(1, math.floor(n * (s.lite and 0.4 or 1) + 0.5)) do s.zones[rng:NextInteger(1, nz)].e:Emit(1) end
end
local function emitAt(st, s, bodyPos, n) -- выброс из точки (зона 1 переносится в точку)
	local z = s.zones[1]; if not z then return end
	z.cf = CFrame.new(bodyPos); z.p.CFrame = st.body.CFrame * z.cf; z.e:Emit(n or 1)
end
local function dust(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Dust", { tex = M.TX.Dust, grid = 2, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = le or 0.7, z = 0.1 }, zl)
end
local function glints(st, k, zl, c, size)
	return zoneList(st, "Glint", { tex = M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.3), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, zl)
end
---------------------------------------------------------------- СПРАЙТЫ / ЛУЧИ / СВЕТ / ГРАНИ
local function follow(st, p, rel) local h = { p = p, rel = rel }; p.CFrame = st.body.CFrame * rel; table.insert(st.shells, h); return h end
-- точки без Attachment (у Attachment в Edit висят зелёные гизмо, закрывают эффект): невидимая микро-деталь, идущая за ножом
local function pt(st, pos)
	local p = inst("Part", { Name = "MB2_Pt", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V3(0.01, 0.01, 0.01) }, st.f)
	return follow(st, p, CFrame.new(pos))
end
local function movePt(st, h, pos) h.rel = CFrame.new(pos); h.p.CFrame = st.body.CFrame * h.rel end
local function sprite(st, img, size, col)
	local h = pt(st, Vector3.zero)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, nil)
	local l = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Image = img, ImageColor3 = col or WHITE }, g)
	g.Parent = h.p
	st.nSprites += 1
	return { h = h, st = st, g = g, l = l, s = size * st.k }
end
local function setSpr(sp, pos, sx, sy, tr, rot)
	movePt(sp.st, sp.h, pos)
	sp.g.Size = UDim2.fromScale(sp.s * sx, sp.s * (sy or sx))
	sp.l.ImageTransparency = tr or 0
	if rot then sp.l.Rotation = rot end
	sp.g.Enabled = (tr or 0) < 0.99
end
-- светящаяся «нить/трещина» без Attachment: тонкая Neon-деталь от A до B (body-space), shape = Block | Cylinder
local function rod(st, col, thick, shape, tr)
	local p = inst("Part", { Name = "MB2_Rod", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
		Color = col, Transparency = tr or 0, Shape = shape or Enum.PartType.Block, Size = V3(0.01, 0.01, 0.01) }, st.f)
	local R = { h = follow(st, p, CFrame.new()), p = p, th = thick }
	st.nBeams += 1
	function R.set(A, B, th, trn)
		local d = B - A
		local L = d.Magnitude
		if L < 1e-4 or (trn or 0) >= 0.99 then p.Transparency = 1; return end
		p.Transparency = trn or 0
		local t = (th or R.th) * st.k
		local cf = CFrame.lookAt((A + B) / 2, B, math.abs(d.Unit.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis)
		if p.Shape == Enum.PartType.Cylinder then cf *= CFrame.Angles(0, math.rad(90), 0); p.Size = V3(L, t, t) else p.Size = V3(t, t * 0.35, L) end
		R.h.rel = cf; p.CFrame = st.body.CFrame * cf
	end
	return R
end
local function light(st, pos, col, range)
	if st.lite then return nil end
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, pt(st, pos).p)
end
-- оболочка/корка: клон части ножа
local function clonePart(st, part, mat, col, tr, pad)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MB2_Clone_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = mat; p.Color = col; p.Transparency = tr; p.Archivable = false
	if p:IsA("MeshPart") then p.TextureID = "" end
	local pd = pad * st.k
	p.Size = part.Size + V3(pd, pd, pd)
	p.Parent = st.f
	return follow(st, p, st.body.CFrame:ToObjectSpace(part.CFrame))
end
-- грань клинка: тонкая невидимая пластина на стороне side (+1 = +Y, −1 = −Y) с SurfaceGui (Top).
-- Холст: u (X холста, 0→1) = от z+len/2 (к острию) до z−len/2 (к гарде); v (Y холста) = от x−w/2 к x+w/2 (side +1), зеркально для −1.
local PX = 1200
local function face(st, cx, cz, w, len, y, side, bright)
	local rel = CFrame.new(cx * st.k, side * y * st.k, cz * st.k) * (side < 0 and CFrame.Angles(0, 0, math.pi) or CFrame.identity)
	local p = inst("Part", { Name = "MB2_Face", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V3(w * st.k, 0.002, len * st.k) }, st.f)
	follow(st, p, rel)
	local g = inst("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(len * PX, w * PX),
		LightInfluence = 0, Brightness = bright or 1.6, AlwaysOnTop = false, ResetOnSpawn = false, MaxDistance = st.lite and 60 or 250 }, p)
	local F = { p = p, g = g, cx = cx, cz = cz, w = w, len = len, side = side, W = len * PX, H = w * PX }
	function F.uv(x, z) local u = (cz + len / 2 - z) / len; local v = (x - (cx - w / 2)) / w; if side < 0 then v = 1 - v end return u, v end
	return F
end
local function neon(st, name)
	local p = st.body:FindFirstChild(name)
	if p then st.restore[p] = st.restore[p] or { Color = p.Color, CFrame = st.body.CFrame:ToObjectSpace(p.CFrame) } end
	return p
end
local function down(st) return st.body.CFrame:VectorToObjectSpace(V3(0, -1, 0)) end
local function upd(st, fn) table.insert(st.upd, fn) end
-- Catmull-Rom по ключам {t, V3}
local function crPath(keys, t)
	local n = #keys
	if t <= keys[1][1] then return keys[1][2] end
	if t >= keys[n][1] then return keys[n][2] end
	local i = 1
	while keys[i + 1][1] < t do i += 1 end
	local p0 = keys[math.max(1, i - 1)][2]; local p1 = keys[i][2]; local p2 = keys[i + 1][2]; local p3 = keys[math.min(n, i + 2)][2]
	local u = (t - keys[i][1]) / (keys[i + 1][1] - keys[i][1])
	local u2, u3 = u * u, u * u * u
	return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
end
---------------------------------------------------------------- ПЧЕЛА-СТРАЖ: составной Billboard (тело + 2 крыла на шарнире), поворот по движению
local function guardBee(st, size)
	local h = pt(st, Vector3.zero)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, nil)
	local function wing(z, tr)
		local w = inst("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.9), Position = UDim2.fromScale(0.5, 0.4), ZIndex = z }, g)
		inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.5), Image = M.TX.Wing, ImageTransparency = tr, ZIndex = z }, w)
		return w
	end
	local wb = wing(1, 0.35)
	local body = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = M.TX.BeeR, ZIndex = 2 }, g)
	local wf = wing(3, 0.1)
	g.Parent = h.p
	st.nSprites += 1
	local B = { g = g, last = nil, right = true }
	function B.set(pos, t, flapAmp, tr)
		local wp = st.body.CFrame:PointToWorldSpace(pos)
		if B.last then
			local cam = workspace.CurrentCamera
			local d = (wp - B.last):Dot(cam and cam.CFrame.RightVector or Vector3.xAxis)
			if math.abs(d) > 0.002 * st.k then B.right = d > 0 end
		end
		B.last = wp
		movePt(st, h, pos)
		local s = B.right and 1 or -1
		body.Image = B.right and M.TX.BeeR or M.TX.BeeL
		local f = math.sin(t * 70)
		wb.Position = UDim2.fromScale(0.5 - 0.08 * s, 0.4); wf.Position = UDim2.fromScale(0.5 - 0.02 * s, 0.42)
		wb.Rotation = s * (-25 + flapAmp * f); wf.Rotation = s * (-5 + flapAmp * f)
		local bob = 1 + 0.03 * math.sin(t * 9)
		g.Size = UDim2.fromScale(size * st.k * bob, size * st.k * bob)
		body.ImageTransparency = tr; for _, w in { wb, wf } do w:FindFirstChildOfClass("ImageLabel").ImageTransparency = math.max(tr, w == wb and 0.35 or 0.1) end
		g.Enabled = tr < 0.99
	end
	return B
end
-- капля на острие: тягучая нить (Neon-цилиндр) + капля-спрайт: набухание → отрыв → падение по мировому «вниз»
local function tipDrop(st, P0, size, thick)
	local th = rod(st, rgb(255, 175, 30), thick, Enum.PartType.Cylinder, 0.1)
	local d = sprite(st, M.TX.HoneyDrop, size)
	local D = {}
	function D.set(g, f)
		local dn = down(st)
		if g <= 0 and f < 0 then th.set(P0, P0, 0, 1); setSpr(d, P0 * st.k, 0, 0, 1); return end
		if f < 0 then
			local L = 0.01 + 0.09 * g ^ 1.6
			th.set(P0 * st.k, (P0 + dn * L) * st.k, thick * (1 - 0.45 * g), 0.15)
			setSpr(d, (P0 + dn * (L + 0.012)) * st.k, 0.35 + 0.65 * sm01(g), 0.35 + 0.95 * sm01(g), 0)
		else
			local L = 0.1 + 0.5 * 2.6 * f * f
			th.set(P0 * st.k, (P0 + dn * math.max(0.01, 0.1 - f * 0.5)) * st.k, thick * 0.5, cl01(0.15 + f * 3))
			setSpr(d, (P0 + dn * (L + 0.012)) * st.k, 0.85, 1.4, sm01((f - 0.35) / 0.25))
		end
	end
	return D
end

local VARS = {}
---------------------------------------------------------------- HONEYHUNTER
local HONEY, AMBER, GOLDH, CREAM, DEEP = rgb(255, 185, 30), rgb(230, 120, 0), rgb(255, 225, 120), rgb(255, 245, 215), rgb(110, 50, 5)
local GOLD0 = rgb(255, 180, 30) -- исходный цвет Glow
-- H3 «Медовый налив»: в желобе клинка (обе грани) поднимается светящийся мёд: сотовый узор внутри, яркий мениск, пузырьки.
-- Соты гарды (Neon) разгораются с уровнем. Полный — с острия тянется и срывается капля, мёд уходит, цикл 5.4 с.
-- Пчела-страж сидит на сотах гарды, на полном взлетает к острию «проверить каплю» и возвращается.
VARS.H3 = function(st)
	local Zk = Z.Honeyhunter
	local T = 5.4
	local cx, z0, z1, w = -0.006, 0.035, 0.53, 0.05
	local len = z1 - z0
	local strips = {}
	for _, side in { 1, -1 } do
		local F = face(st, cx, (z0 + z1) / 2, w, len, 0.031, side, 1.7)
		local jar = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(70, 32, 6), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, F.g)
		inst("UICorner", { CornerRadius = UDim.new(0, F.H / 2) }, jar)
		inst("UIStroke", { Color = rgb(255, 205, 90), Thickness = 3, Transparency = 0.15 }, jar)
		local cg = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, F.g)
		inst("UICorner", { CornerRadius = UDim.new(0, F.H / 2) }, cg)
		local fill = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE,
			BorderSizePixel = 0, ClipsDescendants = true }, cg)
		inst("UIGradient", { Color = CS({ { 0, rgb(255, 240, 160) }, { 0.12, rgb(255, 200, 50) }, { 0.6, rgb(250, 160, 15) }, { 1, rgb(215, 100, 0) } }) }, fill)
		inst("UICorner", { CornerRadius = UDim.new(0, F.H / 2) }, fill)
		local fixed = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, F.W, 1, 0), BackgroundTransparency = 1 }, fill)
		inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = M.TX.HexTile, ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(F.H * 0.9, F.H * 0.9), ImageColor3 = rgb(255, 250, 210), ImageTransparency = 0.45 }, fixed)
		local bubbles = {}
		if not st.lite then
			for i = 1, 4 do
				bubbles[i] = inst("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(F.H * 0.32, F.H * 0.32),
					Image = M.TX.Glow, ImageColor3 = rgb(255, 250, 220), ImageTransparency = 0.2 }, fixed)
			end
		end
		local men = inst("Frame", { Size = UDim2.new(0, 7, 1, 0), BackgroundColor3 = rgb(255, 252, 230), BorderSizePixel = 0 }, fill)
		local menGlow = inst("Frame", { Size = UDim2.new(0, 26, 1, 0), BackgroundColor3 = rgb(255, 245, 190), BorderSizePixel = 0, BackgroundTransparency = 0 }, fill)
		inst("UIGradient", { Transparency = NS({ { 0, 0.1 }, { 1, 1 } }) }, menGlow)
		table.insert(strips, { F = F, fill = fill, men = men, bubbles = bubbles, fixed = fixed })
	end
	local comb = { neon(st, "Glow"), neon(st, "Drop_Glow") }
	local L = light(st, V3(cx, 0, 0.22), rgb(255, 170, 40), 1.6)
	local drop = tipDrop(st, TIP.Honeyhunter, 0.12, 0.04)
	local bee = guardBee(st, 0.22)
	local seat = V3(0.07, 0.075, -0.045)
	local bk = {
		{ 0, seat }, { 3.0, seat }, { 3.35, V3(0.12, 0.1, 0.25) }, { 3.7, V3(0.08, 0.09, 0.6) }, { 4.05, V3(0.06, 0.08, 0.66) },
		{ 4.4, V3(0.1, 0.06, 0.55) }, { 4.85, V3(0.2, 0.1, 0.2) }, { 5.2, V3(0.11, 0.09, 0.0) }, { 5.4, seat },
	}
	local men = zoneList(st, "MenGlint", { tex = M.TX.Star4, rate = 0, life = { 0.2, 0.3 }, size = tw(0.22), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, GOLDH } }),
		rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.4, locked = false }, { { cf = CFrame.new(), size = V3(0.02, 0.07, 0.01) * st.k, w = 1, z = 0, x = 0 } })
	local combG = glints(st, 1.2, pick(st, Zk.Glow, zIn(-0.1, 0.0), 0.9), GOLDH, 0.26)
	local menAcc = 0
	upd(st, function(t, dt)
		local ph = t % T
		local lv
		if ph < 0.3 then lv = 0
		elseif ph < 3.0 then local u = (ph - 0.3) / 2.7; lv = 1 - (1 - u) ^ 1.7 + 0.012 * math.sin(ph * 11) * (1 - u)
		elseif ph < 3.9 then lv = 1
		elseif ph < 4.9 then lv = 1 - sm01((ph - 3.9) / 1.0)
		else lv = 0 end
		lv = cl01(lv)
		for _, s in strips do
			s.fill.Size = UDim2.fromScale(lv, 1)
			s.fill.Visible = lv > 0.005
			s.men.BackgroundTransparency = (ph > 3.0 and ph < 3.9) and (0.1 + 0.3 * math.sin(ph * 20) ^ 2) or 0
			for i, b in s.bubbles do
				local bu = ((t * 0.28 + i * 0.27) % 1)
				local uAbs = 1 - bu * lv -- от гарды (u=1) к мениску
				b.Position = UDim2.new(uAbs, 0, 0.5 + 0.28 * math.sin(t * 3 + i * 2.1), 0)
				b.ImageTransparency = 0.25 + 0.6 * sm01((bu - 0.8) / 0.2)
				b.Visible = lv > 0.08
			end
		end
		-- мениск: блики на фронте мёда
		local zf = z0 + len * lv
		if ph > 0.3 and ph < 3.9 then
			menAcc += (dt or 0) * 7 * (st.lite and M.LITE or 1)
			if menAcc >= 1 then menAcc -= 1; emitAt(st, men, V3(cx + rng:NextNumber(-0.02, 0.02), 0.035 * (rng:NextNumber() < 0.5 and 1 or -1), zf) * st.k, 1) end
		end
		combG.gate = 0.25 + 1.5 * lv
		local c = DEEP:Lerp(GOLD0, 0.2 + 0.8 * lv)
		if ph > 3.0 and ph < 3.9 then c = c:Lerp(CREAM, 0.35 + 0.25 * math.sin(ph * 14)) end
		for _, p in comb do p.Color = c end
		if L then L.Brightness = 0.15 + 1.8 * lv end
		-- капля
		if ph < 3.0 then drop.set(0, -1)
		elseif ph < 4.0 then drop.set((ph - 3.0) / 1.0, -1)
		elseif ph < 4.8 then drop.set(1, ph - 4.0)
		else drop.set(0, -1) end
		-- пчела
		local sitting = ph < 3.0 or ph > 5.3
		local p = crPath(bk, ph)
		if sitting then p += V3(0, 0, 0.004 * math.sin(t * 2.3)) end
		bee.set(p * st.k, t, sitting and 8 or 38, 0)
	end)
	dust(st, 0.5, pick(st, Zk.Body), WHITE, GOLDH, AMBER, -0.03)
end
-- H4 «Соты-хранилище»: обе грани клинка покрыты сотами (пустые — тёмный янтарь с золотым ободком). Ячейки по одной
-- ЗАПЕЧАТЫВАЮТСЯ мёдом от гарды к острию (поп + блик), пчела-страж вылетает из улья на навершии и ведёт фронт,
-- переполнение тянется каплей с острия, потом мёд уходит сверху вниз, пчела возвращается в улей. Цикл 6 с.
local function bladeProfile(z) -- x0, x1 клинка Honeyhunter по замеру (EditableMesh)
	local P = { { 0.0, -0.063, 0.052 }, { 0.34, -0.067, 0.052 }, { 0.43, -0.062, 0.051 }, { 0.475, -0.049, 0.045 }, { 0.52, -0.033, 0.038 }, { 0.565, -0.017, 0.032 }, { 0.61, -0.001, 0.027 } }
	if z <= P[1][1] then return P[1][2], P[1][3] end
	for i = 1, #P - 1 do
		local a, b = P[i], P[i + 1]
		if z <= b[1] then local u = (z - a[1]) / (b[1] - a[1]); return a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u end
	end
	return -0.0, 0.02
end
VARS.H4 = function(st)
	local Zk = Z.Honeyhunter
	local T = 6.0
	local cx, z0, z1, w = -0.007, 0.03, 0.6, 0.124
	local len = z1 - z0
	local s = 0.055; local r = 0.46 * s
	local dx, dz = 1.5 * r, math.sqrt(3) * r
	local cells = {}
	local zmin, zmax = 1, -1
	for row = 0, 5 do
		local x = -0.044 + row * dx
		local col = 0
		while true do
			local z = z0 + 0.012 + col * dz + (row % 2 == 1 and dz / 2 or 0)
			if z > z1 - 0.012 then break end
			local a0, a1 = bladeProfile(z + 0.015)
			local b0, b1 = bladeProfile(z - 0.015)
			if x - r * 0.6 >= math.max(a0, b0) + 0.002 and x + r * 0.6 <= math.min(a1, b1) - 0.002 then
				table.insert(cells, { x = x, z = z }); zmin = math.min(zmin, z); zmax = math.max(zmax, z)
			end
			col += 1
		end
	end
	for _, c in cells do c.n = (c.z - zmin) / math.max(1e-3, zmax - zmin); c.tf = 0.35 + 2.9 * c.n + 0.04 * ((c.x * 997) % 1); c.td = 4.5 + 0.8 * (1 - c.n) end
	local faces = {}
	for _, side in { 1, -1 } do
		local F = face(st, cx, (z0 + z1) / 2, w, len, 0.031, side, 1.6)
		for _, c in cells do
			local u, v = F.uv(c.x, c.z)
			local l = inst("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(u, v),
				Size = UDim2.fromOffset(s * PX, s * PX), Image = M.TX.CellEmpty, ImageTransparency = 0.35 }, F.g)
			c[side] = l
		end
		table.insert(faces, F)
	end
	local comb = { neon(st, "Glow"), neon(st, "Drop_Glow") }
	local L = light(st, V3(cx, 0, 0.25), rgb(255, 170, 40), 1.6)
	local drop = tipDrop(st, TIP.Honeyhunter, 0.13, 0.045)
	local bee = guardBee(st, 0.22)
	local hive = V3(0.0, 0.07, -0.56)
	local seal = zoneList(st, "Seal", { tex = M.TX.Star4, rate = 0, life = { 0.18, 0.28 }, size = tw(0.2), speed = { 0, 0 }, col = CS({ { 0, WHITE }, { 1, GOLDH } }),
		rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.4, locked = false }, { { cf = CFrame.new(), size = V3(0.01, 0.01, 0.01) * st.k, w = 1, z = 0, x = 0 } })
	local drip = zoneList(st, "Drip", { tex = M.TX.HoneyDrop, rate = 2.2, life = { 0.9, 1.1 }, size = NS({ { 0, 0 }, { 0.35, 0.09 }, { 0.9, 0.08 }, { 1, 0 } }),
		squash = NS({ { 0, 0 }, { 0.35, 0.1 }, { 0.7, 0.9 }, { 1, 1.4 } }), speed = { 0, 0 }, acc = V3(0, -1.6, 0), drag = 0.4, rot = { 0, 0 }, rs = { 0, 0 },
		le = 0.3, z = 0.1, locked = false }, pick(st, Zk.Body, zIn(0.05, 0.4)))
	local lastPh = 0
	upd(st, function(t)
		local ph = t % T
		local filled = 0
		for _, c in cells do
			local a = ph - c.tf
			local full = a >= 0 and ph < c.td
			local sc, img, tr, col = 1, M.TX.CellEmpty, 0.45, rgb(150, 115, 80)
			if full then
				filled += 1
				img = M.TX.CellFull; tr = 0; col = WHITE
				if a < 0.22 then sc = 0.55 + 0.75 * math.sin(math.pi * 0.5 * a / 0.22) - 0.2 * sm01((a - 0.11) / 0.11) end
				if lastPh < c.tf and ph >= c.tf then emitAt(st, seal, V3(c.x, 0.04, c.z) * st.k, 1) end
			elseif ph >= c.td and ph < c.td + 0.25 then
				local u = (ph - c.td) / 0.25; img = M.TX.CellFull; tr = u; sc = 1 - 0.2 * u; col = WHITE
			end
			for _, side in { 1, -1 } do local l = c[side]; l.Image = img; l.ImageTransparency = tr; l.ImageColor3 = col; l.Size = UDim2.fromOffset(s * PX * sc, s * PX * sc) end
		end
		local lv = filled / math.max(1, #cells)
		for _, p in comb do p.Color = DEEP:Lerp(GOLD0, 0.25 + 0.75 * lv) end
		if L then L.Brightness = 0.15 + 1.8 * lv end
		drip.gate = (ph > 1.5 and ph < 4.6) and 1 or 0
		-- переполнение: капля с острия
		if ph < 3.3 then drop.set(0, -1)
		elseif ph < 4.4 then drop.set((ph - 3.3) / 1.1, -1)
		elseif ph < 5.2 then drop.set(1, ph - 4.4)
		else drop.set(0, -1) end
		-- пчела: улей → ведёт фронт заливки → облёт острия → улей
		local p, tr, amp = hive, 0, 38
		if ph < 0.35 then p = hive:Lerp(V3(0.06, 0.09, -0.3), sm01(ph / 0.35)); tr = 1 - sm01(ph / 0.15)
		elseif ph < 3.3 then
			local u = cl01((ph - 0.35) / 2.9)
			local zf = zmin + (zmax - zmin) * u
			p = V3(0.055 * math.sin(t * 5.5) - 0.005, 0.085, zf + 0.02)
			if ph < 0.6 then p = V3(0.06, 0.09, -0.3):Lerp(p, sm01((ph - 0.35) / 0.25)) end
		elseif ph < 4.6 then
			local a = (ph - 3.3) / 1.3 * TAU
			p = TIP.Honeyhunter + V3(0.09 * math.cos(a), 0.08 + 0.02 * math.sin(a), -0.05 + 0.06 * math.sin(a))
		elseif ph < 5.7 then
			p = crPath({ { 4.6, TIP.Honeyhunter + V3(0.09, 0.08, -0.05) }, { 5.0, V3(0.14, 0.1, 0.2) }, { 5.4, V3(0.1, 0.1, -0.35) }, { 5.7, hive } }, ph)
			tr = sm01((ph - 5.55) / 0.15)
		else tr = 1 end
		bee.set(p * st.k, t, amp, tr)
		lastPh = ph
	end)
	glints(st, 0.6, pick(st, Zk.Glow, zIn(-0.1, 0.0), 0.9), GOLDH, 0.24)
	dust(st, 0.5, pick(st, Zk.Body), WHITE, CREAM, HONEY, 0.02)
end
---------------------------------------------------------------- GARGOYLE
local STONE, STONED = rgb(150, 156, 172), rgb(78, 82, 100)
local CRUST = rgb(158, 150, 138)
local DORM = rgb(70, 72, 82)
local CRIM, HOTW, EYE = rgb(255, 42, 60), rgb(255, 215, 180), rgb(255, 70, 40)
local EYES = { V3(-0.005, 0.066, -0.005), V3(-0.005, -0.066, -0.005) }
local function bladeY(z) -- полутолщина клинка Gargoyle по замеру
	if z < 0.08 then return 0.056 end
	return 0.034 - 0.024 * cl01((z - 0.1) / 0.58)
end
-- глаза: 2 вспышки-звезды + ореол на каждой стороне + Neon Eyes + свет
local function eyeRig(st)
	local E = { spr = {} }
	for _, p in EYES do
		table.insert(E.spr, { g = sprite(st, M.TX.Wisp, 0.18, EYE), s = sprite(st, M.TX.Star4, 0.12, rgb(255, 230, 200)), p = p })
	end
	E.part = neon(st, "Eyes")
	E.L = light(st, V3(-0.005, 0, -0.005), rgb(255, 60, 40), 1.6)
	function E.set(v, t) -- v 0..1 (+ всплеск >1)
		for i, e in E.spr do
			setSpr(e.g, e.p * st.k, 0.6 + 0.6 * math.min(v, 1.4), nil, 1 - 0.85 * math.min(v, 1))
			setSpr(e.s, e.p * st.k, math.max(0, v - 0.6) * 1.6, 0.35 * math.max(0, v - 0.6) * 1.6, 1 - cl01((v - 0.6) * 2), (t * 40 + i * 45) % 360)
		end
		if E.part then E.part.Color = DORM:Lerp(EYE, cl01(v)) end
		if E.L then E.L.Brightness = 2.6 * math.min(v, 1.3) end
	end
	return E
end
-- полосы рун на клинке: 3 сегмента на каждой стороне (клинок сужается), глифы из атласа 4×4
local function runeStrips(st, under)
	local R = { glyphs = {} }
	local segs = { { 0.09, 0.27 }, { 0.27, 0.45 }, { 0.45, 0.64 } }
	for _, side in { 1, -1 } do
		for si, sg in segs do
			local cz = (sg[1] + sg[2]) / 2
			local F = face(st, -0.054, cz, 0.06, sg[2] - sg[1], bladeY(cz) + 0.006 + (under and 0 or 0.001), side, 2.2)
			local nG = 2
			for j = 1, nG do
				local z = sg[1] + (j - 0.5) * (sg[2] - sg[1]) / nG
				local sz = 0.056 - 0.02 * (z - 0.09) / 0.55
				local u, v = F.uv(-0.054, z)
				local cell = (si * 3 + j * 5 + (side > 0 and 0 or 7)) % 16
				local l = inst("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(u, v), Rotation = 90,
					Size = UDim2.fromOffset(sz * PX, sz * PX), Image = M.TX.Runes, ImageRectOffset = Vector2.new((cell % 4) * 256, math.floor(cell / 4) * 256),
					ImageRectSize = Vector2.new(256, 256), ImageColor3 = CRIM, ImageTransparency = 1 }, F.g)
				table.insert(R.glyphs, { l = l, z = z, n = (z - 0.09) / 0.55, sz = sz, ph = rng:NextNumber() * TAU })
			end
		end
	end
	return R
end
local function glyphSet(g, on, t, pop)
	-- on: 0 выкл, 1 горит; pop 0..1 — всплеск появления
	local fl = 0.85 + 0.15 * math.sin(t * 7 + g.ph)
	g.l.ImageTransparency = 1 - on * fl
	g.l.ImageColor3 = rgb(255, 150, 110):Lerp(WHITE, 0.35 + 0.65 * (pop or 0) + 0.2 * math.sin(t * 3 + g.ph))
	local sc = 1 + 0.7 * (pop or 0)
	g.l.Size = UDim2.fromOffset(g.sz * PX * sc, g.sz * PX * sc)
end
local function hotNeon(st)
	local l = {}
	for _, n in { "Glow", "WingU_Glow", "WingD_Glow" } do local p = neon(st, n); if p then table.insert(l, p) end end
	return l
end
-- G3 «Пробуждение»: весь нож — каменная статуя (корка-клон Slate). Загораются глаза → от глаз по корке бегут
-- раскалённые трещины (Beam-молнии), корка дрожит → ВЗРЫВ: корка осыпается каменными осколками и пылью, под ней — живой
-- нож: багровые трещины горят, по клинку каскадом вспыхивают руны, поднимаются руны-искры. Потом руны стынут от острия к
-- гарде, корка нарастает обратно, глаза гаснут последними. Цикл 7 с.
VARS.G3 = function(st)
	local Zk = Z.Gargoyle
	local T = 7.0
	local crust = {}
	for _, n in { "Body", "WingU", "WingD" } do
		local p = n == "Body" and st.body or st.body:FindFirstChild(n)
		if p then table.insert(crust, clonePart(st, p, Enum.Material.Slate, CRUST, 0, 0.007)) end
	end
	local hot = hotNeon(st)
	local E = eyeRig(st)
	local R = runeStrips(st)
	-- трещины: пути (x, z) от глаз; y = поверхность корки
	local paths = {
		{ { -0.02, 0.0 }, { -0.05, 0.08 }, { -0.064, 0.2 }, { -0.046, 0.33 }, { -0.06, 0.47 }, { -0.054, 0.64 } },
		{ { 0.0, -0.03 }, { 0.08, -0.1 }, { 0.16, -0.125 }, { 0.245, -0.1 } },
		{ { -0.07, -0.03 }, { -0.16, -0.1 }, { -0.25, -0.13 }, { -0.33, -0.1 } },
		{ { -0.045, -0.08 }, { -0.062, -0.25 }, { -0.044, -0.42 }, { -0.058, -0.62 } },
	}
	local cracks = {}
	for pi, path in paths do
		if not st.lite or pi == 1 then
			for _, side in { 1, -1 } do
				for j = 1, #path - 1 do
					local function y(z) return (pi == 2 or pi == 3) and 0.03 or (pi == 4 and 0.062 or bladeY(z) + 0.012) end
					local A = V3(path[j][1], side * y(path[j][2]), path[j][2]) * st.k
					local B = V3(path[j + 1][1], side * y(path[j + 1][2]), path[j + 1][2]) * st.k
					table.insert(cracks, { A = A, B = B, u0 = (j - 1) / (#path - 1), u1 = j / (#path - 1), r = rod(st, HOTW, 0.012) })
				end
			end
		end
	end
	local chips = zoneList(st, "Chips", { tex = M.TX.Chips, grid = 2, rate = 0, life = { 0.8, 1.1 }, size = POP(0.13), speed = { 0.5, 0.9 }, drag = 0.6,
		acc = V3(0, -2.4, 0), rot = { 0, 360 }, rs = { -260, 260 }, le = 0, z = 0.1, locked = false, style = SURF }, pick(st, Zk.Body, nil, 0.9))
	chips.lite = st.lite
	local puff = zoneList(st, "Puff", { tex = M.TX.SmokeSoft, rate = 0, life = { 0.7, 1.0 }, size = NS({ { 0, 0.15 }, { 1, 0.45 } }), speed = { 0.1, 0.25 }, drag = 1.2,
		tr = NS({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }), col = ColorSequence.new(rgb(170, 175, 190)), le = 0, z = 0, locked = false }, pick(st, Zk.Body, zIn(-0.2, 0.3)))
	puff.lite = st.lite
	local ring = zoneList(st, "Ring", { tex = M.TX.Ring, rate = 0, life = { 0.4, 0.4 }, size = NS({ { 0, 0.1 }, { 1, 1.3 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.05 }, { 0.6, 0.5 }, { 1, 1 } }), col = CS({ { 0, HOTW }, { 1, CRIM } }), le = 1, z = 0.4 }, { { cf = CFrame.new(-0.005 * st.k, 0, 0), size = V3(0.01, 0.01, 0.01) * st.k, w = 1, z = 0, x = 0 } })
	local crumbs = zoneList(st, "Crumbs", { tex = M.TX.Chips, grid = 2, rate = 7, life = { 0.5, 0.8 }, size = POP(0.07), speed = { 0.02, 0.08 }, acc = V3(0, -2, 0),
		rot = { 0, 360 }, rs = { -200, 200 }, le = 0, z = 0.1, locked = false, style = SURF }, pick(st, Zk.Body))
	local runeP = zoneList(st, "RuneP", { tex = M.TX.Runes, grid = 4, rate = 4, life = { 0.8, 1.1 }, size = NS({ { 0, 0 }, { 0.2, 0.11 }, { 1, 0.07 } }), speed = { 0.03, 0.06 },
		acc = V3(0, 0.3, 0), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, HOTW }, { 1, CRIM } }), rot = { -15, 15 }, rs = { 0, 0 }, le = 1, z = 0.35, locked = false },
		pick(st, Zk.Glow, zGE(0.05)))
	local embers = zoneList(st, "Embers", { tex = M.TX.Wisp, rate = 5, life = { 0.6, 0.9 }, size = tw(0.07), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 220, 180) }, { 1, CRIM } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, pick(st, Zk.Glow))
	local grey = dust(st, 0.8, pick(st, Zk.Body), rgb(215, 220, 235), STONE, STONED, -0.12, 0.05)
	local lastPh = 0
	upd(st, function(t)
		local ph = t % T
		local function at(x) return lastPh < x and ph >= x end
		-- глаза
		local ev = 0
		if ph >= 1.4 and ph < 6.3 then ev = sm01((ph - 1.4) / 0.25) + 0.5 * math.exp(-((ph - 1.55) / 0.1) ^ 2) + 0.4 * math.exp(-((ph - 2.6) / 0.08) ^ 2)
		elseif ph >= 6.3 and ph < 6.7 then ev = 1 - sm01((ph - 6.3) / 0.4) end
		E.set(ev, t)
		-- трещины
		local cu = cl01((ph - 1.8) / 0.8)
		for _, c in cracks do
			local u = cl01((cu - c.u0) / (c.u1 - c.u0))
			c.r.set(c.A, c.A:Lerp(c.B, u), 0.011 + 0.004 * math.sin(t * 40), (u > 0 and ph < 2.6) and 0 or 1)
			c.r.p.Color = HOTW:Lerp(rgb(255, 120, 60), 0.5 + 0.5 * math.sin(t * 23))
		end
		-- корка: камень → дрожь → взрыв → нарастание
		local ctr = 0
		if ph >= 2.6 and ph < 5.7 then ctr = 1 elseif ph >= 5.7 and ph < 6.4 then ctr = 1 - sm01((ph - 5.7) / 0.7) end
		local shake = (ph > 1.9 and ph < 2.6) and (ph - 1.9) / 0.7 or 0
		for _, h in crust do
			h.p.Transparency = ctr
			local j = shake * 0.006
			h.p.CFrame = st.body.CFrame * h.rel * CFrame.Angles(rng:NextNumber(-j, j), rng:NextNumber(-j, j), rng:NextNumber(-j, j))
		end
		if at(2.6) then burst(chips, 18); burst(puff, 7); burst(ring, 1) end
		crumbs.gate = shake > 0 and 1 or 0
		-- живой нож: Neon горит
		local life = 0
		if ph >= 2.6 and ph < 5.0 then life = 1 elseif ph >= 5.0 and ph < 5.9 then life = 1 - sm01((ph - 5.0) / 0.9) elseif ph >= 2.2 and ph < 2.6 then life = 0.3 * (ph - 2.2) / 0.4 end
		local pulse = 0.5 + 0.5 * math.sin(t * 5)
		for _, p in hot do p.Color = DORM:Lerp(CRIM:Lerp(HOTW, 0.05 + 0.25 * pulse + 0.6 * math.exp(-((ph - 2.65) / 0.12) ^ 2)), life) end
		-- руны: каскад от гарды (2.65+), стынут от острия (5.0+)
		for _, g in R.glyphs do
			local ton = 2.65 + 0.5 * g.n
			local toff = 5.0 + 0.7 * (1 - g.n)
			if ph >= ton and ph < toff then glyphSet(g, 1, t, math.exp(-((ph - ton) / 0.1) ^ 2))
			elseif ph >= toff and ph < toff + 0.4 then
				local u = (ph - toff) / 0.4
				glyphSet(g, 1 - u, t, 0); g.l.ImageColor3 = CRIM:Lerp(STONE, u)
			else g.l.ImageTransparency = 1 end
		end
		runeP.gate = (ph > 2.7 and ph < 5.0) and 1 or 0
		embers.gate = (ph > 2.6 and ph < 5.2) and 1 or 0
		grey.gate = (ph < 1.8 or ph > 5.0) and 1 or 0.2
		lastPh = ph
	end)
end
-- G4 «Живая горгулья»: клинок покрыт каменными чешуйками, крылья гарды — в каменной корке, трещины погасли.
-- Загораются глаза → крылья вздрагивают, корка крыльев лопается → КРЫЛЬЯ МАШУТ (3 сильных взмаха), чешуйки слетают
-- с клинка по одной от гарды к острию, под каждой вспыхивает руна → нож живёт (крылья медленно машут, руны дышат, угольки
-- с крыльев) → крылья складываются, чешуйки прилетают обратно от острия к гарде, корка крыльев нарастает, глаза гаснут. Цикл 7.4 с.
VARS.G4 = function(st)
	local Zk = Z.Gargoyle
	local T = 7.4
	local hot = hotNeon(st)
	local E = eyeRig(st)
	local R = runeStrips(st, true)
	-- крылья: части + шарниры (ось = Z ножа)
	local wings = {}
	for _, wd in { { "WingU", V3(-0.004, 0, -0.117), 1 }, { "WingD", V3(-0.1, 0, -0.117), -1 } } do
		local W = { hinge = CFrame.new(wd[2] * st.k), s = wd[3], parts = {}, crust = nil }
		for _, n in { wd[1], wd[1] .. "_Glow", wd[1] .. "_Outline" } do
			local p = neon(st, n); if p then table.insert(W.parts, { p = p, rel = st.restore[p].CFrame }) end
		end
		local base = st.body:FindFirstChild(wd[1])
		if base then W.crust = clonePart(st, base, Enum.Material.Slate, CRUST, 0, 0.007) end
		table.insert(wings, W)
	end
	local WAX = Vector3.new(0, 0.75, 0.66).Unit
	local function setWings(a)
		for _, W in wings do
			local r = W.hinge * CFrame.fromAxisAngle(WAX, W.s * a) * W.hinge:Inverse() -- ось: Z ножа + нормаль плоскости — взмах виден и спереди
			for _, q in W.parts do q.p.CFrame = st.body.CFrame * r * q.rel end
			if W.crust then W.crust.p.CFrame = st.body.CFrame * r * W.crust.rel end
		end
	end
	-- чешуйки на клинке (над рунами)
	local chipsL = {}
	local segs = { { 0.07, 0.27 }, { 0.27, 0.45 }, { 0.45, 0.66 } }
	for _, side in { 1, -1 } do
		for si, sg in segs do
			local cz = (sg[1] + sg[2]) / 2
			local F = face(st, -0.054, cz, 0.1, sg[2] - sg[1], bladeY(cz) + 0.009, side, 1)
			local n = 6
			for j = 1, n do
				local z = sg[1] + (j - 0.5) * (sg[2] - sg[1]) / n
				local u, v = F.uv(-0.054 + 0.004 * ((j % 2) * 2 - 1), z)
				local sz = 0.05
				local bw = math.max(0.03, 0.09 - 0.08 * (z - 0.07) / 0.6)
				local cell = (si + j + (side > 0 and 0 or 1)) % 4
				local l = inst("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(u, v),
					Size = UDim2.fromOffset(sz * PX, bw * PX), Image = M.TX.Chips, ImageRectOffset = Vector2.new((cell % 2) * 256, math.floor(cell / 2) * 256),
					ImageRectSize = Vector2.new(256, 256), Rotation = rng:NextNumber(-15, 15) + (rng:NextNumber() < 0.5 and 180 or 0), ZIndex = 2 }, F.g)
				table.insert(chipsL, { l = l, z = z, x = -0.054, n = (z - 0.07) / 0.59, sz = sz, bw = bw, rot = l.Rotation, side = side, u = u, v = v, dv = (j % 2 == 0) and 0.6 or -0.6 })
			end
		end
	end
	local chipP = zoneList(st, "ChipP", { tex = M.TX.Chips, grid = 2, rate = 0, life = { 0.6, 0.9 }, size = POP(0.1), speed = { 0.35, 0.6 }, drag = 0.5, acc = V3(0, -2.4, 0),
		rot = { 0, 360 }, rs = { -300, 300 }, le = 0, z = 0.1, locked = false, spread = 70 }, { { cf = CFrame.new(), size = V3(0.01, 0.01, 0.01) * st.k, w = 1, z = 0, x = 0 } })
	local wingChips = zoneList(st, "WingChips", { tex = M.TX.Chips, grid = 2, rate = 0, life = { 0.7, 1.0 }, size = POP(0.12), speed = { 0.4, 0.7 }, drag = 0.5,
		acc = V3(0, -2.4, 0), rot = { 0, 360 }, rs = { -260, 260 }, le = 0, z = 0.1, locked = false, style = SURF }, pick(st, Zk.Wings))
	wingChips.lite = st.lite
	local puff = zoneList(st, "Puff", { tex = M.TX.SmokeSoft, rate = 0, life = { 0.6, 0.9 }, size = NS({ { 0, 0.08 }, { 1, 0.26 } }), speed = { 0.05, 0.12 }, drag = 1.2,
		tr = NS({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }), col = ColorSequence.new(rgb(170, 175, 190)), le = 0, z = 0, locked = false }, { { cf = CFrame.new(), size = V3(0.02, 0.02, 0.02) * st.k, w = 1, z = 0, x = 0 } })
	local embers = zoneList(st, "Embers", { tex = M.TX.Wisp, rate = 6, life = { 0.6, 0.9 }, size = tw(0.07), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 220, 180) }, { 1, CRIM } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, pick(st, Zk.Wings))
	local runeP = zoneList(st, "RuneP", { tex = M.TX.Runes, grid = 4, rate = 3, life = { 0.8, 1.1 }, size = NS({ { 0, 0 }, { 0.2, 0.1 }, { 1, 0.06 } }), speed = { 0.03, 0.06 },
		acc = V3(0, 0.3, 0), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, HOTW }, { 1, CRIM } }), rot = { -15, 15 }, rs = { 0, 0 }, le = 1, z = 0.35, locked = false },
		pick(st, Zk.Glow, zGE(0.05)))
	local grey = dust(st, 0.6, pick(st, Zk.Body), rgb(215, 220, 235), STONE, STONED, -0.12, 0.05)
	local lastPh = 0
	upd(st, function(t)
		local ph = t % T
		local function at(x) return lastPh < x and ph >= x end
		local ev = 0
		if ph >= 1.0 and ph < 6.4 then ev = sm01((ph - 1.0) / 0.25) + 0.5 * math.exp(-((ph - 1.15) / 0.1) ^ 2)
		elseif ph >= 6.4 and ph < 6.8 then ev = 1 - sm01((ph - 6.4) / 0.4) end
		E.set(ev, t)
		-- крылья
		local a = 0
		if ph >= 1.4 and ph < 2.0 then a = math.rad(7) * math.sin(ph * 55) * sm01((ph - 1.4) / 0.3)
		elseif ph >= 2.0 and ph < 3.2 then local u = (ph - 2.0) / 0.4; a = math.rad(30) * math.sin(TAU * u) * (1 - 0.25 * (ph - 2.0))
		elseif ph >= 3.2 and ph < 5.4 then a = math.rad(14) * math.sin(TAU * (ph - 3.2) / 0.9)
		elseif ph >= 5.4 and ph < 6.0 then a = math.rad(14) * math.sin(TAU * (ph - 3.2) / 0.9) * (1 - sm01((ph - 5.4) / 0.6)) end
		setWings(a)
		local wtr = 0
		if ph >= 1.95 and ph < 6.2 then wtr = 1 elseif ph >= 6.2 and ph < 6.6 then wtr = 1 - sm01((ph - 6.2) / 0.4) end
		for _, W in wings do if W.crust then W.crust.p.Transparency = wtr end end
		if at(1.95) then burst(wingChips, 8) end
		-- чешуйки и руны
		local lifeSum = 0
		for _, c in chipsL do
			local toff = 2.0 + 1.1 * c.n
			local ton = 5.4 + 1.0 * (1 - c.n)
			local tr, sc, dv, rot = 0, 1, 0, c.rot
			if ph >= toff and ph < toff + 0.25 then
				local u = (ph - toff) / 0.25; tr = u; sc = 1 + 0.3 * u; dv = c.dv * u * u; rot = c.rot + 60 * u
			elseif ph >= toff + 0.25 and ph < ton then tr = 1
			elseif ph >= ton and ph < ton + 0.2 then local u = (ph - ton) / 0.2; tr = 1 - u; sc = 1.35 - 0.35 * u end
			c.l.ImageTransparency = tr; c.l.Size = UDim2.fromOffset(c.sz * PX * sc, c.bw * PX * sc); c.l.Rotation = rot
			c.l.Position = UDim2.fromScale(c.u, c.v + dv)
			if c.side == 1 then
				if at(toff) then emitAt(st, chipP, V3(c.x, bladeY(c.z) + 0.02, c.z) * st.k, 1) end
				if at(ton) then emitAt(st, puff, V3(c.x, bladeY(c.z) + 0.02, c.z) * st.k, 1) end
			end
			if ph >= toff + 0.1 and ph < ton then lifeSum += 1 end
		end
		for _, g in R.glyphs do
			local ton = 2.05 + 1.1 * g.n
			local toff = 5.45 + 1.0 * (1 - g.n)
			if ph >= ton and ph < toff then glyphSet(g, 1, t, math.exp(-((ph - ton - 0.05) / 0.1) ^ 2)) else g.l.ImageTransparency = 1 end
		end
		local life = lifeSum / math.max(1, #chipsL)
		local pulse = 0.5 + 0.5 * math.sin(t * 5)
		for _, p in hot do p.Color = DORM:Lerp(CRIM:Lerp(HOTW, 0.05 + 0.25 * pulse), math.max(life, (ph > 1.0 and ph < 6.4) and 0.25 or 0)) end
		embers.gate = (ph > 2.0 and ph < 5.6) and 1 or 0
		runeP.gate = (ph > 2.4 and ph < 5.4) and 1 or 0
		grey.gate = (ph < 1.4 or ph > 5.4) and 1 or 0.15
		lastPh = ph
	end)
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicB2Fx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicB2Fx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local k = body.Size.Z / Z[knife].REFZ
	local st = { body = body, f = f, lite = opts.lite == true, demo = opts.demo == true, srcs = {}, shells = {}, upd = {}, restore = {}, t = 0, k = k, sm = k / 3, nSprites = 0, nBeams = 0 }
	st.anchor = inst("Part", { Name = "MB2_Anchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V3(0.05, 0.05, 0.05), CFrame = body.CFrame }, f)
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	local moved = st.lastCF ~= cf
	st.lastCF = cf
	if moved then
		st.anchor.CFrame = cf
		for _, h in st.shells do h.p.CFrame = cf * h.rel end
	end
	for _, fn in st.upd do fn(t, dt) end
	if dt <= 0 then return end
	for _, s in st.srcs do
		if moved then for _, z in s.zones do z.p.CFrame = cf * z.cf end end
		local rate = s.rate * s.gate
		if rate > 0 then
			s.acc += rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				if s.tot > 1e-6 then
					for _ = 1, n do
						local x = rng:NextNumber() * s.tot
						for _, z in s.zones do x -= z.w; if x <= 0 then z.e:Emit(1) break end end
					end
				end
			end
		end
	end
end
function M.budget(st)
	local n = 0
	for _, s in st.srcs do n += s.rate * s.avg end
	return n
end
function M.destroy(st)
	for p, r in st.restore do pcall(function() p.Color = r.Color; p.CFrame = st.body.CFrame * r.CFrame end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicB_v2 (плагин BA VFX Preview в Edit, MB2Run в Play).
-- Строит варианты MythicB2Fx на ножах слотов (атрибут MB2Variant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicB2Fx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MB2Variant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M }) else warn("[MB2] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		local jt = show:GetAttribute("JumpT") -- отладка/снимки: перейти к моменту t
		if jt then show:SetAttribute("JumpT", nil); t = jt end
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
D.built = built
return D
]=====]
-- vfx-mythicB2: пересборка витрины Workspace.VFX_Showcase.MythicB_v2 (place не сохраняется — запускать после перезапуска Studio).
-- Ножи: ReplicatedStorage.Assets.KnifeSkins.Hunter.Honeyhunter и .RoyalStiletto.Gargoyle — клоны ×3. Чужие витрины не трогает.
-- Центр (170, 470, −80): справа от MythicC_v1 (x 46…121), место проверено пустым. Ряд y 470.6, шаг 7.
local SC = workspace.VFX_Showcase
if _G.MB2Driver then pcall(_G.MB2Driver.stop) end
local old = SC:FindFirstChild("MythicB_v2"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicB_v2"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(170, 470, -80)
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
part("Backdrop", Vector3.new(34, 18, 1), CFrame.new(C0 + Vector3.new(0, -2, -4)), DARK, stage)
label(part("Title", Vector3.new(30, 1.2, 0.2), CFrame.new(C0 + Vector3.new(0, 5.2, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic B v2 — Honeyhunter: медовый налив · Gargoyle: оживание")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local NAMES = { H = "Honeyhunter", G = "Gargoyle" }
local TITLES = { H3 = "Медовый налив", H4 = "Соты-хранилище", G3 = "Пробуждение", G4 = "Живая горгулья" }
local ORDER = { "H3", "H4", "G3", "G4" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, v in ORDER do
	local x = -10.5 + (i - 1) * 7
	local key = v:sub(1, 1)
	local nm = "B2-" .. NAMES[key] .. "-" .. (v:sub(2, 2) == "3" and "1" or "2")
	local m = Instance.new("Model"); m.Name = nm; m:SetAttribute("MB2Variant", v)
	local knife = SRC[key]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(3)
	for _, a in knife:GetDescendants() do
		if a:IsA("Attachment") then a:Destroy() elseif a:IsA("BasePart") then a.Anchored = true; a.CanCollide = false; a.CanQuery = false end
	end
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.2, 1.1, 0.2), CFrame.new(C0 + Vector3.new(x, -3.0, -1.0)) * CFrame.Angles(0, math.pi, 0), DARK, m), nm .. "\n" .. TITLES[v])
	m.Parent = show
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicB2Fx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
show.Parent = SC
_G.MB2Driver = require(drv:Clone()); _G.MB2Driver.start(show) -- Daniil смотрит в Edit: эффекты сразу включены
return "ok"
