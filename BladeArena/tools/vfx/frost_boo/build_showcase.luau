-- vfx-frostboo: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.FrostBoo_v1 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль FrostBooFx и PreviewDriver встроены строками (исходники рядом: FrostBooFx.luau, PreviewDriver.luau; склейка assemble.py).
-- После запуска эффект крутит плагин BA VFX Preview; вручную: _G.FBDriver = require(workspace.VFX_Showcase.FrostBoo_v1.PreviewDriver:Clone()); _G.FBDriver.start(workspace.VFX_Showcase.FrostBoo_v1)
local MODULE_SRC = [=====[--!nocheck
-- FrostBooFx (vfx-frostboo, 24.11.2026): VFX-варианты для Dragon «Frost Demon» и Dragon «Boo». В игре НЕ включён.
-- Подход = Sugar Rush 4n (утверждён Daniil): частицы РОЖДАЮТСЯ в объёме/на поверхности самого ножа и мерцают на месте,
-- плотно и дымчато, цвета и формы — тематические. Зоны-эмиттеры сняты с НАСТОЯЩЕЙ геометрии ножа (EditableMesh, 2500 точек
-- на меш, k-means → эллипсоиды; см. tools/vfx/frost_boo/measure_zones.luau).
-- Меш-варианты (F3/F4/B3/B4): меш = клон меша самого ножа (Body или его Glow-трещин/струй) с материалом ForceField,
-- поэтому сидит на ноже идеально (тот же угол, та же форма); меш не двигается, ВНУТРИ рождаются и бегут частицы.
-- API: st = build(body, "F1".."F4"|"B1".."B4", { lite = bool }); step(st, t, dt) каждый Heartbeat; destroy(st); budget(st).
-- Частицы эмитятся вручную (Rate = 0), поэтому одинаково работают в Edit и Play.
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_* (Sugar Rush r2): завиток 2x2, пыль-кластер 2x2, звезда
	Glow = id(1075864321), SmokeSoft = id(14006773822), FireAnime = id(16676544947), Embers = id(11187840108),
	Snowflake = id(1190797289), Crystal = id(80860087099484), Runes = id(10713705343), Ghosts = id(105306292428068), Ecto = id(77838381253758),
	Halloween = id(138832302670080), -- тыква / летучая мышь / candy corn / мышь (2x2, Blender, decal 134506697611563)
	FFFrost = id(117996571744211), FFGhost = id(76442931918891), -- маски ForceField (decal 84105847913030 / 125424682542408)
}
M.LITE = 0.35
M.DENS = 1.4 -- общий множитель частоты (проход 2: плотнее, как просит Daniil)
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end -- мерцание: 0 → max → 0
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local GHOST = NS({ { 0, 1 }, { 0.2, 0.3 }, { 0.7, 0.4 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()

-- ЗОНЫ (body-space, studs при Full-масштабе Body.Size.Z = REFZ): {x,y,z, sx,sy,sz}. Сняты с меша ножа.
local Z = {
	FrostDemon = { REFZ = 3.9458,
		body = { { 0.008, 0, -1.633, 0.25, 0.204, 0.418 }, { -0.016, 0.008, -1.271, 0.271, 0.316, 0.327 }, { -0.004, 0.003, -0.942, 0.271, 0.323, 0.285 },
			{ 0.003, -0.005, -0.676, 0.256, 0.333, 0.259 }, { -0.006, 0.007, -0.389, 0.272, 0.345, 0.266 }, { 0.443, 0.002, -0.13, 0.273, 0.263, 0.353 },
			{ -0.216, 0.002, -0.124, 0.372, 0.358, 0.335 }, { 0.153, -0.001, -0.121, 0.289, 0.38, 0.307 }, { 0.012, 0, 0.158, 0.32, 0.32, 0.294 },
			{ -0.58, 0.008, 0.192, 0.258, 0.236, 0.545 }, { 0.603, 0.01, 0.271, 0.227, 0.213, 0.374 }, { 0.027, 0.003, 0.551, 0.307, 0.208, 0.407 },
			{ -0.008, 0.005, 1.036, 0.282, 0.2, 0.5 }, { 0, -0.002, 1.516, 0.21, 0.192, 0.608 } },
		glow = { { -0.024, 0.002, -1.695, 0.231, 0.227, 0.319 }, { 0.003, 0.007, -0.811, 0.261, 0.333, 0.06 }, { -0.011, -0.007, -0.422, 0.215, 0.249, 0.06 },
			{ 0.556, -0.003, 0.179, 0.062, 0.313, 0.206 }, { -0.008, 0.003, 0.213, 0.257, 0.197, 0.214 }, { -0.588, -0.001, 0.241, 0.204, 0.317, 0.392 },
			{ 0.655, 0.028, 0.371, 0.153, 0.305, 0.156 }, { -0.003, 0.001, 0.423, 0.294, 0.2, 0.202 }, { 0.022, -0.004, 0.625, 0.268, 0.198, 0.2 },
			{ -0.018, 0.003, 0.834, 0.227, 0.202, 0.193 }, { -0.025, -0.001, 1.016, 0.239, 0.201, 0.178 }, { 0.009, -0.003, 1.2, 0.234, 0.199, 0.183 },
			{ -0.004, -0.002, 1.402, 0.183, 0.198, 0.203 }, { -0.004, 0.008, 1.629, 0.104, 0.196, 0.297 } },
		shards = { { 0.303, -0.002, 0.705, 0.089, 0.171, 0.214 }, { -0.28, 0, 0.707, 0.06, 0.172, 0.106 }, { -0.242, 0.001, 0.814, 0.06, 0.171, 0.123 } },
		eye = { { 0, 0.003, -0.113, 0.26, 0.42, 0.19 } },
	},
	Boo = { REFZ = 4.1007,
		body = { { -0.019, 0.002, -1.827, 0.155, 0.131, 0.437 }, { 0.004, -0.003, -1.455, 0.236, 0.247, 0.251 }, { 0.006, 0.002, -1.219, 0.267, 0.322, 0.204 },
			{ -0.018, 0.004, -1.034, 0.259, 0.324, 0.194 }, { 0.005, 0.014, -0.829, 0.278, 0.306, 0.198 }, { -0.008, 0.007, -0.622, 0.278, 0.31, 0.192 },
			{ -0.002, -0.004, -0.419, 0.277, 0.303, 0.243 }, { 0.214, 0.033, -0.13, 0.372, 0.4, 0.299 }, { -0.169, -0.014, -0.078, 0.371, 0.407, 0.333 },
			{ 0.163, 0, 0.127, 0.322, 0.369, 0.278 }, { -0.085, 0.008, 0.241, 0.295, 0.329, 0.336 }, { -0.008, -0.002, 0.621, 0.331, 0.219, 0.429 },
			{ 0.001, -0.002, 1.081, 0.268, 0.18, 0.457 }, { 0, -0.004, 1.626, 0.139, 0.14, 0.59 } },
		glow = { { -0.119, -0.002, -0.553, 0.117, 0.066, 0.076 }, { 0.11, 0.006, -0.485, 0.128, 0.121, 0.18 }, { -0.112, 0.009, -0.454, 0.122, 0.125, 0.096 },
			{ -0.017, -0.004, 0.475, 0.06, 0.332, 0.424 }, { 0.03, -0.006, 0.875, 0.063, 0.293, 0.376 }, { -0.022, -0.001, 1.257, 0.06, 0.255, 0.347 },
			{ 0.006, 0.008, 1.609, 0.06, 0.199, 0.351 } },
		gems = { { 0.053, -0.152, -0.061, 0.178, 0.06, 0.2 }, { 0.054, 0.152, -0.052, 0.181, 0.06, 0.2 } },
	},
}
M.ZONES = Z
-- выборки зон: f(z-ряд) → список {cf, size, w, z}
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
local function cat(...) local t = {} for _, l in { ... } do for _, v in l do table.insert(t, v) end end return t end
local function zLE(v) return function(r) return r[3] <= v end end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Archivable = false
	o.Parent = parent
	return o
end
-- набор зон-эмиттеров (LockedToPart: стоящие частицы едут с ножом). o.wfn(st, zone) → множитель веса (бегунок)
local function zoneList(st, name, o, zl)
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "FB_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = o.tex, Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = o.size,
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = o.fb4 == "loop" and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
			if o.fb4 == "loop" then e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true end
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf, w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
-- оболочка: клон меша ножа (или его части) с ForceField. part — исходный MeshPart, pad — прибавка к размеру (studs)
local function shell(st, part, col, tex, tr, pad, mul)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "FB_Shell_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Size = part.Size * (mul or 1) + V3(pad, pad, pad)
	local h = { p = p, rel = st.body.CFrame:ToObjectSpace(part.CFrame), base = tr }
	p.CFrame = st.body.CFrame * h.rel
	p.Parent = st.f
	table.insert(st.shells, h)
	return h
end

-- общие слои рецепта 4n
local function dust(st, k, zl, c1, c2, c3, ay)
	return zoneList(st, "Dust", { tex = M.TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = 0.7, z = 0.1 }, zl)
end
local function wisp(st, k, zl, c1, c2, c3, ay, le)
	return zoneList(st, "Wisp", { tex = M.TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.5, c2 }, { 1, c3 } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, ay, 0), rs = { -25, 25 }, le = le or 0.45, z = -0.15 }, zl)
end
local function glints(st, k, zl, c, tex, size, wfn)
	return zoneList(st, "Glint", { tex = tex or M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = tex and { 0, 360 } or { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn }, zl)
end
local function orbs(st, k, zl, c, size, life, wfn)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25, wfn = wfn }, zl)
end
local function haze(st, k, zl, c1, c2)
	return zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false, nodens = true }, zl)
end
-- бегунок: вес зоны по близости к точке u∈[0,1] вдоль z (от z0 к z1), ширина w
local function runW(z0, z1, w, period, pause)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = (st.t % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		return math.exp(-((zone.z - zr) / (w * st.k)) ^ 2) * 3
	end
end

local ICE_W, ICE, ICE_M, ICE_D, DEEP = rgb(235, 250, 255), rgb(46, 216, 255), rgb(140, 225, 255), rgb(60, 120, 230), rgb(30, 45, 120)
local VIOLET, MAG, INDIGO = rgb(200, 60, 255), rgb(255, 90, 230), rgb(70, 25, 140)
local LAV, LAV_L, CYAN, MINT, PLUM = rgb(168, 108, 255), rgb(230, 215, 255), rgb(60, 242, 255), rgb(150, 255, 220), rgb(60, 30, 110)
local ORANGE, GOLD, GREEN = rgb(255, 140, 40), rgb(255, 200, 90), rgb(130, 255, 160)

local VARS = {}
---------------------------------------------------------------- FROST DEMON
-- F1 «Иней и холодный пар»: лёд/иней. Пыль-иней по всему ножу, холодный пар СТЕКАЕТ вниз (тяжёлый, не всплывает как сладкая дымка),
-- снежинки и звёзды вспыхивают прямо на голубых трещинах клинка, ледяная крошка откалывается, редкие снежинки падают,
-- у демонического глаза — тихие фиолетовые искры.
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
-- F2 «Демоническая стужа»: два характера ножа. Ото льда — иней и кристаллы, которые ВЫРАСТАЮТ на трещинах клинка и тают;
-- от демона — фиолетово-маджентовые завитки и руны поднимаются от глаза и рогов, фиолетовые угольки.
VARS.F2 = function(st)
	local Zk = Z.FrostDemon
	local guard = pick(st, Zk.body, zIn(-0.45, 0.45))
	local blade = pick(st, Zk.glow, zGE(0.35))
	local cracks = pick(st, Zk.glow, zGE(0.35), 0.75)
	wisp(st, 1.1, cat(guard, pick(st, Zk.eye, nil, 1.4)), rgb(255, 170, 255), VIOLET, INDIGO, 0.16, 0.55)
	dust(st, 0.9, cat(blade, pick(st, Zk.body, zLE(-0.45))), WHITE, ICE_M, ICE_D, -0.05)
	zoneList(st, "IceGrow", { tex = M.TX.Crystal, atlas = true, rate = 8, life = { 0.5, 0.8 }, size = POP(0.14), speed = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, ICE } }), tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.55, z = 0.22 }, cracks)
	glints(st, 0.8, cracks, ICE)
	zoneList(st, "Runes", { tex = M.TX.Runes, fb4 = "loop", rate = 2.5, life = { 1.2, 1.6 }, size = NS({ { 0, 0.1 }, { 0.3, 0.2 }, { 1, 0.17 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.25 }, { 1, 1 } }), col = CS({ { 0, rgb(240, 200, 255) }, { 0.5, VIOLET }, { 1, INDIGO } }),
		speed = { 0.04, 0.07 }, acc = V3(0, 0.22, 0), rot = { -15, 15 }, rs = { 0, 0 }, le = 1, br = 1.5, z = -0.1, locked = false }, guard)
	zoneList(st, "Embers", { tex = M.TX.Glow, rate = 6, life = { 0.6, 0.9 }, size = tw(0.09), speed = { 0.1, 0.2 }, acc = V3(0, 0.35, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 210, 255) }, { 1, MAG } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, guard)
	orbs(st, 0.6, pick(st, Zk.shards), VIOLET, 0.26)
	orbs(st, 0.5, pick(st, Zk.eye), MAG, 0.34, { 0.35, 0.5 })
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.5, 1.2), 1.3), rgb(150, 90, 255), rgb(30, 40, 110))
end
-- F3 (меш) «Ледяная корка»: клон меша ножа в ForceField (маска трещин-инея) = тонкая ледяная корка ровно по ножу.
-- Внутри корки иней кристаллизуется (снежинки и звёзды мерцают на месте), по клинку от гарды к острию пробегает
-- холодная волна (бегущие блики), снизу стекает пар.
VARS.F3 = function(st)
	local Zk = Z.FrostDemon
	st.sh1 = shell(st, st.body, rgb(80, 200, 255), M.TX.FFFrost, 0, 0.12 * st.k)
	st.sh2 = shell(st, st.body, rgb(170, 235, 255), "", 0.35, 0.22 * st.k) -- без маски: ровный морозный ореол-кромка
	local all = pick(st, Zk.body, nil, 0.9)
	local cracks = pick(st, Zk.glow, zGE(0.15), 0.8)
	zoneList(st, "Frost", { tex = M.TX.Snowflake, rate = 9, life = { 0.4, 0.6 }, size = tw(0.15), speed = { 0, 0 }, rs = { -30, 30 },
		col = CS({ { 0, WHITE }, { 1, ICE_M } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), le = 1, br = 1.3, z = 0.35 }, all)
	dust(st, 0.6, all, WHITE, ICE_M, ICE_D, -0.04)
	glints(st, 1.4, cracks, ICE, nil, 0.3, runW(0.1, 1.9, 0.25, 1.4, 0.5))
	orbs(st, 1.0, cracks, ICE, 0.22, nil, runW(0.1, 1.9, 0.2, 1.4, 0.5))
	wisp(st, 0.5, pick(st, Zk.glow, zGE(0.3)), ICE_W, ICE_M, DEEP, -0.18, 0.3)
end
-- F4 (меш) «Живые трещины»: клон голубых Neon-трещин ножа (меш Glow) + плавающих осколков в ForceField: трещины
-- «дышат» узором инея. По трещинам бежит свет от гарды к острию, на них растут кристаллики и вспыхивают снежинки.
VARS.F4 = function(st)
	local Zk = Z.FrostDemon
	local g = st.body:FindFirstChild("Glow"); local sg = st.body:FindFirstChild("Shards_Glow")
	if g then st.sh1 = shell(st, g, rgb(120, 240, 255), "", 0, 0.1 * st.k, 1.05) end -- без маски: на тонких трещинах маска даёт кашу
	if sg and not st.lite then st.sh2 = shell(st, sg, rgb(120, 240, 255), "", 0, 0.1 * st.k, 1.08) end
	local cracks = pick(st, Zk.glow, zGE(0.15), 0.8)
	zoneList(st, "IceGrow", { tex = M.TX.Crystal, atlas = true, rate = 5, life = { 0.5, 0.8 }, size = POP(0.12), speed = { 0, 0 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, ICE } }), tr = NS({ { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } }), le = 0.55, z = 0.22 }, cracks)
	glints(st, 1.5, cracks, ICE, M.TX.Snowflake, 0.2, runW(0.1, 1.9, 0.22, 1.2, 0.6))
	orbs(st, 1.2, cracks, ICE, 0.24, nil, runW(0.1, 1.9, 0.18, 1.2, 0.6))
	dust(st, 0.6, pick(st, Zk.body), WHITE, ICE_M, ICE_D, -0.05)
	orbs(st, 0.5, pick(st, Zk.eye), VIOLET, 0.3, { 0.35, 0.5 })
end

---------------------------------------------------------------- BOO
-- B1 «Призрачная дымка»: нож-привидение. Сиреневые завитки поднимаются с волнистого клинка (как его собственные струи),
-- мятная эктоплазма-пыль, милые привидения проявляются на поверхности и медленно всплывают, на струях клинка мерцают
-- голубые звёзды, стоят блуждающие огоньки, у глаз — голубые блики.
VARS.B1 = function(st)
	local Zk = Z.Boo
	local all = pick(st, Zk.body)
	local upper = pick(st, Zk.body, zGE(-0.45))
	local streams = pick(st, Zk.glow, zGE(0.3), 0.9)
	wisp(st, 1.2, upper, rgb(250, 245, 255), LAV, PLUM, 0.13, 0.45)
	dust(st, 1.0, all, WHITE, MINT, LAV, 0.03)
	zoneList(st, "Ghosts", { tex = M.TX.Ghosts, atlas = true, rate = 2.2, life = { 1.6, 2.0 }, size = NS({ { 0, 0.05 }, { 0.2, 0.2 }, { 1, 0.17 } }),
		tr = GHOST, col = CS({ { 0, WHITE }, { 1, LAV_L } }), speed = { 0.05, 0.1 }, acc = V3(0, 0.15, 0), rot = { -14, 14 }, rs = { -15, 15 },
		le = 0.35, br = 1.2, z = -0.15, locked = false, style = SURF }, upper)
	glints(st, 1.0, streams, CYAN)
	orbs(st, 0.8, streams, LAV)
	zoneList(st, "WillO", { tex = M.TX.Glow, rate = 2.5, life = { 0.8, 1.2 }, size = NS({ { 0, 0 }, { 0.3, 0.13 }, { 0.6, 0.1 }, { 1, 0 } }), speed = { 0, 0.03 },
		col = CS({ { 0, WHITE }, { 1, CYAN } }), tr = NS({ { 0, 0.1 }, { 1, 0.4 } }), le = 1, z = 0.2, style = SURF }, upper)
	glints(st, 0.3, pick(st, Zk.gems), CYAN, nil, 0.3)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.5, 1.2), 1.3), rgb(170, 130, 255), PLUM)
end
-- B2 «Хэллоуин-ночь»: тыквы, летучие мыши и candy corn медленно разлетаются с ножа (свой атлас), фиолетово-оранжевые
-- завитки, золотая пыль, зелёные блуждающие огоньки-пламя у головы-призрака, тлеющие оранжевые искры.
VARS.B2 = function(st)
	local Zk = Z.Boo
	local all = pick(st, Zk.body)
	local upper = pick(st, Zk.body, zGE(-0.45))
	local head = pick(st, Zk.body, zIn(-0.3, 0.4))
	local streams = pick(st, Zk.glow, zGE(0.3), 0.9)
	wisp(st, 1.1, upper, rgb(255, 165, 60), rgb(190, 90, 255), PLUM, 0.12, 0.5)
	dust(st, 0.9, all, WHITE, GOLD, ORANGE, -0.03)
	zoneList(st, "Halloween", { tex = M.TX.Halloween, atlas = true, rate = 3.6, life = { 1.4, 1.8 }, size = POP(0.3), speed = { 0.3, 0.45 },
		drag = 1.2, acc = V3(0, 0.05, 0), rot = { -20, 20 }, rs = { -60, 60 }, le = 0.05, z = -0.1, locked = false, style = SURF }, upper)
	zoneList(st, "GhostFire", { tex = M.TX.FireAnime, fb4 = true, rate = 4, life = { 0.45, 0.6 }, size = NS({ { 0, 0.12 }, { 0.3, 0.16 }, { 1, 0 } }),
		speed = { 0, 0.03 }, acc = V3(0, 0.45, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = CS({ { 0, rgb(220, 255, 230) }, { 1, GREEN } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), le = 0.9, br = 1.4, z = 0.15, style = SURF }, head)
	zoneList(st, "Embers", { tex = M.TX.Glow, rate = 5, life = { 0.6, 0.9 }, size = tw(0.08), speed = { 0.08, 0.16 }, acc = V3(0, 0.3, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 230, 160) }, { 1, ORANGE } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, all)
	glints(st, 0.8, streams, GOLD)
	glints(st, 0.3, pick(st, Zk.gems), CYAN, nil, 0.3)
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.5, 1.2), 1.3), rgb(150, 80, 230), rgb(90, 40, 30))
end
-- B3 (меш) «Эктоплазма»: клон меша ножа в ForceField (сиреневая волнистая маска) = призрачная аура ровно по ножу.
-- Внутри ауры мерцает мятная эктоплазма и проявляются крошечные привидения (почти стоят), снизу капает эктоплазма.
VARS.B3 = function(st)
	local Zk = Z.Boo
	st.sh1 = shell(st, st.body, rgb(185, 150, 255), M.TX.FFGhost, 0, 0.1 * st.k)
	local all = pick(st, Zk.body, nil, 0.9)
	local upper = pick(st, Zk.body, zGE(-0.45), 0.9)
	dust(st, 0.8, all, WHITE, MINT, LAV, 0.02)
	zoneList(st, "GhostIn", { tex = M.TX.Ghosts, atlas = true, rate = 3, life = { 0.9, 1.3 }, size = NS({ { 0, 0 }, { 0.25, 0.13 }, { 1, 0.1 } }),
		tr = GHOST, col = CS({ { 0, WHITE }, { 1, LAV_L } }), speed = { 0, 0.02 }, acc = V3(0, 0.05, 0), rot = { -12, 12 }, rs = { -10, 10 },
		le = 0.4, z = 0.3 }, upper)
	glints(st, 1.2, pick(st, Zk.glow, zGE(0.3), 0.9), CYAN, nil, 0.26, runW(0.3, 2.0, 0.3, 1.6, 0.4))
	zoneList(st, "Ecto", { tex = M.TX.Ecto, rate = 1.6, life = { 0.8, 1.0 }, size = POP(0.09), speed = { 0, 0 }, acc = V3(0, -1, 0), rot = { -10, 10 }, rs = { 0, 0 },
		col = CS({ { 0, rgb(225, 255, 250) }, { 1, LAV } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.5, z = -0.05, locked = false }, pick(st, Zk.body, zIn(-0.3, 0.4)))
end
-- B4 (меш) «Души в струях»: клон сиреневых Neon-струй клинка (меш Glow) в ForceField — струи текут волнистым узором;
-- по струям к острию бегут голубые огоньки-души, оставляя стоящие блики; вокруг — лёгкая дымка-пыль.
VARS.B4 = function(st)
	local Zk = Z.Boo
	local g = st.body:FindFirstChild("Glow")
	if g then st.sh1 = shell(st, g, rgb(170, 120, 255), "", 0, 0.11 * st.k, 1.08) end
	local streams = pick(st, Zk.glow, zGE(0.3), 0.9)
	glints(st, 1.6, streams, CYAN, nil, 0.26, runW(0.3, 2.0, 0.25, 1.3, 0.4))
	orbs(st, 1.4, streams, CYAN, 0.24, nil, runW(0.3, 2.0, 0.2, 1.3, 0.4))
	orbs(st, 0.6, streams, LAV, 0.2)
	dust(st, 0.7, pick(st, Zk.body, zGE(-0.45)), WHITE, MINT, LAV, 0.03)
	zoneList(st, "Ghosts", { tex = M.TX.Ghosts, atlas = true, rate = 1.0, life = { 1.6, 2.0 }, size = NS({ { 0, 0.05 }, { 0.2, 0.17 }, { 1, 0.15 } }),
		tr = GHOST, col = CS({ { 0, WHITE }, { 1, LAV_L } }), speed = { 0.05, 0.1 }, acc = V3(0, 0.15, 0), rot = { -14, 14 }, rs = { -15, 15 },
		le = 0.35, z = -0.15, locked = false, style = SURF }, pick(st, Zk.body, zIn(-0.3, 0.4)))
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("FrostBooFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "FrostBooFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = variant:sub(1, 1) == "F" and "FrostDemon" or "Boo"
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, shells = {}, t = 0, k = body.Size.Z / Z[knife].REFZ }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for i, h in st.shells do -- оболочка не двигается, только «дышит» прозрачностью (2.6 с)
		h.p.CFrame = cf * h.rel
		h.p.Transparency = math.clamp(h.base + 0.12 * (0.5 + 0.5 * math.sin(t * math.pi * 2 / 2.6 + i)), 0, 1)
	end
	if dt <= 0 then return end
	for _, s in st.srcs do
		for _, z in s.zones do z.p.CFrame = cf * z.cf end
		if s.rate > 0 then
			s.acc += s.rate * math.min(dt, 0.1)
			local n = math.floor(s.acc)
			if n > 0 then
				s.acc -= n
				local tot = s.tot
				local ws
				if s.wfn then ws = {}; tot = 0; for j, z in s.zones do ws[j] = z.w * s.wfn(st, z); tot += ws[j] end end
				if tot > 1e-4 then
					for _ = 1, n do
						local x = rng:NextNumber() * tot
						for j, z in s.zones do x -= ws and ws[j] or z.w; if x <= 0 then z.e:Emit(1) break end end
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
function M.destroy(st) st.f:Destroy() end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.FrostBoo_v1 (плагин BA VFX Preview в Edit, FBRun в Play).
-- Строит варианты FrostBooFx на ножах слотов (атрибут FBVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.FrostBooFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("FBVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M }) else warn("[FB] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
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
return D
]=====]
-- vfx-frostboo: пересборка витрины Workspace.VFX_Showcase.FrostBoo_v1 (место не сохраняется — запускать после перезапуска Studio).
-- Источник ножей: KnifeFx_v7.Slot09_FrostDemon.FrostDemon_Full и Slot11_Boo.Boo_Full (клоны, эффекты v7 сняты). Чужое не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("FrostBoo_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "FrostBoo_v1"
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
part("Backdrop", Vector3.new(64, 26, 1), CFrame.new(C0 + Vector3.new(3.5, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(40, 1.4, 0.2), CFrame.new(C0 + Vector3.new(3.5, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Frost Demon · Boo — VFX v1 по подходу Sugar Rush 4n  |  1–2 только частицы, 3–4 меш (клон меша ножа)  |  снизу LOD")
local K = require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
local slots = {
	{ "F1", -21, "F1 · Иней и холодный пар" }, { "F2", -14, "F2 · Демоническая стужа" },
	{ "F3", -7, "F3 · меш: Ледяная корка" }, { "F4", 0, "F4 · меш: Живые трещины" },
	{ "B1", 7, "B1 · Призрачная дымка" }, { "B2", 14, "B2 · Хэллоуин-ночь" },
	{ "B3", 21, "B3 · меш: Эктоплазма" }, { "B4", 28, "B4 · меш: Души в струях" },
}
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false, true } do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("FBVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local src = s[1]:sub(1, 1) == "F" and SC.KnifeFx_v7.Slot09_FrostDemon.FrostDemon_Full or SC.KnifeFx_v7.Slot11_Boo.Boo_Full
		local knife = src:Clone(); knife.Name = "Knife"
		K.clear(knife)
		for _, a in knife:GetDescendants() do if a:IsA("Attachment") and a.Name:sub(1, 4) == "FxV7" then a:Destroy() end end
		local fx = knife.Body:FindFirstChild("FxV5"); if fx then fx:Destroy() end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.4, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (s[1] .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "FrostBooFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "FBRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина FrostBoo_v1 крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('FrostBooFx'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Parent = show
show.Parent = SC
return "ok"
