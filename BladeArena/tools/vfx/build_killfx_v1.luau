-- Kill FX v1: сборка шаблонов ReplicatedStorage.Assets.Vfx.KillFx.<Name>. Запуск через execute_luau (Edit).
-- Держатель = невидимая Part. Атрибуты держателя: Life (возврат в пул), HideDelay/HideTime (тело исчезает),
-- FlashColor/FlashFill/FlashTime (Highlight на жертве), UseDeath (Default = смерть combat v1).
-- Эмиттеры: EmitCount/EmitDelay (как в Combat). Точечные — в Attachment «C», объёмные — прямо в Part (Box/Sphere по размеру Part).
local RS = game:GetService("ReplicatedStorage")
local T = {
	Coin = "rbxassetid://117986411396120", Crystal = "rbxassetid://92369974535686", Confetti = "rbxassetid://106238368534394",
	Rays = "rbxassetid://89425576292941", StarHP = "rbxassetid://74962855670752", Ring = "rbxassetid://126873518416850",
	VoidOrb = "rbxassetid://137747055413524", Vortex = "rbxassetid://106627861789381",
	Glow = "rbxassetid://102671505536522", Puff = "rbxassetid://107036978340305", Spark = "rbxassetid://70516842399811",
}
local C = Color3.fromRGB
local function NS(t) if type(t) == "number" then return NumberSequence.new(t) end local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) if typeof(t) == "Color3" then return ColorSequence.new(t) end local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end

local vfx = RS.Assets.Vfx
local old = vfx:FindFirstChild("KillFx")
if old then
	local arch = vfx:FindFirstChild("_old") or Instance.new("Folder", vfx); arch.Name = "_old"
	old.Name = "KillFx_prev_" .. os.time(); old.Parent = arch
end
local root = Instance.new("Folder"); root.Name = "KillFx"

local function holder(name, life, size, attrs)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Size = size or Vector3.new(0.2, 0.2, 0.2); p.CastShadow = false; p:SetAttribute("Life", life)
	for k, v in attrs or {} do p:SetAttribute(k, v) end
	p.Parent = root
	local a = Instance.new("Attachment"); a.Name = "C"; a.Parent = p
	return p, a
end
local function e(parent, name, tex, props, count, delay)
	local pe = Instance.new("ParticleEmitter"); pe.Name = name; pe.Texture = tex; pe.Enabled = false; pe.Rate = 0
	pe.LightInfluence = 0; pe.EmissionDirection = Enum.NormalId.Top
	for k, v in props do pe[k] = v end
	pe:SetAttribute("EmitCount", count); if delay then pe:SetAttribute("EmitDelay", delay) end
	pe.Parent = parent; return pe
end
local function light(parent, color, b, range, life, delay)
	local l = Instance.new("PointLight"); l.Color = color; l.Brightness = b; l.Range = range; l.Enabled = false; l.Shadows = false
	l:SetAttribute("Life", life); l:SetAttribute("BaseBrightness", b); if delay then l:SetAttribute("EmitDelay", delay) end
	l.Parent = parent; return l
end
local POP = { { 0, 0 }, { 0.12, 1 }, { 1, 0 } } -- резкий старт, медленный хвост
local function sizePop(s) local t = {} for _, p in POP do table.insert(t, { p[1], p[2] * s }) end return NS(t) end
local FLIP = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true }
local function merge(a, b) local r = table.clone(a) for k, v in b do r[k] = v end return r end

---------------------------------------------------------------- 0. Default = смерть combat v1
holder("Default", 0.1, nil, { UseDeath = true })

---------------------------------------------------------------- 1. Star Burst (≈44 частицы)
do
	local h, c = holder("StarBurst", 1.6, nil, { HideDelay = 0.06, HideTime = 0.12, FlashColor = C(255, 236, 150), FlashFill = 0.05, FlashTime = 0.12 })
	e(c, "Core", T.Glow, { Size = NS({ { 0, 1 }, { 0.15, 8 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.22), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(255, 200, 60) } }), LightEmission = 1, Brightness = 3, ZOffset = 1 }, 1)
	e(c, "RaysGold", T.Rays, { Size = NS({ { 0, 2 }, { 0.2, 11 }, { 1, 13 } }), Transparency = NS({ { 0, 0.05 }, { 0.5, 0.35 }, { 1, 1 } }), Lifetime = NR(0.45),
		Speed = NR(0), Rotation = NR(0, 360), RotSpeed = NR(-40, 40), Color = CS({ { 0, C(255, 248, 200) }, { 1, C(255, 190, 40) } }), LightEmission = 1, Brightness = 2, ZOffset = 0.5 }, 1)
	e(c, "RaysPink", T.Rays, { Size = NS({ { 0, 3 }, { 0.25, 13 }, { 1, 15 } }), Transparency = NS({ { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } }), Lifetime = NR(0.5),
		Speed = NR(0), Rotation = NR(0, 360), RotSpeed = NR(30, 60), Color = CS(C(255, 70, 210)), LightEmission = 1, ZOffset = 0.4 }, 1, 0.03)
	e(c, "Ring", T.Ring, { Size = NS({ { 0, 1 }, { 0.3, 8 }, { 1, 11 } }), Transparency = NS({ { 0, 0 }, { 0.6, 0.5 }, { 1, 1 } }), Lifetime = NR(0.35), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(255, 210, 70) } }), LightEmission = 0.8, ZOffset = 0.6 }, 1)
	e(c, "StarsBig", T.StarHP, { Size = NS({ { 0, 0 }, { 0.1, 2.6 }, { 0.5, 1.8 }, { 0.75, 2.2 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
		Lifetime = NR(0.7, 1.0), Speed = NR(12, 20), SpreadAngle = Vector2.new(180, 180), Drag = 5, Rotation = NR(-12, 12),
		Color = CS(C(255, 222, 50)), LightEmission = 0.5, Brightness = 2, ZOffset = 0.8 }, 6)
	e(c, "StarsPink", T.StarHP, { Size = NS({ { 0, 0 }, { 0.1, 1.1 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Lifetime = NR(0.5, 0.8), Speed = NR(16, 26), SpreadAngle = Vector2.new(180, 180), Drag = 4, Rotation = NR(-20, 20),
		Color = CS(C(255, 90, 225)), LightEmission = 0.6, Brightness = 2, ZOffset = 0.7 }, 10)
	for i, col in { C(255, 214, 40), C(255, 80, 200), C(70, 220, 255) } do
		e(c, "Confetti" .. i, T.Confetti, merge(FLIP, { FlipbookFramerate = NR(10, 18), Size = NS({ { 0, 0.8, 0.15 }, { 1, 0.8, 0.15 } }),
			Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NR(1.0, 1.4), Speed = NR(16, 26), SpreadAngle = Vector2.new(55, 55),
			Acceleration = Vector3.new(0, -30, 0), Drag = 2.2, Rotation = NR(0, 360), RotSpeed = NR(-260, 260), Color = CS(col), LightEmission = 0 }), 8, 0.02)
	end
	light(c, C(255, 220, 120), 6, 16, 0.4)
end

---------------------------------------------------------------- 2. Ice Shatter (≈53): замерзание 0.45 с → раскол
do
	local h, c = holder("IceShatter", 1.9, Vector3.new(2.4, 4.6, 1.4), { HideDelay = 0.45, HideTime = 0.04, FlashColor = C(150, 225, 255), FlashFill = 0.2, FlashTime = 0.45, FlashOutline = C(255, 255, 255) })
	-- фаза 1: иней и кристаллы растут на теле
	e(h, "FrostGrow", T.Crystal, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 0 }, { 0.6, 1.0 }, { 1, 1.1 } }), Transparency = NS({ { 0, 0 }, { 0.95, 0 }, { 1, 1 } }), Lifetime = NR(0.46), Speed = NR(0),
		Rotation = NR(-50, 50), Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 0.3 }, 9)
	e(h, "FrostMist", T.Puff, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 1 }, { 1, 2.4 } }), Transparency = NS({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }), Lifetime = NR(0.6), Speed = NR(0.5, 1.5),
		Rotation = NR(0, 360), Color = CS(C(225, 245, 255)), LightEmission = 0 }, 5)
	e(c, "Glint", T.StarHP, { Shape = Enum.ParticleEmitterShape.Box, Size = NS({ { 0, 0 }, { 0.5, 1.4 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.25),
		Speed = NR(0), Color = CS(C(255, 255, 255)), LightEmission = 1, ZOffset = 1 }, 1, 0.3)
	-- фаза 2: раскол
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 1.5 }, { 0.15, 6 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.16), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(120, 210, 255) } }), LightEmission = 1, Brightness = 2, ZOffset = 1 }, 1, 0.45)
	e(h, "Shards", T.Crystal, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = NS({ { 0, 1.5, 0.4 }, { 1, 1.5, 0.4 } }), Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NR(0.8, 1.15), Speed = NR(18, 30), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -38, 0), Drag = 1.2, Rotation = NR(0, 360), RotSpeed = NR(-320, 320), Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 0.5 }, 22, 0.45)
	e(c, "Ring", T.Ring, { Size = NS({ { 0, 1 }, { 0.3, 7 }, { 1, 9.5 } }), Transparency = NS({ { 0, 0 }, { 0.6, 0.45 }, { 1, 1 } }), Lifetime = NR(0.35), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(110, 205, 255) } }), LightEmission = 0.7, ZOffset = 0.6 }, 1, 0.45)
	e(c, "Mist", T.Puff, { Size = NS({ { 0, 2 }, { 1, 4.5 } }), Transparency = NS({ { 0, 0.25 }, { 1, 1 } }), Lifetime = NR(0.7, 0.9), Speed = NR(3, 6),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), Color = CS(C(232, 248, 255)), LightEmission = 0 }, 6, 0.45)
	e(c, "Sparkles", T.StarHP, { Size = NS({ { 0, 0 }, { 0.15, 0.9 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.4, 0.7), Speed = NR(8, 16),
		SpreadAngle = Vector2.new(180, 180), Drag = 4, Color = CS(C(200, 240, 255)), LightEmission = 1, ZOffset = 0.8 }, 6, 0.47)
	light(c, C(150, 220, 255), 5, 14, 0.4, 0.45)
end

---------------------------------------------------------------- 3. Void Implode (≈36): затягивание 0.55 с → хлопок
do
	local h, c = holder("VoidImplode", 1.5, Vector3.new(9, 9, 9), { HideDelay = 0.12, HideTime = 0.4, FlashColor = C(70, 15, 130), FlashFill = 0.15, FlashTime = 0.55, FlashOutline = C(220, 140, 255) })
	e(c, "Vortex", T.Vortex, { Size = NS({ { 0, 9 }, { 1, 0.5 } }), Transparency = NS({ { 0, 1 }, { 0.15, 0.15 }, { 0.85, 0.1 }, { 1, 1 } }), Lifetime = NR(0.56),
		Speed = NR(0), Rotation = NR(0, 360), RotSpeed = NR(-520), Color = CS({ { 0, C(200, 120, 255) }, { 1, C(255, 120, 230) } }), LightEmission = 0.7, ZOffset = 0.2 }, 1)
	e(h, "SuckIn", T.StarHP, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NS({ { 0, 0.9 }, { 1, 0.1 } }), Transparency = NS({ { 0, 1 }, { 0.2, 0 }, { 1, 0 } }), Lifetime = NR(0.42, 0.5), Speed = NR(9, 11),
		Color = CS({ { 0, C(255, 140, 240) }, { 1, C(170, 90, 255) } }), LightEmission = 0.8, ZOffset = 0.5 }, 14)
	e(c, "Orb", T.VoidOrb, { Size = NS({ { 0, 0 }, { 0.35, 2.6 }, { 0.85, 3.2 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.6), Speed = NR(0),
		Rotation = NR(0, 360), RotSpeed = NR(-200), Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 1.5 }, 1, 0.0)
	-- хлопок
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 1 }, { 0.15, 7 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.22), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 255) }, { 1, C(190, 90, 255) } }), LightEmission = 1, Brightness = 3, ZOffset = 2 }, 1, 0.58)
	e(c, "RingFlat", T.Ring, { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NR(0.05), Size = NS({ { 0, 1 }, { 0.3, 10 }, { 1, 13 } }),
		Transparency = NS({ { 0, 0 }, { 0.6, 0.4 }, { 1, 1 } }), Lifetime = NR(0.45), Color = CS({ { 0, C(240, 200, 255) }, { 1, C(150, 60, 255) } }), LightEmission = 0.8 }, 1, 0.58)
	e(c, "Ring", T.Ring, { Size = NS({ { 0, 0.5 }, { 0.3, 6 }, { 1, 8 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.3), Speed = NR(0),
		Color = CS(C(255, 130, 235)), LightEmission = 0.9, ZOffset = 1 }, 1, 0.58)
	e(c, "Rays", T.Rays, { Size = NS({ { 0, 2 }, { 0.2, 10 }, { 1, 12 } }), Transparency = NS({ { 0, 0.1 }, { 0.5, 0.45 }, { 1, 1 } }), Lifetime = NR(0.4), Speed = NR(0),
		Rotation = NR(0, 360), RotSpeed = NR(60), Color = CS({ { 0, C(230, 170, 255) }, { 1, C(140, 50, 255) } }), LightEmission = 1, ZOffset = 0.8 }, 1, 0.58)
	e(c, "Stars", T.StarHP, { Size = NS({ { 0, 0 }, { 0.1, 1.3 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NR(0.5, 0.75),
		Speed = NR(16, 24), SpreadAngle = Vector2.new(180, 180), Drag = 5, Rotation = NR(-15, 15), Color = CS(C(255, 110, 235)), LightEmission = 0.6, Brightness = 2, ZOffset = 1 }, 8, 0.58)
	e(c, "Motes", T.Glow, { Size = NS({ { 0, 0.6 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.6, 0.9), Speed = NR(4, 9),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Color = CS(C(170, 90, 255)), LightEmission = 1, ZOffset = 0.6 }, 8, 0.6)
	light(c, C(180, 90, 255), 6, 16, 0.4, 0.58)
end

---------------------------------------------------------------- 4. Gold Coins (≈49): золотая вспышка → фонтан монет
do
	local h, c = holder("GoldCoins", 1.9, nil, { HideDelay = 0.06, HideTime = 0.14, FlashColor = C(255, 205, 60), FlashFill = 0.05, FlashTime = 0.14 })
	e(c, "Flash", T.Glow, { Size = NS({ { 0, 1 }, { 0.15, 7 }, { 1, 0 } }), Transparency = NS({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.22), Speed = NR(0),
		Color = CS({ { 0, C(255, 255, 230) }, { 1, C(255, 180, 40) } }), LightEmission = 1, Brightness = 3, ZOffset = 1 }, 1)
	e(c, "Rays", T.Rays, { Size = NS({ { 0, 2 }, { 0.2, 10 }, { 1, 12 } }), Transparency = NS({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } }), Lifetime = NR(0.5), Speed = NR(0),
		Rotation = NR(0, 360), RotSpeed = NR(-35, 35), Color = CS({ { 0, C(255, 245, 190) }, { 1, C(255, 170, 30) } }), LightEmission = 1, ZOffset = 0.4 }, 1)
	e(c, "RingFlat", T.Ring, { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NR(0.05), Size = NS({ { 0, 1 }, { 0.3, 8 }, { 1, 10 } }),
		Transparency = NS({ { 0, 0 }, { 0.6, 0.45 }, { 1, 1 } }), Lifetime = NR(0.4), Color = CS(C(255, 210, 70)), LightEmission = 0.7 }, 1)
	local coin = merge(FLIP, { FlipbookFramerate = NR(14, 22), Transparency = NS({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), Rotation = NR(-25, 25), RotSpeed = NR(-60, 60),
		Color = CS(C(255, 255, 255)), LightEmission = 0, ZOffset = 0.6, Acceleration = Vector3.new(0, -55, 0) })
	e(c, "Coins", T.Coin, merge(coin, { Size = NS({ { 0, 0.88, 0.12 }, { 1, 0.88, 0.12 } }), Lifetime = NR(1.2, 1.5), Speed = NR(22, 32), SpreadAngle = Vector2.new(32, 32), Drag = 0.6 }), 24, 0.02)
	e(c, "CoinsWide", T.Coin, merge(coin, { Size = NS({ { 0, 0.7, 0.1 }, { 1, 0.7, 0.1 } }), Lifetime = NR(0.9, 1.2), Speed = NR(12, 20), SpreadAngle = Vector2.new(75, 75), Drag = 1 }), 10, 0.1)
	e(c, "Sparkle", T.StarHP, { Size = NS({ { 0, 0 }, { 0.1, 1.2 }, { 0.6, 0.6 }, { 1, 0 } }), Transparency = NS(0), Lifetime = NR(0.5, 0.9), Speed = NR(8, 18),
		SpreadAngle = Vector2.new(70, 70), Drag = 3, Rotation = NR(-15, 15), Color = CS(C(255, 238, 120)), LightEmission = 0.7, Brightness = 2, ZOffset = 0.8 }, 10, 0.03)
	light(c, C(255, 200, 80), 6, 16, 0.45)
end

root.Parent = vfx
local n = 0
for _, d in root:GetDescendants() do if d:IsA("ParticleEmitter") then n += d:GetAttribute("EmitCount") end end
return "KillFx built, total particles all 4 = " .. n
