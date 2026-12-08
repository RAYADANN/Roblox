--!nocheck
-- RarityVfx2 — rarity effects v2 for robot parts (Make a Robot). VFX artist, 26.11.2026.
-- Doc: docs/vfx_rarity_ladder_v2.md. Study: docs/vfx_bladearena_study.md. v1 (RobotRarityVFX) is untouched.
-- One system (BladeArena "4n" base wrapped over the part's own meshes) + one UNIQUE signature mechanic per rarity.
-- Zones = the part's own MeshParts (one emitter per mesh, Box/Surface) => particles hug the silhouette.
-- Signatures run on ONE Heartbeat driver (manual Emit with time-weight functions, neon lerps, sliders, orbits, beams).
-- API:
--   M.applyPart(partModel, rarity, opts) -> handle      opts { lite=false, light=false, hero=true, k=1 }
--   M.applyRobot(robot, {[partModel]=rarity} | nil, opts) -> estimated live particles   opts { budget=220, fullTop=2 }
--   M.clear(model)                restores neon colours, removes everything created
--   M.startDriver()/stopDriver()  client (or Studio Edit preview)
--   M.measure(seconds) -> live particles measured from real emissions (debug)
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local M = {}
M.TAG = "RarityVfx2"
M.ARCHIVABLE = false
M.REF = 4.0
M.handles = {}

local function id(n) return "rbxassetid://" .. n end
local TX = {
	-- shared with BladeArena (approved 4n recipe)
	Dust = id(74232493728813), Wisp = id(79070312260217), Star4 = id(123734606274734), Glow = id(1075864321),
	Smoke = id(14006773822), Fire = id(16676544947), Ring = id(74905868937775),
	-- v1 Make a Robot atlases (2x2)
	Code = id(139663608033845), Root = id(123024630516644), Cipher = id(105859755112593), Hazard = id(122375725318197),
	Bug = id(76799408824005), Skull = id(73564749306653), Eye = id(140347146321078), Err = id(105385437495605),
	Power = id(117731519324763), Gear = id(118977188167494), Kernel = id(106968481552584), Segv = id(96265195557156),
	Bsod = id(105466253180448), Hex = id(85319181058616), Bolt = id(102059085058014), Shard = id(107832392220956),
	Pixel = id(135653104162194), Brick = id(102633510091460), Glitch = id(112509317224694), Drip = id(120175016618975),
	-- v2 (Blender, RollPC/vfx_textures/rv2_*.png)
	Crack = id(95064837522842), VoidCrack = id(117054242018984), Corona = id(70844900070249), Disk = id(137797117098327),
	Streak = id(110862497281599), Scan = id(125425477666520), Flare = id(103384267598491),
}
M.TX = TX

local V3, rgb = Vector3.new, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local SURF, VOL = Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeStyle.Volume
local BOX, SPH = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShape.Sphere
local VPAR = Enum.ParticleOrientation.VelocityParallel
local rng = Random.new()
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CSQ(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function C3(a, b, c) return CSQ({ { 0, a }, { 0.45, b }, { 1, c } }) end
local function C2(a, b) return CSQ({ { 0, a }, { 1, b } }) end
local function tw(s) return NS({ { 0, 0 }, { 0.3, s }, { 1, 0 } }) end           -- twinkle
local function POP(s) return NS({ { 0, 0 }, { 0.15, s }, { 0.8, s * 0.9 }, { 1, 0 } }) end
local function GROW(s) return NS({ { 0, 0 }, { 0.75, s }, { 0.88, s * 1.2 }, { 1, 0 } }) end
local function STAMP(s) return NS({ { 0, 0 }, { 0.06, s * 1.35 }, { 0.14, s }, { 0.85, s }, { 1, 0 } }) end
local OBJ = NS({ { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } })
local SOFT = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.3 }, { 1, 1 } })
local FADE = NS({ { 0, 0 }, { 1, 1 } })
local function gauss(x) return math.exp(-x * x) end
local function lerpC(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
local function pal(c) return { W = WHITE, C = c, L = c:Lerp(WHITE, 0.55), D = c:Lerp(BLACK, 0.62) } end
-- double heartbeat-style pulse: 1 at u=0, 0.75 at u=d2
local function pulse(t, period, w) local u = t % period; w = w or 0.07; return gauss(u / w) + gauss((u - period) / w) end

local function tag(i) i.Archivable = M.ARCHIVABLE; CollectionService:AddTag(i, M.TAG); return i end
local function scaleNS(ns, m)
	if m == 1 then return ns end
	local k = {}
	for _, p in ns.Keypoints do table.insert(k, NumberSequenceKeypoint.new(p.Time, p.Value * m, p.Envelope * m)) end
	return NumberSequence.new(k)
end

---------------------------------------------------------------- emitters / sources
local function mkE(o, s)
	local e = Instance.new("ParticleEmitter")
	e.Name = "V2_" .. (o.name or "E")
	e.Texture = o.tex
	e.Rate = 0
	e.Lifetime = NumberRange.new(o.life[1], o.life[2])
	local ss = o.abs and 1 or s
	e.Size = scaleNS(o.size, ss)
	e.Transparency = o.tr or OBJ
	e.Color = o.col or ColorSequence.new(WHITE)
	e.Speed = NumberRange.new(o.speed[1] * ss, o.speed[2] * ss)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration = (o.acc or Vector3.zero) * ss
	e.Drag = o.drag or 0
	e.Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360)
	e.RotSpeed = NumberRange.new(o.rs and o.rs[1] or -20, o.rs and o.rs[2] or 20)
	e.LightEmission = o.le or 0
	e.LightInfluence = 0
	e.Brightness = o.br or 1
	e.ZOffset = (o.z or 0) * ss
	e.LockedToPart = o.locked ~= false
	e.VelocityInheritance = 0
	e.Shape = o.shape or BOX
	e.ShapeStyle = o.style or SURF
	e.ShapeInOut = o.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = o.dir or Enum.NormalId.Top
	e.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	if o.squash then e.Squash = o.squash end
	if o.atlas then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2; e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(o.fps or 0); e.FlipbookStartRandom = true
	elseif o.fb4 then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	return tag(e)
end

-- a source = one emitter per zone. auto=true -> plain Rate (no driver); else manual Emit by the driver with optional wfn.
local function src(h, sd, zl, o, rate, wfn, auto)
	if not zl or #zl == 0 then return nil end
	if h.lite and #zl > 3 then local kk = {} for i = 1, #zl, 2 do table.insert(kk, zl[i]) end zl = kk end
	local s = { zones = {}, rate = rate * h.k * (h.lite and 0.45 or 1) * sd.rm, wfn = wfn, acc = rng:NextNumber(), tot = 0, life = (o.life[1] + o.life[2]) / 2, auto = auto, sd = sd }
	for _, z in zl do
		local e = mkE(o, sd.s)
		e.Parent = z.p
		table.insert(s.zones, { e = e, w = z.w, y = z.y, p = z.p })
		s.tot += z.w
	end
	if auto then
		for _, z in s.zones do z.e.Rate = s.rate * z.w / s.tot end
	end
	table.insert(h.srcs, s)
	return s
end
-- a single-point source on an Attachment (local position in the side volume)
local function at(h, sd, o, pos)
	local a = tag(Instance.new("Attachment"))
	a.Name = "V2_At"
	a.Position = pos or Vector3.zero
	a.Parent = sd.vol
	if o then
		local e = mkE(o, sd.s)
		e.Parent = a
		return a, e
	end
	return a
end
-- emit n (fractional n rounds stochastically; lite/budget scaled)
local function emitN(h, e, n, raw)
	if not e then return end
	n = raw and n or n * h.k * (h.lite and 0.5 or 1)
	local whole = math.floor(n)
	if rng:NextNumber() < n - whole then whole += 1 end
	if whole > 0 then e:Emit(whole); h.emitted += whole * ((e.Lifetime.Min + e.Lifetime.Max) / 2) end
end
local function pickZone(s, filter)
	local tot, cand = 0, {}
	for _, z in s.zones do
		local w = filter and filter(z) or 1
		if w > 0 then tot += z.w * w; table.insert(cand, { z, z.w * w }) end
	end
	if tot <= 0 then return nil end
	local x = rng:NextNumber() * tot
	for _, c in cand do x -= c[2]; if x <= 0 then return c[1] end end
	return cand[#cand][1]
end
local function burst(h, s, n, filter)
	if not s then return end
	local nn = n * h.k * (h.lite and 0.5 or 1)
	local whole = math.floor(nn); if rng:NextNumber() < nn - whole then whole += 1 end
	for _ = 1, whole do local z = pickZone(s, filter); if z then z.e:Emit(1); h.emitted += s.life end end
end

---------------------------------------------------------------- part analysis
local DETAIL = { "_Glow", "_Eyes", "_Ring1", "_Ring2", "_Accent" }
local function detailPri(n) for i, suf in DETAIL do if n:sub(-#suf) == suf then return i end end return nil end
local function bboxOf(parts)
	local mn, mx = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	for _, p in parts do
		local cf, hs = p.CFrame, p.Size * 0.5
		for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
			local w = cf:PointToWorldSpace(V3(sx * hs.X, sy * hs.Y, sz * hs.Z)); mn = mn:Min(w); mx = mx:Max(w)
		end end end
	end
	return (mn + mx) * 0.5, mx - mn, mn, mx
end
local function newPart(name, size, cf, weldTo, anchored)
	local p = tag(Instance.new("Part"))
	p.Name = name; p.Size = size; p.CFrame = cf; p.Transparency = 1
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false; p.Massless = true
	p.Anchored = anchored
	if not anchored and weldTo then
		local w = Instance.new("Weld"); w.Name = "V2Weld"; w.Part0 = weldTo; w.Part1 = p; w.C0 = weldTo.CFrame:ToObjectSpace(cf); w.Parent = p
	end
	return p
end

local function sidesOf(partModel)
	local sides, order = {}, {}
	for _, d in partModel:GetDescendants() do
		if d:IsA("MeshPart") and d.Transparency < 1 and not CollectionService:HasTag(d, M.TAG) then
			local side = d.Name:match("_(%a+[LR])_") or d.Name:match("_(%a+[LR])$") or "C"
			if not sides[side] then sides[side] = { name = side, meshes = {} }; table.insert(order, side) end
			table.insert(sides[side].meshes, d)
		end
	end
	local list = {}
	for _, n in order do table.insert(list, sides[n]) end
	return list
end

local function prepSide(h, partModel, sd)
	local c, size, mn, mx = bboxOf(sd.meshes)
	sd.center, sd.size, sd.min, sd.max = c, size, mn, mx
	sd.diag = size.Magnitude
	sd.s = math.clamp((sd.diag / M.REF) ^ 0.75, 0.45, 3.2)
	sd.rm = math.clamp(sd.diag / M.REF, 0.6, 1.8)
	local anchored = false
	for _, p in sd.meshes do if p.Anchored then anchored = true end end
	sd.anchored = anchored
	sd.vol = newPart("V2Vol_" .. sd.name, size * 0.92, CFrame.new(c), sd.meshes[1], anchored)
	sd.vol.Parent = partModel
	-- zones
	local all, det, glows = {}, {}, {}
	for _, p in sd.meshes do
		local pc = p.Position
		local z = { p = p, w = math.max(0.05, p.Size.X * p.Size.Y + p.Size.Y * p.Size.Z + p.Size.X * p.Size.Z), y = (pc.Y - mn.Y) / math.max(0.01, size.Y) }
		local pri = detailPri(p.Name)
		if pri then z.pri = pri; table.insert(det, z) else table.insert(all, z) end
		if p.Material == Enum.Material.Neon then table.insert(glows, p) end
	end
	table.sort(all, function(a, b) return a.w > b.w end)
	table.sort(det, function(a, b) if a.pri ~= b.pri then return a.pri < b.pri end return a.w > b.w end)
	local body = {}
	for i = 1, math.min(h.lite and 2 or 4, #all) do table.insert(body, all[i]) end
	if #body == 0 then body = { det[1] } end
	local details = {}
	for i = 1, math.min(h.lite and 1 or 3, #det) do table.insert(details, det[i]) end
	if #details == 0 then details = { body[1] } end
	sd.body, sd.det = body, details
	sd.skin = {} -- body + details (whole silhouette)
	for _, z in body do table.insert(sd.skin, z) end
	for _, z in details do table.insert(sd.skin, z) end
	sd.glows = glows
	-- a whole-volume zone
	sd.volz = { { p = sd.vol, w = 1, y = 0.5 } }
	sd.st = {}
end

-- slider: a thin invisible slab moved along the side's height (scan rings that hug the silhouette)
local function slider(h, sd, thick)
	local sz = V3(sd.size.X * 1.04, thick or 0.12, sd.size.Z * 1.04)
	local p = newPart("V2Slider_" .. sd.name, sz, sd.vol.CFrame, sd.vol, sd.anchored)
	p.Parent = sd.vol.Parent
	local sl = { p = p, w = p:FindFirstChild("V2Weld") }
	function sl.set(u) -- u 0 bottom .. 1 top
		local off = CFrame.new(0, (u - 0.5) * sd.size.Y, 0)
		if sl.w then sl.w.C0 = off else p.CFrame = sd.vol.CFrame * off end
	end
	sl.zl = { { p = p, w = 1, y = 0.5 } }
	return sl
end
-- a big invisible sphere shell around the side (inflow / outflow)
local function shell(h, sd, mul)
	local d = sd.diag * (mul or 1.6)
	local p = newPart("V2Shell_" .. sd.name, V3(d, d, d), sd.vol.CFrame, sd.vol, sd.anchored)
	p.Shape = Enum.PartType.Ball
	p.Parent = sd.vol.Parent
	return { { p = p, w = 1, y = 0.5 } }
end
local function neonSave(h, sd)
	for _, p in sd.glows do if not h.restore[p] then h.restore[p] = p.Color end end
end
local function neonSet(h, sd, col, k)
	for _, p in sd.glows do p.Color = lerpC(h.restore[p] or p.Color, col, k) end
end
local function yIn(a, b) return function(z) return (z.y >= a and z.y <= b) and 1 or 0 end end
local function runner(u, w) return function(z) return gauss((z.y - u) / w) + 0.05 end end

---------------------------------------------------------------- the 4n base (BladeArena recipe, palette per rarity)
local function base(h, sd, P, k, o)
	o = o or {}
	src(h, sd, sd.skin, { name = "Dust", tex = TX.Dust, atlas = true, life = { 0.9, 1.3 }, size = NS({ { 0, 0.4 }, { 1, 0.65 } }),
		tr = SOFT, col = C3(o.dust1 or WHITE, o.dust2 or P.L, o.dust3 or P.C), speed = { 0.03, 0.08 }, drag = 0.5,
		acc = V3(0, o.dustY or -0.05, 0), rs = { -15, 15 }, le = o.dustLE or 0.7, z = 0.1 }, 8 * k, nil, true)
	src(h, sd, sd.body, { name = "Wisp", tex = TX.Wisp, atlas = true, life = { 1.2, 1.6 }, size = NS({ { 0, 0.55 }, { 1, 0.95 } }),
		tr = NS({ { 0, 1 }, { 0.25, o.wispA or 0.4 }, { 0.7, (o.wispA or 0.4) + 0.1 }, { 1, 1 } }), col = C3(o.wisp1 or P.L, o.wisp2 or P.C, o.wisp3 or P.D),
		speed = { 0.06, 0.14 }, drag = 0.6, acc = V3(0, o.wispY or 0.1, 0), rs = { -25, 25 }, le = o.wispLE or 0.45, z = -0.15 }, 5 * k, nil, true)
	src(h, sd, sd.det, { name = "Glint", tex = TX.Star4, life = { 0.2, 0.35 }, size = tw(o.glint or 0.36), speed = { 0, 0 },
		col = C2(WHITE, o.glintC or P.C), tr = NS({ { 0, 0 }, { 1, 0.2 } }), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, 8 * k, nil, true)
	src(h, sd, sd.det, { name = "Orb", tex = TX.Glow, life = { 0.25, 0.4 }, size = tw(0.3), speed = { 0, 0 },
		col = C2(WHITE, o.orbC or P.C), tr = NS({ { 0, 0.2 }, { 1, 0.6 } }), le = 1, z = 0.25 }, 6 * k, nil, true)
	if not h.lite then
		src(h, sd, sd.volz, { name = "Haze", tex = TX.Smoke, fb4 = true, life = { 1.8, 2.4 }, size = NS({ { 0, 1.1 }, { 1, 1.6 } }),
			tr = NS({ { 0, 1 }, { 0.3, o.hazeA or 0.8 }, { 0.7, (o.hazeA or 0.8) + 0.04 }, { 1, 1 } }), col = C2(o.haze1 or P.C, o.haze2 or P.D),
			speed = { 0.03, 0.06 }, rs = { -10, 10 }, le = o.hazeLE or 0.3, z = -0.6, locked = false, shape = BOX, style = VOL }, 1.4, nil, true)
	end
end

---------------------------------------------------------------- signatures
local D = {}
local function def(rank, key, label, title, tint, k, build, step)
	D[rank] = { rank = rank, key = key, label = label, title = title, tint = tint, k = k, build = build, step = step }
end

-- 5 SUPERCHARGED — "Live Current": an electric ring of arcs CLIMBS the part bottom->top (slider hugging the silhouette),
-- sparks spit off where it passes, glow strips flare as the current runs through, tiny crackle between runs.
def(5, "surcharge", "Supercharged", "Live Current", rgb(240, 124, 46), 0.7, function(h, sd, P)
	base(h, sd, P, 0.7, { wispY = 0.2 })
	neonSave(h, sd)
	local sl = slider(h, sd, 0.1); sd.st.sl = sl
	sd.st.arc = src(h, sd, sl.zl, { name = "ArcRing", tex = TX.Bolt, atlas = true, life = { 0.08, 0.14 }, size = POP(0.5),
		col = C2(WHITE, rgb(255, 170, 70)), tr = NS({ { 0, 0 }, { 1, 0.3 } }), speed = { 0, 0 }, rs = { 0, 0 }, le = 1, br = 2, z = 0.4, locked = false }, 0)
	sd.st.spark = src(h, sd, sl.zl, { name = "Spark", tex = TX.Streak, life = { 0.2, 0.35 }, size = NS({ { 0, 0.25 }, { 1, 0.05 } }),
		col = C2(WHITE, rgb(255, 140, 40)), speed = { 4, 7 }, drag = 5, acc = V3(0, -12, 0), le = 1, z = 0.4, locked = false, orient = VPAR, rot = { 0, 0 }, rs = { 0, 0 } }, 0)
	sd.st.crackle = src(h, sd, sd.skin, { name = "Crackle", tex = TX.Bolt, atlas = true, life = { 0.06, 0.1 }, size = POP(0.28),
		col = C2(WHITE, rgb(255, 150, 60)), speed = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.35 }, 0)
	sd.st.ph = rng:NextNumber()
end, function(h, sd, t, dt)
	local T = 1.1
	local u = ((t + sd.st.ph * T) % T) / 0.7 -- 0.7 s run, 0.4 s rest
	if u <= 1 then
		sd.st.sl.set(u)
		if rng:NextNumber() < dt * 40 then emitN(h, sd.st.arc.zones[1].e, 2) end
		if rng:NextNumber() < dt * 25 then emitN(h, sd.st.spark.zones[1].e, 2) end
		neonSet(h, sd, rgb(255, 235, 200), 0.85 * math.sin(u * math.pi))
	else
		sd.st.sl.set(-1)
		neonSet(h, sd, WHITE, 0)
	end
	if math.noise(t * 3, sd.st.ph * 10) > 0.25 and rng:NextNumber() < dt * 18 then burst(h, sd.st.crackle, 1) end
end)

-- 6 CRACKED — "Shatterlight": glowing pink fracture lines split open ON the shell (grow in, hold, heal), each new crack
-- spits a puff and 2-3 glass shards that fall with gravity; light leaks through the cracks (orbs, glints).
def(6, "cracke", "Cracked", "Shatterlight", rgb(229, 72, 154), 0.75, function(h, sd, P)
	base(h, sd, P, 0.75)
	sd.st.crack = src(h, sd, sd.body, { name = "Crack", tex = TX.Crack, atlas = true, life = { 1.4, 1.9 },
		size = NS({ { 0, 0.1 }, { 0.08, 0.75 }, { 0.85, 0.72 }, { 1, 0.6 } }), tr = NS({ { 0, 0.6 }, { 0.08, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
		col = C3(WHITE, rgb(255, 160, 215), P.C), speed = { 0, 0 }, rs = { 0, 0 }, le = 1, br = 1.5, z = 0.2 }, 0)
	sd.st.shard = src(h, sd, sd.body, { name = "Shard", tex = TX.Shard, atlas = true, life = { 0.8, 1.1 }, size = POP(0.24),
		col = C2(WHITE, P.C), speed = { 0.8, 1.6 }, drag = 0.6, acc = V3(0, -14, 0), rs = { -260, 260 }, le = 0.5, z = 0.1, locked = false }, 0)
	sd.st.puff = src(h, sd, sd.body, { name = "Puff", tex = TX.Dust, atlas = true, life = { 0.4, 0.6 }, size = NS({ { 0, 0.3 }, { 1, 0.7 } }),
		tr = NS({ { 0, 0.2 }, { 1, 1 } }), col = C2(WHITE, P.L), speed = { 0.4, 0.8 }, drag = 4, le = 0.8, z = 0.15, locked = false }, 0)
	sd.st.next = rng:NextNumber() * 0.5
end, function(h, sd, t, dt)
	if t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(0.35, 0.6)
		local z = pickZone(sd.st.crack)
		if z then
			z.e:Emit(1); h.emitted += 1.6
			for _, s in { sd.st.shard, sd.st.puff } do
				for _, zz in s.zones do if zz.p == z.p then emitN(h, zz.e, s == sd.st.shard and 2.5 or 2) end end
			end
		end
	end
end)

-- 7 HACKED — "Code Rain": green code glyphs DRIP down the shell like matrix rain (locked to the surface),
-- a teal scanner ring sweeps up the silhouette; where it passes, glitch bars blink and the code flashes white.
def(7, "hacke", "Hacked", "Code Rain", rgb(31, 194, 209), 0.75, function(h, sd, P)
	base(h, sd, P, 0.75, { dust2 = rgb(120, 255, 170), wispY = -0.1 })
	local G = rgb(70, 255, 140)
	src(h, sd, sd.skin, { name = "CodeRain", tex = TX.Code, atlas = true, life = { 0.9, 1.3 }, size = POP(0.2),
		col = CSQ({ { 0, WHITE }, { 0.15, G }, { 1, P.C } }), tr = NS({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), speed = { 0, 0 },
		acc = V3(0, -1.1, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.25 }, 16, nil, true)
	local sl = slider(h, sd, 0.08); sd.st.sl = sl
	sd.st.scan = src(h, sd, sl.zl, { name = "Scan", tex = TX.Glow, life = { 0.12, 0.18 }, size = NS({ { 0, 0.18 }, { 1, 0.08 } }),
		col = C2(WHITE, P.C), speed = { 0, 0 }, le = 1, z = 0.35, locked = false }, 0)
	sd.st.bar = src(h, sd, sd.skin, { name = "GlitchBar", tex = TX.Glitch, atlas = true, life = { 0.08, 0.16 }, size = POP(0.45),
		col = C2(WHITE, G), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, 0)
	sd.st.ph = rng:NextNumber()
end, function(h, sd, t, dt)
	local T = 1.6
	local u = ((t + sd.st.ph * T) % T) / 1.1
	if u <= 1 then
		sd.st.sl.set(u)
		emitN(h, sd.st.scan.zones[1].e, dt * 70)
		if rng:NextNumber() < dt * 10 then burst(h, sd.st.bar, 1, runner(u, 0.2)) end
	else sd.st.sl.set(-1) end
end)

-- 8 ENCRYPTED — "Lockdown": crimson cipher rings CLAMP inward onto the part ("click-click"), on each lock a padlock seal
-- stamps on the shell, the strips flash crimson; three cipher keys orbit slowly with glowing trails.
def(8, "crypte", "Encrypted", "Lockdown", rgb(194, 46, 74), 0.8, function(h, sd, P)
	base(h, sd, P, 0.8)
	neonSave(h, sd)
	local d = sd.diag
	local _, ring = at(h, sd, { name = "LockRing", tex = TX.Ring, life = { 0.45, 0.45 }, size = NS({ { 0, d * 1.25 }, { 1, d * 0.45 } }), abs = true,
		tr = NS({ { 0, 1 }, { 0.25, 0.15 }, { 0.85, 0 }, { 1, 1 } }), col = C2(WHITE, rgb(255, 80, 110)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 })
	sd.st.ring = ring
	sd.st.seal = src(h, sd, sd.body, { name = "Seal", tex = TX.Cipher, atlas = true, life = { 0.8, 1.0 }, size = STAMP(0.42),
		col = C2(WHITE, rgb(255, 90, 120)), tr = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), speed = { 0, 0 }, rot = { -8, 8 }, rs = { 0, 0 }, le = 1, z = 0.4 }, 0)
	sd.st.flash = src(h, sd, sd.det, { name = "LockGlint", tex = TX.Star4, life = { 0.25, 0.35 }, size = tw(0.6), col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.45 }, 0)
	-- orbit keys with trails
	sd.st.orb = {}
	if not h.lite then
		for i = 1, 3 do
			local a0 = at(h, sd, nil); local a1 = at(h, sd, nil)
			local tr = tag(Instance.new("Trail"))
			tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.45; tr.LightEmission = 1; tr.FaceCamera = true
			tr.Color = C2(rgb(255, 150, 170), P.C); tr.Transparency = NS({ { 0, 0.15 }, { 1, 1 } }); tr.WidthScale = NS({ { 0, 1 }, { 1, 0 } })
			tr.Parent = a0
			local e = mkE({ name = "Key", tex = TX.Cipher, atlas = true, life = { 0.12, 0.12 }, size = NS({ { 0, 0.3 }, { 1, 0.3 } }), col = C2(WHITE, rgb(255, 120, 140)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 }, sd.s)
			e.Rate = 22; e.Parent = a0
			table.insert(sd.st.orb, { a0 = a0, a1 = a1, ph = i / 3 })
		end
	end
	sd.st.ph = rng:NextNumber() * 2
end, function(h, sd, t, dt)
	local T = 2.0
	local u = (t + sd.st.ph) % T
	local prev = sd.st.u or u; sd.st.u = u
	local function cross(m) return (prev < m and u >= m) or (prev > u and m <= u) end
	if cross(0.0) or cross(0.32) then emitN(h, sd.st.ring, 1, true) end
	if cross(0.42) or cross(0.74) then burst(h, sd.st.seal, 1); burst(h, sd.st.flash, 2) end
	neonSet(h, sd, rgb(255, 60, 90), gauss((u - 0.45) / 0.08) + gauss((u - 0.77) / 0.08))
	local r = sd.diag * 0.55
	for _, o in sd.st.orb do
		local a = (t * 0.9 + o.ph) * math.pi * 2
		local p = CFrame.Angles(math.rad(25), 0, math.rad(-15)) * V3(math.cos(a) * r, 0, math.sin(a) * r)
		o.a0.Position = p; o.a1.Position = p + V3(0, 0.12 * sd.s, 0)
	end
end)

-- 9 OVERFLOW — "Stack Spill": the part is FULL: lime pixel blocks keep welling up from its top edge, spill over and
-- tumble down the sides with gravity; the strips slosh (brightness wave), pixels slide down the shell.
def(9, "glitch", "Overflow", "Stack Spill", rgb(158, 211, 58), 0.8, function(h, sd, P)
	base(h, sd, P, 0.8)
	neonSave(h, sd)
	local topz = {}
	for _, z in sd.skin do if z.y >= 0.45 then table.insert(topz, z) end end
	if #topz == 0 then topz = sd.skin end
	local sl = slider(h, sd, 0.1); sl.set(1.0)
	src(h, sd, sl.zl, { name = "Spill", tex = TX.Pixel, atlas = true, life = { 0.9, 1.2 }, size = POP(0.22),
		col = C2(rgb(235, 255, 190), P.C), speed = { 1.4, 2.4 }, spread = 70, drag = 0.4, acc = V3(0, -9, 0), rs = { -200, 200 }, le = 0.7, z = 0.2, locked = false }, 9, nil, true)
	src(h, sd, sd.skin, { name = "Slide", tex = TX.Pixel, atlas = true, life = { 0.8, 1.1 }, size = POP(0.14),
		col = C2(WHITE, P.C), speed = { 0, 0 }, acc = V3(0, -1.6, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.25 }, 8, nil, true)
	sd.st.ph = rng:NextNumber() * 3
end, function(h, sd, t, dt)
	neonSet(h, sd, rgb(220, 255, 120), 0.35 + 0.35 * math.sin((t + sd.st.ph) * 4.2))
end)

-- 10 ROOT — "Root Shell": a terminal line is TYPED above the part glyph by glyph (prompt, #, $, ~) with a blinking cursor,
-- then the line floats up and dissolves; violet wisps rise off the shell.
def(10, "root", "Root", "Root Shell", rgb(123, 108, 255), 0.85, function(h, sd, P)
	base(h, sd, P, 0.85, { wispY = 0.35 })
	local y = sd.size.Y * 0.5 + 0.45 * sd.s
	sd.st.slots = {}
	for i = 1, 5 do
		local _, e = at(h, sd, { name = "Typed", tex = TX.Root, atlas = true, life = { 1.6, 1.6 }, size = STAMP(0.32),
			col = C2(WHITE, rgb(175, 160, 255)), tr = NS({ { 0, 0 }, { 0.75, 0 }, { 1, 1 } }), speed = { 0.35, 0.35 }, spread = 0, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5, locked = false },
			V3((i - 3) * 0.3 * sd.s, y, 0))
		table.insert(sd.st.slots, e)
	end
	local _, cur = at(h, sd, { name = "Cursor", tex = TX.Pixel, atlas = true, life = { 0.18, 0.18 }, size = NS({ { 0, 0.16 }, { 1, 0.16 } }),
		col = ColorSequence.new(rgb(220, 210, 255)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 }, V3(0, y, 0))
	sd.st.cur = cur; sd.st.curA = cur.Parent
	sd.st.ph = rng:NextNumber() * 2.6
end, function(h, sd, t, dt)
	local T = 2.6
	local u = (t + sd.st.ph) % T
	local n = math.floor(u / 0.18) + 1 -- glyph index being typed
	local prev = sd.st.n or 0; sd.st.n = n
	if n ~= prev and n >= 1 and n <= 5 then emitN(h, sd.st.slots[n], 1, true) end
	local ci = math.clamp(n, 1, 6)
	local y = sd.size.Y * 0.5 + 0.45 * sd.s
	sd.st.curA.Position = V3((ci - 2.5) * 0.3 * sd.s, y + math.min(u, 1.0) * 0, 0)
	if (u % 0.4) < 0.2 and rng:NextNumber() < dt * 12 then emitN(h, sd.st.cur, 1, true) end
end)

-- 11 ZERO-DAY — "Siren": a rotating warning beacon: two yellow light beams sweep round the part like an alarm lamp,
-- ⚠ signs pop on the shell each time a beam passes the front, the strips strobe yellow/red.
def(11, "zeroday", "Zero-Day", "Siren", rgb(244, 211, 94), 0.85, function(h, sd, P)
	base(h, sd, P, 0.85)
	neonSave(h, sd)
	sd.st.beams = {}
	if not h.lite then
		local c = at(h, sd, nil, V3(0, sd.size.Y * 0.15, 0))
		for i = 1, 2 do
			local tip = at(h, sd, nil)
			local b = tag(Instance.new("Beam"))
			b.Attachment0 = c; b.Attachment1 = tip; b.FaceCamera = true; b.LightEmission = 1; b.LightInfluence = 0
			b.Width0 = 0.25 * sd.s; b.Width1 = sd.diag * 0.75; b.Segments = 6
			b.Texture = TX.Glow; b.TextureMode = Enum.TextureMode.Stretch
			b.Color = C2(rgb(255, 250, 200), rgb(255, 190, 40)); b.Transparency = NS({ { 0, 0.15 }, { 0.6, 0.6 }, { 1, 1 } })
			b.Parent = c
			table.insert(sd.st.beams, { tip = tip, ph = (i - 1) * math.pi })
		end
	end
	sd.st.warn = src(h, sd, sd.body, { name = "Warn", tex = TX.Hazard, atlas = true, life = { 0.45, 0.6 }, size = STAMP(0.38),
		col = C2(rgb(255, 245, 160), rgb(255, 90, 40)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.4 }, 0)
	sd.st.spark = src(h, sd, sd.det, { name = "AlarmSpark", tex = TX.Streak, life = { 0.2, 0.3 }, size = NS({ { 0, 0.2 }, { 1, 0.04 } }),
		col = C2(WHITE, rgb(255, 80, 40)), speed = { 3, 5 }, drag = 4, acc = V3(0, -8, 0), le = 1, z = 0.3, orient = VPAR, rot = { 0, 0 }, rs = { 0, 0 }, locked = false }, 0)
end, function(h, sd, t, dt)
	local ang = t * math.pi * 2 / 1.3
	local L = sd.diag * 1.6
	for _, b in sd.st.beams do
		local a = ang + b.ph
		b.tip.Position = V3(math.cos(a) * L, sd.size.Y * 0.15, math.sin(a) * L)
	end
	local phase = (ang / math.pi) % 1
	local prev = sd.st.p or phase; sd.st.p = phase
	if prev > phase then burst(h, sd.st.warn, 1.5); burst(h, sd.st.spark, 3) end
	local red = (math.floor(ang / math.pi) % 2 == 0)
	neonSet(h, sd, red and rgb(255, 60, 40) or rgb(255, 230, 80), 0.75 * (0.5 + 0.5 * math.cos(phase * math.pi * 2)))
end)

-- 12 KERNEL — "Atom Core": the part becomes a nucleus: three electrons on tilted orbits draw glowing green trails,
-- the core pulses with each completed orbit, atom glyphs bloom on the strips.
def(12, "kernel", "Kernel", "Atom Core", rgb(62, 201, 143), 0.85, function(h, sd, P)
	base(h, sd, P, 0.85)
	neonSave(h, sd)
	sd.st.el = {}
	local n = h.lite and 1 or 3
	for i = 1, n do
		local a0 = at(h, sd, { name = "Electron", tex = TX.Glow, life = { 0.1, 0.1 }, size = NS({ { 0, 0.34 }, { 1, 0.2 } }), col = C2(WHITE, rgb(150, 255, 200)), speed = { 0, 0 }, le = 1, z = 0.6 })
		a0:FindFirstChildOfClass("ParticleEmitter").Rate = 45
		local a1 = at(h, sd, nil)
		if not h.lite then
			local tr = tag(Instance.new("Trail"))
			tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.35; tr.LightEmission = 1; tr.FaceCamera = true
			tr.Color = C2(WHITE, P.C); tr.Transparency = NS({ { 0, 0 }, { 1, 1 } }); tr.WidthScale = NS({ { 0, 1 }, { 1, 0 } })
			tr.Parent = a0
		end
		table.insert(sd.st.el, { a0 = a0, a1 = a1, tilt = CFrame.Angles(math.rad(70), math.rad((i - 1) * 60), 0), ph = i * 0.37 })
	end
	sd.st.atom = src(h, sd, sd.det, { name = "AtomBloom", tex = TX.Kernel, atlas = true, life = { 0.5, 0.7 }, size = STAMP(0.36),
		col = C2(WHITE, P.C), speed = { 0, 0 }, rs = { 60, 120 }, le = 1, z = 0.4 }, 0)
	local _, core = at(h, sd, { name = "CorePulse", tex = TX.Glow, life = { 0.35, 0.35 }, size = NS({ { 0, sd.diag * 0.45 }, { 1, sd.diag * 0.9 } }), abs = true,
		tr = NS({ { 0, 0.55 }, { 1, 1 } }), col = C2(WHITE, P.C), speed = { 0, 0 }, le = 1, z = -0.3 })
	sd.st.core = core
end, function(h, sd, t, dt)
	local r = sd.diag * 0.62
	for _, e in sd.st.el do
		local a = (t * 1.3 + e.ph) * math.pi * 2
		local p = e.tilt * V3(math.cos(a) * r, 0, math.sin(a) * r * 0.55)
		e.a0.Position = p; e.a1.Position = p + e.tilt:VectorToWorldSpace(V3(0, 0.14 * sd.s, 0))
	end
	local u = (t * 1.3) % 1
	local prev = sd.st.u or u; sd.st.u = u
	if prev > u then emitN(h, sd.st.core, 1, true); burst(h, sd.st.atom, 1) end
	neonSet(h, sd, rgb(200, 255, 220), 0.7 * gauss(u / 0.12) + 0.7 * gauss((u - 1) / 0.12))
end)

-- 13 EXPLOIT — "Breach": a red crosshair LOCKS onto a random spot of the shell (anticipation), then the spot BREACHES:
-- a ring blast, sparks, and bugs crawl out over the surface.
def(13, "exploit", "Exploit", "Breach", rgb(217, 71, 43), 0.85, function(h, sd, P)
	base(h, sd, P, 0.85)
	local zl = sd.skin
	sd.st.lock = src(h, sd, zl, { name = "Crosshair", tex = TX.Bug, atlas = true, life = { 0.42, 0.42 },
		size = NS({ { 0, 0.9 }, { 0.6, 0.38 }, { 1, 0.38 } }), col = C2(rgb(255, 230, 220), rgb(255, 60, 40)), tr = NS({ { 0, 1 }, { 0.3, 0 }, { 1, 0 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 180, 180 }, le = 1, z = 0.5 }, 0)
	sd.st.blast = src(h, sd, zl, { name = "Blast", tex = TX.Ring, life = { 0.3, 0.3 }, size = NS({ { 0, 0.2 }, { 1, 1.1 } }),
		tr = NS({ { 0, 0 }, { 1, 1 } }), col = C2(WHITE, rgb(255, 90, 40)), speed = { 0, 0 }, le = 1, z = 0.45 }, 0)
	sd.st.spark = src(h, sd, zl, { name = "BreachSpark", tex = TX.Streak, life = { 0.2, 0.35 }, size = NS({ { 0, 0.26 }, { 1, 0.05 } }),
		col = C2(WHITE, rgb(255, 110, 40)), speed = { 4, 7 }, drag = 5, acc = V3(0, -10, 0), le = 1, z = 0.4, orient = VPAR, rot = { 0, 0 }, rs = { 0, 0 }, locked = false }, 0)
	sd.st.bug = src(h, sd, zl, { name = "Bug", tex = TX.Bug, atlas = true, life = { 1.0, 1.4 }, size = POP(0.24),
		col = C2(rgb(255, 160, 120), rgb(200, 40, 20)), speed = { 0.3, 0.6 }, drag = 1.5, rs = { -120, 120 }, le = 0.3, z = 0.3 }, 0)
	sd.st.next = rng:NextNumber() * 0.6
end, function(h, sd, t, dt)
	if t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(0.7, 1.0)
		local z = pickZone(sd.st.lock)
		if z then
			z.e:Emit(1)
			local zp = z.p
			task.delay(0.4, function()
				if h.dead then return end
				for _, s in { sd.st.blast, sd.st.spark, sd.st.bug } do
					for _, zz in s.zones do if zz.p == zp then emitN(h, zz.e, s == sd.st.spark and 6 or (s == sd.st.bug and 2.5 or 1), s == sd.st.blast) end end
				end
			end)
		end
	end
end)

-- 14 BLACKHAT — "Hood": a cloak of slate smoke POURS DOWN off the part's top (alpha, never glows), cold white
-- glints cut through it, and a white skull sigil surfaces in the smoke behind, then sinks.
def(14, "blackhat", "Blackhat", "Hood", rgb(91, 107, 140), 0.9, function(h, sd, P)
	base(h, sd, P, 0.9, { dust1 = WHITE, dust2 = rgb(190, 200, 225), dust3 = rgb(90, 100, 130), wispLE = 0, wisp1 = rgb(60, 66, 84), wisp2 = rgb(35, 38, 50), wisp3 = rgb(20, 22, 30), wispY = -0.25, wispA = 0.35, glintC = rgb(200, 220, 255), orbC = rgb(170, 190, 230), hazeLE = 0, haze1 = rgb(40, 44, 58), haze2 = rgb(18, 20, 28), hazeA = 0.55 })
	local sl = slider(h, sd, 0.12); sl.set(0.95)
	src(h, sd, sl.zl, { name = "Cloak", tex = TX.Smoke, fb4 = true, life = { 1.3, 1.7 }, size = NS({ { 0, 0.5 }, { 1, 1.2 } }),
		tr = NS({ { 0, 1 }, { 0.2, 0.3 }, { 0.7, 0.45 }, { 1, 1 } }), col = C2(rgb(70, 78, 100), rgb(20, 22, 30)), speed = { 0.05, 0.2 }, drag = 0.8,
		acc = V3(0, -0.9, 0), rs = { -20, 20 }, le = 0, z = 0.05, locked = false }, 6, nil, true)
	local _, sig = at(h, sd, { name = "Sigil", tex = TX.Skull, atlas = true, life = { 1.6, 1.6 }, size = NS({ { 0, sd.diag * 0.35 }, { 1, sd.diag * 0.42 } }), abs = true,
		tr = NS({ { 0, 1 }, { 0.35, 0.35 }, { 0.65, 0.35 }, { 1, 1 } }), col = ColorSequence.new(rgb(220, 230, 255)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 0.6, z = -0.8 })
	sd.st.sig = sig
	sd.st.cut = src(h, sd, sd.skin, { name = "ColdCut", tex = TX.Streak, life = { 0.12, 0.18 }, size = NS({ { 0, 0.6 }, { 1, 0.2 } }), col = ColorSequence.new(WHITE),
		speed = { 0, 0 }, rot = { 90, 90 }, rs = { 0, 0 }, le = 1, z = 0.4 }, 0)
	sd.st.ph = rng:NextNumber() * 3
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 3.0
	local prev = sd.st.u or u; sd.st.u = u
	if prev > u then emitN(h, sd.st.sig, 1, true) end
	if rng:NextNumber() < dt * 3 then burst(h, sd.st.cut, 1) end
end)

-- 15 OVERMIND — "Hive Mind": eyes OPEN all over the shell at once, look around, blink in sync; after each blink a
-- lavender mind-wave ripples out, psychic wisps spiral upward.
def(15, "overmind", "Overmind", "Hive Mind", rgb(176, 122, 240), 0.9, function(h, sd, P)
	base(h, sd, P, 0.9, { wispY = 0.4 })
	sd.st.eye = src(h, sd, sd.skin, { name = "Eye", tex = TX.Eye, atlas = true, life = { 1.25, 1.25 },
		size = NS({ { 0, 0 }, { 0.1, 0.34 }, { 0.85, 0.34 }, { 0.92, 0.05 }, { 1, 0 } }), col = C2(WHITE, rgb(220, 190, 255)), speed = { 0, 0 }, rot = { -10, 10 }, rs = { 0, 0 }, le = 0.9, z = 0.4 }, 0)
	local _, wave = at(h, sd, { name = "MindWave", tex = TX.Ring, life = { 0.6, 0.6 }, size = NS({ { 0, sd.diag * 0.4 }, { 1, sd.diag * 1.6 } }), abs = true,
		tr = NS({ { 0, 0.1 }, { 1, 1 } }), col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = -0.2 })
	sd.st.wave = wave
	src(h, sd, sd.body, { name = "Psy", tex = TX.Wisp, atlas = true, life = { 1.0, 1.4 }, size = NS({ { 0, 0.3 }, { 1, 0.6 } }), tr = SOFT,
		col = C2(rgb(240, 220, 255), P.C), speed = { 0.4, 0.7 }, spread = 25, drag = 0.5, acc = V3(0, 0.8, 0), rs = { 120, 200 }, le = 0.8, z = 0.1, locked = false }, 5, nil, true)
	sd.st.ph = rng:NextNumber() * 1.6
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 1.6
	local prev = sd.st.u or u; sd.st.u = u
	if prev > u then burst(h, sd.st.eye, h.lite and 2 or 5) end
	if prev < 1.25 and u >= 1.25 then emitN(h, sd.st.wave, 1, true) end
end)

-- 16 FATAL ERROR — "Crash Stack": error windows STAMP onto the part one after another (stacking up-right), then the
-- stack shatters into glitch slices with a red flash; the strips flash red on the crash.
def(16, "fatalerror", "Fatal Error", "Crash Stack", rgb(232, 228, 216), 0.95, function(h, sd, P)
	base(h, sd, P, 0.95, { dust2 = rgb(255, 200, 200), dust3 = rgb(255, 70, 70), glintC = rgb(255, 90, 90) })
	neonSave(h, sd)
	sd.st.win = {}
	for i = 1, 3 do
		local _, e = at(h, sd, { name = "ErrWin", tex = TX.Err, atlas = true, life = { 1.15 - i * 0.18, 1.15 - i * 0.18 }, size = STAMP(0.55),
			col = ColorSequence.new(WHITE), tr = NS({ { 0, 0 }, { 0.92, 0 }, { 1, 1 } }), speed = { 0, 0 }, rot = { -6, 6 }, rs = { 0, 0 }, le = 0.4, z = 0.6 + i * 0.05 },
			V3((i - 2) * 0.22 * sd.s, (i - 1) * 0.2 * sd.s + sd.size.Y * 0.1, 0))
		table.insert(sd.st.win, e)
	end
	sd.st.slice = src(h, sd, sd.skin, { name = "Slice", tex = TX.Glitch, atlas = true, life = { 0.25, 0.4 }, size = POP(0.5),
		col = C2(WHITE, rgb(255, 50, 60)), speed = { 1.5, 3 }, drag = 3, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.45, locked = false }, 0)
	local _, fl = at(h, sd, { name = "RedFlash", tex = TX.Glow, life = { 0.18, 0.18 }, size = NS({ { 0, sd.diag * 0.9 }, { 1, sd.diag * 1.2 } }), abs = true,
		tr = NS({ { 0, 0.2 }, { 1, 1 } }), col = ColorSequence.new(rgb(255, 40, 50)), speed = { 0, 0 }, le = 1, z = -0.4 })
	sd.st.flash = fl
	sd.st.ph = rng:NextNumber() * 1.9
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 1.9
	local prev = sd.st.u or u; sd.st.u = u
	local function cross(m) return (prev < m and u >= m) or (prev > u and m <= u) end
	for i, m in { 0.0, 0.18, 0.36 } do if cross(m) then emitN(h, sd.st.win[i], 1, true) end end
	if cross(1.0) then burst(h, sd.st.slice, 8); emitN(h, sd.st.flash, 1, true) end
	neonSet(h, sd, rgb(255, 40, 50), gauss((u - 1.0) / 0.1) * 0.95)
end)

-- 17 KILL SWITCH — "Power Cut": the part's power DIES (strips flicker and go dark, particles stop), then it slams back
-- on: a ⏻ shockwave, magenta arcs crawl over the shell, a light surge.
def(17, "killswitch", "Kill Switch", "Power Cut", rgb(196, 59, 216), 0.95, function(h, sd, P)
	base(h, sd, P, 0.95)
	neonSave(h, sd)
	local d = sd.diag
	local _, pw = at(h, sd, { name = "PowerWave", tex = TX.Power, atlas = true, life = { 0.5, 0.5 }, size = NS({ { 0, d * 0.3 }, { 1, d * 1.1 } }), abs = true,
		tr = NS({ { 0, 0 }, { 1, 1 } }), col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 })
	local _, rg = at(h, sd, { name = "SurgeRing", tex = TX.Ring, life = { 0.4, 0.4 }, size = NS({ { 0, d * 0.5 }, { 1, d * 1.7 } }), abs = true,
		tr = NS({ { 0, 0 }, { 1, 1 } }), col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = -0.2 })
	sd.st.pw, sd.st.rg = pw, rg
	sd.st.arc = src(h, sd, sd.skin, { name = "Arc", tex = TX.Bolt, atlas = true, life = { 0.08, 0.14 }, size = POP(0.55),
		col = C2(WHITE, rgb(240, 120, 255)), speed = { 0, 0 }, rs = { 0, 0 }, le = 1, br = 2, z = 0.4 }, 0)
	sd.st.ph = rng:NextNumber() * 2.4
	if h.light then h.light.Color = P.C end
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 2.4
	local prev = sd.st.u or u; sd.st.u = u
	local off = 0
	if u > 1.4 and u < 1.9 then
		off = (u < 1.65) and ((math.floor(u * 30) % 3 == 0) and 0.2 or 1) or 1 -- flicker, then dead
	end
	neonSet(h, sd, rgb(15, 8, 20), off)
	for _, s in h.srcs do if s.sd == sd and s.auto then for _, z in s.zones do z.e.Enabled = off < 0.5 end end end
	if prev < 1.9 and u >= 1.9 then emitN(h, sd.st.pw, 1, true); emitN(h, sd.st.rg, 1, true); burst(h, sd.st.arc, 6) end
	if u >= 1.9 or u < 1.2 then
		local surge = gauss((u - 1.9) / 0.12)
		if rng:NextNumber() < dt * (4 + 40 * surge) then burst(h, sd.st.arc, 1) end
		if h.light then h.light.Brightness = 1 + 5 * surge end
		if u >= 1.9 then neonSet(h, sd, WHITE, surge * 0.8) end
	elseif h.light then h.light.Brightness = 0 end
end)

-- 18 FIRMWARE — "Flash Progress": a ring of 10 data dots around the part lights up ONE BY ONE like a loading circle;
-- when it completes the part flashes sky-blue and gears spin on the strips; cool data dust rises.
def(18, "firmware", "Firmware", "Flash Progress", rgb(127, 211, 255), 1.0, function(h, sd, P)
	base(h, sd, P, 1.0, { dustY = 0.15 })
	neonSave(h, sd)
	sd.st.dots = {}
	local n = h.lite and 6 or 10
	local r = sd.diag * 0.6
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2
		local _, e = at(h, sd, { name = "Dot", tex = TX.Glow, life = { 0.9, 0.9 }, size = NS({ { 0, 0.42 }, { 0.15, 0.26 }, { 1, 0.2 } }),
			tr = NS({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), col = C2(WHITE, P.C), speed = { 0, 0 }, le = 1, z = 0.5 },
			V3(math.cos(a) * r, sd.size.Y * 0.05 + math.sin(a) * r * 0.9, 0))
		table.insert(sd.st.dots, e)
	end
	sd.st.gear = src(h, sd, sd.det, { name = "Gear", tex = TX.Gear, atlas = true, life = { 0.8, 1.0 }, size = POP(0.4),
		col = C2(WHITE, P.C), speed = { 0, 0 }, rs = { 180, 260 }, le = 1, z = 0.4 }, 0)
	sd.st.ph = rng:NextNumber() * 2
end, function(h, sd, t, dt)
	local n = #sd.st.dots
	local T = 0.11 * n + 0.6
	local u = (t + sd.st.ph) % T
	local i = math.floor(u / 0.11) + 1
	local prev = sd.st.i or 0; sd.st.i = i
	if i ~= prev and i <= n then emitN(h, sd.st.dots[i], 1, true) end
	if i == n + 1 and prev == n then burst(h, sd.st.gear, 3) end
	local done = u - 0.11 * n
	neonSet(h, sd, rgb(220, 245, 255), (done > 0) and gauss((done - 0.05) / 0.12) or 0)
end)

-- 19 SEGFAULT — "Memory Leak": NULL/0x0 fragments peel off the shell, drift out and FREEZE mid-air (hard drag), then
-- glitch-blink out of existence; pink leak drips slide down; the part ghosts (offset glints) when a fragment dies.
def(19, "segfault", "Segfault", "Memory Leak", rgb(255, 158, 199), 1.0, function(h, sd, P)
	base(h, sd, P, 1.0)
	src(h, sd, sd.skin, { name = "Frag", tex = TX.Segv, atlas = true, life = { 1.2, 1.5 }, size = POP(0.3),
		tr = NS({ { 0, 0 }, { 0.7, 0 }, { 0.74, 0.9 }, { 0.78, 0 }, { 0.84, 0.9 }, { 0.88, 0.1 }, { 0.92, 1 }, { 1, 1 } }),
		col = C2(WHITE, P.C), speed = { 1.2, 1.8 }, drag = 7, rot = { -12, 12 }, rs = { 0, 0 }, le = 0.8, z = 0.35, locked = false }, 6, nil, true)
	src(h, sd, sd.body, { name = "Leak", tex = TX.Drip, atlas = true, life = { 0.9, 1.2 }, size = NS({ { 0, 0 }, { 0.3, 0.22 }, { 1, 0.16 } }),
		col = C2(WHITE, P.C), speed = { 0, 0 }, acc = V3(0, -1.2, 0), rot = { 0, 0 }, rs = { 0, 0 }, le = 0.8, z = 0.25 }, 5, nil, true)
	sd.st.ghost = src(h, sd, sd.det, { name = "Ghost", tex = TX.Glitch, atlas = true, life = { 0.06, 0.12 }, size = POP(0.6),
		col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 }, 0)
end, function(h, sd, t, dt)
	if math.noise(t * 2.1, sd.diag * 3) > 0.3 and rng:NextNumber() < dt * 14 then burst(h, sd.st.ghost, 1) end
end)

-- 20 BLUESCREEN — "Stop Code": the part FREEZES into a blue screen: strips snap BSOD-blue, CRT lines roll down over the
-- silhouette, a big :( and window frames stamp on, then it reboots back to normal.
def(20, "bluescreen", "Bluescreen", "Stop Code", rgb(46, 75, 255), 1.0, function(h, sd, P)
	base(h, sd, P, 1.0)
	neonSave(h, sd)
	local sl = slider(h, sd, 0.06); sd.st.sl = sl
	sd.st.crt = src(h, sd, sl.zl, { name = "CRT", tex = TX.Glow, life = { 0.25, 0.3 }, size = NS({ { 0, 0.22 }, { 1, 0.1 } }),
		col = C2(rgb(210, 220, 255), rgb(46, 75, 255)), speed = { 0, 0 }, le = 1, z = 0.35, locked = false }, 0)
	local _, sad = at(h, sd, { name = "Sad", tex = TX.Bsod, atlas = true, life = { 0.95, 0.95 }, size = STAMP(sd.diag * 0.32), abs = true,
		col = ColorSequence.new(WHITE), tr = NS({ { 0, 0 }, { 0.9, 0 }, { 1, 1 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 0.6, z = 0.8 }, V3(0, sd.size.Y * 0.1, 0))
	sd.st.sad = sad
	sd.st.win = src(h, sd, sd.body, { name = "Panel", tex = TX.Bsod, atlas = true, life = { 0.6, 0.8 }, size = STAMP(0.4),
		col = C2(rgb(140, 160, 255), P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.5 }, 0)
	sd.st.ph = rng:NextNumber() * 2.6
	if h.light then h.light.Color = P.C end
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 2.6
	local prev = sd.st.u or u; sd.st.u = u
	local on = u < 1.0
	neonSet(h, sd, rgb(30, 70, 255), on and 1 or math.max(0, 1 - (u - 1.0) / 0.15))
	if prev > u then emitN(h, sd.st.sad, 1, true); burst(h, sd.st.win, 3) end
	if on then
		local v = 1 - ((u * 3) % 1) -- 3 lines roll down
		sd.st.sl.set(v)
		emitN(h, sd.st.crt.zones[1].e, dt * 90)
	else sd.st.sl.set(-1) end
	if h.light then h.light.Brightness = on and 2.5 or 0.3 end
end)

-- 21 BRICKED — "Dead Weight": the part is a dead brick: dead (black) pixels stick on the shell, strips dim to grey; heavy
-- pink bricks break off the bottom and DROP hard, each landing kicks a dusty thud.
def(21, "bricked", "Bricked", "Dead Weight", rgb(240, 58, 203), 1.0, function(h, sd, P)
	base(h, sd, P, 1.0, { dustY = -0.3 })
	neonSave(h, sd)
	neonSet(h, sd, rgb(90, 70, 90), 0.75)
	src(h, sd, sd.skin, { name = "DeadPixel", tex = TX.Pixel, atlas = true, life = { 0.8, 1.4 }, size = NS({ { 0, 0.16 }, { 1, 0.16 } }),
		col = ColorSequence.new(rgb(20, 10, 20)), tr = NS({ { 0, 0 }, { 0.9, 0 }, { 1, 1 } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 0, z = 0.3 }, 6, nil, true)
	local sl = slider(h, sd, 0.1); sl.set(0.03); sd.st.sl = sl
	sd.st.brick = src(h, sd, sl.zl, { name = "Brick", tex = TX.Brick, atlas = true, life = { 0.5, 0.5 }, size = NS({ { 0, 0.34 }, { 1, 0.34 } }),
		col = C2(rgb(255, 170, 230), P.C), tr = NS({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), speed = { 0.2, 0.4 }, acc = V3(0, -40, 0), rs = { -90, 90 }, le = 0.4, z = 0.2, locked = false }, 0)
	local floorY = -sd.size.Y * 0.5 - 0.4 * sd.s
	local _, thud = at(h, sd, { name = "Thud", tex = TX.Smoke, fb4 = true, life = { 0.5, 0.7 }, size = NS({ { 0, 0.4 }, { 1, 1.2 } }),
		tr = NS({ { 0, 0.3 }, { 1, 1 } }), col = C2(rgb(220, 180, 210), rgb(120, 90, 120)), speed = { 1.2, 2 }, spread = 80, drag = 4, le = 0.1, z = 0.1, locked = false }, V3(0, floorY, 0))
	sd.st.thud = thud
	sd.st.next = rng:NextNumber() * 0.8
end, function(h, sd, t, dt)
	if t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(0.6, 1.0)
		emitN(h, sd.st.brick.zones[1].e, 1, true)
		task.delay(0.22, function() if not h.dead then emitN(h, sd.st.thud, 4) end end)
	end
end)

-- 22 CORRUPTED — "RGB Tear": horizontal tear bands JUMP across the part: in each band lime and magenta copies split apart
-- (chromatic aberration), pixel noise boils on the shell, the strips jitter between lime and magenta.
def(22, "corrupted", "Corrupted", "RGB Tear", rgb(157, 255, 58), 1.1, function(h, sd, P)
	base(h, sd, P, 1.1, { dust2 = rgb(255, 120, 230), wisp2 = rgb(255, 80, 220) })
	neonSave(h, sd)
	local sl = slider(h, sd, 0.06); sd.st.sl = sl
	local function tear(col, dx)
		return src(h, sd, sl.zl, { name = "Tear", tex = TX.Glitch, atlas = true, life = { 0.07, 0.12 }, size = NS({ { 0, 0.55 }, { 1, 0.55 } }),
			col = ColorSequence.new(col), speed = { dx, dx }, spread = 0, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.45, locked = false, dir = Enum.NormalId.Right }, 0)
	end
	sd.st.tl = tear(rgb(157, 255, 58), -2.2)
	sd.st.tm = tear(rgb(255, 40, 220), 2.2)
	sd.st.tw = tear(WHITE, 0)
	src(h, sd, sd.skin, { name = "Noise", tex = TX.Pixel, atlas = true, life = { 0.05, 0.12 }, size = NS({ { 0, 0.12 }, { 1, 0.12 } }),
		col = CSQ({ { 0, rgb(157, 255, 58) }, { 0.5, rgb(255, 40, 220) }, { 1, WHITE } }), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, 30, nil, true)
	sd.st.next = 0
end, function(h, sd, t, dt)
	if t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(0.09, 0.2)
		sd.st.sl.set(rng:NextNumber(0.05, 0.95))
		if rng:NextNumber() < 0.8 then
			emitN(h, sd.st.tl.zones[1].e, 1); emitN(h, sd.st.tm.zones[1].e, 1); emitN(h, sd.st.tw.zones[1].e, 1)
		end
		local r = rng:NextNumber()
		neonSet(h, sd, r < 0.4 and rgb(157, 255, 58) or (r < 0.8 and rgb(255, 40, 220) or WHITE), 0.9)
	end
end)

-- 23 MELTDOWN — "Molten Core": the strips glow white-hot and throb, molten drops SWELL on the underside and fall with
-- gravity leaving a streak, flames lick up off the top, embers rise, heat haze; orange light flickers.
def(23, "meltdown", "Meltdown", "Molten Core", rgb(255, 106, 31), 1.15, function(h, sd, P)
	base(h, sd, P, 1.15, { dust1 = rgb(255, 240, 200), dust2 = rgb(255, 170, 60), dust3 = rgb(255, 70, 20), dustY = 0.25, wispY = 0.4 })
	neonSave(h, sd)
	local sl = slider(h, sd, 0.08); sl.set(0.0); sd.st.sl = sl
	sd.st.swell = src(h, sd, sl.zl, { name = "Swell", tex = TX.Drip, atlas = true, life = { 0.55, 0.55 }, size = GROW(0.3),
		col = C2(rgb(255, 250, 210), rgb(255, 120, 20)), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3 }, 0)
	sd.st.drop = src(h, sd, sl.zl, { name = "Drop", tex = TX.Streak, life = { 0.45, 0.6 }, size = NS({ { 0, 0.3 }, { 1, 0.18 } }),
		col = C3(WHITE, rgb(255, 160, 40), rgb(255, 60, 10)), speed = { 0.3, 0.3 }, spread = 0, dir = Enum.NormalId.Bottom, acc = V3(0, -20, 0), orient = VPAR, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.3, locked = false }, 0)
	local top = slider(h, sd, 0.1); top.set(0.92)
	src(h, sd, top.zl, { name = "Flame", tex = TX.Fire, fb4 = true, life = { 0.45, 0.6 }, size = NS({ { 0, 0.4 }, { 0.3, 0.55 }, { 1, 0.1 } }),
		col = C3(rgb(255, 240, 190), rgb(255, 140, 30), rgb(220, 40, 10)), tr = NS({ { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } }), speed = { 0.2, 0.5 }, spread = 15,
		acc = V3(0, 2.5, 0), rot = { -10, 10 }, rs = { 0, 0 }, le = 0.9, br = 1.5, z = 0.2, locked = false }, 9, nil, true)
	src(h, sd, sd.skin, { name = "Ember", tex = TX.Glow, life = { 0.7, 1.1 }, size = tw(0.12), col = C2(rgb(255, 240, 180), rgb(255, 90, 20)),
		speed = { 0.3, 0.7 }, drag = 0.8, acc = V3(0, 2, 0), le = 1, z = 0.3, locked = false }, 8, nil, true)
	sd.st.next = rng:NextNumber() * 0.4
	if h.light then h.light.Color = rgb(255, 120, 40) end
end, function(h, sd, t, dt)
	local n = math.noise(t * 4, sd.diag)
	neonSet(h, sd, rgb(255, 245, 210), 0.55 + 0.4 * n)
	if h.light then h.light.Brightness = 2 + 1.5 * n end
	if t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(0.35, 0.6)
		emitN(h, sd.st.swell.zones[1].e, 1, true)
		task.delay(0.5, function() if not h.dead then emitN(h, sd.st.drop.zones[1].e, 1, true) end end)
	end
end)

-- 24 CORE DUMP — "Data Spew": the part VENTS its memory: packets of cyan hex bytes jet out of its top in bursts
-- (4 quick spurts, pause), a fast data ring with trails circles it, data bars flicker on the strips.
def(24, "coredump", "Core Dump", "Data Spew", rgb(0, 229, 255), 1.15, function(h, sd, P)
	base(h, sd, P, 1.15)
	neonSave(h, sd)
	local _, jet = at(h, sd, { name = "HexJet", tex = TX.Hex, atlas = true, life = { 0.8, 1.1 }, size = POP(0.3),
		col = C2(WHITE, P.C), speed = { 4, 6.5 }, spread = 14, drag = 1.6, acc = V3(0, -4, 0), rot = { -10, 10 }, rs = { -30, 30 }, le = 1, z = 0.4, locked = false },
		V3(0, sd.size.Y * 0.48, 0))
	sd.st.jet = jet
	local _, mist = at(h, sd, { name = "JetMist", tex = TX.Dust, atlas = true, life = { 0.5, 0.7 }, size = NS({ { 0, 0.3 }, { 1, 0.8 } }), tr = SOFT,
		col = C2(WHITE, P.C), speed = { 3, 5 }, spread = 10, drag = 3, le = 1, z = 0.3, locked = false }, V3(0, sd.size.Y * 0.48, 0))
	sd.st.mist = mist
	sd.st.ring = {}
	if not h.lite then
		for i = 1, 2 do
			local a0 = at(h, sd, nil); local a1 = at(h, sd, nil)
			local tr = tag(Instance.new("Trail"))
			tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.3; tr.LightEmission = 1; tr.FaceCamera = true
			tr.Color = C2(WHITE, P.C); tr.Transparency = NS({ { 0, 0 }, { 1, 1 } }); tr.WidthScale = NS({ { 0, 1 }, { 1, 0 } })
			tr.Parent = a0
			local e = mkE({ name = "Byte", tex = TX.Hex, atlas = true, life = { 0.3, 0.5 }, size = POP(0.18), col = C2(WHITE, P.C), speed = { 0, 0 }, le = 1, z = 0.5, locked = false }, sd.s)
			e.Rate = 10; e.Parent = a0
			table.insert(sd.st.ring, { a0 = a0, a1 = a1, ph = i * 0.5 })
		end
	end
	sd.st.bar = src(h, sd, sd.det, { name = "DataBar", tex = TX.Glitch, atlas = true, life = { 0.08, 0.14 }, size = POP(0.4),
		col = C2(WHITE, P.C), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.4 }, 0)
	sd.st.ph = rng:NextNumber() * 1.6
end, function(h, sd, t, dt)
	local u = (t + sd.st.ph) % 1.6
	local spurt = (u < 0.6) and ((u % 0.15) < 0.07)
	if spurt then emitN(h, sd.st.jet, dt * 60); emitN(h, sd.st.mist, dt * 25) end
	neonSet(h, sd, WHITE, spurt and 0.6 or 0)
	if rng:NextNumber() < dt * 8 then burst(h, sd.st.bar, 1) end
	local r = sd.diag * 0.6
	for _, o in sd.st.ring do
		local a = (t * 2.2 + o.ph) * math.pi * 2
		local p = CFrame.Angles(math.rad(12), 0, 0) * V3(math.cos(a) * r, 0, math.sin(a) * r)
		o.a0.Position = p; o.a1.Position = p + V3(0, 0.1 * sd.s, 0)
	end
end)

-- 25 BLACKOUT — "Eclipse": the part SWALLOWS light. Its strips go black; a black sun hangs behind it ringed by a white
-- eclipse corona; streaks of light are pulled INTO the part from all around; void cracks (black core, white-hot rim)
-- open on the shell; white pinpricks; a "diamond ring" flare flashes on the corona rim.
def(25, "blackout", "Blackout", "Eclipse", rgb(232, 232, 255), 1.2, function(h, sd, P)
	local INK = rgb(8, 8, 16)
	base(h, sd, P, 1.0, { dust1 = WHITE, dust2 = rgb(200, 200, 255), dust3 = rgb(120, 110, 200), glintC = rgb(200, 200, 255), orbC = rgb(160, 160, 255),
		wisp1 = rgb(30, 30, 45), wisp2 = rgb(12, 12, 22), wisp3 = INK, wispLE = 0, wispA = 0.3, wispY = -0.05, hazeLE = 0, haze1 = rgb(20, 20, 34), haze2 = INK, hazeA = 0.5 })
	neonSave(h, sd)
	neonSet(h, sd, INK, 1)
	-- light being swallowed: streaks pulled inward from a shell
	local sh = shell(h, sd, h.lite and 1.4 or 1.8)
	src(h, sd, sh, { name = "Inflow", tex = TX.Streak, life = { 0.45, 0.6 }, size = NS({ { 0, 0.32 }, { 1, 0.05 } }), tr = NS({ { 0, 1 }, { 0.3, 0 }, { 1, 0.4 } }),
		col = C2(WHITE, rgb(180, 170, 255)), speed = { sd.diag * 1.05 / sd.s, sd.diag * 1.25 / sd.s }, inward = true, shape = SPH, style = SURF,
		orient = VPAR, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.2, locked = true }, 22, nil, true)
	src(h, sd, sh, { name = "InDust", tex = TX.Dust, atlas = true, life = { 0.8, 1.0 }, size = NS({ { 0, 0.35 }, { 1, 0.1 } }), tr = NS({ { 0, 1 }, { 0.3, 0.2 }, { 1, 0.6 } }),
		col = C2(rgb(220, 220, 255), rgb(120, 110, 220)), speed = { sd.diag * 0.6 / sd.s, sd.diag * 0.7 / sd.s }, inward = true, shape = SPH, style = SURF,
		rs = { -40, 40 }, le = 0.8, z = 0.1, locked = true }, 8, nil, true)
	-- void cracks on the shell
	src(h, sd, sd.body, { name = "VoidCrack", tex = TX.VoidCrack, atlas = true, life = { 1.2, 1.6 },
		size = NS({ { 0, 0.1 }, { 0.1, 0.8 }, { 0.85, 0.78 }, { 1, 0.5 } }), tr = NS({ { 0, 0.5 }, { 0.1, 0 }, { 0.75, 0 }, { 1, 1 } }),
		col = ColorSequence.new(WHITE), speed = { 0, 0 }, rs = { 0, 0 }, le = 0, z = 0.3 }, 3.2, nil, true)
	src(h, sd, sd.skin, { name = "Pin", tex = TX.Star4, life = { 0.15, 0.25 }, size = tw(0.22), col = ColorSequence.new(WHITE), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, z = 0.45 }, 10, nil, true)
	if h.hero then
		local d = sd.diag
		local _, disk = at(h, sd, { name = "BlackSun", tex = TX.Disk, life = { 2.4, 2.4 }, size = NS({ { 0, d * 0.95 }, { 1, d * 0.95 } }), abs = true,
			tr = NS({ { 0, 1 }, { 0.2, 0.04 }, { 0.8, 0.04 }, { 1, 1 } }), col = ColorSequence.new(INK), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 0, z = -3.2 })
		disk.Rate = 1.0
		local _, cor = at(h, sd, { name = "Corona", tex = TX.Corona, life = { 2.4, 2.4 }, size = NS({ { 0, d * 1.62 }, { 1, d * 1.7 } }), abs = true,
			tr = NS({ { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.15 }, { 1, 1 } }), col = C2(WHITE, rgb(205, 200, 255)), speed = { 0, 0 }, rs = { -8, 8 }, le = 1, br = 1.6, z = -3.0 })
		cor.Rate = 1.0
		disk:Emit(1); cor:Emit(1)
		local fa = at(h, sd, nil)
		local _, fl = at(h, sd, { name = "DiamondRing", tex = TX.Flare, life = { 0.45, 0.45 }, size = NS({ { 0, d * 0.2 }, { 0.2, d * 1.1 }, { 1, d * 0.3 } }), abs = true,
			tr = NS({ { 0, 0 }, { 1, 1 } }), col = ColorSequence.new(WHITE), speed = { 0, 0 }, rot = { 0, 0 }, rs = { 0, 0 }, le = 1, br = 2, z = -2.8 })
		fl.Parent = fa
		sd.st.fl, sd.st.fa = fl, fa
		sd.st.next = 0.8
	end
end, function(h, sd, t, dt)
	if sd.st.fl and t >= sd.st.next then
		sd.st.next = t + rng:NextNumber(2.2, 3.2)
		local cam = workspace.CurrentCamera
		local a = rng:NextNumber() * math.pi * 2
		local r = sd.diag * 0.49
		local wv = cam and (cam.CFrame.RightVector * math.cos(a) + cam.CFrame.UpVector * math.sin(a)) or V3(math.cos(a), math.sin(a), 0)
		sd.st.fa.Position = sd.vol.CFrame:VectorToObjectSpace(wv) * r
		emitN(h, sd.st.fl, 1, true)
	end
end)

M.DEFS = D
local BY = {}
for r, d in D do BY[r] = d; BY[d.key] = d; BY[d.label] = d end
function M.defFor(r) if typeof(r) == "number" then return D[r] end return BY[r] end
function M.rankOf(r)
	if typeof(r) == "number" then return r end
	local d = BY[r]; if d then return d.rank end
	local low = { Common = 0, common = 0, Uncommon = 1, uncommon = 1, Rare = 2, rare = 2, Epic = 3, epic = 3, Legendary = 4, legendary = 4 }
	return low[r] or -1
end

---------------------------------------------------------------- ranks 2-4: base only (no signature)
local LOW = { [2] = { rgb(47, 127, 209), 0.25 }, [3] = { rgb(139, 69, 214), 0.4 }, [4] = { rgb(224, 163, 58), 0.55 } }

---------------------------------------------------------------- apply / clear / driver
function M.applyPart(partModel, rarity, opts)
	opts = opts or {}
	local rank = M.rankOf(rarity)
	local d = D[rank]
	if not d and not LOW[rank] then return nil end
	local h = { model = partModel, rank = rank, def = d, srcs = {}, restore = {}, sides = {}, t = 0, emitted = 0,
		lite = opts.lite == true, k = opts.k or 1, hero = opts.hero ~= false }
	for i, sd in sidesOf(partModel) do
		prepSide(h, partModel, sd)
		if i == 1 and opts.light and d and not h.lite then
			local L = tag(Instance.new("PointLight")); L.Name = "V2Light"; L.Color = d.tint; L.Brightness = 1.5
			L.Range = math.min(16, sd.diag * 2.2); L.Shadows = false; L.Parent = sd.vol
			h.light = L
		end
		if d then d.build(h, sd, pal(d.tint)) else base(h, sd, pal(LOW[rank][1]), LOW[rank][2], {}) end
		table.insert(h.sides, sd)
		if h.hero and #h.sides >= 1 then h.hero = false end -- hero-only elements on the first side only
	end
	partModel:SetAttribute("RarityVfx2", rank)
	M.handles[partModel] = h
	return h
end

-- static estimate of live particles (auto sources + manual budgets)
local function estimate(h)
	local n = 0
	for _, s in h.srcs do
		if s.auto then for _, z in s.zones do n += z.e.Rate * s.life end end
	end
	local sig = { [5] = 6, [6] = 9, [7] = 6, [8] = 8, [9] = 0, [10] = 5, [11] = 4, [12] = 5, [13] = 7, [14] = 2, [15] = 7, [16] = 6, [17] = 6, [18] = 8, [19] = 2, [20] = 6, [21] = 4, [22] = 4, [23] = 4, [24] = 14, [25] = 3 }
	n += (sig[h.rank] or 0) * #h.sides * h.k * (h.lite and 0.5 or 1)
	return n
end
M.estimate = estimate

function M.clear(model)
	for m, h in M.handles do
		if m == model or m:IsDescendantOf(model) then
			h.dead = true
			for p, c in h.restore do if p.Parent then p.Color = c end end
			M.handles[m] = nil
		end
	end
	for _, d in model:GetDescendants() do
		if d.Parent and CollectionService:HasTag(d, M.TAG) then d:Destroy() end
	end
end

-- robot: rarest first; top `fullTop` distinct rarities get the full signature, the rest lite; 1 light; budget.
function M.applyRobot(robot, rarities, opts)
	opts = opts or {}
	local budget = opts.budget or 220
	M.clear(robot)
	if not rarities then
		rarities = {}
		for _, m in robot:GetChildren() do if m:IsA("Model") and m:GetAttribute("Rarity") then rarities[m] = m:GetAttribute("Rarity") end end
	end
	local list = {}
	for m, r in rarities do
		local _, sz = m:GetBoundingBox()
		table.insert(list, { m = m, r = r, rank = M.rankOf(r), size = sz.Magnitude })
	end
	table.sort(list, function(a, b) if a.rank ~= b.rank then return a.rank > b.rank end return a.size > b.size end)
	local distinct, heroDone, lightGiven, hs = {}, {}, false, {}
	for _, it in list do
		if it.rank >= 0 and not table.find(distinct, it.rank) then table.insert(distinct, it.rank) end
		local pos = table.find(distinct, it.rank) or 99
		local d = D[it.rank]
		local wantLight = not lightGiven and d ~= nil and (it.rank == 17 or it.rank == 20 or it.rank == 23 or it.rank == 25) and pos <= (opts.fullTop or 2)
		local h = M.applyPart(it.m, it.r, { lite = pos > (opts.fullTop or 2), light = wantLight, hero = not heroDone[it.rank] })
		heroDone[it.rank] = true
		if wantLight then lightGiven = true end
		if h then table.insert(hs, h) end
	end
	-- budget: shrink the non-top parts first, then everything (floor 0.35)
	local function total() local n = 0 for _, h in hs do n += estimate(h) end return n end
	local tot = total()
	if tot > budget then
		for _, h in hs do if h.lite then h.k = 0.6; for _, s in h.srcs do s.rate *= 0.6; if s.auto then for _, z in s.zones do z.e.Rate *= 0.6 end end end end end
		tot = total()
	end
	if tot > budget then
		local k = math.max(0.35, budget / tot)
		for _, h in hs do h.k *= k; for _, s in h.srcs do s.rate *= k; if s.auto then for _, z in s.zones do z.e.Rate *= k end end end end
		tot = total()
	end
	return tot
end

local conn
function M.startDriver()
	if conn then return end
	conn = RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		for m, h in M.handles do
			if h.dead or not m.Parent then M.handles[m] = nil; continue end
			h.t += dt
			for _, s in h.srcs do
				if not s.auto and s.rate > 0 then
					s.acc += s.rate * dt
					local n = 0
					while s.acc >= 1 and n < 8 do
						s.acc -= 1; n += 1
						local z = pickZone(s, s.wfn and function(z) return s.wfn(h, z, h.t) end)
						if z then z.e:Emit(1); h.emitted += s.life end
					end
				end
			end
			if h.def and h.def.step then
				for _, sd in h.sides do
					local ok, err = pcall(h.def.step, h, sd, h.t, dt)
					if not ok then warn("RarityVfx2 step", h.rank, err); h.def = nil; break end
				end
			end
		end
	end)
end
function M.stopDriver() if conn then conn:Disconnect(); conn = nil end end
function M.running() return conn ~= nil end

-- debug: live particles from real emissions (manual) + auto rate x life, over `sec` seconds
function M.measure(model)
	local n = 0
	for m, h in M.handles do
		if m == model or m:IsDescendantOf(model) then
			for _, s in h.srcs do if s.auto then for _, z in s.zones do if z.e.Enabled then n += z.e.Rate * s.life end end end end
			n += h.emitted / math.max(h.t, 0.5)
			for _, d in m:GetDescendants() do if d:IsA("ParticleEmitter") and d.Rate > 0 and d.Parent:IsA("Attachment") then n += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2 end end
		end
	end
	return n
end

return M
