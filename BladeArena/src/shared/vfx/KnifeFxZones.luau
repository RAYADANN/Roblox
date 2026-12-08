--!nocheck
-- KnifeFxZones — «зонные» эффекты скинов (vfx-integrate, 24.11, docs/reports/vfx_integrate_v1.md). Утверждены Daniil 24.11:
--   SugarRush_4n  (Dragon@SugarRush)  = Sugar Rush 4n «только частицы»   — tools/vfx/sugar_mesh/SugarRushMesh.luau (F4n)
--   FrostDemon_F1 (Dragon@FrostDemon) = F1 «Иней и холодный пар»         — tools/vfx/frost_boo/FrostBooFx.luau (VARS.F1)
--   Boo_B2        (Dragon@Boo)        = B2 «Хэллоуин-ночь»               — tools/vfx/frost_boo/FrostBooFx.luau (VARS.B2)
-- Рецепты перенесены 1:1 (текстуры, цвета, жизнь, частоты, зоны). Отличия от витрин — только способ запуска в игре:
--  · зона = невидимая Part, приваренная Weld к Body (как volume() в KnifeFxV5) → едет с ножом в руке, у чужих и в полёте;
--  · вместо ручного Emit по взвешенной случайной зоне — обычный Rate: частота слоя делится по зонам пропорционально весу
--    зоны (статистически то же самое), поэтому не нужен свой Heartbeat; таймлайн/скрытие/LOD — общие из KnifeFxV5/KnifeFxBind;
--  · витрины были ×3 от игровых ножей: позиции зон, размеры, скорости, ускорения и ZOffset частиц умножаются на
--    s = Body.Size.Z / REFZ (REFZ — Body.Size.Z ножа на витрине), так эффект выглядит так же относительно ножа.
-- Зоны с одинаковыми CFrame и размером общие для нескольких слоёв (одна Part — несколько эмиттеров).
-- lite (чужие ножи): частоты ×0.35 и каждая вторая зона, если зон > 4 — как в исходных модулях.
-- API (вызывает только KnifeFxV5.apply): M.has(name) -> bool; M.build(body, folder, name, lite) -> масштаб s
local M = {}
local function id(n) return "rbxassetid://" .. n end
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
M.LITE = 0.35
M.SIZE_MUL = 1.0 -- общий множитель размера частиц в игре (1.0 = как на витрине относительно ножа)

M.TX = {
	-- Sugar Rush (SugarRushMesh.M.TX)
	Sweets = id(111354019526872), Sprinkles = id(82978067716712), Heart = id(243134865), Glow = id(1075864321), SmokeSoft = id(14006773822),
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_*: завиток 2x2, пыль-кластер 2x2, звезда 4 луча
	-- Frost Demon / Boo (FrostBooFx.M.TX)
	FireAnime = id(16676544947), Snowflake = id(1190797289), Crystal = id(80860087099484),
	Halloween = id(138832302670080), -- тыква / летучая мышь / candy corn / мышь (2x2, Blender)
}
local TX = M.TX

---------------------------------------------------------------- общий построитель слоя
-- d — умолчания рецепта: { z = ZOffset, rs = {RotSpeed}, dens = множитель частоты }
-- zl — список зон { cf = CFrame (studs витрины), size = V3 (studs витрины), w = вес }
local function layer(st, name, o, zl, d)
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	local rate = (o.rate or 0) * (o.nodens and 1 or (d.dens or 1)) * (st.lite and M.LITE or 1)
	local tot = 0
	for _, z in zl do tot += z.w end
	if tot <= 0 or rate <= 0 then return end
	local s = st.s
	local sm = s * M.SIZE_MUL
	local function sc(seq) local kp = {} for _, p in seq.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * sm, p.Envelope * sm)) end return NumberSequence.new(kp) end
	for _, z in zl do
		local p = st.part(z)
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = o.tex
		e.Rate = rate * z.w / tot
		e.Lifetime = NumberRange.new(o.life[1], o.life[2])
		e.Size = sc(o.size)
		e.Transparency = o.tr or d.obj
		e.Color = o.col or ColorSequence.new(WHITE)
		e.Speed = NumberRange.new(o.speed[1] * s, o.speed[2] * s)
		e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
		e.Acceleration = (o.acc or Vector3.zero) * s
		e.Drag = o.drag or 0
		e.Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360)
		e.RotSpeed = NumberRange.new(o.rs and o.rs[1] or d.rs[1], o.rs and o.rs[2] or d.rs[2])
		e.LightEmission = o.le or 0
		e.LightInfluence = 0
		e.Brightness = o.br or 1
		e.ZOffset = (o.z or d.z) * s
		e.LockedToPart = o.locked ~= false
		e.VelocityInheritance = 0
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			e.FlipbookMode = o.fb4 == "loop" and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
			if o.fb4 == "loop" then e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true end
		end
		e.Parent = p
	end
end

local R = {}

---------------------------------------------------------------- SUGAR RUSH 4n (SugarRushMesh.luau, раунд 2: F4n + refSmoke + refGlints)
-- Рецепт рефа Daniil (Embossed Flowers): облачка пыли-блёсток, дымные завитки, звёзды и блики-шары у поверхности,
-- посыпка и фантики плывут наружу, редкие сердечки всплывают, тусклая фоновая дымка. Без мешей.
local SR_D = { z = 0.22, rs = { -60, 60 }, obj = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }) }
local function srTw(sz) return NS({ { 0, 0 }, { 0.35, sz }, { 1, 0 } }) end
local function srHw(z) -- полуширина силуэта Dragon по X (studs витрины), как в build_sr2.py
	local lol = 0.5 * math.exp(-((z + 0.065) / 0.33) ^ 2)
	local base = z > 0.3 and (0.19 * math.max(0, (1.93 - z) / 1.63) ^ 0.85 + 0.03) or 0.16
	return math.max(lol, base)
end
local function alongZones(z0, z1, n, rk, ry)
	local zl = {}
	for i = 1, n do
		local z = z0 + (i - 0.5) / n * (z1 - z0)
		local size = V3(srHw(z) * 2 * rk, ry or 0.25, (z1 - z0) / n * 1.1)
		table.insert(zl, { cf = CFrame.new(0, 0, z), size = size, w = size.X * size.Z })
	end
	return zl
end
R.SugarRush_4n = { REFZ = 3.8104, build = function(st)
	local d = SR_D
	local LILAC2, TEAL = rgb(200, 150, 255), rgb(70, 150, 200)
	local zl = alongZones(-1.85, 1.85, 6, 1.0, 0.35)
	-- refSmoke(1.0)
	layer(st, "Wisp", { tex = TX.Wisp, atlas = true, rate = 5, life = { 1.2, 1.6 }, size = NS({ { 0, 0.6 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 140, 215) }, { 0.5, LILAC2 }, { 1, TEAL } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, 0.12, 0), rs = { -25, 25 }, le = 0.5, z = -0.15 }, zl, d)
	layer(st, "Dust", { tex = TX.Dust, atlas = true, rate = 8, life = { 0.9, 1.3 }, size = NS({ { 0, 0.45 }, { 1, 0.75 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 0.4, rgb(150, 235, 255) }, { 1, rgb(255, 150, 220) } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, -0.05, 0), rs = { -15, 15 }, le = 0.7, z = 0.1 }, zl, d)
	-- refGlints(1.0)
	layer(st, "Star4", { tex = TX.Star4, rate = 9, life = { 0.2, 0.35 }, size = srTw(0.3), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, rgb(255, 190, 235) } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, zl, d)
	layer(st, "Orb", { tex = TX.Glow, rate = 7, life = { 0.25, 0.4 }, size = srTw(0.26), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, rgb(150, 230, 255) } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25 }, zl, d)
	-- «лепестки» рефа = посыпка-конфетти и конфеты (летят от поверхности медленно, кувыркаются)
	layer(st, "Petals", { tex = TX.Sprinkles, atlas = true, rate = 7, life = { 1.1, 1.5 }, size = NS({ { 0, 0 }, { 0.1, 0.1 }, { 0.8, 0.09 }, { 1, 0 } }),
		speed = { 0.25, 0.45 }, drag = 1.4, acc = V3(0, -0.15, 0), rs = { -160, 160 }, z = 0, locked = false, style = SURF }, zl, d)
	layer(st, "Candies", { tex = TX.Sweets, atlas = true, rate = 0.9, life = { 1.4, 1.8 }, size = NS({ { 0, 0 }, { 0.12, 0.17 }, { 0.85, 0.15 }, { 1, 0 } }),
		speed = { 0.25, 0.4 }, drag = 1.2, acc = V3(0, -0.1, 0), rs = { -90, 90 }, z = -0.1, locked = false, style = SURF }, zl, d)
	-- «шевроны» рефа = сердечки, всплывают вверх, редкие
	layer(st, "Hearts", { tex = TX.Heart, rate = 0.9, life = { 1.3, 1.7 }, size = NS({ { 0, 0 }, { 0.2, 0.12 }, { 1, 0.08 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(200, 150, 255) } }), speed = { 0.2, 0.3 },
		drag = 1.2, acc = V3(0, 0.6, 0), rot = { -15, 15 }, le = 0.6, z = -0.2, locked = false }, zl, d)
	-- фоновая дымка (тусклая, крупная, позади)
	layer(st, "Haze", { tex = TX.SmokeSoft, fb4 = true, rate = 1.3, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, rgb(150, 110, 230) }, { 1, rgb(70, 140, 200) } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false }, alongZones(-1.2, 1.4, 3, 0.8, 0.2), d)
end }

---------------------------------------------------------------- FROST DEMON F1 / BOO B2 (FrostBooFx.luau)
-- Зоны сняты с меша ножа (EditableMesh, k-means → эллипсоиды): {x,y,z, sx,sy,sz} в studs витрины (Body.Size.Z = REFZ).
local FB_D = { z = 0.2, rs = { -30, 30 }, dens = 1.4, obj = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } }) } -- dens = FrostBooFx.M.DENS
local function fbTw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function fbPOP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local ZFD = {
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
	eye = { { 0, 0.003, -0.113, 0.26, 0.42, 0.19 } },
}
local ZBOO = {
	body = { { -0.019, 0.002, -1.827, 0.155, 0.131, 0.437 }, { 0.004, -0.003, -1.455, 0.236, 0.247, 0.251 }, { 0.006, 0.002, -1.219, 0.267, 0.322, 0.204 },
		{ -0.018, 0.004, -1.034, 0.259, 0.324, 0.194 }, { 0.005, 0.014, -0.829, 0.278, 0.306, 0.198 }, { -0.008, 0.007, -0.622, 0.278, 0.31, 0.192 },
		{ -0.002, -0.004, -0.419, 0.277, 0.303, 0.243 }, { 0.214, 0.033, -0.13, 0.372, 0.4, 0.299 }, { -0.169, -0.014, -0.078, 0.371, 0.407, 0.333 },
		{ 0.163, 0, 0.127, 0.322, 0.369, 0.278 }, { -0.085, 0.008, 0.241, 0.295, 0.329, 0.336 }, { -0.008, -0.002, 0.621, 0.331, 0.219, 0.429 },
		{ 0.001, -0.002, 1.081, 0.268, 0.18, 0.457 }, { 0, -0.004, 1.626, 0.139, 0.14, 0.59 } },
	glow = { { -0.119, -0.002, -0.553, 0.117, 0.066, 0.076 }, { 0.11, 0.006, -0.485, 0.128, 0.121, 0.18 }, { -0.112, 0.009, -0.454, 0.122, 0.125, 0.096 },
		{ -0.017, -0.004, 0.475, 0.06, 0.332, 0.424 }, { 0.03, -0.006, 0.875, 0.063, 0.293, 0.376 }, { -0.022, -0.001, 1.257, 0.06, 0.255, 0.347 },
		{ 0.006, 0.008, 1.609, 0.06, 0.199, 0.351 } },
	gems = { { 0.053, -0.152, -0.061, 0.178, 0.06, 0.2 }, { 0.054, 0.152, -0.052, 0.181, 0.06, 0.2 } },
}
local function pick(list, cond, grow)
	local g = grow or 1
	local zl = {}
	for _, r in list do
		if not cond or cond(r) then
			local size = V3(r[4], r[5], r[6]) * g
			table.insert(zl, { cf = CFrame.new(r[1], r[2], r[3]), size = size, w = size.X * size.Z })
		end
	end
	return zl
end
local function cat(...) local t = {} for _, l in { ... } do for _, v in l do table.insert(t, v) end end return t end
local function zGE(v) return function(r) return r[3] >= v end end
local function zIn(a, b) return function(r) return r[3] >= a and r[3] <= b end end
-- общие слои рецепта 4n (FrostBooFx: dust / wisp / glints / orbs / haze)
local function dust(st, k, zl, c1, c2, c3, ay)
	layer(st, "Dust", { tex = TX.Dust, atlas = true, rate = 8 * k, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.45, c2 }, { 1, c3 } }),
		speed = { 0.03, 0.08 }, drag = 0.5, acc = V3(0, ay or -0.05, 0), rs = { -15, 15 }, le = 0.7, z = 0.1 }, zl, FB_D)
end
local function wisp(st, k, zl, c1, c2, c3, ay, le)
	layer(st, "Wisp", { tex = TX.Wisp, atlas = true, rate = 5 * k, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 0.5, c2 }, { 1, c3 } }),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, ay, 0), rs = { -25, 25 }, le = le or 0.45, z = -0.15 }, zl, FB_D)
end
local function glints(st, k, zl, c, size)
	layer(st, "Glint", { tex = TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = fbTw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, zl, FB_D)
end
local function orbs(st, k, zl, c, size)
	layer(st, "Orb", { tex = TX.Glow, rate = 6 * k, life = { 0.25, 0.4 }, size = fbTw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25 }, zl, FB_D)
end
local function haze(st, k, zl, c1, c2)
	layer(st, "Haze", { tex = TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false, nodens = true }, zl, FB_D)
end
local ICE_W, ICE, ICE_M, ICE_D, DEEP = rgb(235, 250, 255), rgb(46, 216, 255), rgb(140, 225, 255), rgb(60, 120, 230), rgb(30, 45, 120)
local VIOLET, PLUM = rgb(200, 60, 255), rgb(60, 30, 110)
local CYAN, ORANGE, GOLD, GREEN = rgb(60, 242, 255), rgb(255, 140, 40), rgb(255, 200, 90), rgb(130, 255, 160)

-- F1 «Иней и холодный пар»: пыль-иней по всему ножу, холодный пар СТЕКАЕТ вниз, снежинки и звёзды вспыхивают прямо
-- на голубых трещинах клинка, ледяная крошка откалывается, редкие снежинки падают, у демонического глаза — фиолетовые искры.
R.FrostDemon_F1 = { REFZ = 3.9458, build = function(st)
	local all = pick(ZFD.body)
	local blade = pick(ZFD.glow, zGE(0.15))
	local cracks = pick(ZFD.glow, zGE(0.15), 0.8)
	dust(st, 1.15, all, WHITE, ICE_M, ICE_D, -0.06)
	wisp(st, 1.0, cat(pick(ZFD.body, zGE(-0.45)), blade), ICE_W, ICE_M, DEEP, -0.16, 0.35)
	layer(st, "Flake", { tex = TX.Snowflake, rate = 8, life = { 0.35, 0.55 }, size = fbTw(0.22), speed = { 0, 0 }, rs = { -40, 40 },
		col = CS({ { 0, WHITE }, { 1, ICE_M } }), tr = NS({ { 0, 0 }, { 1, 0.15 } }), le = 1, br = 1.4, z = 0.32 }, cracks, FB_D)
	glints(st, 1.0, cracks, ICE)
	orbs(st, 0.8, cracks, ICE)
	layer(st, "IceChip", { tex = TX.Crystal, atlas = true, rate = 4, life = { 1.0, 1.4 }, size = fbPOP(0.12), speed = { 0.12, 0.25 },
		drag = 1.2, acc = V3(0, -0.5, 0), rs = { -200, 200 }, col = CS({ { 0, ICE_W }, { 1, ICE } }), le = 0.3, z = -0.05, locked = false, style = SURF }, blade, FB_D)
	layer(st, "SnowFall", { tex = TX.Snowflake, rate = 2.5, life = { 1.6, 2.0 }, size = fbPOP(0.1), speed = { 0.03, 0.07 }, acc = V3(0, -0.25, 0),
		rs = { -45, 45 }, col = CS({ { 0, WHITE }, { 1, ICE_M } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.8, z = -0.2, locked = false }, all, FB_D)
	layer(st, "DemonSpark", { tex = TX.Glow, rate = 4, life = { 0.5, 0.8 }, size = fbTw(0.12), speed = { 0.05, 0.12 }, acc = V3(0, 0.35, 0),
		col = CS({ { 0, rgb(255, 220, 255) }, { 1, VIOLET } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25, locked = false }, pick(ZFD.eye), FB_D)
	haze(st, 1.0, pick(ZFD.body, zIn(-0.5, 1.2), 1.3), rgb(110, 170, 255), DEEP)
end }

-- B2 «Хэллоуин-ночь»: тыквы, летучие мыши и candy corn медленно разлетаются с ножа (свой атлас), фиолетово-оранжевые
-- завитки, золотая пыль, зелёные огоньки-пламя у головы-призрака, тлеющие оранжевые искры.
R.Boo_B2 = { REFZ = 4.1007, build = function(st)
	local all = pick(ZBOO.body)
	local upper = pick(ZBOO.body, zGE(-0.45))
	local head = pick(ZBOO.body, zIn(-0.3, 0.4))
	local streams = pick(ZBOO.glow, zGE(0.3), 0.9)
	wisp(st, 1.1, upper, rgb(255, 165, 60), rgb(190, 90, 255), PLUM, 0.12, 0.5)
	dust(st, 0.9, all, WHITE, GOLD, ORANGE, -0.03)
	layer(st, "Halloween", { tex = TX.Halloween, atlas = true, rate = 3.6, life = { 1.4, 1.8 }, size = fbPOP(0.3), speed = { 0.3, 0.45 },
		drag = 1.2, acc = V3(0, 0.05, 0), rot = { -20, 20 }, rs = { -60, 60 }, le = 0.05, z = -0.1, locked = false, style = SURF }, upper, FB_D)
	layer(st, "GhostFire", { tex = TX.FireAnime, fb4 = true, rate = 4, life = { 0.45, 0.6 }, size = NS({ { 0, 0.12 }, { 0.3, 0.16 }, { 1, 0 } }),
		speed = { 0, 0.03 }, acc = V3(0, 0.45, 0), rot = { -10, 10 }, rs = { 0, 0 }, col = CS({ { 0, rgb(220, 255, 230) }, { 1, GREEN } }),
		tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), le = 0.9, br = 1.4, z = 0.15, style = SURF }, head, FB_D)
	layer(st, "Embers", { tex = TX.Glow, rate = 5, life = { 0.6, 0.9 }, size = fbTw(0.08), speed = { 0.08, 0.16 }, acc = V3(0, 0.3, 0), drag = 0.5,
		col = CS({ { 0, rgb(255, 230, 160) }, { 1, ORANGE } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.2, locked = false, style = SURF }, all, FB_D)
	glints(st, 0.8, streams, GOLD)
	glints(st, 0.3, pick(ZBOO.gems), CYAN, 0.3)
	haze(st, 1.0, pick(ZBOO.body, zIn(-0.5, 1.2), 1.3), rgb(150, 80, 230), rgb(90, 40, 30))
end }

M.RECIPES = R
function M.has(name) return R[name] ~= nil end

-- Строит рецепт в папку folder (FxV5 на Body). Возвращает масштаб s.
function M.build(body, folder, name, lite)
	local r = R[name]; assert(r, "KnifeFxZones: no recipe " .. tostring(name))
	local s = math.max(0.01, body.Size.Z / r.REFZ)
	local parts = {}
	local st = { lite = lite == true, s = s }
	function st.part(z) -- одна Part на зону (общая для слоёв): CFrame и размер в studs витрины → × s
		local key = string.format("%.4f,%.4f,%.4f|%.4f,%.4f,%.4f", z.cf.X, z.cf.Y, z.cf.Z, z.size.X, z.size.Y, z.size.Z)
		local p = parts[key]
		if p then return p end
		p = Instance.new("Part")
		p.Name = "FxZone"
		p.Size = z.size * s
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		local c0 = CFrame.new(z.cf.Position * s)
		p.CFrame = body.CFrame * c0
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = body, p, c0
		w.Parent = p
		p.Parent = folder
		parts[key] = p
		return p
	end
	r.build(st)
	return s
end

return M
