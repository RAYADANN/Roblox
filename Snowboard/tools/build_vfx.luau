--!nocheck
-- tools/build_vfx.luau (vfx, 09.11) — builds ReplicatedStorage.Assets.Vfx (templates). Re-run whole in execute_luau (Edit).
-- Look + timing live HERE (template values); src/shared/Fx.luau only clones, positions, emits, scales.
-- Textures = free Creator Store images (artists' flipbooks/sprites), nothing uploaded by us. Image ids (not decal ids):
--   SMOKE4  13346770 family: 13346862770 (decal 13346862922 "Transparent smoke 2 [Flipbook]" kirbyzaz) 4x4
--   PUFF8   11632052078 (decal 11632052102 "Cartoony smoke [Flipbook]" kirbyzaz) 8x8 one-shot
--   DOT     242109931 (decal 242109932 "snowflake particle test" JDLENL) soft round dot
--   FLAKE   1190797289 (decal 1190797293 "Detailed Elegant Snowflake Particle Emitter" SeeMoreHearts; visual-fix: was 575880543 with a baked checkerboard)
--   FLARE   122000198974865 (decal 82804980836215 "Shine" Galaxydude1134) 4-point glint
--   BURST   6490035152 (decal 6490035158 "star sparkle particle" Vupatu) soft star flash
--   RING    70668101542387 (decal 97007707198283 "White ring shockwave" vulcanicoo_684)
--   CONF    100372830113463 (decal 140690026962259 "Confetti Explosion Flipbook" Vallinologia) 8x8
--   LINES   105323735180936 (decal 79390360587049 "Anime Speed Lines" DEMODANDDX) screen radial lines, clear centre
--   SNOWSCR 15626847359 (decal 15626847402 "Snow screen effect" mootomotto) frost flakes overlay
local RS = game:GetService("ReplicatedStorage")
local T = {
	SMOKE4 = "rbxassetid://13346862770", PUFF8 = "rbxassetid://11632052078", DOT = "rbxassetid://242109931",
	FLAKE = "rbxassetid://1190797289", FLARE = "rbxassetid://122000198974865", BURST = "rbxassetid://6490035152",
	RING = "rbxassetid://70668101542387", CONF = "rbxassetid://100372830113463",
	LINES = "rbxassetid://105323735180936", SNOWSCR = "rbxassetid://15626847359",
}
local C = {
	Snow = Color3.fromRGB(246, 250, 255), Shade = Color3.fromRGB(206, 224, 242), Ice = Color3.fromRGB(110, 214, 255),
	Boost = Color3.fromRGB(255, 176, 64), BoostHot = Color3.fromRGB(255, 236, 170), Bone = Color3.fromRGB(255, 86, 64),
	White = Color3.new(1, 1, 1), Groove = Color3.fromRGB(176, 200, 228),
}
local NS, CS = NumberSequence.new, ColorSequence.new
local function ns(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NS(k) end
local function cs(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return CS(k) end

local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"; assets.Parent = RS
local old = assets:FindFirstChild("Vfx"); if old then old:Destroy() end
local root = Instance.new("Folder"); root.Name = "Vfx"
root:SetAttribute("Builder", "tools/build_vfx.luau vfx-v1")

local function folder(name, parent) local f = Instance.new("Folder"); f.Name = name; f.Parent = parent or root; return f end
local function att(name, parent, attrs)
	local a = Instance.new("Attachment"); a.Name = name
	for k, v in attrs or {} do a:SetAttribute(k, v) end
	a.Parent = parent; return a
end
-- base emitter: never default dots; Enabled false (code drives Rate / Emit)
local function pe(name, parent, p)
	local e = Instance.new("ParticleEmitter"); e.Name = name
	e.Enabled = false; e.Rate = p.Rate or 0
	e.Texture = p.Tex; e.Color = p.Color or CS(C.Snow)
	e.Size = p.Size; e.Transparency = p.Transp or ns({ { 0, 0 }, { 1, 1 } })
	e.Lifetime = p.Life; e.Speed = p.Speed or NumberRange.new(0)
	e.SpreadAngle = p.Spread or Vector2.new(0, 0); e.Acceleration = p.Accel or Vector3.zero
	e.Drag = p.Drag or 0; e.Rotation = p.Rot or NumberRange.new(0, 360); e.RotSpeed = p.RotSpeed or NumberRange.new(0)
	e.LightEmission = p.LE or 0; e.LightInfluence = p.LI or 0; e.Brightness = p.Bright or 1
	e.EmissionDirection = p.Dir or Enum.NormalId.Top; e.ZOffset = p.Z or 0
	e.Orientation = p.Orient or Enum.ParticleOrientation.FacingCamera
	e.LockedToPart = p.Locked or false; e.VelocityInheritance = p.Inherit or 0
	e.Squash = p.Squash or NS(0)
	if p.Grid then
		e.FlipbookLayout = p.Grid; e.FlipbookMode = p.Mode or Enum.ParticleFlipbookMode.OneShot
		if p.Fps then e.FlipbookFramerate = NumberRange.new(p.Fps) end
		e.FlipbookStartRandom = p.StartRandom or false
	end
	for k, v in p.A or {} do e:SetAttribute(k, v) end
	e.Parent = parent; return e
end
local G4, G8 = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookLayout.Grid8x8
local RANDOM = Enum.ParticleFlipbookMode.Random
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local PAR = Enum.ParticleOrientation.VelocityParallel

-- ═══ Rider: persistent rig on the board (cloned once per character; Fx drives Rate) ═══
local rider = folder("Rider")
-- Spray: attachment Top axis = back + up (Fx orients it). Rate ∝ speed.
local spray = att("Spray", rider)
pe("Powder", spray, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }),
	Size = ns({ { 0, 0.6, 0.2 }, { 0.4, 2.0, 0.4 }, { 1, 3.2, 0.6 } }), Transp = ns({ { 0, 0.35 }, { 0.3, 0.45 }, { 1, 1 } }),
	Life = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(6, 12), Spread = Vector2.new(25, 35), Drag = 4,
	Accel = Vector3.new(0, 2, 0), LI = 0.7, Inherit = 0.35, RotSpeed = NumberRange.new(-40, 40), Z = -0.5,
	A = { MaxRate = 34 } })
pe("Grains", spray, { Tex = T.DOT, Color = CS(C.White), Size = ns({ { 0, 0.22, 0.08 }, { 1, 0.05 } }),
	Transp = ns({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), Life = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(10, 20),
	Spread = Vector2.new(30, 30), Drag = 2, Accel = Vector3.new(0, -40, 0), LI = 0.4, Inherit = 0.3, A = { MaxRate = 40 } })
-- Carve: sideways fan out of the edge in a hard turn (Fx flips the side by Lean). Rate ∝ speed × |lean|.
local carve = att("Carve", rider)
pe("Fan", carve, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }),
	Size = ns({ { 0, 0.8, 0.3 }, { 0.35, 2.4, 0.5 }, { 1, 3.6, 0.6 } }), Transp = ns({ { 0, 0.2 }, { 0.35, 0.4 }, { 1, 1 } }),
	Life = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(12, 22), Spread = Vector2.new(18, 30), Drag = 5,
	Accel = Vector3.new(0, -6, 0), LI = 0.7, Inherit = 0.3, RotSpeed = NumberRange.new(-60, 60), Z = -0.3, A = { MaxRate = 40 } })
pe("Chunks", carve, { Tex = T.DOT, Color = CS(C.Snow), Size = ns({ { 0, 0.35, 0.15 }, { 1, 0.12 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(16, 28),
	Spread = Vector2.new(20, 25), Drag = 1.5, Accel = Vector3.new(0, -55, 0), LI = 0.5, Inherit = 0.3, A = { MaxRate = 30 } })
-- Wobble (yellow zone): nervous flicks off both edges + small warm glints. Rate ∝ level.
local wob = att("Wobble", rider)
pe("Flicks", wob, { Tex = T.DOT, Color = CS(C.Snow), Size = ns({ { 0, 0.28, 0.1 }, { 1, 0.08 } }),
	Life = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(6, 11), Spread = Vector2.new(70, 20), Drag = 2,
	Accel = Vector3.new(0, -35, 0), LI = 0.4, Inherit = 0.6, A = { MaxRate = 28 } })
pe("Glints", wob, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, C.BoostHot } }), Size = ns({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(0.18, 0.3), Speed = NumberRange.new(2, 5), Spread = Vector2.new(80, 80),
	LE = 1, Inherit = 0.8, Rot = NumberRange.new(-15, 15), A = { MaxRate = 14 } })
-- Boost stream (1 s after a booster): hot glints + warm streaks from the tail.
local bs = att("BoostStream", rider)
pe("Sparks", bs, { Tex = T.FLARE, Color = cs({ { 0, C.BoostHot }, { 0.5, C.Boost }, { 1, C.Boost } }),
	Size = ns({ { 0, 0.9, 0.3 }, { 1, 0 } }), Transp = NS(0), Life = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(4, 10),
	Spread = Vector2.new(35, 35), LE = 1, Drag = 3, Inherit = 0.5, Rot = NumberRange.new(-20, 20), Rate = 45, A = { MaxRate = 45 } })
pe("Streaks", bs, { Tex = T.DOT, Color = cs({ { 0, C.BoostHot }, { 1, C.Boost } }), Size = ns({ { 0, 0.35 }, { 1, 0 } }),
	Squash = ns({ { 0, 2.6 }, { 1, 2.6 } }), Orient = PAR, Transp = ns({ { 0, 0.1 }, { 1, 1 } }), Life = NumberRange.new(0.15, 0.25),
	Speed = NumberRange.new(14, 24), Spread = Vector2.new(10, 10), LE = 1, Inherit = 0.2, Rate = 40, A = { MaxRate = 40 } })
-- Trails (attachments are made by Fx on the board / body; these are the look)
local tr = Instance.new("Trail"); tr.Name = "Groove"; tr.FaceCamera = false; tr.Lifetime = 1.4
tr.Color = CS(C.Groove); tr.Transparency = ns({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }); tr.LightInfluence = 1
tr.MinLength = 0.4; tr.WidthScale = ns({ { 0, 1 }, { 1, 0.75 } }); tr.Enabled = false; tr.Parent = rider
local bt = Instance.new("Trail"); bt.Name = "BoostTrail"; bt.FaceCamera = true; bt.Lifetime = 0.35
bt.Color = cs({ { 0, C.BoostHot }, { 0.4, C.Boost }, { 1, C.Boost } }); bt.Transparency = ns({ { 0, 0.15 }, { 1, 1 } })
bt.LightEmission = 1; bt.LightInfluence = 0; bt.WidthScale = ns({ { 0, 1 }, { 1, 0 } }); bt.Enabled = false; bt.Parent = rider

-- ═══ One-shots: Folder of Attachments; emitter attrs Emit (count), Delay (s). Attachment attrs: Flat (bool: Top = ground normal) ═══
local oneshot = folder("OneShot")
-- Boost: hot flash + ground ring + streak burst (at the board)
local boost = folder("Boost", oneshot)
local b1 = att("Core", boost)
pe("Flash", b1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.BoostHot } }), Size = ns({ { 0, 3 }, { 0.3, 7 }, { 1, 8 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.4 }, { 1, 1 } }), Life = NumberRange.new(0.16), LE = 1, Z = 1, A = { Emit = 1 } })
pe("Streaks", b1, { Tex = T.DOT, Color = cs({ { 0, C.BoostHot }, { 1, C.Boost } }), Size = ns({ { 0, 0.5 }, { 1, 0 } }),
	Squash = ns({ { 0, 2.8 }, { 1, 2.8 } }), Orient = PAR, Life = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(30, 55),
	Spread = Vector2.new(180, 60), Drag = 6, LE = 1, A = { Emit = 14 } })
local b2 = att("Ground", boost, { Flat = true })
pe("Ring", b2, { Tex = T.RING, Color = CS(C.Boost), Size = ns({ { 0, 1 }, { 1, 11 } }), Orient = FLAT, Speed = NumberRange.new(0.01),
	Transp = ns({ { 0, 0.05 }, { 0.6, 0.5 }, { 1, 1 } }), Life = NumberRange.new(0.35), LE = 1, Rot = NumberRange.new(0), A = { Emit = 1 } })
-- Land: snow "poof" ring + puffs + chunks (scaled by impact)
local land = folder("Land", oneshot)
local l1 = att("Ground", land, { Flat = true })
pe("Ring", l1, { Tex = T.PUFF8, Grid = G8, Color = CS(C.Snow), Size = ns({ { 0, 3 }, { 1, 9 } }), Orient = FLAT,
	Speed = NumberRange.new(0.01), Transp = ns({ { 0, 0.1 }, { 1, 0.6 } }), Life = NumberRange.new(0.5), LI = 0.6,
	A = { Emit = 1 } })
pe("Puffs", l1, { Tex = T.PUFF8, Grid = G8, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }), Size = ns({ { 0, 1.5, 0.4 }, { 1, 3.5, 0.8 } }),
	Transp = ns({ { 0, 0.05 }, { 1, 0.3 } }), Life = NumberRange.new(0.45, 0.65), Speed = NumberRange.new(8, 14),
	Spread = Vector2.new(75, 75), Drag = 6, LI = 0.6, A = { Emit = 5 } })
pe("Chunks", l1, { Tex = T.DOT, Color = CS(C.Snow), Size = ns({ { 0, 0.4, 0.15 }, { 1, 0.1 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(12, 22),
	Spread = Vector2.new(60, 60), Drag = 1.5, Accel = Vector3.new(0, -60, 0), LI = 0.5, A = { Emit = 12 } })
-- Crash: big snow blast + clumps + lingering powder (scaled by impact speed)
local crash = folder("Crash", oneshot)
local c1 = att("Core", crash)
pe("Flash", c1, { Tex = T.BURST, Color = CS(C.White), Size = ns({ { 0, 4 }, { 0.3, 10 }, { 1, 12 } }),
	Transp = ns({ { 0, 0 }, { 0.4, 0.5 }, { 1, 1 } }), Life = NumberRange.new(0.14), LE = 1, Z = 1, A = { Emit = 1 } })
pe("Blast", c1, { Tex = T.PUFF8, Grid = G8, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }), Size = ns({ { 0, 3, 1 }, { 1, 8, 2 } }),
	Transp = ns({ { 0, 0 }, { 1, 0.2 } }), Life = NumberRange.new(0.7, 1.0), Speed = NumberRange.new(14, 26),
	Spread = Vector2.new(70, 70), Drag = 5, Accel = Vector3.new(0, 3, 0), LI = 0.6, A = { Emit = 8 } })
pe("Powder", c1, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }),
	Size = ns({ { 0, 6, 1.5 }, { 1, 14, 3 } }), Transp = ns({ { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } }), Life = NumberRange.new(1.6, 2.4),
	Speed = NumberRange.new(4, 9), Spread = Vector2.new(80, 80), Drag = 2, Accel = Vector3.new(0, 1.5, 0), LI = 0.8,
	RotSpeed = NumberRange.new(-20, 20), Z = -1, A = { Emit = 5, Delay = 0.05 } })
pe("Clumps", c1, { Tex = T.DOT, Color = cs({ { 0, C.Snow }, { 1, C.Shade } }), Size = ns({ { 0, 0.9, 0.4 }, { 1, 0.3, 0.1 } }),
	Transp = ns({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), Life = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(20, 42),
	Spread = Vector2.new(55, 55), Drag = 0.8, Accel = Vector3.new(0, -70, 0), LI = 0.5, A = { Emit = 26 } })
pe("Glitter", c1, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, C.Ice } }), Size = ns({ { 0, 0 }, { 0.15, 0.8 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 24), Spread = Vector2.new(80, 80), Drag = 3,
	Accel = Vector3.new(0, -12, 0), LE = 1, Rot = NumberRange.new(-20, 20), A = { Emit = 12 } })
local c2 = att("Ground", crash, { Flat = true })
pe("Ring", c2, { Tex = T.PUFF8, Grid = G8, Color = CS(C.Snow), Size = ns({ { 0, 5 }, { 1, 16 } }), Orient = FLAT,
	Speed = NumberRange.new(0.01), Transp = ns({ { 0, 0 }, { 1, 0.5 } }), Life = NumberRange.new(0.7), LI = 0.6, A = { Emit = 1 } })
-- BoneBreak: CRACK — white core, red-hot shock ring (camera-facing, readable from any side), shards. Short: fires up to ~20× per crash.
local bone = folder("BoneBreak", oneshot)
local k1 = att("Core", bone)
pe("Flash", k1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.Bone } }), Size = ns({ { 0, 2.5 }, { 0.25, 5.5 }, { 1, 6 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }), Life = NumberRange.new(0.14), LE = 1, Z = 2, A = { Emit = 1 } })
pe("Ring", k1, { Tex = T.RING, Color = cs({ { 0, C.White }, { 0.3, C.Bone }, { 1, C.Bone } }), Size = ns({ { 0, 0.6 }, { 0.5, 5.5 }, { 1, 7 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }), Life = NumberRange.new(0.28), LE = 1, Rot = NumberRange.new(0, 360), Z = 2, A = { Emit = 1 } })
pe("Shards", k1, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, C.Bone } }), Size = ns({ { 0, 1.4, 0.3 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(0.18, 0.3), Speed = NumberRange.new(18, 30), Spread = Vector2.new(180, 180), Drag = 8,
	LE = 1, Rot = NumberRange.new(-25, 25), Z = 2, A = { Emit = 7 } })
-- Pickup: ice-blue glint + snowflakes burst + ring
local pick = folder("Pickup", oneshot)
local p1 = att("Core", pick)
pe("Flash", p1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.Ice } }), Size = ns({ { 0, 2 }, { 0.3, 5 }, { 1, 5.5 } }),
	Transp = ns({ { 0, 0 }, { 1, 1 } }), Life = NumberRange.new(0.18), LE = 1, Z = 1, A = { Emit = 1 } })
pe("Ring", p1, { Tex = T.RING, Color = CS(C.Ice), Size = ns({ { 0, 0.5 }, { 1, 6 } }), Transp = ns({ { 0, 0.1 }, { 1, 1 } }),
	Life = NumberRange.new(0.3), LE = 1, Rot = NumberRange.new(0), A = { Emit = 1 } })
pe("Flakes", p1, { Tex = T.FLAKE, Color = cs({ { 0, C.White }, { 1, C.Ice } }), Size = ns({ { 0, 0.9, 0.3 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(0.45, 0.7), Speed = NumberRange.new(10, 18), Spread = Vector2.new(180, 180), Drag = 5,
	Accel = Vector3.new(0, -6, 0), LE = 0.6, RotSpeed = NumberRange.new(-200, 200), A = { Emit = 9 } })
-- Record: confetti salvo (artist flipbook) + firework glints + confetti rain
local rec = folder("Record", oneshot)
local r1 = att("Core", rec)
pe("Flash", r1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.BoostHot } }), Size = ns({ { 0, 4 }, { 0.3, 10 }, { 1, 11 } }),
	Transp = ns({ { 0, 0 }, { 1, 1 } }), Life = NumberRange.new(0.25), LE = 1, Z = 1, A = { Emit = 1 } })
pe("Confetti", r1, { Tex = T.CONF, Grid = G8, Color = CS(C.White), Size = ns({ { 0, 5, 1 }, { 1, 7, 1 } }), Transp = NS(0),
	Life = NumberRange.new(1.1, 1.4), Speed = NumberRange.new(16, 26), Spread = Vector2.new(60, 60), Drag = 2.5,
	Accel = Vector3.new(0, -6, 0), Rot = NumberRange.new(0, 360), A = { Emit = 10 } })
pe("Second", r1, { Tex = T.CONF, Grid = G8, Color = CS(C.White), Size = ns({ { 0, 6, 1 }, { 1, 8, 1 } }), Transp = NS(0),
	Life = NumberRange.new(1.1, 1.4), Speed = NumberRange.new(20, 30), Spread = Vector2.new(45, 45), Drag = 2.5,
	Accel = Vector3.new(0, -6, 0), Rot = NumberRange.new(0, 360), A = { Emit = 8, Delay = 0.45 } })
pe("Glints", r1, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 0.5, C.BoostHot }, { 1, C.Ice } }), Size = ns({ { 0, 0 }, { 0.1, 1.3 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(18, 34), Spread = Vector2.new(70, 70), Drag = 2.5,
	Accel = Vector3.new(0, -14, 0), LE = 1, Rot = NumberRange.new(-20, 20), A = { Emit = 24 } })

-- ═══ Screen / camera (client): snowfall, frost overlay, lobby sparkles ═══
local cam = folder("Camera")
local snowP = Instance.new("Part"); snowP.Name = "SnowBox"; snowP.Size = Vector3.new(140, 2, 140); snowP.Transparency = 1
snowP.Anchored = true; snowP.CanCollide = false; snowP.CanQuery = false; snowP.CanTouch = false; snowP.CastShadow = false; snowP.Parent = cam
pe("Flakes", snowP, { Tex = T.FLAKE, Color = CS(C.White), Size = ns({ { 0, 0.32, 0.12 }, { 1, 0.32, 0.12 } }),
	Transp = ns({ { 0, 1 }, { 0.1, 0.15 }, { 0.85, 0.15 }, { 1, 1 } }), Life = NumberRange.new(5, 7), Speed = NumberRange.new(6, 10),
	Dir = Enum.NormalId.Bottom, Spread = Vector2.new(12, 12), Accel = Vector3.new(1.5, 0, 0.8), LI = 0.5, LE = 0.3,
	RotSpeed = NumberRange.new(-60, 60), Rate = 18, A = { MaxRate = 18 } })
pe("Motes", snowP, { Tex = T.DOT, Color = CS(C.White), Size = ns({ { 0, 0.18, 0.06 }, { 1, 0.18, 0.06 } }),
	Transp = ns({ { 0, 1 }, { 0.1, 0.25 }, { 0.85, 0.25 }, { 1, 1 } }), Life = NumberRange.new(5, 7), Speed = NumberRange.new(5, 8),
	Dir = Enum.NormalId.Bottom, Spread = Vector2.new(15, 15), Accel = Vector3.new(1.5, 0, 0.8), LI = 0.5, LE = 0.3,
	Rate = 20, A = { MaxRate = 20 } })
local lob = Instance.new("Part"); lob.Name = "LobbySparkle"; lob.Size = Vector3.new(220, 26, 220); lob.Transparency = 1
lob.Anchored = true; lob.CanCollide = false; lob.CanQuery = false; lob.CanTouch = false; lob.CastShadow = false; lob.Parent = cam
pe("Glints", lob, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, Color3.fromRGB(255, 244, 214) } }), Size = ns({ { 0, 0 }, { 0.5, 0.7, 0.25 }, { 1, 0 } }),
	Transp = NS(0), Life = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(0.3, 1), Spread = Vector2.new(180, 180),
	Accel = Vector3.new(0.6, -0.4, 0.3), LE = 1, Rot = NumberRange.new(-10, 10), Rate = 22, A = { MaxRate = 22 } })
pe("Dust", lob, { Tex = T.DOT, Color = CS(Color3.fromRGB(255, 250, 236)), Size = ns({ { 0, 0 }, { 0.3, 0.22, 0.08 }, { 1, 0 } }),
	Transp = ns({ { 0, 0.2 }, { 1, 0.6 } }), Life = NumberRange.new(4, 6), Speed = NumberRange.new(0.3, 0.8), Spread = Vector2.new(180, 180),
	Accel = Vector3.new(0.5, -0.25, 0.2), LE = 0.6, Rate = 18, A = { MaxRate = 18 } })
-- screen overlays: image ids (Fx builds the ImageLabels)
cam:SetAttribute("LinesImage", T.LINES)
cam:SetAttribute("FrostImage", T.SNOWSCR)

root.Parent = assets
local n = 0
for _, d in root:GetDescendants() do if d:IsA("ParticleEmitter") then n += 1 end end
return "Vfx built: " .. n .. " emitters"
