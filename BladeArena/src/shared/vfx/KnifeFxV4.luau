-- KnifeFxV4 — эффекты на ноже v4 (vfx-v4, 21.11). docs/reports/vfx_knife_v4.md
-- Метод Snowboard FxPro v3: только текстуры художников из Creator Store (flipbook огонь/дым/молнии, звёзды, Beam-молнии),
-- без своих картинок, без Neon-оболочек и Highlight. В игру по умолчанию НЕ подключено.
-- API (клиент):
--   M.apply(knifeModel, name, opts?) -> folder   opts.lite = true: частиц ×0.4 (чужие/летящие ножи)
--   M.clear(knifeModel)
--   M.setVisible(knifeModel, bool)             -- прятать вместе с ножом при броске
--   M.run(knifeModel) -> RBXScriptConnection    -- анимация (орбиты, мерцание молний, блик на острие); Edit и Play
--   M.editEmit(root, dt)                        -- только для превью в Edit: ручной Emit по Rate (Studio не симулирует Rate в Edit)
local RunService = game:GetService("RunService")
local M = {}
M.VERSION = 4
M.VARIANTS = { "VioletFlame", "Starfall", "ThunderEdge", "TempestArc", "VoidInk" }
M.INFO = {
	VioletFlame = { Display = "Violet Flame", Rarity = "Legendary", Ref = "Hypershot Violet Flame (2026)" },
	Starfall = { Display = "Starfall", Rarity = "Epic", Ref = "Hypershot Embossed Flowers / Cosmic Night (2026), TSB gold sparkle" },
	ThunderEdge = { Display = "Thunder Edge", Rarity = "Legendary", Ref = "Sol's RNG beams, Snowboard Thunderstrike" },
	TempestArc = { Display = "Tempest Arc", Rarity = "Mythic", Ref = "RA Mythic Tempest (FP arcs)" },
	VoidInk = { Display = "Void Ink", Rarity = "Mythic", Ref = "JJS ink smoke (Domain 2026)" },
}

local function id(n) return "rbxassetid://" .. tostring(n) end
-- Текстуры: бесплатный пак Creator Store «VFX PACK» (Euphoric Games Community, 112672322113504) + Roblox Particle Pack;
-- те же, что в Snowboard FxPro (проверены там на квадраты/срезы).
local TX = {
	Glow = id(1075864321), -- мягкое круглое гало (Roblox Particle Pack)
	Sparkle = id(1053546634), -- чёткая 4-лучевая звезда (ShazTheAmazingest), чистая альфа
	Spark = id(8037777212), -- тонкая искра
	Streak = id(10439119562), -- длинный штрих (VelocityParallel)
	Specs = id(9997556038), -- пылинки
	Smoke = id(16669188960), -- 4x4 аниме-клубы (тушь)
	FireAnime = id(16676544947), -- 4x4 аниме-пламя
	Bolt2 = id(16951505034), -- 2x2 молния
	Crescent = id(12542784457), -- 4x4 полумесяцы-смазы
	BoltBeam = id(6192240017), -- BertoVFX «Random Lightning» — для Beam
	Line = id(8985611391), -- игла-блик (анаморфный)
}
M.TX = TX

local V = Vector3.new
local rgb = Color3.fromRGB
local function NS(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NumberSequence.new(k) end
local function CS(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return ColorSequence.new(k) end
local function NR(a, b) return NumberRange.new(a, b or a) end
local POP = NS({ { 0, 0 }, { 0.15, 1 }, { 1, 0 } })

local FOLDER = "FxV4"

-- геометрия клинка (в координатах Body: длинная ось Z, острие = Tip.Z) — работает для базы и всех скинов куная
-- масштаб ножа считаем по Grip→Tip (у базы 0.8968): GetScale() у моделей ножей ненадёжен (Kunai 0.04, скины 1)
local NATIVE_GRIP_TIP = 0.8968
local function knifeScale(body)
	local tip, grip = body:FindFirstChild("Tip"), body:FindFirstChild("Grip")
	if tip and grip then return math.max(0.01, (tip.Position.Z - grip.Position.Z) / NATIVE_GRIP_TIP) end
	return body.Size.Z / 1.3838
end
local function blade(body, k)
	local tip = body:FindFirstChild("Tip")
	local zt = (tip and tip.Position.Z or body.Size.Z * 0.5) / k -- в нативных единицах
	local len = 0.56 -- клинок
	return zt, zt - len, len
end

local function mkEmitter(o, parent)
	local p = Instance.new("ParticleEmitter")
	p.Name = o.name or "P"
	p.Texture = o.tex
	if o.fb then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout["Grid" .. o.fb]
		p.FlipbookMode = o.fbLoop and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		if o.fbLoop then p.FlipbookFramerate = NR(o.fps or 20) end
		p.FlipbookStartRandom = o.fbRandom or false
	end
	p.Rate = o.rate or 0
	p.Lifetime = type(o.life) == "table" and NR(o.life[1], o.life[2]) or NR(o.life or 0.4)
	p.Size = o.size or NS({ { 0, 0.1 }, { 1, 0 } })
	p.Transparency = o.tr or NS({ { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } })
	p.Color = o.col or ColorSequence.new(Color3.new(1, 1, 1))
	p.Speed = type(o.speed) == "table" and NR(o.speed[1], o.speed[2]) or NR(o.speed or 0)
	p.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
	p.Acceleration = o.acc or Vector3.zero
	p.Drag = o.drag or 0
	p.Rotation = NR(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360)
	p.RotSpeed = NR(o.rs and o.rs[1] or 0, o.rs and o.rs[2] or 0)
	p.LightEmission = o.le or 1
	p.LightInfluence = 0
	p.Brightness = o.br or 1
	p.ZOffset = o.z or 0
	p.LockedToPart = o.lock ~= false
	p.VelocityInheritance = 0
	p.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	if o.sq then p.Squash = o.sq end
	if o.shape then
		p.Shape = Enum.ParticleEmitterShape.Box
		p.ShapeStyle = o.shape == "volume" and Enum.ParticleEmitterShapeStyle.Volume or Enum.ParticleEmitterShapeStyle.Surface
		p.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end
	p:SetAttribute("BaseRate", p.Rate)
	p.Parent = parent
	return p
end

-- невидимый объём клинка: эмиттеры с Shape=Box дают частицы ПО ВСЕЙ поверхности клинка (как у Hypershot)
local function volume(body, folder, zc, size, name)
	local v = Instance.new("Part")
	v.Name = name or "BladeVolume"
	v.Size = size
	v.Transparency = 1
	v.CanCollide, v.CanQuery, v.CanTouch, v.CastShadow, v.Massless = false, false, false, false, true
	v.Anchored = false
	v:SetAttribute("Zc", zc) -- позиция/сварка ставятся в apply после масштаба
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = body, v
	w.Parent = v
	v.Parent = folder
	return v
end
local function att(body, folder, name, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a:SetAttribute("KnifeFxV4", true)
	a.Parent = body
	-- ссылка, чтобы clear нашёл
	local ref = Instance.new("ObjectValue"); ref.Name = "AttRef"; ref.Value = a; ref.Parent = folder
	return a
end
local function recolor(body, glow, gem)
	for n, c in { Glow = glow, Gem = gem } do
		local p = body:FindFirstChild(n)
		if p and c then
			if p:GetAttribute("FxV4Base") == nil then p:SetAttribute("FxV4Base", p.Color) end
			p.Color = c
		end
	end
end

---------------------------------------------------------------- 5 рецептов (нативный масштаб Kunai, длина ~1.4 stud)
local R = {}

-- 1. Violet Flame — по Hypershot Violet Flame: языки аниме-пламени облизывают весь клинок + мелкие звёзды-блики + тёмная дымка за ним
R.VioletFlame = function(body, f, zt, z0, len)
	local zc = (zt + z0) / 2
	local vol = volume(body, f, zt - 0.47, V(0.15, 0.05, 0.9)) -- клинок + гарда + начало рукояти (как у Hypershot: огонь по всему оружию)
	local flameCol = CS({ { 0, rgb(240, 190, 255) }, { 0.3, rgb(185, 90, 255) }, { 0.7, rgb(120, 40, 235) }, { 1, rgb(60, 15, 150) } })
	mkEmitter({ name = "Flame", tex = TX.FireAnime, fb = "4x4", rate = 40, life = { 0.38, 0.52 }, shape = "surface",
		size = NS({ { 0, 0.08, 0.02 }, { 0.3, 0.24, 0.05 }, { 1, 0.12 } }), tr = NS({ { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } }),
		col = flameCol, speed = { 0.2, 0.4 }, acc = V(0, 1.4, 0), drag = 3, rot = { -25, 25 }, le = 0.35, br = 1.6, z = -0.1 }, vol)
	mkEmitter({ name = "FlameTip", tex = TX.FireAnime, fb = "4x4", rate = 10, life = { 0.3, 0.4 },
		size = NS({ { 0, 0.08 }, { 0.3, 0.22 }, { 1, 0.06 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
		col = flameCol, speed = 0.15, spread = 40, acc = V(0, 0.8, 0), le = 0.8 }, att(body, f, "FxV4_Tip", V(0, 0, zt - 0.06)))
	mkEmitter({ name = "Haze", tex = TX.Smoke, fb = "4x4", rate = 6, life = { 0.6, 0.8 }, shape = "volume",
		size = NS({ { 0, 0.28 }, { 1, 0.5 } }), tr = NS({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
		col = CS({ { 0, rgb(60, 20, 110) }, { 1, rgb(25, 8, 50) } }), speed = 0.05, acc = V(0, 0.3, 0), le = 0, z = -0.25, lock = false }, vol)
	mkEmitter({ name = "Twinkle", tex = TX.Sparkle, rate = 5, life = { 0.35, 0.5 }, shape = "surface",
		size = NS({ { 0, 0 }, { 0.2, 0.16 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 1, 0.2 } }),
		col = CS({ { 0, rgb(255, 255, 255) }, { 1, rgb(230, 190, 255) } }), rs = { -90, 90 }, le = 1, z = 0.1 }, vol)
	mkEmitter({ name = "Halo", tex = TX.Glow, rate = 5, life = { 0.8, 1 }, shape = "volume",
		size = NS({ { 0, 0.7 }, { 1, 0.9 } }), tr = NS({ { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(150, 70, 255)), le = 1, z = -0.35 }, vol)
	recolor(body, rgb(200, 120, 255), rgb(255, 230, 255))
end

-- 2. Starfall — космос (под Galaxy): мерцающие 4-лучевые звёзды трёх цветов по клинку, звёздная пыль, туманность-гало, блик на острие
R.Starfall = function(body, f, zt, z0, len)
	local zc = (zt + z0) / 2
	local vol = volume(body, f, zt - 0.45, V(0.17, 0.06, 0.88))
	for i, c in { rgb(255, 214, 90), rgb(255, 110, 210), rgb(110, 230, 255) } do
		mkEmitter({ name = "Star" .. i, tex = TX.Sparkle, rate = 5, life = { 0.45, 0.7 }, shape = "surface",
			size = NS({ { 0, 0 }, { 0.15, i == 1 and 0.24 or 0.17 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 1, 0.1 } }),
			col = ColorSequence.new(c), speed = { 0.02, 0.08 }, rs = { -120, 120 }, le = 1, br = 0.9, z = 0.1 }, vol) -- le<1 → виден фон текстуры (серые квадраты)
	end
	mkEmitter({ name = "Dust", tex = TX.Glow, rate = 10, life = { 0.8, 1.2 }, shape = "volume",
		size = NS({ { 0, 0.07 }, { 1, 0.03 } }), tr = NS({ { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }),
		col = CS({ { 0, rgb(255, 160, 235) }, { 0.5, rgb(170, 140, 255) }, { 1, rgb(120, 220, 255) } }),
		speed = { 0.05, 0.15 }, spread = 180, drag = 1.5, le = 1, lock = false }, vol)
	mkEmitter({ name = "Nebula", tex = TX.Glow, rate = 4.5, life = { 1, 1.4 }, shape = "volume",
		size = NS({ { 0, 0.65 }, { 1, 0.85 } }), tr = NS({ { 0, 1 }, { 0.35, 0.84 }, { 1, 1 } }),
		col = CS({ { 0, rgb(110, 60, 255) }, { 1, rgb(255, 80, 200) } }), le = 1, z = -0.35 }, vol)
	local tip = att(body, f, "FxV4_Tip", V(0, 0, zt))
	mkEmitter({ name = "TipGlint", tex = TX.Sparkle, rate = 0, life = 0.45, size = NS({ { 0, 0 }, { 0.15, 0.5 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 1, 0 } }), col = ColorSequence.new(rgb(255, 245, 220)), rot = { 0, 0 }, rs = { 90, 90 }, le = 1, z = 0.2 }, tip)
	f:SetAttribute("TipEvery", 2.4)
	recolor(body, rgb(255, 120, 220), rgb(120, 230, 255))
end

-- 3. Thunder Edge — молнии Beam по обеим кромкам (мерцают, форма меняется каждые 0.05 с) + треск flipbook-молний + искры с острия
R.ThunderEdge = function(body, f, zt, z0, len)
	local zc = (zt + z0) / 2
	local vol = volume(body, f, zt - 0.4, V(0.14, 0.05, 0.78))
	local boltCol = CS({ { 0, rgb(255, 255, 255) }, { 0.5, rgb(140, 235, 255) }, { 1, rgb(70, 140, 255) } })
	for i, sx in { 1, -1 } do
		local a0 = att(body, f, "FxV4_B" .. i .. "a", V(0.075 * sx, 0, z0 + 0.04))
		local a1 = att(body, f, "FxV4_B" .. i .. "b", V(0, 0, zt + 0.02))
		local b = Instance.new("Beam")
		b.Name = "Bolt" .. i
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture = TX.BoltBeam
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureLength = 1
		b.Width0, b.Width1 = 0.24, 0.13
		b.FaceCamera = true
		b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 2
		b.Color = boltCol
		b.Transparency = NS({ { 0, 0.15 }, { 0.8, 0.1 }, { 1, 0.6 } })
		b.Segments = 12
		b.ZOffset = 0.05
		b:SetAttribute("Flicker", true)
		b.Parent = f
	end
	mkEmitter({ name = "Crackle", tex = TX.Bolt2, fb = "2x2", rate = 11, life = { 0.1, 0.16 }, shape = "surface",
		size = NS({ { 0, 0.26 }, { 1, 0.34 } }), tr = NS({ { 0, 0 }, { 1, 0.6 } }), col = boltCol, le = 1, z = 0.1 }, vol)
	local tip = att(body, f, "FxV4_Tip", V(0, 0, zt))
	mkEmitter({ name = "TipSparks", tex = TX.Spark, rate = 0, life = { 0.12, 0.22 }, size = NS({ { 0, 0.07 }, { 1, 0 } }),
		col = boltCol, speed = { 1.5, 2.6 }, spread = 70, drag = 8, orient = Enum.ParticleOrientation.VelocityParallel,
		sq = NS({ { 0, 1.5 }, { 1, 0.5 } }), le = 1, lock = false }, tip)
	mkEmitter({ name = "Halo", tex = TX.Glow, rate = 4, life = { 0.5, 0.7 }, shape = "volume",
		size = NS({ { 0, 0.6 }, { 1, 0.75 } }), tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(80, 170, 255)), le = 1, z = -0.35 }, vol)
	f:SetAttribute("TipEvery", 0.9)
	recolor(body, rgb(150, 235, 255), rgb(255, 255, 255))
end

-- 4. Tempest Arc — как Mythic Tempest RA: 2 ленты-дуги ветра кружат вокруг клинка + полумесяцы-смазы + штрихи ветра
R.TempestArc = function(body, f, zt, z0, len)
	local zc = (zt + z0) / 2
	local vol = volume(body, f, zt - 0.4, V(0.16, 0.06, 0.78))
	local windCol = CS({ { 0, rgb(255, 255, 255) }, { 0.4, rgb(150, 255, 235) }, { 1, rgb(40, 190, 255) } })
	for i = 1, 2 do
		local a0 = att(body, f, "FxV4_O" .. i .. "a", V(0, 0, zc))
		local a1 = att(body, f, "FxV4_O" .. i .. "b", V(0, 0, zc))
		a0:SetAttribute("Orbit", i); a1:SetAttribute("Orbit", i); a1:SetAttribute("Outer", true)
		local t = Instance.new("Trail")
		t.Name = "Arc" .. i
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.22
		t.MinLength = 0
		t.FaceCamera = false
		t.LightEmission, t.LightInfluence, t.Brightness = 1, 0, 1.6
		t.Color = windCol
		t.Transparency = NS({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } })
		t.WidthScale = NS({ { 0, 1 }, { 1, 0 } })
		t.Parent = f
	end
	mkEmitter({ name = "Crescent", tex = TX.Crescent, fb = "4x4", rate = 4, life = { 0.25, 0.32 }, shape = "volume",
		size = NS({ { 0, 0.36 }, { 1, 0.56 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }), col = windCol,
		rot = { 0, 360 }, rs = { 300, 500 }, le = 1, z = 0.1 }, vol)
	mkEmitter({ name = "Gust", tex = TX.Streak, rate = 9, life = { 0.15, 0.25 }, shape = "surface",
		size = NS({ { 0, 0.06 }, { 1, 0 } }), tr = NS({ { 0, 0.2 }, { 1, 1 } }), col = windCol, speed = { 0.8, 1.3 }, drag = 4,
		orient = Enum.ParticleOrientation.VelocityParallel, sq = NS({ { 0, 2 }, { 1, 1 } }), le = 1 }, vol)
	mkEmitter({ name = "Halo", tex = TX.Glow, rate = 3.5, life = { 0.7, 0.9 }, shape = "volume",
		size = NS({ { 0, 0.55 }, { 1, 0.7 } }), tr = NS({ { 0, 1 }, { 0.3, 0.84 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(60, 220, 230)), le = 1, z = -0.35 }, vol)
	recolor(body, rgb(140, 255, 235), rgb(255, 255, 255))
end

-- 5. Void Ink — тёмная «чернильная» аура (не светится — читается на светлой карте) + маджента-искры разлома + блик
R.VoidInk = function(body, f, zt, z0, len)
	local zc = (zt + z0) / 2
	local vol = volume(body, f, zt - 0.47, V(0.15, 0.05, 0.9))
	mkEmitter({ name = "Ink", tex = TX.Smoke, fb = "4x4", rate = 24, life = { 0.45, 0.6 }, shape = "surface",
		size = NS({ { 0, 0.14, 0.04 }, { 0.4, 0.32 }, { 1, 0.42 } }), tr = NS({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
		col = CS({ { 0, rgb(40, 10, 60) }, { 1, rgb(10, 0, 20) } }), speed = { 0.08, 0.2 }, acc = V(0, 0.5, 0), drag = 2,
		le = 0, z = -0.05 }, vol)
	mkEmitter({ name = "RiftSparks", tex = TX.Spark, rate = 9, life = { 0.18, 0.3 }, shape = "surface",
		size = NS({ { 0, 0.09 }, { 1, 0 } }), col = CS({ { 0, rgb(255, 220, 255) }, { 0.4, rgb(255, 60, 200) }, { 1, rgb(160, 20, 255) } }),
		speed = { 0.4, 0.8 }, drag = 5, orient = Enum.ParticleOrientation.VelocityParallel, sq = NS({ { 0, 1.6 }, { 1, 0.6 } }),
		le = 1, z = 0.1 }, vol)
	mkEmitter({ name = "Rim", tex = TX.Glow, rate = 4.5, life = { 0.6, 0.8 }, shape = "volume",
		size = NS({ { 0, 0.6 }, { 1, 0.75 } }), tr = NS({ { 0, 1 }, { 0.3, 0.82 }, { 1, 1 } }),
		col = ColorSequence.new(rgb(230, 40, 180)), le = 1, z = -0.4 }, vol)
	local tip = att(body, f, "FxV4_Tip", V(0, 0, zt))
	mkEmitter({ name = "TipGlint", tex = TX.Sparkle, rate = 0, life = 0.4, size = NS({ { 0, 0 }, { 0.15, 0.4 }, { 1, 0 } }),
		tr = NS({ { 0, 0 }, { 1, 0 } }), col = ColorSequence.new(rgb(255, 120, 230)), rot = { 0, 0 }, rs = { 120, 120 }, le = 1, z = 0.2 }, tip)
	f:SetAttribute("TipEvery", 3)
	recolor(body, rgb(255, 50, 190), rgb(170, 30, 255))
end

---------------------------------------------------------------- API
function M.clear(knife)
	local body = knife:FindFirstChild("Body"); if not body then return end
	local f = body:FindFirstChild(FOLDER)
	if f then
		for _, r in f:GetChildren() do if r.Name == "AttRef" and r.Value then r.Value:Destroy() end end
		f:Destroy()
	end
	for _, n in { "Glow", "Gem" } do
		local p = body:FindFirstChild(n)
		if p and p:GetAttribute("FxV4Base") then p.Color = p:GetAttribute("FxV4Base"); p:SetAttribute("FxV4Base", nil) end
	end
end

function M.apply(knife, name, opts)
	opts = opts or {}
	local recipe = R[name]; assert(recipe, "KnifeFxV4: no variant " .. tostring(name))
	M.clear(knife)
	local body = knife:FindFirstChild("Body"); assert(body, "KnifeFxV4: no Body")
	local k = knifeScale(body)
	local f = Instance.new("Folder")
	f.Name = FOLDER
	f:SetAttribute("Variant", name)
	f.Parent = body
	local zt, z0, len = blade(body, k)
	f:SetAttribute("Zc", (zt + z0) / 2)
	f:SetAttribute("Len", len)
	recipe(body, f, zt, z0, len) -- рецепт в нативных единицах Kunai
	-- масштаб под нож (витрина ×3, вьюмодель ×0.42 …)
	local function sc(seq) local kp = {} for _, p in seq.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end return NumberSequence.new(kp) end
	for _, d in f:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.Size = sc(d.Size)
			d.Speed = NumberRange.new(d.Speed.Min * k, d.Speed.Max * k)
			d.Acceleration *= k
			d.ZOffset *= k
			if opts.lite then d.Rate *= 0.4; d:SetAttribute("BaseRate", d.Rate) end
		elseif d:IsA("Beam") then
			d.Width0 *= k; d.Width1 *= k; d.ZOffset *= k
		elseif d:IsA("BasePart") then
			local zc = (d:GetAttribute("Zc") or 0) * k
			d.Size *= k
			d.CFrame = body.CFrame * CFrame.new(0, 0, zc)
			local w = d:FindFirstChildOfClass("Weld"); if w then w.C0 = CFrame.new(0, 0, zc) end
		elseif d:IsA("ObjectValue") and d.Value and d.Value:IsA("Attachment") then
			d.Value.Position *= k
		end
	end
	f:SetAttribute("FxScale", k)
	return f
end

local function fxItems(knife)
	local body = knife:FindFirstChild("Body"); if not body then return nil end
	return body:FindFirstChild(FOLDER), body
end

function M.setVisible(knife, on)
	local f = fxItems(knife); if not f then return end
	for _, d in f:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then d.Enabled = on end
	end
end

-- Edit-превью: Studio не симулирует Rate в Edit → ручной Emit (используют PreviewDriver витрины)
local acc = setmetatable({}, { __mode = "k" })
function M.editEmit(root, dt)
	for _, p in root:GetDescendants() do
		if p:IsA("ParticleEmitter") and p.Enabled and p.Rate > 0 then
			local a = (acc[p] or math.random()) + p.Rate * dt
			local n = math.floor(a)
			if n > 0 then p:Emit(n) end
			acc[p] = a - n
		end
	end
end

-- анимация одного ножа
function M.run(knife)
	local f, body = fxItems(knife); if not f then return nil end
	local s = f:GetAttribute("FxScale") or 1
	local zc = f:GetAttribute("Zc") or 0.4
	local len = f:GetAttribute("Len") or 0.56
	local every = f:GetAttribute("TipEvery")
	local orbit, beams, tipEm = {}, {}, {}
	for _, r in f:GetChildren() do
		if r.Name == "AttRef" and r.Value and r.Value:GetAttribute("Orbit") then table.insert(orbit, r.Value) end
	end
	for _, d in f:GetDescendants() do
		if d:IsA("Beam") and d:GetAttribute("Flicker") then table.insert(beams, d) end
		if d:IsA("ParticleEmitter") and (d.Name == "TipGlint" or d.Name == "TipFlare" or d.Name == "TipSparks") then table.insert(tipEm, d) end
	end
	local t, nextFlick, nextTip = math.random() * 10, 0, (every or 0) * math.random()
	local rng = Random.new()
	return RunService.Heartbeat:Connect(function(dt)
		if not f.Parent then return end
		t += dt
		-- орбиты Tempest: 2 дуги в противофазе, радиус «дышит», дуга ходит вдоль клинка
		for _, a in orbit do
			local i = a:GetAttribute("Orbit")
			local th = t * 7.5 + (i == 2 and math.pi or 0)
			local r = (0.19 + 0.04 * math.sin(t * 2.3 + i)) * s
			if a:GetAttribute("Outer") then r += 0.05 * s end
			local z = (zc + math.sin(t * 1.7 + i * 2) * len * 0.32) * s -- zc/len в нативных единицах
			a.Position = V(math.cos(th) * r, math.sin(th) * r * 0.75, z)
		end
		-- молнии: новая форма каждые ~0.05 с, иногда гаснут (очереди треска)
		if #beams > 0 and t >= nextFlick then
			nextFlick = t + 0.045
			for _, b in beams do
				b.CurveSize0 = rng:NextNumber(-0.12, 0.12) * s
				b.CurveSize1 = rng:NextNumber(-0.12, 0.12) * s
				b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, rng:NextNumber() < 0.18 and 1 or 0.1),
					NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 0.6) })
			end
		end
		-- блик / искры на острие
		if every and t >= nextTip then
			nextTip = t + every * rng:NextNumber(0.8, 1.3)
			for _, e in tipEm do if e.Enabled then e:Emit(e.Name == "TipSparks" and rng:NextInteger(3, 6) or 1) end end
		end
	end)
end

return M
