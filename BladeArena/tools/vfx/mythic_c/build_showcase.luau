-- vfx-mythicC: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicC_v1 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicCFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.
-- Запуск эффектов: _G.MCDriver = require(workspace.VFX_Showcase.MythicC_v1.PreviewDriver:Clone()); _G.MCDriver.start(workspace.VFX_Showcase.MythicC_v1)
local MODULE_SRC = [=====[--!nocheck
-- MythicCFx v1b (vfx-mythicC, 24.11.2026): Mythic-эффекты Fang «Sweet Teddy», Dragon «Toxic», «Sakura», «Jingle Bells». В игре НЕ включён.
-- Правило Daniil (24.11, группа A): у каждого Mythic-ножа СВОЯ ФИРМЕННАЯ МЕХАНИКА (техника/движение/форма), не перекрашенный шаблон.
--   Sweet Teddy — сердцебиение (свет ножа бьётся «тук-тук», на ударе вылетают сердечки);
--   Toxic — кипящая жидкость (пузыри вздуваются и лопаются, капли стекают и падают с гравитацией, испарения);
--   Sakura — ветер (поток лепестков по дуге вдоль клинка: Beam-лента / Trail-вихрь, ветка «расцветает»);
--   Jingle Bells — колокольчики КАЧАЮТСЯ (анимация частей ножа), на каждом «дзынь» — кольцо-волна, ноты, искры.
-- Зоны-эмиттеры сняты с НАСТОЯЩЕЙ геометрии ножа (EditableMesh → k-means → эллипсоиды; measure_zones.luau).
-- API: st = build(body, "T1"|"T2"|"X1"|"X2"|"S1"|"S2"|"J1"|"J2", { lite = bool }); step(st, t, dt) каждый Heartbeat;
-- destroy(st) (возвращает цвета Neon и положение колокольчиков); budget/live — счёт частиц.
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Ring = id(74905868937775) --[[decal 80730338801705]], Notes = id(132739084184472) --[[decal 115990551065927]], PetalBeam = id(77626354389792) --[[decal 75358319856728]],
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_* (Sugar Rush r2)
	Glow = id(1075864321), SmokeSoft = id(14006773822), Snowflake = id(1190797289),
	-- свои (Blender atlas.py / tex2.py; image-id, в комментарии — decal-id; Open Cloud users/7814861363, Approved)
	Heart = id(79223136276742) --[[decal 138925370953382]], Bear = id(89679924624058) --[[decal 82125978075333]], Paw = id(134546495613414) --[[decal 125351228122867]],
	Bubble = id(91519407693095) --[[decal 130931624679320]], Trefoil = id(124477245975733) --[[decal 92009554380041]], Drip = id(115685434271364) --[[decal 125044464112902]], OrangeB = id(138595253228038) --[[decal 101407251734506]],
	Petal = id(83683147664159) --[[decal 82474674749996]], Blossom = id(96158400600098) --[[decal 84793057594770]],
	Bell = id(106100241972485) --[[decal 108871883259743]], StarG = id(105247013799788) --[[decal 116247156694925]], Holly = id(108568898617063) --[[decal 118065813638849]],
	FFHearts = id(75972245580951) --[[decal 84407887269907]], FFBubbles = id(137654330016985) --[[decal 98027297581305]], FFPetals = id(83509289057653) --[[decal 86041213224607]], FFStripes = id(89110547104104) --[[decal 77142723446098]],
}
M.LITE = 0.35
M.DENS = 1.4
local V3, rgb = Vector3.new, Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local function GROW(s) return NS({ { 0, 0 }, { 0.7, s }, { 0.85, s * 1.15 }, { 1, 0 } }) end -- пузырь растёт и лопается
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local SOFT = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.25 }, { 1, 1 } })
local WHITE = Color3.new(1, 1, 1)
local SURF = Enum.ParticleEmitterShapeStyle.Surface
local rng = Random.new()

-- ЗОНЫ (body-space, studs при Body.Size.Z = REFZ): {x,y,z, sx,sy,sz}. +Z = к острию.
local Z = {
	SweetTeddy = { REFZ = 4.0146,
		body = { {0.064,-0.002,-1.848, 0.295,0.262,0.300},{0.026,0.035,-1.571, 0.239,0.283,0.213},{0.037,-0.021,-1.324, 0.267,0.293,0.232},{0.052,0.016,-1.072, 0.257,0.332,0.252},{0.034,0.029,-0.808, 0.268,0.286,0.250},{0.045,-0.094,-0.532, 0.259,0.162,0.280},{0.056,0.081,-0.499, 0.271,0.162,0.237},{0.066,-0.003,0.085, 0.339,0.227,0.213},{0.052,0.003,0.333, 0.380,0.250,0.281},{0.075,-0.004,0.642, 0.360,0.254,0.273},{-0.111,-0.004,0.911, 0.221,0.231,0.402},{0.126,-0.010,0.971, 0.211,0.248,0.321},{0.042,0.006,1.272, 0.363,0.230,0.323},{0.042,0.002,1.593, 0.221,0.159,0.455} },
		glow = { {0.033,0.092,-1.057, 0.138,0.116,0.060},{-0.033,-0.015,-1.057, 0.100,0.138,0.060},{0.111,0.008,-1.056, 0.111,0.120,0.060},{0.052,-0.095,-1.056, 0.140,0.104,0.060},{-0.064,-0.000,0.170, 0.060,0.271,0.243},{-0.099,-0.001,0.422, 0.060,0.269,0.248},{-0.119,-0.002,0.677, 0.060,0.270,0.252},{-0.122,0.005,0.963, 0.060,0.267,0.293},{-0.086,-0.011,1.276, 0.069,0.243,0.295},{-0.001,0.007,1.551, 0.090,0.173,0.273} },
		gems = { {0.008,-0.002,0.448, 0.091,0.287,0.108},{-0.002,-0.003,0.928, 0.076,0.285,0.090},{0.020,-0.000,1.330, 0.060,0.253,0.069} },
		head = { {0.228,-0.024,-0.319, 0.339,0.389,0.254},{-0.051,0.065,-0.135, 0.278,0.430,0.419},{0.229,-0.015,0.026, 0.335,0.384,0.259} },
		heart = { {0.044,-0.001,-1.835, 0.188,0.401,0.201} },
	},
	Toxic = { REFZ = 3.9216,
		body = { {-0.039,-0.020,-1.750, 0.368,0.405,0.435},{-0.040,0.005,-1.343, 0.264,0.326,0.363},{-0.024,-0.005,-1.005, 0.282,0.326,0.339},{-0.039,-0.000,-0.594, 0.266,0.297,0.441},{-0.204,0.006,-0.170, 0.635,0.217,0.416},{0.234,-0.005,0.160, 0.343,0.187,0.465},{-0.046,0.006,0.204, 0.281,0.177,0.286},{-0.050,0.004,0.512, 0.371,0.162,0.316},{0.189,0.001,0.712, 0.275,0.171,0.378},{-0.087,-0.001,0.902, 0.305,0.166,0.348},{0.186,0.002,1.132, 0.303,0.173,0.358},{-0.083,-0.002,1.322, 0.276,0.168,0.366},{0.165,-0.004,1.520, 0.273,0.163,0.355},{-0.016,-0.001,1.766, 0.431,0.160,0.335} },
		glow = { {-0.038,-0.007,-0.298, 0.187,0.235,0.060},{-0.078,0.004,-0.075, 0.216,0.227,0.237},{-0.315,-0.003,-0.072, 0.223,0.220,0.216},{0.326,0.003,-0.069, 0.183,0.216,0.223},{0.134,-0.002,-0.068, 0.207,0.232,0.235},{-0.114,-0.011,0.502, 0.284,0.191,0.360},{0.258,0.003,0.742, 0.221,0.191,0.308},{-0.172,0.006,0.815, 0.208,0.197,0.364},{0.271,-0.002,1.033, 0.221,0.175,0.234},{-0.109,0.010,1.226, 0.333,0.196,0.438},{0.260,0.002,1.257, 0.195,0.190,0.236},{0.041,-0.002,1.642, 0.456,0.131,0.199} },
		badge = { {-0.035,-0.002,-0.070, 0.355,0.375,0.357} },
		bubbles = { {0.297,0.002,-0.079, 0.122,0.356,0.121},{-0.292,0.004,-0.071, 0.085,0.354,0.103} },
		iris = { {-0.035,0.004,-1.766, 0.156,0.580,0.154} },
	},
	Sakura = { REFZ = 3.9212,
		body = { {0.045,0.006,-1.848, 0.331,0.222,0.219},{-0.108,0.010,-1.641, 0.217,0.200,0.301},{0.087,-0.022,-1.595, 0.218,0.212,0.240},{-0.005,0.006,-1.407, 0.301,0.306,0.208},{0.002,-0.022,-1.153, 0.269,0.329,0.199},{-0.001,0.003,-0.888, 0.279,0.336,0.210},{0.058,-0.068,-0.613, 0.245,0.231,0.219},{-0.040,0.077,-0.607, 0.247,0.236,0.224},{0.009,0.002,-0.398, 0.268,0.276,0.212},{0.018,-0.004,-0.176, 0.284,0.204,0.221},{-0.010,0.004,0.153, 0.328,0.194,0.370},{0.028,0.000,0.547, 0.313,0.172,0.418},{0.001,-0.006,1.039, 0.308,0.146,0.486},{-0.002,-0.001,1.563, 0.219,0.105,0.585} },
		glow = { {0.123,-0.001,0.397, 0.060,0.114,0.216},{-0.107,0.001,0.441, 0.114,0.136,0.297},{0.046,0.001,0.590, 0.200,0.211,0.215},{-0.116,-0.001,0.736, 0.060,0.103,0.276},{0.012,-0.004,0.910, 0.272,0.174,0.194},{0.115,-0.002,1.096, 0.060,0.091,0.225},{-0.048,0.002,1.223, 0.187,0.156,0.235},{0.093,-0.000,1.326, 0.095,0.106,0.191},{-0.002,-0.000,1.528, 0.205,0.126,0.192},{-0.003,-0.000,1.763, 0.164,0.060,0.256} },
		flower = { {0.145,0.000,-0.027, 0.409,0.303,0.431},{-0.186,0.000,0.079, 0.345,0.300,0.471},{0.054,0.007,0.299, 0.422,0.302,0.386} },
		petals = { {0.309,0.211,0.682, 0.087,0.070,0.130},{0.262,-0.390,0.762, 0.092,0.124,0.081},{-0.250,0.344,1.039, 0.067,0.081,0.144},{-0.365,-0.284,1.371, 0.117,0.097,0.105} },
		gem = { {0.002,0.003,-1.789, 0.061,0.326,0.062} },
		center = { {0.0,0.0,0.13, 0.12,0.3,0.12} },
	},
	JingleBells = { REFZ = 3.6051,
		body = { {0.003,0.033,-1.633, 0.242,0.263,0.230},{-0.001,0.006,-1.378, 0.273,0.301,0.257},{-0.011,-0.024,-1.131, 0.250,0.306,0.236},{0.007,-0.010,-0.894, 0.263,0.298,0.233},{0.004,0.086,-0.648, 0.257,0.164,0.271},{-0.013,-0.059,-0.573, 0.248,0.202,0.219},{0.085,0.049,-0.272, 0.282,0.208,0.244},{-0.018,-0.067,-0.272, 0.203,0.172,0.240},{-0.134,0.029,-0.183, 0.244,0.210,0.271},{0.138,0.005,-0.043, 0.253,0.197,0.290},{-0.101,-0.003,0.015, 0.250,0.216,0.253},{0.016,-0.005,0.389, 0.303,0.233,0.364},{-0.030,0.003,0.780, 0.243,0.196,0.413},{0.007,-0.001,1.259, 0.162,0.150,0.620} },
		glow = { {-0.079,0.108,-0.044, 0.137,0.060,0.130},{0.062,0.111,0.081, 0.121,0.060,0.114},{0.154,0.039,0.206, 0.060,0.101,0.131},{0.119,-0.065,0.353, 0.107,0.086,0.143},{-0.006,-0.101,0.489, 0.139,0.060,0.134},{0.071,0.015,0.607, 0.060,0.281,0.060},{-0.121,-0.034,0.657, 0.060,0.105,0.168},{-0.092,0.063,0.812, 0.095,0.079,0.156},{-0.005,0.085,0.996, 0.160,0.060,0.206},{0.034,-0.009,1.112, 0.244,0.155,0.150},{0.049,-0.052,1.286, 0.083,0.065,0.186},{0.021,-0.026,1.496, 0.109,0.168,0.151} },
		bells = { {0.394,0.002,-0.310, 0.364,0.395,0.265},{-0.393,0.005,-0.309, 0.375,0.387,0.273} },
		pommel = { {-0.002,0.006,-1.950, 0.240,0.286,0.194} },
		gem = { {-0.001,0.005,-0.287, 0.070,0.530,0.072} },
	},
}
M.ZONES = Z
local KN = { T = "SweetTeddy", X = "Toxic", S = "Sakura", J = "JingleBells" }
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
local function tex(t) return M.RES and M.RES[t] or t end
local function zoneList(st, name, o, zl)
	local s = { zones = {}, rate = (o.rate or 0) * (o.nodens and 1 or M.DENS) * (st.lite and M.LITE or 1), acc = math.random(), avg = (o.life[1] + o.life[2]) / 2, tot = 0, wfn = o.wfn, peak = o.peak or 1,
		onEmit = o.onEmit, accBody = o.accBody, accWorld = o.acc or Vector3.zero, name = name }
	if st.lite and #zl > 4 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	for i, z in zl do
		local p = inst("Part", { Name = "MC_" .. name .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = z.size, CFrame = st.body.CFrame * z.cf * (o.dirCF or CFrame.identity) }, st.f)
		local e = inst("ParticleEmitter", { Name = name, Texture = tex(o.tex), Rate = 0, Lifetime = NumberRange.new(o.life[1], o.life[2]), Size = o.size,
			Transparency = o.tr or OBJ, Color = o.col or ColorSequence.new(WHITE), Speed = NumberRange.new(o.speed[1], o.speed[2]),
			SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), Acceleration = o.acc or Vector3.zero, Drag = o.drag or 0,
			Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360),
			RotSpeed = NumberRange.new(o.rs and o.rs[1] or -30, o.rs and o.rs[2] or 30), LightEmission = o.le or 0, LightInfluence = 0,
			Brightness = o.br or 1, ZOffset = o.z or 0.2, LockedToPart = o.locked ~= false, VelocityInheritance = 0,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top, Orientation = o.orient or Enum.ParticleOrientation.FacingCamera }, p)
		if o.atlas then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true
		elseif o.fb4 then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		table.insert(s.zones, { p = p, e = e, cf = z.cf * (o.dirCF or CFrame.identity), w = z.w, z = z.z })
		s.tot += z.w
	end
	table.insert(st.srcs, s)
	return s
end
-- оболочка: клон меша ножа с ForceField, pad — прибавка к размеру (studs)
local function shell(st, part, col, mask, tr, pad, mul)
	local p = part:Clone()
	p:ClearAllChildren()
	p.Name = "MC_Shell_" .. part.Name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = mask and tex(mask) or ""; p.Transparency = tr; p.Archivable = false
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
local function glints(st, k, zl, c, tx, size, wfn, peak)
	return zoneList(st, "Glint", { tex = tx or M.TX.Star4, rate = 8 * k, life = { 0.2, 0.35 }, size = tw(size or 0.34), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = (tx and tx ~= M.TX.Star4) and { -20, 20 } or { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, wfn = wfn, peak = peak }, zl)
end
local function orbs(st, k, zl, c, size, life, wfn, peak)
	return zoneList(st, "Orb", { tex = M.TX.Glow, rate = 6 * k, life = life or { 0.25, 0.4 }, size = tw(size or 0.28), speed = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, c } }), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25, wfn = wfn, peak = peak }, zl)
end
local function haze(st, k, zl, c1, c2)
	return zoneList(st, "Haze", { tex = M.TX.SmokeSoft, fb4 = true, rate = 1.3 * k, life = { 1.8, 2.4 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), col = CS({ { 0, c1 }, { 1, c2 } }),
		speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = 0.3, z = -0.6, locked = false, nodens = true }, zl)
end
-- бегунок по z (от z0 к z1), ширина w; пиковый множитель 3 (бюджет считается по peak/среднему)
local function runW(z0, z1, w, period, pause, phase)
	return function(st, zone)
		local T = period + (pause or 0)
		local u = ((st.t + (phase or 0) * T) % T) / period
		if u > 1 then return 0 end
		local zr = (z0 + (z1 - z0) * u) * st.k
		return math.exp(-((zone.z - zr) / (w * st.k)) ^ 2) * 3
	end
end
-- сердцебиение «тук-тук … пауза»: два удара за period
local function beat(t, period)
	local u = t % period
	return math.exp(-((u - 0.0) / 0.07) ^ 2) + 0.75 * math.exp(-((u - 0.24) / 0.07) ^ 2) + math.exp(-((u - period) / 0.07) ^ 2)
end
local function beatW(period, base) return function(st) return (base or 0.1) + 3 * beat(st.t, period) end end
-- «треск Гейгера»: случайные пачки
local function geigerW() return function(st) local n = math.noise(st.t * 2.3, st.seed) return n > 0.15 and 3 or 0.25 end end

-- палитры (с модели)
local PINK, PINK_L, PINK_D, HOT, LAVL, CREAM, BROWN = rgb(255, 110, 190), rgb(255, 190, 225), rgb(150, 60, 140), rgb(255, 46, 122), rgb(220, 190, 255), rgb(255, 225, 200), rgb(150, 90, 50)
local TOX, TOX_L, TOX_D, TOX_Y, TOX_O = rgb(124, 255, 30), rgb(210, 255, 140), rgb(25, 70, 15), rgb(240, 255, 60), rgb(255, 140, 20)
local SAK, SAK_L, SAK_D, SAK_G, LEAF = rgb(255, 90, 176), rgb(255, 205, 228), rgb(160, 60, 120), rgb(255, 210, 58), rgb(140, 230, 120)
local RED, RED_L, RED_D, GOLD, GOLD_D, GREEN, ICE, NIGHT = rgb(255, 36, 72), rgb(255, 200, 205), rgb(90, 10, 25), rgb(255, 210, 30), rgb(190, 100, 20), rgb(60, 220, 90), rgb(200, 230, 255), rgb(40, 50, 120)

---------------------------------------------------------------- инструменты фирменных механик
local function lerpC(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
local function nb(st, n) return st.lite and math.max(1, math.floor(n * 0.4 + 0.5)) or n end
-- мгновенный выброс n частиц из источника s (зона j или случайная по весу)
local function burst(st, s, n, j)
	for _ = 1, nb(st, n) do
		local z
		if j then z = s.zones[j] else
			local x = rng:NextNumber() * s.tot
			for _, zz in s.zones do x -= zz.w; if x <= 0 then z = zz; break end end
			z = z or s.zones[1]
		end
		if z then z.e:Emit(1); s.cnt = (s.cnt or 0) + 1 end
	end
end
local function later(st, dt, fn) table.insert(st.events, { t = st.t + dt, fn = fn }) end
-- Neon-части ножа: запоминаем исходный цвет, анимируем, при destroy возвращаем
local function neon(st, names)
	local l = {}
	for _, n in names do
		local p = st.body:FindFirstChild(n)
		if p then st.restore[p] = st.restore[p] or { Color = p.Color, CFrame = st.body.CFrame:ToObjectSpace(p.CFrame) }; table.insert(l, { p = p, c0 = st.restore[p].Color }) end
	end
	return l
end
local function setNeon(l, col, k) for _, n in l do n.p.Color = lerpC(n.c0, col, k) end end
-- держатель (невидимая часть, едет с ножом) для света, Beam и Trail
local function holder(st, name, cfLocal)
	local p = inst("Part", { Name = "MC_" .. name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = V3(0.05, 0.05, 0.05), CFrame = st.body.CFrame * (cfLocal or CFrame.identity) }, st.f)
	table.insert(st.holders, { p = p, cf = cfLocal or CFrame.identity })
	return p
end
local function light(st, pos, col, range)
	local h = holder(st, "Light", CFrame.new(pos * st.k))
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, h)
end
-- точечный эмиттер (зона-точка) в body-координатах
local function point(st, name, o, pos, r)
	r = r or 0.03
	return zoneList(st, name, o, { { cf = CFrame.new(pos * st.k), size = V3(r, r, r) * st.k, w = 1, z = pos.Z * st.k } })
end
local function phaseCross(prev, cur, mark) return (prev < mark and cur >= mark) end

local VARS = {}
---------------------------------------------------------------- SWEET TEDDY — СЕРДЦЕБИЕНИЕ
-- T1 «Удар сердца»: весь нож бьётся светом «тук-тук» (Neon-узор, камни, сердечко-навершие + розовый PointLight);
-- на «тук» от клинка и мишки ВЗРЫВОМ разлетаются объёмные сердечки (быстро вылетают и зависают), за гардой вспыхивает
-- большое сердце-ударная волна; на «тук» потише — горсть сердечек и искры. Между ударами — почти тишина.
VARS.T1 = function(st)
	local Zk = Z.SweetTeddy
	local P = 1.0
	local nl = neon(st, { "Glow", "Gem", "Heart", "Head_Gem" })
	local L = light(st, V3(0, 0, 0.2), HOT, 9)
	local blade = pick(st, Zk.body, zGE(-0.2))
	local hearts = zoneList(st, "HeartBurst", { tex = M.TX.Heart, life = { 0.9, 1.2 }, size = POP(0.2), speed = { 1.0, 1.7 }, drag = 4, acc = V3(0, 0.3, 0),
		rot = { -20, 20 }, rs = { -40, 40 }, le = 0.2, z = -0.05, locked = false, style = SURF }, cat(blade, pick(st, Zk.head)))
	local wave = point(st, "HeartWave", { tex = M.TX.Heart, life = { 0.35, 0.35 }, size = NS({ { 0, 0.5 }, { 1, 1.7 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.35 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, PINK } }), le = 1, z = -0.4 }, V3(0.05, 0, -0.15))
	local spark = zoneList(st, "Spark", { tex = M.TX.Glow, life = { 0.3, 0.45 }, size = tw(0.12), speed = { 0.6, 1.0 }, drag = 3, col = CS({ { 0, WHITE }, { 1, PINK } }),
		le = 1, z = 0.3, locked = false }, pick(st, Zk.glow, zGE(0.0)))
	glints(st, 0.35, pick(st, Zk.glow, zGE(0.0), 0.9), PINK, nil, 0.28)
	dust(st, 0.4, pick(st, Zk.body), WHITE, PINK_L, LAVL, 0.03)
	local prev = 0
	st.upd = function(st, t)
		local u = t % P
		local b = math.min(1, beat(t, P))
		setNeon(nl, rgb(255, 235, 245), b * 0.85)
		L.Brightness = 0.3 + 4.5 * b
		if u < prev then burst(st, hearts, 7); burst(st, wave, 1); burst(st, spark, 5)
		elseif phaseCross(prev, u, 0.24) then burst(st, hearts, 3); burst(st, spark, 3) end
		prev = u
	end
end
-- T2 «Сердце внутри»: нож окутан розовой ForceField-оболочкой с узором сердечек, она бьётся — на ударе вспыхивает
-- и чуть раздувается, внутри оболочки в такт загораются сердечки по всему ножу; после удара из сердечка-навершия и
-- мишки медленно всплывают 1–2 сердечка. Свет навершия и мишки бьётся вместе с оболочкой.
VARS.T2 = function(st)
	local Zk = Z.SweetTeddy
	local P = 1.15
	local sh = shell(st, st.body, rgb(255, 90, 180), M.TX.FFHearts, 0, 0.12 * st.k)
	sh.noBreath = true
	local size0 = sh.p.Size
	local nl = neon(st, { "Heart", "Head_Gem", "Gem" })
	local L = light(st, V3(0, 0, -0.6), PINK, 8)
	local inner = zoneList(st, "HeartIn", { tex = M.TX.Heart, life = { 0.45, 0.6 }, size = POP(0.15), speed = { 0, 0 }, rot = { -15, 15 }, rs = { 0, 0 },
		col = CS({ { 0, WHITE }, { 1, PINK_L } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), le = 0.6, z = 0.32 }, pick(st, Zk.body, nil, 0.8))
	local rise = zoneList(st, "HeartRise", { tex = M.TX.Heart, life = { 1.6, 2.0 }, size = POP(0.17), speed = { 0.05, 0.1 }, acc = V3(0, 0.35, 0), drag = 0.5,
		rot = { -15, 15 }, rs = { -20, 20 }, le = 0.25, z = -0.1, locked = false, style = SURF }, cat(pick(st, Zk.heart, nil, 1.2), pick(st, Zk.head)))
	glints(st, 0.4, pick(st, Zk.gems), HOT, nil, 0.3)
	local prev = 0
	st.upd = function(st, t)
		local u = t % P
		local b = math.min(1, beat(t, P))
		sh.p.Transparency = 0.55 - 0.55 * b
		sh.p.Size = size0 * (1 + 0.05 * b)
		setNeon(nl, rgb(255, 235, 245), b * 0.8)
		L.Brightness = 0.2 + 3.5 * b
		if u < prev then burst(st, inner, 9); later(st, 0.15, function() burst(st, rise, 1) end)
		elseif phaseCross(prev, u, 0.24) then burst(st, inner, 5); later(st, 0.1, function() burst(st, rise, 1) end) end
		prev = u
	end
end
---------------------------------------------------------------- TOXIC — КИПЯЩАЯ ЖИДКОСТЬ
-- X1 «Кипение» (частицы): на зелёных прожилках вздуваются пузыри и ЛОПАЮТСЯ (в момент лопания — брызги-капельки с
-- гравитацией); на нижней кромке клинка набухают капли, отрываются и падают вниз; прожилки «кипят» (Neon мерцает
-- по шуму + зелёный свет); поднимаются ядовитые испарения.
VARS.X1 = function(st)
	local Zk = Z.Toxic
	local nl = neon(st, { "Glow", "Badge_Glow", "Iris_Glow" })
	local L = light(st, V3(0, 0, 0.7), TOX, 8)
	local veins = pick(st, Zk.glow, zGE(0.3), 0.8)
	local splash = zoneList(st, "Splash", { tex = M.TX.Glow, life = { 0.3, 0.4 }, size = NS({ { 0, 0.09 }, { 1, 0.03 } }), speed = { 0.6, 1.0 }, acc = V3(0, -4, 0),
		col = CS({ { 0, TOX_L }, { 1, TOX } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.8, z = 0.35, locked = false, spread = 70 }, veins)
	local BL = 0.8
	zoneList(st, "Bubble", { tex = M.TX.Bubble, rate = 5, life = { BL, BL }, size = GROW(0.16), speed = { 0, 0 }, rot = { 0, 360 }, rs = { 0, 0 },
		tr = NS({ { 0, 0.1 }, { 0.85, 0.1 }, { 1, 1 } }), le = 0.35, br = 1.2, z = 0.3,
		onEmit = function(st, j) later(st, BL * 0.86, function() burst(st, splash, 3, j) end) end }, veins)
	-- капли: набухают на нижней кромке (сдвиг к −X тела = вниз на витрине) и отрываются
	local edge = {}
	for _, z in pick(st, Zk.body, zGE(0.3)) do z.cf = z.cf * CFrame.new(-0.1 * st.k, 0, 0); z.size = V3(0.05, 0.05, z.size.Z * 0.6); table.insert(edge, z) end
	local fall = zoneList(st, "DripFall", { tex = M.TX.Drip, life = { 0.55, 0.65 }, size = NS({ { 0, 0.13 }, { 1, 0.1 } }), speed = { 0, 0 }, acc = V3(0, -9, 0),
		rot = { 0, 0 }, rs = { 0, 0 }, tr = NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }), le = 0.45, z = -0.05, locked = false }, edge)
	local HL = 0.75
	zoneList(st, "DripHang", { tex = M.TX.Drip, rate = 2.2, life = { HL, HL }, size = NS({ { 0, 0 }, { 0.85, 0.13 }, { 1, 0.13 } }), speed = { 0, 0 },
		rot = { 0, 0 }, rs = { 0, 0 }, tr = NS({ { 0, 0.1 }, { 0.97, 0.1 }, { 1, 1 } }), le = 0.45, z = 0.2,
		onEmit = function(st, j) later(st, HL, function() burst(st, fall, 1, j) end) end }, edge)
	wisp(st, 0.9, cat(pick(st, Zk.body, zGE(0.3)), pick(st, Zk.badge)), TOX_L, TOX, TOX_D, 0.18, 0.45)
	haze(st, 0.8, pick(st, Zk.body, zIn(-0.6, 1.3), 1.3), rgb(110, 230, 60), rgb(20, 60, 25))
	st.upd = function(st, t)
		local n = math.noise(t * 3.1, st.seed) * 0.5 + 0.5
		setNeon(nl, TOX_Y, n * 0.8)
		L.Brightness = 0.6 + 2.2 * n
	end
end
-- X2 «Кислотные капли» (Trail): с кромки клинка набухают настоящие Neon-капли, срываются и падают под гравитацией,
-- оставляя тягучий зелёный след (Trail); внизу разбиваются брызгами. Из пузырьков у гарды всплывают крупные пузыри,
-- прожилки кипят, из клинка тяжело поднимаются клубы испарений.
VARS.X2 = function(st)
	local Zk = Z.Toxic
	local nl = neon(st, { "Glow", "Badge_Glow", "Iris_Glow" })
	local L = light(st, V3(0, 0, 0.7), TOX, 8)
	local spots = {}
	for _, z in pick(st, Zk.body, zGE(0.35)) do table.insert(spots, z.cf.Position + V3(-0.13 * st.k, 0, 0)) end
	local drops = {}
	local splash = zoneList(st, "Splash", { tex = M.TX.Glow, life = { 0.3, 0.4 }, size = NS({ { 0, 0.1 }, { 1, 0.03 } }), speed = { 0.7, 1.1 }, acc = V3(0, -5, 0),
		col = CS({ { 0, TOX_L }, { 1, TOX } }), tr = NS({ { 0, 0 }, { 1, 0.4 } }), le = 0.8, z = 0.3, locked = false, spread = 60 },
		{ { cf = CFrame.identity, size = V3(0.05, 0.05, 0.05), w = 1, z = 0 } })
	splash.free = true
	for i = 1, st.lite and 1 or 3 do
		local r = 0.075 * st.k
		local p = inst("Part", { Name = "MC_Drop" .. i, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = TOX, Size = V3(r, r, r),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, st.f)
		local a0 = inst("Attachment", { Position = V3(0, r * 0.45, 0) }, p)
		local a1 = inst("Attachment", { Position = V3(0, -r * 0.45, 0) }, p)
		local tr = inst("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.22, MinLength = 0, FaceCamera = true, LightEmission = 0.8,
			Color = CS({ { 0, TOX_L }, { 1, TOX } }), Transparency = NS({ { 0, 0.1 }, { 1, 1 } }), WidthScale = NS({ { 0, 1 }, { 1, 0.2 } }), Enabled = false }, p)
		table.insert(drops, { p = p, tr = tr, r = r, ph = "wait", tt = st.t + i * 0.45, spot = nil, y = 0, v = 0 })
	end
	zoneList(st, "BubbleUp", { tex = M.TX.Bubble, rate = 2.4, life = { 1.1, 1.4 }, size = NS({ { 0, 0 }, { 0.2, 0.12 }, { 0.85, 0.2 }, { 0.9, 0.24 }, { 1, 0 } }),
		speed = { 0.05, 0.1 }, acc = V3(0, 0.55, 0), drag = 0.8, rs = { 0, 0 }, le = 0.35, z = -0.05, locked = false },
		cat(pick(st, Zk.bubbles, nil, 1.2), pick(st, Zk.glow, zIn(-0.4, 0), 0.7)))
	zoneList(st, "BubbleSkin", { tex = M.TX.Bubble, rate = 3, life = { 0.5, 0.7 }, size = GROW(0.1), speed = { 0, 0 }, rs = { 0, 0 }, le = 0.35, z = 0.3 }, pick(st, Zk.glow, zGE(0.3), 0.7))
	zoneList(st, "Fume", { tex = M.TX.Wisp, atlas = true, rate = 3.2, life = { 1.6, 2.0 }, size = NS({ { 0, 0.5 }, { 1, 1.3 } }),
		tr = NS({ { 0, 1 }, { 0.25, 0.45 }, { 0.7, 0.6 }, { 1, 1 } }), col = CS({ { 0, TOX_L }, { 0.5, TOX }, { 1, TOX_D } }),
		speed = { 0.1, 0.2 }, drag = 0.4, acc = V3(0, 0.5, 0), rs = { -30, 30 }, le = 0.35, z = -0.2, locked = false }, pick(st, Zk.body, zGE(0.2)))
	haze(st, 1.0, pick(st, Zk.body, zIn(-0.6, 1.3), 1.3), rgb(90, 200, 40), rgb(15, 45, 20))
	local G = 9 * st.k / 3.9
	st.upd = function(st, t, dt)
		local n = math.noise(t * 2.4, st.seed) * 0.5 + 0.5
		setNeon(nl, TOX_Y, n * 0.8)
		L.Brightness = 0.6 + 2.2 * n
		local cf = st.body.CFrame
		for _, d in drops do
			if d.ph == "wait" and t >= d.tt then
				d.ph = "form"; d.tt = t; d.spot = spots[math.random(#spots)]; d.p.Transparency = 0.05; d.tr.Enabled = false
			end
			if d.ph == "form" then
				local k = math.clamp((t - d.tt) / 0.7, 0, 1)
				local w = cf:PointToWorldSpace(d.spot)
				d.p.Size = V3(d.r, d.r * (1 + 0.6 * k), d.r) * (0.2 + 0.8 * k)
				d.p.CFrame = CFrame.new(w - V3(0, d.p.Size.Y * 0.5 * k, 0))
				if k >= 1 then d.ph = "fall"; d.y = 0; d.v = 0; d.w0 = d.p.Position; d.tr:Clear(); d.tr.Enabled = true; d.p.Size = V3(d.r, d.r * 1.3, d.r) end
			elseif d.ph == "fall" then
				d.v += G * dt; d.y += d.v * dt
				d.p.CFrame = CFrame.new(d.w0 - V3(0, d.y, 0))
				if d.y > 2.4 * st.k / 3.9 then
					splash.zones[1].p.CFrame = d.p.CFrame; burst(st, splash, 5, 1)
					d.ph = "wait"; d.tt = t + 0.2 + math.random() * 0.6; d.p.Transparency = 1; d.tr.Enabled = false
				end
			end
		end
	end
end
---------------------------------------------------------------- SAKURA — ВЕТЕР
-- S1 «Лепестковый поток» (Beam): три изогнутые ленты-потока лепестков текут дугой от цветка-гарды вдоль клинка к острию
-- и дальше (Beam, текстура лепестков, бегущая UV); у острия лепестки срываются с потока и уносятся ветром;
-- по клинку от гарды к острию поочерёдно распускаются цветы — «ветка расцветает».
VARS.S1 = function(st)
	local Zk = Z.Sakura
	local h = holder(st, "Wind")
	local k = st.k
	local defs = {
		{ V3(0.5, 0.05, -0.25), V3(0.35, 0, 1), V3(-0.15, 0.05, 2.45), V3(-0.5, 0, 1), 1.1, 0.9, 0.32, 1.4, 0.15 },
		{ V3(-0.5, -0.05, -0.1), V3(-0.4, 0, 1), V3(0.2, -0.05, 2.35), V3(0.5, 0, 1), 1.0, 1.0, 0.26, 1.15, 0.25 },
		{ V3(0.1, 0.12, -0.4), V3(0.9, 0, 1), V3(0.0, 0.1, 2.6), V3(-0.9, 0, 1), 1.0, 1.2, 0.2, 1.7, 0.45 },
	}
	for i, d in defs do
		if st.lite and i > 1 then break end
		local a0 = inst("Attachment", { Position = d[1] * k, Axis = d[2].Unit, SecondaryAxis = V3(0, 1, 0) }, h)
		local a1 = inst("Attachment", { Position = d[3] * k, Axis = d[4].Unit, SecondaryAxis = V3(0, 1, 0) }, h)
		inst("Beam", { Attachment0 = a0, Attachment1 = a1, CurveSize0 = d[5] * k, CurveSize1 = d[6] * k, Width0 = d[7] * k * 0.6, Width1 = d[7] * k,
			Texture = tex(M.TX.PetalBeam), TextureMode = Enum.TextureMode.Wrap, TextureLength = 1.1 * k, TextureSpeed = d[8],
			FaceCamera = true, Segments = 24, LightEmission = 0.25, LightInfluence = 0, Brightness = 1.4,
			Transparency = NS({ { 0, 1 }, { 0.18, d[9] }, { 0.75, d[9] }, { 1, 1 } }), Color = CS({ { 0, WHITE }, { 1, SAK_L } }) }, h)
	end
	-- лепестки срываются у острия и уносятся вдоль клинка (ускорение в осях ножа)
	zoneList(st, "PetalOff", { tex = M.TX.Petal, rate = 5, life = { 1.0, 1.4 }, size = POP(0.14), speed = { 0.2, 0.4 }, drag = 0.6, accBody = V3(0.15, 0, 1.4),
		acc = V3(0, -0.15, 0), rs = { -220, 220 }, le = 0.15, z = -0.05, locked = false }, pick(st, Zk.body, zGE(0.9), 1.3))
	zoneList(st, "Bloom", { tex = M.TX.Blossom, rate = 7, life = { 1.1, 1.3 }, size = NS({ { 0, 0 }, { 0.25, 0.17 }, { 0.8, 0.15 }, { 1, 0 } }), speed = { 0, 0 },
		rs = { -15, 15 }, tr = NS({ { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } }), le = 0.3, z = 0.3, wfn = runW(-0.1, 1.8, 0.2, 1.8, 0.7), peak = 0.45 },
		cat(pick(st, Zk.glow, nil, 0.8), pick(st, Zk.flower, nil, 0.6)))
	dust(st, 0.5, pick(st, Zk.body, zGE(-0.3)), WHITE, SAK_L, SAK, 0.0)
end
-- S2 «Вихрь сакуры» (Trail): три светящихся порыва ветра (Trail) закручиваются спиралью вокруг клинка от гарды к острию,
-- сужаясь, и сыплют лепестки, которые подхватывает ветер; на старте каждого витка большой цветок гарды «вздыхает»
-- ореолом-цветком, из сердцевины летит золотая пыльца.
VARS.S2 = function(st)
	local Zk = Z.Sakura
	local h = holder(st, "Vortex")
	local k = st.k
	local PER = 1.6
	local petal = zoneList(st, "PetalShed", { tex = M.TX.Petal, life = { 1.1, 1.5 }, size = POP(0.13), speed = { 0.05, 0.15 }, drag = 0.8, accBody = V3(0, 0, 0.9),
		acc = V3(0, -0.2, 0), rs = { -220, 220 }, le = 0.15, z = -0.05, locked = false }, { { cf = CFrame.identity, size = V3(0.05, 0.05, 0.05), w = 1, z = 0 } })
	petal.free = true
	st.orbits = {}
	for i = 1, st.lite and 1 or 3 do
		local a = inst("Attachment", {}, h)
		local b = inst("Attachment", {}, h)
		local tr = inst("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.5, MinLength = 0, FaceCamera = true, LightEmission = 0.5, LightInfluence = 0,
			Color = CS({ { 0, WHITE }, { 1, SAK } }), Transparency = NS({ { 0, 0.15 }, { 1, 1 } }), WidthScale = NS({ { 0, 1 }, { 1, 0.1 } }) }, h)
		table.insert(st.orbits, { a = a, b = b, tr = tr, ph = (i - 1) / 3, last = 0, acc = 0 })
	end
	local aura = point(st, "BloomAura", { tex = M.TX.Blossom, life = { 0.9, 0.9 }, size = NS({ { 0, 0.35 }, { 1, 1.0 } }), speed = { 0, 0 }, rs = { -10, 10 },
		tr = NS({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, SAK_L } }), le = 0.6, z = -0.3 }, V3(0, 0, 0.13))
	zoneList(st, "Pollen", { tex = M.TX.Glow, rate = 5, life = { 0.8, 1.1 }, size = tw(0.08), speed = { 0.05, 0.12 }, accBody = V3(0, 0, 0.6), acc = V3(0, 0.2, 0), drag = 0.5,
		col = CS({ { 0, WHITE }, { 1, SAK_G } }), tr = NS({ { 0, 0 }, { 1, 0.3 } }), le = 1, z = 0.25, locked = false }, pick(st, Zk.center, nil, 1.6))
	glints(st, 0.4, pick(st, Zk.petals, nil, 1.3), SAK_L)
	local prev = 0
	st.upd = function(st, t, dt)
		local u0 = (t % PER) / PER
		if u0 < prev then burst(st, aura, 1) end
		prev = u0
		for _, o in st.orbits do
			local u = ((t / PER) + o.ph) % 1
			if u < o.last then o.tr:Clear() end
			o.last = u
			local z = (-0.2 + 2.5 * u) * k
			local R = (0.55 - 0.4 * u) * k
			local ang = u * math.pi * 2 * 1.6 + o.ph * math.pi * 2
			local pos = V3(math.cos(ang) * R, math.sin(ang) * R * 0.6, z)
			o.a.Position = pos; o.b.Position = pos + V3(0, 0, 0.09 * k)
			o.acc += dt * (st.lite and 3 or 6)
			if o.acc >= 1 then o.acc -= 1
				petal.zones[1].p.CFrame = st.body.CFrame * CFrame.new(pos); burst(st, petal, 1, 1)
			end
		end
	end
end
---------------------------------------------------------------- JINGLE BELLS — КОЛОКОЛЬЧИКИ КАЧАЮТСЯ И ЗВЕНЯТ
local function bellRig(st, A, P)
	local rig = {}
	for _, n in { "BellUp", "BellDown" } do
		local p = st.body:FindFirstChild(n)
		if p then
			local rel = st.body.CFrame:ToObjectSpace(p.CFrame)
			local sx = rel.Position.X > 0 and 1 or -1
			local piv = V3(rel.Position.X - sx * 0.2 * st.k, rel.Position.Y, rel.Position.Z)
			local parts = { p }
			local o = st.body:FindFirstChild(n .. "_Outline"); if o then table.insert(parts, o) end
			local lst = {}
			for _, q in parts do st.restore[q] = st.restore[q] or { Color = q.Color, CFrame = st.body.CFrame:ToObjectSpace(q.CFrame) }; table.insert(lst, { q = q, rel = st.restore[q].CFrame }) end
			table.insert(rig, { parts = lst, piv = piv, sx = sx, pos = rel.Position })
		end
	end
	return function(t)
		local th = math.rad(A) * math.sin(2 * math.pi * t / P)
		for i, r in rig do
			local a = (i == 1) and th or -th
			local rot = CFrame.new(r.piv) * CFrame.Angles(0, a, 0) * CFrame.new(-r.piv)
			for _, q in r.parts do q.q.CFrame = st.body.CFrame * rot * q.rel end
		end
	end, rig
end
-- J1 «Звон»: бубенцы на гарде по-настоящему качаются (анимация частей ножа); в крайней точке каждого качания —
-- «дзынь»: от колокольчика расходятся два золотых кольца-волны, вылетают ноты и искры, вспыхивают золотой свет и
-- камень-сердцевина; по красной ленте мерцают золотые звёздочки.
VARS.J1 = function(st)
	local Zk = Z.JingleBells
	local P = 1.2
	local swing = bellRig(st, 24, P)
	local nl = neon(st, { "Gem", "Glow" })
	local L = light(st, V3(0, 0, -0.3), GOLD, 9)
	local rings, notes, sparks = {}, {}, {}
	for i, bz in Zk.bells do
		local pos = V3(bz[1] * 1.15, bz[2], bz[3] - 0.08)
		rings[i] = point(st, "Ring" .. i, { tex = M.TX.Ring, life = { 0.55, 0.55 }, size = NS({ { 0, 0.15 }, { 1, 1.7 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
			tr = NS({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, GOLD } }), le = 1, br = 2, z = 0.4 }, pos)
		notes[i] = point(st, "Notes" .. i, { tex = M.TX.Notes, atlas = true, life = { 1.1, 1.4 }, size = POP(0.22), speed = { 0.5, 0.8 }, drag = 2, acc = V3(0, 0.5, 0),
			spread = 50, rot = { -20, 20 }, rs = { -30, 30 }, le = 0.15, z = 0, locked = false }, pos, 0.15)
		sparks[i] = point(st, "Sparks" .. i, { tex = M.TX.Glow, life = { 0.3, 0.45 }, size = tw(0.1), speed = { 1.2, 1.8 }, drag = 4, col = CS({ { 0, WHITE }, { 1, GOLD } }),
			le = 1, z = 0.35, locked = false }, pos, 0.1)
	end
	zoneList(st, "StarTw", { tex = M.TX.StarG, rate = 4, life = { 0.35, 0.55 }, size = tw(0.13), speed = { 0, 0 }, rot = { -20, 20 }, rs = { 0, 0 },
		tr = NS({ { 0, 0 }, { 1, 0.1 } }), le = 0.5, z = 0.32 }, pick(st, Zk.glow, nil, 1.1))
	dust(st, 0.4, pick(st, Zk.body), WHITE, GOLD, GOLD_D, -0.02)
	local prev, flash = 0, 0
	st.upd = function(st, t, dt)
		swing(t)
		local u = (t % P) / P
		local function ding(i) burst(st, rings[i], 1); later(st, 0.09, function() burst(st, rings[i], 1) end); burst(st, notes[i], 2); burst(st, sparks[i], 6); flash = 1 end
		if phaseCross(prev, u, 0.25) then ding(1) elseif phaseCross(prev, u, 0.75) then ding(2) end
		prev = u
		flash = math.max(0, flash - dt * 4)
		setNeon(nl, rgb(255, 245, 200), flash * 0.9)
		L.Brightness = 0.2 + 4 * flash
	end
end
-- J2 «Волна звона»: бубенцы качаются быстрее и мельче; каждый «дзынь» прокатывается ПО КЛИНКУ цепочкой золотых колец
-- от гарды к острию (кольца всё меньше), красная лента вспыхивает бегущим золотым огнём, ноты всплывают по спирали ленты.
VARS.J2 = function(st)
	local Zk = Z.JingleBells
	local P = 0.9
	local swing = bellRig(st, 15, P)
	local L = light(st, V3(0, 0, 0.4), GOLD, 9)
	local chain = {}
	for i, z in { -0.25, 0.35, 0.9, 1.4 } do
		chain[i] = point(st, "RingC" .. i, { tex = M.TX.Ring, life = { 0.45, 0.45 }, size = NS({ { 0, 0.1 }, { 1, 1.4 - 0.25 * i } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 },
			tr = NS({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, GOLD } }), le = 1, br = 2, z = 0.4 }, V3(0, 0, z))
	end
	local ribbon = pick(st, Zk.glow, nil, 0.9)
	local runner = { t0 = -10 }
	local rib = orbs(st, 0, ribbon, GOLD, 0.3, { 0.25, 0.35 })
	local notes = zoneList(st, "Notes", { tex = M.TX.Notes, atlas = true, life = { 1.2, 1.5 }, size = POP(0.18), speed = { 0.1, 0.2 }, acc = V3(0, 0.45, 0), drag = 0.8,
		rot = { -20, 20 }, rs = { -30, 30 }, le = 0.15, z = 0, locked = false, style = SURF }, ribbon)
	local nl = neon(st, { "Glow", "Gem" })
	zoneList(st, "Snow", { tex = M.TX.Snowflake, rate = 2, life = { 1.6, 2.0 }, size = POP(0.1), speed = { 0.03, 0.07 }, acc = V3(0, -0.25, 0),
		rs = { -45, 45 }, col = CS({ { 0, WHITE }, { 1, ICE } }), tr = NS({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), le = 0.8, z = -0.2, locked = false }, pick(st, Zk.body, zGE(0.0), 1.4))
	local prev, flash, ra = 0, 0, 0
	st.upd = function(st, t, dt)
		swing(t)
		local u = (t % P) / P
		local function ding()
			for i = 1, 4 do later(st, (i - 1) * 0.07, function() burst(st, chain[i], 1) end) end
			runner.t0 = t; flash = 1; burst(st, notes, 2)
		end
		if phaseCross(prev, u, 0.25) or phaseCross(prev, u, 0.75) then ding() end
		prev = u
		flash = math.max(0, flash - dt * 3.5)
		L.Brightness = 0.2 + 3.5 * flash
		setNeon(nl, rgb(255, 225, 120), flash * 0.9)
		-- бегущий огонь по ленте: 0.35 с от гарды к острию после каждого «дзынь»
		local rt = (t - runner.t0) / 0.35
		if rt <= 1 then
			ra += dt * (st.lite and 12 or 30)
			local zr = (-0.1 + 1.7 * rt) * st.k
			while ra >= 1 do
				ra -= 1
				local best, bd = 1, 1e9
				for j, z in rib.zones do local d = math.abs(z.z - zr) + rng:NextNumber() * 0.15 * st.k; if d < bd then bd = d; best = j end end
				burst(st, rib, 1, best)
			end
		end
	end
end
M.VARIANTS = VARS

function M.build(body, variant, opts)
	opts = opts or {}
	local old = body:FindFirstChild("MythicCFx"); if old then old:Destroy() end
	local f = inst("Folder", { Name = "MythicCFx" }, nil)
	f:SetAttribute("Variant", variant); f:SetAttribute("Lite", opts.lite == true)
	local knife = KN[variant:sub(1, 1)]
	local st = { body = body, f = f, lite = opts.lite == true, srcs = {}, shells = {}, holders = {}, events = {}, restore = {}, t = 0,
		k = body.Size.Z / Z[knife].REFZ, seed = math.random() * 100 }
	VARS[variant](st)
	f.Parent = body
	return st
end
function M.step(st, t, dt)
	st.t = t
	local cf = st.body.CFrame
	for i, h in st.shells do
		h.p.CFrame = cf * h.rel
		if not h.noBreath then h.p.Transparency = math.clamp(h.base + 0.12 * (0.5 + 0.5 * math.sin(t * math.pi * 2 / 2.6 + i)), 0, 1) end
	end
	for _, h in st.holders do h.p.CFrame = cf * h.cf end
	for _, s in st.srcs do
		if not s.free then for _, z in s.zones do z.p.CFrame = cf * z.cf end end
		if s.accBody then local a = cf:VectorToWorldSpace(s.accBody * st.k) + s.accWorld for _, z in s.zones do z.e.Acceleration = a end end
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
			if n > 0 then
				s.acc -= n
				local tot = s.tot
				local ws
				if s.wfn then ws = {}; tot = 0; for j, z in s.zones do ws[j] = z.w * s.wfn(st, z); tot += ws[j] end end
				if s.wfn then n = math.floor(n * math.min(1, tot / math.max(s.tot, 1e-4)) + rng:NextNumber()) end
				if tot > 1e-4 then
					for _ = 1, n do
						local x = rng:NextNumber() * tot
						for j, z in s.zones do
							x -= ws and ws[j] or z.w
							if x <= 0 then z.e:Emit(1); s.cnt = (s.cnt or 0) + 1; if s.onEmit then s.onEmit(st, j) end; break end
						end
					end
				end
			end
		end
	end
end
function M.budget(st)
	local n = 0
	for _, s in st.srcs do n += s.rate * s.avg * (s.wfn and s.peak or 1) end
	return n
end
-- замер по факту: средне живых частиц (Σ выпущено за T / T × средняя жизнь), включая выбросы на ударах
function M.live(st, T)
	local n = 0
	for _, s in st.srcs do n += (s.cnt or 0) / T * s.avg end
	return n
end
function M.resetCount(st) for _, s in st.srcs do s.cnt = 0 end end
function M.destroy(st)
	for p, r in st.restore do pcall(function() p.Color = r.Color; p.CFrame = st.body.CFrame * r.CFrame end) end
	st.f:Destroy()
end
return M
]=====]
local DRIVER_SRC = [=====[--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicC_v1. Запуск: _G.MCDriver = require(show.PreviewDriver:Clone()); _G.MCDriver.start(show); после снимков — _G.MCDriver.stop() (Studio падал под нагрузкой).
-- Строит варианты MythicCFx на ножах слотов (атрибут MCVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
D.built = built
function D.start(show, api)
	D.stop()
	local M = require(show.MythicCFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MCVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = slot:GetAttribute("Lite") == true }) else warn("[MC] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do local ok, err = pcall(b.M.step, b.st, t, dt); if not ok then warn("[MC] step " .. b.var .. ": " .. tostring(err)); b.st.upd = nil end end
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
local WITH_LOD = false -- true: второй ряд LOD (лёгкая версия по умолчанию, чтобы Studio не падал)
local TITLES = {
	T1 = "Удар сердца", T2 = "Сердце внутри (оболочка)",
	X1 = "Кипение и капли", X2 = "Кислотные капли (Trail)",
	S1 = "Лепестковый поток (Beam)", S2 = "Вихрь сакуры (Trail)",
	J1 = "Звон: кольца у бубенцов", J2 = "Волна звона по клинку",
}
-- vfx-mythicC: скелет витрины Workspace.VFX_Showcase.MythicC_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3).
-- Чужие витрины не трогает. Всё Archivable=false не ставится на стенд (стенд как у FrostBoo_v1), эффекты — Archivable=false.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicC_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicC_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(83.5, 470, -140)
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
part("Backdrop", Vector3.new(64, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(56, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic C v1 — у каждого ножа своя механика: Teddy сердцебиение · Toxic кипение и капли · Sakura ветер · Jingle Bells звон")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { T = KS.Fang.SweetTeddy, X = KS.Dragon.Toxic, S = KS.Dragon.Sakura, J = KS.Dragon.JingleBells }
local NAMES = { T = "SweetTeddy", X = "Toxic", S = "Sakura", J = "JingleBells" }
local slots = {}
local i = 0
for _, k in { "T", "X", "S", "J" } do
	for v = 1, 2 do
		table.insert(slots, { k .. v, -24.5 + i * 7, "C-" .. NAMES[k] .. "-" .. v .. "  " .. TITLES[k .. v] }); i += 1
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in (WITH_LOD and { false, true } or { false }) do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MCVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(knife:GetScale() * 3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and ("C-" .. NAMES[s[1]:sub(1, 1)] .. "-" .. s[1]:sub(2) .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicCFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
-- MCRun для Play не ставим: Studio падал, витрина крутится только по запросу (см. шапку).
show.Parent = SC
return "ok"
