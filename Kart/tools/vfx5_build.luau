--!nonstrict
-- vfx5 builder (run in Edit via execute_luau): clones pack assets from ServerStorage._VfxLib into
-- ReplicatedStorage.Assets.Vfx.V5.{BowlingBall,SkyHammer}. Re-runnable (rebuilds both folders).
local E = game.ServerStorage._VfxLib.Euphoric_VFX_PACK
local AF = game.ServerStorage._VfxLib.AstricFox_Meshes_VFX["Meshes/VFX"]
local Vfx = game.ReplicatedStorage.Assets.Vfx
local V5 = Vfx:FindFirstChild("V5") or Instance.new("Folder")
V5.Name = "V5"
V5.Parent = Vfx

local rgb = Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function find(path)
	local cur = E
	for seg in string.gmatch(path, "[^/]+") do cur = cur:FindFirstChild(seg) or error("missing " .. path .. " at " .. seg) end
	return cur
end
local function em(path, emitter) -- path to pack Part, emitter name (first match)
	local p = find(path)
	for _, d in p:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == emitter then return d end
	end
	error("no emitter " .. emitter .. " in " .. path)
end
local function att(parent, name, attrs)
	local a = Instance.new("Attachment")
	a.Name = name
	for k, v in attrs or {} do a:SetAttribute(k, v) end
	a.Parent = parent
	return a
end
local function light(parent, colour, range, brightness, attrs)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = colour, range, brightness, false
	for k, v in attrs or {} do l:SetAttribute(k, v) end
	l.Parent = parent
	return l
end
local function model(parent, name, attrs)
	local m = Instance.new("Model")
	m.Name = name
	for k, v in attrs or {} do m:SetAttribute(k, v) end
	m.Parent = parent
	return m
end
-- clone an emitter into template attachment `a` with overrides
local function add(a, src, name, attrs, props)
	local e = src:Clone()
	for _, c in e:GetChildren() do c:Destroy() end
	for k in e:GetAttributes() do e:SetAttribute(k, nil) end
	e.Name = name
	e.Enabled = false
	e.LockedToPart = false
	for k, v in attrs or {} do e:SetAttribute(k, v) end
	e:SetAttribute("Src", src:GetFullName():gsub("^ServerStorage%._VfxLib%.", ""))
	for k, v in props or {} do e[k] = v end
	e.Parent = a
	return e
end
local function mesh(parent, src, name, attrs, props)
	local m = src:Clone()
	for _, c in m:GetChildren() do c:Destroy() end
	m.Name = name
	m.Anchored = true
	m.CanCollide, m.CanQuery, m.CanTouch = false, false, false
	m.CastShadow = false
	m:SetAttribute("Src", src:GetFullName():gsub("^ServerStorage%._VfxLib%.", ""))
	for k, v in props or {} do m[k] = v end
	for k, v in attrs or {} do m:SetAttribute(k, v) end
	m.Parent = parent
	return m
end
local function afMesh(name)
	for _, d in AF:GetDescendants() do
		if d:IsA("MeshPart") and d.Name == name then return d end
	end
	error("no AF mesh " .. name)
end

---------------------------------------------------------------------------------------------------
-- BowlingBall (violet card, gold only on STRIKE)
---------------------------------------------------------------------------------------------------
local V3 = Vector3.new
local VIO, LIL, DEEP, GOLD, WHITE = rgb(135, 70, 255), rgb(204, 173, 255), rgb(60, 20, 120), rgb(255, 204, 64), rgb(255, 255, 255)
local old = V5:FindFirstChild("BowlingBall"); if old then old:Destroy() end
local B = Instance.new("Folder"); B.Name = "BowlingBall"; B.Parent = V5

-- Roll: Ground attachment follows the contact point (code), continuous emitters; Trail spans 2 code attachments
local roll = model(B, "Roll")
local rg = att(roll, "Ground")
add(rg, em("vfx pack/Projectile", "Smoke"), "Smoke", nil, {
	Rate = 28, Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(70, 70),
	Size = NS({ { 0, 1.2 }, { 0.3, 2.6 }, { 1, 3.2 } }), Drag = 4, Acceleration = V3(0, 3, 0),
	Color = CS({ { 0, WHITE }, { 0.15, LIL }, { 0.5, VIO }, { 1, DEEP } }),
	Transparency = NS({ { 0, 0.4 }, { 0.2, 0.1 }, { 0.7, 0.4 }, { 1, 1 } }),
})
add(rg, em("Big/Explosion-01", "Specks1"), "Sparks", nil, {
	Rate = 22, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(12, 22), SpreadAngle = Vector2.new(35, 35),
	EmissionDirection = Enum.NormalId.Top, Drag = 6, Acceleration = V3(0, -25, 0),
	Size = NS({ { 0, 0 }, { 0.2, 0.45 }, { 1, 0 } }), Color = CS({ { 0, WHITE }, { 0.4, LIL }, { 1, VIO } }),
})
local tr = find("vfx pack/Projectile"):FindFirstChildWhichIsA("Trail", true):Clone()
tr.Name = "Trail"; tr.Attachment0 = nil; tr.Attachment1 = nil; tr.Enabled = false
tr.Lifetime = 0.32; tr.LightEmission = 1; tr.LightInfluence = 0
tr.Color = CS({ { 0, WHITE }, { 0.25, LIL }, { 1, VIO } })
tr.Transparency = NS({ { 0, 0.05 }, { 0.6, 0.45 }, { 1, 1 } })
tr:SetAttribute("Src", "Euphoric_VFX_PACK.vfx pack.Projectile.Trail")
tr.Parent = roll
-- RollHalo: played with parent = the ball (follows it)
local rh = model(B, "RollHalo")
local hh = att(rh, "Halo")
add(hh, em("vfx pack/Projectile", "Spark"), "Halo", nil, {
	Rate = 9, Lifetime = NumberRange.new(0.35, 0.45), LockedToPart = true, Size = NS({ { 0, 6.5 }, { 1, 7.5 } }),
	Color = CS({ { 0, LIL }, { 1, VIO } }), Transparency = NS({ { 0, 0.55 }, { 0.6, 0.65 }, { 1, 1 } }), LightEmission = 1,
})
light(hh, LIL, 12, 1.8, { Duration = 0 })
-- Bounce off a wall
local bo = model(B, "Bounce")
local ba = att(bo, "Hit")
add(ba, em("Anime/Slash-Impact-01", "SlashImpact1"), "Slash", { EmitCount = 1 }, {
	Orientation = Enum.ParticleOrientation.FacingCamera, Lifetime = NumberRange.new(0.3, 0.34), Speed = NumberRange.new(0, 0),
	Size = NS({ { 0, 4.5 }, { 1, 5.5 } }), Rotation = NumberRange.new(0, 360), Color = CS({ { 0, WHITE }, { 1, LIL } }), ZOffset = 2,
})
add(ba, em("Big/Explosion-01", "Specks1"), "Sparks", { EmitCount = 10 }, {
	Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(20, 35), Drag = 5, SpreadAngle = Vector2.new(60, 60),
	EmissionDirection = Enum.NormalId.Front, Size = NS({ { 0, 0 }, { 0.15, 0.5 }, { 1, 0 } }), Color = CS({ { 0, WHITE }, { 1, LIL } }),
})

-- Strike: one-shot, all timing on attributes
local st = model(B, "Strike", { PreviewHeight = 2 })
local sk = att(st, "Core", { Offset = V3(0, 0.5, 0) })
add(sk, em("Anime/Stars-01", "Light"), "Core", { EmitCount = 1 }, {
	Lifetime = NumberRange.new(0.12, 0.12), Size = NS({ { 0, 7 }, { 1, 9 } }), Color = CS({ { 0, LIL }, { 1, VIO } }),
	Transparency = NS({ { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }), LightEmission = 1, ZOffset = 3,
})
for i, n in { "Fire1", "Fire2", "Fire3" } do
	add(sk, em("Big/Explosion-01", n), "Blast" .. i, { EmitCount = 1, EmitDelay = (i - 1) * 0.02 }, {
		Lifetime = NumberRange.new(0.45, 0.55), Speed = NumberRange.new(4, 9), Drag = 6, Size = NS({ { 0, 7.5 }, { 1, 10 } }),
		Color = CS({ { 0, LIL }, { 0.35, VIO }, { 1, DEEP } }), LightEmission = 0.3, ZOffset = 1,
	})
end
add(sk, em("Anime/Slash-Impact-01", "SlashImpact1"), "Slash", { EmitCount = 2 }, {
	Orientation = Enum.ParticleOrientation.FacingCamera, Lifetime = NumberRange.new(0.32, 0.38), Speed = NumberRange.new(0, 0),
	Size = NS({ { 0, 10 }, { 1, 12 } }), Rotation = NumberRange.new(0, 360), Color = CS({ { 0, WHITE }, { 1, LIL } }), ZOffset = 2,
})
add(sk, em("Big/Explosion-01", "Specks1"), "Sparks", { EmitCount = 34, EmitDelay = 0.02 }, {
	Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(35, 60), Drag = 5, SpreadAngle = Vector2.new(75, 75),
	EmissionDirection = Enum.NormalId.Top, Size = NS({ { 0, 0 }, { 0.15, 0.8 }, { 1, 0 } }),
	Color = CS({ { 0, WHITE }, { 0.3, GOLD }, { 1, VIO } }), Acceleration = V3(0, -30, 0),
})
add(sk, em("Anime/Stars-01", "Stars"), "Stars", { EmitCount = 7, EmitDelay = 0.04 }, {
	Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(80, 80), Drag = 4,
	Size = NS({ { 0, 0 }, { 0.25, 2.2 }, { 1, 0 } }), Color = CS({ { 0, WHITE }, { 1, GOLD } }), LightEmission = 1,
	EmissionDirection = Enum.NormalId.Top, RotSpeed = NumberRange.new(-200, 200),
})
add(sk, em("Big/Explosion-01", "SmokeDark1"), "Smoke", { EmitCount = 6, EmitDelay = 0.08 }, {
	Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(8, 14), Drag = 4, Size = NS({ { 0, 4 }, { 0.3, 8 }, { 1, 9 } }),
	Color = CS({ { 0, rgb(120, 90, 170) }, { 1, rgb(40, 30, 60) } }), LightEmission = 0,
	Transparency = NS({ { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } }), SpreadAngle = Vector2.new(90, 90), EmissionDirection = Enum.NormalId.Top,
})
light(sk, LIL, 26, 2.5, { Duration = 0.5 })
local sg = att(st, "Ground", { Anchor = "Floor", Offset = V3(0, 0.15, 0) }) -- flat decals (VelocityPerpendicular)
add(sg, em("Big/Big-Crack-01", "Impact2"), "Scorch", { EmitCount = 1 }, {
	Lifetime = NumberRange.new(1.4, 1.4), Size = NS({ { 0, 13 }, { 1, 14 } }), Color = CS({ { 0, rgb(25, 10, 45) }, { 1, rgb(25, 10, 45) } }),
	Transparency = NS({ { 0, 1 }, { 0.04, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), EmissionDirection = Enum.NormalId.Top, ZOffset = 0,
})
add(sg, em("Big/Big-Crack-01", "Impact1"), "CrackGlow", { EmitCount = 1 }, {
	Lifetime = NumberRange.new(0.7, 0.7), Size = NS({ { 0, 8 }, { 1, 10 } }), Color = CS({ { 0, LIL }, { 0.2, VIO }, { 1, DEEP } }),
	Transparency = NS({ { 0, 1 }, { 0.05, 0 }, { 0.5, 0.2 }, { 1, 1 } }), EmissionDirection = Enum.NormalId.Top, ZOffset = 0.3,
})
add(sg, em("Big/Lighting-01", "Impact3"), "Ring", { EmitCount = 1 }, {
	Lifetime = NumberRange.new(0.4, 0.4), Size = NS({ { 0, 6 }, { 0.4, 18 }, { 1, 20 } }), Color = CS({ { 0, LIL }, { 1, VIO } }),
	Transparency = NS({ { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }), EmissionDirection = Enum.NormalId.Top, ZOffset = 0.5,
})
mesh(st, afMesh("Burst Shockwave"), "Shock", {
	Anchor = "Floor", Offset = V3(0, 0.4, 0), StartSize = V3(3, 0.8, 3), EndSize = V3(27, 2.2, 27), Duration = 0.42,
	StartTransparency = 0.3, EndTransparency = 1,
}, { Color = VIO, Material = Enum.Material.Neon })
mesh(st, afMesh("Ring Shockwave"), "HaloRing", {
	Offset = V3(0, 3.5, 0), StartSize = V3(4, 0.6, 4), EndSize = V3(17, 1.2, 17), Rise = 2.5, Spin = 90, Duration = 0.38,
	StartTransparency = 0.35, EndTransparency = 1,
}, { Color = LIL, Material = Enum.Material.Neon })

---------------------------------------------------------------------------------------------------
-- SkyHammer (red danger + gold divine strike). Sizes marked ScaleWithRadius are for diameter 1 (code × 2·radius).
---------------------------------------------------------------------------------------------------
local RED, GOLD2, GOLD_HI, EMBER = rgb(255, 60, 45), rgb(255, 200, 70), rgb(255, 238, 170), rgb(255, 110, 40)
old = V5:FindFirstChild("SkyHammer"); if old then old:Destroy() end
local S = Instance.new("Folder"); S.Name = "SkyHammer"; S.Parent = V5

local warn = model(S, "Warn", { PreviewScale = 18, PreviewDuration = 0.5 })
local wz = att(warn, "Zone", { Anchor = "Floor", Offset = V3(0, 0.2, 0), ScaleWithRadius = true })
add(wz, em("Anime/Portal-01", "PortalOutline"), "Rim", { EmitCount = 1, LifetimeFromParam = true, LifetimePad = 0.06 }, {
	EmissionDirection = Enum.NormalId.Top, Size = NS({ { 0, 1.2 }, { 1, 1.2 } }), Color = CS({ { 0, RED }, { 1, RED } }),
	Transparency = NS({ { 0, 1 }, { 0.12, 0 }, { 0.9, 0 }, { 1, 1 } }), RotSpeed = NumberRange.new(260, 260), ZOffset = 0.4,
})
add(wz, em("Anime/ForceField-01", "ForceField1"), "Fill", { EmitCount = 1, LifetimeFromParam = true, LifetimePad = 0.06 }, {
	EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Size = NS({ { 0, 1.1 }, { 1, 1.1 } }), Color = CS({ { 0, RED }, { 1, EMBER } }), LightEmission = 1,
	Transparency = NS({ { 0, 1 }, { 0.15, 0.55 }, { 0.85, 0.35 }, { 1, 1 } }), SpreadAngle = Vector2.new(0, 0), ZOffset = 0.2,
})
add(wz, em("Anime/Portal-01", "PortalSuck"), "Closing", { EmitCount = 1, LifetimeFromParam = true }, {
	EmissionDirection = Enum.NormalId.Top, Size = NS({ { 0, 1.25 }, { 1, 0.12 } }), Color = CS({ { 0, GOLD_HI }, { 1, GOLD2 } }),
	Transparency = NS({ { 0, 1 }, { 0.1, 0.1 }, { 0.9, 0 }, { 1, 1 } }), RotSpeed = NumberRange.new(-400, -400), ZOffset = 0.6,
})
light(wz, RED, 1, 3, { FadeIn = true, Duration = -1, ScaleWithRadius = true })
local wc = att(warn, "Charge", { Anchor = "Floor", Offset = V3(0, 16, 0) })
add(wc, em("Anime/Charge-01", "Energy1"), "Energy", { EmitDuration = -1 }, {
	Rate = 30, Lifetime = NumberRange.new(0.25, 0.3), Size = NS({ { 0, 7 }, { 1, 2 } }), Color = CS({ { 0, GOLD_HI }, { 1, RED } }),
})
add(wc, em("Big/Lighting-01", "Lighting1"), "Arcs", { EmitDuration = -1 }, {
	Rate = 10, Lifetime = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(4, 8), Size = NS({ { 0, 0 }, { 0.3, 5 }, { 1, 3 } }),
	Color = CS({ { 0, GOLD_HI }, { 1, GOLD2 } }), SpreadAngle = Vector2.new(180, 180),
})
mesh(warn, afMesh("Meshes/vfx 2 1"), "Beam", {
	Anchor = "Floor", Offset = V3(0, 23, 0), ScaleWithRadius = true, StartSize = V3(0.15, 46, 0.15), EndSize = V3(0.95, 46, 0.95),
	StartTransparency = 0.8, EndTransparency = 0.15, Duration = -1, FadeOut = 0.12,
}, { Color = RED, Material = Enum.Material.ForceField })

local slam = model(S, "Slam", { PreviewScale = 18 })
local sc = att(slam, "Core", { Anchor = "Floor", Offset = V3(0, 1.2, 0) })
add(sc, em("Anime/Stars-01", "Light"), "Core", { EmitCount = 1 }, {
	Lifetime = NumberRange.new(0.14, 0.14), Size = NS({ { 0, 11 }, { 1, 14 } }), Color = CS({ { 0, WHITE }, { 1, GOLD2 } }),
	Transparency = NS({ { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }), LightEmission = 1, ZOffset = 3,
})
add(sc, em("Big/Lighting-01", "Lighting1"), "Arcs", { EmitCount = 6 }, {
	Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(14, 26), Size = NS({ { 0, 0 }, { 0.3, 7 }, { 1, 4 } }),
	Color = CS({ { 0, GOLD_HI }, { 1, GOLD2 } }), SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top,
})
add(sc, em("Big/Big-Crack-01", "Ash1"), "Rubble", { EmitCount = 18 }, {
	Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(28, 45), SpreadAngle = Vector2.new(60, 60), Shape = Enum.ParticleEmitterShape.Box,
	EmissionDirection = Enum.NormalId.Top, Acceleration = V3(0, -80, 0), Drag = 1.5,
	Size = NS({ { 0, 0 }, { 0.15, 2.2 }, { 0.8, 1.6 }, { 1, 0 } }), Color = CS({ { 0, rgb(70, 50, 45) }, { 1, rgb(40, 30, 30) } }),
})
add(sc, em("Big/Big-Crack-01", "Fire1"), "Embers", { EmitCount = 18 }, {
	Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(30, 50), SpreadAngle = Vector2.new(65, 65),
	EmissionDirection = Enum.NormalId.Top, Acceleration = V3(0, -70, 0), Drag = 1.5, LightEmission = 0.6,
	Size = NS({ { 0, 0 }, { 0.15, 2 }, { 1, 0 } }), Color = CS({ { 0, GOLD_HI }, { 0.4, GOLD2 }, { 1, EMBER } }),
})
add(sc, em("Big/Explosion-01", "Specks1"), "Sparks", { EmitCount = 30 }, {
	Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(45, 75), Drag = 5, SpreadAngle = Vector2.new(75, 75),
	EmissionDirection = Enum.NormalId.Top, Size = NS({ { 0, 0 }, { 0.15, 0.9 }, { 1, 0 } }),
	Color = CS({ { 0, WHITE }, { 0.3, GOLD_HI }, { 1, GOLD2 } }), Acceleration = V3(0, -40, 0),
})
add(sc, em("Big/Explosion-01", "SmokeDark1"), "Dust", { EmitCount = 8, EmitDelay = 0.04 }, {
	Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(18, 28), Drag = 5, SpreadAngle = Vector2.new(85, 5),
	EmissionDirection = Enum.NormalId.Top, Size = NS({ { 0, 4 }, { 0.3, 7 }, { 1, 9 } }),
	Color = CS({ { 0, rgb(120, 100, 90) }, { 1, rgb(70, 58, 55) } }), LightEmission = 0,
	Transparency = NS({ { 0, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }),
})
light(sc, GOLD2, 34, 3.5, { Duration = 0.45 })
local sb = att(slam, "Bolt", { Anchor = "Floor", Offset = V3(0, 14, 0) })
add(sb, em("Big/Lighting-01", "Lightning"), "Bolt", { EmitCount = 2 }, {
	Lifetime = NumberRange.new(0.4, 0.45), Size = NS({ { 0, 30 }, { 1, 30 } }), Color = CS({ { 0, GOLD_HI }, { 1, GOLD_HI } }),
	LightEmission = 1, Transparency = NS({ { 0, 0 }, { 0.7, 0 }, { 1, 1 } }), ZOffset = 2,
})
local sgr = att(slam, "Ground", { Anchor = "Floor", Offset = V3(0, 0.15, 0), ScaleWithRadius = true })
add(sgr, em("Big/Lighting-01", "Impact1"), "Flash", { EmitCount = 1 }, {
	EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.25, 0.25), Size = NS({ { 0, 0.7 }, { 1, 1.1 } }),
	Color = CS({ { 0, GOLD2 }, { 1, RED } }), Transparency = NS({ { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } }), ZOffset = 0.6,
})
add(sgr, em("Big/Lighting-01", "Impact3"), "Ring", { EmitCount = 1 }, {
	EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.45, 0.45), Size = NS({ { 0, 0.6 }, { 0.4, 1.8 }, { 1, 2.1 } }),
	Color = CS({ { 0, WHITE }, { 1, GOLD2 } }), Transparency = NS({ { 0, 0 }, { 0.5, 0.15 }, { 1, 1 } }), ZOffset = 0.5,
})
add(sgr, em("Big/Big-Crack-01", "Impact2"), "Cracks", { EmitCount = 1 }, {
	EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(1.8, 1.8), Size = NS({ { 0, 1.15 }, { 1, 1.2 } }),
	Color = CS({ { 0, rgb(20, 10, 10) }, { 1, rgb(20, 10, 10) } }), Transparency = NS({ { 0, 1 }, { 0.03, 0 }, { 0.7, 0.2 }, { 1, 1 } }), ZOffset = 0,
})
add(sgr, em("Big/Big-Crack-01", "Impact1"), "CrackGlow", { EmitCount = 1 }, {
	EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(1.1, 1.1), Size = NS({ { 0, 0.85 }, { 1, 0.95 } }),
	Color = CS({ { 0, GOLD_HI }, { 0.3, EMBER }, { 1, RED } }), Transparency = NS({ { 0, 1 }, { 0.04, 0 }, { 0.5, 0.25 }, { 1, 1 } }), ZOffset = 0.3,
})
add(sgr, em("Big/Tornado-01", "Windspin1"), "Wind", { EmitCount = 2 }, {
	EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.5, 0.6), Speed = NumberRange.new(0, 0),
	Size = NS({ { 0, 0.4 }, { 1, 1.9 } }), Color = CS({ { 0, rgb(255, 245, 220) }, { 1, rgb(255, 245, 220) } }),
	Transparency = NS({ { 0, 0.1 }, { 0.6, 0.5 }, { 1, 1 } }), LightEmission = 0.5, ZOffset = 0.4,
})
mesh(slam, afMesh("Meshes/twist 4"), "Pillar", {
	Anchor = "Floor", Offset = V3(0, 20, 0), ScaleWithRadius = true, StartSize = V3(0.8, 40, 0.8), EndSize = V3(0.15, 48, 0.15),
	Rise = 4, Spin = 140, Duration = 0.45, StartTransparency = 0.2, EndTransparency = 1,
}, { Color = rgb(255, 170, 40), Material = Enum.Material.Neon })
mesh(slam, afMesh("Burst Shockwave"), "Shock", {
	Anchor = "Floor", Offset = V3(0, 0.5, 0), ScaleWithRadius = true, StartSize = V3(0.3, 1, 0.3), EndSize = V3(1.7, 3, 1.7),
	Duration = 0.45, StartTransparency = 0.1, EndTransparency = 1,
}, { Color = GOLD2, Material = Enum.Material.Neon })

-- preview pads on the lead's stage (_VfxLibStage): FxTemplate.preview(card, event) plays there
local stage = workspace:FindFirstChild("_VfxLibStage")
if stage then
	for i, name in { "BowlingBall_Strike", "SkyHammer_Warn", "SkyHammer_Slam", "BowlingBall_Bounce" } do
		local o = stage:FindFirstChild("V5_" .. name); if o then o:Destroy() end
		local p = Instance.new("Part")
		p.Name = "V5_" .. name
		p.Anchored = true
		p.Size = V3(30, 1, 30)
		p.Position = V3(7960 + (i - 1) * 40, -0.5, 200)
		p.Material = Enum.Material.Concrete
		p.Color = rgb(70, 74, 84)
		p:SetAttribute("Preview", 'require(game.ReplicatedStorage.Shared.FxTemplate).preview("' .. name:gsub("_", '", "') .. '")')
		p.Parent = stage
	end
end

local n = 0
for _, d in V5:GetDescendants() do if d:IsA("ParticleEmitter") or d:IsA("MeshPart") or d:IsA("Trail") then n += 1 end end
return "V5 built: " .. n .. " items"
