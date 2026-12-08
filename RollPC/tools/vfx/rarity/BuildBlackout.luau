--!nocheck
-- _BuildBlackout — three alternative Blackout (rank 25) effects for the owner to pick from. VFX artist, 26.11.2026.
-- Builds ServerStorage.RobotRarityVFX/Blackout_VarA, _VarB, _VarC (attr VariantOf = "Blackout", Rank 25, Key blackout_a/b/c).
-- The live "Blackout" folder is NOT touched. To adopt a variant later: delete Blackout, rename the chosen one to "Blackout",
-- remove its VariantOf attribute and set Key = "blackout".
-- Run: require(game.ServerStorage.RobotRarityVFX._BuildBlackout).build()
-- Numbers are authored for a part side with a 4-stud diagonal (RarityVfx.REF), like the rest of the ladder.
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
	-- new for Blackout (vfx_textures/bo_*.png, generator tools/vfx/rarity/blackout_textures_gen.py)
	corona = id(81753617387750), disk = id(84011102896833), flare = id(108430363286236), rays = id(136125265854265),
	shockring = id(101233135945269), voidcrack = id(94877965704446),
	-- existing own textures
	glow = id(1075864321), smoke = id(14006773822), wisp = id(79070312260217), dust = id(74232493728813),
	star = id(123734606274734), streak = id(110862497281599), bolt = id(102059085058014), pixel = id(135653104162194),
	shard = id(107832392220956), ring = id(74905868937775),
}
local TX = M.TX
local ATLAS = { voidcrack = 1, wisp = 1, dust = 1, bolt = 1, pixel = 1, shard = 1 }

local function P(name, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = TX[o.tex] or o.tex
	e.Rate = o.rate or 0
	e.Lifetime = NumberRange.new(o.life[1], o.life[2])
	e.Size = typeof(o.size) == "number" and NumberSequence.new(o.size) or o.size
	e.Transparency = o.tr or NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } })
	e.Color = CS(o.col or WHITE)
	e.Speed = NumberRange.new(o.speed and o.speed[1] or 0, o.speed and o.speed[2] or 0)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration = o.acc or Vector3.zero
	e.Drag = o.drag or 0
	e.Rotation = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 0)
	e.RotSpeed = NumberRange.new(o.rs and o.rs[1] or 0, o.rs and o.rs[2] or 0)
	e.LightEmission = o.le or 1
	e.LightInfluence = 0
	e.Brightness = o.br or 1.5
	e.ZOffset = o.z or 0.3
	e.LockedToPart = o.locked == true
	e.VelocityInheritance = 0
	e.Shape = o.shape or Enum.ParticleEmitterShape.Box
	e.ShapeStyle = o.style == "Surface" and Enum.ParticleEmitterShapeStyle.Surface or Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = o.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = o.dir or Enum.NormalId.Top
	if o.orient then e.Orientation = o.orient end
	if ATLAS[o.tex] then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(0)
		e.FlipbookStartRandom = true
	end
	if o.squash then e.Squash = o.squash end
	if o.burst then e:SetAttribute("Burst", o.burst); e:SetAttribute("BurstAt", o.at or 0); e.Rate = 0 end
	if o.powered ~= nil then e:SetAttribute("Powered", o.powered) end
	return e
end
local function tw(sz) return NS({ { 0, 0 }, { 0.35, sz }, { 1, 0 } }) end
local INOUT = function(a) return NS({ { 0, 1 }, { 0.2, a }, { 0.8, a }, { 1, 1 } }) end
local SPHERE = Enum.ParticleEmitterShape.Sphere
local VPAR = Enum.ParticleOrientation.VelocityParallel
local VPERP = Enum.ParticleOrientation.VelocityPerpendicular

local function folder(name, children, attrs)
	local f = Instance.new("Folder"); f.Name = name
	for k, v in attrs or {} do f:SetAttribute(k, v) end
	for _, c in children do c.Parent = f end
	return f
end

-- ============ A — ECLIPSE CROWN ============
-- The part stands in front of a black sun: an ink-black disk with a violet limb, a white-hot corona and long
-- magenta-violet streamer rays that slowly turn. Streaks of light are sucked in from all around and vanish into
-- the part, a "diamond ring" flare flashes on the cycle, white pinprick stars twinkle on the shell, two comets orbit,
-- the part's own neon breathes towards white. One black sun per robot (behind the rarest/biggest Blackout part).
local VIO, MAG, ICE = rgb(150, 90, 255), rgb(255, 70, 210), rgb(225, 215, 255)
function M.varA()
	local SUN = { -- point at the centre of the whole part, Linear (scales with the part), one per robot
		P("Halo", { tex = "glow", rate = 0.8, life = { 2.6, 3.0 }, size = NS(6.5), tr = INOUT(0.68), col = VIO, le = 0.3, br = 1.3, z = -2.6, locked = true }),
		P("Rays", { tex = "rays", rate = 0.7, life = { 3.0, 3.4 }, size = NS({ { 0, 6.4 }, { 1, 7.0 } }), tr = INOUT(0.05), col = CS({ { 0, MAG }, { 1, VIO } }),
			rot = { 0, 360 }, rs = { -7, 7 }, le = 0.3, br = 3.5, z = -2.5, locked = true }),
		P("BlackSun", { tex = "disk", rate = 0.8, life = { 2.6, 2.6 }, size = NS(3.3), tr = INOUT(0), col = rgb(200, 170, 255), le = 0, br = 1.6, z = -2.3, locked = true }),
		P("CoronaV", { tex = "corona", rate = 0.8, life = { 2.6, 3.0 }, size = NS({ { 0, 5.0 }, { 1, 5.3 } }), tr = INOUT(0.1), col = VIO,
			rot = { 0, 360 }, rs = { -10, 10 }, le = 0.35, br = 3.5, z = -2.2, locked = true }),
		P("CoronaW", { tex = "corona", rate = 0.8, life = { 2.6, 3.0 }, size = NS({ { 0, 3.9 }, { 1, 4.0 } }), tr = INOUT(0), col = WHITE,
			rot = { 0, 360 }, rs = { -6, 6 }, le = 0.6, br = 3, z = -2.1, locked = true }),
		P("DiamondRing", { tex = "flare", burst = 1, at = 0.05, life = { 0.7, 0.7 }, size = NS({ { 0, 1 }, { 0.15, 6.5 }, { 1, 2 } }),
			tr = NS({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), col = CS({ { 0, WHITE }, { 1, ICE } }), le = 0.7, br = 4, z = -2.0, locked = true }),
	}
	local INFLOW = { -- sphere shell around the side, light pulled inward
		P("Inflow", { tex = "streak", rate = 16, life = { 0.42, 0.5 }, size = NS({ { 0, 0.9 }, { 1, 0.25 } }), tr = NS({ { 0, 1 }, { 0.25, 0 }, { 0.85, 0 }, { 1, 1 } }),
			col = CS({ { 0, ICE }, { 1, VIO } }), speed = { 4.6, 5.4 }, shape = SPHERE, style = "Surface", inward = true, orient = VPAR, le = 0.6, br = 3, z = 0.4,
			squash = NS(-0.6) }),
		P("InDust", { tex = "dust", rate = 8, life = { 0.7, 0.9 }, size = NS({ { 0, 0.4 }, { 1, 0.1 } }), tr = NS({ { 0, 1 }, { 0.3, 0.1 }, { 1, 0.5 } }),
			col = CS({ { 0, WHITE }, { 1, MAG } }), speed = { 2.6, 3.2 }, shape = SPHERE, style = "Surface", inward = true, rs = { -60, 60 }, le = 0.7, br = 2.5, z = 0.3 }),
	}
	local MESH = {
		P("Pin", { tex = "star", rate = 9, life = { 0.3, 0.45 }, size = tw(0.55), col = CS({ { 0, WHITE }, { 1, ICE } }), rot = { 0, 45 }, le = 0.9, br = 3, z = 0.7, style = "Surface" }),
		P("Plasma", { tex = "wisp", rate = 3, life = { 0.9, 1.2 }, size = NS({ { 0, 0.7 }, { 1, 1.1 } }), tr = INOUT(0.35), col = CS({ { 0, MAG }, { 1, VIO } }),
			speed = { 0.2, 0.4 }, acc = V3(0, 0.5, 0), rot = { 0, 360 }, rs = { -40, 40 }, le = 0.5, br = 2.5, z = 0.2, style = "Surface" }),
	}
	local DETAIL = {
		P("Flare", { tex = "flare", rate = 1.6, life = { 0.35, 0.5 }, size = tw(1.6), col = CS({ { 0, WHITE }, { 1, ICE } }), le = 0.8, br = 3, z = 0.8 }),
	}
	local orbit = folder("Orbit", {}, { Spin = 150, Tilt = -22, Radius = 1.05 })
	for i, p in { V3(1, 0, 0), V3(-1, 0, 0) } do
		local a = Instance.new("Attachment"); a.Name = "O" .. i; a.Position = p
		P("Comet", { tex = "glow", rate = 60, life = { 0.45, 0.55 }, size = NS({ { 0, 0.42 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 0.3, ICE }, { 1, MAG } }),
			tr = NS({ { 0, 0 }, { 1, 0.5 } }), le = 0.8, br = 3, z = 0.5 }).Parent = a
		a.Parent = orbit
	end
	local L = Instance.new("PointLight"); L.Name = "Light"; L.Color = rgb(170, 120, 255); L.Brightness = 1.6; L.Range = 10; L.Shadows = false
	return folder("Blackout_VarA", {
		folder("ShellSun", SUN, { VolScale = 0, Once = "robot", Gate = "aura", Linear = true }),
		folder("ShellInflow", INFLOW, { VolScale = 2.3 }),
		folder("Mesh", MESH), folder("Detail", DETAIL), orbit, L,
	}, { Cycle = 2.8, Neon = "pulse", NeonColor = rgb(240, 235, 255), Effect = "Eclipse Crown" })
end

-- ============ B — VOID RIFT ============
-- The shell splits: jagged fissures with white-hot cyan rims open on the surface, and inside them is a violet
-- nebula full of stars. Black-glass shards pop off the surface, hover with a cyan glow and SNAP back into place
-- with a spark burst and a ring flash; star specks and dark void motes leak out of the cracks. Neon is pulled
-- towards cyan while the rift is open.
local CYAN, DEEP = rgb(90, 225, 255), rgb(120, 60, 255)
function M.varB()
	local MESH = {
		P("Rift", { tex = "voidcrack", rate = 5, life = { 1.6, 2.2 }, size = NS({ { 0, 0.3 }, { 0.08, 1.25 }, { 0.85, 1.2 }, { 1, 0.9 } }),
			tr = NS({ { 0, 1 }, { 0.08, 0 }, { 0.8, 0 }, { 1, 1 } }), col = rgb(190, 235, 255), rot = { 0, 360 }, le = 0, br = 2.6, z = 1.1, locked = true }),
		P("Leak", { tex = "star", rate = 12, life = { 0.8, 1.2 }, size = NS({ { 0, 0.4 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 0.4, CYAN }, { 1, DEEP } }),
			speed = { 0.4, 0.9 }, drag = 1.5, rot = { 0, 45 }, le = 0.8, br = 3, z = 0.7, style = "Surface" }),
		P("Void", { tex = "wisp", rate = 2.5, life = { 1.2, 1.6 }, size = NS({ { 0, 0.6 }, { 1, 1.3 } }), tr = INOUT(0.35), col = rgb(10, 6, 24),
			speed = { 0.2, 0.4 }, acc = V3(0, 0.35, 0), rot = { 0, 360 }, rs = { -30, 30 }, le = 0, br = 1, z = 0.1, style = "Surface" }),
		-- snap-back impact (cycle 0.62 = shards land)
		P("Snap", { tex = "streak", burst = 10, at = 0.62, life = { 0.25, 0.4 }, size = NS({ { 0, 0.7 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 1, CYAN } }),
			speed = { 5, 8 }, drag = 6, orient = VPAR, le = 0.8, br = 3.5, z = 0.6, style = "Surface" }),
	}
	local AURA = {
		P("Nebula", { tex = "smoke", rate = 2, life = { 1.4, 1.8 }, size = NS({ { 0, 1.4 }, { 1, 2.2 } }), tr = INOUT(0.55), col = CS({ { 0, DEEP }, { 1, rgb(40, 120, 255) } }),
			speed = { 0.1, 0.3 }, rot = { 0, 360 }, rs = { -20, 20 }, le = 0.35, br = 2.5, z = -0.3, style = "Surface" }),
	}
	local RING = {
		P("RiftRing", { tex = "shockring", burst = 1, at = 0.62, life = { 0.4, 0.4 }, size = NS({ { 0, 1.2 }, { 1, 5.5 } }), tr = NS({ { 0, 0 }, { 1, 1 } }),
			col = CS({ { 0, WHITE }, { 1, CYAN } }), le = 0.6, br = 3.5, z = 1.0, locked = true }),
		P("RiftFlash", { tex = "glow", burst = 1, at = 0.62, life = { 0.25, 0.25 }, size = NS({ { 0, 3.5 }, { 1, 5 } }), tr = NS({ { 0, 0.3 }, { 1, 1 } }),
			col = CYAN, le = 0.7, br = 2, z = -0.5, locked = true }),
		P("OpenFlash", { tex = "flare", burst = 1, at = 0.0, life = { 0.45, 0.45 }, size = NS({ { 0, 0.5 }, { 0.15, 4.5 }, { 1, 1 } }), tr = NS({ { 0, 0 }, { 1, 1 } }),
			col = CS({ { 0, WHITE }, { 1, CYAN } }), le = 0.8, br = 3.5, z = 1.0, locked = true }),
	}
	local DETAIL = {
		P("Glint", { tex = "star", rate = 3, life = { 0.25, 0.4 }, size = tw(0.8), col = CS({ { 0, WHITE }, { 1, CYAN } }), rot = { 0, 45 }, le = 0.9, br = 3, z = 0.7 }),
	}
	-- shard prototypes: black glass wedges with a cyan glow
	local shards = {}
	for i, sz in { V3(0.18, 0.8, 0.6), V3(0.15, 0.65, 0.45), V3(0.2, 0.5, 0.75) } do
		local w = Instance.new("WedgePart")
		w.Name = "Shard" .. i; w.Size = sz; w.Color = rgb(12, 8, 26); w.Material = Enum.Material.Glass; w.Reflectance = 0.25
		w.Anchored = true; w.CanCollide = false
		local a = Instance.new("Attachment"); a.Parent = w
		P("Glow", { tex = "glow", rate = 4, life = { 0.3, 0.4 }, size = NS(0.9), tr = NS({ { 0, 0.45 }, { 1, 0.85 } }), col = CS({ { 0, CYAN }, { 1, DEEP } }),
			le = 0.8, br = 2, z = -0.1, locked = true }).Parent = a
		P("Trail", { tex = "star", rate = 8, life = { 0.3, 0.5 }, size = NS({ { 0, 0.25 }, { 1, 0 } }), col = CS({ { 0, WHITE }, { 1, CYAN } }), le = 1, br = 2.5, z = 0.2 }).Parent = a
		table.insert(shards, w)
	end
	local TEAR = { -- one torn-open rift in space behind the robot (like A's black sun), breathing open and shut
		P("TearGlow", { tex = "glow", rate = 0.7, life = { 2.8, 3.2 }, size = NS(8), tr = INOUT(0.6), col = DEEP, le = 0.35, br = 1.6, z = -2.4, locked = true }),
		P("Tear", { tex = "voidcrack", rate = 0.7, life = { 2.8, 3.2 }, size = NS({ { 0, 1.5 }, { 0.12, 8.5 }, { 0.85, 8.2 }, { 1, 5 } }), tr = INOUT(0),
			col = rgb(190, 235, 255), rot = { 0, 360 }, le = 0, br = 2.6, z = -2.0, locked = true }),
	}
	local L = Instance.new("PointLight"); L.Name = "Light"; L.Color = rgb(90, 180, 255); L.Brightness = 1.3; L.Range = 9; L.Shadows = false
	return folder("Blackout_VarB", {
		folder("Mesh", MESH), folder("Aura", AURA), folder("Detail", DETAIL),
		folder("ShellRing", RING, { VolScale = 0, Once = "part" }),
		folder("ShellTear", TEAR, { VolScale = 0, Once = "robot", Gate = "aura", Linear = true }),
		folder("Float", shards, { Count = 6, Dist = 1.0 }), L,
	}, { Cycle = 3.2, Neon = "rift", NeonColor = CYAN, Effect = "Void Rift" })
end

-- ============ C — GRID FAILURE ============
-- The part is a city losing power. Its neon buzzes, stutters and cuts out (outages roll down a robot from the
-- top part to the bottom one), tiny warm "window lights" on the shell go dark with it. In the dark, blue-white
-- arcs crackle and orange embers spill; at the cut a spray of sparks with gravity. Then the REBOOT: neon slams
-- back white-hot, a double shockwave ring expands flat around the part and the light surges.
local ELEC, AMBER, HOT = rgb(150, 205, 255), rgb(255, 170, 60), rgb(255, 235, 190)
function M.varC()
	local MESH = {
		P("Windows", { tex = "pixel", rate = 18, life = { 0.5, 0.9 }, size = NS({ { 0, 0.34 }, { 1, 0.34 } }), tr = NS({ { 0, 1 }, { 0.1, 0.05 }, { 0.85, 0.05 }, { 1, 1 } }),
			col = CS({ { 0, HOT }, { 1, AMBER } }), le = 0.7, br = 3, z = 0.5, locked = true, style = "Surface", powered = true }),
		P("Arc", { tex = "bolt", rate = 9, life = { 0.08, 0.14 }, size = NS({ { 0, 1.2 }, { 1, 1.5 } }), tr = NS({ { 0, 0 }, { 0.6, 0 }, { 0.61, 1 }, { 1, 1 } }),
			col = CS({ { 0, WHITE }, { 1, ELEC } }), rot = { 0, 360 }, le = 0.7, br = 4, z = 0.8, locked = true, style = "Surface", powered = false }),
		P("Ember", { tex = "star", rate = 14, life = { 0.8, 1.2 }, size = NS({ { 0, 0.3 }, { 1, 0 } }), col = CS({ { 0, HOT }, { 1, rgb(255, 90, 20) } }),
			speed = { 0.4, 1 }, acc = V3(0, 1.6, 0), drag = 0.6, le = 0.9, br = 3, z = 0.5, style = "Surface", powered = false }),
		P("Smoke", { tex = "smoke", burst = 4, at = 0.6, life = { 1.0, 1.4 }, size = NS({ { 0, 0.8 }, { 1, 1.8 } }), tr = NS({ { 0, 0.5 }, { 1, 1 } }),
			col = rgb(30, 30, 40), speed = { 0.3, 0.6 }, acc = V3(0, 0.8, 0), rot = { 0, 360 }, rs = { -30, 30 }, le = 0, br = 1, z = 0.2, style = "Surface" }),
	}
	local DETAIL = {
		P("Sparks", { tex = "streak", burst = 9, at = 0.5, life = { 0.4, 0.6 }, size = NS({ { 0, 0.6 }, { 1, 0.15 } }), col = CS({ { 0, WHITE }, { 0.3, HOT }, { 1, AMBER } }),
			speed = { 5, 8 }, spread = 70, acc = V3(0, -18, 0), drag = 1.5, orient = VPAR, le = 1, br = 3.5, z = 0.6 }),
		P("Sparks2", { tex = "streak", burst = 6, at = 0.56, life = { 0.35, 0.5 }, size = NS({ { 0, 0.5 }, { 1, 0.1 } }), col = CS({ { 0, WHITE }, { 1, AMBER } }),
			speed = { 4, 7 }, spread = 80, acc = V3(0, -18, 0), drag = 1.5, orient = VPAR, le = 1, br = 3.5, z = 0.6 }),
		P("Crackle", { tex = "bolt", rate = 2.5, life = { 0.06, 0.1 }, size = NS(0.7), tr = NS(0), col = CS({ { 0, WHITE }, { 1, ELEC } }), rot = { 0, 360 }, le = 0.8, br = 3.5, z = 0.7, locked = true, powered = true }),
		P("Buzz", { tex = "glow", rate = 5, life = { 0.06, 0.1 }, size = NS(2.2), tr = NS(0.4), col = ELEC, le = 1, br = 2, z = 0.2, locked = true, powered = true }),
	}
	local SHOCK = {
		P("Shock", { tex = "shockring", burst = 1, at = 0.86, life = { 0.55, 0.55 }, size = NS({ { 0, 0.8 }, { 1, 9 } }), tr = NS({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
			col = CS({ { 0, WHITE }, { 1, ELEC } }), speed = { 0.01, 0.01 }, spread = 0, orient = VPERP, le = 0.6, br = 4, z = 0, locked = true }),
		P("Shock2", { tex = "shockring", burst = 1, at = 0.9, life = { 0.5, 0.5 }, size = NS({ { 0, 0.6 }, { 1, 6 } }), tr = NS({ { 0, 0.2 }, { 1, 1 } }),
			col = CS({ { 0, ELEC }, { 1, rgb(80, 120, 255) } }), speed = { 0.01, 0.01 }, spread = 0, orient = VPERP, le = 0.6, br = 3, z = 0, locked = true }),
		P("Surge", { tex = "glow", burst = 1, at = 0.86, life = { 0.3, 0.3 }, size = NS({ { 0, 4 }, { 1, 6 } }), tr = NS({ { 0, 0.15 }, { 1, 1 } }),
			col = rgb(200, 225, 255), le = 0.8, br = 2.5, z = -0.5, locked = true }),
		P("Ring", { tex = "ring", burst = 1, at = 0.86, life = { 0.35, 0.35 }, size = NS({ { 0, 1 }, { 1, 5 } }), tr = NS({ { 0, 0 }, { 1, 1 } }),
			col = WHITE, le = 0.8, br = 3, z = 1, locked = true }),
	}
	local L = Instance.new("PointLight"); L.Name = "Light"; L.Color = rgb(170, 210, 255); L.Brightness = 1.4; L.Range = 10; L.Shadows = false
	L:SetAttribute("Mode", "cut")
	return folder("Blackout_VarC", {
		folder("Mesh", MESH), folder("Detail", DETAIL),
		folder("ShellShock", SHOCK, { VolScale = 0, Once = "part" }), L,
	}, { Cycle = 2.6, Neon = "cut", Wave = 0.035, Effect = "Grid Failure" })
end

function M.build()
	local root = game.ServerStorage.RobotRarityVFX
	for _, n in { "Blackout_VarA", "Blackout_VarB", "Blackout_VarC" } do
		local o = root:FindFirstChild(n); if o then o:Destroy() end
	end
	for i, fn in { M.varA, M.varB, M.varC } do
		local f = fn()
		f:SetAttribute("Rank", 25)
		f:SetAttribute("Key", "blackout_" .. string.char(96 + i))
		f:SetAttribute("VariantOf", "Blackout")
		local cost = 0
		for _, e in f:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				local life = (e.Lifetime.Min + e.Lifetime.Max) / 2
				cost += e:GetAttribute("Burst") and e:GetAttribute("Burst") * life / (f:GetAttribute("Cycle") or 2) or e.Rate * life
			end
		end
		f:SetAttribute("Cost", math.floor(cost * 10 + 0.5) / 10)
		f.Parent = root
	end
	return root
end

return M
