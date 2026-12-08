-- Edit-time builder for v2 card visuals (owner: vfx). Run via MCP execute_luau in Edit. Re-runnable.
-- Builds:
--   ReplicatedStorage.Assets.Cards.<cardId>  — projectile / prop models (contract v2). PrimaryPart "Root" (invisible,
--     the hitbox the server moves), visual parts welded to it (Massless, no collide/touch/query). Front = -Z (LookVector).
--   ReplicatedStorage.Assets.Vfx.Cards       — particle templates used by Fx (Attachments, Emit attribute = burst).
--   ReplicatedStorage.Assets.Sfx.<name>      — card / coin / growth sounds (Creator Store, free; nothing uploaded).
-- tools/build_vfx.luau keeps Vfx.Cards when it rebuilds (it skips that folder).
local RS = game:GetService("ReplicatedStorage")
local Assets = RS.Assets
local Vfx = Assets.Vfx
local Sfx = Assets.Sfx

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local T = {
	SPARK = "rbxasset://textures/particles/sparkles_main.dds",
	SMOKE = "rbxasset://textures/particles/smoke_main.dds",
	FIRE = "rbxasset://textures/particles/fire_main.dds",
	GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds",
	STAR = "rbxassetid://75774547395433",
	RING = "rbxassetid://1578101572",
	SQUARE = "rbxassetid://241685484",
}
-- card colours: one hue family per card so no two read alike (also used by Fx through attributes)
local COL = {
	MachineGun = rgb(255, 205, 40), -- hot yellow tracers
	Harpoon = rgb(30, 225, 200), -- teal steel
	TrampolineMine = rgb(255, 70, 185), -- bubblegum pink
	BowlingBall = rgb(135, 70, 255), -- violet
	SkyHammer = rgb(255, 60, 45), -- warning red
	EnergyWave = rgb(70, 205, 255), -- anime cyan
	MeteorRain = rgb(255, 125, 25), -- magma orange
}

local function NS(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function CS(...)
	local a = { ... }
	if #a == 1 then return ColorSequence.new(a[1]) end
	if typeof(a[1]) == "Color3" then return ColorSequence.new(a[1], a[2]) end -- CS(c0, c1) = gradient
	local k = {}
	for i = 1, #a, 2 do table.insert(k, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(k)
end
local function pe(parent, name, emit, props)
	local p = Instance.new("ParticleEmitter")
	p.Name = name
	p.Enabled = false
	p.Rate = 0
	p.LightInfluence = 0
	p.Texture = T.SPARK
	for k, v in props do (p :: any)[k] = v end
	p:SetAttribute("Emit", emit)
	p.Parent = parent
	return p
end

---------------------------------------------------------------------------------------------------
-- 1. Models (Assets.Cards)
---------------------------------------------------------------------------------------------------
local Cards = Assets:FindFirstChild("Cards")
if Cards then Cards:Destroy() end
Cards = Instance.new("Folder")
Cards.Name = "Cards"
for id, c in COL do Cards:SetAttribute(id, c) end

local function model(id, rootSize)
	local m = Instance.new("Model")
	m.Name = id
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = rootSize
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = true
	root.CanTouch = true
	root.Anchored = false
	root.CastShadow = false
	root.CFrame = CFrame.new()
	root.Parent = m
	m.PrimaryPart = root
	m:SetAttribute("Card", id)
	m.Parent = Cards
	return m, root
end
-- visual part welded to root; cf is relative to root
local function vp(m, name, shape, size, colour, material, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = colour
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Massless = true
	p.CastShadow = false
	p.Anchored = false
	p.CFrame = m.PrimaryPart.CFrame * cf
	if props then for k, v in props do (p :: any)[k] = v end end
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = m.PrimaryPart, p
	w.Parent = p
	return p
end
local function att(parent, name, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = parent
	return a
end
local function trail(parent, a0, a1, colour, life, emission)
	local t = Instance.new("Trail")
	t.Name = "Trail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = life
	t.FaceCamera = true
	t.LightEmission = emission or 1
	t.LightInfluence = 0
	t.Color = CS(0, WHITE, 0.25, colour, 1, colour)
	t.Transparency = NS(0, 0.05, 0.6, 0.5, 1, 1)
	t.WidthScale = NS(0, 1, 1, 0.05)
	t.MinLength = 0.05
	t.Parent = parent
	return t
end
local ROT_X = CFrame.Angles(0, math.rad(90), 0) -- cylinder axis (X) → Z
local CYL, BALL, BLOCK, WEDGE = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Wedge
local NEON, METAL, SMOOTH = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic

-- 1a. MachineGun bullet: fat glowing tracer capsule (toy blaster bolt) — 220 studs/s, reads as a yellow dash
do
	local m, root = model("MachineGun", Vector3.new(0.7, 0.7, 2.4))
	vp(m, "Bolt", CYL, Vector3.new(2.6, 0.55, 0.55), COL.MachineGun, NEON, ROT_X)
	vp(m, "Tip", BALL, Vector3.new(0.75, 0.75, 0.75), rgb(255, 255, 220), NEON, CFrame.new(0, 0, -1.3))
	vp(m, "Tail", BALL, Vector3.new(0.6, 0.6, 0.6), rgb(255, 150, 20), NEON, CFrame.new(0, 0, 1.3))
	trail(root, att(root, "TrailA", Vector3.new(0, 0.3, 1)), att(root, "TrailB", Vector3.new(0, -0.3, 1)), rgb(255, 160, 20), 0.12)
end

-- 1b. Harpoon: steel shaft + 3 teal barbs + glowing tip; chain Beam from the back ring to the shooter (Fx sets Attachment0)
do
	local m, root = model("Harpoon", Vector3.new(1.4, 1.4, 4))
	local steel = rgb(170, 180, 190)
	vp(m, "Shaft", CYL, Vector3.new(3.4, 0.42, 0.42), steel, METAL, ROT_X * CFrame.new(0, 0, 0))
	vp(m, "Collar", CYL, Vector3.new(0.4, 0.75, 0.75), COL.Harpoon, SMOOTH, ROT_X * CFrame.new(-0.9, 0, 0))
	vp(m, "Spear", BLOCK, Vector3.new(0.75, 0.75, 1.5), rgb(230, 240, 245), METAL, CFrame.new(0, 0, -2.1) * CFrame.Angles(0, 0, math.rad(45)))
	vp(m, "Tip", BALL, Vector3.new(0.55, 0.55, 0.55), rgb(180, 255, 245), NEON, CFrame.new(0, 0, -2.6))
	for i = 0, 2 do
		local a = math.rad(i * 120)
		local dir = CFrame.Angles(0, 0, a)
		vp(m, "Barb" .. i, WEDGE, Vector3.new(0.18, 1.1, 0.9), COL.Harpoon, SMOOTH,
			CFrame.new(0, 0, -1.45) * dir * CFrame.new(0, 0.5, 0.35) * CFrame.Angles(math.rad(35), math.rad(180), 0))
	end
	vp(m, "Ring", CYL, Vector3.new(0.18, 0.8, 0.8), steel, METAL, CFrame.new(0, 0, 1.75) * CFrame.Angles(0, 0, math.rad(90)))
	local back = att(root, "ChainAttach", Vector3.new(0, 0, 1.8))
	trail(root, att(root, "TrailA", Vector3.new(0, 0.25, 1)), att(root, "TrailB", Vector3.new(0, -0.25, 1)), COL.Harpoon, 0.15)
	-- chain: repeated ring texture = steel links, plus a solid teal energy core (additive)
	local links = Instance.new("Beam")
	links.Name = "Chain"
	links.Attachment1 = back
	links.Texture = T.RING
	links.TextureMode = Enum.TextureMode.Static
	links.TextureLength = 1.1
	links.TextureSpeed = 0
	links.Width0, links.Width1 = 1.2, 1.2
	links.Color = CS(rgb(215, 225, 235))
	links.LightEmission = 0
	links.LightInfluence = 0
	links.Brightness = 1.3
	links.FaceCamera = true
	links.Segments = 12
	links.Transparency = NS(0, 0, 1, 0)
	links.Parent = root
	local core = Instance.new("Beam")
	core.Name = "ChainCore"
	core.Attachment1 = back
	core.Texture = T.SQUARE
	core.TextureMode = Enum.TextureMode.Stretch
	core.Width0, core.Width1 = 0.28, 0.28
	core.Color = CS(COL.Harpoon)
	core.LightEmission = 1
	core.LightInfluence = 0
	core.FaceCamera = true
	core.Segments = 12
	core.Transparency = NS(0, 0, 1, 0)
	core.Parent = root
end

-- 1c. Trampoline mine: dark studded base on 4 yellow springs, bubblegum pad, blinking light (well visible = fair)
do
	local m, root = model("TrampolineMine", Vector3.new(5, 1.8, 5))
	local ground = -0.9
	vp(m, "Base", CYL, Vector3.new(0.5, 5, 5), rgb(55, 50, 70), SMOOTH, CFrame.new(0, ground + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
		{ TopSurface = Enum.SurfaceType.Studs, RightSurface = Enum.SurfaceType.Studs })
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local p = Vector3.new(math.cos(a) * 1.5, ground + 0.8, math.sin(a) * 1.5)
		for j = 0, 1 do
			vp(m, "Spring" .. i .. j, CYL, Vector3.new(0.22, 0.75, 0.75), rgb(255, 215, 40), SMOOTH,
				CFrame.new(p + Vector3.new(0, j * 0.32 - 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)))
		end
	end
	vp(m, "Rim", CYL, Vector3.new(0.3, 4.8, 4.8), WHITE, SMOOTH, CFrame.new(0, ground + 1.32, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Pad", CYL, Vector3.new(0.34, 4.2, 4.2), COL.TrampolineMine, SMOOTH, CFrame.new(0, ground + 1.36, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Target", CYL, Vector3.new(0.36, 2.2, 2.2), rgb(255, 235, 245), SMOOTH, CFrame.new(0, ground + 1.37, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Blink", BALL, Vector3.new(0.9, 0.9, 0.9), rgb(255, 60, 120), NEON, CFrame.new(0, ground + 1.6, 0))
	att(root, "Top", Vector3.new(0, ground + 1.6, 0))
	att(root, "Ground", Vector3.new(0, ground + 0.05, 0))
end

-- 1d. Bowling ball: glossy violet ball, 3 finger holes, glowing equator band (spin is readable from the band/holes)
do
	local m, root = model("BowlingBall", Vector3.new(4, 4, 4))
	root.Shape = BALL
	vp(m, "Ball", BALL, Vector3.new(4, 4, 4), COL.BowlingBall, SMOOTH, CFrame.new(), { Reflectance = 0.12 })
	vp(m, "Band", CYL, Vector3.new(0.45, 4.08, 4.08), rgb(255, 210, 255), NEON, CFrame.new(), { Transparency = 0.15 })
	local holes = { Vector3.new(0.45, 0.95, 0), Vector3.new(-0.45, 0.95, 0), Vector3.new(0, 0.85, 0.65) }
	for i, h in holes do
		local dir = (h + Vector3.new(0, 0.9, 0)).Unit
		local cf = CFrame.lookAt(dir * 1.88, dir * 3) * CFrame.Angles(0, math.rad(90), 0)
		vp(m, "Hole" .. i, CYL, Vector3.new(0.4, 0.55, 0.55), rgb(25, 15, 40), SMOOTH, cf)
	end
	att(root, "Contact", Vector3.new(0, -1.9, 0))
end

-- 1e. Sky hammer: giant toy mallet (red head, yellow bands, white stripe, wooden handle). Root = head centre.
do
	local m, root = model("SkyHammer", Vector3.new(14, 8, 8))
	vp(m, "Head", CYL, Vector3.new(14, 8, 8), COL.SkyHammer, SMOOTH, CFrame.new(), { RightSurface = Enum.SurfaceType.Studs, LeftSurface = Enum.SurfaceType.Studs })
	for _, x in { -6.4, 6.4 } do
		vp(m, "BandY" .. x, CYL, Vector3.new(1.1, 8.5, 8.5), rgb(255, 215, 40), SMOOTH, CFrame.new(x, 0, 0))
	end
	vp(m, "Stripe", CYL, Vector3.new(1, 8.3, 8.3), WHITE, NEON, CFrame.new(0, 0, 0), { Transparency = 0.05 })
	vp(m, "Handle", CYL, Vector3.new(18, 1.8, 1.8), rgb(205, 140, 75), Enum.Material.Wood, CFrame.new(0, 13, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Grip", CYL, Vector3.new(4, 2.1, 2.1), COL.SkyHammer, SMOOTH, CFrame.new(0, 19.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Knob", BALL, Vector3.new(2.6, 2.6, 2.6), rgb(255, 215, 40), SMOOTH, CFrame.new(0, 22.2, 0))
	att(root, "Bottom", Vector3.new(0, -4, 0))
end

-- 1f. Energy wave beam: white-hot core inside a cyan shell + bulb at the muzzle. Built along -Z with length 10;
-- Fx stretches Core/Shell/Outer to the real length (Root.Size.Z) and pulses the width.
do
	local m, root = model("EnergyWave", Vector3.new(6, 6, 10))
	vp(m, "Core", CYL, Vector3.new(10, 2.6, 2.6), WHITE, NEON, ROT_X)
	vp(m, "Shell", CYL, Vector3.new(10, 4.6, 4.6), COL.EnergyWave, NEON, ROT_X, { Transparency = 0.35 })
	vp(m, "Outer", CYL, Vector3.new(10, 6.4, 6.4), rgb(40, 120, 255), NEON, ROT_X, { Transparency = 0.78 })
	vp(m, "Bulb", BALL, Vector3.new(7, 7, 7), rgb(210, 245, 255), NEON, CFrame.new(0, 0, 5), { Transparency = 0.1 })
	root:SetAttribute("BaseLength", 10)
	root:SetAttribute("BaseWidth", 6)
end

-- 1g. Meteor: lumpy basalt rock with glowing magma cracks (falls with a fire tail from Fx)
do
	local m, root = model("Meteor", Vector3.new(5, 5, 5))
	local rock = rgb(70, 50, 50)
	vp(m, "Rock", BALL, Vector3.new(5, 5, 5), rock, Enum.Material.Basalt, CFrame.new())
	vp(m, "Lump1", BLOCK, Vector3.new(3.4, 3.4, 3.4), rgb(85, 60, 55), Enum.Material.Basalt, CFrame.new(1, 0.9, 0.4) * CFrame.Angles(0.6, 0.8, 0.3))
	vp(m, "Lump2", BLOCK, Vector3.new(3, 3, 3), rock, Enum.Material.Basalt, CFrame.new(-1.1, -0.6, -0.8) * CFrame.Angles(0.3, 0.2, 0.9))
	vp(m, "Lump3", BALL, Vector3.new(3, 3, 3), rgb(60, 45, 45), Enum.Material.Basalt, CFrame.new(0.4, -1.1, 1.2))
	for i = 1, 5 do
		local a = i * 1.3
		vp(m, "Crack" .. i, BLOCK, Vector3.new(0.3, 0.3, 3.2), rgb(255, 140, 30), NEON,
			CFrame.Angles(a, a * 1.7, a * 0.6) * CFrame.new(0, 2.35, 0))
	end
	vp(m, "Glow", BALL, Vector3.new(5.6, 5.6, 5.6), rgb(255, 120, 30), NEON, CFrame.new(), { Transparency = 0.75 })
	att(root, "Fire", Vector3.new(0, 0, 0))
end

-- 1h. Coin (client-side fountain piece for CoinsDrop / BossKilled): gold disc with a lighter face
do
	local m = model("Coin", Vector3.new(1.6, 0.3, 1.6))
	vp(m, "Disc", CYL, Vector3.new(0.3, 1.6, 1.6), rgb(255, 196, 30), SMOOTH, CFrame.Angles(0, 0, math.rad(90)), { Reflectance = 0.2 })
	vp(m, "Face", CYL, Vector3.new(0.34, 1.05, 1.05), rgb(255, 235, 120), NEON, CFrame.Angles(0, 0, math.rad(90)))
end

-- 1i. Bowling pin (strike debris)
do
	local m = model("Pin", Vector3.new(1, 3, 1))
	vp(m, "Body", CYL, Vector3.new(2.2, 1, 1), WHITE, SMOOTH, CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Neck", CYL, Vector3.new(0.9, 0.6, 0.6), WHITE, SMOOTH, CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Stripe", CYL, Vector3.new(0.25, 0.65, 0.65), rgb(230, 40, 50), SMOOTH, CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)))
	vp(m, "Head", BALL, Vector3.new(0.8, 0.8, 0.8), WHITE, SMOOTH, CFrame.new(0, 1.45, 0))
end

Cards.Parent = Assets

---------------------------------------------------------------------------------------------------
-- 2. Particle templates (Assets.Vfx.Cards)
---------------------------------------------------------------------------------------------------
local F = Vfx:FindFirstChild("Cards")
if F then F:Destroy() end
F = Instance.new("Folder")
F.Name = "Cards"
local function tmpl(name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = F
	return a
end

-- Generic card impact, tinted per card by Fx: white flash, coloured ring, directional sparks, stars, a little dust.
do
	local a = tmpl("Impact")
	pe(a, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0),
		Size = NS(0, 3, 0.3, 8, 1, 9), Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 2, ZOffset = 3 })
	pe(a, "Ring", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 1, 1, 9), Transparency = NS(0, 0, 1, 1), Brightness = 1, ZOffset = 2 })
	pe(a, "Sparks", 12, { Texture = T.SPARK, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(18, 34), SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top, Drag = 5, Acceleration = Vector3.new(0, -40, 0), Size = NS(0, 1, 1, 0), Transparency = NS(0, 0, 1, 1),
		Brightness = 1, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2.2, 1, 2.2), ZOffset = 1.5 })
	pe(a, "Stars", 4, { Texture = T.STAR, Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(180, 180),
		Drag = 6, Size = NS(0, 1.6, 1, 0), Transparency = NS(0, 0, 1, 0.4), Brightness = 1, RotSpeed = NumberRange.new(-300, 300), ZOffset = 2 })
	pe(a, "Dust", 4, { Texture = T.SMOKE, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, Size = NS(0, 1.5, 1, 4), Transparency = NS(0, 0.4, 1, 1), Color = CS(rgb(230, 225, 220)), LightInfluence = 0.6,
		Rotation = NumberRange.new(0, 360) })
end

-- Muzzle flash (machine gun / harpoon / bowling throw), tinted by Fx; attachment -Z… we emit along Front
do
	local a = tmpl("Muzzle")
	pe(a, "Flash", 1, { Texture = T.STAR, Lifetime = NumberRange.new(0.06, 0.08), Speed = NumberRange.new(0), LockedToPart = true,
		Size = NS(0, 2.6, 1, 1.6), Transparency = NS(0, 0, 1, 0.5), Color = CS(WHITE), LightEmission = 1, Brightness = 2,
		Rotation = NumberRange.new(0, 360), ZOffset = 3 })
	pe(a, "Cone", 3, { Texture = T.SPARK, Lifetime = NumberRange.new(0.08, 0.12), Speed = NumberRange.new(25, 40), EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(14, 14), Size = NS(0, 1.3, 1, 0), Transparency = NS(0, 0, 1, 1), Brightness = 1,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 3, 1, 3), ZOffset = 2 })
end

-- Cast flourish: coloured ring rising around the kart + a few stars
do
	local a = tmpl("Cast")
	pe(a, "Ring", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0), Size = NS(0, 3, 1, 9),
		Transparency = NS(0, 0, 1, 1), Brightness = 1, ZOffset = 1 })
	pe(a, "Stars", 6, { Texture = T.STAR, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 4, Size = NS(0, 1.4, 1, 0), Transparency = NS(0, 0, 1, 0.3), Brightness = 1,
		RotSpeed = NumberRange.new(-200, 200) })
end

-- Trampoline: idle danger ping on the ground + sparkle; launch = pink double ring + star fountain + dust
do
	local a = tmpl("MineIdle")
	pe(a, "Ping", 0, { Texture = T.RING, Rate = 1.2, Lifetime = NumberRange.new(0.9), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 4, 1, 11), Transparency = NS(0, 0.2, 1, 1),
		Color = CS(COL.TrampolineMine), Brightness = 1, LockedToPart = true })
	pe(a, "Sparkle", 0, { Texture = T.STAR, Rate = 3, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Top, Size = NS(0, 0, 0.3, 1, 1, 0),
		Color = CS(rgb(255, 180, 230)), Brightness = 1, LockedToPart = true, RotSpeed = NumberRange.new(-180, 180) })
	local b = tmpl("Boing")
	pe(b, "Ring", 2, { Texture = T.RING, Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 2, 1, 14), Transparency = NS(0, 0, 1, 1),
		Color = CS(COL.TrampolineMine), Brightness = 1 })
	pe(b, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0), Size = NS(0, 4, 1, 9),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 2, ZOffset = 2 })
	pe(b, "Stars", 14, { Texture = T.STAR, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(16, 30), SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top, Drag = 2, Acceleration = Vector3.new(0, -30, 0), Size = NS(0, 1.6, 1, 0.2),
		Transparency = NS(0, 0, 1, 0.3), Color = CS(rgb(255, 120, 210), rgb(255, 230, 90)), Brightness = 1, RotSpeed = NumberRange.new(-300, 300) })
	pe(b, "Dust", 8, { Texture = T.SMOKE, Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(85, 85),
		EmissionDirection = Enum.NormalId.Top, Drag = 6, Size = NS(0, 1.5, 1, 4), Transparency = NS(0, 0.35, 1, 1),
		Color = CS(rgb(240, 230, 235)), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360) })
end

-- Bowling: ground sparks under the ball (rate, locked), strike burst (gold + violet stars)
do
	local a = tmpl("BowlingRoll")
	pe(a, "Grind", 0, { Texture = T.SPARK, Rate = 30, Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(6, 12),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -30, 0), Drag = 3,
		Size = NS(0, 0.7, 1, 0), Color = CS(rgb(230, 200, 255), COL.BowlingBall), Brightness = 1,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2, 1, 2) })
	pe(a, "Dust", 0, { Texture = T.SMOKE, Rate = 8, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top, Size = NS(0, 1.2, 1, 3), Transparency = NS(0, 0.5, 1, 1),
		Color = CS(rgb(225, 215, 235)), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360) })
	local s = tmpl("Strike")
	pe(s, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.16), Speed = NumberRange.new(0), Size = NS(0, 6, 1, 16),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 2.5, ZOffset = 3 })
	pe(s, "Ring", 2, { Texture = T.RING, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 3, 1, 22), Transparency = NS(0, 0, 1, 1),
		Color = CS(rgb(255, 215, 60), COL.BowlingBall), Brightness = 1 })
	pe(s, "Stars", 24, { Texture = T.STAR, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(20, 40), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 2.5, Acceleration = Vector3.new(0, -25, 0), Size = NS(0, 2, 1, 0.3),
		Transparency = NS(0, 0, 1, 0.3), Color = CS(rgb(255, 220, 60), rgb(200, 120, 255)), Brightness = 1, RotSpeed = NumberRange.new(-360, 360) })
end

-- Sky hammer slam: hard flash, flat shockwave sized by radius, outward dust ring, rocks, yellow stars
do
	local a = tmpl("HammerSlam")
	pe(a, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), Size = NS(0, 8, 1, 22),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 250, 230)), LightEmission = 1, Brightness = 2.5, ZOffset = 4 })
	pe(a, "Shock", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 4, 0.3, 20, 1, 26), Transparency = NS(0, 0, 0.6, 0.3, 1, 1),
		Color = CS(WHITE), Brightness = 1, ZOffset = 1 })
	pe(a, "Shock2", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.55), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 2, 1, 20), Transparency = NS(0, 0, 1, 1),
		Color = CS(COL.SkyHammer), Brightness = 1 })
	pe(a, "Dust", 18, { Texture = T.SMOKE, Lifetime = NumberRange.new(0.7, 1.1), Speed = NumberRange.new(30, 45), SpreadAngle = Vector2.new(5, 180),
		EmissionDirection = Enum.NormalId.Front, Drag = 5, Acceleration = Vector3.new(0, 3, 0), Size = NS(0, 3, 0.3, 5, 1, 7),
		Transparency = NS(0, 0.15, 0.6, 0.5, 1, 1), Color = CS(rgb(235, 225, 210), rgb(200, 190, 180)), LightInfluence = 0.6,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
	pe(a, "Rocks", 12, { Texture = T.SQUARE, Lifetime = NumberRange.new(0.7, 1), Speed = NumberRange.new(25, 40), SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -90, 0), Size = NS(0, 0.8, 1, 0.5),
		Color = CS(rgb(120, 105, 95)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400) })
	pe(a, "Stars", 8, { Texture = T.STAR, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 24), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 3, Size = NS(0, 2, 1, 0), Transparency = NS(0, 0, 1, 0.3),
		Color = CS(rgb(255, 230, 60)), Brightness = 1, RotSpeed = NumberRange.new(-300, 300) })
end

-- Energy wave charge (emitters live on a local sphere Part, Shape = Sphere/Surface/Inward → energy converges)
do
	local a = tmpl("Charge")
	pe(a, "Converge", 0, { Texture = T.SPARK, Rate = 45, Lifetime = NumberRange.new(0.25, 0.35), Speed = NumberRange.new(14, 20),
		Size = NS(0, 0.3, 0.7, 0.9, 1, 0.2), Transparency = NS(0, 1, 0.3, 0, 1, 0), Color = CS(WHITE, COL.EnergyWave),
		LightEmission = 1, Brightness = 1.5, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 3, 1, 3), LockedToPart = true })
	pe(a, "Orb", 0, { Texture = T.SPARK, Rate = 25, Lifetime = NumberRange.new(0.12, 0.18), Speed = NumberRange.new(0),
		Size = NS(0, 2, 1, 3), Transparency = NS(0, 0.1, 1, 1), Color = CS(COL.EnergyWave), LightEmission = 0, Brightness = 1,
		LockedToPart = true, Rotation = NumberRange.new(0, 360), ZOffset = 1 })
	pe(a, "Zap", 0, { Texture = T.SPARK, Rate = 14, Lifetime = NumberRange.new(0.06, 0.1), Speed = NumberRange.new(10, 20),
		SpreadAngle = Vector2.new(180, 180), Size = NS(0, 0.4, 1, 0.1), Color = CS(WHITE), LightEmission = 1, Brightness = 2,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 5, 1, 5), LockedToPart = true })
	pe(a, "Spiral", 0, { Texture = T.RING, Rate = 4, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0),
		Size = NS(0, 9, 1, 1), Transparency = NS(0, 1, 0.4, 0.2, 1, 0), Color = CS(COL.EnergyWave), Brightness = 1, LockedToPart = true })
end

-- Energy wave beam volume (emitters on the beam Part, Shape = Box volume → sparks across the whole beam)
do
	local a = tmpl("BeamVolume")
	pe(a, "Sparks", 0, { Texture = T.SPARK, Rate = 70, Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(8, 18),
		SpreadAngle = Vector2.new(180, 180), Size = NS(0, 1, 1, 0), Color = CS(WHITE, COL.EnergyWave), LightEmission = 1, Brightness = 1.6,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 3, 1, 3) })
	-- shock rings riding down the beam (perpendicular to it) = the "wave" read
	pe(a, "Rings", 0, { Texture = T.RING, Rate = 14, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(60, 80),
		EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS(0, 7, 1, 12), Transparency = NS(0, 0.1, 1, 1), Color = CS(rgb(200, 245, 255)), Brightness = 1, ZOffset = 1 })
	local h = tmpl("BeamHit")
	pe(h, "Splash", 0, { Texture = T.SPARK, Rate = 50, Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(20, 34),
		SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Drag = 4, Acceleration = Vector3.new(0, -30, 0),
		Size = NS(0, 1.2, 1, 0), Color = CS(WHITE, COL.EnergyWave), LightEmission = 1, Brightness = 1.5,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2.5, 1, 2.5) })
	pe(h, "Glow", 0, { Texture = T.SPARK, Rate = 20, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0),
		Size = NS(0, 11, 1, 14), Transparency = NS(0, 0.2, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 1.5 })
	pe(h, "Smoke", 0, { Texture = T.SMOKE, Rate = 6, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top, Size = NS(0, 2, 1, 6), Transparency = NS(0, 0.5, 1, 1),
		Color = CS(rgb(200, 225, 240)), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360) })
	local m = tmpl("BeamMuzzle")
	pe(m, "Blast", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.2), Speed = NumberRange.new(0), Size = NS(0, 6, 1, 18),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 2.5, ZOffset = 3 })
	pe(m, "Shock", 2, { Texture = T.RING, Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 4, 1, 20), Transparency = NS(0, 0, 1, 1),
		Color = CS(COL.EnergyWave), Brightness = 1 })
end

-- Meteor: fire tail (locked core + world smoke trail), impact (crater burst)
do
	local a = tmpl("MeteorFire")
	pe(a, "Fire", 0, { Texture = T.FIRE, Rate = 40, Lifetime = NumberRange.new(0.2, 0.3), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180), Size = NS(0, 7, 1, 3), Transparency = NS(0, 0, 1, 1),
		Color = CS(0, rgb(255, 240, 170), 0.4, rgb(255, 140, 30), 1, rgb(220, 50, 20)), LightEmission = 1, Brightness = 2,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), ZOffset = 1 })
	pe(a, "Tail", 0, { Texture = T.FIRE, Rate = 50, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0),
		Size = NS(0, 7, 1, 2), Transparency = NS(0, 0.1, 1, 1), Color = CS(0, rgb(255, 200, 80), 1, rgb(230, 70, 20)),
		LightEmission = 1, Brightness = 1.5, Rotation = NumberRange.new(0, 360) })
	pe(a, "Smoke", 0, { Texture = T.SMOKE, Rate = 8, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(1, 2),
		Size = NS(0, 3, 1, 6), Transparency = NS(0, 0.55, 1, 1), Color = CS(rgb(90, 70, 65), rgb(140, 130, 125)), LightInfluence = 0.7,
		Rotation = NumberRange.new(0, 360) })
	local i = tmpl("MeteorImpact")
	pe(i, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), Size = NS(0, 6, 1, 16),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 245, 210)), LightEmission = 1, Brightness = 2.5, ZOffset = 3 })
	pe(i, "Fireball", 5, { Texture = T.FIRE, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top, Drag = 5, Size = NS(0, 3, 0.3, 6, 1, 4), Transparency = NS(0, 0, 0.6, 0.2, 1, 1),
		Color = CS(0, WHITE, 0.15, rgb(255, 220, 90), 0.5, rgb(255, 120, 30), 1, rgb(150, 40, 20)), LightEmission = 0.9, Brightness = 2.5,
		Rotation = NumberRange.new(0, 360), ZOffset = 2 })
	pe(i, "Shock", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 2, 1, 18), Transparency = NS(0, 0, 1, 1),
		Color = CS(rgb(255, 190, 90)), Brightness = 1 })
	pe(i, "Rocks", 10, { Texture = T.SQUARE, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(22, 36), SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -90, 0), Size = NS(0, 0.7, 1, 0.4),
		Color = CS(rgb(90, 65, 55)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400) })
	pe(i, "Embers", 12, { Texture = T.SPARK, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(20, 34), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 2, Acceleration = Vector3.new(0, -45, 0), Size = NS(0, 0.6, 1, 0),
		Color = CS(rgb(255, 200, 80)), LightEmission = 1, Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(0, 2, 1, 2) })
	pe(i, "Smoke", 5, { Texture = T.SMOKE, Lifetime = NumberRange.new(0.9, 1.3), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top, Drag = 3, Acceleration = Vector3.new(0, 5, 0), Size = NS(0, 3, 1, 7),
		Transparency = NS(0, 0.3, 1, 1), Color = CS(rgb(95, 80, 75), rgb(160, 150, 145)), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360) })
end

-- Coins: gold sparkle burst (pickup) — the flying coins themselves are Cards.Coin parts
do
	local a = tmpl("CoinSparkle")
	pe(a, "Stars", 8, { Texture = T.STAR, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180),
		Drag = 5, Size = NS(0, 1.2, 1, 0), Color = CS(rgb(255, 245, 160), rgb(255, 195, 30)), Brightness = 1, RotSpeed = NumberRange.new(-300, 300) })
	pe(a, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0), Size = NS(0, 2, 1, 5),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 240, 170)), LightEmission = 1, Brightness = 1.5 })
end

-- Growth: gold-red aura burst + rising arrows; Boss = persistent flame aura (rate, locked)
do
	local a = tmpl("Growth")
	pe(a, "Ring", 2, { Texture = T.RING, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 4, 1, 18), Transparency = NS(0, 0, 1, 1),
		Color = CS(rgb(255, 215, 60)), Brightness = 1 })
	pe(a, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.18), Speed = NumberRange.new(0), Size = NS(0, 6, 1, 14),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 245, 200)), LightEmission = 1, Brightness = 2, ZOffset = 2 })
	pe(a, "Rise", 16, { Texture = T.STAR, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(14, 24), SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top, Drag = 1.5, Size = NS(0, 1.5, 1, 0.2), Color = CS(rgb(255, 235, 120), rgb(255, 120, 40)),
		Brightness = 1, RotSpeed = NumberRange.new(-200, 200) })
	local b = tmpl("BossAura")
	pe(b, "Flames", 0, { Texture = T.FIRE, Rate = 22, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Size = NS(0, 2.5, 1, 0.5), Transparency = NS(0, 0.15, 1, 1),
		Color = CS(0, rgb(255, 240, 150), 0.4, rgb(255, 120, 30), 1, rgb(220, 30, 40)), LightEmission = 0.8, Brightness = 1.5,
		LockedToPart = true, Rotation = NumberRange.new(0, 360) })
	pe(b, "Crown", 0, { Texture = T.STAR, Rate = 4, Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top, Size = NS(0, 0, 0.3, 1.6, 1, 0), Color = CS(rgb(255, 225, 80)), Brightness = 1,
		LockedToPart = true, RotSpeed = NumberRange.new(-120, 120) })
end

-- Respawn: sparkle column + landing ring; Damage: red shards
do
	local a = tmpl("Respawn")
	pe(a, "Ring", 2, { Texture = T.RING, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 12, 1, 2), Transparency = NS(0, 1, 0.3, 0, 1, 0.6),
		Color = CS(rgb(140, 240, 255)), Brightness = 1 })
	pe(a, "Column", 18, { Texture = T.SPARK, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(8, 8),
		EmissionDirection = Enum.NormalId.Top, Size = NS(0, 1, 1, 0), Color = CS(WHITE, rgb(140, 240, 255)), LightEmission = 1, Brightness = 1.5,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 3, 1, 3) })
	pe(a, "Stars", 6, { Texture = T.STAR, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, Size = NS(0, 1.4, 1, 0), Color = CS(rgb(200, 250, 255)), Brightness = 1, RotSpeed = NumberRange.new(-200, 200) })
	local d = tmpl("Damage")
	pe(d, "Shards", 8, { Texture = T.SQUARE, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(14, 24), SpreadAngle = Vector2.new(180, 180),
		Drag = 3, Acceleration = Vector3.new(0, -40, 0), Size = NS(0, 0.5, 1, 0.1), Color = CS(rgb(255, 70, 60)), Brightness = 1,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400) })
	pe(d, "Flash", 1, { Texture = T.SPARK, Lifetime = NumberRange.new(0.1), Speed = NumberRange.new(0), Size = NS(0, 4, 1, 7),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 120, 110)), LightEmission = 1, Brightness = 1.5 })
end

F.Parent = Vfx

---------------------------------------------------------------------------------------------------
-- 3. Sounds (Creator Store, free). Volume 1 here; the mix lives in Fx (MIX table, measured PlaybackLoudness).
---------------------------------------------------------------------------------------------------
local SOUNDS = {
	MGShot = 134876319507428, -- mixkit short laser gun shot
	ChainRattle = 9113763590, -- ProSoundEffects chain rattle glassy
	HookHit = 9116684884, -- ProSoundEffects metal impacts
	Whoosh = 9120718279, -- ProSoundEffects whoosh fast swish by
	Boing = 77363542728036, -- spring boing
	BowlingRoll = 9125751386, -- ProSoundEffects plastic rolling on asphalt (pitched down = heavy roll)
	BowlingStrike = 9113559266, -- ProSoundEffects bowling pins fall
	FallWhistle = 1846543903, -- APM "Space Fall" descending
	HammerSlam = 9114036511, -- ProSoundEffects cartoon deep impacts
	Charge = 86487440907995, -- laser charge (rising)
	BeamBlast = 9114315137, -- ProSoundEffects energy burst growl
	BeamRumble = 9120009360, -- ProSoundEffects thruster blast (beam body)
	Thunder = 9126100408, -- ProSoundEffects thunder rumble
	CoinsDrop = 9113849492, -- ProSoundEffects coins jingle
	CoinPickup = 113730061669739, -- coin pickup
	Grow = 5845461155, -- cartoon grow stretch
	HitConfirm = 9117060349, -- ProSoundEffects beep (pitched up = hit ping)
}
for name, id in SOUNDS do
	local s = Sfx:FindFirstChild(name)
	if not s then
		s = Instance.new("Sound")
		s.Name = name
		s.Parent = Sfx
	end
	s.SoundId = "rbxassetid://" .. id
	s.Volume = 1
end

local n = 0
for _, d in Cards:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
local e = 0
for _, d in F:GetDescendants() do if d:IsA("ParticleEmitter") then e += 1 end end
return ("Cards: %d models, %d parts; Vfx.Cards: %d templates, %d emitters; Sfx: %d"):format(#Cards:GetChildren(), n, #F:GetChildren(), e, #Sfx:GetChildren())
