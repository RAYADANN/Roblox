-- Kill FX v2: шаблоны ReplicatedStorage.Assets.Vfx.KillFx.<Name> (принцип RA: тело — главный носитель, частиц мало).
-- Запуск через execute_luau (Edit). Старые v1-шаблоны переносятся в KillFx._old (не удаляются).
-- Держатель = невидимая Part (Box-объём по телу). Атрибуты: Life, BodyMode (режим KillFxBody.luau).
-- Эмиттеры: EmitCount/EmitDelay (фазы, как в Combat); Attachment «P» + атрибут PartCount — «по частям тела» (KillFxBody.emitAt).
local RS = game:GetService("ReplicatedStorage")
local T = {
	Crystal = "rbxassetid://92369974535686", StarHP = "rbxassetid://74962855670752", Ring = "rbxassetid://126873518416850",
	VoidOrb = "rbxassetid://137747055413524", Glow = "rbxassetid://102671505536522", Puff = "rbxassetid://107036978340305",
	Spark = "rbxassetid://70516842399811", Petal = "rbxassetid://105547995962576",
}
local C = Color3.fromRGB
local function NS(t) if type(t) == "number" then return NumberSequence.new(t) end local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) if typeof(t) == "Color3" then return ColorSequence.new(t) end local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end

local kf = RS.Assets.Vfx.KillFx
local old = kf:FindFirstChild("_old") or Instance.new("Folder")
old.Name = "_old"; old.Parent = kf
local stamp = "_v_" .. os.time()
for _, c in kf:GetChildren() do
	if c ~= old then c.Name = c.Name .. stamp; c.Parent = old end
end

local BODY = Vector3.new(2.4, 4.6, 1.4)
local function holder(name, life, mode, size)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Size = size or BODY; p.CastShadow = false
	p:SetAttribute("Life", life); p:SetAttribute("BodyMode", mode)
	local a = Instance.new("Attachment"); a.Name = "C"; a.Parent = p
	local pa = Instance.new("Attachment"); pa.Name = "P"; pa.Parent = p
	p.Parent = kf
	return p, a, pa
end
local BOX = { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }
local function e(parent, name, tex, props, count, delay, base)
	local pe = Instance.new("ParticleEmitter"); pe.Name = name; pe.Texture = tex; pe.Enabled = false; pe.Rate = 0
	pe.LightInfluence = 0; pe.EmissionDirection = Enum.NormalId.Top
	for k, v in base or {} do pe[k] = v end
	for k, v in props do pe[k] = v end
	if parent.Name == "P" then pe:SetAttribute("PartCount", count) else pe:SetAttribute("EmitCount", count) end
	if delay then pe:SetAttribute("EmitDelay", delay) end
	pe.Parent = parent; return pe
end

---------------------------------------------------------------- Default: белое тело с обводкой → части разлетаются (≈0.55 с), 11 частиц
do
	local h, c = holder("Default", 1.0, "Default")
	e(c, "Star", T.StarHP, { Size = NS({ { 0, 0 }, { 0.15, 5.5 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.24), Speed = NR(0), Rotation = NR(-15, 15),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(255, 120, 140) } }), LightEmission = 0.4, ZOffset = 2 }, 1)
	e(c, "Ring", T.Ring, { Size = NS({ { 0, 1 }, { 0.3, 6 }, { 1, 7.5 } }), Transparency = NS({ { 0, 0 }, { 0.6, 0.4 }, { 1, 1 } }), Lifetime = NR(0.3), Speed = NR(0),
		Color = CS(C(255, 255, 255)), LightEmission = 0.2, ZOffset = 1 }, 1)
	e(h, "Sparks", T.Spark, { Size = NS({ { 0, 0.5 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.25, 0.4), Speed = NR(14, 22), SpreadAngle = Vector2.new(180, 180),
		Drag = 6, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = CS({ { 0, C(255, 255, 255) }, { 1, C(255, 86, 110) } }), LightEmission = 0.3 }, 9, 0.08, BOX)
end

---------------------------------------------------------------- Midas: золотое тело → блик → статуя тает в пыль (≈1.3 с), ~28 частиц
do
	local h, c, pa = holder("Midas", 1.9, "Midas")
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 0 }, { 0.2, 5 }, { 1, 0 } }), Transparency = NS({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.22), Speed = NR(0),
		Color = CS({ { 0, C(255, 250, 220) }, { 1, C(255, 190, 40) } }), LightEmission = 1, ZOffset = 1 }, 1)
	for i, d in { 0.2, 0.5 } do
		e(h, "Glint" .. i, T.StarHP, { Size = NS({ { 0, 0 }, { 0.4, 1.7 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.28, 0.34), Speed = NR(0), Rotation = NR(-10, 10),
			Color = CS(C(255, 250, 215)), LightEmission = 0.8, ZOffset = 2 }, 2, d, BOX)
	end
	e(h, "Sparks", T.StarHP, { Size = NS({ { 0, 0.45 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.6, 0.9), Speed = NR(2, 5), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -10, 0), Drag = 1, Color = CS(C(255, 214, 70)), LightEmission = 0.6 }, 8, 0.12, BOX)
	e(pa, "GoldDust", T.Puff, { Size = NS({ { 0, 0.7 }, { 1, 1.6 } }), Transparency = NS({ { 0, 0.25 }, { 1, 1 } }), Lifetime = NR(0.45, 0.6), Speed = NR(0.5, 2),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2, 0), Rotation = NR(0, 360), Color = CS(C(255, 205, 80)), LightEmission = 0 }, 1)
end

---------------------------------------------------------------- Prism: стекло с переливом → раскол (≈1.2 с), ~30 частиц
do
	local h, c = holder("Prism", 1.9, "Prism")
	local pastel = CS({ { 0, C(170, 240, 255) }, { 0.5, C(255, 255, 255) }, { 1, C(255, 170, 235) } })
	e(h, "Glint1", T.StarHP, { Size = NS({ { 0, 0 }, { 0.4, 1.5 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.3), Speed = NR(0), Rotation = NR(-10, 10),
		Color = pastel, LightEmission = 0.9, ZOffset = 2 }, 3, 0.12, BOX)
	e(h, "Glint2", T.StarHP, { Size = NS({ { 0, 0 }, { 0.4, 1.2 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.25), Speed = NR(0),
		Color = pastel, LightEmission = 0.9, ZOffset = 2 }, 3, 0.38, BOX)
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 1 }, { 0.15, 5.5 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.16), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(170, 230, 255) } }), LightEmission = 1, ZOffset = 2 }, 1, 0.6)
	e(h, "Shards", T.Crystal, { Size = NS({ { 0, 0.9, 0.3 }, { 0.8, 0.9, 0.3 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NR(0.6, 0.9),
		Speed = NR(12, 22), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -36, 0), Drag = 1.5, Rotation = NR(0, 360), RotSpeed = NR(-320, 320),
		Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 1 }, 16, 0.6, BOX)
	e(c, "Ring", T.Ring, { Size = NS({ { 0, 1 }, { 0.3, 6.5 }, { 1, 8.5 } }), Transparency = NS({ { 0, 0 }, { 0.6, 0.45 }, { 1, 1 } }), Lifetime = NR(0.32), Speed = NR(0),
		Color = pastel, LightEmission = 0.6, ZOffset = 1 }, 1, 0.6)
	e(c, "Sparkles", T.StarHP, { Size = NS({ { 0, 0 }, { 0.15, 0.8 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.35, 0.6), Speed = NR(8, 14),
		SpreadAngle = Vector2.new(180, 180), Drag = 4, Color = pastel, LightEmission = 1, ZOffset = 1.5 }, 6, 0.62)
end

---------------------------------------------------------------- Void: тело чернеет → схлопывание → фиолетовый хлопок (≈0.9 с + хвост), ~26 частиц
do
	local h, c = holder("Void", 1.6, "Void", Vector3.new(7, 7, 7))
	e(h, "SuckIn", T.StarHP, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NS({ { 0, 0.8 }, { 1, 0.1 } }), Transparency = NS({ { 0, 1 }, { 0.2, 0 }, { 1, 0 } }), Lifetime = NR(0.4, 0.45), Speed = NR(7, 8.5),
		Color = CS({ { 0, C(230, 160, 255) }, { 1, C(150, 70, 255) } }), LightEmission = 0.7, ZOffset = 1 }, 10, 0.32)
	e(c, "Orb", T.VoidOrb, { Size = NS({ { 0, 0 }, { 0.85, 2.3 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.47), Speed = NR(0),
		Rotation = NR(0, 360), RotSpeed = NR(-220), Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 2 }, 1, 0.35)
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 1 }, { 0.15, 6 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.2), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(170, 80, 255) } }), LightEmission = 1, ZOffset = 2.5 }, 1, 0.8)
	e(c, "RingFlat", T.Ring, { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NR(0.05), Size = NS({ { 0, 1 }, { 0.3, 8 }, { 1, 10 } }),
		Transparency = NS({ { 0, 0 }, { 0.6, 0.4 }, { 1, 1 } }), Lifetime = NR(0.4), Color = CS({ { 0, C(235, 200, 255) }, { 1, C(140, 50, 255) } }), LightEmission = 0.7 }, 1, 0.8)
	e(c, "Stars", T.StarHP, { Size = NS({ { 0, 0 }, { 0.1, 1.1 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.45, 0.65), Speed = NR(12, 20),
		SpreadAngle = Vector2.new(180, 180), Drag = 5, Color = CS(C(210, 120, 255)), LightEmission = 0.6, ZOffset = 1.5 }, 6, 0.8)
	e(c, "Motes", T.Glow, { Size = NS({ { 0, 0.5 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Speed = NR(3, 7),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Color = CS(C(160, 80, 255)), LightEmission = 1 }, 6, 0.82)
end

---------------------------------------------------------------- Derez: циан-глитч → скан режет тело на воксели (≈1.3 с), частиц 5 (воксели — Part в KillFxBody, ≤48)
do
	local h, c = holder("Derez", 1.6, "Derez")
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 0 }, { 0.2, 4.5 }, { 1, 0 } }), Transparency = NS({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.16), Speed = NR(0),
		Color = CS(C(80, 235, 255)), LightEmission = 1, ZOffset = 2 }, 1, 0.3)
	e(h, "Glints", T.StarHP, { Size = NS({ { 0, 0 }, { 0.3, 1.0 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.2, 0.3), Speed = NR(0),
		Color = CS({ { 0, C(80, 235, 255) }, { 1, C(255, 70, 210) } }), LightEmission = 0.8, ZOffset = 2 }, 4, 0.34, BOX)
end

---------------------------------------------------------------- Petals: тело розовеет → рассыпается лепестками сверху вниз (≈1.4 с), ~38 частиц
do
	local h, c, pa = holder("Petals", 2.3, "Petals")
	local petal = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true,
		FlipbookFramerate = NR(7, 13), Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Rotation = NR(0, 360), RotSpeed = NR(-200, 200),
		Color = CS(C(255, 255, 255)), LightEmission = 0 }
	e(pa, "Petals", T.Petal, { Size = NS({ { 0, 0 }, { 0.1, 0.62, 0.12 }, { 1, 0.5, 0.1 } }), Lifetime = NR(0.85, 1.25), Speed = NR(3, 7), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(1.5, -4, 0), Drag = 1.6 }, 2, nil, petal)
	e(c, "Burst", T.Petal, { Size = NS({ { 0, 0 }, { 0.1, 0.75, 0.12 }, { 1, 0.6, 0.1 } }), Lifetime = NR(1.0, 1.3), Speed = NR(9, 13), SpreadAngle = Vector2.new(55, 55),
		Acceleration = Vector3.new(1.5, -9, 0), Drag = 1.8 }, 8, 0.16, petal)
	e(h, "Wisp", T.Puff, { Size = NS({ { 0, 1 }, { 1, 2.4 } }), Transparency = NS({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }), Lifetime = NR(0.6, 0.8), Speed = NR(0.5, 1.5),
		Rotation = NR(0, 360), Color = CS(C(255, 196, 222)), LightEmission = 0 }, 3, 0.2, BOX)
end

local names = {}
for _, c in kf:GetChildren() do if c:IsA("BasePart") then table.insert(names, c.Name) end end
return "KillFx v2: " .. table.concat(names, ", ") .. " | old: " .. #old:GetChildren()
