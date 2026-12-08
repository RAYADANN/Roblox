--!nocheck
-- MythicA3Fx — ИГРОВАЯ копия (vfx-integrate3, 26.11.2026, docs/reports/vfx_integrate_v3.md). Исходник стенда:
-- tools/vfx/mythic_a_v3/MythicA3Fx.luau (не тронут). Утверждён Daniil 26.11 ТОЛЬКО вариант T2 «Зажжение ёлки» (Tanto@ChristmasTree);
-- O1/O2/V1/V2/M1/M2/T1 в игру НЕ входят и в эту копию не перенесены. Рецепт T2 перенесён 1:1, отличия от стенда:
--   • размеры частиц/спрайтов × st.sm = k × opts.sizeMul (позиции/скорости — × st.k = Body.Size.Z / REFZ, как на стенде);
--   • LOD (lite): огоньков по гирляндам вдвое меньше (каждая 2-я точка), без PointLight, частоты ×0.35, выбросы ×0.4;
--   • budget(st) — оценка средне живых частиц (непрерывные + выбросы за цикл) для телеметрии KnifeFxMythic.
-- T2: цикл 3.4 с. Ёлка темнеет → огни загораются волной снизу вверх по гирляндам модели → звезда раскрывается лучами →
-- салют золотых искр с гравитацией (вниз по миру) → огни гаснут. Снег. Neon-детали меняют цвет; destroy возвращает исходные.
-- API: st = build(body, "T2", { lite, sizeMul }); step(st, t, dt) каждый Heartbeat; destroy(st); budget(st); live(st, T).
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

-- ЗОНЫ (body-space при ScaleTo(3)): +Z = к острию. Точки гирлянд сняты с меша (mythic_a_v3).
local Z = {
	Tree = { REFZ = 3.8667,
		-- точки гирлянд GarlandA/GarlandB (вершины меша, по z)
		garA = { V3(0.22, 0.11, 0.21), V3(-0.07, -0.11, 0.33), V3(0.17, -0.12, 0.61), V3(0.11, -0.12, 0.66), V3(-0.12, 0.12, 0.77), V3(0.12, -0.13, 1.01), V3(0.07, -0.13, 1.06), V3(-0.17, 0.13, 1.22), V3(-0.04, 0.14, 1.45), V3(-0.04, 0.14, 1.51) },
		garB = { V3(0.06, -0.11, 0.27), V3(-0.19, 0.11, 0.44), V3(0.04, -0.12, 0.67), V3(-0.01, 0.12, 0.72), V3(-0.22, -0.12, 0.86), V3(-0.01, -0.13, 1.09), V3(-0.06, 0.13, 1.14), V3(0.03, -0.14, 1.41), V3(-0.11, -0.14, 1.54), V3(-0.11, 0.14, 1.6) },
		star = V3(0, 0, 2.0), base = 0.15, top = 1.75,
	},
}
M.ZONES = Z
local KN = { T = "Tree" }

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
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = scaleNS(o.size, st.sm),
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
	local g = inst("BillboardGui", { Size = UDim2.new(size * st.sm, 0, size * st.sm, 0), LightInfluence = 0, Brightness = (props and props.br) or 1.5,
		AlwaysOnTop = false, ResetOnSpawn = false, MaxDistance = st.lite and 60 or 250, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, a.p)
	local img = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image, ImageColor3 = (props and props.col) or WHITE,
		ImageTransparency = (props and props.tr) or 0 }, g)
	if props and props.cell then img.ImageRectSize = Vector2.new(256, 256); img.ImageRectOffset = Vector2.new((props.cell % 2) * 256, math.floor(props.cell / 2) * 256) end
	return { pin = a, g = g, img = img, base = size }
end
local function setSpriteSize(st, s, size) s.g.Size = UDim2.new(size * st.sm, 0, size * st.sm, 0) end
local function upBody(st) return st.body.CFrame:VectorToObjectSpace(Vector3.yAxis) end
local function phaseCross(prev, cur, mark) return prev < mark and cur >= mark end
local function smooth(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end

-- палитра ёлки
local XR, XG, XGR, XB, XP = rgb(255, 40, 60), rgb(255, 205, 60), rgb(70, 255, 110), rgb(80, 170, 255), rgb(255, 110, 220)
local XMAS = { XR, XG, XGR, XB, XP }

local VARS = {}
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
	if st.lite then local kk = {} for i = 1, #pts, 2 do table.insert(kk, pts[i]) end pts = kk end -- LOD: вдвое меньше огоньков
	st.cyc = { P = P } -- период цикла для budget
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
	st.sm = st.k * (opts.sizeMul or 1)
	assert(VARS[variant], "MythicA3Fx: в игре только T2, нет варианта " .. tostring(variant))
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
-- оценка средне живых частиц: непрерывные (rate × жизнь) + выбросы цикла T2 (огоньки, салют, искры, кольцо) / период
function M.budget(st)
	local n = 0
	for _, s in st.srcs do
		if s.rate > 0 then n += s.rate * s.avg
		elseif s.name:sub(1, 5) == "Light" then n += s.avg / st.cyc.P
		elseif s.name == "Firework" then n += nb(st, 16) * s.avg / st.cyc.P
		elseif s.name == "Twinkle" then n += nb(st, 8) * s.avg / st.cyc.P
		elseif s.name == "StarRing" then n += s.avg / st.cyc.P end
	end
	return n
end
function M.resetCount(st) for _, s in st.srcs do s.cnt = 0 end end
function M.destroy(st)
	for p, r in st.restore do pcall(function() p.Color = r.Color; p.CFrame = st.body.CFrame * r.CFrame end) end
	for _, c in st.meshes do pcall(function() c.em:Destroy() end) end
	st.f:Destroy()
end
return M
