-- vfx combat v1: сборка шаблонов ReplicatedStorage.Assets.Vfx.Combat (+ KnifeTrail). Запуск через execute_luau (Edit).
local RS = game:GetService("ReplicatedStorage")
local T = {
	Glow = "rbxassetid://102671505536522", BeamHalo = "rbxassetid://106636174746562", BeamCore = "rbxassetid://118753531202102",
	Star4 = "rbxassetid://91593539256782", Spark = "rbxassetid://70516842399811", Crescent = "rbxassetid://123838130544335",
	Wisp = "rbxassetid://115727831461669", Ring = "rbxassetid://130334475672655",
	Chunk = "rbxassetid://118756894846378", Splinter = "rbxassetid://99718536931538", Puff = "rbxassetid://107036978340305",
	HitBurst = "rbxassetid://86818848189665", Shard = "rbxassetid://121947818927826", Lines = "rbxassetid://81758335204432",
}
local C = Color3.fromRGB
local function NS(t) if type(t) == "number" then return NumberSequence.new(t) end local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) if typeof(t) == "Color3" then return ColorSequence.new(t) end local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end

local assets = RS:FindFirstChild("Assets") or Instance.new("Folder", RS); assets.Name = "Assets"
local vfx = assets:FindFirstChild("Vfx") or Instance.new("Folder", assets); vfx.Name = "Vfx"
local old = vfx:FindFirstChild("Combat")
if old then
	local arch = vfx:FindFirstChild("_old") or Instance.new("Folder", vfx); arch.Name = "_old"
	old.Name = "Combat_prev_" .. os.time(); old.Parent = arch
end
local root = Instance.new("Folder"); root.Name = "Combat"

local function holder(name, life, size)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Size = size or Vector3.new(0.2, 0.2, 0.2); p.CastShadow = false; p:SetAttribute("Life", life); p.Parent = root
	return p
end
local function att(parent, name, pos)
	local a = Instance.new("Attachment"); a.Name = name; a.Position = pos or Vector3.zero; a.Parent = parent; return a
end
-- e(parent, name, texture, props, count, delay)
local function e(parent, name, tex, props, count, delay)
	local pe = Instance.new("ParticleEmitter"); pe.Name = name; pe.Texture = tex; pe.Enabled = false; pe.Rate = 0
	pe.LightInfluence = 0; pe.EmissionDirection = Enum.NormalId.Top
	for k, v in props do pe[k] = v end
	pe:SetAttribute("EmitCount", count); if delay then pe:SetAttribute("EmitDelay", delay) end
	pe.Parent = parent; return pe
end
local function light(parent, color, b, range, life)
	local l = Instance.new("PointLight"); l.Color = color; l.Brightness = b; l.Range = range; l.Enabled = false; l.Shadows = false
	l:SetAttribute("Life", life); l:SetAttribute("BaseBrightness", b); l.Parent = parent; return l
end
local function ring(parent, color, s0, s1, life, tr0, le, delay)
	return e(parent, "Ring", T.Ring, { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NR(0.05), SpreadAngle = Vector2.zero,
		Size = NS({ { 0, s0 }, { 0.35, s1 * 0.8 }, { 1, s1 } }), Transparency = NS({ { 0, tr0 }, { 0.5, tr0 + (1 - tr0) * 0.4 }, { 1, 1 } }),
		Lifetime = NR(life), Color = CS(color), LightEmission = le, Drag = 0, ZOffset = 0.2 }, 1, delay)
end

---------------------------------------------------------------- 1. Бросок
local function release(name, k)
	local h = holder(name, 0.4)
	e(h, "Flash", T.Glow, { Size = NS({ { 0, 0.05 * k }, { 0.15, 0.2 * k }, { 1, 0 } }), Transparency = NS({ { 0, 0.15 }, { 1, 1 } }), Lifetime = NR(0.07),
		Speed = NR(0), Color = CS({ { 0, C(255, 255, 255) }, { 1, C(180, 225, 255) } }), LightEmission = 1, Brightness = 2, LockedToPart = true }, 1)
	e(h, "Lines", T.Lines, { Size = NS({ { 0, 0.1 * k }, { 1, 0.26 * k } }), Transparency = NS({ { 0, 0.35 }, { 1, 1 } }), Lifetime = NR(0.08),
		Speed = NR(0), Rotation = NR(0, 360), Color = CS(C(225, 240, 255)), LightEmission = 1, LockedToPart = true }, 1)
	e(h, "Cut", T.Crescent, { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NR(2.5 * k), SpreadAngle = Vector2.new(5, 5),
		Size = NS({ { 0, 0.08 * k }, { 1, 0.3 * k } }), Transparency = NS({ { 0, 0.45 }, { 1, 1 } }), Lifetime = NR(0.09), Rotation = NR(0, 360),
		Color = CS(C(210, 235, 255)), LightEmission = 1, Drag = 8 }, 1)
	e(h, "Sparks", T.Spark, { Orientation = Enum.ParticleOrientation.VelocityParallel, Speed = NR(3 * k, 6 * k), SpreadAngle = Vector2.new(28, 28),
		Size = NS({ { 0, 0.035 * k }, { 1, 0 } }), Lifetime = NR(0.06, 0.11), Color = CS({ { 0, C(255, 255, 255) }, { 1, C(150, 215, 255) } }),
		LightEmission = 1, Drag = 6 }, 3)
end
release("ThrowRelease_FP", 1)
release("ThrowRelease", 3.5)

---------------------------------------------------------------- 2. Удар в поверхность (Top = нормаль)
local function flash(h, color, size, life, b)
	e(h, "Flash", T.Glow, { Size = NS({ { 0, size * 0.5 }, { 0.2, size }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(life),
		Speed = NR(0), Color = CS(color), LightEmission = 1, Brightness = b or 2, ZOffset = 0.3 }, 1)
end
local function puff(h, color, n, s0, s1, life, sp, tr0)
	e(h, "Dust", T.Puff, { Size = NS({ { 0, s0 }, { 0.3, s1 * 0.75 }, { 1, s1 } }), Transparency = NS({ { 0, tr0 or 0.15 }, { 0.6, 0.55 }, { 1, 1 } }),
		Lifetime = NR(life * 0.7, life), Speed = NR(sp * 0.5, sp), SpreadAngle = Vector2.new(45, 45), Drag = 4, Rotation = NR(0, 360), RotSpeed = NR(-50, 50),
		Color = CS(color), LightEmission = 0, LightInfluence = 0.75, Acceleration = Vector3.new(0, 1.5, 0) }, n)
end
local function chunks(h, tex, color, n, size, sp, life, parallel)
	e(h, "Debris", tex, { Orientation = if parallel then Enum.ParticleOrientation.VelocityParallel else Enum.ParticleOrientation.FacingCamera,
		Size = NS({ { 0, size, size * 0.35 }, { 0.75, size * 0.85, size * 0.3 }, { 1, 0 } }), Lifetime = NR(life * 0.7, life),
		Speed = NR(sp * 0.65, sp), SpreadAngle = Vector2.new(50, 50), Drag = 1, Rotation = NR(0, 360), RotSpeed = NR(-420, 420),
		Acceleration = Vector3.new(0, -60, 0), Color = CS(color), LightEmission = 0, LightInfluence = 0.8 }, n)
end

do -- металл: вспышка, звезда, искры веером, кольцо, свет
	local h = holder("Impact_Metal", 0.8)
	flash(h, C(255, 244, 210), 1.1, 0.07, 3)
	e(h, "Star", T.Star4, { Size = NS({ { 0, 0 }, { 0.15, 1.0 }, { 1, 0 } }), Lifetime = NR(0.1), Speed = NR(0), Rotation = NR(-20, 20),
		Color = CS(C(255, 250, 225)), LightEmission = 1, Brightness = 2, ZOffset = 0.4 }, 1)
	e(h, "Sparks", T.Spark, { Orientation = Enum.ParticleOrientation.VelocityParallel, Speed = NR(22, 40), SpreadAngle = Vector2.new(55, 55),
		Size = NS({ { 0, 0.13, 0.04 }, { 0.6, 0.08 }, { 1, 0 } }), Lifetime = NR(0.14, 0.34), Drag = 5, Acceleration = Vector3.new(0, -45, 0),
		Color = CS({ { 0, C(255, 255, 235) }, { 0.35, C(255, 200, 90) }, { 1, C(255, 110, 30) } }), LightEmission = 1, Brightness = 2 }, 14)
	ring(h, C(255, 235, 190), 0.1, 1.5, 0.16, 0.15, 1)
	light(h, C(255, 210, 140), 4, 8, 0.12)
end
do -- бетон / камень: пыль клубами + крошка + серое кольцо
	local h = holder("Impact_Concrete", 1.2)
	flash(h, C(240, 238, 230), 0.55, 0.05, 1)
	puff(h, { { 0, C(205, 200, 190) }, { 1, C(150, 146, 140) } }, 5, 0.3, 1.7, 0.75, 7)
	chunks(h, T.Chunk, { { 0, C(170, 165, 158) }, { 1, C(120, 117, 112) } }, 8, 0.22, 22, 0.7, false)
	ring(h, C(215, 210, 200), 0.1, 1.6, 0.2, 0.45, 0)
end
do -- дерево: щепки по скорости + опилки + тёплое кольцо
	local h = holder("Impact_Wood", 1.0)
	flash(h, C(255, 240, 215), 0.45, 0.05, 1)
	chunks(h, T.Splinter, { { 0, C(222, 178, 120) }, { 1, C(150, 104, 60) } }, 9, 0.32, 20, 0.6, true)
	puff(h, { { 0, C(225, 200, 155) }, { 1, C(180, 150, 105) } }, 3, 0.25, 1.1, 0.55, 5, 0.25)
	chunks(h, T.Chunk, C(190, 140, 85), 3, 0.12, 14, 0.5, false).Name = "Chips"
	ring(h, C(235, 210, 170), 0.1, 1.3, 0.18, 0.5, 0)
end
do -- земля / песок / трава
	local h = holder("Impact_Dirt", 1.2)
	puff(h, { { 0, C(170, 140, 100) }, { 1, C(125, 102, 75) } }, 5, 0.3, 1.8, 0.8, 7)
	chunks(h, T.Chunk, C(110, 88, 62), 7, 0.16, 18, 0.6, false)
	ring(h, C(190, 165, 125), 0.1, 1.5, 0.2, 0.5, 0)
end
do -- пластик и прочее: лёгкая пыль, короткие белые искры, кольцо
	local h = holder("Impact_Default", 0.9)
	flash(h, C(255, 255, 250), 0.6, 0.06, 1.5)
	puff(h, { { 0, C(225, 225, 225) }, { 1, C(170, 170, 175) } }, 3, 0.25, 1.2, 0.55, 5, 0.3)
	e(h, "Sparks", T.Spark, { Orientation = Enum.ParticleOrientation.VelocityParallel, Speed = NR(14, 24), SpreadAngle = Vector2.new(50, 50),
		Size = NS({ { 0, 0.09 }, { 1, 0 } }), Lifetime = NR(0.08, 0.16), Drag = 6, Color = CS(C(255, 255, 255)), LightEmission = 1 }, 6)
	ring(h, C(240, 240, 245), 0.1, 1.3, 0.16, 0.35, 0.5)
end
do -- щит неуязвимости (нож отскочил)
	local h = holder("Impact_Shield", 0.6)
	flash(h, C(170, 230, 255), 1.2, 0.08, 2)
	ring(h, C(150, 225, 255), 0.2, 2.4, 0.22, 0.1, 1)
end

---------------------------------------------------------------- 3. Попадание в игрока (Top = к камере), без крови
do
	local h = holder("Hit_Player", 0.8)
	e(h, "Burst", T.HitBurst, { Size = NS({ { 0, 1.0 }, { 0.25, 2.5 }, { 1, 2.9 } }), Transparency = NS({ { 0, 0 }, { 0.45, 0.15 }, { 1, 1 } }),
		Lifetime = NR(0.13), Speed = NR(0), Rotation = NR(0, 360), Color = CS({ { 0, C(255, 255, 255) }, { 0.5, C(255, 236, 150) }, { 1, C(255, 190, 60) } }),
		LightEmission = 1, Brightness = 3, ZOffset = 1.2 }, 1)
	e(h, "Core", T.Glow, { Size = NS({ { 0, 2.2 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.08), Speed = NR(0),
		Color = CS(C(255, 255, 255)), LightEmission = 1, Brightness = 3, ZOffset = 1.4 }, 1)
	e(h, "Ring", T.Ring, { Size = NS({ { 0, 0.4 }, { 0.3, 2.8 }, { 1, 3.8 } }), Transparency = NS({ { 0, 0.05 }, { 1, 1 } }), Lifetime = NR(0.2), Speed = NR(0),
		Color = CS(C(255, 245, 210)), LightEmission = 1, ZOffset = 1 }, 1)
	e(h, "Shards", T.Shard, { Size = NS({ { 0, 0.38, 0.1 }, { 1, 0 } }), Lifetime = NR(0.2, 0.34), Speed = NR(14, 24), SpreadAngle = Vector2.new(75, 75),
		Drag = 6, Rotation = NR(0, 360), RotSpeed = NR(-500, 500), Color = CS({ { 0, C(255, 255, 255) }, { 1, C(255, 200, 70) } }), LightEmission = 1, ZOffset = 0.8 }, 7)
	e(h, "Stars", T.Star4, { Size = NS({ { 0, 0 }, { 0.2, 0.9, 0.25 }, { 1, 0 } }), Lifetime = NR(0.16, 0.22), Speed = NR(5, 8), SpreadAngle = Vector2.new(80, 80),
		Drag = 5, Rotation = NR(-30, 30), Color = CS(C(255, 250, 220)), LightEmission = 1, ZOffset = 1 }, 2, 0.03)
	light(h, C(255, 235, 190), 3, 10, 0.1)
end

---------------------------------------------------------------- 4. Смерть: удар-вспышка (в момент убийства) + растворение тела осколками
do
	local h = holder("Death", 1.2)
	local a = att(h, "Point")
	e(a, "Flash", T.Glow, { Size = NS({ { 0, 3 }, { 0.2, 6 }, { 1, 0 } }), Transparency = NS({ { 0, 0.05 }, { 1, 1 } }), Lifetime = NR(0.15), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(170, 215, 255) } }), LightEmission = 1, Brightness = 2, ZOffset = 1 }, 1)
	e(a, "Column", T.Glow, { Size = NS({ { 0, 2.5 }, { 0.3, 3.2 }, { 1, 0.5 } }), Squash = NS(-2.2), Transparency = NS({ { 0, 0.15 }, { 1, 1 } }),
		Lifetime = NR(0.24), Speed = NR(0), Color = CS({ { 0, C(255, 255, 255) }, { 1, C(140, 200, 255) } }), LightEmission = 1, ZOffset = 0.5 }, 1)
	ring(a, C(205, 235, 255), 0.5, 9, 0.35, 0.15, 1)
	light(h, C(200, 225, 255), 5, 14, 0.25)
	h:SetAttribute("DissolveBody", true)
	h:SetAttribute("DissolveDelay", 0.45)
	h:SetAttribute("DissolveTime", 0.4)

	local d = holder("DeathDissolve", 1.8, Vector3.new(2.4, 5, 1.4))
	e(d, "Shards", T.Shard, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 0.42, 0.15 }, { 0.7, 0.32, 0.1 }, { 1, 0 } }), Lifetime = NR(0.6, 1.0), Speed = NR(3, 8), SpreadAngle = Vector2.new(180, 180),
		Drag = 2.5, Acceleration = Vector3.new(0, 7, 0), Rotation = NR(0, 360), RotSpeed = NR(-320, 320),
		Color = CS({ { 0, C(255, 255, 255) }, { 0.4, C(175, 215, 255) }, { 1, C(120, 140, 255) } }), LightEmission = 0.75, Brightness = 1.5 }, 26)
	e(d, "Mist", T.Puff, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 0.8 }, { 1, 2.4 } }), Transparency = NS({ { 0, 0.55 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Speed = NR(1, 3),
		SpreadAngle = Vector2.new(30, 30), Drag = 1.5, Acceleration = Vector3.new(0, 3, 0), Rotation = NR(0, 360), RotSpeed = NR(-30, 30),
		Color = CS(C(225, 235, 255)), LightEmission = 0.15, LightInfluence = 0.4 }, 5)
	e(d, "Stars", T.Star4, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 0 }, { 0.15, 0.8, 0.3 }, { 1, 0 } }), Lifetime = NR(0.22, 0.32), Speed = NR(1, 2), Rotation = NR(-30, 30),
		Color = CS(C(235, 245, 255)), LightEmission = 1, Brightness = 2 }, 4, 0.05)

	local hl = Instance.new("Highlight"); hl.Name = "DeathFlash"; hl.FillColor = C(255, 255, 255); hl.OutlineColor = C(180, 225, 255)
	hl.FillTransparency = 0.1; hl.OutlineTransparency = 0; hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Enabled = true; hl.Parent = root
end

---------------------------------------------------------------- 5. Респаун + неуязвимость
do
	local h = holder("Spawn", 1.4, Vector3.new(3, 0.2, 3))
	local a0 = att(h, "Bottom", Vector3.new(0, 0, 0))
	local a1 = att(h, "Top", Vector3.new(0, 10, 0))
	local mid = att(h, "Mid", Vector3.new(0, 3, 0))
	local function beam(name, tex, w0, w1, life, color, b)
		local bm = Instance.new("Beam"); bm.Name = name; bm.Attachment0 = a0; bm.Attachment1 = a1; bm.Texture = tex; bm.FaceCamera = true
		bm.Width0 = w0; bm.Width1 = w0; bm.LightEmission = 1; bm.LightInfluence = 0; bm.Brightness = b; bm.Color = CS(color); bm.Enabled = false
		bm.Segments = 1; bm.TextureMode = Enum.TextureMode.Stretch; bm.Transparency = NumberSequence.new(1)
		bm:SetAttribute("Life", life); bm:SetAttribute("Width", w0); bm:SetAttribute("WidthEnd", w1); bm:SetAttribute("BaseTransparency", 0)
		bm.Parent = h; return bm
	end
	beam("Pillar", T.BeamHalo, 3.2, 0.6, 0.5, { { 0, C(140, 220, 255) }, { 1, C(220, 245, 255) } }, 2)
	beam("Core", T.BeamCore, 0.7, 0.1, 0.38, C(255, 255, 255), 3)
	ring(h, C(160, 230, 255), 0.5, 6.5, 0.4, 0.05, 1)
	ring(a0, C(220, 248, 255), 0.3, 4, 0.3, 0.2, 1, 0.08).Name = "Ring2"
	e(mid, "Flash", T.Glow, { Size = NS({ { 0, 2 }, { 0.2, 4.5 }, { 1, 0 } }), Transparency = NS({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.14), Speed = NR(0),
		Color = CS(C(210, 240, 255)), LightEmission = 1 }, 1)
	e(h, "Motes", T.Star4, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 0.35, 0.1 }, { 1, 0 } }), Lifetime = NR(0.5, 0.9), Speed = NR(6, 12), SpreadAngle = Vector2.new(8, 8), Drag = 2,
		Rotation = NR(-20, 20), Color = CS({ { 0, C(255, 255, 255) }, { 1, C(130, 215, 255) } }), LightEmission = 1 }, 12)
	light(h, C(150, 220, 255), 3, 12, 0.3)

	local inv = Instance.new("Folder"); inv.Name = "Invulnerable"; inv.Parent = root
	local hl = Instance.new("Highlight"); hl.Name = "Shield"; hl.FillColor = C(140, 225, 255); hl.OutlineColor = C(225, 250, 255)
	hl.FillTransparency = 0.78; hl.OutlineTransparency = 0.2; hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Parent = inv
	local m = Instance.new("ParticleEmitter"); m.Name = "Motes"; m.Texture = T.Glow; m.Enabled = false; m.Rate = 9
	m.Shape = Enum.ParticleEmitterShape.Box; m.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	m.Size = NS({ { 0, 0.22, 0.06 }, { 1, 0 } }); m.Transparency = NS({ { 0, 0.15 }, { 1, 1 } }); m.Lifetime = NR(0.6, 1)
	m.Speed = NR(1.5, 3); m.SpreadAngle = Vector2.new(25, 25); m.Acceleration = Vector3.new(0, 3, 0); m.LightEmission = 1; m.LightInfluence = 0
	m.Color = CS({ { 0, C(230, 250, 255) }, { 1, C(120, 210, 255) } }); m.Parent = inv
end

---------------------------------------------------------------- 6. След ножа
do
	local function trail(name, parent, tex, life, color, tr, ws, le, width)
		local t = Instance.new("Trail"); t.Name = name; t.Texture = tex; t.Lifetime = life; t.Color = CS(color); t.Transparency = NS(tr)
		t.WidthScale = NS(ws); t.LightEmission = le; t.LightInfluence = 0; t.FaceCamera = true; t.MinLength = 0.05; t.Enabled = false
		t.TextureMode = Enum.TextureMode.Stretch; if width then t:SetAttribute("Width", width) end; t.Parent = parent; return t
	end
	local oldTrail = vfx:FindFirstChild("KnifeTrail")
	if oldTrail then
		local arch = vfx:FindFirstChild("_old") or Instance.new("Folder", vfx); arch.Name = "_old"
		oldTrail.Name = "KnifeTrail_prev_" .. os.time(); oldTrail.Parent = arch
	end
	local core = trail("KnifeTrail", vfx, T.BeamCore, 0.1, { { 0, C(255, 255, 255) }, { 1, C(170, 225, 255) } },
		{ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }, { { 0, 1 }, { 1, 0 } }, 1)
	core.Brightness = 2
	trail("KnifeTrailGlow", root, T.BeamHalo, 0.14, { { 0, C(210, 240, 255) }, { 1, C(110, 180, 255) } },
		{ { 0, 0.3 }, { 0.6, 0.7 }, { 1, 1 } }, { { 0, 1 }, { 1, 0.15 } }, 1, 0.24)
	trail("KnifeTrailAir", root, T.Wisp, 0.09, C(235, 242, 255), { { 0, 0.86 }, { 1, 1 } }, { { 0, 1 }, { 1, 0.3 } }, 0.25, 0.6)
end

root.Parent = vfx
local n = 0 for _ in root:GetDescendants() do n += 1 end
return "Combat built: " .. #root:GetChildren() .. " templates, " .. n .. " instances"

-- ПАТЧ после первого просмотра (запускался отдельным execute_luau после сборки): крупнее искры/кольца/пыль.
--[[
local C = game.ReplicatedStorage.Assets.Vfx.Combat
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function scaleSize(pe, k) local ks={} for _,p in pe.Size.Keypoints do table.insert(ks, NumberSequenceKeypoint.new(p.Time, p.Value*k, p.Envelope*k)) end pe.Size=NumberSequence.new(ks) end
local m = C.Impact_Metal
m.Sparks.Size = NS({{0,0.36,0.1},{0.6,0.22},{1,0}}); m.Sparks.SpreadAngle = Vector2.new(75,75); m.Sparks:SetAttribute("EmitCount", 16)
m.Flash.Size = NS({{0,0.9},{0.2,1.7},{1,0}}); m.Flash.Lifetime = NumberRange.new(0.08)
scaleSize(m.Ring, 1.5); scaleSize(m.Star, 1.4)
for _, n in {"Impact_Concrete","Impact_Wood","Impact_Dirt","Impact_Default"} do
	local h = C[n]
	local d = h:FindFirstChild("Dust")
	if d then local mx = d.Size.Keypoints[#d.Size.Keypoints].Value * 1.15; d.Size = NS({{0, mx*0.4},{0.15, mx*0.7},{1, mx}}) end
	local r = h:FindFirstChild("Ring") if r then scaleSize(r, 1.4) end
	local f = h:FindFirstChild("Flash") if f then scaleSize(f, 1.5) end
	for _, c in h:GetChildren() do if c.Name=="Debris" or c.Name=="Chips" then scaleSize(c, 1.35); c.SpreadAngle = Vector2.new(65,65) end end
	local s = h:FindFirstChild("Sparks") if s then scaleSize(s, 2.6); s.SpreadAngle = Vector2.new(70,70) end
end
scaleSize(C.ThrowRelease.Sparks, 2.2)
]]
