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
FxCosmetic.VERSION = 2

-- image ids (Decal → Image resolved in Studio; decals kept in ServerStorage._VfxLib)
local IMG = {
	Dot = "rbxassetid://242109931", -- JDLENL «snowflake particle test» (soft dot)
	Flake = "rbxassetid://575880543", -- Treziha «Snowflake particle»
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
		RotSpeed = R(-90, 90), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.4, VelocityInheritance = 0.1 }, { MaxRate = 22 })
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

-- ══ LANDING (clean landing; replaces the default LandClean ring, the snow poof Fx.Land stays) ═══════════════════════
local L = {}
-- Powder Puff (Common): big round cartoon puff crown on the snow + flakes
L.LandPuff = function(f)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Crown", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Orientation = FLAT, Size = ns({ { 0, 3 }, { 0.5, 11 }, { 1, 13 } }),
		Transparency = ns({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), Lifetime = R(0.6), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.2 }, { Emit = 1 })
	E(g, "Puffs", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 1.8, 0.4 }, { 1, 4, 0.8 } }), Lifetime = R(0.55, 0.8),
		Speed = R(12, 20), SpreadAngle = Vector2.new(85, 20), Drag = 4, Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 0.2 }, { Emit = 7 })
	E(g, "Flakes", IMG.Flake, { Size = ns({ { 0, 0.6, 0.2 }, { 1, 0.2 } }), Lifetime = R(0.7, 1.1), Speed = R(8, 16), SpreadAngle = Vector2.new(50, 50),
		Drag = 2, Acceleration = Vector3.new(0, -10, 0), RotSpeed = R(-120, 120), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 0.5 }, { Emit = 10 })
end
-- Star Burst (Uncommon): gold flash + ring + fountain of bouncy cartoon stars
L.LandStars = function(f)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Ring", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 2 }, { 0.4, 10 }, { 1, 13 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.4 }, { 1, 1 } }),
		Lifetime = R(0.35), Color = cs({ { 0, C.White }, { 1, C.Gold } }), LightEmission = 1 }, { Emit = 1 })
	local c = att(f, "Core", { AimUp = true, Lift = 0.6 })
	E(c, "Flash", IMG.Burst, { Size = ns({ { 0, 1 }, { 0.3, 5 }, { 1, 5.5 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.14),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 1 })
	E(c, "Stars", IMG.Star5, { Size = ns({ { 0, 0.3 }, { 0.12, 1.1, 0.3 }, { 0.8, 0.9 }, { 1, 0 } }), Lifetime = R(0.8, 1.1), Speed = R(14, 24),
		SpreadAngle = Vector2.new(55, 55), Drag = 1, Acceleration = Vector3.new(0, -38, 0), RotSpeed = R(-260, 260),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 0.25 }, { Emit = 12 })
	E(c, "Twinkle", IMG.Shine, { Size = ns({ { 0, 0 }, { 0.2, 0.9 }, { 1, 0 } }), Lifetime = R(0.3, 0.5), Speed = R(6, 12), SpreadAngle = Vector2.new(70, 70),
		Drag = 4, Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 8, Delay = 0.1 })
end
-- Shockwave (Rare): double electric ring on the snow + radial streaks + small bolts
L.LandShock = function(f)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Ring", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 2 }, { 0.35, 14 }, { 1, 19 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.4), Color = cs({ { 0, C.White }, { 0.4, C.Cyan }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 1 })
	E(g, "Ring2", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 1 }, { 0.4, 8 }, { 1, 11 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.35), Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 1, Delay = 0.1 })
	E(g, "Streaks", IMG.Dot, { Orientation = PAR, Squash = ns({ { 0, -1.6 }, { 1, -1.2 } }), Size = ns({ { 0, 0.5 }, { 1, 0.1 } }), Lifetime = R(0.18, 0.28),
		Speed = R(40, 60), SpreadAngle = Vector2.new(88, 2), Drag = 5, Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 18 })
	local c = att(f, "Core", { AimUp = true, Lift = 0.8 })
	E(c, "Bolts", IMG.Bolt, { Size = ns({ { 0, 2.2 }, { 1, 1.6 } }), Lifetime = R(0.1, 0.18), Speed = R(6, 10), SpreadAngle = Vector2.new(80, 80),
		Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 5 })
end
-- Meteor Impact (Epic, new): fiery blast + scorched ring + embers + dark smoke (smoke is NOT additive)
L.LandMeteor = function(f)
	local g = att(f, "Ground", { Flat = true })
	E(g, "FireRing", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 2 }, { 0.4, 12 }, { 1, 15 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.45), Color = cs({ { 0, C.GoldHot }, { 0.4, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1 }, { Emit = 1 })
	E(g, "Smoke", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 2, 0.4 }, { 1, 4.5, 1 } }), Lifetime = R(0.8, 1.1),
		Speed = R(8, 14), SpreadAngle = Vector2.new(80, 25), Drag = 3, Color = cs({ { 0, C.Smoke }, { 1, C.SmokeDark } }), LightEmission = 0,
		Transparency = ns({ { 0, 0.15 }, { 0.7, 0.5 }, { 1, 1 } }) }, { Emit = 6, Delay = 0.06 })
	local c = att(f, "Core", { AimUp = true, Lift = 0.5 })
	E(c, "Blast", IMG.Explo8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3 }, { 0.3, 7 }, { 1, 8 } }), Lifetime = R(0.55),
		Speed = R(3), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 0.8 }, { Emit = 2 })
	E(c, "Embers", IMG.Dot, { Size = ns({ { 0, 0.4, 0.15 }, { 1, 0 } }), Lifetime = R(0.6, 1), Speed = R(16, 28), SpreadAngle = Vector2.new(60, 60), Drag = 1.5,
		Acceleration = Vector3.new(0, -30, 0), Color = cs({ { 0, C.GoldHot }, { 0.5, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1 }, { Emit = 16 })
end

-- ══ UBER (replaces the default Uber burst; rider-locked core, world sparks) ═══════════════════════════════════════
local U = {}
-- Frost Nova (Uncommon, new): ice flash + ring + spinning big snowflakes + glints
U.UberFrost = function(f)
	local a = att(f, "Core")
	E(a, "Flash", IMG.Burst, { LockedToPart = true, Size = ns({ { 0, 2 }, { 0.25, 10 }, { 1, 12 } }), Transparency = ns({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } }),
		Lifetime = R(0.18), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Ring", IMG.Ring, { LockedToPart = true, Size = ns({ { 0, 1 }, { 0.5, 12 }, { 1, 15 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.38), Color = cs({ { 0, C.White }, { 1, C.IceDeep } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Flakes", IMG.Flake, { Size = ns({ { 0, 0.4 }, { 0.15, 1.6, 0.4 }, { 1, 0 } }), Lifetime = R(0.6, 0.9), Speed = R(18, 30), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-200, 200), Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 0.7, VelocityInheritance = 0.6 }, { Emit = 14 })
	E(a, "Glints", IMG.Shine, { LockedToPart = true, Size = ns({ { 0, 0 }, { 0.3, 1.1 }, { 1, 0 } }), Lifetime = R(0.35, 0.6), Speed = R(3, 6),
		SpreadAngle = Vector2.new(180, 180), Drag = 2, Color = cs({ { 0, C.White }, { 1, C.Ice } }), LightEmission = 1 }, { Emit = 10, Delay = 0.12 })
end
-- Sparks (Rare): white-gold star flash + spark spray + streaks
U.UberSparks = function(f)
	local a = att(f, "Core")
	E(a, "Flash", IMG.Burst, { LockedToPart = true, Size = ns({ { 0, 2 }, { 0.25, 11 }, { 1, 12 } }), Transparency = ns({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } }),
		Lifetime = R(0.16), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Sparks", IMG.Shine, { Size = ns({ { 0, 1.4, 0.4 }, { 1, 0 } }), Lifetime = R(0.45, 0.7), Speed = R(28, 48), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, Acceleration = Vector3.new(0, -14, 0), RotSpeed = R(-120, 120), Color = cs({ { 0, C.White }, { 0.3, C.GoldHot }, { 1, C.Orange } }),
		LightEmission = 1, VelocityInheritance = 0.6 }, { Emit = 30 })
	E(a, "Streaks", IMG.Dot, { Orientation = PAR, Squash = ns({ { 0, -1.5 }, { 1, -1 } }), Size = ns({ { 0, 0.45 }, { 1, 0.1 } }), Lifetime = R(0.2, 0.32),
		Speed = R(45, 70), SpreadAngle = Vector2.new(180, 180), Drag = 6, Color = cs({ { 0, C.GoldHot }, { 1, C.Orange } }), LightEmission = 1,
		VelocityInheritance = 0.6 }, { Emit = 20 })
end
-- Flames (Epic): fire bloom around the body (flipbook flames flung outward) + embers
U.UberFlames = function(f)
	local a = att(f, "Core")
	E(a, "Flash", IMG.Burst, { LockedToPart = true, Size = ns({ { 0, 2 }, { 0.25, 11 }, { 1, 13 } }), Transparency = ns({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } }),
		Lifetime = R(0.18), Color = cs({ { 0, C.GoldHot }, { 1, C.Orange } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Flames", IMG.Fire8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 2.4, 0.5 }, { 1, 4 } }), Transparency = ns({ { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }),
		Lifetime = R(0.5, 0.7), Speed = R(14, 22), SpreadAngle = Vector2.new(180, 180), Drag = 5, Acceleration = Vector3.new(0, 10, 0),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1, VelocityInheritance = 0.6 }, { Emit = 16 })
	E(a, "Embers", IMG.Dot, { Size = ns({ { 0, 0.45, 0.15 }, { 1, 0 } }), Lifetime = R(0.6, 1), Speed = R(20, 36), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Acceleration = Vector3.new(0, 6, 0), Color = cs({ { 0, C.GoldHot }, { 0.5, C.Orange }, { 1, C.FireDeep } }), LightEmission = 1, VelocityInheritance = 0.6 }, { Emit = 22 })
end
-- Galaxy (Legendary): violet nebula bloom + white stars + ring + slow twinkles
U.UberGalaxy = function(f)
	local a = att(f, "Core")
	E(a, "Flash", IMG.Burst, { LockedToPart = true, Size = ns({ { 0, 2 }, { 0.25, 12 }, { 1, 14 } }), Transparency = ns({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } }),
		Lifetime = R(0.2), Color = cs({ { 0, C.White }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Nebula", IMG.Smoke4, { FlipbookLayout = FB4, FlipbookMode = ONESHOT, LockedToPart = true, Size = ns({ { 0, 3 }, { 0.4, 9 }, { 1, 11 } }),
		Transparency = ns({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }), Lifetime = R(0.7, 0.9), Speed = R(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		RotSpeed = R(-40, 40), Color = cs({ { 0, C.Pink }, { 0.5, C.Violet }, { 1, C.Indigo } }), LightEmission = 0.8 }, { Emit = 5 })
	E(a, "Ring", IMG.Ring, { LockedToPart = true, Size = ns({ { 0, 1 }, { 0.5, 14 }, { 1, 17 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.42), Color = cs({ { 0, C.White }, { 0.4, C.Violet }, { 1, C.Indigo } }), LightEmission = 1 }, { Emit = 1, Delay = 0.05 })
	E(a, "Stars", IMG.Sparkle, { Size = ns({ { 0, 0 }, { 0.15, 1, 0.3 }, { 1, 0 } }), Lifetime = R(0.7, 1.1), Speed = R(16, 30), SpreadAngle = Vector2.new(180, 180),
		Drag = 4, RotSpeed = R(-160, 160), Color = cs({ { 0, C.White }, { 1, C.Frost } }), LightEmission = 1, VelocityInheritance = 0.6 }, { Emit = 18 })
	E(a, "Twinkle", IMG.Shine, { LockedToPart = true, Size = ns({ { 0, 0 }, { 0.3, 1 }, { 1, 0 } }), Lifetime = R(0.4, 0.7), Speed = R(4, 8),
		SpreadAngle = Vector2.new(180, 180), Drag = 2, Color = cs({ { 0, C.White }, { 1, C.Pink } }), LightEmission = 1 }, { Emit = 12, Delay = 0.18 })
end

-- ══ CRASH FINISHER (extra comic layer on top of the default snow blast; world space, at the body) ═════════════════
local F = {}
-- Confetti (Uncommon): «party» pop — flash + two confetti salvoes + streamers
F.FinConfetti = function(f)
	local a = att(f, "Core", { AimUp = true, Lift = 1.5 })
	E(a, "Flash", IMG.Burst, { Size = ns({ { 0, 1 }, { 0.3, 7 }, { 1, 8 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.15),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Confetti", IMG.Confetti8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 6 }, { 0.3, 13 }, { 1, 14 } }), Lifetime = R(1.1),
		Speed = R(2), Color = cs({ { 0, C.White }, { 1, C.White } }), LightEmission = 0.1 }, { Emit = 1 })
	E(a, "Bits", IMG.Dot, { Orientation = PAR, Squash = ns({ { 0, -0.8 }, { 1, -0.8 } }), Size = ns({ { 0, 0.4 }, { 1, 0.3 } }), Lifetime = R(1, 1.5),
		Speed = R(18, 32), SpreadAngle = Vector2.new(60, 60), Drag = 2.5, Acceleration = Vector3.new(0, -16, 0), RotSpeed = R(-300, 300),
		Color = RAINBOW, LightEmission = 0.2 }, { Emit = 30 })
	E(a, "Second", IMG.Confetti8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 4 }, { 0.3, 9 }, { 1, 10 } }), Lifetime = R(1),
		Speed = R(2), Color = cs({ { 0, C.White }, { 1, C.White } }), LightEmission = 0.1 }, { Emit = 1, Delay = 0.3 })
end
-- Skull Pop (Rare): a big cartoon skull pops out of the body and floats up, ghost puff, little skulls scatter
F.FinSkull = function(f)
	local a = att(f, "Core", { AimUp = true, Lift = 2.5 })
	E(a, "Puff", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 2 }, { 0.4, 6 }, { 1, 7 } }), Lifetime = R(0.6),
		Color = cs({ { 0, C.Frost }, { 1, C.Violet } }), Transparency = ns({ { 0, 0.2 }, { 1, 1 } }), LightEmission = 0.3 }, { Emit = 2 })
	E(a, "Skull", IMG.Skull, { Size = ns({ { 0, 0 }, { 0.12, 4.2 }, { 0.22, 3.4 }, { 0.8, 3.4 }, { 1, 2.6 } }),
		Transparency = ns({ { 0, 0 }, { 0.75, 0 }, { 1, 1 } }), Lifetime = R(1.2), Speed = R(5), Drag = 2, Rotation = R(-8, 8), RotSpeed = R(-15, 15),
		Color = cs({ { 0, C.Bone }, { 1, C.Frost } }), LightEmission = 0.15 }, { Emit = 1, Delay = 0.05 })
	E(a, "Minis", IMG.Skull, { Size = ns({ { 0, 0 }, { 0.15, 0.9 }, { 1, 0.6 } }), Transparency = ns({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), Lifetime = R(0.8, 1.1),
		Speed = R(12, 20), SpreadAngle = Vector2.new(75, 75), Drag = 2, Acceleration = Vector3.new(0, -20, 0), RotSpeed = R(-220, 220),
		Color = cs({ { 0, C.Bone }, { 1, C.Violet } }), LightEmission = 0.2 }, { Emit = 7 })
end
-- Explosion (Epic): cartoon boom — flash, fireball, dark smoke (alpha), debris, shock ring on the snow
F.FinExplosion = function(f)
	local g = att(f, "Ground", { Flat = true })
	E(g, "Ring", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 3 }, { 0.4, 18 }, { 1, 22 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.45), Color = cs({ { 0, C.GoldHot }, { 1, C.Orange } }), LightEmission = 1 }, { Emit = 1 })
	local a = att(f, "Core", { AimUp = true, Lift = 1 })
	E(a, "Flash", IMG.Burst, { Size = ns({ { 0, 3 }, { 0.25, 16 }, { 1, 17 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.16),
		Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Fireball", IMG.Explo8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 6 }, { 0.3, 13 }, { 1, 15 } }), Lifetime = R(0.7),
		Speed = R(4), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LightEmission = 0.7 }, { Emit = 3 })
	E(a, "Smoke", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Size = ns({ { 0, 3, 0.6 }, { 1, 7, 1.5 } }), Lifetime = R(1.1, 1.5),
		Speed = R(10, 18), SpreadAngle = Vector2.new(70, 70), Drag = 3, Acceleration = Vector3.new(0, 3, 0), Color = cs({ { 0, C.Smoke }, { 1, C.SmokeDark } }),
		Transparency = ns({ { 0, 0.1 }, { 0.7, 0.45 }, { 1, 1 } }), LightEmission = 0 }, { Emit = 7, Delay = 0.08 })
	E(a, "Debris", IMG.Dot, { Size = ns({ { 0, 0.6, 0.2 }, { 1, 0.2 } }), Lifetime = R(0.8, 1.2), Speed = R(30, 50), SpreadAngle = Vector2.new(70, 70),
		Drag = 1, Acceleration = Vector3.new(0, -50, 0), Color = cs({ { 0, C.GoldHot }, { 0.4, C.Orange }, { 1, C.SmokeDark } }), LightEmission = 0.8 }, { Emit = 22 })
end
-- Thunderstrike (Legendary, new): three bolts hit the body from the sky, cyan flash, electric ring, sparks
F.FinLightning = function(f)
	local sky = att(f, "Sky", { AimUp = true, Lift = 9 })
	E(sky, "Strike", IMG.BoltBig, { Size = ns({ { 0, 18 }, { 1, 17 } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }), Lifetime = R(0.16),
		Speed = R(0.01), Rotation = R(-12, 12), Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 1 })
	E(sky, "Strike2", IMG.BoltBig, { Size = ns({ { 0, 16 }, { 1, 15 } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }), Lifetime = R(0.14),
		Speed = R(0.01), Rotation = R(-25, 25), Color = cs({ { 0, C.White }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 1, Delay = 0.16 })
	E(sky, "Strike3", IMG.BoltBig, { Size = ns({ { 0, 18 }, { 1, 17 } }), Transparency = ns({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }), Lifetime = R(0.16),
		Speed = R(0.01), Rotation = R(-12, 12), Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 1, Delay = 0.34 })
	local a = att(f, "Core", { AimUp = true, Lift = 0.5 })
	E(a, "Flash", IMG.Burst, { Size = ns({ { 0, 3 }, { 0.25, 14 }, { 1, 15 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.16),
		Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 1 })
	E(a, "Sparks", IMG.Shine, { Size = ns({ { 0, 1.2, 0.3 }, { 1, 0 } }), Lifetime = R(0.3, 0.5), Speed = R(25, 45), SpreadAngle = Vector2.new(80, 80), Drag = 5,
		Acceleration = Vector3.new(0, -20, 0), Color = cs({ { 0, C.White }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 24 })
	E(a, "Bolts", IMG.Bolt, { Size = ns({ { 0, 2.6 }, { 1, 2 } }), Lifetime = R(0.1, 0.2), Speed = R(6, 12), SpreadAngle = Vector2.new(85, 85),
		Color = cs({ { 0, C.White }, { 1, C.Cyan } }), LightEmission = 1 }, { Emit = 6, Delay = 0.17 })
	local g = att(f, "Ground", { Flat = true })
	E(g, "Ring", IMG.Ring, { Orientation = FLAT, Size = ns({ { 0, 2 }, { 0.4, 14 }, { 1, 17 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
		Lifetime = R(0.4), Color = cs({ { 0, C.White }, { 0.4, C.Cyan }, { 1, C.Violet } }), LightEmission = 1 }, { Emit = 1 })
	E(g, "Scorch", IMG.Puff8, { FlipbookLayout = FB8, FlipbookMode = ONESHOT, Orientation = FLAT, Size = ns({ { 0, 3 }, { 1, 7 } }), Lifetime = R(0.9),
		Color = cs({ { 0, C.Smoke }, { 1, C.SmokeDark } }), Transparency = ns({ { 0, 0.3 }, { 1, 1 } }), LightEmission = 0 }, { Emit = 1, Delay = 0.05 })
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
