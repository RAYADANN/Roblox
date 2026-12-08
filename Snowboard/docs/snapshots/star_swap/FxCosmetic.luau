--!nonstrict
-- FxCosmetic (owner: vfx, 10.11) — sold cosmetic effects (GDD «Объём недели и монетизация»: effects are sold and seen by
-- everyone). Builds the templates ReplicatedStorage.Assets.Vfx.Cosmetic.<Slot>.<Id> in code (same result in Edit via
-- tools/build_vfx_cosmetics.luau and at runtime when the place copy is missing / older than VERSION), plus a frozen
-- «key frame» model per Id for the LOCKER ViewportFrame (Assets.FxPreview.<Id>: particles do not render in a VPF).
-- Textures: free artist images from the Creator Store only (ids + authors in docs/reports/vfx_cosmetics.md).
-- Template formats (read by Fx.luau):
--   Trail/<Id>      Folder: Trail «Ribbon» (Attachment0/1 set by Fx across the board tail = flat band) + Attachment «Emit»
--                   with continuous emitters (attr MaxRate). Folder attrs: Width, Lift (studs). TrailBasic = default.
--   Landing/<Id>, UberFx/<Id>, CrashFinisher/<Id>   Folder of Attachments (attr Flat = on the snow, Lift = studs above
--                   the hit point, AimUp = ignore the travel dir) → ParticleEmitters with attrs Emit (count), Delay (s).
local FxCosmetic = {}
FxCosmetic.VERSION = 5 -- v5 (vfx-v4 11.11): +TrailSakura/TrailNeon/TrailVoid, +FinStarburst/FinSnowman (one-shots in FxPro); v4 (visual-fix 11.11): new snowflake texture, LightEmission 1 on flakes; v3 (vfx-v2 10.11): one-shots rebuilt; 3D layers in shared/FxShapes

-- image ids (Decal → Image resolved in Studio; decals kept in ServerStorage._VfxLib)
local IMG = {
	Dot = "rbxassetid://242109931", -- JDLENL «snowflake particle test» (soft dot)
	Flake = "rbxassetid://1190797289", -- SeeMoreHearts «Detailed Elegant Snowflake Particle Emitter» (decal 1190797293), real alpha (visual-fix; old 575880543 had a baked checkerboard)
	Shine = "rbxassetid://122000198974865", -- Galaxydude1134 «Shine» (4-point glint)
	Burst = "rbxassetid://6490035152", -- Vupatu «star sparkle particle» (core flash)
	Ring = "rbxassetid://70668101542387", -- vulcanicoo_684 «White ring shockwave»
	Puff8 = "rbxassetid://11632052078", -- kirbyzaz «Cartoony smoke» 8×8
	Smoke4 = "rbxassetid://13346862770", -- kirbyzaz «Transparent smoke 2» 4×4
	Confetti8 = "rbxassetid://100372830113463", -- Vallinologia «Confetti Explosion Flipbook» 8×8
	Fire8 = "rbxassetid://11205700865", -- iiRainbowTaco «Fire particle flipbook 2» 8×8 (decal 11205700890)
	Bolt = "rbxassetid://6192240017", -- BertoVFX «Random Lightning» (decal 6192240029)
	BoltBig = "rbxassetid://85629326514975", -- legostudio11 «lightning» (decal 118177770863520)
	Skull = "rbxassetid://128423845243530", -- alsoaguy «death-skull» (game-icons.net, decal 121058248316022)
	Star5 = "rbxassetid://1079347435", -- Petrovolt «Star Particle» (orange cartoon star, decal 1079347437)
	Sparkle = "rbxassetid://127699514777871", -- ShazTheAmazingest «star particle (fixed again)» crisp 4-point (decal 131301121212883)
	Explo8 = "rbxassetid://13651663811", -- Outlaw_Sinister «Explosion Flipbook» 8×8 (decal 13651663861)
	-- vfx-v4 11.11
	Petal = "rbxassetid://243344623", -- pikatwo64 «Sakura Petal» (decal 243344624), real alpha
	Snowman = "rbxassetid://11932370255", -- KAN1TAHH «Snowman» drawing (decal 11932370308, 2022), real alpha
	Streak = "rbxassetid://10439119562", -- «VFX PACK» (Euphoric Games Community) long streak, black bg → LightEmission 1 only
	Ink = "rbxassetid://16669188960", -- «VFX PACK» 4×4 anime smoke clumps, alpha (dark wisps, LightEmission 0)
}
FxCosmetic.IMG = IMG

local NS, CS, R = NumberSequence.new, ColorSequence.new, NumberRange.new
local rgb = Color3.fromRGB
local function ns(t)
	local k = {}
	for _, p in t do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NS(k)
end
local function cs(t)
	local k = {}
	for _, p in t do
		table.insert(k, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return CS(k)
end
local C = {
	White = Color3.new(1, 1, 1),
	Snow = rgb(236, 246, 255),
	Ice = rgb(110, 214, 255),
	IceDeep = rgb(40, 130, 255),
	Frost = rgb(190, 236, 255),
	GoldHot = rgb(255, 244, 170),
	Gold = rgb(255, 205, 60),
	Amber = rgb(255, 170, 40),
	Orange = rgb(255, 140, 30),
	Fire = rgb(255, 84, 30),
	FireDeep = rgb(190, 24, 16),
	Violet = rgb(170, 90, 255),
	Indigo = rgb(70, 60, 200),
	Pink = rgb(255, 90, 200),
	Cyan = rgb(80, 240, 255),
	Smoke = rgb(110, 110, 124),
	SmokeDark = rgb(60, 58, 66),
	Bone = rgb(250, 248, 236),
}
local RAINBOW = cs({ { 0, rgb(255, 70, 90) }, { 0.2, rgb(255, 170, 40) }, { 0.4, rgb(255, 235, 70) }, { 0.6, rgb(70, 230, 120) },
	{ 0.8, rgb(70, 170, 255) }, { 1, rgb(190, 90, 255) } })
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local PAR = Enum.ParticleOrientation.VelocityParallel
local FB8, FB4 = Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookLayout.Grid4x4
local ONESHOT = Enum.ParticleFlipbookMode.OneShot

local function att(parent: Instance, name: string, attrs)
	local a = Instance.new("Attachment")
	a.Name = name
	for k, v in attrs or {} do
		a:SetAttribute(k, v)
	end
	a.Parent = parent
	return a
end

-- emitter with studio defaults that read as «crafted»: no light influence, off, rate 0; props override
local function E(a: Attachment, name: string, tex: string, props, attrs)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = tex
	e.Enabled = false
	e.Rate = 0
	e.LightInfluence = 0
	e.LightEmission = 0.6
	e.Speed = R(0)
	e.SpreadAngle = Vector2.zero
	e.Lifetime = R(0.5)
	e.Rotation = R(0, 360)
	for k, v in props do
		e[k] = v
	end
	for k, v in attrs or {} do
		e:SetAttribute(k, v)
	end
	e.Parent = a
	return e
end

-- ══ TRAIL (rider rig) ═════════════════════════════════════════════════════════════════════════════════════════════
-- A standard Roblox Trail: two Attachments across the board tail (left / right rail, Width apart, Lift above the snow),
-- a flat band behind the board (reads from the chase camera above), plus optional «Emit» particles at the tail.
-- TrailBasic = the default for everyone (no Fx_Trail); the others are variants of it (colour, width, life, particles).
-- Folder attrs: Width (studs between the attachments), Lift (studs above the deck bottom). On while riding > 18 studs/s
-- and in the air; in the air the trick spirals also take the Ribbon colour.
local T = {}
local function ribbon(f: Folder, width: number, props)
	f:SetAttribute("Width", width)
	f:SetAttribute("Lift", 0.15)
	local t = Instance.new("Trail")
	t.Name = "Ribbon"
	t.FaceCamera = false
	t.LightInfluence = 0
	t.Lifetime = 0.8
	t.MinLength = 0.1
	t.WidthScale = ns({ { 0, 1 }, { 1, 0.35 } })
	t.Enabled = false
	for k, v in props do
		t[k] = v
	end
	t.Parent = f
	return t
end
-- Basic (default, not sold): plain white band, the classic Roblox trail
T.TrailBasic = function(f)
	ribbon(f, 1.4, { Color = cs({ { 0, C.White }, { 1, C.Frost } }), Transparency = ns({ { 0, 0.45 }, { 0.5, 0.7 }, { 1, 1 } }), LightEmission = 0.2, Lifetime = 0.6 })
end
-- Snow (Common): wider soft white-ice band + drifting snowflakes
T.TrailSnow = function(f)
	ribbon(f, 1.8, { Color = cs({ { 0, C.White }, { 1, C.Ice } }), Transparency = ns({ { 0, 0.2 }, { 0.6, 0.55 }, { 1, 1 } }), LightEmission = 0.35, Lifetime = 0.9 })
	local a = att(f, "Emit")
	E(a, "Flakes", IMG.Flake, { Size = ns({ { 0, 0 }, { 0.12, 0.9, 0.25 }, { 1, 0.3 } }), Transparency = ns({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }),
		Lifetime = R(1, 1.4), Speed = R(3, 7), SpreadAngle = Vector2.new(70, 70), Drag = 2, Acceleration = Vector3.new(0, -3, 0),
		RotSpeed = R(-90, 90), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 1, VelocityInheritance = 0.1 }, { MaxRate = 22 })
end
-- Ice (Uncommon): crisp blue band + 4-point glints + frost dust
T.TrailIce = function(f)
	ribbon(f, 1.8, { Color = cs({ { 0, C.White }, { 0.25, C.Ice }, { 1, C.IceDeep } }), Transparency = ns({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } }), LightEmission = 0.8, Lifetime = 0.9 })
	local a = att(f, "Emit")
	E(a, "Glints", IMG.Shine, { Size = ns({ { 0, 0 }, { 0.2, 1.4, 0.4 }, { 1, 0 } }), Lifetime = R(0.4, 0.7), Speed = R(2, 5), SpreadAngle = Vector2.new(90, 90),
		Drag = 3, RotSpeed = R(-60, 60), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { MaxRate = 18 })
	E(a, "Frost", IMG.Dot, { Size = ns({ { 0, 0.5, 0.15 }, { 1, 0 } }), Transparency = ns({ { 0, 0.05 }, { 1, 1 } }), Lifetime = R(0.5, 0.9),
		Speed = R(2, 6), SpreadAngle = Vector2.new(70, 70), Drag = 2, Color = cs({ { 0, C.Frost }, { 1, C.IceDeep } }), LightEmission = 0.8 }, { MaxRate = 30 })
end
-- Fire (Rare): hot band + licking flames (flipbook) + rising embers. Flames glow, nothing smoky.
T.TrailFire = function(f)
	ribbon(f, 2, { Color = cs({ { 0, C.GoldHot }, { 0.3, C.Orange }, { 1, C.FireDeep } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.45 }, { 1, 1 } }), LightEmission = 1, Lifetime = 0.7 })
	local a = att(f, "Emit")
	E(a, "Flames", IMG.Fire8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 2.2, 0.4 }, { 1, 1 } }),
		Transparency = ns({ { 0, 0 }, { 0.75, 0.25 }, { 1, 1 } }), Lifetime = R(0.4, 0.6), Speed = R(2, 5), SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, 10, 0), Rotation = R(-15, 15), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1, VelocityInheritance = 0.1 }, { MaxRate = 32 })
	E(a, "Embers", IMG.Dot, { Size = ns({ { 0, 0.35, 0.1 }, { 1, 0 } }), Lifetime = R(0.6, 1), Speed = R(4, 9), SpreadAngle = Vector2.new(60, 60), Drag = 1.5,
		Acceleration = Vector3.new(0, 8, 0), Color = cs({ { 0, C.GoldHot }, { 0.5, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1 }, { MaxRate = 24 })
end
-- Rainbow (Epic): wide neon rainbow band + candy sparkles
T.TrailRainbow = function(f)
	ribbon(f, 2.4, { Color = RAINBOW, Transparency = ns({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), LightEmission = 0.9, Lifetime = 1,
		WidthScale = ns({ { 0, 1 }, { 1, 0.6 } }) })
	local a = att(f, "Emit")
	E(a, "Stars", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.15, 1.1, 0.3 }, { 1, 0 } }), Lifetime = R(0.6, 0.9), Speed = R(3, 6), SpreadAngle = Vector2.new(80, 80),
		Drag = 2, RotSpeed = R(-140, 140), Color = RAINBOW, LightEmission = 0.8 }, { MaxRate = 16 })
	E(a, "Glints", IMG.Shine, { Size = ns({ { 0, 0 }, { 0.3, 1 }, { 1, 0 } }), Lifetime = R(0.3, 0.45), Speed = R(1, 3), SpreadAngle = Vector2.new(90, 90),
		Color = cs({ { 0, C.White }, { 1, C.Pink } }), LightEmission = 1 }, { MaxRate = 10 })
end
-- VIP Gold (Epic): rich gold band + cartoon stars + coin glints (status look)
T.TrailGold = function(f)
	ribbon(f, 2, { Color = cs({ { 0, C.GoldHot }, { 0.4, C.Gold }, { 1, C.Amber } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.4 }, { 1, 1 } }), LightEmission = 0.9, Lifetime = 0.9 })
	local a = att(f, "Emit")
	E(a, "Stars", IMG.Star5, { Size = ns({ { 0, 0 }, { 0.15, 0.9, 0.2 }, { 1, 0 } }), Lifetime = R(0.7, 1), Speed = R(3, 6), SpreadAngle = Vector2.new(70, 70),
		Drag = 2, Acceleration = Vector3.new(0, -4, 0), RotSpeed = R(-120, 120), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 0.35 }, { MaxRate = 12 })
	E(a, "Coins", IMG.Shine, { Size = ns({ { 0, 0 }, { 0.2, 1.2 }, { 1, 0 } }), Lifetime = R(0.35, 0.55), Speed = R(1, 3), SpreadAngle = Vector2.new(90, 90),
		RotSpeed = R(-60, 60), Color = cs({ { 0, C.White }, { 1, C.Gold } }), LightEmission = 1 }, { MaxRate = 16 })
end
-- Lightning (Legendary): bright white-cyan band + flickering zigzag bolts + electric sparks
T.TrailLightning = function(f)
	ribbon(f, 1.6, { Color = cs({ { 0, C.White }, { 0.3, C.Cyan }, { 1, C.Violet } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }), LightEmission = 1, Lifetime = 0.6 })
	local a = att(f, "Emit")
	E(a, "Bolts", IMG.Bolt, { Size = ns({ { 0, 2.6, 0.6 }, { 1, 2 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } }), Lifetime = R(0.08, 0.16),
		Speed = R(0.5), SpreadAngle = Vector2.new(180, 180), Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { MaxRate = 26 })
	E(a, "Sparks", IMG.Shine, { Size = ns({ { 0, 0.8, 0.2 }, { 1, 0 } }), Lifetime = R(0.15, 0.3), Speed = R(6, 12), SpreadAngle = Vector2.new(90, 90), Drag = 6,
		Color = cs({ { 0, C.White }, { 1, C.Violet } }), LightEmission = 1 }, { MaxRate = 22 })
end

-- ── vfx-v4 11.11: Weekly trails (same recipe as the approved v1 trails: ribbon + 2–3 light particle layers) ──
-- Sakura (Epic): white → blossom pink → rose band + fluttering petals (Squash flutter) + soft pink glints
T.TrailSakura = function(f)
	ribbon(f, 2.2, { Color = cs({ { 0, rgb(255, 228, 240) }, { 0.2, rgb(255, 140, 196) }, { 1, rgb(220, 60, 140) } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		LightEmission = 0.3, Lifetime = 1, WidthScale = ns({ { 0, 1 }, { 1, 0.45 } }) })
	local a = att(f, "Emit")
	E(a, "Petals", IMG.Petal, { Size = ns({ { 0, 0 }, { 0.1, 1.1, 0.3 }, { 1, 0.8 } }), Transparency = ns({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Squash = ns({ { 0, 0 }, { 0.2, 0.55 }, { 0.4, -0.35 }, { 0.6, 0.55 }, { 0.8, -0.35 }, { 1, 0.3 } }), Lifetime = R(1.2, 1.8), Speed = R(3, 7),
		SpreadAngle = Vector2.new(80, 80), Drag = 1.6, Acceleration = Vector3.new(1.5, -2.5, 0), RotSpeed = R(-200, 200),
		Color = cs({ { 0, rgb(255, 215, 232) }, { 1, rgb(255, 165, 205) } }), LightEmission = 0.1, VelocityInheritance = 0.1 }, { MaxRate = 20 })
	E(a, "Glints", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.25, 0.9, 0.25 }, { 1, 0 } }), Lifetime = R(0.35, 0.6), Speed = R(1, 3), SpreadAngle = Vector2.new(90, 90),
		RotSpeed = R(-90, 90), Color = cs({ { 0, C.White }, { 1, rgb(255, 150, 205) } }), LightEmission = 1 }, { MaxRate = 9 })
end
-- Neon (Epic): sharp synthwave band cyan → blue → magenta + speed streaks (cyan / pink, one colour per emitter)
T.TrailNeon = function(f)
	ribbon(f, 1.5, { Color = cs({ { 0, C.White }, { 0.08, rgb(60, 245, 255) }, { 0.4, rgb(110, 90, 255) }, { 0.7, rgb(255, 50, 210) }, { 1, rgb(255, 50, 210) } }),
		Transparency = ns({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }), LightEmission = 1, Lifetime = 0.75, WidthScale = ns({ { 0, 1 }, { 0.6, 0.6 }, { 1, 0.15 } }) })
	local a = att(f, "Emit")
	E(a, "StreakCyan", IMG.Streak, { Orientation = PAR, Size = ns({ { 0, 2.3 }, { 1, 0 } }), Lifetime = R(0.3, 0.45), Speed = R(9, 16),
		SpreadAngle = Vector2.new(35, 35), Drag = 3, Color = cs({ { 0, rgb(150, 250, 255) }, { 0.3, rgb(40, 235, 255) }, { 1, rgb(40, 235, 255) } }), LightEmission = 1 }, { MaxRate = 18 })
	E(a, "StreakPink", IMG.Streak, { Orientation = PAR, Size = ns({ { 0, 2 }, { 1, 0 } }), Lifetime = R(0.3, 0.45), Speed = R(9, 16),
		SpreadAngle = Vector2.new(35, 35), Drag = 3, Color = cs({ { 0, rgb(255, 170, 240) }, { 0.3, rgb(255, 50, 210) }, { 1, rgb(255, 50, 210) } }), LightEmission = 1 }, { MaxRate = 16 })
	E(a, "Flicker", IMG.Sparkle, { Size = ns({ { 0, 0.9 }, { 1, 0 } }), Lifetime = R(0.1, 0.18), Speed = R(0.5, 2), SpreadAngle = Vector2.new(90, 90),
		Color = cs({ { 0, C.White }, { 1, rgb(140, 240, 255) } }), LightEmission = 1 }, { MaxRate = 10 })
end
-- Void (Legendary): dark violet band (not glowing — reads on bright snow) + ink wisps + magenta rift glints + violet motes
T.TrailVoid = function(f)
	ribbon(f, 2.2, { Color = cs({ { 0, rgb(200, 90, 255) }, { 0.15, rgb(70, 24, 130) }, { 0.6, rgb(26, 10, 48) }, { 1, rgb(10, 4, 20) } }),
		Transparency = ns({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), LightEmission = 0.15, Lifetime = 1.1, WidthScale = ns({ { 0, 1 }, { 1, 0.5 } }) })
	local a = att(f, "Emit")
	E(a, "Wisps", IMG.Ink, { FlipbookLayout = FB4, FlipbookMode = ONESHOT, Size = ns({ { 0, 1, 0.25 }, { 0.5, 2 }, { 1, 2.4 } }),
		Transparency = ns({ { 0, 0.25 }, { 0.6, 0.5 }, { 1, 1 } }), Lifetime = R(0.5, 0.8), Speed = R(3, 6), SpreadAngle = Vector2.new(70, 70), Drag = 2,
		Acceleration = Vector3.new(0, 3, 0), RotSpeed = R(-40, 40), Color = cs({ { 0, rgb(40, 14, 70) }, { 1, rgb(14, 6, 26) } }), LightEmission = 0 }, { MaxRate = 12 })
	E(a, "Rift", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.2, 1.3, 0.3 }, { 1, 0 } }), Lifetime = R(0.3, 0.5), Speed = R(2, 5), SpreadAngle = Vector2.new(90, 90),
		Drag = 3, RotSpeed = R(-120, 120), Color = cs({ { 0, C.White }, { 1, rgb(255, 70, 230) } }), LightEmission = 1 }, { MaxRate = 12 })
	E(a, "Motes", IMG.Dot, { Size = ns({ { 0, 0.4, 0.12 }, { 1, 0 } }), Lifetime = R(0.7, 1.1), Speed = R(3, 7), SpreadAngle = Vector2.new(70, 70), Drag = 2,
		Acceleration = Vector3.new(0, 4, 0), Color = cs({ { 0, rgb(220, 140, 255) }, { 1, rgb(120, 40, 220) } }), LightEmission = 1 }, { MaxRate = 18 })
end

-- ══ v2 ONE-SHOTS (vfx-v2 10.11): particle layers only — the 3D volumes (rings, domes, pillars, crystals, sprites, text)
-- are in shared/FxShapes.Scripts[<Id>] and play together with these on a carrier that follows the rider.
-- Attachment attrs: Flat = on the snow under the rider; Lift = studs above the centre (rider root / torso).
-- Emitter attrs: Emit (count), Delay (s, synced with the FxShapes script). Folder attr Life = how long it follows.
local L = {}
-- Snow Bomb (Common)
L.LandPuff = function(f)
	f:SetAttribute("Life", 1.2)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Crown", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Orientation = FLAT, Size = ns({ { 0, 6 }, { 0.5, 16 }, { 1, 19 } }),
		Transparency = ns({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), Lifetime = R(0.6), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.2 }, { Emit = 1, Delay = 0.05 })
	E(g, "Puffs", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3, 0.6 }, { 1, 6.5, 1 } }), Lifetime = R(0.6, 0.85),
		Speed = R(16, 26), SpreadAngle = Vector2.new(80, 20), Drag = 4, Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.2 }, { Emit = 9, Delay = 0.08 })
	E(g, "Flakes", IMG.Flake, { Size = ns({ { 0, 0.9, 0.3 }, { 1, 0.3 } }), Lifetime = R(0.8, 1.2), Speed = R(14, 24), SpreadAngle = Vector2.new(55, 55),
		Drag = 2, Acceleration = Vector3.new(0, -14, 0), RotSpeed = R(-160, 160), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 16, Delay = 0.1 })
end
-- Star Slam (Uncommon)
L.LandStars = function(f)
	f:SetAttribute("Life", 1.2)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Glow", IMG.Burst, { Orientation = FLAT, Size = ns({ { 0, 6 }, { 0.3, 16 }, { 1, 18 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.25),
		Color = cs({ { 0, C.White }, { 1, C.Gold } }), LightEmission = 1 }, { Emit = 1 })
	local c = att(f, "Core", { Lift = -1.5 })
	E(c, "Twinkle", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.2, 1.6 }, { 1, 0 } }), Lifetime = R(0.4, 0.7), Speed = R(14, 26), SpreadAngle = Vector2.new(70, 70),
		Drag = 4, RotSpeed = R(-200, 200), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 16, Delay = 0.04 })
end
-- Thunder Slam (Rare)
L.LandShock = function(f)
	f:SetAttribute("Life", 1)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Streaks", IMG.Dot, { Orientation = PAR, Squash = ns({ { 0, -1.6 }, { 1, -1.2 } }), Size = ns({ { 0, 0.8 }, { 1, 0.15 } }), Lifetime = R(0.2, 0.3),
		Speed = R(55, 80), SpreadAngle = Vector2.new(88, 2), Drag = 5, Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 24 })
	local c = att(f, "Core", { Lift = 0 })
	E(c, "Bolts", IMG.Bolt, { Size = ns({ { 0, 3.5 }, { 1, 2.6 } }), Lifetime = R(0.1, 0.2), Speed = R(10, 16), SpreadAngle = Vector2.new(80, 80),
		Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 8, Delay = 0.05 })
	E(c, "Sparks", IMG.Shine, { Size = ns({ { 0, 1.4, 0.3 }, { 1, 0 } }), Lifetime = R(0.3, 0.5), Speed = R(25, 40), SpreadAngle = Vector2.new(70, 70), Drag = 5,
		Acceleration = Vector3.new(0, -25, 0), Color = cs({ { 0, C.White }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 18 })
end
-- Meteor Crater (Epic)
L.LandMeteor = function(f)
	f:SetAttribute("Life", 1.6)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Smoke", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3, 0.6 }, { 1, 7, 1.2 } }), Lifetime = R(0.9, 1.2),
		Speed = R(10, 18), SpreadAngle = Vector2.new(80, 25), Drag = 3, Acceleration = Vector3.new(0, 4, 0), Color = cs({ { 0, C.Smoke }, { 1, C.SmokeDark } }), LightEmission = 0,
		Transparency = ns({ { 0, 0.1 }, { 0.7, 0.45 }, { 1, 1 } }) }, { Emit = 8, Delay = 0.1 })
	local c = att(f, "Core", { Lift = 0 })
	E(c, "Blast", IMG.Explo8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 6 }, { 0.3, 12 }, { 1, 13 } }), Lifetime = R(0.6),
		Speed = R(3), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 0.8 }, { Emit = 3 })
	E(c, "Embers", IMG.Dot, { Size = ns({ { 0, 0.6, 0.2 }, { 1, 0 } }), Lifetime = R(0.7, 1.1), Speed = R(22, 36), SpreadAngle = Vector2.new(60, 60), Drag = 1.5,
		Acceleration = Vector3.new(0, -30, 0), Color = cs({ { 0, C.GoldHot }, { 0.5, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1 }, { Emit = 22 })
end

local U = {}
-- Frost Nova (Uncommon)
U.UberFrost = function(f)
	f:SetAttribute("Life", 1.1)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Flakes", IMG.Flake, { Size = ns({ { 0, 0.6 }, { 0.15, 2.2, 0.5 }, { 1, 0 } }), Lifetime = R(0.6, 0.9), Speed = R(26, 40), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-220, 220), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 16, Delay = 0.08 })
	E(a, "Glints", IMG.Sparkle, { LockedToPart = true, Size = ns({ { 0, 0 }, { 0.3, 1.6 }, { 1, 0 } }), Lifetime = R(0.35, 0.6), Speed = R(5, 9),
		SpreadAngle = Vector2.new(180, 180), Drag = 2, Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 12, Delay = 0.2 })
end
-- Supernova (Rare)
U.UberSparks = function(f)
	f:SetAttribute("Life", 1)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Sparks", IMG.Shine, { Size = ns({ { 0, 1.8, 0.4 }, { 1, 0 } }), Lifetime = R(0.45, 0.7), Speed = R(34, 56), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, Acceleration = Vector3.new(0, -14, 0), RotSpeed = R(-120, 120), Color = cs({ { 0, C.White }, { 0.3, C.GoldHot }, { 1, C.Orange } }), LightEmission = 1 }, { Emit = 30 })
	E(a, "Glints", IMG.Sparkle, { LockedToPart = true, Size = ns({ { 0, 0 }, { 0.3, 1.8 }, { 1, 0 } }), Lifetime = R(0.4, 0.6), Speed = R(6, 10),
		SpreadAngle = Vector2.new(180, 180), Drag = 2, Color = cs({ { 0, C.White }, { 1, C.Gold } }), LightEmission = 1 }, { Emit = 10, Delay = 0.15 })
end
-- Phoenix Spiral (Epic)
U.UberFlames = function(f)
	f:SetAttribute("Life", 1.1)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Flames", IMG.Fire8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3.2, 0.6 }, { 1, 5 } }), Transparency = ns({ { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }),
		Lifetime = R(0.5, 0.7), Speed = R(18, 28), SpreadAngle = Vector2.new(180, 180), Drag = 5, Acceleration = Vector3.new(0, 10, 0),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 16 })
	E(a, "Embers", IMG.Dot, { Size = ns({ { 0, 0.6, 0.2 }, { 1, 0 } }), Lifetime = R(0.6, 1), Speed = R(24, 40), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Acceleration = Vector3.new(0, 6, 0), Color = cs({ { 0, C.GoldHot }, { 0.5, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1 }, { Emit = 22 })
end
-- Black Hole (Legendary): particles only on the release (0.62 s)
U.UberGalaxy = function(f)
	f:SetAttribute("Life", 1.5)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Nebula", IMG.Smoke4, { FlipbookLayout = FB4, FlipbookMode = ONESHOT, LockedToPart = true, Size = ns({ { 0, 4 }, { 0.4, 12 }, { 1, 14 } }),
		Transparency = ns({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }), Lifetime = R(0.7, 0.9), Speed = R(4, 8), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		RotSpeed = R(-40, 40), Color = cs({ { 0, C.Pink }, { 0.5, C.Violet }, { 1, C.Indigo } }), LightEmission = 0.8 }, { Emit = 5, Delay = 0.62 })
	E(a, "Stars", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.15, 1.6, 0.3 }, { 1, 0 } }), Lifetime = R(0.7, 1.1), Speed = R(26, 42), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-160, 160), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 1 }, { Emit = 22, Delay = 0.62 })
end

local F = {}
-- Balloon Pop (Uncommon): confetti on the pop (0.62 s)
F.FinConfetti = function(f)
	f:SetAttribute("Life", 2.2)
	local a = att(f, "Core", { Lift = 4.5 })
	E(a, "Confetti", IMG.Confetti8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 8 }, { 0.3, 17 }, { 1, 18 } }), Lifetime = R(1.1),
		Speed = R(2), Color = cs({ { 0, C.White }, { 1, C.White } }), LightEmission = 0.1 }, { Emit = 1, Delay = 0.62 })
	E(a, "Bits", IMG.Dot, { Orientation = PAR, Squash = ns({ { 0, -0.8 }, { 1, -0.8 } }), Size = ns({ { 0, 0.6 }, { 1, 0.45 } }), Lifetime = R(1.1, 1.6),
		Speed = R(24, 40), SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -16, 0), RotSpeed = R(-300, 300),
		Color = RAINBOW, LightEmission = 0.2 }, { Emit = 40, Delay = 0.62 })
end
-- K.O. Stars (Rare)
F.FinSkull = function(f)
	f:SetAttribute("Life", 3.2)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Twinkle", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.2, 1.6 }, { 1, 0 } }), Lifetime = R(0.4, 0.7), Speed = R(16, 28), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-200, 200), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 14 })
	E(a, "Puff", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3 }, { 0.4, 8 }, { 1, 9 } }), Lifetime = R(0.5),
		Color = cs({ { 0, C.White }, { 1, C.Frost } }), Transparency = ns({ { 0, 0.1 }, { 1, 1 } }), LightEmission = 0.2 }, { Emit = 2 })
end
-- Firework Rocket (Epic)
F.FinExplosion = function(f)
	f:SetAttribute("Life", 2.4)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Smoke", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3, 0.6 }, { 1, 6, 1 } }), Lifetime = R(0.8, 1.1),
		Speed = R(6, 12), SpreadAngle = Vector2.new(70, 70), Drag = 3, Acceleration = Vector3.new(0, 4, 0), Color = cs({ { 0, C.Frost }, { 1, C.Smoke } }),
		Transparency = ns({ { 0, 0.15 }, { 0.7, 0.5 }, { 1, 1 } }), LightEmission = 0 }, { Emit = 5 })
	E(a, "Sparks", IMG.Shine, { Size = ns({ { 0, 1.4, 0.3 }, { 1, 0 } }), Lifetime = R(0.3, 0.5), Speed = R(20, 34), SpreadAngle = Vector2.new(60, 60), Drag = 4,
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 14 })
end
-- Ice Statue (Legendary): frost on the freeze, ice dust + flakes on the shatter (0.95 s)
F.FinLightning = function(f)
	f:SetAttribute("Life", 2.2)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Frost", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 4 }, { 0.4, 9 }, { 1, 10 } }), Lifetime = R(0.6),
		Color = cs({ { 0, C.White }, { 1, C.Frost } }), Transparency = ns({ { 0, 0.2 }, { 1, 1 } }), LightEmission = 0.3 }, { Emit = 2 })
	E(a, "Dust", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3, 0.5 }, { 1, 7, 1 } }), Lifetime = R(0.7, 1),
		Speed = R(14, 24), SpreadAngle = Vector2.new(180, 180), Drag = 4, Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.2 }, { Emit = 8, Delay = 0.95 })
	E(a, "Glints", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.2, 1.8 }, { 1, 0 } }), Lifetime = R(0.5, 0.8), Speed = R(24, 40), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-200, 200), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 20, Delay = 0.95 })
	E(a, "Flakes", IMG.Flake, { Size = ns({ { 0, 1, 0.3 }, { 1, 0.3 } }), Lifetime = R(0.9, 1.3), Speed = R(16, 28), SpreadAngle = Vector2.new(180, 180),
		Drag = 2, Acceleration = Vector3.new(0, -12, 0), RotSpeed = R(-160, 160), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 14, Delay = 0.95 })
end

-- vfx-v4 11.11: Weekly finishers — played by FxPro (Defs.FinStarburst / Defs.FinSnowman); these layers only feed the
-- LOCKER frozen preview (FxCosmetic.Snapshot), Life = how long the carrier follows the torso.
F.FinStarburst = function(f)
	f:SetAttribute("Life", 2.4)
	local a = att(f, "Core", { Lift = 0 })
	E(a, "Stars", IMG.Sparkle, { Size = ns({ { 0, 2.6 }, { 1, 0 } }), Lifetime = R(0.8, 1.2), Speed = R(35, 55), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Color = RAINBOW, LightEmission = 1 }, { Emit = 18 })
	E(a, "Glints", IMG.Sparkle, { Size = ns({ { 0, 1.4 }, { 1, 0 } }), Lifetime = R(0.6, 1), Speed = R(8, 24), SpreadAngle = Vector2.new(180, 180), Drag = 4,
		Color = cs({ { 0, C.White }, { 1, C.Pink } }), LightEmission = 1 }, { Emit = 12 })
end
F.FinSnowman = function(f)
	f:SetAttribute("Life", 3)
	local a = att(f, "Core", { Lift = 2 })
	E(a, "Snowman", IMG.Snowman, { Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Size = ns({ { 0, 9 }, { 1, 9 } }), Rotation = R(0),
		Transparency = ns({ { 0, 0 }, { 1, 0 } }), Lifetime = R(1.2), Color = cs({ { 0, C.White }, { 1, C.White } }), LightEmission = 0 }, { Emit = 1 })
	E(a, "Flakes", IMG.Flake, { Size = ns({ { 0, 1 }, { 1, 0.4 } }), Lifetime = R(0.8, 1.2), Speed = R(14, 26), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 12 })
end

FxCosmetic.Builders = { Trail = T, Landing = L, UberFx = U, CrashFinisher = F }
-- Bigger Id → bigger moment: crash finishers scale with impact in Fx; this is the per-Id base scale.
FxCosmetic.Scale = {} :: { [string]: number }

-- builds Folder «Cosmetic» (Slot folders → Id folders). Missing image ids (placeholders) → those layers are dropped.
function FxCosmetic.BuildAll(): Folder
	local root = Instance.new("Folder")
	root.Name = "Cosmetic"
	root:SetAttribute("Ver", FxCosmetic.VERSION)
	for slot, list in FxCosmetic.Builders do
		local sf = Instance.new("Folder")
		sf.Name = slot
		sf.Parent = root
		for id, build in list do
			local f = Instance.new("Folder")
			f.Name = id
			f:SetAttribute("Slot", slot)
			local ok, err = pcall(build, f)
			if not ok then
				warn("[Vfx] cosmetic build " .. id, err)
			end
			for _, e in f:GetDescendants() do
				if (e:IsA("ParticleEmitter") or e:IsA("Trail")) and string.sub(e.Texture, 1, 2) == "__" then
					e:Destroy()
				end
			end
			f.Parent = sf
		end
	end
	return root
end

-- ══ frozen key-frame models for ViewportFrames (LOCKER): each emitter → a few cross sprites at t ≈ 30 % of life ══════
local function sprite(m: Model, tex: string, layout: Enum.ParticleFlipbookLayout, size: number, cf: CFrame, color: Color3, alpha: number)
	local p = Instance.new("Part")
	p.Name = "Sprite"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(size, size, 0.05)
	p.CFrame = cf
	local cells = if layout == FB8 then 8 elseif layout == FB4 then 4 else 1
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local t = Instance.new("Texture")
		t.Texture = tex
		t.Face = face
		t.Color3 = color
		t.Transparency = alpha
		t.StudsPerTileU, t.StudsPerTileV = size * cells, size * cells
		t.OffsetStudsU, t.OffsetStudsV = 0, 0 -- first frame (top-left cell)
		t.Parent = p
	end
	p.Parent = m
	return p
end

local function seqAt(s: NumberSequence, t: number): number
	local kp = s.Keypoints
	for i = 1, #kp - 1 do
		local a, b = kp[i], kp[i + 1]
		if t >= a.Time and t <= b.Time then
			local u = (t - a.Time) / math.max(b.Time - a.Time, 1e-3)
			return a.Value + (b.Value - a.Value) * u
		end
	end
	return kp[#kp].Value
end
local function colAt(s: ColorSequence, t: number): Color3
	local kp = s.Keypoints
	for i = 1, #kp - 1 do
		local a, b = kp[i], kp[i + 1]
		if t >= a.Time and t <= b.Time then
			return a.Value:Lerp(b.Value, (t - a.Time) / math.max(b.Time - a.Time, 1e-3))
		end
	end
	return kp[#kp].Value
end

-- tpl = Cosmetic.<Slot>.<Id> folder → Model (no scripts / emitters: plain anchored parts + Textures)
function FxCosmetic.Snapshot(tpl: Instance): Model
	local m = Instance.new("Model")
	m.Name = tpl.Name
	local rng = Random.new(#tpl.Name * 7919)
	local slot = tpl:GetAttribute("Slot")
	local origin = CFrame.new()
	local function emit(e: ParticleEmitter, base: CFrame, n: number, along: Vector3?)
		for i = 1, n do
			local t = 0.25 + rng:NextNumber() * 0.2
			local life = e.Lifetime.Min + (e.Lifetime.Max - e.Lifetime.Min) * rng:NextNumber()
			local sp = e.Speed.Min + (e.Speed.Max - e.Speed.Min) * rng:NextNumber()
			local spr = e.SpreadAngle
			local dir = (base * CFrame.Angles(math.rad(rng:NextNumber(-spr.X, spr.X)), rng:NextNumber() * 6.283, math.rad(rng:NextNumber(-spr.Y, spr.Y)))).UpVector
			local dist = math.min(sp * life * t / (1 + e.Drag * life * t), 9)
			local pos = base.Position + dir * dist + (along or Vector3.zero) * (i / math.max(n, 1))
			local size = math.max(seqAt(e.Size, t), 0.15)
			local alpha = math.clamp(seqAt(e.Transparency, t), 0, 0.85)
			local col = colAt(e.Color, t)
			local face = if e.Orientation == FLAT then CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0) else CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber() * 3.14, 0)
			sprite(m, e.Texture, e.FlipbookLayout, size, face, col, alpha)
			if e.Orientation ~= FLAT then
				sprite(m, e.Texture, e.FlipbookLayout, size, face * CFrame.Angles(0, math.rad(90), 0), col, alpha)
			end
		end
	end
	if slot == "Trail" then
		-- ribbon: tapered neon slabs going back from the tail (+Z), then particles scattered along it
		local rib = tpl:FindFirstChild("Ribbon")
		local h = tpl:GetAttribute("Width") or 1.5
		for i = 1, 8 do
			local u = (i - 1) / 7
			local p = Instance.new("Part")
			p.Name = "Ribbon"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Neon
			p.Size = Vector3.new(h * (1 - 0.65 * u), 0.1, 1.6)
			p.CFrame = CFrame.new(0, 0.3, 2.6 + (i - 1) * 1.55)
			p.Color = if rib then colAt(rib.Color, u) else Color3.new(1, 1, 1)
			p.Transparency = math.clamp(if rib then seqAt(rib.Transparency, u) else 0.4, 0, 0.9)
			p.Parent = m
		end
		local em = tpl:FindFirstChild("Emit")
		for _, e in em and em:GetChildren() or {} do
			if e:IsA("ParticleEmitter") then
				emit(e, CFrame.new(0, 0.8, 3) * CFrame.Angles(math.rad(90), 0, 0), 5, Vector3.new(0, 0, 9))
			end
		end
	else
		for _, a in tpl:GetChildren() do
			if a:IsA("Attachment") then
				local lift = a:GetAttribute("Lift") or (if a:GetAttribute("Flat") then 0 else 2)
				local base = origin * CFrame.new(0, math.min(lift, 6), 0)
				for _, e in a:GetChildren() do
					if e:IsA("ParticleEmitter") then
						local n = math.clamp(math.floor((e:GetAttribute("Emit") or 1) / 3 + 0.5), 1, 6)
						emit(e, base, n)
					end
				end
			end
		end
	end
	return m
end

return FxCosmetic
