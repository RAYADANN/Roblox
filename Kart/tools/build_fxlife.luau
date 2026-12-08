-- Edit-time builder for workspace.Arena.FxLife (owner: vfx, agreed with lead). Re-runnable.
-- Contains: lava smoke/embers over every Hazard part, 4 confetti cannons on stand ends, empty Flags folder
-- (waving flag cloth is generated on the client by Fx at runtime).
local CS = game:GetService("CollectionService")
local Vfx = game.ReplicatedStorage.Assets.Vfx
local arena = workspace.Arena
local old = arena:FindFirstChild("FxLife")
if old then old:Destroy() end
local life = Instance.new("Folder")
life.Name = "FxLife"

local rgb = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds"
local function NS(...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function studs(p: BasePart)
	for _, f in Enum.NormalId:GetEnumItems() do
		local n = f.Name .. "Surface"
		;(p :: any)[n] = Enum.SurfaceType.Studs
	end
end
local function fxPart(name, cf, size, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- Lava -------------------------------------------------------------------------------------------
local lavaF = Instance.new("Folder")
lavaF.Name = "Lava"
lavaF.Parent = life
for i, h in CS:GetTagged("Hazard") do
	if h:IsA("BasePart") and h:IsDescendantOf(arena) then
		local top = h.CFrame * CFrame.new(0, h.Size.Y * 0.5 + 0.2, 0)
		local p = fxPart("LavaFx" .. i, top, Vector3.new(h.Size.X * 0.9, 0.2, h.Size.Z * 0.9), lavaF)
		local e = Instance.new("ParticleEmitter")
		e.Name = "Heat"
		e.Texture = SMOKE
		e.Rate = 3
		e.Lifetime = NumberRange.new(1.8, 2.6)
		e.Speed = NumberRange.new(3, 5)
		e.Acceleration = Vector3.new(0, 1.5, 0)
		e.Size = NS(0, 2, 1, 6)
		e.Transparency = NS(0, 1, 0.2, 0.55, 1, 1)
		e.Color = ColorSequence.new(rgb(255, 140, 60), rgb(120, 100, 95))
		e.LightInfluence = 0.4
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-20, 20)
		e.Parent = p
		local em = Instance.new("ParticleEmitter")
		em.Name = "Embers"
		em.Texture = SPARK
		em.Rate = 7
		em.Lifetime = NumberRange.new(1, 1.6)
		em.Speed = NumberRange.new(4, 8)
		em.SpreadAngle = Vector2.new(20, 20)
		em.Acceleration = Vector3.new(0, 2, 0)
		em.Size = NS(0, 0.35, 1, 0)
		em.Transparency = NS(0, 0, 0.7, 0.2, 1, 1)
		em.Color = ColorSequence.new(rgb(255, 230, 120), rgb(255, 90, 20))
		em.LightEmission = 1
		em.LightInfluence = 0
		em.Brightness = 3
		em.Parent = p
		local b = Instance.new("ParticleEmitter")
		b.Name = "Blip"
		b.Texture = GLOW
		b.Rate = 2
		b.Lifetime = NumberRange.new(0.35, 0.5)
		b.Speed = NumberRange.new(0)
		b.Size = NS(0, 0.5, 0.4, 2.2, 1, 0)
		b.Transparency = NS(0, 0.2, 1, 1)
		b.Color = ColorSequence.new(rgb(255, 200, 80))
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Parent = p
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 120, 40)
		l.Range = 16
		l.Brightness = 1.4
		l.Shadows = false
		l.Parent = p
	end
end

-- Confetti cannons --------------------------------------------------------------------------------
local cannons = Instance.new("Folder")
cannons.Name = "ConfettiCannons"
cannons.Parent = life
local spots = { Vector3.new(-111, 30, -144), Vector3.new(111, 30, -144), Vector3.new(-111, 30, 144), Vector3.new(111, 30, 144) }
for i, pos in spots do
	local m = Instance.new("Model")
	m.Name = "Cannon" .. i
	local flat = Vector3.new(-pos.X, 0, -pos.Z).Unit
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(3, 1.2, 3)
	base.CFrame = CFrame.lookAt(pos + Vector3.new(0, 0.6, 0), pos + Vector3.new(0, 0.6, 0) + flat)
	base.Color = rgb(40, 70, 170)
	base.Material = Enum.Material.Plastic
	studs(base)
	base.Anchored = true
	base.Parent = m
	local pivot = pos + Vector3.new(0, 2.4, 0)
	local aim = CFrame.lookAt(pivot, pivot + (flat + Vector3.new(0, 1.1, 0)).Unit)
	local barrel = Instance.new("Part")
	barrel.Name = "Barrel"
	barrel.Size = Vector3.new(1.6, 1.6, 3.6)
	barrel.CFrame = aim * CFrame.new(0, 0, -0.8)
	barrel.Color = rgb(255, 205, 40)
	barrel.Material = Enum.Material.Plastic
	studs(barrel)
	barrel.Anchored = true
	barrel.Parent = m
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Size = Vector3.new(2, 2, 0.6)
	ring.CFrame = aim * CFrame.new(0, 0, -2.5)
	ring.Color = rgb(230, 50, 60)
	ring.Material = Enum.Material.Plastic
	studs(ring)
	ring.Anchored = true
	ring.Parent = m
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	-- Top (+Y) of the attachment points along the barrel: emitters use EmissionDirection Top
	muzzle.CFrame = CFrame.new(0, 0, -1.2) * CFrame.Angles(-math.pi / 2, 0, 0)
	muzzle.Parent = ring
	for _, e in Vfx.VictoryConfetti:GetChildren() do
		e:Clone().Parent = muzzle
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	m.PrimaryPart = base
	m.Parent = cannons
end

local flags = Instance.new("Folder")
flags.Name = "Flags"
flags.Parent = life

life.Parent = arena
local n = 0
for _, d in life:GetDescendants() do if d:IsA("ParticleEmitter") then n += 1 end end
return "FxLife built: lava " .. #lavaF:GetChildren() .. ", cannons " .. #cannons:GetChildren() .. ", emitters " .. n
