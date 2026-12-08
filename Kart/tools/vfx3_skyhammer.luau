-- Edit-time builder, VFX v3 Sky Hammer (owner: vfx agent N=3). Run via MCP execute_luau in Edit. Re-runnable.
-- Builds ONLY:
--   ReplicatedStorage.Assets.Cards.SkyHammer    — the divine stone-and-gold mallet (replaces the v2 model).
--   ReplicatedStorage.Assets.Vfx.V3.SkyHammer   — particle templates (Attachments, Emit attribute = burst count).
-- Model layout: PrimaryPart "Root" = head centre (invisible, 15x9x9). Head long axis = X, handle goes up +Y.
-- Root attribute SwingY = swing pivot above Root (on the handle), HalfH = head half height (contact).
local RS = game:GetService("ReplicatedStorage")
local Assets = RS.Assets
local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local RED = rgb(255, 60, 45) -- CARD_COL.SkyHammer
local GOLD = rgb(255, 200, 70)
local GOLD_D = rgb(214, 150, 40)
local STONE = rgb(176, 178, 196)
local STONE_D = rgb(120, 122, 146)
local T = {
	SPARK = "rbxasset://textures/particles/sparkles_main.dds",
	SMOKE = "rbxasset://textures/particles/smoke_main.dds",
	GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds",
	STAR = "rbxassetid://75774547395433",
	RING = "rbxassetid://1578101572",
	SQUARE = "rbxassetid://241685484",
}
local BLOCK, CYL, BALL = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
local NEON, SMOOTH, METAL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal

---------------------------------------------------------------------------------------------------
-- 1. Model
---------------------------------------------------------------------------------------------------
local Cards = Assets:FindFirstChild("Cards")
local old = Cards:FindFirstChild("SkyHammer")
if old then old:Destroy() end
local m = Instance.new("Model")
m.Name = "SkyHammer"
m:SetAttribute("Card", "SkyHammer")
local root = Instance.new("Part")
root.Name = "Root"
root.Size = Vector3.new(15, 9, 9)
root.Transparency = 1
root.CanCollide, root.CanQuery, root.CanTouch = false, true, true
root.CastShadow = false
root.CFrame = CFrame.new()
root.Parent = m
m.PrimaryPart = root
root:SetAttribute("SwingY", 11)
root:SetAttribute("HalfH", 4.5)

local function vp(name, shape, size, colour, material, cf, props)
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
	if props then for k, v in props do (p :: any)[k] = v end end
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	return p
end
local R45 = CFrame.Angles(math.rad(45), 0, 0)
local UPCYL = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y
-- head: octagonal stone prism (two crossed blocks), 13 long
vp("Head", BLOCK, Vector3.new(12.4, 9, 9), STONE, SMOOTH, CFrame.new())
vp("Head45", BLOCK, Vector3.new(12.4, 9, 9), STONE_D, SMOOTH, R45)
-- gold strike caps on both ends (octagon) + red neon rune core on the face
for _, s in { -1, 1 } do
	vp("Cap" .. s, BLOCK, Vector3.new(1.6, 9.8, 9.8), GOLD, METAL, CFrame.new(s * 6.8, 0, 0), { Reflectance = 0.05 })
	vp("Cap45" .. s, BLOCK, Vector3.new(1.6, 9.8, 9.8), GOLD_D, METAL, CFrame.new(s * 6.8, 0, 0) * R45)
	vp("Face" .. s, CYL, Vector3.new(0.3, 5.4, 5.4), RED, NEON, CFrame.new(s * 7.65, 0, 0))
	vp("FaceCore" .. s, CYL, Vector3.new(0.4, 2.6, 2.6), rgb(255, 235, 200), NEON, CFrame.new(s * 7.7, 0, 0))
	-- inner gold bands
	vp("Band" .. s, BLOCK, Vector3.new(0.8, 9.4, 9.4), GOLD_D, METAL, CFrame.new(s * 3.6, 0, 0))
	vp("Band45" .. s, BLOCK, Vector3.new(0.8, 9.4, 9.4), GOLD, METAL, CFrame.new(s * 3.6, 0, 0) * R45)
end
-- glowing rune strip on both broad sides: a lightning glyph (3 neon bars) — the card hue
for _, z in { -1, 1 } do
	local f = CFrame.new(0, 0, z * 4.52)
	vp("RuneA" .. z, BLOCK, Vector3.new(0.7, 4.2, 0.12), RED, NEON, f * CFrame.new(-0.6, 1.1, 0) * CFrame.Angles(0, 0, math.rad(-28)))
	vp("RuneB" .. z, BLOCK, Vector3.new(2.2, 0.7, 0.12), RED, NEON, f * CFrame.new(0, 0, 0))
	vp("RuneC" .. z, BLOCK, Vector3.new(0.7, 4.2, 0.12), RED, NEON, f * CFrame.new(0.6, -1.1, 0) * CFrame.Angles(0, 0, math.rad(-28)))
end
-- neck collar where the handle enters
vp("Collar", CYL, Vector3.new(1.6, 4.2, 4.2), GOLD, METAL, CFrame.new(0, 5, 0) * UPCYL)
-- handle: dark stone shaft, gold rings, red wrapped grip, gold pommel with a red gem
vp("Handle", CYL, Vector3.new(17, 2.2, 2.2), rgb(70, 64, 86), SMOOTH, CFrame.new(0, 13.5, 0) * UPCYL)
for i, y in { 8.5, 12.5, 16.5 } do
	vp("Ring" .. i, CYL, Vector3.new(0.6, 2.7, 2.7), GOLD, METAL, CFrame.new(0, y, 0) * UPCYL)
end
vp("Grip", CYL, Vector3.new(4, 2.6, 2.6), rgb(170, 35, 30), SMOOTH, CFrame.new(0, 19.6, 0) * UPCYL)
vp("Pommel", BALL, Vector3.new(3.4, 3.4, 3.4), GOLD, METAL, CFrame.new(0, 23, 0))
vp("Gem", BALL, Vector3.new(1.7, 1.7, 1.7), RED, NEON, CFrame.new(0, 23, -1.25))
-- divine aura shell (Fx pulses its transparency)
vp("Aura", BLOCK, Vector3.new(16.6, 10.6, 10.6), GOLD, Enum.Material.ForceField, CFrame.new(), { Transparency = 0.2 })
local bottom = Instance.new("Attachment")
bottom.Name = "Bottom"
bottom.Position = Vector3.new(0, -4.5, 0)
bottom.Parent = root
m.Parent = Cards

---------------------------------------------------------------------------------------------------
-- 2. Particle templates
---------------------------------------------------------------------------------------------------
local Vfx = Assets.Vfx
local V3 = Vfx:FindFirstChild("V3")
if not V3 then
	V3 = Instance.new("Folder")
	V3.Name = "V3"
	V3.Parent = Vfx
end
local F = V3:FindFirstChild("SkyHammer")
if F then F:Destroy() end
F = Instance.new("Folder")
F.Name = "SkyHammer"

local function NS(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function CS(...)
	local a = { ... }
	if #a == 1 then return ColorSequence.new(a[1]) end
	if typeof(a[1]) == "Color3" then return ColorSequence.new(a[1], a[2]) end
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
local function tmpl(name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = F
	return a
end
local HOT = CS(0, WHITE, 0.25, rgb(255, 230, 140), 0.7, GOLD, 1, RED)

-- Slam: ground-level burst (all counts at radius 9; Fx scales density with radius)
do
	local a = tmpl("Slam")
	pe(a, "Core", 1, { Texture = T.GLOW, Lifetime = NumberRange.new(0.16), Speed = NumberRange.new(0), Size = NS(0, 10, 0.35, 30, 1, 34),
		Transparency = NS(0, 0, 0.5, 0.2, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 4, ZOffset = 5 })
	pe(a, "Shock", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.38), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 6, 0.35, 30, 1, 38), Transparency = NS(0, 0, 0.55, 0.25, 1, 1),
		Color = CS(0, WHITE, 0.4, rgb(255, 225, 130), 1, GOLD), LightEmission = 1, Brightness = 3, ZOffset = 1 })
	pe(a, "Shock2", 1, { Texture = T.RING, Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0.01), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = NS(0, 4, 0.4, 34, 1, 46), Transparency = NS(0, 0.1, 0.6, 0.45, 1, 1),
		Color = CS(0, rgb(255, 160, 120), 0.3, RED, 1, rgb(140, 20, 20)), LightEmission = 0.8, Brightness = 2 })
	pe(a, "Sparks", 34, { Texture = T.SPARK, Lifetime = NumberRange.new(0.35, 0.75), Speed = NumberRange.new(45, 85), SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top, Drag = 3.5, Acceleration = Vector3.new(0, -70, 0), Size = NS(0, 1.1, 0.6, 0.6, 1, 0),
		Transparency = NS(0, 0, 0.8, 0.2, 1, 1), Color = HOT, LightEmission = 1, Brightness = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, -1.5, 1, -0.5) })
	pe(a, "Glints", 6, { Texture = T.STAR, Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 4, Size = NS(0, 1, 0.25, 4.5, 1, 0), Color = CS(WHITE, GOLD),
		LightEmission = 1, Brightness = 3, Rotation = NumberRange.new(0, 90), RotSpeed = NumberRange.new(-200, 200), ZOffset = 2 })
	pe(a, "Puff", 10, { Texture = T.SMOKE, Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Drag = 2.5, Acceleration = Vector3.new(0, 2, 0), Size = NS(0, 5, 0.4, 9, 1, 11),
		Transparency = NS(0, 0.3, 0.5, 0.55, 1, 1), Color = CS(rgb(238, 228, 214), rgb(196, 186, 176)), LightInfluence = 0.7,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30) })
end
-- Dust ring: emitter on a flat cylinder part, radial outward (Fx sizes the part to the radius)
do
	local p = Instance.new("Part")
	p.Name = "DustRing"
	p.Shape = CYL
	p.Size = Vector3.new(0.4, 6, 6)
	p.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- axis up
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Transparency = 1
	p.CastShadow = false
	p.Parent = F
	pe(p, "Dust", 26, { Texture = T.SMOKE, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(38, 55),
		Drag = 5, Acceleration = Vector3.new(0, 4, 0), Size = NS(0, 2.5, 0.3, 5.5, 1, 8), Transparency = NS(0, 0.1, 0.55, 0.45, 1, 1),
		Color = CS(rgb(240, 230, 215), rgb(200, 188, 175)), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) })
end
-- Seal motes: golden sparkles rising out of the runes while the seal is open (Rate driven by Fx)
do
	local p = Instance.new("Part")
	p.Name = "SealMotes"
	p.Shape = CYL
	p.Size = Vector3.new(0.2, 16, 16)
	p.CFrame = CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Transparency = 1
	p.CastShadow = false
	p.Parent = F
	pe(p, "Motes", 0, { Texture = T.SPARK, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, Rate = 50, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 30, 0), Size = NS(0, 0.7, 0.5, 0.5, 1, 0), Transparency = NS(0, 0, 0.7, 0.2, 1, 1),
		Color = CS(WHITE, GOLD), LightEmission = 1, Brightness = 2 })
end
-- Hammer dissolve: gold motes peeling off the head as it leaves (burst on the Root)
do
	local a = tmpl("Dissolve")
	pe(a, "Motes", 20, { Texture = T.SPARK, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 180),
		Drag = 2, Acceleration = Vector3.new(0, 18, 0), Size = NS(0, 1.2, 1, 0), Transparency = NS(0, 0, 1, 0.6), Color = CS(WHITE, GOLD),
		LightEmission = 1, Brightness = 2 })
end
-- Lightning spark at a bolt tip
do
	local a = tmpl("Zap")
	pe(a, "Sparks", 6, { Texture = T.SPARK, Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(20, 40), SpreadAngle = Vector2.new(180, 180),
		Drag = 5, Size = NS(0, 0.8, 1, 0), Color = CS(WHITE, rgb(255, 235, 150)), LightEmission = 1, Brightness = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel })
end
F.Parent = V3

local n, e = 0, 0
for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
for _, d in F:GetDescendants() do if d:IsA("ParticleEmitter") then e += 1 end end
return ("SkyHammer model %d parts, ext %s; V3.SkyHammer %d templates, %d emitters"):format(n, tostring(m:GetExtentsSize()), #F:GetChildren(), e)
