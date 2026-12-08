--!nonstrict
-- tools/vfx3_harpoon.luau — builder for vfx v3 Harpoon (agent vfx N=4). Run in Studio (Edit) via execute_luau.
-- Builds: ReplicatedStorage.Assets.Cards.Harpoon (hook model, replaces the old one)
--         ReplicatedStorage.Assets.Vfx.V3.Harpoon (particle burst templates + sounds)
-- Runtime code: src/shared/FxCards/Harpoon.luau. Free Creator Store audio only (ProSoundEffects), nothing uploaded.
local RS = game:GetService("ReplicatedStorage")
local Assets = RS:WaitForChild("Assets")
local Vfx = Assets:WaitForChild("Vfx")
local Cards = Assets:WaitForChild("Cards")

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local TEAL = rgb(30, 225, 200)
local TEAL_HI = rgb(170, 255, 240)
local DEEP = rgb(0, 95, 115)
local GOLD = rgb(255, 205, 40)
local GOLD_HI = rgb(255, 245, 190)
local STEEL = rgb(52, 60, 78)
local STEEL_HI = rgb(225, 238, 250)

local TEX = {
	SQUARE = "rbxassetid://241685484",
	STAR = Vfx:GetAttribute("TexStar") or "rbxassetid://75774547395433",
	GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds",
	SMOKE = "rbxasset://textures/particles/smoke_main.dds",
	SPARK = "rbxasset://textures/particles/sparkles_main.dds",
}
local MESH_RING = "rbxassetid://3270017" -- classic torus ring
local MESH_CONE = "rbxassetid://1033714" -- classic cone (points +Y)

local function NS(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function CS(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do table.insert(k, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(k)
end

---------------------------------------------------------------------------------------------------
-- 1. Hook model. Forward = -Z. Dark steel shaft (silhouette), white-steel head + neon energy tip,
--    3 neon claws swept back, gold collar and tail ring (chain anchor), teal fletching.
---------------------------------------------------------------------------------------------------
local old = Cards:FindFirstChild("Harpoon")
if old then old:Destroy() end
local m = Instance.new("Model")
m.Name = "Harpoon"
m:SetAttribute("Card", "Harpoon")
m:SetAttribute("Builder", "tools/vfx3_harpoon.luau")
local root = Instance.new("Part")
root.Name = "Root"
root.Size = Vector3.new(1.8, 1.8, 6.6)
root.Transparency = 1
root.CanCollide = false
root.CanQuery = true
root.CanTouch = true
root.CastShadow = false
root.CFrame = CFrame.new()
root.Parent = m
m.PrimaryPart = root

local ROT_Z = CFrame.Angles(0, math.rad(90), 0) -- cylinder X axis → Z
local function vp(name, shape, size, colour, material, cf, mesh)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = colour
	p.Material = material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = cf
	if mesh then
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.FileMesh
		sm.MeshId = mesh[1]
		sm.Scale = mesh[2]
		sm.Parent = p
	end
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	return p
end
local B, C, BALL, W = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge
local MET, NEON, SMOOTH = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic

vp("Shaft", C, Vector3.new(4.4, 0.5, 0.5), STEEL, MET, CFrame.new(0, 0, 0.9) * ROT_Z)
vp("BandA", C, Vector3.new(0.2, 0.62, 0.62), TEAL, NEON, CFrame.new(0, 0, -0.3) * ROT_Z)
vp("BandB", C, Vector3.new(0.2, 0.62, 0.62), TEAL, NEON, CFrame.new(0, 0, 1.9) * ROT_Z)
vp("Collar", C, Vector3.new(0.4, 1.0, 1.0), GOLD, SMOOTH, CFrame.new(0, 0, -1.35) * ROT_Z)
-- head: cone pointing -Z (cone mesh points +Y → rotate -90° about X)
vp("Head", B, Vector3.new(1.2, 2.2, 1.2), STEEL_HI, SMOOTH, CFrame.new(0, 0, -2.5) * CFrame.Angles(math.rad(-90), 0, 0),
	{ MESH_CONE, Vector3.new(1.2, 2.2, 1.2) })
vp("Tip", BALL, Vector3.new(0.75, 0.75, 0.75), TEAL_HI, NEON, CFrame.new(0, 0, -3.45))
-- 3 claws swept back from the collar
for i = 0, 2 do
	local a = math.rad(i * 120 + 90)
	vp("Claw" .. i, W, Vector3.new(0.22, 1.6, 1.3), TEAL, NEON,
		CFrame.new(0, 0, -1.3) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.75, 0.55) * CFrame.Angles(math.rad(-55), 0, 0))
end
-- neon rim at the base of the head: makes the arrowhead read against bright sky
vp("HeadRim", B, Vector3.new(1, 1, 0.3), TEAL_HI, NEON, CFrame.new(0, 0, -1.5), { MESH_RING, Vector3.new(1.35, 1.35, 0.9) })
-- fletching at the tail
for i = 0, 2 do
	local a = math.rad(i * 120 + 30)
	vp("Fin" .. i, W, Vector3.new(0.12, 0.7, 1.1), TEAL, SMOOTH,
		CFrame.new(0, 0, 2.5) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.5, 0))
end
vp("TailRing", B, Vector3.new(0.9, 0.9, 0.3), GOLD, SMOOTH, CFrame.new(0, 0, 3.15), { MESH_RING, Vector3.new(0.55, 0.55, 0.7) })

local function att(name, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = root
	return a
end
att("ChainAttach", Vector3.new(0, 0, 3.3))
local tA = att("TrailA", Vector3.new(0, 0.9, -1.1))
local tB = att("TrailB", Vector3.new(0, -0.9, -1.1))
local tip = att("TipGlow", Vector3.new(0, 0, -3.45))

local tr = Instance.new("Trail")
tr.Name = "Trail"
tr.Attachment0, tr.Attachment1 = tA, tB
tr.Lifetime = 0.2
tr.MinLength = 0.05
tr.FaceCamera = true
tr.LightEmission = 1
tr.LightInfluence = 0
tr.Brightness = 2
tr.Color = CS(0, TEAL_HI, 0.4, TEAL, 1, DEEP)
tr.Transparency = NS(0, 0.15, 0.6, 0.6, 1, 1)
tr.WidthScale = NS(0, 1, 1, 0.1)
tr.Parent = root

local function pe(parent, name, props)
	local p = Instance.new("ParticleEmitter")
	p.Name = name
	p.LightInfluence = 0
	p.Enabled = false
	p.Rate = 0
	for k, v in props do (p :: any)[k] = v end
	p.Parent = parent
	return p
end
-- energy tip: soft glow locked to the tip + streak sparks shed backwards (on the local follower copy)
pe(tip, "Glow", {
	Enabled = true, Rate = 30, Texture = TEX.GLOW, LockedToPart = true, Lifetime = NumberRange.new(0.18, 0.26),
	Speed = NumberRange.new(0), Size = NS(0, 2.4, 1, 3.4), Transparency = NS(0, 0.35, 1, 1),
	Color = CS(0, TEAL_HI, 1, TEAL), LightEmission = 1, ZOffset = 0.5,
})
pe(tip, "Sparks", {
	Enabled = true, Rate = 45, Texture = TEX.SQUARE, EmissionDirection = Enum.NormalId.Back,
	Lifetime = NumberRange.new(0.14, 0.28), Speed = NumberRange.new(6, 16), SpreadAngle = Vector2.new(28, 28),
	Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NS(0, 0.16, 1, 0), Squash = NS(0, 2.2, 1, 1),
	Drag = 4, Color = CS(0, WHITE, 0.3, TEAL_HI, 1, TEAL), LightEmission = 1,
})
m.Parent = Cards

---------------------------------------------------------------------------------------------------
-- 2. Vfx.V3.Harpoon: burst templates (Attachment + emitters with Emit attribute) + sounds
---------------------------------------------------------------------------------------------------
local V3 = Vfx:FindFirstChild("V3")
if not V3 then
	V3 = Instance.new("Folder")
	V3.Name = "V3"
	V3.Parent = Vfx
end
local F = V3:FindFirstChild("Harpoon")
if F then F:Destroy() end
F = Instance.new("Folder")
F.Name = "Harpoon"
F:SetAttribute("Builder", "tools/vfx3_harpoon.luau")
F:SetAttribute("MeshRing", MESH_RING)
F:SetAttribute("MeshCone", MESH_CONE)
F.Parent = V3

local function tpl(name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = F
	return a
end
local function burst(parent, name, emit, props)
	local p = pe(parent, name, props)
	p:SetAttribute("Emit", emit)
	return p
end

-- muzzle (front = shot direction)
local mz = tpl("Muzzle")
burst(mz, "Sparks", 18, {
	Texture = TEX.SQUARE, EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.16, 0.34),
	Speed = NumberRange.new(35, 75), SpreadAngle = Vector2.new(20, 20), Drag = 7, Acceleration = Vector3.new(0, -25, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NS(0, 0.22, 1, 0), Squash = NS(0, 3, 1, 1),
	Color = CS(0, WHITE, 0.25, TEAL_HI, 1, TEAL), LightEmission = 1,
})
burst(mz, "Stars", 4, {
	Texture = TEX.STAR, EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.2, 0.32),
	Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(35, 35), Drag = 6, Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300), Size = NS(0, 1.1, 0.3, 1.4, 1, 0), Color = CS(0, WHITE, 1, TEAL_HI), LightEmission = 1,
})
burst(mz, "Smoke", 4, {
	Texture = TEX.SMOKE, EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.5, 0.8),
	Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(30, 30), Drag = 3, Acceleration = Vector3.new(0, 3, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	Size = NS(0, 1.2, 1, 3.6), Transparency = NS(0, 0.55, 1, 1), Color = CS(0, rgb(210, 225, 230), 1, rgb(150, 165, 175)),
	LightEmission = 0,
})

-- hook impact on a kart (front = back toward the shooter = reflected sparks)
local hit = tpl("Hit")
burst(hit, "Sparks", 30, {
	Texture = TEX.SQUARE, EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.2, 0.45),
	Speed = NumberRange.new(30, 80), SpreadAngle = Vector2.new(60, 60), Drag = 6, Acceleration = Vector3.new(0, -40, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NS(0, 0.3, 1, 0), Squash = NS(0, 3.2, 1, 1),
	Color = CS(0, WHITE, 0.2, TEAL_HI, 1, TEAL), LightEmission = 1,
})
burst(hit, "Stars", 6, {
	Texture = TEX.STAR, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(12, 26),
	SpreadAngle = Vector2.new(180, 180), Drag = 6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-360, 360),
	Size = NS(0, 1.6, 0.25, 2.2, 1, 0), Color = CS(0, WHITE, 1, TEAL_HI), LightEmission = 1,
})
burst(hit, "Shards", 6, {
	Texture = TEX.SQUARE, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 26),
	SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -70, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500, 500), Size = NS(0, 0.35, 1, 0.2),
	Color = CS(0, rgb(205, 215, 225), 1, rgb(120, 130, 145)), LightEmission = 0,
})
burst(hit, "Smoke", 5, {
	Texture = TEX.SMOKE, Lifetime = NumberRange.new(0.6, 1.0), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180),
	Drag = 3, Acceleration = Vector3.new(0, 4, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	Size = NS(0, 2, 1, 5), Transparency = NS(0, 0.5, 1, 1), Color = CS(0, rgb(215, 225, 230), 1, rgb(140, 150, 160)),
	LightEmission = 0,
})

-- victim yank: dust from the wheels + speed streaks toward the shooter (front)
local yank = tpl("Yank")
burst(yank, "Dust", 8, {
	Texture = TEX.SMOKE, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(60, 15),
	EmissionDirection = Enum.NormalId.Back, Drag = 4, Acceleration = Vector3.new(0, 3, 0), Rotation = NumberRange.new(0, 360),
	Size = NS(0, 1.6, 1, 4.4), Transparency = NS(0, 0.45, 1, 1), Color = CS(0, rgb(225, 215, 195), 1, rgb(170, 160, 145)),
	LightEmission = 0,
})
burst(yank, "Streaks", 10, {
	Texture = TEX.SQUARE, Lifetime = NumberRange.new(0.18, 0.3), Speed = NumberRange.new(40, 70), SpreadAngle = Vector2.new(12, 12),
	EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel,
	Size = NS(0, 0.18, 1, 0), Squash = NS(0, 5, 1, 2), Color = CS(0, WHITE, 1, TEAL_HI), Transparency = NS(0, 0.2, 1, 1),
	LightEmission = 1,
})

-- coins: gold burst where they leave the victim + glints where each one lands in the shooter
local cpop = tpl("CoinPop")
burst(cpop, "Gold", 14, {
	Texture = TEX.STAR, Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(50, 50),
	EmissionDirection = Enum.NormalId.Top, Drag = 5, Acceleration = Vector3.new(0, -20, 0), Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300), Size = NS(0, 0.9, 0.3, 1.2, 1, 0), Color = CS(0, GOLD_HI, 1, GOLD), LightEmission = 1,
})
local cland = tpl("CoinLand")
burst(cland, "Glint", 3, {
	Texture = TEX.STAR, Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(4, 10), SpreadAngle = Vector2.new(180, 180),
	Drag = 6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), Size = NS(0, 1.3, 1, 0),
	Color = CS(0, WHITE, 0.4, GOLD_HI, 1, GOLD), LightEmission = 1,
})

-- sounds (free ProSoundEffects library, Creator Store)
local sfx = Instance.new("Folder")
sfx.Name = "Sfx"
sfx.Parent = F
local function snd(name, id, vol, pitch)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 220
	s.Parent = sfx
end
snd("Shot", "rbxassetid://9114001369", 0.9, 1.15) -- Crossbow Fire 12: metallic spring + vibration
snd("Rattle", "rbxassetid://9113760226", 0.9, 1.2) -- Chain Movement 4: short chain rattle

return ("built Cards.Harpoon (%d parts) + Vfx.V3.Harpoon"):format(#m:GetDescendants())
