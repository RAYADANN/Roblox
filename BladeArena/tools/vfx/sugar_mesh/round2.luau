
---------------------------------------------------------------- РАУНД 2 (vfx-sugarmesh r2, 24.11.2026): 4h–4n
-- Принцип 4e/4f сохраняется: частицы РОЖДАЮТСЯ И БЕГУТ ВНУТРИ меша, меш неподвижен или мягко дышит.
-- Новые меши построены сразу в studs в пространстве Body (build_sr2.py): Blender X,Y,Z = Body X,Y,Z.
-- 4h  вата + блёстки 4e + бегунки 4f + мелочь из 4 (мишки/посыпка/фантики ×0.35) + дымка по рецепту рефа
-- 4i  стеклянный карамельный кокон по силуэту, внутри к острию течёт посыпка
-- 4j  мармеладная капля-пузырь на леденце-гарде, внутри плавают конфеты и пузырьки
-- 4k  две леденцовые трубки-спирали вдоль клинка, внутри бегут сладкие искры
-- 4l  кристаллы сахара-рафинада на кромках, светятся изнутри, свет перескакивает по кристаллам
-- 4m  радужная стеклянная волна-парус вдоль спинки клинка, внутри блёстки и бегущий блик
-- 4n  ТОЛЬКО частицы по рецепту рефа Daniil (Embossed Flowers): пыль-блёстки, дымные завитки, блики, звёзды, объекты
M.R2 = {
	Cocoon = { model = 99250719668548, cen = V3(0.0009, 0.0, 0.01), box = V3(1.1671, 0.7488, 4.02) },
	Jelly = { model = 99299104262562, cen = V3(-0.003, -0.0089, 0.135), box = V3(1.291, 0.7928, 1.63) },
	Tube = { model = 83384126187491, cen = V3(0, 0, 1.0697), box = V3(0.6852, 0.5259, 1.5924) },
	Cubes = { model = 85301969863923, cen = V3(0.0302, 0.0055, 0.7123), box = V3(1.1176, 0.3984, 2.1669) },
	CubeCore = { model = 125607266156697, cen = V3(0.0312, -0.0027, 0.7412), box = V3(0.9506, 0.2176, 2.0534) },
	Wave = { model = 91434505475802, cen = V3(0.3888, -0.0728, 0.85), box = V3(0.6722, 0.1455, 2.2) },
}
M.TX.Wisp = id(79070312260217); M.TX.Dust = id(74232493728813); M.TX.Star4 = id(123734606274734) -- decals 134081174987147 / 90814350463957 / 128660871825111 (sr2_*.png)
local MINT, LILAC2, TEAL = rgb(120, 240, 205), rgb(200, 150, 255), rgb(70, 150, 200)
local function hw(z) -- полуширина силуэта ножа по X (studs), как в build_sr2.py
	local lol = 0.5 * math.exp(-((z + 0.065) / 0.33) ^ 2)
	local base = z > 0.3 and (0.19 * math.max(0, (1.93 - z) / 1.63) ^ 0.85 + 0.03) or 0.16
	return math.max(lol, base)
end
M.hw = hw
local function r2Part(st, key, name, col, mat, tr, tex)
	local tpl = st.tpls:FindFirstChild(key .. "Template")
	local p = tpl:Clone()
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = mat; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Parent = st.f
	return { p = p, key = key, base = tr }
end
-- поставить r2-меш: k — масштаб (V3 или число) вокруг центра bbox
local function placeR2(st, h, k, extra)
	local d = M.R2[h.key]
	k = typeof(k) == "number" and V3(k, k, k) or (k or Vector3.one)
	h.p.Size = V3(d.box.X * k.X, d.box.Z * k.Z, d.box.Y * k.Y)
	h.p.CFrame = st.body.CFrame * CFrame.new(d.cen) * (extra or CFrame.identity) * AX
end
local function zonesFixedStep(st, s)
	local k = st.bk or 1
	for _, z in s.zones do
		z.p.Size = z.size * k
		z.p.CFrame = st.body.CFrame * z.cf
	end
end
-- набор зон-эмиттеров в заданных точках Body (LockedToPart: едут с ножом). zl = { {cf = CFrame, size = V3, w = n}, ... }
local function zoneList(st, name, o, zl)
	local s = { zones = {}, fixed = zonesFixedStep, rate = (o.rate or 0) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0 }
	if st.lite and #zl > 4 then local k = {} for i = 1, #zl, 2 do table.insert(k, zl[i]) end zl = k end
	for i, z in zl do
		local p = inst("Part", { Name = "SRM_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = o.size,
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(Color3.new(1, 1, 1)), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -60, o.rs and o.rs[2] or 60), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.22, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = o.shape or Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = o.dir or Enum.NormalId.Top }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		local w = z.w or (z.size.X * z.size.Z)
		table.insert(s.zones, { p = p, e = e, cf = z.cf, size = z.size, w = w }); s.tot += w
	end
	table.insert(st.srcs, s)
	return s
end
-- зоны вдоль ножа по силуэту (studs): от z0 до z1, n штук, rk — доля ширины, ry — толщина
local function alongZones(z0, z1, n, rk, ry, xoff)
	local zl = {}
	for i = 1, n do
		local z = z0 + (i - 0.5) / n * (z1 - z0)
		local w = hw(z) * 2 * rk
		table.insert(zl, { cf = CFrame.new(xoff or 0, 0, z), size = V3(w, ry or 0.25, (z1 - z0) / n * 1.1) })
	end
	return zl
end
-- рецепт рефа «Embossed Flowers» (docs/reports/vfx_ref_particles.md): дымные завитки + пыль-блёстки у поверхности, цвета модели
local function refSmoke(st, k, zl)
	k = k or 1
	zoneList(st, "Wisp", { tex = M.TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.6 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 140, 215) }, { 0.5, LILAC2 }, { 1, TEAL } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, 0.12, 0), rs = { -25, 25 }, le = 0.5, z = -0.15 }, zl)
	zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.45 }, { 1, 0.75 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, Color3.new(1, 1, 1) }, { 0.4, rgb(150, 235, 255) }, { 1, rgb(255, 150, 220) } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, -0.05, 0), rs = { -15, 15 }, le = 0.7, z = 0.1 }, zl)
end
local function refGlints(st, k, zl)
	k = k or 1
	zoneList(st, "Star4", { tex = M.TX.Star4, rate = 9 * k, life = { 0.2, 0.35 }, size = tw(0.3), speed = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 190, 235) } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, zl)
	zoneList(st, "Orb", { tex = M.TX.Glow, rate = 7 * k, life = { 0.25, 0.4 }, size = tw(0.26), speed = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(150, 230, 255) } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25 }, zl)
end
local function smallStuff(st, k, zl) -- мелочь варианта 4 (мишки, посыпка-конфетти, фантики), k — множитель частоты
	zoneList(st, "Sprinkles", { tex = M.TX.Sprinkles, atlas = true, rate = 18 * k, life = { 0.7, 0.95 }, size = POP(0.08),
		speed = { 0.35, 0.6 }, spread = 180, drag = 2.6, acc = V3(0, -1.2, 0), rs = { -400, 400 }, z = 0, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
	zoneList(st, "Gummies", { tex = M.TX.Gummy, atlas = true, rate = 1.0 * k, life = { 1.1, 1.3 }, size = POP(0.2), speed = { 0.8, 1.1 },
		spread = 180, drag = 1.2, acc = V3(0, -2.0, 0), rot = { -25, 25 }, rs = { -120, 120 }, z = -0.2, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
	zoneList(st, "Sweets", { tex = M.TX.Sweets, atlas = true, rate = 1.2 * k, life = { 1.0, 1.3 }, size = POP(0.18), speed = { 0.7, 1.0 },
		spread = 180, drag = 2.2, acc = V3(0, -1.0, 0), rs = { -260, 260 }, z = -0.1, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
	zoneList(st, "Hearts", { tex = M.TX.Heart, rate = 1.6 * k, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.14 }, { 1, 0.09 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.3, 0.45 },
		spread = 180, drag = 1.6, acc = V3(0, 0.45, 0), rot = { -20, 20 }, le = 0.4, z = -0.2, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
end
-- бегунок: точка по пути f(u) (body-space), сгусток + стоящие блики + крошки (как 4f)
local function runner(st, name, col, rates)
	local r = { pos = V3(), vis = 0 }
	r.glow = src(st, "Glow" .. name, { tex = M.TX.Glow, le = 0.7, rate = rates[1], life = { 0.2, 0.28 }, size = NS({ { 0, 0.2 }, { 1, 0.1 } }),
		tr = NS({ { 0, 0.5 }, { 1, 1 } }), col = ColorSequence.new(col), speed = { 0, 0 }, rot = { 0, 360 }, z = 0.3 }, function() return r.pos, V3(0, 0, 1) end)
	r.glint = src(st, "Glint" .. name, { tex = M.TX.Star4, le = 1, rate = rates[2], life = { 0.35, 0.55 }, size = tw(0.2), speed = { 0, 0 }, z = 0.28,
		tr = NS({ { 0, 0 }, { 1, 0.4 } }), col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, col } }), rot = { 0, 0 } }, function()
		return r.pos + V3(rnd(-0.05, 0.05), rnd(-0.03, 0.03), rnd(-0.08, 0.08)), V3(0, 0, 1) end)
	if rates[3] and rates[3] > 0 then
		r.crumb = src(st, "Crumb" .. name, { tex = M.TX.Sprinkles, atlas = true, le = 0.15, rate = rates[3], life = { 0.5, 0.7 }, size = POP(0.075), speed = { 0.02, 0.08 }, z = 0.2,
			spread = 180, rs = { -200, 200 } }, function() return r.pos, V3(0, 0, 1) end)
	end
	r.set = function(pos, vis) r.pos = pos; r.vis = vis; r.glow.on = vis; r.glint.on = vis; if r.crumb then r.crumb.on = vis end end
	return r
end

-- 4h СОВМЕЩЕНИЕ
local F4h = {}
function F4h.build(st)
	vatBase(st)
	st.gp = zoneSrc(st, "GlitterPink", { tex = M.TX.Sparkle, le = 1, rate = 26, life = { 0.3, 0.5 }, size = tw(0.24), speed = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 160, 220) } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }) }, 7)
	st.gb = zoneSrc(st, "GlitterBlue", { tex = M.TX.Star4, le = 1, rate = 18, life = { 0.25, 0.4 }, size = tw(0.22), speed = { 0, 0 }, rot = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(150, 225, 255) } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }) }, 7, 1.0)
	st.run = {}
	for k = 1, (st.lite and 1 or 2) do
		st.run[k] = runner(st, k, k == 1 and rgb(255, 150, 215) or rgb(150, 225, 255), { 16, 14, 5 })
	end
	local zl = alongZones(-1.8, 1.8, 6, 0.9, 0.3)
	smallStuff(st, 0.35, zl)
	refSmoke(st, 0.6, zl)
end
function F4h.step(st, t, dt)
	local b = vatStep(st, t)
	local d = 0.75 + 0.25 * b
	st.gp.on = d; st.gb.on = d
	for k, r in st.run do
		local u = (t / 1.6 + (k - 1) * 0.5) % 1
		local tau = k == 1 and (0.06 + 0.88 * u) or (0.94 - 0.88 * u)
		local th = u * TAU * 1.5 + k * 2
		local R = (prof(tau) * 1.25 + 0.04) * st.Kc * (math.sin(math.pi * tau) ^ 0.25) * 0.5
		r.set(V3(R * math.cos(th), R * 0.62 * math.sin(th), st.zP - 0.05 + tau * st.Lz), sm(u / 0.1) * (1 - sm((u - 0.9) / 0.1)))
	end
end

-- 4i КАРАМЕЛЬНЫЙ КОКОН
local F4i = {}
function F4i.build(st)
	st.shell = r2Part(st, "Cocoon", "CocoonGlass", rgb(255, 170, 225), Enum.Material.Glass, 0.62)
	if not st.lite then st.rim = r2Part(st, "Cocoon", "CocoonRim", rgb(120, 230, 255), Enum.Material.ForceField, -0.2, M.TEX.CottonFF) end
	-- посыпка течёт внутри к острию: Box-зоны вдоль ножа, EmissionDirection Back = +Z Body
	st.flow = zoneList(st, "Flow", { tex = M.TX.Sprinkles, atlas = true, rate = 22, life = { 0.8, 1.1 }, size = POP(0.075), speed = { 0.35, 0.55 },
		spread = 8, dir = Enum.NormalId.Back, shape = Enum.ParticleEmitterShape.Box, rs = { -200, 200 }, z = 0.3, le = 0.2,
		tr = NS({ { 0, 1 }, { 0.15, 0 }, { 0.85, 0 }, { 1, 1 } }) }, alongZones(-1.85, 1.6, 7, 0.7, 0.15))
	st.tw = zoneList(st, "Twinkle", { tex = M.TX.Star4, rate = 18, life = { 0.25, 0.4 }, size = tw(0.22), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 180, 230) } }), tr = NS({ { 0, 0 }, { 1, 0.25 } }), le = 1, z = 0.35 }, alongZones(-1.85, 1.85, 7, 0.95, 0.3))
	refSmoke(st, 0.5, alongZones(-1.6, 1.6, 4, 1.0, 0.4))
end
function F4i.step(st, t, dt)
	local b = math.sin(t * TAU / 3)
	st.bk = 1
	placeR2(st, st.shell, 1 + 0.015 * b)
	if st.rim then placeR2(st, st.rim, 1.05 + 0.02 * b); st.rim.p.Transparency = 0.05 + 0.15 * b end
end

-- 4j МАРМЕЛАДНАЯ КАПЛЯ
local F4j = {}
function F4j.build(st)
	st.jel = r2Part(st, "Jelly", "JellyOuter", rgb(255, 150, 215), Enum.Material.ForceField, -0.3, M.TEX.CottonFF)
	if not st.lite then st.jin = r2Part(st, "Jelly", "JellyInner", rgb(255, 170, 225), Enum.Material.Neon, 0.72) end
	local zl = { { cf = CFrame.new(0, 0, -0.065), size = V3(0.75, 0.35, 0.75) }, { cf = CFrame.new(0, 0, 0.42), size = V3(0.45, 0.25, 0.5), w = 0.15 } }
	st.candy = zoneList(st, "Floaters", { tex = M.TX.Sweets, atlas = true, rate = 1.6, life = { 1.8, 2.4 }, size = NS({ { 0, 0 }, { 0.15, 0.17 }, { 0.85, 0.17 }, { 1, 0 } }),
		speed = { 0.04, 0.1 }, drag = 0.3, rs = { -40, 40 }, z = 0.45, tr = NS({ { 0, 0 }, { 1, 0 } }) }, zl)
	st.gum = zoneList(st, "FloatGum", { tex = M.TX.Gummy, atlas = true, rate = 0.9, life = { 1.8, 2.4 }, size = NS({ { 0, 0 }, { 0.15, 0.17 }, { 0.85, 0.17 }, { 1, 0 } }),
		speed = { 0.04, 0.1 }, drag = 0.3, rot = { -30, 30 }, rs = { -30, 30 }, z = 0.45, tr = NS({ { 0, 0 }, { 1, 0 } }) }, zl)
	st.bub = zoneList(st, "Bubbles", { tex = M.TX.Glow, rate = 9, life = { 0.7, 1.0 }, size = NS({ { 0, 0.03 }, { 1, 0.07 } }), speed = { 0.08, 0.15 },
		dir = Enum.NormalId.Back, spread = 40, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 210, 240) } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }), le = 0.8, z = 0.5 }, zl)
	st.gl = zoneList(st, "JellyGlint", { tex = M.TX.Star4, rate = 8, life = { 0.25, 0.4 }, size = tw(0.24), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = ColorSequence.new(Color3.new(1, 1, 1)), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.55 }, zl)
	refSmoke(st, 0.45, alongZones(0.4, 1.8, 3, 1.0, 0.3))
end
function F4j.step(st, t, dt)
	local w = math.sin(t * TAU / 1.7) -- желейная «качка»: X и Z в противофазе
	placeR2(st, st.jel, V3(1 + 0.04 * w, 1 + 0.02 * w, 1 - 0.035 * w))
	if st.jin then placeR2(st, st.jin, V3(0.84 - 0.035 * w, 0.8, 0.84 + 0.03 * w), CFrame.new(0, 0, -0.06)) end
end

-- 4k ЛЕДЕНЦОВЫЕ ТРУБКИ
local F4k = {}
local function tubeP(k, s) -- точка оси трубки k (0/1), s 0..1
	local z = 0.28 + s * 1.58
	local a = k * math.pi + s * 1.6 * TAU
	return V3((hw(z) + 0.1) * math.cos(a), 0.2 * math.sin(a), z)
end
function F4k.build(st)
	st.tube = r2Part(st, "Tube", "TubeGlass", rgb(255, 150, 215), Enum.Material.Glass, 0.35)
	if not st.lite then st.tglow = r2Part(st, "Tube", "TubeGlow", rgb(120, 235, 255), Enum.Material.ForceField, 0.0, M.TEX.CottonFF) end
	st.spark = src(st, "TubeFlow", { tex = M.TX.Sparkle, rate = 26, life = { 0.35, 0.5 }, size = tw(0.12), speed = { 0.5, 0.7 }, spread = 3,
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 200, 240) } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.3 }, function()
		local k, s = rng:NextInteger(0, 1), rnd(0.03, 0.9)
		local p = tubeP(k, s); return p, tubeP(k, s + 0.01) - p end)
	st.run = {}
	for k = 0, (st.lite and 0 or 1) do st.run[k + 1] = runner(st, k, k == 0 and rgb(255, 120, 200) or rgb(120, 230, 255), { 18, 16, 4 }) end
	refSmoke(st, 0.4, alongZones(0.3, 1.8, 3, 1.3, 0.4))
end
function F4k.step(st, t, dt)
	local b = math.sin(t * TAU / 2.6)
	placeR2(st, st.tube, 1 + 0.01 * b)
	if st.tglow then placeR2(st, st.tglow, 1.12 + 0.03 * b); st.tglow.p.Transparency = 0.15 + 0.15 * b end
	for i, r in st.run do
		local u = (t / 1.3 + (i - 1) * 0.5) % 1
		r.set(tubeP(i - 1, 0.02 + 0.96 * u), sm(u / 0.08) * (1 - sm((u - 0.9) / 0.1)))
	end
end

-- 4l РАФИНАД
local CUBES = {
	{ c = V3(0.154, 0.008, 0.450), s = 0.24 }, { c = V3(-0.135, -0.012, 0.700), s = 0.20 }, { c = V3(0.117, 0.018, 0.920), s = 0.19 },
	{ c = V3(-0.099, -0.015, 1.150), s = 0.16 }, { c = V3(0.081, 0.030, 1.360), s = 0.14 }, { c = V3(-0.063, -0.017, 1.560), s = 0.12 },
	{ c = V3(0.045, -0.028, 1.740), s = 0.10 }, { c = V3(0.424, 0.008, -0.080), s = 0.26 }, { c = V3(-0.360, -0.029, -0.200), s = 0.22 },
}
local F4l = {}
function F4l.build(st)
	st.cub = r2Part(st, "Cubes", "SugarCubes", rgb(255, 240, 252), Enum.Material.ForceField, -0.4)
	st.core = r2Part(st, "CubeCore", "CubeCore", rgb(255, 120, 205), Enum.Material.Neon, 0.25)
	local zl = {}
	for _, c in CUBES do table.insert(zl, { cf = CFrame.new(c.c), size = V3(c.s, c.s, c.s) * 0.7, w = c.s }) end
	st.tw = zoneList(st, "CubeTwinkle", { tex = M.TX.Star4, rate = 16, life = { 0.25, 0.4 }, size = tw(0.2), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 190, 235) } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.4 }, zl)
	st.hop = src(st, "Hop", { tex = M.TX.Glow, rate = 0, life = { 0.3, 0.35 }, size = NS({ { 0, 0.1 }, { 0.2, 0.45 }, { 1, 0.2 } }),
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 140, 215) } }), tr = NS({ { 0, 0.2 }, { 1, 1 } }), speed = { 0, 0 }, le = 1, z = 0.45 },
		function() return st.hopPos, V3(0, 0, 1) end)
	st.hopPos = CUBES[1].c; st.hopI = 0
	zoneList(st, "SugarDust", { tex = M.TX.Dust, atlas = true, rate = 3, life = { 1.0, 1.4 }, size = NS({ { 0, 0.25 }, { 1, 0.4 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.2 }, { 1, 1 } }), col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(255, 200, 235) } }), speed = { 0.02, 0.05 },
		acc = V3(0, -0.12, 0), le = 0.6, z = 0.1, locked = false }, zl)
	refSmoke(st, 0.4, alongZones(-0.4, 1.8, 3, 1.0, 0.3))
end
local HOP_ORDER = { 9, 8, 1, 2, 3, 4, 5, 6, 7 }
function F4l.step(st, t, dt)
	local b = math.sin(t * TAU / 2.4)
	placeR2(st, st.cub, 1)
	placeR2(st, st.core, 1 + 0.03 * b)
	st.core.p.Transparency = 0.3 - 0.15 * b
	local i = math.floor(t / 0.16) % (#HOP_ORDER + 4) + 1 -- свет перескакивает по кристаллам, пауза 4 шага
	if i ~= st.hopI then
		st.hopI = i
		local c = CUBES[HOP_ORDER[i] or 0]
		if c and dt > 0 then st.hopPos = c.c; shoot(st.hop, 1, st) end
	end
end

-- 4m РАДУЖНАЯ ВОЛНА
local function waveP(s, v)
	local z = -0.25 + s * 2.2
	local inner = hw(math.min(z, 1.9)) * 0.9 + 0.02
	local w = 0.62 * math.sin(math.pi * s) ^ 0.8 * (1 - 0.25 * s)
	return V3(inner + v * w, -0.12 * math.sin(math.pi * v) * math.sin(math.pi * s) - 0.05 * v, z - 0.18 * v * math.sin(math.pi * s))
end
local F4m = {}
function F4m.build(st)
	st.wave = r2Part(st, "Wave", "RainbowWave", Color3.new(1, 1, 1), Enum.Material.Glass, 0.3, M.TEX.Rainbow)
	if not st.lite then st.wff = r2Part(st, "Wave", "WaveShimmer", rgb(255, 160, 230), Enum.Material.ForceField, 0.1, M.TEX.CottonFF) end
	st.gl = src(st, "WaveGlint", { tex = M.TX.Star4, rate = 22, life = { 0.25, 0.4 }, size = tw(0.2), speed = { 0, 0 }, rot = { 0, 0 },
		col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, rgb(200, 230, 255) } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, z = 0.35 }, function()
		return waveP(rnd(0.08, 0.92), rnd(0.1, 0.85)), V3(0, 0, 1) end)
	st.rb = src(st, "WaveRainbow", { tex = M.TX.Rainbow, rate = 4, life = { 0.3, 0.45 }, size = tw(0.3), speed = { 0, 0 }, le = 0.6, z = 0.3,
		tr = NS({ { 0, 0.1 }, { 1, 0.5 } }) }, function() return waveP(rnd(0.1, 0.9), rnd(0.2, 0.8)), V3(0, 0, 1) end)
	st.run = { runner(st, "W", rgb(255, 200, 240), { 18, 14, 0 }) }
	refSmoke(st, 0.45, alongZones(-0.2, 1.8, 3, 1.0, 0.3, 0.25))
end
function F4m.step(st, t, dt)
	local b = math.sin(t * TAU / 2.8)
	placeR2(st, st.wave, V3(1 + 0.03 * b, 1, 1), CFrame.new(-0.14, 0, 0))
	if st.wff then placeR2(st, st.wff, V3(1.04 + 0.04 * b, 1.3, 1.01), CFrame.new(-0.14, 0, 0)); st.wff.p.Transparency = 0.1 + 0.15 * b end
	local u = (t / 1.5) % 1
	st.run[1].set(waveP(0.04 + 0.92 * u, 0.55 + 0.25 * math.sin(u * TAU)), sm(u / 0.1) * (1 - sm((u - 0.9) / 0.1)))
end

-- 4n ТОЛЬКО ЧАСТИЦЫ ПО РЕЦЕПТУ РЕФА (без мешей)
local F4n = {}
function F4n.build(st)
	local zl = alongZones(-1.85, 1.85, 6, 1.0, 0.35)
	refSmoke(st, 1.0, zl)
	refGlints(st, 1.0, zl)
	-- «лепестки» рефа = посыпка-конфетти и конфеты (летят от поверхности медленно, кувыркаются)
	zoneList(st, "Petals", { tex = M.TX.Sprinkles, atlas = true, rate = 7, life = { 1.1, 1.5 }, size = NS({ { 0, 0 }, { 0.1, 0.1 }, { 0.8, 0.09 }, { 1, 0 } }),
		speed = { 0.25, 0.45 }, drag = 1.4, acc = V3(0, -0.15, 0), rs = { -160, 160 }, z = 0, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
	zoneList(st, "Candies", { tex = M.TX.Sweets, atlas = true, rate = 0.9, life = { 1.4, 1.8 }, size = NS({ { 0, 0 }, { 0.12, 0.17 }, { 0.85, 0.15 }, { 1, 0 } }),
		speed = { 0.25, 0.4 }, drag = 1.2, acc = V3(0, -0.1, 0), rs = { -90, 90 }, z = -0.1, locked = false, style = Enum.ParticleEmitterShapeStyle.Surface }, zl)
	-- «шевроны» рефа = сердечки, всплывают вверх, редкие
	zoneList(st, "Hearts", { tex = M.TX.Heart, rate = 0.9, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.12 }, { 1, 0.08 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(200, 150, 255) } }), speed = { 0.2, 0.3 },
		drag = 1.2, acc = V3(0, 0.6, 0), rot = { -15, 15 }, le = 0.6, z = -0.2, locked = false }, zl)
	-- фоновая дымка (тусклая, крупная, позади)
	zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, rgb(150, 110, 230) }, { 1, rgb(70, 140, 200) } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false }, alongZones(-1.2, 1.4, 3, 0.8, 0.2))
end
function F4n.step(st, t, dt) end

VARS['4h'] = F4h; VARS['4i'] = F4i; VARS['4j'] = F4j; VARS['4k'] = F4k; VARS['4l'] = F4l; VARS['4m'] = F4m; VARS['4n'] = F4n
