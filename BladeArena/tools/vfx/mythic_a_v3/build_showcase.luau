-- vfx-mythicA3: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicA_v3 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicA3Fx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.
-- Запуск эффектов: _G.MA3Driver = require(workspace.VFX_Showcase.MythicA_v3.PreviewDriver:Clone()); _G.MA3Driver.start(workspace.VFX_Showcase.MythicA_v3)
local MODULE_SRC = [=====[--!nocheck
-- MythicA3Fx v3 (vfx-mythicA3, 25.11.2026): Mythic-эффекты Kunai «Oni», Kunai «Void», Tactical «Mummy», Tanto «Christmas Tree». В игре НЕ включён.
-- Правило Daniil: у каждого ножа СВОЯ ФИРМЕННАЯ МЕХАНИКА, читается с первого взгляда, сидит на ноже; техника не повторяется.
--   Oni   — маска оживает: O1 «Ярость Они» (Beam-языки пламени из рогов, рёв каждые 2.4 с, глаза вспыхивают)
--           O2 «Круг печатей» (6 печатей-кандзи вращаются кругом вокруг маски, зажигаются по одной, схлопываются в маску → взрыв огня);
--   Void  — всё затягивается в ядро: V1 «Чёрная дыра» (горизонт + аккреционный диск + кольцо линзы, штрихи засасываются, обломки ножа кружат)
--           V2 «Коллапс» (вдох: кольца сжимаются, обломки ножа тянутся в ядро → выдох: вспышка, ударная волна, обломки отскакивают);
--   Mummy — бинты: M1 «Бинты на ветру» (3 полосы ткани EditableMesh из хвостов бинта полощутся и перекручиваются, с концов сыплется песок)
--           M2 «Пеленание» (лента бинта обматывает клинок спиралью от гарды к острию, вспыхивают иероглифы, затем разматывается и улетает);
--   Tree  — огни ёлки: T1 «Бегущая гирлянда» (Neon-лампочки по спирали, бегущий огонь, звезда вспыхивает на круге, снег)
--           T2 «Зажжение ёлки» (огни загораются волной снизу вверх по гирляндам → звезда раскрывается лучами и даёт салют искр, снег).
-- API: st = build(body, "O1".."T2", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st) (возвращает цвета Neon и детали ножа).
-- Все размеры/скорости в «студах стенда» (нож ×3) и масштабируются st.k = Body.Size.Z / REFZ.
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	-- свои v3 (gen_tex.py, Open Cloud assetType Image, users/7814861363)
	Tongue = id(127653461531765), Seals = id(100872186148606), Disk = id(140171168888747), Lens = id(80847811928003),
	Streak = id(78272244895448), Band = id(105614410651200), Rays = id(107292447376977), Bulb = id(81325238036666),
	-- ранее загруженные
	Ring = id(74905868937775), Glyph = id(77336865164182), Dust = id(74232493728813), Star4 = id(123734606274734),
	Glow = id(1075864321), FireAnime = id(16676544947), Snowflake = id(1190797289),
}
M.LITE = 0.35
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()
local function scaleNS(ns, k)
	local kp = {}
	for _, p in ns.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end
	return NumberSequence.new(kp)
end

-- ЗОНЫ (body-space при ScaleTo(3)): {x,y,z, sx,sy,sz}; +Z = к острию. Сняты EditableMesh → k-means (mythic_a v1) + крайние точки (v3).
local Z = {
	Oni = { REFZ = 4.5287,
		body = { { -0.077, 0.003, -1.814, 0.403, 0.165, 0.636 }, { 0.185, 0.004, -1.599, 0.244, 0.194, 0.352 }, { -0.068, 0.007, -1.324, 0.372, 0.235, 0.357 },
			{ 0.028, -0.022, -1.077, 0.299, 0.411, 0.272 }, { -0.023, 0.047, -0.777, 0.295, 0.377, 0.309 }, { 0, -0.058, -0.562, 0.322, 0.33, 0.268 },
			{ 0.008, 0.019, -0.356, 0.313, 0.407, 0.232 }, { -0.009, 0.009, -0.102, 0.311, 0.383, 0.285 }, { 0.023, -0.002, 0.293, 0.363, 0.435, 0.286 },
			{ -0.119, 0, 0.561, 0.438, 0.296, 0.401 }, { 0.371, 0, 0.636, 0.474, 0.213, 0.561 }, { -0.439, -0.001, 0.746, 0.378, 0.216, 0.565 },
			{ 0.013, -0.008, 1.145, 0.545, 0.186, 0.523 }, { 0.002, 0.001, 1.692, 0.307, 0.129, 0.734 } },
		hornTips = { V3(0.513, 0.09, 0.93), V3(-0.513, 0.09, 0.93) },
		eyes = V3(0, 0, 0.51), mask = V3(0, 0, 0.55), tip = V3(0, 0, 2.26),
	},
	Void = { REFZ = 2.6486,
		body = { { 0.007, -0.003, -1.093, 0.541, 0.228, 0.465 }, { 0.001, -0.011, -0.703, 0.316, 0.372, 0.272 }, { -0.001, 0.013, -0.449, 0.303, 0.399, 0.249 },
			{ -0.017, -0.049, -0.205, 0.301, 0.343, 0.271 }, { 0.021, 0.022, 0.019, 0.304, 0.369, 0.231 }, { -0.007, 0.003, 0.276, 0.292, 0.401, 0.257 },
			{ 0.003, -0.003, 0.642, 0.309, 0.392, 0.248 }, { -0.203, -0.003, 0.826, 0.345, 0.248, 0.297 }, { 0.203, -0.001, 0.83, 0.363, 0.248, 0.287 },
			{ 0.003, 0.004, 1.09, 0.474, 0.214, 0.406 } },
		core = V3(0, 0, 0.816),
	},
	Mummy = { REFZ = 3.5898,
		body = { { -0.001, 0.005, -1.546, 0.227, 0.251, 0.316 }, { -0.001, 0.002, -1.251, 0.242, 0.29, 0.303 }, { 0.013, 0.001, -0.944, 0.241, 0.285, 0.322 },
			{ -0.018, 0.003, -0.638, 0.314, 0.317, 0.256 }, { -0.171, -0.17, -0.456, 0.266, 0.26, 0.387 }, { 0.188, 0.172, -0.429, 0.213, 0.247, 0.367 },
			{ -0.172, 0.185, -0.401, 0.269, 0.242, 0.384 }, { 0.188, -0.181, -0.379, 0.2, 0.216, 0.41 }, { 0.102, 0.02, -0.144, 0.207, 0.297, 0.217 },
			{ -0.092, -0.011, -0.131, 0.207, 0.298, 0.199 }, { -0.024, -0.006, 0.18, 0.297, 0.142, 0.314 }, { -0.011, 0, 0.503, 0.301, 0.142, 0.344 },
			{ -0.023, 0, 0.876, 0.281, 0.147, 0.375 }, { -0.026, 0.007, 1.372, 0.242, 0.122, 0.581 } },
		glow = { { -0.009, -0.001, -0.098, 0.126, 0.139, 0.176 }, { -0.014, -0.001, 0.085, 0.137, 0.139, 0.191 }, { -0.008, 0, 0.296, 0.136, 0.144, 0.19 },
			{ -0.006, 0.001, 0.494, 0.141, 0.136, 0.205 }, { -0.009, 0.003, 0.704, 0.136, 0.145, 0.202 }, { -0.007, 0.001, 0.917, 0.136, 0.143, 0.21 },
			{ -0.017, 0.006, 1.135, 0.321, 0.137, 0.286 }, { -0.019, 0, 1.526, 0.246, 0.15, 0.41 } },
		eyes = V3(0.03, 0, -0.42),
		tails = { V3(0.546, 0.01, -1.371), V3(0.361, 0.01, -1.092), V3(-0.25, 0.01, -0.55) }, -- концы хвостов бинта TailA/TailB + гарда с другой стороны
	},
	Tree = { REFZ = 3.8667,
		-- точки гирлянд GarlandA/GarlandB (вершины меша, по z)
		garA = { V3(0.22, 0.11, 0.21), V3(-0.07, -0.11, 0.33), V3(0.17, -0.12, 0.61), V3(0.11, -0.12, 0.66), V3(-0.12, 0.12, 0.77), V3(0.12, -0.13, 1.01), V3(0.07, -0.13, 1.06), V3(-0.17, 0.13, 1.22), V3(-0.04, 0.14, 1.45), V3(-0.04, 0.14, 1.51) },
		garB = { V3(0.06, -0.11, 0.27), V3(-0.19, 0.11, 0.44), V3(0.04, -0.12, 0.67), V3(-0.01, 0.12, 0.72), V3(-0.22, -0.12, 0.86), V3(-0.01, -0.13, 1.09), V3(-0.06, 0.13, 1.14), V3(0.03, -0.14, 1.41), V3(-0.11, -0.14, 1.54), V3(-0.11, 0.14, 1.6) },
		star = V3(0, 0, 2.0), base = 0.15, top = 1.75,
	},
}
M.ZONES = Z
local KN = { O = "Oni", V = "Void", M = "Mummy", T = "Tree" }

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
local function pick(st, list, cond, grow)
	local k, g = st.k, grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * k * g
			table.insert(zl, { cf = CFrame.new(r[1] * k, r[2] * k, r[3] * k), size = size, w = size.X * size.Z, z = r[3] * k })
		end
	end
	return zl
end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end
-- источник частиц: набор зон-частей с ParticleEmitter (Rate = 0, выпуск вручную в step); size/speed/acc × st.k
local function zoneList(st, name, o, zl)
	local k = st.k
	local s = { zones = {}, rate = (o.rate or 0) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn,
		accWorld = (o.acc or Vector3.zero) * k, name = name, free = o.free }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MA3_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, k),
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1] * k, o.speed[2] * k),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = (o.acc or Vector3.zero) * k, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked == true, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			ShapeInOut = o.inout or Enum.ParticleEmitterShapeInOut.Outward,
			EmissionDirection = Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
local function point(st, name, o, pos, r)
	r = r or 0.03
	return zoneList(st, name, o, { { cf = CFrame.new(pos * st.k), size = V3(r, r, r) * st.k, w = 1, z = pos.Z * st.k } })
end
-- свободный эмиттер: зона двигается вручную (emitAt)
local function freeE(st, name, o) o.free = true return point(st, name, o, Vector3.zero, o.r or 0.04) end
local function nb(st, n) return st.lite and math.max(1, math.floor(n * 0.4 + 0.5)) or n end
local function burst(st, s, n, j, raw)
	for _ = 1, (raw and n or nb(st, n)) do
		local z
		if j then z = s.zones[j] else
			local x = rng:NextNumber() * s.tot
			for _, zz in s.zones do x -= zz.w; if x <= 0 then z = zz; break end end
			z = z or s.zones[1]
		end
		if z then z.e:Emit(1); s.cnt = (s.cnt or 0) + 1 end
	end
end
-- выпуск из свободного эмиттера в мировой точке (позиция в body-space «студах стенда»)
local function emitAt(st, s, posBody, n)
	s.zones[1].p.CFrame = st.body.CFrame * CFrame.new(posBody * st.k)
	burst(st, s, n, 1)
end
local function later(st, dt, fn) table.insert(st.events, { t = st.t + dt, fn = fn }) end
local function lerpC(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
local function neon(st, names)
	local l = {}
	for _, n in names do
		local p = st.body:FindFirstChild(n)
		if p then st.restore[p] = st.restore[p] or { Color = p.Color, CFrame = st.body.CFrame:ToObjectSpace(p.CFrame) }; table.insert(l, { p = p, c0 = st.restore[p].Color }) end
	end
	return l
end
local function setNeon(l, col, k) for _, n in l do n.p.Color = lerpC(n.c0, col, k) end end
-- подвижная деталь ножа (+её _Outline): запоминаем, двигаем относительно Body, destroy возвращает
local function rigPart(st, name)
	local lst = {}
	for _, n in { name, name .. "_Outline" } do
		local q = st.body:FindFirstChild(n)
		if q then st.restore[q] = st.restore[q] or { Color = q.Color, CFrame = st.body.CFrame:ToObjectSpace(q.CFrame) }; table.insert(lst, { q = q, rel = st.restore[q].CFrame }) end
	end
	return lst
end
local function moveRig(st, lst, cfLocal) -- cfLocal: преобразование в body-space вокруг начала координат body
	for _, r in lst do r.q.CFrame = st.body.CFrame * cfLocal * r.rel end
end
local function holder(st, name)
	local p = inst("Part", { Name = "MA3_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame }, st.f)
	table.insert(st.holders, { p = p, cf = CFrame.identity })
	return p
end
-- «булавка»: невидимая часть, которую step держит в body-space (вместо Attachment — без зелёных гизмо в Studio)
local function pin(st, name, pos)
	local p = inst("Part", { Name = "MA3_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame * CFrame.new(pos * st.k) }, st.f)
	local r = { p = p, cf = CFrame.new(pos * st.k) }
	table.insert(st.pins, r)
	return r
end
local function light(st, h, pos, col, range)
	if st.lite then return { Brightness = 0 } end
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, pin(st, "Light", pos).p)
end
-- спрайт-Billboard на «булавке»; size — в студах стенда; s.pin.cf двигает спрайт
local function sprite(st, h, pos, image, size, props)
	local a = (props and props.part) and { p = props.part } or pin(st, "Sprite", pos)
	local g = inst("BillboardGui", { Size = UDim2.new(size * st.k, 0, size * st.k, 0), LightInfluence = 0, Brightness = (props and props.br) or 1.5,
		AlwaysOnTop = false, ResetOnSpawn = false, MaxDistance = st.lite and 60 or 250, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, a.p)
	local img = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image, ImageColor3 = (props and props.col) or WHITE,
		ImageTransparency = (props and props.tr) or 0 }, g)
	if props and props.cell then img.ImageRectSize = Vector2.new(256, 256); img.ImageRectOffset = Vector2.new((props.cell % 2) * 256, math.floor(props.cell / 2) * 256) end
	return { pin = a, g = g, img = img, base = size }
end
local function setSpriteSize(st, s, size) s.g.Size = UDim2.new(size * st.k, 0, size * st.k, 0) end
local function upBody(st) return st.body.CFrame:VectorToObjectSpace(Vector3.yAxis) end
local function phaseCross(prev, cur, mark) return prev < mark and cur >= mark end
local function smooth(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end

-- палитры
local CRIM, FIRE_O, FIRE_Y, EMBER, DARKRED = rgb(255, 30, 60), rgb(255, 120, 30), rgb(255, 220, 90), rgb(255, 150, 50), rgb(90, 0, 20)
local VIO, VIO_L, MAG, VOID_D = rgb(170, 70, 255), rgb(225, 190, 255), rgb(255, 60, 220), rgb(30, 5, 50)
local LIME, CURSE, SAND, SAND_D = rgb(140, 255, 90), rgb(60, 255, 90), rgb(225, 195, 130), rgb(150, 115, 65)
local XR, XG, XGR, XB, XP = rgb(255, 40, 60), rgb(255, 205, 60), rgb(70, 255, 110), rgb(80, 170, 255), rgb(255, 110, 220)
local XMAS = { XR, XG, XGR, XB, XP }

local VARS = {}
---------------------------------------------------------------- ONI — МАСКА ОЖИВАЕТ
-- O1 «Ярость Они»: из обоих рогов маски бьют Beam-языки пламени (своя аниме-текстура в 3 тона), они лижут вверх по миру и
-- колышутся по шуму. Каждые 2.4 с — РЁВ: глаза маски вспыхивают бело-оранжевым ореолом, языки вытягиваются вдвое, сноп угольков,
-- красная линия клинка раскаляется, свет. Между рёвами огонь горит ровно, тлеет.
VARS.O1 = function(st)
	local Zk = Z.Oni
	local P = 2.4
	local h = holder(st, "OniFire")
	local nl = neon(st, { "Gem", "Glow" })
	local L = light(st, h, Zk.mask, FIRE_O, 10)
	local eye = sprite(st, h, Zk.eyes + V3(0, 0.12, 0), M.TX.Star4, 0.6, { col = rgb(255, 200, 120), br = 2.5 })
	local tongues = {}
	for hi, tip in Zk.hornTips do
		local a0 = inst("Attachment", { Position = tip * st.k }, h)
		for j = 1, (st.lite and 1 or 2) do
			local a1 = inst("Attachment", { Position = tip * st.k }, h)
			local b = inst("Beam", { Attachment0 = a0, Attachment1 = a1, Texture = M.TX.Tongue, TextureMode = Enum.TextureMode.Stretch, FaceCamera = true,
				Segments = 16, LightEmission = 0.6, LightInfluence = 0, Brightness = 3, Width0 = 0.55 * st.k, Width1 = 0.2 * st.k,
				Transparency = NS({ { 0, 0.05 }, { 1, 0.1 } }), Color = ColorSequence.new(WHITE), ZOffset = j * 0.01 }, h)
			table.insert(tongues, { a0 = a0, a1 = a1, b = b, tip = tip, len = (j == 1) and 1 or 0.7, w = (j == 1) and 0.8 or 0.55, sd = hi * 10 + j * 3.7,
				side = (hi == 1) and 1 or -1, lean = (j == 1) and 0.15 or -0.25 })
		end
	end
	local fire = {}
	for i, tip in Zk.hornTips do
		fire[i] = point(st, "HornFire" .. i, { tex = M.TX.FireAnime, fb4 = true, rate = 7, life = { 0.4, 0.55 }, size = NS({ { 0, 0.35 }, { 0.3, 0.6 }, { 1, 0.15 } }),
			speed = { 0.4, 0.8 }, spread = 25, acc = V3(0, 2.5, 0), col = CS({ { 0, FIRE_Y }, { 0.5, FIRE_O }, { 1, CRIM } }), tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }),
			le = 1, z = 0.3, rot = { -20, 20 }, rs = { -40, 40 } }, tip, 0.12)
	end
	local embers = zoneList(st, "Ember", { tex = M.TX.Glow, rate = 6, life = { 0.9, 1.4 }, size = tw(0.13), speed = { 0.5, 1.2 }, spread = 40, drag = 0.8, acc = V3(0, 1.6, 0),
		col = CS({ { 0, FIRE_Y }, { 0.6, FIRE_O }, { 1, CRIM } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), le = 1, z = 0.35 },
		{ { cf = CFrame.new(Zk.hornTips[1] * st.k), size = V3(0.2, 0.1, 0.2) * st.k, w = 1, z = 0 }, { cf = CFrame.new(Zk.hornTips[2] * st.k), size = V3(0.2, 0.1, 0.2) * st.k, w = 1, z = 0 } })
	local prev = 0
	st.upd = function(st, t)
		local u = t % P
		local roar = (u < 0.12) and (u / 0.12) or math.exp(-(u - 0.12) / 0.45)
		if u < prev then burst(st, embers, 12); burst(st, fire[1], 3); burst(st, fire[2], 3) end
		prev = u
		local U = upBody(st)
		local S = U:Cross(V3(0, 1, 0)); S = S.Magnitude > 1e-3 and S.Unit or V3(1, 0, 0)
		for _, g in tongues do
			local n1 = math.noise(t * 2.1, g.sd) ; local n2 = math.noise(t * 3.3, g.sd + 5); local n3 = math.noise(t * 2.7, g.sd + 9)
			local Lh = (1.1 + 1.4 * roar + 0.22 * n1) * g.len * st.k
			local dir = (U + S * (g.side * g.lean + 0.25 * n1)).Unit
			g.a1.Position = g.a0.Position + dir * Lh
			g.a0.Axis = U; g.a1.Axis = (U - S * n3 * 0.9).Unit
			g.b.CurveSize0 = 0.35 * Lh * (1 + 0.6 * n2); g.b.CurveSize1 = 0.3 * Lh
			g.b.Width0 = g.w * st.k * (1 + 0.45 * roar) * (1 + 0.1 * n2)
		end
		setNeon(nl, rgb(255, 240, 210), 0.15 + 0.85 * roar)
		L.Brightness = 1 + 5 * roar
		setSpriteSize(st, eye, 0.7 + 1.5 * roar)
		eye.img.ImageTransparency = 0.35 - 0.35 * roar
		eye.img.Rotation = t * 40
	end
end
-- O2 «Круг печатей»: вокруг маски Они по кругу вращаются 6 огненных печатей (鬼 炎 魔 封, свой атлас) с огненными следами (Trail).
-- Цикл 3.6 с: печати зажигаются по одной (вспышка + язычок огня) → круг раскручивается → печати СХЛОПЫВАЮТСЯ в маску →
-- глаза вспыхивают, из маски взрыв пламени и красное кольцо-волна → печати снова разлетаются на круг тусклыми.
VARS.O2 = function(st)
	local Zk = Z.Oni
	local P, N = 3.6, (st.lite and 3 or 6)
	local h = holder(st, "OniSeals")
	local nl = neon(st, { "Gem", "Glow" })
	local L = light(st, h, Zk.mask, CRIM, 10)
	local eye = sprite(st, h, Zk.eyes + V3(0, 0.12, 0), M.TX.Star4, 0.5, { col = rgb(255, 200, 120), br = 2.5 })
	local tilt = math.rad(22)
	local e1, e2 = V3(1, 0, 0), V3(0, math.sin(tilt), math.cos(tilt)) -- плоскость круга почти лицом к камере стенда
	local seals = {}
	for i = 1, N do
		local s = sprite(st, h, Zk.mask, M.TX.Seals, 0.95, { cell = (i - 1) % 4, br = 1.8 })
		table.insert(seals, { s = s, ph = (i - 1) / N, acc = 0 })
	end
	-- огненный хвост печатей: частицы остаются в мире по пути печати
	local trail = freeE(st, "SealTrail", { tex = M.TX.Glow, life = { 0.28, 0.36 }, size = NS({ { 0, 0.22 }, { 1, 0.04 } }), speed = { 0, 0.1 }, acc = V3(0, 1, 0),
		col = CS({ { 0, FIRE_O }, { 0.5, CRIM }, { 1, CRIM } }), tr = NS({ { 0, 0.15 }, { 1, 1 } }), le = 1, z = 0.3 })
	local spark = freeE(st, "SealFire", { tex = M.TX.FireAnime, fb4 = true, life = { 0.35, 0.5 }, size = NS({ { 0, 0.3 }, { 0.3, 0.5 }, { 1, 0.1 } }), speed = { 0.4, 0.8 },
		spread = 30, acc = V3(0, 2.5, 0), col = CS({ { 0, FIRE_Y }, { 0.5, FIRE_O }, { 1, CRIM } }), tr = NS({ { 0, 0.1 }, { 1, 1 } }), le = 1, z = 0.4 })
	local blast = point(st, "MaskBlast", { tex = M.TX.FireAnime, fb4 = true, life = { 0.5, 0.7 }, size = NS({ { 0, 0.4 }, { 0.3, 0.75 }, { 1, 0.2 } }), speed = { 2.2, 3.2 },
		drag = 3, col = CS({ { 0, FIRE_Y }, { 0.5, FIRE_O }, { 1, CRIM } }), tr = NS({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), le = 1, z = 0.45, rs = { -60, 60 } }, Zk.mask, 0.1)
	local wave = point(st, "Wave", { tex = M.TX.Ring, life = { 0.45, 0.45 }, size = NS({ { 0, 0.3 }, { 1, 3.4 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 0.3, FIRE_O }, { 1, CRIM } }), le = 1, br = 2, z = 0.5 }, Zk.mask)
	local IGN, SPIN, CONV, BOOM = 0.3, 2.0, 2.45, 2.8
	local prev, ang = 0, 0
	st.upd = function(st, t, dt)
		local u = t % P
		-- радиус круга: полный → схлопывание → взрыв → снова наружу
		local R
		if u < CONV then R = 1.3
		elseif u < BOOM then R = 1.3 * (1 - smooth((u - CONV) / (BOOM - CONV)))
		else R = 1.3 * smooth((u - BOOM) / 0.6) end
		local w = (u < SPIN) and 1.3 or (u < BOOM and 1.3 + 7 * (u - SPIN) / (BOOM - SPIN) or 1.3)
		ang += w * dt
		local boom = (u >= BOOM) and math.exp(-(u - BOOM) / 0.25) or 0
		if phaseCross(prev, u, BOOM) then burst(st, blast, 14); burst(st, wave, 1); later(st, 0.08, function() burst(st, wave, 1) end) end
		for i, sd in seals do
			local a = ang + sd.ph * math.pi * 2
			local pos = Zk.mask + (e1 * math.cos(a) + e2 * math.sin(a)) * R
			sd.s.pin.cf = CFrame.new(pos * st.k)
			local ti = IGN + (i - 1) * 0.28 -- момент зажжения печати
			local lit = (u >= ti and u < BOOM) and 1 or 0
			local flash = (u >= ti) and math.exp(-(u - ti) / 0.12) or 0
			if phaseCross(prev, u, ti) then emitAt(st, spark, pos, 3) end
			local size = (u < CONV) and (0.7 + 0.3 * lit + 0.5 * flash) or (1.0 * math.max(R / 1.3, 0.15))
			if u >= BOOM then size = 0.7 * math.max(R / 1.3, 0.05) end
			setSpriteSize(st, sd.s, size)
			sd.s.img.ImageTransparency = (lit > 0) and 0 or 0.55
			sd.s.img.ImageColor3 = (lit > 0) and lerpC(rgb(255, 200, 150), WHITE, flash) or rgb(150, 40, 40)
			sd.s.img.Rotation = math.sin(t * 2 + i) * 8
			if not st.lite and (lit > 0 or (u >= CONV and u < BOOM)) then
				sd.acc += dt * 16
				while sd.acc >= 1 do sd.acc -= 1; emitAt(st, trail, pos, 1) end
			end
		end
		prev = u
		local charge = (u >= IGN and u < BOOM) and math.clamp((u - IGN) / (BOOM - IGN), 0, 1) or 0
		setNeon(nl, rgb(255, 240, 210), 0.1 + 0.4 * charge + 0.9 * boom)
		L.Brightness = 0.5 + 2 * charge + 6 * boom
		setSpriteSize(st, eye, 0.45 + 0.4 * charge + 1.4 * boom)
		eye.img.ImageTransparency = 0.5 - 0.5 * math.max(charge, boom)
		eye.img.Rotation = t * 60
	end
end
---------------------------------------------------------------- VOID — ВСЁ ЗАТЯГИВАЕТСЯ В ЯДРО
-- V1 «Чёрная дыра»: в ядре ножа — чёрный горизонт событий, вокруг него крутится аккреционный диск (своя текстура, раскалённый
-- белый край → фиолет → маджента; плоскость диска наклонена, клинок пронзает её), по контуру горизонта — светящееся кольцо линзы.
-- Со всех сторон в ядро засасываются световые штрихи; кольцо обломков ножа (Splinters) медленно вращается вокруг ядра.
VARS.V1 = function(st)
	local Zk = Z.Void
	local h = holder(st, "BlackHole")
	local k = st.k
	local nl = neon(st, { "Core", "Glow" })
	local L = light(st, h, Zk.core, VIO, 6)
	local hole = inst("Part", { Name = "MA3_Horizon", Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = Color3.new(0, 0, 0), Size = V3(0.6, 0.6, 0.6) * k,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, st.f)
	local tilt = math.rad(62)
	local diskRel = CFrame.new(Zk.core * k) * CFrame.fromMatrix(Vector3.zero, V3(1, 0, 0), V3(0, math.cos(tilt), math.sin(tilt))) -- Y части = нормаль диска
	local D = 2.9 * k
	local disk = inst("Part", { Name = "MA3_Disk", Size = V3(D, 0.02, D), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, st.f)
	local imgs = {}
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local g = inst("SurfaceGui", { Face = face, CanvasSize = Vector2.new(512, 512), LightInfluence = 0, Brightness = 2.2, AlwaysOnTop = false, MaxDistance = st.lite and 60 or 250 }, disk)
		table.insert(imgs, inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = M.TX.Disk }, g))
	end
	local lens = sprite(st, h, Zk.core, M.TX.Lens, 0.95, { br = 2.5, col = rgb(240, 210, 255) })
	local glow = sprite(st, h, Zk.core, M.TX.Glow, 1.6, { br = 1, col = VIO, tr = 0.45 })
	-- штрихи засасываются: эмиттер-сфера вокруг ядра, скорость внутрь, ориентация по скорости
	zoneList(st, "Suck", { tex = M.TX.Streak, rate = 22, life = { 0.42, 0.5 }, size = NS({ { 0, 0.2 }, { 0.6, 0.32 }, { 1, 0.08 } }), speed = { 3.0, 3.6 },
		inout = Enum.ParticleEmitterShapeInOut.Inward, style = SURF, orient = Enum.ParticleOrientation.VelocityParallel, locked = true,
		col = CS({ { 0, VIO_L }, { 0.6, VIO }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.25, 0.1 }, { 0.85, 0.1 }, { 1, 1 } }), le = 1, z = 0.2, rot = { 0, 0 }, rs = { 0, 0 } },
		{ { cf = CFrame.new(Zk.core * k), size = V3(3.0, 3.0, 3.0) * k, w = 1, z = Zk.core.Z * k } })
	-- пылинки с клинка утягиваются к ядру (ускорение к ядру задаётся в step)
	local dust = zoneList(st, "Drift", { tex = M.TX.Glow, rate = 7, life = { 0.7, 0.9 }, size = tw(0.1), speed = { 0, 0.05 }, col = CS({ { 0, WHITE }, { 1, MAG } }),
		tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25 }, pick(st, Zk.body, zIn(-0.8, 1.2)))
	local spl = rigPart(st, "Splinters")
	local splRel = { }
	st.upd = function(st, t, dt)
		local cf = st.body.CFrame
		hole.CFrame = cf * CFrame.new(Zk.core * k)
		disk.CFrame = cf * diskRel
		for _, im in imgs do im.Rotation = -t * 70 end
		lens.img.Rotation = t * 25
		local pulse = 0.5 + 0.5 * math.sin(t * 3)
		setSpriteSize(st, lens, 0.92 + 0.08 * pulse)
		setNeon(nl, WHITE, 0.3 + 0.4 * pulse)
		L.Brightness = 1.5 + 1.5 * pulse
		-- кольцо обломков вращается вокруг оси клинка через ядро
		local c = Zk.core * k
		local p = spl[1] and spl[1].rel.Position or c
		local axisPt = V3(0, 0, p.Z)
		moveRig(st, spl, CFrame.new(axisPt) * CFrame.Angles(0, 0, t * 0.9) * CFrame.new(-axisPt))
		-- ускорение пылинок к ядру
		for _, z in dust.zones do
			local wp = cf * z.cf
			z.e.Acceleration = (cf:PointToWorldSpace(c) - wp.Position) * 6
		end
	end
end
-- V2 «Коллапс»: ритм вдох-выдох 2.2 с. Вдох: три кольца сжимаются в ядро одно за другим, штрихи засасываются всё сильнее,
-- плавающие обломки ножа (Splinters, ShardMid, ShardTip) тянутся к ядру и раскручиваются, ядро и линия гаснут.
-- Выдох: белая вспышка ядра, ударная волна-кольцо наружу, сноп фиолетовых искр, обломки отскакивают с пружинкой на место.
VARS.V2 = function(st)
	local Zk = Z.Void
	local P, BOOM = 2.2, 1.45
	local h = holder(st, "Collapse")
	local k = st.k
	local nl = neon(st, { "Core", "Glow" })
	local L = light(st, h, Zk.core, MAG, 6)
	local core = sprite(st, h, Zk.core, M.TX.Glow, 0.8, { br = 3, col = VIO_L })
	local rings = {}
	for i = 1, 3 do
		rings[i] = point(st, "InRing" .. i, { tex = M.TX.Lens, life = { 0.55, 0.55 }, size = NS({ { 0, 3.0 - 0.4 * i }, { 1, 0.1 } }), speed = { 0, 0 }, rot = { 0, 360 }, rs = { 0, 0 },
			tr = NS({ { 0, 1 }, { 0.3, 0.15 }, { 1, 0 } }), col = CS({ { 0, VIO }, { 1, WHITE } }), le = 1, br = 1.6, z = 0.3 }, Zk.core)
	end
	local suck = zoneList(st, "Suck", { tex = M.TX.Streak, rate = 0, life = { 0.4, 0.48 }, size = NS({ { 0, 0.1 }, { 0.6, 0.18 }, { 1, 0.04 } }), speed = { 3.2, 3.8 },
		inout = Enum.ParticleEmitterShapeInOut.Inward, style = SURF, orient = Enum.ParticleOrientation.VelocityParallel, locked = true,
		col = CS({ { 0, VIO_L }, { 1, WHITE } }), tr = NS({ { 0, 1 }, { 0.25, 0.1 }, { 0.85, 0.1 }, { 1, 1 } }), le = 1, z = 0.2, rot = { 0, 0 }, rs = { 0, 0 } },
		{ { cf = CFrame.new(Zk.core * k), size = V3(3.2, 3.2, 3.2) * k, w = 1, z = Zk.core.Z * k } })
	local shock = point(st, "Shock", { tex = M.TX.Ring, life = { 0.4, 0.4 }, size = NS({ { 0, 0.3 }, { 1, 3.8 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 0.4, MAG }, { 1, VIO } }), le = 1, br = 2.5, z = 0.5 }, Zk.core)
	local sparks = point(st, "Sparks", { tex = M.TX.Streak, life = { 0.35, 0.5 }, size = NS({ { 0, 0.25 }, { 1, 0.05 } }), speed = { 4, 6 }, drag = 5,
		orient = Enum.ParticleOrientation.VelocityParallel, col = CS({ { 0, WHITE }, { 1, MAG } }), tr = NS({ { 0, 0 }, { 1, 0.6 } }), le = 1, z = 0.45, rot = { 0, 0 }, rs = { 0, 0 } }, Zk.core, 0.1)
	local parts = { rigPart(st, "Splinters"), rigPart(st, "ShardMid"), rigPart(st, "ShardTip") }
	local c = Zk.core * k
	local prev, spin, accS = 0, 0, 0
	st.upd = function(st, t, dt)
		local u = t % P
		if u < prev then for i = 1, 3 do later(st, (i - 1) * 0.3, function() burst(st, rings[i], 1) end) end end
		if phaseCross(prev, u, BOOM) then burst(st, shock, 1); later(st, 0.07, function() burst(st, shock, 1) end); burst(st, sparks, 14) end
		prev = u
		local inhale = (u < BOOM) and smooth(u / BOOM) or 0
		local boom = (u >= BOOM) and math.exp(-(u - BOOM) / 0.18) or 0
		-- штрихи: частота растёт со вдохом
		accS += dt * (st.lite and 0.35 or 1) * (4 + 30 * inhale)
		if accS >= 1 then local n = math.floor(accS); accS -= n; burst(st, suck, n, 1) end
		-- обломки: притяжение к ядру со вдохом, пружинный отскок после взрыва
		local pull
		if u < BOOM then pull = 0.45 * inhale else local x = u - BOOM; pull = -0.35 * math.exp(-x / 0.25) * math.cos(x * 14) end
		spin += dt * (0.6 + 6 * inhale)
		for i, lst in parts do
			if lst[1] then
				local p0 = lst[1].rel.Position
				local d = V3(0, 0, c.Z - p0.Z) * pull
				local axisPt = V3(0, 0, p0.Z)
				local rot = (i == 1) and (CFrame.new(axisPt) * CFrame.Angles(0, 0, spin) * CFrame.new(-axisPt)) or CFrame.new(axisPt) * CFrame.Angles(0, 0, math.sin(spin * 0.7 + i) * 0.4 * inhale) * CFrame.new(-axisPt)
				moveRig(st, lst, CFrame.new(d) * rot)
			end
		end
		setNeon(nl, (u < BOOM) and VOID_D or WHITE, (u < BOOM) and inhale * 0.85 or boom)
		L.Brightness = 0.6 + 7 * boom
		setSpriteSize(st, core, 0.9 - 0.6 * inhale + 2.2 * boom)
		core.img.ImageTransparency = 0.2 * inhale
	end
end
---------------------------------------------------------------- MUMMY — БИНТЫ
-- Лента ткани из EditableMesh (без Attachment/Beam): n узлов × 2 вершины, двусторонняя, UV вдоль длины — текстура бинта тайлится.
-- MeshPart стоит в позиции Body, вершины считаются каждый кадр (ткань гнётся, полощется и перекручивается — настоящий объём).
local AS = game:GetService("AssetService")
local function cloth(st, n, texRepeat)
	local k = st.k
	local em = AS:CreateEditableMesh()
	local B = 8 * k
	local Lv, Rv = {}, {}
	for i = 1, n do Lv[i] = em:AddVertex(V3(0, 0, i * 0.01)); Rv[i] = em:AddVertex(V3(0.01, 0, i * 0.01)) end
	local d1, d2, d3 = em:AddVertex(V3(-B, -B, -B)), em:AddVertex(V3(B, B, B)), em:AddVertex(V3(B, B, B + 0.001))
	em:AddTriangle(d1, d2, d3) -- вырожденный треугольник фиксирует габарит меша (масштаб 1:1, центр = Body)
	local uL, uR = {}, {}
	for i = 1, n do local u = (i - 1) / (n - 1) * texRepeat; uL[i] = em:AddUV(Vector2.new(u, 0)); uR[i] = em:AddUV(Vector2.new(u, 1)) end
	for i = 1, n - 1 do
		local f = em:AddTriangle(Lv[i], Rv[i], Lv[i + 1]); em:SetFaceUVs(f, { uL[i], uR[i], uL[i + 1] })
		f = em:AddTriangle(Rv[i], Rv[i + 1], Lv[i + 1]); em:SetFaceUVs(f, { uR[i], uR[i + 1], uL[i + 1] })
		f = em:AddTriangle(Lv[i], Lv[i + 1], Rv[i]); em:SetFaceUVs(f, { uL[i], uL[i + 1], uR[i] })
		f = em:AddTriangle(Rv[i], Lv[i + 1], Rv[i + 1]); em:SetFaceUVs(f, { uR[i], uL[i + 1], uR[i + 1] })
	end
	local mp = AS:CreateMeshPartAsync(Content.fromObject(em))
	mp.Name = "MA3_Cloth"; mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false; mp.CastShadow = false
	mp.Material = Enum.Material.SmoothPlastic; mp.Color = rgb(255, 238, 200); mp.TextureID = M.TX.Band; mp.Archivable = false
	mp.CFrame = CFrame.new(st.body.Position); mp.Parent = st.f
	local c = { em = em, mp = mp, L = Lv, R = Rv, n = n }
	table.insert(st.meshes, c)
	return c
end
-- pts — центры узлов, wv — полуширина-вектор в узле (оба в body-space, уже × k)
local function setCloth(st, c, pts, wv)
	local cf = st.body.CFrame
	c.mp.CFrame = CFrame.new(cf.Position)
	for i = 1, c.n do
		local p = cf:VectorToWorldSpace(pts[i]); local w = cf:VectorToWorldSpace(wv[i])
		c.em:SetPosition(c.L[i], p - w); c.em:SetPosition(c.R[i], p + w)
	end
end
local YB = V3(0, 1, 0) -- ось толщины ножа (на стенде смотрит в камеру)
-- M1 «Бинты на ветру»: из двух хвостов бинта и из-под гарды вырываются 3 широкие полосы настоящей ткани (EditableMesh, своя
-- текстура: лён, плетение, рваные края, зеленоватые пятна). Они полощутся бегущей волной и ПЕРЕКРУЧИВАЮТСЯ, как ткань на ветру.
-- С концов лент струится песок, глаза мумии горят и пульсируют зелёным проклятием, из прорезей клинка поднимаются зелёные искры.
VARS.M1 = function(st)
	local Zk = Z.Mummy
	local h = holder(st, "Wraps")
	local k = st.k
	local nl = neon(st, { "Eyes_Glow", "Gem", "Glow" })
	local L = light(st, h, Zk.eyes + V3(0, 0.3, 0), CURSE, 4.5)
	local eye = sprite(st, h, Zk.eyes + V3(0, 0.15, 0), M.TX.Glow, 0.9, { col = CURSE, br = 2, tr = 0.2 })
	local N = st.lite and 6 or 11
	local defs = { { Zk.tails[1], V3(0.8, 0, -0.55), 2.3, 0.0, 0.22 }, { Zk.tails[2], V3(1, 0, -0.05), 1.8, 1.7, 0.18 }, { Zk.tails[3], V3(-0.9, 0, -0.45), 2.0, 3.1, 0.2 } }
	local rbs = {}
	for i, d in defs do
		if st.lite and i > 1 then break end
		table.insert(rbs, { c = cloth(st, N, d[3] / 1.1), root = d[1], dir = d[2].Unit, len = d[3], ph = d[4], hw = d[5] })
	end
	local sand = freeE(st, "Sand", { tex = M.TX.Dust, atlas = true, life = { 0.9, 1.2 }, size = NS({ { 0, 0.3 }, { 1, 0.5 } }), speed = { 0.1, 0.3 }, acc = V3(0, -3.2, 0), drag = 0.3,
		col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }), le = 0, z = -0.1, r = 0.15 })
	zoneList(st, "Curse", { tex = M.TX.Glow, rate = 7, life = { 0.6, 0.9 }, size = tw(0.18), speed = { 0.05, 0.15 }, acc = V3(0, 0.6, 0), col = CS({ { 0, WHITE }, { 1, CURSE } }),
		tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.3 }, pick(st, Zk.glow, nil, 0.8))
	local accS = 0
	st.upd = function(st, t, dt)
		local U = upBody(st)
		for _, r in rbs do
			local perp = r.dir:Cross(YB).Unit
			local pts, wv = {}, {}
			for i = 1, N do
				local s = (i - 1) / (N - 1)
				local wave = math.sin(t * 4.2 - s * 5.5 + r.ph) * (0.04 + 0.42 * s) + math.noise(t * 0.8, r.ph, s * 2) * 0.22 * s
				local p = r.root + r.dir * (r.len * s) + perp * wave + YB * (math.sin(t * 3.1 - s * 4 + r.ph) * 0.2 * s) + U * (0.3 * s * s)
				local tw = (0.25 + 1.1 * s) * math.sin(t * 3.3 - s * 4.5 + r.ph * 1.3) -- перекрут ленты вокруг своей оси
				pts[i] = p * k
				wv[i] = (perp * math.cos(tw) + YB * math.sin(tw)) * (r.hw * (1 - 0.35 * s) * k)
			end
			setCloth(st, r.c, pts, wv)
			r.tipPos = pts[N] / k; r.midPos = pts[math.floor(N * 0.6)] / k
		end
		accS += dt * (st.lite and 3 or 9)
		while accS >= 1 do
			accS -= 1
			local r = rbs[math.random(#rbs)]
			emitAt(st, sand, (math.random() < 0.7) and r.tipPos or r.midPos, 1)
		end
		local p = 0.5 + 0.5 * math.sin(t * 2.6)
		setNeon(nl, rgb(220, 255, 200), 0.2 + 0.5 * p)
		L.Brightness = 1 + 2 * p
		setSpriteSize(st, eye, 0.75 + 0.35 * p)
	end
end
-- M2 «Пеленание»: цикл 4 с. Полоса бинта (ткань EditableMesh) сама обматывает клинок плотной спиралью от гарды к острию,
-- ложась плашмя на клинок → клинок спелёнут: глаза вспыхивают, над витками проступают золотые иероглифы → бинт разматывается
-- с острия: свободный конец перекручивается, полощется и улетает вверх, растворяясь; из щелей между витками сыплется песок.
VARS.M2 = function(st)
	local Zk = Z.Mummy
	local P = 4.0
	local h = holder(st, "Swaddle")
	local k = st.k
	local nl = neon(st, { "Eyes_Glow", "Gem", "Glow" })
	local L = light(st, h, Zk.eyes + V3(0, 0.3, 0), CURSE, 4.5)
	local eye = sprite(st, h, Zk.eyes + V3(0, 0.15, 0), M.TX.Glow, 0.8, { col = CURSE, br = 2, tr = 0.3 })
	local N = st.lite and 16 or 34
	local Z0, Z1, TURNS = 0.0, 1.7, 4.5
	local c = cloth(st, N, 7)
	local HW = 0.13
	local function helix(s)
		local a = s * TURNS * math.pi * 2
		return V3(math.cos(a) * (0.23 - 0.07 * s), math.sin(a) * (0.14 - 0.03 * s), Z0 + (Z1 - Z0) * s)
	end
	local glyph = freeE(st, "Glyph", { tex = M.TX.Glyph, atlas = true, life = { 0.9, 1.1 }, size = POP(0.45), speed = { 0.1, 0.2 }, acc = V3(0, 0.4, 0),
		col = CS({ { 0, rgb(255, 240, 170) }, { 1, rgb(255, 200, 60) } }), tr = NS({ { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.8, z = 0.5, rot = { -10, 10 }, rs = { 0, 0 } })
	local sand = freeE(st, "Sand", { tex = M.TX.Dust, atlas = true, life = { 0.9, 1.2 }, size = NS({ { 0, 0.3 }, { 1, 0.5 } }), speed = { 0.1, 0.3 }, acc = V3(0, -3.2, 0), drag = 0.3,
		col = CS({ { 0, SAND }, { 1, SAND_D } }), tr = NS({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }), le = 0, z = -0.1, r = 0.15 })
	local WRAP, HOLD, UNW = 1.5, 2.3, 3.5
	local prev, accS = 0, 0
	st.upd = function(st, t, dt)
		local u = t % P
		local U = upBody(st)
		local front, peel, fade = 0, 1, 0
		if u < WRAP then front = smooth(u / WRAP)
		elseif u < HOLD then front = 1
		elseif u < UNW then front = 1; peel = 1 - smooth((u - HOLD) / (UNW - HOLD))
		else front = 1; peel = 0; fade = (u - UNW) / (P - UNW) end
		local pts, wv = {}, {}
		local side = V3(1, 0, 0)
		for i = 1, N do
			local s = (i - 1) / (N - 1)
			local p, w
			if s <= front * peel then
				p = helix(s); w = V3(0, 0, HW) -- лежит плашмя на клинке (ширина вдоль оси)
			elseif s > front then -- ещё не намотано: свободный конец свисает от фронта намотки
				local e = s - front
				p = helix(front) + (side * 0.6 - U * 0.4) * e * 1.6 + side * math.sin(t * 6 - e * 10) * 0.15 * e
				w = V3(0, 0, HW)
			else -- размотано: конец перекручивается, полощется и улетает вверх
				local s0 = front * peel
				local d = s - s0
				p = helix(s0) + U * (d * 1.3) + side * (0.7 * d + math.sin(t * 5 - d * 9) * 0.3 * d) + V3(0, 0, d * 0.4)
				local tw = d * 6 + t * 3
				w = (V3(0, 0, 1) * math.cos(tw) + YB * math.sin(tw)) * HW
			end
			pts[i] = p * k; wv[i] = w * k
		end
		setCloth(st, c, pts, wv)
		local tr = (u >= UNW) and math.clamp(fade * 1.4, 0, 1) or 0
		if u < 0.08 then tr = 1 - u / 0.08 end
		c.mp.Transparency = tr
		if phaseCross(prev, u, WRAP) then
			for i = 1, (st.lite and 2 or 5) do local s = (i - 0.5) / 5; later(st, i * 0.06, function() emitAt(st, glyph, helix(s) + YB * 0.3, 1) end) end
		end
		prev = u
		accS += dt * ((u >= HOLD and u < UNW) and 14 or 3) * (st.lite and 0.35 or 1)
		while accS >= 1 do accS -= 1; emitAt(st, sand, helix(math.clamp(front * peel + (math.random() - 0.5) * 0.2, 0, 1)), 1) end
		local flash = (u >= WRAP) and math.exp(-(u - WRAP) / 0.35) or 0
		local p = 0.5 + 0.5 * math.sin(t * 2.2)
		setNeon(nl, rgb(230, 255, 210), 0.15 + 0.3 * p + 0.6 * flash)
		L.Brightness = 0.8 + 1.2 * p + 5 * flash
		setSpriteSize(st, eye, 0.6 + 0.2 * p + 1.0 * flash)
	end
end
---------------------------------------------------------------- CHRISTMAS TREE — ОГНИ ЁЛКИ
local function snow(st, rate)
	local Zk = Z.Tree
	return zoneList(st, "Snow", { tex = M.TX.Snowflake, rate = rate, life = { 2.0, 2.6 }, size = POP(0.2), speed = { 0.05, 0.12 }, acc = V3(0, -0.45, 0), drag = 0.4,
		col = CS({ { 0, WHITE }, { 1, rgb(210, 235, 255) } }), tr = NS({ { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } }), le = 1, br = 3, z = -0.2, rs = { -50, 50 } },
		{ { cf = CFrame.new(0, 0, 1.3 * st.k), size = V3(2.4, 1.2, 2.2) * st.k, w = 1, z = 1.3 * st.k } })
end
local function starSprite(st, h, size)
	return sprite(st, h, Z.Tree.star, M.TX.Rays, size, { br = 2.5, col = rgb(255, 235, 170) })
end
-- T1 «Бегущая гирлянда»: по ёлке спиралью висит гирлянда из настоящих Neon-лампочек с ореолами. По ней снизу вверх бежит
-- яркий огонёк-комета, цвета лампочек сменяются каждый круг; когда огонёк добегает до верха — звезда вспыхивает лучами
-- и сыплет золотые блёстки. Гирлянды модели мигают в такт, падает снег.
VARS.T1 = function(st)
	local Zk = Z.Tree
	local k = st.k
	local h = holder(st, "Garland")
	local nl = neon(st, { "GarlandA", "GarlandB", "Star_Glow", "Star_Gem" })
	local L = light(st, h, Zk.star, XG, 9)
	local NB = st.lite and 8 or 18
	local bulbs = {}
	for i = 1, NB do
		local s = (i - 0.5) / NB
		local z = Zk.base + (Zk.top - Zk.base) * s
		local rad = 0.52 * (1 - s) + 0.1
		local a = s * math.pi * 2 * 3.2
		local pos = V3(math.cos(a) * rad, math.sin(a) * 0.26, z)
		local p = inst("Part", { Name = "MA3_Bulb" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Size = V3(0.17, 0.17, 0.17) * k, Anchored = true,
			CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Color = XMAS[(i - 1) % #XMAS + 1] }, st.f)
		local g = (not st.lite) and sprite(st, h, pos, M.TX.Bulb, 0.55, { br = 2, col = p.Color, part = p }) or nil
		table.insert(bulbs, { p = p, g = g, pos = pos, i = i })
	end
	local star = starSprite(st, h, 1.4)
	local glitter = point(st, "Glitter", { tex = M.TX.Star4, life = { 0.8, 1.1 }, size = tw(0.32), speed = { 1.2, 2.0 }, drag = 2.5, acc = V3(0, -1.2, 0),
		col = CS({ { 0, WHITE }, { 1, XG } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.5, rot = { 0, 0 }, rs = { 0, 0 } }, Zk.star, 0.1)
	snow(st, 5)
	local LAP = 1.6
	local lastLap = -1
	st.upd = function(st, t)
		local cf = st.body.CFrame
		local lap = math.floor(t / LAP)
		local head = ((t % LAP) / LAP) * (NB + 3)
		if lap ~= lastLap then
			if lastLap >= 0 then burst(st, glitter, 10) end
			lastLap = lap
		end
		for _, b in bulbs do
			b.p.CFrame = cf * CFrame.new(b.pos * k)
			local d = head - b.i
			local hot = (d >= 0) and math.exp(-d / 2.2) or 0
			local col = XMAS[(b.i + lap) % #XMAS + 1]
			b.p.Color = lerpC(col:Lerp(Color3.new(0, 0, 0), 0.35), WHITE, hot * 0.7)
			if b.g then
				b.g.img.ImageColor3 = col
				b.g.img.ImageTransparency = 0.4 - 0.4 * hot
				setSpriteSize(st, b.g, 0.6 + 0.8 * hot)
			end
		end
		local sf = math.exp(-(t % LAP) / 0.3)
		setSpriteSize(st, star, 1.8 + 1.4 * sf + 0.12 * math.sin(t * 5))
		star.img.Rotation = t * 25
		setNeon(nl, WHITE, 0.15 + 0.6 * sf)
		L.Brightness = 1 + 4 * sf
	end
end
-- T2 «Зажжение ёлки»: цикл 3.4 с. Ёлка темнеет → огни зажигаются волной снизу вверх ровно по гирляндам модели (крупные
-- разноцветные огоньки-вспышки, Neon гирлянд разгорается следом) → волна доходит до звезды: звезда раскрывается лучами с
-- быстрым вращением, белая вспышка, кольцо и САЛЮТ золотых искр, которые дугой осыпаются вниз → огни мерцают и гаснут. Снег.
VARS.T2 = function(st)
	local Zk = Z.Tree
	local P, IGN, STAR = 3.4, 1.0, 1.05
	local h = holder(st, "Ignite")
	local nl = neon(st, { "GarlandA", "GarlandB", "Star_Glow", "Star_Gem", "Core_Glow", "Gem" })
	local L = light(st, h, Zk.star, XG, 10)
	local pts = {}
	for _, p in Zk.garA do table.insert(pts, p) end
	for _, p in Zk.garB do table.insert(pts, p) end
	table.sort(pts, function(a, b) return a.Z < b.Z end)
	local lights = {}
	for i, p in pts do
		local col = XMAS[(i - 1) % #XMAS + 1]
		lights[i] = point(st, "Light" .. i, { tex = M.TX.Bulb, life = { 1.7, 2.0 }, size = NS({ { 0, 0 }, { 0.05, 0.45 }, { 0.15, 0.28 }, { 0.85, 0.24 }, { 1, 0 } }), speed = { 0, 0 },
			col = CS({ { 0, WHITE }, { 0.12, col }, { 1, col } }), tr = NS({ { 0, 0 }, { 0.8, 0.15 }, { 1, 1 } }), le = 0.75, br = 1.4, z = 0.4, rot = { 0, 0 }, rs = { 0, 0 } }, p + V3(0, 0.05, 0))
	end
	local star = starSprite(st, h, 0.1)
	local fw = point(st, "Firework", { tex = M.TX.Glow, life = { 1.0, 1.4 }, size = NS({ { 0, 0.22 }, { 1, 0.06 } }), speed = { 3.0, 4.5 }, spread = 70, drag = 1.6, acc = V3(0, -3.5, 0),
		col = CS({ { 0, WHITE }, { 0.3, XG }, { 1, rgb(255, 120, 40) } }), tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), le = 1, z = 0.5 }, Zk.star, 0.1)
	local twinkle = point(st, "Twinkle", { tex = M.TX.Star4, life = { 0.5, 0.7 }, size = tw(0.35), speed = { 2.0, 3.2 }, spread = 70, drag = 2, acc = V3(0, -2, 0),
		col = CS({ { 0, WHITE }, { 1, XG } }), le = 1, z = 0.5, rot = { 0, 0 }, rs = { 0, 0 } }, Zk.star, 0.1)
	local ring = point(st, "StarRing", { tex = M.TX.Ring, life = { 0.45, 0.45 }, size = NS({ { 0, 0.3 }, { 1, 2.6 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, XG } }), le = 1, br = 2, z = 0.5 }, Zk.star)
	snow(st, 5)
	local prev, spin = 0, 0
	st.upd = function(st, t, dt)
		local u = t % P
		for i, p in pts do
			local ti = 0.1 + (IGN - 0.1) * (p.Z - pts[1].Z) / (pts[#pts].Z - pts[1].Z)
			if phaseCross(prev, u, ti) then burst(st, lights[i], 1) end
		end
		if phaseCross(prev, u, STAR) then burst(st, fw, 16); burst(st, twinkle, 8); burst(st, ring, 1) end
		prev = u
		local sOpen = (u >= STAR) and (1 - math.exp(-(u - STAR) / 0.08)) or 0
		local sFlash = (u >= STAR) and math.exp(-(u - STAR) / 0.35) or 0
		local fadeOut = (u > 2.6) and math.clamp((u - 2.6) / 0.6, 0, 1) or 0
		spin += dt * (20 + 500 * sFlash)
		setSpriteSize(st, star, math.max(0.05, (1.2 + 1.6 * sFlash) * sOpen * (1 - fadeOut * 0.7)))
		star.img.Rotation = spin
		star.img.ImageTransparency = fadeOut * 0.5
		local lit = (u < IGN) and (u / IGN) or (1 - fadeOut)
		for _, n in nl do n.p.Color = lerpC(n.c0:Lerp(Color3.new(0.04, 0.04, 0.06), (1 - lit) * 0.85), WHITE, 0.55 * sFlash) end
		L.Brightness = 0.3 + 1.5 * lit + 5 * sFlash
	end
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicA3Fx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicA3Fx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, holders = {}, pins = {}, meshes = {}, events = {}, restore = {}, t = 0,
		k = body.Size.Z / Z[knife].REFZ, seed = math.random() * 100 }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for _, h in st.holders do h.p.CFrame = cf * h.cf end
	for _, h in st.pins do h.p.CFrame = cf * h.cf end
	for _, s in st.srcs do
		if not s.free then for _, z in s.zones do z.p.CFrame = cf * z.cf end end
	end
	if st.upd then st.upd(st, t, dt) end
	if #st.events > 0 then
		local keep = {}
		for _, e in st.events do if t >= e.t then e.fn() else table.insert(keep, e) end end
		st.events = keep
	end
	if dt <= 0 then return end
	for _, s in st.srcs do
		if s.rate > 0 then
			s.acc += s.rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then s.acc -= n; burst(st, s, n, nil, true) end
		end
	end
end
-- замер по факту: средне живых частиц = Σ выпущено за T / T × средняя жизнь
function M.live(st, T)
	local n = 0
	for _, s in st.srcs do n += (s.cnt or 0) / T * s.avg end
	return n
end
function M.resetCount(st) for _, s in st.srcs do s.cnt = 0 end end
function M.destroy(st)
	for p, r in st.restore do pcall(function() p.Color = r.Color; p.CFrame = st.body.CFrame * r.CFrame end) end
	for _, c in st.meshes do pcall(function() c.em:Destroy() end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicA_v3 (vfx-mythicA3). Запуск: _G.MA3Driver = require(show.PreviewDriver:Clone()); _G.MA3Driver.start(show)
-- Остановка: _G.MA3Driver.stop() (цвета Neon и подвижные детали ножей возвращаются). Атрибут TimeScale на стенде замедляет.
-- Строит варианты MythicA3Fx на ножах слотов (атрибут MA3Variant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
D.built = built
function D.start(show)
	D.stop()
	local M = require(show.MythicA3Fx:Clone())
	D.M = M
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MA3Variant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local lite = slot:GetAttribute("Lite") == true
			local ok, st = pcall(M.build, body, var, { lite = lite })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = lite }) else warn("[MA3] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			if b.st.upd ~= false then
				local ok, err = pcall(b.M.step, b.st, t, dt)
				if not ok then warn("[MA3] step " .. b.var .. ": " .. tostring(err)); b.st.upd = nil end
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
local WITH_LOD = false -- true: ряд LOD (лёгкая версия) под основным
local TITLES = {
	O1 = "Ярость Они (языки пламени)", O2 = "Круг печатей",
	V1 = "Чёрная дыра", V2 = "Коллапс (вдох-выдох)",
	M1 = "Бинты на ветру", M2 = "Пеленание",
	T1 = "Бегущая гирлянда", T2 = "Зажжение ёлки",
}
-- vfx-mythicA3: скелет витрины Workspace.VFX_Showcase.MythicA_v3 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicA_v3"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicA_v3"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, -140)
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
part("Backdrop", Vector3.new(66, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(58, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic A v3 — Oni: маска оживает · Void: всё затягивается в ядро · Mummy: бинты · Christmas Tree: огни ёлки")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, T = KS.Tanto.ChristmasTree }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", T = "ChristmasTree" }
local slots = {}
local i = 0
for _, k in { "O", "V", "M", "T" } do
	for v = 1, 2 do table.insert(slots, { k .. v, -24.5 + i * 7, "A3-" .. NAMES[k] .. "-" .. v .. "  " .. TITLES[k .. v] }); i += 1 end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in (WITH_LOD and { false, true } or { false }) do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MA3Variant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(knife:GetScale() * 3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p.Visible = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and ("A3-" .. NAMES[s[1]:sub(1, 1)] .. "-" .. s[1]:sub(2) .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicA3Fx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
show.Parent = SC
return "ok"
