--!nocheck
-- _Build — (re)creates the hand-tuned rarity templates under ServerStorage.RobotRarityVFX.
-- Run: require(game.ServerStorage.RobotRarityVFX._Build).build()
-- Numbers are authored for a reference part side of diagonal 4 studs (RarityVfx.REF).
local M = {}
local function id(n) return "rbxassetid://" .. n end
local V3, rgb = Vector3.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local function NS(t) if type(t) == "number" then return NumberSequence.new(t) end local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t)
	if typeof(t) == "ColorSequence" then return t end
	if typeof(t) == "Color3" then return ColorSequence.new(t) end
	local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k)
end

M.TX = {
	-- own (Blender, 26.11.2026, docs/vfx_rarity_ladder.md) — all 2x2 atlases, white glyph + soft halo
	code = id(139663608033845), root = id(123024630516644), cipher = id(105859755112593), hazard = id(122375725318197),
	bug = id(76799408824005), skull = id(73564749306653), eye = id(140347146321078), err = id(105385437495605),
	power = id(117731519324763), gear = id(118977188167494), kernel = id(106968481552584), segv = id(96265195557156),
	bsod = id(105466253180448), hex = id(85319181058616), bolt = id(102059085058014), shard = id(107832392220956),
	pixel = id(135653104162194), brick = id(102633510091460), glitch = id(112509317224694), drip = id(120175016618975),
	-- shared with BladeArena item VFX (same owner)
	glow = id(1075864321), smoke = id(14006773822), wisp = id(79070312260217), dust = id(74232493728813),
	star = id(123734606274734), fire = id(16676544947),
}
local TX = M.TX
local ATLAS = { code = 1, root = 1, cipher = 1, hazard = 1, bug = 1, skull = 1, eye = 1, err = 1, power = 1, gear = 1, kernel = 1,
	segv = 1, bsod = 1, hex = 1, bolt = 1, shard = 1, pixel = 1, brick = 1, glitch = 1, drip = 1, wisp = 1, dust = 1 }

-- common curves
local function tw(sz) return NS({ { 0, 0 }, { 0.4, sz }, { 1, 0 } }) end                  -- twinkle
local function pop(sz) return NS({ { 0, 0 }, { 0.12, sz * 1.2 }, { 0.25, sz }, { 1, sz * 0.85 } }) end
local function grow(a, b) return NS({ { 0, a }, { 1, b } }) end
local FADE = NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } })
local INOUT = NS({ { 0, 1 }, { 0.2, 0.05 }, { 0.75, 0.15 }, { 1, 1 } })
local FLICK = NS({ { 0, 1 }, { 0.08, 0 }, { 0.45, 0.1 }, { 0.5, 0.75 }, { 0.56, 0.05 }, { 0.85, 0.2 }, { 1, 1 } })
local BLINK = NS({ { 0, 0 }, { 0.6, 0 }, { 0.61, 1 }, { 1, 1 } })
local SOFT = function(a) return NS({ { 0, 1 }, { 0.25, a }, { 0.7, a + (1 - a) * 0.3 }, { 1, 1 } }) end

-- particle factory. o: tex, rate, life{a,b}, size, tr, col, speed{a,b}, spread, acc, drag, rot{a,b}, rs{a,b}, le, br, z,
-- locked, style ("Volume"/"Surface"), dir (NormalId), fb4 ("oneshot"/"loop"), alpha (true = not additive: le 0)
local function P(name, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = TX[o.tex] or o.tex
	e.Rate = o.rate or 2
	e.Lifetime = NumberRange.new(o.life[1], o.life[2])
	e.Size = typeof(o.size) == "number" and NumberSequence.new(o.size) or o.size
	e.Transparency = o.tr or FADE
	e.Color = CS(o.col or WHITE)
	e.Speed = NumberRange.new(o.speed and o.speed[1] or 0, o.speed and o.speed[2] or 0)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration = o.acc or Vector3.zero
	e.Drag = o.drag or 0
	e.Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 0)
	e.RotSpeed = NumberRange.new(o.rs and o.rs[1] or 0, o.rs and o.rs[2] or 0)
	e.LightEmission = o.le or (o.alpha and 0 or 1)
	e.LightInfluence = o.alpha and 0.15 or 0
	e.Brightness = o.br or 1.4
	e.ZOffset = o.z or 0.35
	e.LockedToPart = o.locked == true
	e.VelocityInheritance = 0
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = o.style == "Surface" and Enum.ParticleEmitterShapeStyle.Surface or Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = o.dir or Enum.NormalId.Top
	local key = (typeof(o.tex) == "string" and ATLAS[o.tex]) and o.tex
	if key then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(0)
		e.FlipbookStartRandom = true
	elseif o.fb4 then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	if o.squash then e.Squash = o.squash end
	return e
end

local function glints(col, rate, size) -- star glints on the glowing details (shared building block)
	return P("Glint", { tex = "star", rate = rate, life = { 0.25, 0.4 }, size = tw(size or 0.45), col = CS({ { 0, WHITE }, { 1, col } }),
		tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 45 }, z = 0.5 })
end
local function dust(col, rate, size, rise)
	return P("Dust", { tex = "dust", rate = rate, life = { 1.0, 1.5 }, size = grow(size or 0.35, (size or 0.35) * 1.5),
		tr = NS({ { 0, 1 }, { 0.2, 0.25 }, { 0.75, 0.45 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 0.35, col }, { 1, col } }),
		speed = { 0.05, 0.15 }, drag = 0.6, acc = V3(0, rise or 0.15, 0), rs = { -20, 20 }, rot = { 0, 360 }, le = 0.8, z = 0.2 })
end
local function haloGlow(col, rate, size, tr)
	return P("Halo", { tex = "glow", rate = rate, life = { 0.5, 0.8 }, size = NS({ { 0, size * 0.6 }, { 0.4, size }, { 1, size * 1.1 } }),
		tr = NS({ { 0, 1 }, { 0.35, tr or 0.8 }, { 1, 1 } }), col = col, le = 1, z = -0.2 })
end

-- RECIPES: rank -> { name, key, layers = { Mesh = {...}, Detail = {...}, Aura = {...} }, orbit = {...}, light = {...} }
local R = {}

R[0] = { "Common", "common" }
R[1] = { "Uncommon", "uncommon" }
R[2] = { "Rare", "rare", Detail = { glints(rgb(90, 160, 255), 1.6, 0.4) } }
R[3] = { "Epic", "epic",
	Detail = { glints(rgb(180, 110, 255), 2.4, 0.45) },
	Mesh = { dust(rgb(150, 80, 230), 2, 0.3) } }
R[4] = { "Legendary", "legendary",
	Detail = { glints(rgb(255, 200, 80), 3, 0.5),
		P("Orb", { tex = "glow", rate = 2, life = { 0.3, 0.5 }, size = tw(0.45), col = rgb(255, 210, 120), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }) }) },
	Mesh = { dust(rgb(255, 180, 60), 3, 0.32, 0.3) } }

-- 5 Supercharged — "Overvolt": small orange arcs crackle across the shell, hot sparks spit from the glow strips
R[5] = { "Supercharged", "surcharge",
	Mesh = { P("Arc", { tex = "bolt", rate = 3.5, life = { 0.1, 0.18 }, size = NS({ { 0, 0.55 }, { 1, 0.7 } }), tr = BLINK,
		col = CS({ { 0, rgb(255, 245, 200) }, { 1, rgb(255, 150, 50) } }), rot = { 0, 360 }, locked = true, br = 2, z = 0.5 }) },
	Detail = { P("Spark", { tex = "star", rate = 6, life = { 0.3, 0.5 }, size = NS({ { 0, 0.22 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 1, rgb(255, 130, 40) } }),
		speed = { 3, 5 }, spread = 70, drag = 4, acc = V3(0, -6, 0), squash = NS({ { 0, -0.6 }, { 1, 0 } }), z = 0.5 }),
		haloGlow(rgb(255, 140, 50), 1.5, 1.2, 0.75) } }

-- 6 Cracked — "Fracture": glowing pink shards flake off and drop, crack-glints on the details
R[6] = { "Cracked", "cracke",
	Mesh = { P("Shard", { tex = "shard", rate = 3, life = { 1.0, 1.4 }, size = pop(0.3), col = CS({ { 0, rgb(255, 220, 240) }, { 0.4, rgb(240, 90, 170) }, { 1, rgb(150, 30, 90) } }),
		speed = { 0.4, 0.9 }, spread = 60, acc = V3(0, -4, 0), drag = 0.5, rot = { 0, 360 }, rs = { -200, 200 }, br = 1.6 }),
		dust(rgb(235, 80, 160), 1.5, 0.3, -0.1) },
	Detail = { glints(rgb(255, 110, 190), 2.5, 0.5) } }

-- 7 Hacked — "Injection": teal-green code bits (0 1 </> {}) crawl up the surface, glitch bars blink on the details
R[7] = { "Hacked", "hacke",
	Mesh = { P("Code", { tex = "code", rate = 4, life = { 1.1, 1.6 }, size = pop(0.4), tr = FLICK,
		col = CS({ { 0, rgb(200, 255, 230) }, { 0.3, rgb(60, 255, 170) }, { 1, rgb(30, 194, 209) } }),
		speed = { 0.35, 0.6 }, spread = 10, dir = Enum.NormalId.Top, drag = 0.3, br = 1.8, z = 0.6 }) },
	Detail = { P("GlitchBar", { tex = "glitch", rate = 2.5, life = { 0.12, 0.2 }, size = NS(0.6), tr = BLINK,
		col = CS({ { 0, rgb(80, 255, 190) }, { 1, rgb(30, 194, 209) } }), locked = true, br = 1.5, z = 0.6 }) } }

-- 8 Encrypted — "Cipher Lock": crimson padlock / key / cipher glyphs ride a slow tilted orbit ring + crimson dust
R[8] = { "Encrypted", "crypte",
	Mesh = { dust(rgb(210, 40, 80), 2.5, 0.3, 0.1) },
	Detail = { glints(rgb(255, 80, 110), 2, 0.45) },
	orbit = { Spin = 70, Tilt = 18, Radius = 0.75,
		pts = { V3(1, 0, 0), V3(-0.5, 0, 0.866), V3(-0.5, 0, -0.866) },
		emit = function() return {
			P("Glyph", { tex = "cipher", rate = 1.2, life = { 1.0, 1.3 }, size = pop(0.42), tr = INOUT,
				col = CS({ { 0, rgb(255, 210, 220) }, { 0.3, rgb(240, 60, 95) }, { 1, rgb(160, 20, 50) } }), locked = true, br = 1.8, z = 0.6 }),
			P("Trail", { tex = "glow", rate = 14, life = { 0.4, 0.5 }, size = NS({ { 0, 0.18 }, { 1, 0 } }), col = rgb(230, 50, 85),
				tr = NS({ { 0, 0.3 }, { 1, 1 } }), z = 0.3 }) } end } }

-- 9 Overflow — "Stack Overflow": lime pixel blocks bubble out of the top, spill over and tumble down
R[9] = { "Overflow", "glitch",
	Mesh = { P("Spill", { tex = "pixel", rate = 6, life = { 0.9, 1.2 }, size = NS({ { 0, 0.12 }, { 0.15, 0.26 }, { 1, 0.16 } }),
		col = CS({ { 0, rgb(230, 255, 180) }, { 0.3, rgb(170, 230, 60) }, { 1, rgb(100, 160, 30) } }), speed = { 2.2, 3.2 }, spread = 25,
		dir = Enum.NormalId.Top, acc = V3(0, -7, 0), drag = 0.4, rot = { 0, 90 }, rs = { -120, 120 }, br = 1.6 }) },
	Detail = { haloGlow(rgb(160, 230, 60), 1.2, 1.0, 0.75), glints(rgb(190, 255, 90), 1.5, 0.35) } }

-- 10 Root — "Root Shell": violet terminal prompts (>_ # $ ~) float off, violet wisps rise
R[10] = { "Root", "root",
	Mesh = { P("Prompt", { tex = "root", rate = 2.5, life = { 1.3, 1.8 }, size = pop(0.42), tr = INOUT,
		col = CS({ { 0, rgb(225, 220, 255) }, { 0.3, rgb(140, 125, 255) }, { 1, rgb(90, 70, 230) } }),
		speed = { 0.25, 0.45 }, spread = 25, drag = 0.4, br = 1.7, z = 0.6 }) },
	Aura = { P("Wisp", { tex = "wisp", rate = 2, life = { 1.4, 1.8 }, size = grow(0.7, 1.1), tr = SOFT(0.55),
		col = CS({ { 0, rgb(170, 150, 255) }, { 1, rgb(80, 60, 200) } }), speed = { 0.1, 0.25 }, acc = V3(0, 0.5, 0), rs = { -25, 25 }, rot = { 0, 360 }, le = 0.6, z = -0.1, style = "Surface" }) },
	Detail = { glints(rgb(160, 140, 255), 2, 0.42) } }

-- 11 Zero-Day — "Exploit Alarm": yellow ⚠ warnings pop on the shell, red-orange spark sprays, red alarm pulse
R[11] = { "Zero-Day", "zeroday",
	Mesh = { P("Warning", { tex = "hazard", rate = 1.6, life = { 0.7, 0.9 }, size = pop(0.5), tr = NS({ { 0, 0 }, { 0.7, 0 }, { 0.72, 0.6 }, { 0.8, 0 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 245, 170) }, { 0.5, rgb(255, 214, 60) }, { 1, rgb(255, 80, 40) } }), locked = true, br = 1.8, z = 0.6 }) },
	Detail = { P("Spark", { tex = "star", rate = 8, life = { 0.25, 0.4 }, size = NS({ { 0, 0.22 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 240, 150) }, { 1, rgb(255, 40, 30) } }),
		speed = { 4, 6 }, spread = 60, drag = 5, acc = V3(0, -4, 0), squash = NS({ { 0, -0.7 }, { 1, 0 } }), z = 0.5 }) },
	Aura = { P("Alarm", { tex = "glow", rate = 1.1, life = { 0.45, 0.55 }, size = NS({ { 0, 1.6 }, { 1, 2.6 } }), tr = NS({ { 0, 0.55 }, { 1, 1 } }),
		col = rgb(255, 40, 30), locked = true, z = -0.4 }) } }

-- 12 Kernel — "Core Process": green ⚛ nucleus pulses on the details, two fast electrons orbit leaving streaks
R[12] = { "Kernel", "kernel",
	Detail = { P("Atom", { tex = "kernel", rate = 1.2, life = { 0.9, 1.1 }, size = pop(0.55), tr = INOUT, col = CS({ { 0, rgb(200, 255, 225) }, { 1, rgb(62, 201, 143) } }),
		locked = true, rs = { -60, 60 }, br = 1.8, z = 0.7 }) },
	Mesh = { dust(rgb(62, 201, 143), 2, 0.3, 0.15) },
	orbit = { Spin = 230, Tilt = 35, Radius = 0.7,
		pts = { V3(1, 0, 0), V3(-1, 0, 0) },
		emit = function() return {
			P("Electron", { tex = "glow", rate = 30, life = { 0.25, 0.3 }, size = NS({ { 0, 0.2 }, { 1, 0 } }), col = CS({ { 0, rgb(200, 255, 225) }, { 1, rgb(62, 220, 150) } }),
				tr = NS({ { 0, 0 }, { 1, 0.6 } }), z = 0.4, br = 2 }) } end } }

-- 13 Exploit — "Bug Swarm": red-orange bugs crawl over the shell, crosshair locks appear, breach sparks
R[13] = { "Exploit", "exploit",
	Mesh = { P("Bug", { tex = "bug", rate = 3.5, life = { 1.4, 1.9 }, size = NS(0.4), tr = INOUT,
		col = CS({ { 0, rgb(255, 170, 120) }, { 1, rgb(217, 71, 43) } }), speed = { 0.2, 0.35 }, spread = 180, rot = { 0, 360 }, rs = { -30, 30 }, locked = true, br = 1.8, z = 0.8 }) },
	Detail = { P("Spark", { tex = "star", rate = 5, life = { 0.25, 0.4 }, size = NS({ { 0, 0.2 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 220, 160) }, { 1, rgb(220, 60, 30) } }),
			speed = { 3, 5 }, spread = 50, drag = 5, acc = V3(0, -4, 0), z = 0.5 }) } }

-- 14 Blackhat — "Dark Web": slate-black smoke rolls off, faint skull / top-hat sigils surface, cold white glints
R[14] = { "Blackhat", "blackhat",
	Aura = { P("Smoke", { tex = "glow", rate = 1.6, life = { 1.6, 2.1 }, size = grow(1.8, 2.6), tr = NS({ { 0, 1 }, { 0.3, 0.45 }, { 0.75, 0.6 }, { 1, 1 } }),
		col = CS({ { 0, rgb(55, 64, 88) }, { 1, rgb(12, 12, 20) } }), speed = { 0.2, 0.35 }, acc = V3(0, 0.4, 0), alpha = true, z = -0.4, style = "Surface" }),
		P("Wisp", { tex = "wisp", rate = 1.2, life = { 1.4, 1.8 }, size = grow(0.6, 1.0), tr = SOFT(0.45), col = rgb(30, 34, 48),
			speed = { 0.2, 0.35 }, acc = V3(0, 0.5, 0), rot = { 0, 360 }, rs = { -30, 30 }, alpha = true, z = -0.1, style = "Surface" }) },
	Mesh = { P("Sigil", { tex = "skull", rate = 1.1, life = { 1.2, 1.5 }, size = pop(0.36), tr = NS({ { 0, 1 }, { 0.2, 0.2 }, { 0.75, 0.3 }, { 1, 1 } }),
		col = CS({ { 0, rgb(200, 210, 240) }, { 1, rgb(91, 107, 140) } }), speed = { 0.15, 0.3 }, spread = 20, br = 1.5, z = 0.7 }) },
	Detail = { glints(rgb(200, 215, 255), 2.5, 0.4) } }

-- 15 Overmind — "Hive Mind": lavender eyes open and close on the shell, psychic wisps spiral up
R[15] = { "Overmind", "overmind",
	Mesh = { P("Eye", { tex = "eye", rate = 1.3, life = { 1.2, 1.6 }, size = NS({ { 0, 0.15 }, { 0.2, 0.5 }, { 0.8, 0.5 }, { 1, 0.1 } }), tr = INOUT,
		col = CS({ { 0, rgb(240, 225, 255) }, { 1, rgb(176, 122, 240) } }), locked = true, br = 1.8, z = 0.7, style = "Surface" }) },
	Aura = { P("Psy", { tex = "wisp", rate = 3, life = { 1.3, 1.7 }, size = grow(0.6, 1.0), tr = SOFT(0.45),
		col = CS({ { 0, rgb(210, 170, 255) }, { 1, rgb(120, 60, 220) } }), speed = { 0.2, 0.35 }, acc = V3(0, 0.8, 0), rot = { 0, 360 }, rs = { -90, 90 }, le = 0.7, z = -0.1, style = "Surface" }) },
	Detail = { haloGlow(rgb(190, 130, 255), 1.4, 1.1, 0.7) } }

-- 16 Fatal Error — "Crash Dialog": white ✖ / ERR pop-ups snap in with a red flicker, white-red glitch slices
R[16] = { "Fatal Error", "fatalerror",
	Mesh = { P("Err", { tex = "err", rate = 1.8, life = { 0.8, 1.0 }, size = pop(0.4), tr = NS({ { 0, 0 }, { 0.5, 0 }, { 0.52, 0.8 }, { 0.6, 0 }, { 0.85, 0.1 }, { 1, 1 } }),
		col = CS({ { 0, WHITE }, { 0.5, rgb(255, 235, 230) }, { 0.52, rgb(255, 50, 50) }, { 1, rgb(255, 60, 60) } }), locked = true, br = 2, z = 0.7 }) },
	Detail = { P("Slice", { tex = "glitch", rate = 2.5, life = { 0.1, 0.16 }, size = NS(0.38), tr = NS({ { 0, 0.25 }, { 0.6, 0.25 }, { 0.61, 1 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 200, 200) }, { 1, rgb(255, 60, 60) } }), locked = true, br = 1, z = 0.6 }) },
	Aura = { P("RedFlash", { tex = "glow", rate = 0.8, life = { 0.18, 0.25 }, size = NS(2.4), tr = NS({ { 0, 0.5 }, { 1, 1 } }), col = rgb(255, 40, 40), locked = true, z = -0.4 }) } }

-- 17 Kill Switch — "Power Cut": magenta ⏻ power rings expand like shockwaves, big magenta arcs snap, magenta light
R[17] = { "Kill Switch", "killswitch",
	Mesh = { P("PowerRing", { tex = "power", rate = 1.3, life = { 0.8, 0.9 }, size = NS({ { 0, 0.3 }, { 1, 1.2 } }), tr = NS({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 200, 255) }, { 0.3, rgb(230, 90, 255) }, { 1, rgb(196, 59, 216) } }), locked = true, br = 2.5, z = 0.8 }),
		P("Arc", { tex = "bolt", rate = 3, life = { 0.08, 0.14 }, size = NS({ { 0, 0.9 }, { 1, 1.1 } }), tr = BLINK,
			col = CS({ { 0, WHITE }, { 1, rgb(220, 80, 255) } }), rot = { 0, 360 }, locked = true, br = 2.5, z = 0.6 }) },
	Detail = { P("Spark", { tex = "star", rate = 5, life = { 0.25, 0.4 }, size = NS({ { 0, 0.2 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 1, rgb(210, 70, 240) } }),
		speed = { 3, 5 }, spread = 70, drag = 5, z = 0.5 }), haloGlow(rgb(200, 60, 240), 1.2, 1.2, 0.7) },
	light = { Color = rgb(210, 80, 255), Brightness = 1.2, Range = 8 } }

-- 18 Firmware — "Flash Update": sky-blue gears and chip glyphs turn on the shell, cool data dust, circuit glints
R[18] = { "Firmware", "firmware",
	Mesh = { P("Gear", { tex = "gear", rate = 1.8, life = { 1.4, 1.8 }, size = pop(0.48), tr = INOUT,
		col = CS({ { 0, rgb(230, 248, 255) }, { 1, rgb(127, 211, 255) } }), rot = { 0, 360 }, rs = { -90, 90 }, locked = true, br = 1.7, z = 0.7, style = "Surface" }),
		dust(rgb(110, 200, 255), 3, 0.3, 0.2) },
	Detail = { glints(rgb(150, 220, 255), 3, 0.45) } }

-- 19 Segfault — "Null Pointer": pink 0x0 / NULL / ∅ fragments detach and fall away, pink glitch blinks, pink wisps
R[19] = { "Segfault", "segfault",
	Mesh = { P("Null", { tex = "segv", rate = 2, life = { 1.0, 1.3 }, size = pop(0.42), col = CS({ { 0, rgb(255, 235, 245) }, { 0.3, rgb(255, 158, 199) }, { 1, rgb(230, 80, 150) } }),
		speed = { 0.3, 0.6 }, spread = 70, acc = V3(0, -3.5, 0), rs = { -40, 40 }, br = 1.7, z = 0.6 }) },
	Detail = { P("Blink", { tex = "glitch", rate = 2.5, life = { 0.1, 0.16 }, size = NS(0.5), tr = BLINK, col = rgb(255, 150, 200), locked = true, z = 0.6 }) },
	Aura = { P("Wisp", { tex = "wisp", rate = 2, life = { 1.3, 1.7 }, size = grow(0.6, 1.0), tr = SOFT(0.55),
		col = CS({ { 0, rgb(255, 180, 215) }, { 1, rgb(220, 90, 160) } }), speed = { 0.1, 0.2 }, acc = V3(0, 0.4, 0), rot = { 0, 360 }, rs = { -30, 30 }, le = 0.6, z = -0.1, style = "Surface" }) } }

-- 20 Bluescreen — "Stop Code": blue :( faces and window frames pop, blue screen-flash panels flicker, blue light
R[20] = { "Bluescreen", "bluescreen",
	Mesh = { P("Sad", { tex = "bsod", rate = 2.3, life = { 0.9, 1.2 }, size = pop(0.5), tr = INOUT,
		col = CS({ { 0, rgb(235, 240, 255) }, { 1, rgb(80, 120, 255) } }), speed = { 0.1, 0.2 }, locked = true, br = 1.8, z = 0.7 }) },
	Aura = { P("Panel", { tex = "pixel", rate = 1.8, life = { 0.2, 0.3 }, size = NS(1.2), tr = NS({ { 0, 0.45 }, { 1, 0.85 } }),
		col = rgb(46, 90, 255), rot = { 0, 0 }, locked = true, z = 0.2, style = "Surface" }) },
	Detail = { glints(rgb(120, 160, 255), 2.5, 0.45) },
	light = { Color = rgb(60, 100, 255), Brightness = 1, Range = 8 } }

-- 21 Bricked — "Dead Brick": heavy magenta-pink bricks break off and drop hard, dull magenta smoke, dead-pixel blinks
R[21] = { "Bricked", "bricked",
	Mesh = { P("Brick", { tex = "brick", rate = 3.2, life = { 0.8, 1.0 }, size = pop(0.42), col = CS({ { 0, rgb(255, 200, 240) }, { 0.3, rgb(240, 58, 203) }, { 1, rgb(140, 20, 110) } }),
		speed = { 0.5, 1.2 }, spread = 40, acc = V3(0, -12, 0), rot = { -20, 20 }, rs = { -60, 60 }, br = 1.6, z = 0.5 }) },
	Aura = { P("Smoke", { tex = "glow", rate = 1.5, life = { 1.4, 1.8 }, size = grow(1.6, 2.4), tr = NS({ { 0, 1 }, { 0.3, 0.5 }, { 0.75, 0.65 }, { 1, 1 } }),
		col = CS({ { 0, rgb(130, 40, 115) }, { 1, rgb(40, 10, 35) } }), speed = { 0.1, 0.2 }, acc = V3(0, 0.3, 0), alpha = true, z = -0.4, style = "Surface" }) },
	Detail = { P("Dead", { tex = "pixel", rate = 2, life = { 0.3, 0.5 }, size = NS(0.18), tr = BLINK, col = rgb(255, 80, 220), locked = true, z = 0.6 }) } }

-- 22 Corrupted — "Data Rot": lime + magenta RGB-split glitch slices tear across the shell, lime pixel noise
R[22] = { "Corrupted", "corrupted",
	Mesh = { P("SliceG", { tex = "glitch", rate = 4, life = { 0.1, 0.18 }, size = NS(0.85), tr = BLINK, col = rgb(157, 255, 58), locked = true, br = 1.8, z = 0.6 }),
		P("SliceM", { tex = "glitch", rate = 2.5, life = { 0.08, 0.14 }, size = NS(0.85), tr = BLINK, col = rgb(255, 50, 200), locked = true, br = 1.5, z = 0.55 }),
		P("Noise", { tex = "pixel", rate = 5, life = { 0.25, 0.5 }, size = NS({ { 0, 0.14 }, { 1, 0.08 } }), tr = BLINK, col = rgb(180, 255, 90), speed = { 0.2, 0.6 }, z = 0.6 }) },
	Detail = { haloGlow(rgb(157, 255, 58), 1.4, 1.0, 0.75) } }

-- 23 Meltdown — "Core Meltdown": molten drips fall, small flames lick up, embers rise, heat haze, orange light
R[23] = { "Meltdown", "meltdown",
	Mesh = { P("Drip", { tex = "drip", rate = 4.5, life = { 0.7, 0.9 }, size = NS({ { 0, 0.12 }, { 0.2, 0.34 }, { 1, 0.26 } }),
		col = CS({ { 0, rgb(255, 245, 180) }, { 0.3, rgb(255, 160, 40) }, { 1, rgb(220, 50, 10) } }), speed = { 0, 0.2 }, dir = Enum.NormalId.Bottom,
		acc = V3(0, -14, 0), squash = NS({ { 0, 0 }, { 1, 0.6 } }), br = 2, z = 0.5 }),
		P("Flame", { tex = "fire", fb4 = true, rate = 5, life = { 0.45, 0.6 }, size = NS({ { 0, 0.45 }, { 0.3, 0.65 }, { 1, 0.25 } }),
			col = CS({ { 0, rgb(255, 230, 150) }, { 0.5, rgb(255, 120, 30) }, { 1, rgb(200, 40, 10) } }), speed = { 0.4, 0.8 }, spread = 15, acc = V3(0, 1.5, 0), br = 1.8, z = 0.4, style = "Surface" }),
		P("Ember", { tex = "star", rate = 8, life = { 0.8, 1.2 }, size = NS({ { 0, 0.14 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 240, 180) }, { 1, rgb(255, 90, 20) } }),
			speed = { 0.6, 1.2 }, spread = 30, acc = V3(0, 2, 0), drag = 0.5, z = 0.5 }) },
	Aura = { P("Haze", { tex = "smoke", rate = 1.5, life = { 1.0, 1.4 }, size = grow(0.9, 1.5), tr = SOFT(0.8),
		col = rgb(255, 120, 40), speed = { 0.4, 0.6 }, acc = V3(0, 1, 0), rot = { 0, 360 }, le = 0.4, z = -0.3, style = "Surface" }) },
	Detail = { haloGlow(rgb(255, 120, 30), 1.6, 1.1, 0.6), glints(rgb(255, 170, 60), 2.5, 0.4) },
	light = { Color = rgb(255, 120, 40), Brightness = 1.4, Range = 9 } }

-- 24 Core Dump — "Memory Dump": cyan hex bytes (FF 0A 3C E9) spew out and drift, cyan data bars, a fast data ring
R[24] = { "Core Dump", "coredump",
	Mesh = { P("Hex", { tex = "hex", rate = 4.5, life = { 0.9, 1.2 }, size = pop(0.3), tr = FLICK,
		col = CS({ { 0, rgb(220, 255, 255) }, { 0.3, rgb(0, 229, 255) }, { 1, rgb(0, 140, 200) } }), speed = { 1.2, 1.8 }, spread = 180, drag = 2, br = 1.8, z = 0.6 }),
		P("Bars", { tex = "glitch", rate = 2.5, life = { 0.12, 0.18 }, size = NS(0.6), tr = BLINK, col = rgb(0, 229, 255), locked = true, z = 0.6 }) },
	orbit = { Spin = 160, Tilt = 0, Radius = 0.8,
		pts = { V3(1, 0, 0), V3(-1, 0, 0) },
		emit = function() return {
			P("Data", { tex = "pixel", rate = 16, life = { 0.4, 0.5 }, size = NS({ { 0, 0.14 }, { 1, 0.05 } }), col = CS({ { 0, WHITE }, { 1, rgb(0, 229, 255) } }),
				tr = NS({ { 0, 0 }, { 1, 0.8 } }), z = 0.4, br = 2 }) } end } }

-- 25 Blackout — "Lights Out": a dark void aura sinks around the part, black wisps cling to the shell,
--    white pinprick stars, a white eclipse spark orbit (the only rarity that DARKENS — premium contrast)
R[25] = { "Blackout", "blackout",
	Aura = { P("Void", { tex = "glow", rate = 2.2, life = { 1.6, 2.1 }, size = grow(2.4, 3.3), tr = NS({ { 0, 1 }, { 0.3, 0.12 }, { 0.75, 0.3 }, { 1, 1 } }),
		col = CS({ { 0, rgb(18, 14, 32) }, { 1, rgb(2, 2, 6) } }), speed = { 0.05, 0.15 }, acc = V3(0, -0.1, 0), alpha = true, z = -0.6, style = "Surface" }) },
	Mesh = { P("Wisp", { tex = "wisp", rate = 1.2, life = { 1.4, 1.8 }, size = grow(0.6, 0.9), tr = SOFT(0.4),
		col = rgb(8, 8, 16), speed = { 0.05, 0.15 }, rot = { 0, 360 }, rs = { -30, 30 }, alpha = true, z = 0.2 }) },
	Detail = { P("Pin", { tex = "star", rate = 6, life = { 0.25, 0.4 }, size = tw(0.4), col = CS({ { 0, WHITE }, { 1, rgb(220, 225, 255) } }), z = 0.8, br = 2 }) },
	orbit = { Spin = 110, Tilt = -25, Radius = 1.0,
		pts = { V3(1, 0, 0), V3(-1, 0, 0) },
		emit = function() return {
			P("Corona", { tex = "glow", rate = 45, life = { 0.5, 0.65 }, size = NS({ { 0, 0.22 }, { 1, 0 } }), col = rgb(235, 235, 255), tr = NS({ { 0, 0 }, { 1, 0.7 } }), z = 0.4, br = 2 }) } end } }

M.RECIPES = R
M.SIZE_K = 1.9      -- Mesh / Detail particle size multiplier (pass 1)
M.SIZE_AURA = 1.3   -- Aura layers
M.SIZE_ORBIT = 1.6  -- orbit rigs
M.RATE_MESH_HI = 1.4 -- Mesh layer density for ranks >= 5

function M.build()
	local root = game.ServerStorage:FindFirstChild("RobotRarityVFX")
	if not root then root = Instance.new("Folder"); root.Name = "RobotRarityVFX"; root.Parent = game.ServerStorage end
	for _, c in root:GetChildren() do if c:IsA("Folder") then c:Destroy() end end
	for rank = 0, 25 do
		local r = R[rank]
		if r then
			local f = Instance.new("Folder")
			f.Name = r[1]
			f:SetAttribute("Rank", rank)
			f:SetAttribute("Key", r[2])
			local cost = 0
			for _, layer in { "Mesh", "Detail", "Aura" } do
				if r[layer] then
					local lf = Instance.new("Folder"); lf.Name = layer
					for _, e in r[layer] do
						if e.Rate > 0 then e.Parent = lf; cost += e.Rate * (e.Lifetime.Min + e.Lifetime.Max) / 2 else e:Destroy() end
					end
					lf.Parent = f
				end
			end
			if r.orbit then
				local of = Instance.new("Folder"); of.Name = "Orbit"
				of:SetAttribute("Spin", r.orbit.Spin); of:SetAttribute("Tilt", r.orbit.Tilt); of:SetAttribute("Radius", r.orbit.Radius)
				for i, p in r.orbit.pts do
					local a = Instance.new("Attachment"); a.Name = "O" .. i; a.Position = p
					for _, e in r.orbit.emit() do e.Parent = a; cost += e.Rate * (e.Lifetime.Min + e.Lifetime.Max) / 2 end
					a.Parent = of
				end
				of.Parent = f
			end
			if r.light then
				local L = Instance.new("PointLight"); L.Name = "Light"
				L.Color = r.light.Color; L.Brightness = r.light.Brightness; L.Range = r.light.Range; L.Shadows = false
				L.Parent = f
			end
			-- pass 1 (26.11): readability at preview / in-game distance — baked into the templates
			cost = 0
			for _, e in f:GetDescendants() do
				if e:IsA("ParticleEmitter") then
					local layer = e.Parent.Name
					local k = (layer == "Aura") and M.SIZE_AURA or (e.Parent:IsA("Attachment") and M.SIZE_ORBIT or M.SIZE_K)
					local kp = {}
					for _, p in e.Size.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end
					e.Size = NumberSequence.new(kp)
					if layer == "Mesh" and rank >= 5 then e.Rate *= M.RATE_MESH_HI end
					cost += e.Rate * (e.Lifetime.Min + e.Lifetime.Max) / 2
				end
			end
			f:SetAttribute("Cost", math.floor(cost * 10 + 0.5) / 10)
			f.Parent = root
		end
	end
	return root
end

return M
