--!nonstrict
-- FxPro (owner: vfx, v3 10.11; v4 11.11 +FinStarburst, FinSnowman) — the sold one-shot cosmetics (Landing ×4, UberFx ×4, CrashFinisher ×6) rebuilt the way
-- the top Roblox VFX games do them (refs docs/references/vfx_v3: Jujutsu Shenanigans, The Strongest Battlegrounds,
-- Sol's RNG, Anime Vanguards): professional textures + flipbooks instead of Parts/primitives.
--   Layers: core flash (1–3 frames, white-hot) → main shape (textured shock rings flat on the snow / facing the camera,
--   radial rays, flipbook fire / smoke / ice shatter / lightning) → secondaries (streak sparks with VelocityParallel,
--   shards, embers) → tail (smoke, glints) + short PointLight + Beam bolts with gradients (lightning).
--   Textures: free Creator Store VFX pack «VFX PACK» (Euphoric Games Community, asset 112672322113504; inside: Roblox
--   official Particle Pack textures 10849xxxxx/1053xxxxx/867619398 and anime/impact flipbooks), see the v3 report.
-- API (called by FxShapes.Play — Fx.LandClean / Fx.Uber / Fx.Crash / Fx.Preview / showcase Driver all go through it):
--   FxPro.Has(id) -> bool
--   FxPro.Play(id, e)   e = FxShapes ctx: e:base() -> Vector3 (follows the rider), e.g (snow Y offset ≈ −2.8),
--                       e.k (scale), e.far (halve counts), e.isLocal (screen punch)
--   FxPro.SetTimeScale(k) (0 = freeze for screenshots), FxPro.Prewarm()
-- Perf: per Id a pool of 3 carriers (emitters built once, Emit only), ≤ FxPro.MAX_LIVE effects at once, ≤ ~120
-- particles per effect, ≤ 1 PointLight lit at a time, beams only for lightning; everything in workspace._FxShapes (Archivable=false).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local FxPro = {}
FxPro.MAX_LIVE = 10
FxPro.TimeScale = 1

local V = Vector3.new
local rgb = Color3.fromRGB
local TAU = math.pi * 2
local FAR = CFrame.new(0, -50000, 0)
local RNG = Random.new()

local function id(n)
	return "rbxassetid://" .. tostring(n)
end
-- textures (pack «VFX PACK», Euphoric Games Community, Creator Store 112672322113504 — free)
local TX = {
	Glow = id(1075864321), -- soft round glow (Roblox Particle Pack)
	Star4 = id(4963436775), -- 4-point star with halo — NOT USED (fix 11.11: background not pure black → visible square; replaced by Sparkle ×1.3)
	Sparkle = id(1053546634), -- crisp 4-point glint (Roblox Particle Pack)
	Impact = id(12761854004), -- white starburst
	ImpactSpiky = id(16954586568), -- spiky anime impact
	Splat = id(16937229477), -- ground impact splat (JJS-style star under the feet)
	Crack = id(16937144632), -- glowing ground crack
	RingThin = id(6862984716),
	RingSpiky = id(8904012224),
	RingSoft = id(8888098483),
	RingCrisp = id(1084952073), -- Roblox Particle Pack «Wave»
	ShockBurst = id(11536435403), -- radial shock burst — NOT USED (fix 11.11: rays hit the image border → straight cut; replaced by RingSpiky)
	ShockFB = id(16477162837), -- 4x4 dissipating shock rings
	RingBreakFB = id(12239789629), -- 4x4 ring breaking up
	ShatterFB = id(15514662196), -- 4x4 glass/ice shatter
	Rays = id(1084975295), -- Roblox Particle Pack «Rays»
	Spark = id(8037777212), -- thin 4-point spark
	Streak = id(10439119562), -- long streak (VelocityParallel)
	Line = id(8985611391), -- needle line (anamorphic flare)
	Specs = id(9997556038),
	SpecsDark = id(10632727506),
	BlackShards = id(12130244331),
	IceShard = id(17088300017),
	Smoke = id(16669188960), -- 4x4 anime smoke clumps
	SmokeSoft = id(14006773822), -- 4x4 smoke
	Fire1 = id(11395089850), -- 4x4 fire burst
	Fire2 = id(11395090403),
	Fire3 = id(11395118687),
	FireAnime = id(16676544947), -- 4x4 anime flame
	FireSlash = id(16951304645), -- 4x4 fire crescent slash
	Embers = id(11187840108),
	Explo = id(12782553831), -- 4x4 explosion
	Bolt2 = id(16951505034), -- 2x2 lightning
	Bolt4 = id(16676262776), -- 4x4 lightning
	Twirl = id(14426232568), -- swirl
	PortalSuck = id(16951208736),
	Rocks = id(12111686783), -- 2x2 rocks
	Crescent = id(12542784457), -- 4x4 crescents
	Confetti8 = "rbxassetid://100372830113463", -- Vallinologia «Confetti Explosion Flipbook» 8x8 (v1)
	Skull = "rbxassetid://128423845243530", -- alsoaguy «death-skull» (v1)
	Flake = "rbxassetid://1190797289", -- SeeMoreHearts «Detailed Elegant Snowflake Particle Emitter» (decal 1190797293), real alpha (visual-fix; old 575880543 had a baked checkerboard = visible square)
	BoltBeam = "rbxassetid://6192240017", -- BertoVFX «Random Lightning» (v1) — beam texture
	StarCrisp = "rbxassetid://127699514777871", -- vfx-v4: ShazTheAmazingest «star particle (fixed again)» crisp 4-point, real alpha (FxCosmetic.IMG.Sparkle) — colour reads with low LightEmission
	Snowman = "rbxassetid://11932370255", -- vfx-v4: KAN1TAHH «Snowman» drawing (decal 11932370308, 2022), real alpha → LightEmission 0
}
FxPro.TX = TX

local C = {
	White = rgb(255, 255, 255),
	Snow = rgb(232, 244, 255),
	SnowShade = rgb(170, 200, 235),
	Ice = rgb(120, 215, 255),
	IceDeep = rgb(40, 120, 255),
	GoldHot = rgb(255, 246, 190),
	Gold = rgb(255, 200, 60),
	Amber = rgb(255, 150, 30),
	Fire = rgb(255, 84, 24),
	FireDeep = rgb(150, 20, 10),
	Smoke = rgb(60, 52, 58),
	Cyan = rgb(100, 240, 255),
	Electric = rgb(60, 150, 255),
	Violet = rgb(170, 90, 255),
	Indigo = rgb(60, 40, 170),
	Magenta = rgb(255, 80, 220),
	Void = rgb(8, 4, 16),
	Ink = rgb(22, 16, 30),
}
FxPro.C = C

-- ── sequences ──────────────────────────────────────────────────────────────────────────────────────────────────────
local function ns(t)
	if type(t) == "number" then
		return NumberSequence.new(t)
	end
	local k = {}
	for _, p in t do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NumberSequence.new(k)
end
local function cs(t)
	if typeof(t) == "Color3" then
		return ColorSequence.new(t)
	end
	if typeof(t) == "ColorSequence" then
		return t
	end
	local k = {}
	for i, c in t do
		if type(c) == "table" then
			table.insert(k, ColorSequenceKeypoint.new(c[1], c[2]))
		else
			table.insert(k, ColorSequenceKeypoint.new((i - 1) / math.max(#t - 1, 1), c))
		end
	end
	if #k == 1 then
		table.insert(k, ColorSequenceKeypoint.new(1, k[1].Value))
	end
	return ColorSequence.new(k)
end
local function nr(r)
	if type(r) == "table" then
		return NumberRange.new(r[1], r[2])
	end
	return NumberRange.new(r or 0)
end
local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	if k == 1 then
		return seq
	end
	local kp = {}
	for _, p in seq.Keypoints do
		table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(kp)
end
-- common curves: pop = instant full size, slight grow; burst = fast expand then hold; fade tails
local POP_T = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }
local FADE_T = { { 0, 0 }, { 0.35, 0.1 }, { 1, 1 } }
local IN_OUT_T = { { 0, 1 }, { 0.12, 0 }, { 0.6, 0.2 }, { 1, 1 } }

-- ── runner (one loop; works in Edit for the showcase) ───────────────────────────────────────────────────────────────
local jobs = {}
local clock = 0
local running = false
local function runner()
	running = true
	local last = os.clock()
	while #jobs > 0 do
		task.wait()
		local now = os.clock()
		local dt = math.min(now - last, 0.1) * FxPro.TimeScale
		last = now
		clock += dt
		for i = #jobs, 1, -1 do
			local j = jobs[i]
			if not j then
				continue
			end
			local t = clock - j.t0
			if t >= 0 then
				if not j.started then
					j.started = true
					if j.start then
						local ok, err = pcall(j.start)
						if not ok then
							warn("[FxPro] start", err)
						end
					end
				end
				local u = if j.dur > 0 then math.clamp(t / j.dur, 0, 1) else 1
				if j.fn then
					local ok, err = pcall(j.fn, u, dt)
					if not ok then
						warn("[FxPro]", err)
						u = 1
					end
				end
				if u >= 1 then
					local k = table.find(jobs, j)
					if k then
						table.remove(jobs, k)
					end
					if j.stop then
						pcall(j.stop)
					end
				end
			end
		end
	end
	running = false
end
local function job(delay, dur, fn, start, stop)
	table.insert(jobs, { t0 = clock + delay, dur = dur, fn = fn, start = start, stop = stop })
	if not running then
		task.spawn(runner)
	end
end

-- ── holder ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local holderF = nil
local function holder(): Folder
	if holderF and holderF.Parent then
		return holderF
	end
	local f = workspace:FindFirstChild("_FxShapes")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_FxShapes"
		f.Archivable = false
		f.Parent = workspace
	end
	holderF = f
	return f
end

-- ── layer builders ──────────────────────────────────────────────────────────────────────────────────────────────────
-- emit layer o: tex, fb ("2x2"/"4x4"/"8x8"), n, life, size (number | {{t,v,env}}), tr, col, speed, spread, drag,
--   acc, rot, rs, le (LightEmission, default 1), br (Brightness), orient ("cam" | "flat" | "vel" | "camup"),
--   z (ZOffset), sq (Squash), lock (LockedToPart), at (Vector3 offset | "g" snow), delay, dir (NormalId)
local ORIENT = {
	cam = Enum.ParticleOrientation.FacingCamera,
	camup = Enum.ParticleOrientation.FacingCameraWorldUp,
	flat = Enum.ParticleOrientation.VelocityPerpendicular,
	vel = Enum.ParticleOrientation.VelocityParallel,
}
local function mkEmitter(o, parent)
	local p = Instance.new("ParticleEmitter")
	p.Enabled = false
	p.Rate = 0
	p.Texture = o.tex
	if o.fb then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout["Grid" .. o.fb]
		p.FlipbookMode = o.fbLoop and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		if o.fbLoop then
			p.FlipbookFramerate = nr(o.fps or 24)
		end
		p.FlipbookStartRandom = o.fbRandom or false
	end
	p.Lifetime = nr(o.life or 0.5)
	p.Size = ns(o.size or 4)
	p.Transparency = ns(o.tr or FADE_T)
	p.Color = cs(o.col or C.White)
	local orient = o.orient or "cam"
	if orient == "flat" then
		p.Speed = nr(o.speed or 0.01)
		p.SpreadAngle = Vector2.zero
		p.EmissionDirection = Enum.NormalId.Top
	else
		p.Speed = nr(o.speed or 0)
		local s = o.spread or 0
		p.SpreadAngle = if type(s) == "table" then Vector2.new(s[1], s[2]) else Vector2.new(s, s)
		p.EmissionDirection = o.dir or Enum.NormalId.Top
	end
	p.Orientation = ORIENT[orient] or ORIENT.cam
	p.Drag = o.drag or 0
	p.Acceleration = o.acc or Vector3.zero
	p.Rotation = nr(o.rot or { 0, 360 })
	p.RotSpeed = nr(o.rs or 0)
	p.LightEmission = o.le or 1
	p.LightInfluence = 0
	p.Brightness = o.br or 1
	p.ZOffset = o.z or 0
	if o.sq then
		p.Squash = ns(o.sq)
	end
	p.LockedToPart = o.lock or false
	p.VelocityInheritance = 0
	p.Parent = parent
	return p
end

local Defs = {}
FxPro.Defs = Defs

-- carriers: pool of 3 per Id; each = invisible anchored part + one Attachment per layer
local pools = {}
local function buildCarrier(idName, def)
	local part = Instance.new("Part")
	part.Name = "FxPro_" .. idName
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = V(0.2, 0.2, 0.2)
	part.Archivable = false
	part.CFrame = FAR
	local ent = { part = part, items = {} }
	for i, L in def.layers do
		local it = { L = L }
		if L.kind == "emit" then
			it.att = Instance.new("Attachment")
			it.att.Name = "L" .. i
			it.att.Parent = part
			it.em = mkEmitter(L, it.att)
			it.size0 = it.em.Size
			it.speed0 = it.em.Speed
		elseif L.kind == "beam" then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name = "B" .. i .. "a", "B" .. i .. "b"
			a0.Parent, a1.Parent = part, part
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Texture = L.tex or TX.BoltBeam
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureLength = 1
			b.TextureSpeed = L.texSpeed or 0
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Brightness = L.br or 2
			b.FaceCamera = true
			b.Segments = L.segments or 12
			b.Color = cs(L.col or C.White)
			b.Transparency = NumberSequence.new(1)
			b.Width0, b.Width1 = 0, 0
			b.ZOffset = L.z or 0
			b.Enabled = false
			b.Parent = part
			it.a0, it.a1, it.beam = a0, a1, b
		elseif L.kind == "light" then
			it.att = Instance.new("Attachment")
			it.att.Parent = part
			local pl = Instance.new("PointLight")
			pl.Color = L.col or C.White
			pl.Range = L.range or 24
			pl.Brightness = 0
			pl.Shadows = false
			pl.Parent = it.att
			it.light = pl
		end
		table.insert(ent.items, it)
	end
	part.Parent = holder()
	return ent
end
local function carrier(idName)
	local def = Defs[idName]
	local p = pools[idName]
	if p and not (p.list[1] and p.list[1].part.Parent) then
		p = nil
	end
	if not p then
		p = { list = {}, i = 0 }
		for _ = 1, 3 do
			table.insert(p.list, buildCarrier(idName, def))
		end
		pools[idName] = p
	end
	p.i = p.i % #p.list + 1
	return p.list[p.i]
end

local live = 0
function FxPro.Has(idName: string): boolean
	return Defs[idName] ~= nil
end

local function offset(L, e, k)
	local at = L.at
	if at == "g" then
		return V(0, e.g + 0.25, 0)
	end
	if typeof(at) == "Vector3" then
		return at * k
	end
	return Vector3.zero
end

local function punch(amt: number)
	local cc = Lighting:FindFirstChild("_FxProPunch")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "_FxProPunch"
		cc.Archivable = false
		cc.Parent = Lighting
	end
	job(0, 0.18, function(u)
		local w = (1 - u) ^ 2
		cc.Brightness = 0.22 * amt * w
		cc.Contrast = 0.18 * amt * w
		cc.Saturation = 0.15 * amt * w
	end, nil, function()
		cc.Brightness, cc.Contrast, cc.Saturation = 0, 0, 0
	end)
end

local function playBeam(it, e, k, delay)
	local L, b, a0, a1 = it.L, it.beam, it.a0, it.a1
	local from = (L.from or V(0, 40, 0)) * k
	local to = if L.toG then V(L.toG.X * k, e.g, L.toG.Z * k) elseif L.to == "g" then V(0, e.g, 0) else (L.to or Vector3.zero) * k
	local yaw = RNG:NextNumber(0, TAU)
	local rot = CFrame.Angles(0, yaw, 0)
	if L.noYaw then
		rot = CFrame.identity
	end
	local w = (L.width or 3) * k
	local flick = L.flicker or 0
	local acc = 0
	job(delay, L.dur or 0.3, function(u, dt)
		local f = if u < 0.08 then 1 else (1 - (u - 0.08) / 0.92) ^ 1.6
		b.Width0 = w * f * (L.w0mul or 1)
		b.Width1 = w * f * (L.w1mul or 0.6)
		b.Transparency = NumberSequence.new(math.clamp(1 - f * 1.2, 0, 1))
		acc += dt
		if flick > 0 and acc > 0.045 then
			acc = 0
			b.CurveSize0 = RNG:NextNumber(-flick, flick) * k
			b.CurveSize1 = RNG:NextNumber(-flick, flick) * k
			a0.Position = rot * from + V(RNG:NextNumber(-1, 1), 0, RNG:NextNumber(-1, 1)) * flick * 0.3 * k
		end
	end, function()
		a0.Position = rot * from
		a1.Position = if L.toG then rot * to else to
		b.Enabled = true
	end, function()
		b.Enabled = false
		b.Width0, b.Width1 = 0, 0
	end)
end

local function playLight(it, delay)
	local L, pl = it.L, it.light
	job(delay, L.dur or 0.35, function(u)
		pl.Brightness = (L.br or 6) * (1 - u) ^ 2
	end, nil, function()
		pl.Brightness = 0
	end)
end

function FxPro.Play(idName: string, e)
	local def = Defs[idName]
	if not def or live >= FxPro.MAX_LIVE then
		return false
	end
	local ent = carrier(idName)
	local tok = {}
	ent.owner = tok
	local k = e.k or 1
	ent.part.CFrame = CFrame.new(e:base())
	live += 1
	local life = def.life or 2.5
	job(life, 0, nil, nil, function()
		live -= 1
	end)
	-- carrier follows the rider (core layers are LockedToPart, smoke / debris stay in the world)
	job(0, life, function()
		if ent.owner == tok then
			ent.part.CFrame = CFrame.new(e:base())
		end
	end)
	local ts = math.clamp(FxPro.TimeScale, 0, 1)
	for _, it in ent.items do
		local L = it.L
		local delay = L.delay or 0
		if L.kind == "emit" then
			local em = it.em
			em.Size = scaleSeq(it.size0, k)
			local s0 = it.speed0
			em.Speed = NumberRange.new(s0.Min * k, s0.Max * k)
			em.TimeScale = ts
			local n = L.n or 1
			if e.far and n > 2 then
				n = math.ceil(n / 2)
			end
			local fire = function()
				if em.Parent then
					local off = offset(L, e, k)
					it.att.CFrame = CFrame.new(off) * (if L.spinYaw == false then CFrame.identity else CFrame.Angles(0, RNG:NextNumber(0, TAU), 0))
					em:Emit(n)
				end
			end
			if delay > 0 then
				job(delay, 0, nil, fire)
			else
				fire()
			end
		elseif L.kind == "beam" then
			playBeam(it, e, k, delay)
		elseif L.kind == "light" then
			it.att.Position = offset(L, e, k)
			playLight(it, delay)
		end
	end
	if def.punch and e.isLocal then
		job(def.punchDelay or 0, 0, nil, function()
			punch(def.punch)
		end)
	end
	return true
end

function FxPro.SetTimeScale(k: number)
	FxPro.TimeScale = k
	for _, p in pools do
		for _, ent in p.list do
			for _, it in ent.items do
				if it.em then
					it.em.TimeScale = math.clamp(k, 0, 1)
				end
			end
		end
	end
end

function FxPro.Prewarm()
	local ids = {}
	for name in Defs do
		carrier(name)
	end
	for _, t in TX do
		table.insert(ids, t)
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(ids)
		end)
	end)
end

-- ══ RECIPES ══════════════════════════════════════════════════════════════════════════════════════════════════════
-- Centre = rider root (Landing / Uber; snow at e.g ≈ −2.8) or torso (CrashFinisher). Chase camera 10–14 studs behind:
-- main shapes 14–30 studs, flash peaks in the first 1–3 frames (life 0.06–0.12 s), expansion 0.25–0.45 s, tails ≤ 1.8 s.
local function E(t)
	t.kind = "emit"
	return t
end
local function B(t)
	t.kind = "beam"
	return t
end
local function Lt(t)
	t.kind = "light"
	return t
end
local UP = V(0, 1, 0)

-- ── LANDING ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- LandPuff «Snow Bomb» (Common) — ref 01 JJS ground impact star + 05/06 JJS clump smoke burst, in snow white.
Defs.LandPuff = {
	life = 1.6,
	layers = {
		E({ le = 1, tex = TX.Glow, n = 1, life = 0.1, size = { { 0, 5.9 }, { 1, 8.5 } }, tr = { { 0, 0.1 }, { 1, 1 } }, col = C.White, lock = true, z = 2 }),
		E({ tex = TX.Splat, at = "g", orient = "flat", n = 1, life = 0.32, size = { { 0, 10 }, { 0.25, 16 }, { 1, 18 } }, tr = POP_T, col = C.Ice, le = 1, lock = true }),
		E({ tex = TX.RingThin, at = "g", orient = "flat", n = 1, life = 0.38, size = { { 0, 4 }, { 1, 30 } }, tr = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }, col = C.IceDeep, le = 1, lock = true, delay = 0.02 }),
		E({ tex = TX.Smoke, fb = "4x4", at = V(0, -1.6, 0), n = 9, life = { 0.55, 0.8 }, size = { { 0, 2.5 }, { 0.3, 5.5 }, { 1, 6.5 } }, tr = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, col = { C.White, C.Snow, C.SnowShade }, speed = { 26, 38 }, spread = { 80, 15 }, dir = Enum.NormalId.Top, drag = 6, acc = V(0, -6, 0), le = 0, br = 1.4, z = 0.5 }),
		E({ tex = TX.Smoke, fb = "4x4", at = V(0, -1.6, 0), n = 3, life = { 0.5, 0.7 }, size = { { 0, 3 }, { 0.3, 6 }, { 1, 7 } }, tr = { { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }, col = { C.White, C.SnowShade }, speed = { 10, 16 }, spread = 25, drag = 5, le = 0, br = 1.4 }),
		E({ tex = TX.Flake, at = V(0, -1.4, 0), n = 16, life = { 0.7, 1.1 }, size = { { 0, 0.7 }, { 1, 0.3 } }, tr = { { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }, col = C.White, speed = { 18, 32 }, spread = 70, drag = 2.5, acc = V(0, -45, 0), rs = { -300, 300 }, le = 1 }),
	},
}

-- LandStars «Star Slam» (Uncommon) — ref 09 TSB gold sparkle aura, 14 TSB gold anamorphic flash, 01 JJS ground star.
Defs.LandStars = {
	life = 1.8,
	layers = {
		E({ le = 1, tex = TX.Sparkle, n = 1, life = 0.12, size = { { 0, 9.4 }, { 1, 11.8 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.GoldHot, lock = true, z = 3 }),
		E({ le = 1, tex = TX.Line, n = 1, life = 0.16, size = { { 0, 18 }, { 1, 22 } }, rot = { 90, 90 }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Gold }, lock = true, z = 3, sq = { { 0, 0.6 }, { 1, 0.6 } } }),
		E({ tex = TX.Splat, at = "g", orient = "flat", n = 1, life = 0.35, size = { { 0, 10 }, { 0.25, 18 }, { 1, 20 } }, tr = POP_T, col = C.Amber, le = 1, lock = true }),
		E({ tex = TX.RingSpiky, at = "g", orient = "flat", n = 1, life = 0.42, size = { { 0, 5 }, { 1, 32 } }, tr = { { 0, 0 }, { 0.55, 0.25 }, { 1, 1 } }, col = { C.Gold, C.Amber }, le = 1, lock = true, delay = 0.02 }),
		E({ tex = TX.Rays, n = 1, life = 0.4, size = { { 0, 12 }, { 1, 22 } }, tr = { { 0, 0.2 }, { 1, 1 } }, col = C.Amber, le = 1, rs = { 60, 90 }, lock = true, delay = 0.03 }),
		E({ tex = TX.Sparkle, at = V(0, -1, 0), n = 7, life = { 0.8, 1.2 }, size = { { 0, 3.4 }, { 0.6, 2.6 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } }, col = C.GoldHot, speed = { 22, 34 }, spread = 55, drag = 2, acc = V(0, -48, 0), rs = { -240, 240 }, delay = 0.03 }),
		E({ le = 1, tex = TX.Sparkle, at = V(0, -1, 0), n = 18, life = { 0.6, 1.1 }, size = { { 0, 1.1 }, { 0.5, 0.8 }, { 1, 0 } }, tr = 0, col = { C.White, C.Gold }, speed = { 14, 34 }, spread = 75, drag = 3, acc = V(0, -30, 0), rs = { -200, 200 }, delay = 0.03 }),
		Lt({ col = C.Gold, br = 7, range = 26, dur = 0.4 }),
	},
}

-- LandShock «Thunder Slam» (Rare) — ref 24 Anime Vanguards ground rune ring, 17 Sol's RNG glyph flare, lightning beams.
Defs.LandShock = {
	life = 1.6,
	punch = 0.5,
	layers = {
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.1, size = { { 0, 7.2 }, { 1, 9.1 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Cyan }, lock = true, z = 3 }),
		E({ tex = TX.Crack, at = "g", orient = "flat", n = 1, life = 1.0, size = 15, tr = { { 0, 0 }, { 0.2, 0.1 }, { 1, 1 } }, col = C.Electric, le = 1, br = 2, lock = true }),
		E({ tex = TX.RingSpiky, at = "g", orient = "flat", n = 1, life = 0.4, size = { { 0, 6 }, { 1, 30 } }, tr = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }, col = { C.Cyan, C.Electric }, le = 1, lock = true }),
		E({ tex = TX.RingCrisp, at = V(0, -1, 0), orient = "flat", n = 1, life = 0.3, size = { { 0, 6 }, { 1, 34 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.Electric, le = 1, lock = true, delay = 0.03 }),
		E({ le = 1, tex = TX.Bolt2, fb = "2x2", at = V(0, -0.5, 0), n = 5, life = { 0.18, 0.3 }, size = { { 0, 9 }, { 1, 11 } }, tr = { { 0, 0 }, { 1, 0.8 } }, col = { C.White, C.Cyan }, speed = { 16, 24 }, spread = { 90, 20 }, drag = 10, br = 1.6 }),
		E({ le = 1, tex = TX.Streak, orient = "vel", at = V(0, -1.5, 0), n = 16, life = { 0.25, 0.4 }, size = { { 0, 2.2 }, { 1, 0 } }, tr = 0, col = { C.White, C.Cyan }, speed = { 45, 70 }, spread = { 85, 30 }, drag = 7, delay = 0.02 }),
		B({ from = V(9, 14, 1), toG = V(7, 0, 0), width = 2.2, dur = 0.26, flicker = 3, col = { C.White, C.Cyan, C.Electric }, segments = 10, delay = 0.01 }),
		B({ from = V(-5, 15, 8), toG = V(-4, 0, 6), width = 1.8, dur = 0.24, flicker = 3, col = { C.White, C.Cyan, C.Electric }, segments = 10, delay = 0.05 }),
		B({ from = V(-6, 13, -8), toG = V(-4, 0, -6), width = 1.8, dur = 0.26, flicker = 3, col = { C.White, C.Cyan, C.Violet }, segments = 10, delay = 0.09 }),
		Lt({ col = C.Cyan, br = 4, range = 24, dur = 0.3 }),
	},
}

-- LandMeteor «Meteor Crater» (Epic) — ref 11/12 TSB «Ignition Burst» fire flipbook, 25 Anime Vanguards fire ring.
Defs.LandMeteor = {
	life = 2.2,
	punch = 0.6,
	layers = {
		E({ le = 1, tex = TX.ImpactSpiky, n = 1, life = 0.1, size = { { 0, 7.8 }, { 1, 9.8 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.GoldHot }, lock = true, z = 3 }),
		E({ tex = TX.Crack, at = "g", orient = "flat", n = 1, life = 1.4, size = 14, tr = { { 0, 0 }, { 0.3, 0.05 }, { 1, 1 } }, col = { C.Amber, C.Fire, C.FireDeep }, le = 1, br = 2, lock = true }),
		E({ tex = TX.RingSpiky, at = "g", orient = "flat", n = 1, life = 0.45, size = { { 0, 6 }, { 1, 34 } }, tr = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }, col = { C.Amber, C.Fire }, le = 1, lock = true, delay = 0.02 }),
		E({ tex = TX.Fire1, fb = "4x4", at = V(0, -1.6, 0), n = 7, life = { 0.55, 0.75 }, size = { { 0, 6 }, { 0.3, 10 }, { 1, 11 } }, tr = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }, col = { { 0, C.GoldHot }, { 0.25, C.Amber }, { 0.6, C.Fire }, { 1, C.FireDeep } }, speed = { 14, 24 }, spread = { 70, 25 }, drag = 4, acc = V(0, 8, 0), le = 1, br = 2 }),
		E({ tex = TX.Fire3, fb = "4x4", at = V(0, -0.5, 0), n = 3, life = { 0.6, 0.8 }, size = { { 0, 9 }, { 1, 14 } }, tr = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }, col = { { 0, C.GoldHot }, { 0.3, C.Amber }, { 1, C.Fire } }, speed = { 6, 10 }, spread = 20, drag = 3, acc = V(0, 10, 0), le = 1, br = 2, delay = 0.03 }),
		E({ tex = TX.SmokeSoft, fb = "4x4", at = V(0, -1, 0), n = 6, life = { 1.1, 1.6 }, size = { { 0, 6 }, { 1, 13 } }, tr = { { 0, 1 }, { 0.15, 0.25 }, { 0.7, 0.45 }, { 1, 1 } }, col = { C.Smoke, rgb(40, 34, 38) }, speed = { 8, 16 }, spread = 60, drag = 2.5, acc = V(0, 5, 0), le = 0, rs = { -30, 30 }, delay = 0.12, z = -1 }),
		E({ tex = TX.Rocks, fb = "2x2", fbRandom = true, at = V(0, -1.6, 0), n = 8, life = { 0.8, 1.1 }, size = { { 0, 1.1 }, { 1, 0.8 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(120, 100, 100), speed = { 30, 45 }, spread = 55, drag = 1, acc = V(0, -70, 0), rs = { -400, 400 }, le = 0 }),
		E({ le = 1, tex = TX.Embers, at = V(0, -1, 0), n = 22, life = { 0.7, 1.3 }, size = { { 0, 0.5 }, { 1, 0 } }, tr = 0, col = { C.GoldHot, C.Amber }, speed = { 20, 45 }, spread = 65, drag = 3, acc = V(0, -14, 0), delay = 0.04 }),
		Lt({ col = C.Amber, br = 9, range = 30, dur = 0.6 }),
	},
}

-- ── UBER (rider in the air mid-trick) ───────────────────────────────────────────────────────────────────────────────
-- UberFrost «Frost Nova» (Uncommon) — ref 19 Sol's RNG core flare + rays, 02 JJS white burst sphere; implode → shatter.
Defs.UberFrost = {
	life = 1.8,
	layers = {
		E({ tex = TX.RingCrisp, n = 1, life = 0.14, size = { { 0, 18 }, { 1, 3 } }, tr = { { 0, 1 }, { 0.3, 0.2 }, { 1, 0 } }, col = C.IceDeep, le = 1, lock = true }),
		E({ le = 1, tex = TX.Glow, n = 1, life = 0.14, size = { { 0, 2 }, { 1, 7 } }, tr = { { 0, 0.6 }, { 1, 0 } }, col = C.Ice, lock = true }),
		E({ le = 1, tex = TX.Sparkle, n = 1, life = 0.14, size = { { 0, 11 }, { 1, 13.5 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Ice }, lock = true, z = 3, delay = 0.14 }),
		E({ tex = TX.ShatterFB, fb = "4x4", n = 1, life = 0.5, size = { { 0, 14 }, { 1, 22 } }, tr = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, col = { C.Ice, C.IceDeep }, le = 1, br = 1.5, lock = true, delay = 0.14 }),
		E({ tex = TX.RingThin, n = 1, life = 0.42, size = { { 0, 6 }, { 1, 32 } }, tr = { { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }, col = { C.Ice, C.IceDeep }, le = 1, lock = true, delay = 0.15 }),
		E({ tex = TX.Rays, n = 1, life = 0.45, size = { { 0, 12 }, { 1, 22 } }, tr = { { 0, 0.3 }, { 1, 1 } }, col = C.IceDeep, le = 1, rs = { 50, 80 }, lock = true, delay = 0.15 }),
		E({ tex = TX.IceShard, orient = "vel", n = 14, life = { 0.4, 0.6 }, size = { { 0, 2.6 }, { 1, 1 } }, tr = { { 0, 0 }, { 0.7, 0 }, { 1, 1 } }, col = { C.Ice, C.IceDeep }, speed = { 40, 60 }, spread = 180, drag = 5, br = 1.5, delay = 0.15 }),
		E({ tex = TX.Flake, n = 20, life = { 0.9, 1.4 }, size = { { 0, 1.4 }, { 1, 0.4 } }, tr = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, col = C.Frost or C.Ice, speed = { 16, 30 }, spread = 180, drag = 4, acc = V(0, -6, 0), rs = { -220, 220 }, le = 1, delay = 0.16 }),
		Lt({ col = C.Ice, br = 6, range = 26, dur = 0.45, delay = 0.14 }),
	},
}

-- UberSparks «Supernova» (Rare) — ref 22 Anime Vanguards white starburst, 10 TSB slash-line burst, 19 Sol's flare rays.
Defs.UberSparks = {
	life = 1.6,
	punch = 0.35,
	layers = {
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 9.8 }, { 1, 12.3 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.GoldHot }, lock = true, z = 3 }),
		E({ le = 1, tex = TX.Glow, n = 1, life = 0.3, size = { { 0, 12 }, { 1, 6 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.GoldHot, lock = true, z = 2 }),
		E({ le = 1, tex = TX.Rays, n = 2, life = 0.5, size = { { 0, 18 }, { 1, 32 } }, tr = { { 0, 0.1 }, { 1, 1 } }, col = { C.GoldHot, C.Gold }, rs = { -90, 90 }, lock = true, delay = 0.02 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.4, size = { { 0, 6 }, { 1, 38 } }, tr = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }, col = { C.White, C.Gold }, lock = true, delay = 0.02 }),
		E({ le = 1, tex = TX.Streak, orient = "vel", n = 26, life = { 0.25, 0.45 }, size = { { 0, 3.2 }, { 1, 0 } }, tr = 0, col = { C.White, C.Gold }, speed = { 60, 95 }, spread = 180, drag = 6, br = 1.5, delay = 0.02 }),
		E({ le = 1, tex = TX.Sparkle, n = 16, life = { 0.6, 1.1 }, size = { { 0, 1.6 }, { 0.5, 1 }, { 1, 0 } }, tr = 0, col = { C.White, C.Gold }, speed = { 12, 30 }, spread = 180, drag = 4, rs = { -180, 180 }, delay = 0.08 }),
		Lt({ col = C.GoldHot, br = 8, range = 28, dur = 0.4 }),
	},
}

-- UberFlames «Phoenix Spiral» (Epic) — ref 16 TSB white-gold flame aura, 11/12 TSB fire flipbook, fire crescent slashes.
Defs.UberFlames = {
	life = 2,
	layers = {
		E({ le = 1, tex = TX.ImpactSpiky, n = 1, life = 0.1, size = { { 0, 7.2 }, { 1, 9.1 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.GoldHot }, lock = true, z = 3 }),
		E({ tex = TX.FireSlash, fb = "4x4", n = 3, life = { 0.45, 0.55 }, size = { { 0, 14 }, { 1, 20 } }, tr = { { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }, col = { C.GoldHot, C.Amber, C.Fire }, rs = { 260, 360 }, lock = true, br = 1.4, delay = 0.02 }),
		E({ tex = TX.FireAnime, fb = "4x4", n = 10, life = { 0.5, 0.75 }, size = { { 0, 5 }, { 0.4, 8 }, { 1, 9 } }, tr = { { 0, 0 }, { 0.85, 0.1 }, { 1, 1 } }, col = { C.GoldHot, C.Amber, C.Fire }, speed = { 14, 24 }, spread = 180, drag = 5, acc = V(0, 14, 0), le = 1, br = 1.5, delay = 0.03 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.4, size = { { 0, 6 }, { 1, 32 } }, tr = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }, col = { C.GoldHot, C.Fire }, lock = true, delay = 0.03 }),
		E({ le = 1, tex = TX.Embers, n = 26, life = { 0.7, 1.3 }, size = { { 0, 0.6 }, { 1, 0 } }, tr = 0, col = { C.GoldHot, C.Amber }, speed = { 20, 45 }, spread = 180, drag = 3, acc = V(0, 12, 0), delay = 0.05 }),
		E({ tex = TX.SmokeSoft, fb = "4x4", n = 4, life = { 0.9, 1.3 }, size = { { 0, 5 }, { 1, 10 } }, tr = { { 0, 1 }, { 0.2, 0.4 }, { 1, 1 } }, col = C.Smoke, speed = { 6, 12 }, spread = 180, drag = 2, acc = V(0, 6, 0), le = 0, delay = 0.25, z = -1 }),
		Lt({ col = C.Amber, br = 8, range = 28, dur = 0.6 }),
	},
}

-- UberGalaxy «Black Hole» (Legendary) — ref 03 JJS black hole with golden halo, 07 JJS radial beams, 23 AV magenta blast.
Defs.UberGalaxy = {
	life = 2.2,
	punch = 0.45,
	punchDelay = 0.42,
	layers = {
		E({ le = 1, tex = TX.Twirl, n = 1, life = 0.45, size = { { 0, 22 }, { 1, 8 } }, tr = { { 0, 1 }, { 0.3, 0.1 }, { 1, 0.3 } }, col = { C.Magenta, C.Violet }, rs = { 420, 520 }, lock = true }),
		E({ le = 1, tex = TX.PortalSuck, n = 1, life = 0.45, size = { { 0, 20 }, { 1, 4 } }, tr = { { 0, 1 }, { 0.3, 0.2 }, { 1, 0.4 } }, col = C.Violet, rs = { -200, -150 }, lock = true }),
		E({ tex = TX.Glow, n = 1, life = 0.45, size = { { 0, 2 }, { 0.7, 7 }, { 1, 5 } }, tr = { { 0, 0.2 }, { 1, 0 } }, col = C.Void, le = 0, lock = true, z = 2 }),
		E({ le = 1, tex = TX.RingSoft, n = 1, life = 0.45, size = { { 0, 4 }, { 0.7, 9 }, { 1, 8 } }, tr = { { 0, 0.4 }, { 1, 0 } }, col = C.GoldHot, lock = true, z = 2.5 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 10.4 }, { 1, 13 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Magenta }, lock = true, z = 3, delay = 0.42 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.45, size = { { 0, 10 }, { 1, 38 } }, tr = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } }, col = { C.Magenta, C.Indigo }, lock = true, delay = 0.42 }),
		E({ le = 1, tex = TX.Rays, n = 1, life = 0.5, size = { { 0, 16 }, { 1, 28 } }, tr = { { 0, 0.35 }, { 1, 1 } }, col = C.Violet, br = 0.8, rs = { 70, 100 }, lock = true, delay = 0.43 }),
		E({ le = 1, tex = TX.Streak, orient = "vel", n = 20, life = { 0.3, 0.5 }, size = { { 0, 3 }, { 1, 0 } }, tr = 0, col = { C.White, C.Magenta }, speed = { 55, 85 }, spread = 180, drag = 6, delay = 0.42 }),
		E({ le = 1, tex = TX.Sparkle, n = 18, life = { 0.7, 1.3 }, size = { { 0, 1.4 }, { 1, 0 } }, tr = 0, col = { C.White, C.Violet }, speed = { 10, 28 }, spread = 180, drag = 4, rs = { -200, 200 }, delay = 0.45 }),
		Lt({ col = C.Violet, br = 5, range = 26, dur = 0.5, delay = 0.42 }),
	},
}

-- ── CRASH FINISHER (on the tumbling torso) ─────────────────────────────────────────────────────────────────────────
-- FinConfetti «Confetti Pop» (Uncommon) — ref 15 TSB multicolour sparkle burst + shock ring.
Defs.FinConfetti = {
	life = 2.2,
	punch = 0.3,
	layers = {
		E({ le = 1, tex = TX.Sparkle, n = 1, life = 0.1, size = { { 0, 9.4 }, { 1, 11.8 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.White, lock = true, z = 3 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.35, size = { { 0, 6 }, { 1, 28 } }, tr = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }, col = C.White, lock = true }),
		E({ tex = TX.Confetti8, fb = "8x8", n = 3, life = { 0.8, 1 }, size = { { 0, 10 }, { 1, 14 } }, tr = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } }, col = C.White, le = 0.2, lock = true }),
		-- visual-fix: 4 emitters of one colour each (a ColorSequence recolours ALL sparks over life → they were all green mid-flight)
		E({ tex = TX.Spark, n = 9, life = { 1, 1.6 }, size = { { 0, 1.4 }, { 1, 1 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(255, 80, 120), speed = { 25, 45 }, spread = 70, drag = 2.5, acc = V(0, -22, 0), rs = { -300, 300 }, sq = { { 0, 0.5 }, { 1, -0.5 } } }),
		E({ tex = TX.Spark, n = 9, life = { 1, 1.6 }, size = { { 0, 1.4 }, { 1, 1 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(255, 210, 60), speed = { 25, 45 }, spread = 70, drag = 2.5, acc = V(0, -22, 0), rs = { -300, 300 }, sq = { { 0, 0.5 }, { 1, -0.5 } } }),
		E({ tex = TX.Spark, n = 9, life = { 1, 1.6 }, size = { { 0, 1.4 }, { 1, 1 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(80, 230, 140), speed = { 25, 45 }, spread = 70, drag = 2.5, acc = V(0, -22, 0), rs = { -300, 300 }, sq = { { 0, 0.5 }, { 1, -0.5 } } }),
		E({ tex = TX.Spark, n = 9, life = { 1, 1.6 }, size = { { 0, 1.4 }, { 1, 1 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(110, 150, 255), speed = { 25, 45 }, spread = 70, drag = 2.5, acc = V(0, -22, 0), rs = { -300, 300 }, sq = { { 0, 0.5 }, { 1, -0.5 } } }),
		E({ le = 1, tex = TX.Sparkle, n = 14, life = { 0.6, 1 }, size = { { 0, 1.2 }, { 1, 0 } }, tr = 0, col = { rgb(255, 240, 160), rgb(255, 140, 220) }, speed = { 15, 30 }, spread = 180, drag = 4, delay = 0.05 }),
		Lt({ col = rgb(255, 220, 240), br = 6, range = 24, dur = 0.3 }),
	},
}

-- FinSkull «Death Mark» (Rare) — ref 05/06 JJS ink-smoke burst with black ellipse shards, 01 JJS impact star.
Defs.FinSkull = {
	life = 2.2,
	punch = 0.4,
	layers = {
		E({ le = 1, tex = TX.ImpactSpiky, n = 1, life = 0.08, size = { { 0, 7.2 }, { 1, 8.5 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.White, lock = true, z = 3 }),
		E({ tex = TX.Smoke, fb = "4x4", n = 10, life = { 0.6, 0.9 }, size = { { 0, 4 }, { 0.3, 8 }, { 1, 9 } }, tr = { { 0, 0 }, { 0.75, 0.05 }, { 1, 1 } }, col = { C.Ink, rgb(40, 20, 60) }, speed = { 20, 34 }, spread = 180, drag = 6, le = 0, br = 1, z = 1 }),
		E({ tex = TX.SpecsDark, n = 18, life = { 0.5, 0.8 }, size = { { 0, 1.6 }, { 1, 0.8 } }, tr = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } }, col = C.Ink, speed = { 40, 60 }, spread = 180, drag = 5, acc = V(0, -20, 0), le = 0, sq = { { 0, 0.6 }, { 1, 0.6 } }, rs = { -200, 200 } }),
		E({ le = 1, tex = TX.RingThin, n = 1, life = 0.35, size = { { 0, 6 }, { 1, 30 } }, tr = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }, col = C.Violet, lock = true, delay = 0.03 }),
		E({ tex = TX.Skull, n = 1, life = 1.3, size = { { 0, 0 }, { 0.12, 8 }, { 0.2, 6.5 }, { 1, 7 } }, tr = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, col = { rgb(235, 220, 255), rgb(190, 140, 255) }, rot = { -8, 8 }, speed = { 5, 6 }, spread = 0, le = 0.6, br = 1.3, z = 4, delay = 0.08 }),
		E({ le = 1, tex = TX.Glow, n = 1, life = 1.0, size = { { 0, 0 }, { 0.15, 10 }, { 1, 8 } }, tr = { { 0, 0.4 }, { 1, 1 } }, col = C.Violet, speed = { 5, 6 }, spread = 0, z = 3, delay = 0.08 }),
		Lt({ col = C.Violet, br = 6, range = 24, dur = 0.5 }),
	},
}

-- FinExplosion «Big Boom» (Epic) — ref 13 TSB white explosion, 12 TSB fire flipbook, 25 AV fire blast, dark smoke tail.
Defs.FinExplosion = {
	life = 2.6,
	punch = 0.8,
	layers = {
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 11.7 }, { 1, 14.3 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.GoldHot }, lock = true, z = 4 }),
		E({ le = 1, tex = TX.Glow, n = 1, life = 0.25, size = { { 0, 20 }, { 1, 10 } }, tr = { { 0, 0 }, { 1, 1 } }, col = C.GoldHot, lock = true, z = 3 }),
		-- visual-fix: TX.Explo layer removed — low-res 4x4 (pixelated) and its frame cells show as light rectangles when additive
		E({ tex = TX.Fire2, fb = "4x4", n = 11, life = { 0.55, 0.8 }, size = { { 0, 7 }, { 0.4, 14 }, { 1, 15 } }, tr = { { 0, 0 }, { 0.85, 0.1 }, { 1, 1 } }, col = { C.GoldHot, C.Amber, C.Fire }, speed = { 18, 30 }, spread = 180, drag = 5, acc = V(0, 10, 0), le = 1, br = 1.5, delay = 0.02 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.45, size = { { 0, 8 }, { 1, 44 } }, tr = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }, col = { C.White, C.Amber }, lock = true, delay = 0.03 }),
		E({ tex = TX.SmokeSoft, fb = "4x4", n = 8, life = { 1.3, 1.9 }, size = { { 0, 8 }, { 1, 16 } }, tr = { { 0, 1 }, { 0.12, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }, col = { rgb(70, 60, 60), rgb(35, 30, 32) }, speed = { 10, 18 }, spread = 180, drag = 3, acc = V(0, 6, 0), le = 0, rs = { -25, 25 }, delay = 0.15, z = -1 }),
		E({ tex = TX.Rocks, fb = "2x2", fbRandom = true, n = 10, life = { 0.9, 1.3 }, size = { { 0, 1.3 }, { 1, 0.9 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = rgb(110, 90, 90), speed = { 35, 55 }, spread = 180, drag = 1, acc = V(0, -70, 0), rs = { -400, 400 }, le = 0, delay = 0.02 }),
		E({ le = 1, tex = TX.Embers, n = 30, life = { 0.8, 1.5 }, size = { { 0, 0.6 }, { 1, 0 } }, tr = 0, col = { C.GoldHot, C.Amber }, speed = { 30, 60 }, spread = 180, drag = 3, acc = V(0, -16, 0), delay = 0.04 }),
		Lt({ col = C.Amber, br = 11, range = 34, dur = 0.7 }),
	},
}

-- FinLightning «Thunderstrike» (Legendary) — three bolts from the sky into the body: Beam bolts with white→cyan→violet
-- gradient + flicker, impact flashes, lightning flipbooks, electric shock ring, sparks, glowing crack on the snow.
local BOLT_COL = { C.White, C.Cyan, C.Electric }
Defs.FinLightning = {
	life = 2.2,
	punch = 0.9,
	layers = {
		B({ from = V(3, 70, 2), to = Vector3.zero, width = 5, dur = 0.24, flicker = 6, col = BOLT_COL, segments = 16, br = 3 }),
		B({ from = V(-6, 70, -3), to = Vector3.zero, width = 4, dur = 0.22, flicker = 6, col = BOLT_COL, segments = 16, br = 3, delay = 0.28 }),
		B({ from = V(2, 70, -7), to = Vector3.zero, width = 6, dur = 0.3, flicker = 7, col = { C.White, C.Cyan, C.Violet }, segments = 16, br = 3, delay = 0.55 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.1, size = { { 0, 7.8 }, { 1, 9.8 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Cyan }, lock = true, z = 4 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.1, size = { { 0, 7.2 }, { 1, 9.1 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Cyan }, lock = true, z = 4, delay = 0.28 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.14, size = { { 0, 10.4 }, { 1, 13 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Violet }, lock = true, z = 4, delay = 0.55 }),
		E({ le = 1, tex = TX.Bolt4, fb = "4x4", n = 4, life = { 0.25, 0.35 }, size = { { 0, 10 }, { 1, 12 } }, tr = { { 0, 0 }, { 1, 0.7 } }, col = { C.White, C.Cyan }, speed = { 8, 14 }, spread = 180, drag = 8, br = 1.5, delay = 0.02 }),
		E({ le = 1, tex = TX.Bolt2, fb = "2x2", n = 5, life = { 0.2, 0.3 }, size = { { 0, 9 }, { 1, 11 } }, tr = { { 0, 0 }, { 1, 0.7 } }, col = { C.White, C.Violet }, speed = { 10, 16 }, spread = 180, drag = 8, br = 1.5, delay = 0.56 }),
		E({ tex = TX.RingSpiky, n = 1, life = 0.45, size = { { 0, 8 }, { 1, 36 } }, tr = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }, col = { C.Cyan, C.Electric }, le = 1, lock = true, delay = 0.55 }),
		E({ tex = TX.Crack, at = "g", orient = "flat", n = 1, life = 1.4, size = 14, tr = { { 0, 0 }, { 0.3, 0.05 }, { 1, 1 } }, col = C.Electric, le = 1, br = 2, lock = false, delay = 0.02 }),
		E({ le = 1, tex = TX.Streak, orient = "vel", n = 24, life = { 0.25, 0.45 }, size = { { 0, 2.6 }, { 1, 0 } }, tr = 0, col = { C.White, C.Cyan }, speed = { 50, 85 }, spread = 180, drag = 7, delay = 0.55 }),
		E({ le = 1, tex = TX.Specs, n = 14, life = { 0.6, 1.1 }, size = { { 0, 0.8 }, { 1, 0 } }, tr = 0, col = C.Cyan, speed = { 15, 35 }, spread = 180, drag = 3, acc = V(0, -20, 0), delay = 0.04 }),
		Lt({ col = C.Cyan, br = 10, range = 34, dur = 0.25 }),
		Lt({ col = C.Cyan, br = 9, range = 34, dur = 0.25, delay = 0.28 }),
		Lt({ col = C.Violet, br = 12, range = 36, dur = 0.5, delay = 0.55 }),
	},
}

-- ── vfx-v4 11.11: Weekly finishers ───────────────────────────────────────────────────────────────────────────────────
-- FinStarburst «Starburst» (Epic) — kawaii star explosion: pink inhale (0.1 s) → white star flash + anamorphic flare →
-- spinning rays, spiky shock ring + echo ring → 24 four-point stars in 4 candy colours (one colour per emitter) with
-- gravity, streaks, lingering twinkles → small after-pop at 0.45 s (rhythm). Refs as v3 (TSB 09/14/15 star bursts).
local PINK = rgb(255, 105, 200)
local function starLayer(col)
	return E({ le = 0.2, br = 1.2, tex = TX.StarCrisp, n = 6, life = { 0.8, 1.2 }, size = { { 0, 3.4 }, { 0.6, 2.6 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } }, col = col, speed = { 34, 54 }, spread = 180, drag = 3, acc = V(0, -18, 0), rs = { -260, 260 }, delay = 0.11 })
end
Defs.FinStarburst = {
	life = 2.4,
	punch = 0.6,
	punchDelay = 0.1,
	layers = {
		E({ le = 1, tex = TX.Glow, n = 1, life = 0.11, size = { { 0, 14 }, { 1, 3 } }, tr = { { 0, 1 }, { 0.4, 0.3 }, { 1, 0.1 } }, col = PINK, lock = true, z = 2 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 8 }, { 1, 10 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, PINK }, lock = true, z = 4, delay = 0.1 }),
		E({ le = 1, br = 0.8, tex = TX.Rays, n = 1, life = 0.5, size = { { 0, 14 }, { 1, 28 } }, tr = { { 0, 0.35 }, { 1, 1 } }, col = { PINK, C.Magenta }, rs = { 70, 100 }, lock = true, delay = 0.1 }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.4, size = { { 0, 6 }, { 1, 32 } }, tr = { { 0, 0.1 }, { 0.55, 0.35 }, { 1, 1 } }, col = { PINK, C.Magenta }, lock = true, delay = 0.11 }),
		E({ le = 1, tex = TX.RingThin, n = 1, life = 0.4, size = { { 0, 4 }, { 1, 22 } }, tr = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }, col = C.Gold, lock = true, delay = 0.24 }),
		starLayer(PINK),
		starLayer(rgb(255, 210, 70)),
		starLayer(rgb(110, 230, 255)),
		starLayer(rgb(185, 125, 255)),
		E({ le = 1, tex = TX.Streak, orient = "vel", n = 18, life = { 0.25, 0.4 }, size = { { 0, 2.8 }, { 1, 0 } }, tr = 0, col = { C.White, PINK }, speed = { 60, 90 }, spread = 180, drag = 6, delay = 0.12 }),
		E({ le = 1, tex = TX.Sparkle, n = 20, life = { 0.8, 1.4 }, size = { { 0, 1.3 }, { 0.5, 0.9 }, { 1, 0 } }, tr = 0, col = { C.White, C.GoldHot }, speed = { 8, 24 }, spread = 180, drag = 4, rs = { -200, 200 }, delay = 0.2 }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 6 }, { 1, 8 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Gold }, lock = true, z = 4, delay = 0.45 }),
		E({ le = 1, tex = TX.Sparkle, n = 10, life = { 0.5, 0.8 }, size = { { 0, 1.6 }, { 1, 0 } }, tr = 0, col = { C.White, PINK }, speed = { 16, 28 }, spread = 180, drag = 5, rs = { -200, 200 }, delay = 0.45 }),
		Lt({ col = PINK, br = 9, range = 30, dur = 0.5, delay = 0.1 }),
	},
}

-- FinSnowman «Snowman Pop» (Legendary) — the crashed rider turns into a snowman and pops: ice ring inhales (0.12 s) →
-- white flash + snow-clump burst, a cartoon snowman (alpha sprite, upright, overshoot pop-in) holds on the body ~1.1 s
-- with drifting flakes → POP at 1.25 s: flash, ice shock burst, snow clumps fly apart in arcs, flakes, ice glints,
-- snow ring on the ground. Snow = alpha textures with LightEmission 0 (reads on bright snow, no glow); ice = additive.
local SNOW_POP = 1.25
Defs.FinSnowman = {
	life = 3,
	punch = 0.8,
	punchDelay = SNOW_POP,
	layers = {
		E({ tex = TX.RingCrisp, n = 1, life = 0.13, size = { { 0, 20 }, { 1, 3 } }, tr = { { 0, 1 }, { 0.3, 0.2 }, { 1, 0 } }, col = C.Ice, le = 1, lock = true }),
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.12, size = { { 0, 9 }, { 1, 11 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Ice }, lock = true, z = 5, delay = 0.12 }),
		E({ tex = TX.Smoke, fb = "4x4", n = 10, life = { 0.5, 0.75 }, size = { { 0, 3 }, { 0.3, 6 }, { 1, 7 } }, tr = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, col = { C.White, C.Snow, C.SnowShade }, speed = { 24, 36 }, spread = 180, drag = 6, le = 0, br = 1.4, z = 1, delay = 0.12 }),
		E({ tex = TX.Snowman, orient = "camup", at = V(0, 2.6, 0), n = 1, life = SNOW_POP - 0.12, size = { { 0, 0 }, { 0.07, 10.5 }, { 0.13, 8.4 }, { 0.19, 9.4 }, { 0.25, 9 }, { 0.9, 9.2 }, { 1, 10 } }, tr = { { 0, 0 }, { 0.97, 0 }, { 1, 1 } }, col = C.White, rot = { -3, 3 }, le = 0, br = 1, lock = true, z = 4, delay = 0.12 }),
		E({ le = 1, tex = TX.Sparkle, n = 8, life = { 0.4, 0.7 }, size = { { 0, 1.4 }, { 1, 0 } }, tr = 0, col = { C.White, C.Ice }, speed = { 10, 18 }, spread = 180, drag = 4, rs = { -200, 200 }, delay = 0.16 }),
		E({ tex = TX.Flake, n = 10, life = { 0.9, 1.1 }, size = { { 0, 0.9 }, { 1, 0.5 } }, tr = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }, col = C.White, speed = { 3, 6 }, spread = 180, drag = 1, acc = V(0, -3, 0), rs = { -120, 120 }, le = 1, delay = 0.25 }),
		-- POP
		E({ le = 1, tex = TX.Impact, n = 1, life = 0.13, size = { { 0, 12 }, { 1, 15 } }, tr = { { 0, 0 }, { 1, 1 } }, col = { C.White, C.Ice }, lock = true, z = 5, delay = SNOW_POP }),
		E({ le = 1, tex = TX.RingSpiky, n = 1, life = 0.45, size = { { 0, 8 }, { 1, 40 } }, tr = { { 0, 0 }, { 0.55, 0.25 }, { 1, 1 } }, col = { C.White, C.Ice }, lock = true, delay = SNOW_POP }), -- not ShockBurst: its rays touch the image border → straight cut edge
		E({ tex = TX.Smoke, fb = "4x4", n = 12, life = { 0.6, 0.9 }, size = { { 0, 3.5 }, { 0.3, 7 }, { 1, 8 } }, tr = { { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }, col = { C.White, C.Snow, C.SnowShade }, speed = { 28, 42 }, spread = 180, drag = 6, le = 0, br = 1.4, z = 1, delay = SNOW_POP }),
		E({ tex = TX.Smoke, fb = "4x4", n = 9, life = { 0.8, 1.1 }, size = { { 0, 1.8 }, { 1, 1.2 } }, tr = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } }, col = { C.White, C.SnowShade }, speed = { 40, 60 }, spread = 70, drag = 1, acc = V(0, -70, 0), rs = { -300, 300 }, le = 0, br = 1.4, delay = SNOW_POP }),
		E({ tex = TX.Flake, n = 22, life = { 0.8, 1.3 }, size = { { 0, 1.3 }, { 1, 0.4 } }, tr = { { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }, col = C.White, speed = { 20, 38 }, spread = 180, drag = 3, acc = V(0, -14, 0), rs = { -260, 260 }, le = 1, delay = SNOW_POP }),
		E({ le = 1, tex = TX.Sparkle, n = 16, life = { 0.6, 1.1 }, size = { { 0, 1.5 }, { 0.5, 1 }, { 1, 0 } }, tr = 0, col = { C.White, C.Ice }, speed = { 14, 32 }, spread = 180, drag = 4, rs = { -200, 200 }, delay = SNOW_POP + 0.03 }),
		E({ le = 1, tex = TX.RingSoft, at = "g", orient = "flat", n = 1, life = 0.45, size = { { 0, 6 }, { 1, 34 } }, tr = { { 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 } }, col = { C.White, C.Ice }, lock = false, delay = SNOW_POP + 0.02 }),
		Lt({ col = C.Ice, br = 6, range = 26, dur = 0.35, delay = 0.12 }),
		Lt({ col = C.Ice, br = 10, range = 32, dur = 0.5, delay = SNOW_POP }),
	},
}

return FxPro
