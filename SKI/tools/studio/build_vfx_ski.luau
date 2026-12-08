-- tools/studio/build_vfx_ski.luau (vfx-ski-v1, 15.11) — assembles ReplicatedStorage.Assets.Vfx in Studio (run whole in
-- execute_luau, Edit). Look + timing live on these templates; src/shared/Fx.luau only clones, places, scales, emits.
-- SKI look: golden hour (Riders Republic) — powder lit cream/peach with cool lavender shade, sun-lit gold glints in the
-- spray ("diamond dust"), warm amber boost, coral CRACK, rose+gold Uber. Textures = free Creator Store images + engine.
local RS = game:GetService("ReplicatedStorage")
local T = {
	SMOKE4 = "rbxassetid://13346862770", PUFF8 = "rbxassetid://11632052078", DOT = "rbxassetid://242109931",
	FLAKE = "rbxassetid://1190797289", FLARE = "rbxassetid://122000198974865", BURST = "rbxassetid://6490035152",
	RING = "rbxassetid://70668101542387", CONF = "rbxassetid://100372830113463",
	LINES = "rbxassetid://105323735180936", SNOWSCR = "rbxassetid://15626847359",
	SPARK = "rbxasset://textures/particles/sparkles_main.dds",
}
local rgb = Color3.fromRGB
local C = {
	White = Color3.new(1, 1, 1), Cream = rgb(255, 248, 236), Peach = rgb(255, 222, 188), Lav = rgb(196, 204, 236),
	LavDeep = rgb(160, 168, 214), GoldHot = rgb(255, 238, 186), Gold = rgb(255, 198, 92), Amber = rgb(255, 146, 60),
	Coral = rgb(255, 98, 78), Rose = rgb(255, 86, 150), Violet = rgb(150, 80, 230), Groove = rgb(186, 194, 230),
}
local NS, CS, R = NumberSequence.new, ColorSequence.new, NumberRange.new
local function ns(t) local k = {} for _, p in t do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end return NS(k) end
local function cs(t) local k = {} for _, p in t do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end return CS(k) end
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"; assets.Parent = RS
local keepCos = nil
local old = assets:FindFirstChild("Vfx")
if old then keepCos = old:FindFirstChild("Cosmetic"); if keepCos then keepCos.Parent = nil end; old:Destroy() end
local root = Instance.new("Folder"); root.Name = "Vfx"
root:SetAttribute("Builder", "tools/studio/build_vfx_ski.luau vfx-ski-v1")
local function folder(name, parent) local f = Instance.new("Folder"); f.Name = name; f.Parent = parent or root; return f end
local function att(name, parent, attrs)
	local a = Instance.new("Attachment"); a.Name = name
	for k, v in attrs or {} do a:SetAttribute(k, v) end
	a.Parent = parent; return a
end
local function pe(name, parent, p)
	local e = Instance.new("ParticleEmitter"); e.Name = name
	e.Enabled = false; e.Rate = p.Rate or 0
	e.Texture = p.Tex; e.Color = p.Color or CS(C.Cream)
	e.Size = p.Size; e.Transparency = p.Transp or ns({ { 0, 0 }, { 1, 1 } })
	e.Lifetime = p.Life; e.Speed = p.Speed or R(0)
	e.SpreadAngle = p.Spread or Vector2.new(0, 0); e.Acceleration = p.Accel or Vector3.zero
	e.Drag = p.Drag or 0; e.Rotation = p.Rot or R(0, 360); e.RotSpeed = p.RotSpeed or R(0)
	e.LightEmission = p.LE or 0; e.LightInfluence = p.LI or 0; e.Brightness = p.Bright or 1
	e.EmissionDirection = p.Dir or Enum.NormalId.Top; e.ZOffset = p.Z or 0
	e.Orientation = p.Orient or Enum.ParticleOrientation.FacingCamera
	e.LockedToPart = p.Locked or false; e.VelocityInheritance = p.Inherit or 0
	e.Squash = p.Squash or NS(0)
	if p.Grid then
		e.FlipbookLayout = p.Grid; e.FlipbookMode = p.Mode or Enum.ParticleFlipbookMode.OneShot
		if p.Fps then e.FlipbookFramerate = R(p.Fps) end
	end
	for k, v in p.A or {} do e:SetAttribute(k, v) end
	e.Parent = parent; return e
end
local G4, G8 = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookLayout.Grid8x8
local RANDOM = Enum.ParticleFlipbookMode.Random
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local PAR = Enum.ParticleOrientation.VelocityParallel
local SNOW = cs({ { 0, C.Cream }, { 0.45, C.Peach }, { 1, C.Lav } }) -- sun-lit → shade
local GLINT = cs({ { 0, C.White }, { 0.4, C.GoldHot }, { 1, C.Gold } })

-- ═══ Rider (per ski: Spray / Carve / Brake / Groove; centre: Wobble / BoostStream / BoostTrail) ═══
local rider = folder("Rider")
rider:SetAttribute("TrickIce", cs({ { 0, C.White }, { 0.4, C.Peach }, { 1, C.Gold } }))
rider:SetAttribute("TrickGold", cs({ { 0, C.GoldHot }, { 0.4, C.Gold }, { 1, C.Amber } }))
rider:SetAttribute("TrickFire", cs({ { 0, C.Gold }, { 0.35, C.Amber }, { 1, C.Coral } }))
rider:SetAttribute("TrickUber", cs({ { 0, C.White }, { 0.35, C.Rose }, { 1, C.Violet } }))
local spray = att("Spray", rider)
pe("Powder", spray, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = SNOW,
	Size = ns({ { 0, 0.5, 0.15 }, { 0.35, 1.7, 0.35 }, { 1, 2.9, 0.5 } }), Transp = ns({ { 0, 0.25 }, { 0.3, 0.45 }, { 1, 1 } }),
	Life = R(0.5, 0.85), Speed = R(6, 13), Spread = Vector2.new(22, 32), Drag = 4, Accel = Vector3.new(0, 2.5, 0),
	LI = 0.45, LE = 0.08, Inherit = 0.35, RotSpeed = R(-40, 40), Z = -0.5, A = { MaxRate = 28 } })
pe("Grains", spray, { Tex = T.DOT, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.2, 0.08 }, { 1, 0.05 } }),
	Transp = ns({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), Life = R(0.3, 0.55), Speed = R(10, 20), Spread = Vector2.new(28, 28),
	Drag = 2, Accel = Vector3.new(0, -40, 0), LI = 0.3, Inherit = 0.3, A = { MaxRate = 32 } })
pe("Dust", spray, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.25, 0.5, 0.15 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.3, 0.5), Speed = R(5, 11), Spread = Vector2.new(35, 35), Drag = 3, Accel = Vector3.new(0, -6, 0),
	LE = 1, Inherit = 0.35, Rot = R(-15, 15), A = { MaxRate = 12 } })
local carve = att("Carve", rider)
pe("Fan", carve, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = SNOW,
	Size = ns({ { 0, 0.7, 0.25 }, { 0.35, 2.2, 0.45 }, { 1, 3.4, 0.6 } }), Transp = ns({ { 0, 0.15 }, { 0.35, 0.4 }, { 1, 1 } }),
	Life = R(0.4, 0.75), Speed = R(13, 24), Spread = Vector2.new(16, 28), Drag = 5, Accel = Vector3.new(0, -6, 0),
	LI = 0.45, LE = 0.08, Inherit = 0.3, RotSpeed = R(-60, 60), Z = -0.3, A = { MaxRate = 34 } })
pe("Chunks", carve, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.32, 0.12 }, { 1, 0.1 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = R(0.4, 0.7), Speed = R(16, 28), Spread = Vector2.new(18, 24),
	Drag = 1.5, Accel = Vector3.new(0, -55, 0), LI = 0.35, Inherit = 0.3, A = { MaxRate = 26 } })
pe("Glints", carve, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.2, 0.6, 0.2 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.3, 0.5), Speed = R(12, 22), Spread = Vector2.new(20, 26), Drag = 3, Accel = Vector3.new(0, -20, 0),
	LE = 1, Inherit = 0.3, Rot = R(-15, 15), A = { MaxRate = 14 } })
local brake = att("Brake", rider)
pe("Wall", brake, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = SNOW,
	Size = ns({ { 0, 1, 0.3 }, { 0.3, 3.2, 0.6 }, { 1, 4.6, 0.8 } }), Transp = ns({ { 0, 0.1 }, { 0.4, 0.35 }, { 1, 1 } }),
	Life = R(0.5, 0.85), Speed = R(14, 24), Spread = Vector2.new(30, 14), Drag = 4.5, Accel = Vector3.new(0, -10, 0),
	LI = 0.45, LE = 0.08, Inherit = 0.5, RotSpeed = R(-50, 50), Z = -0.4, A = { MaxRate = 40 } })
pe("Chunks", brake, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.38, 0.15 }, { 1, 0.12 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = R(0.45, 0.8), Speed = R(18, 32), Spread = Vector2.new(34, 16),
	Drag = 1.2, Accel = Vector3.new(0, -60, 0), LI = 0.35, Inherit = 0.5, A = { MaxRate = 45 } })
pe("Glints", brake, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.2, 0.7, 0.2 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.35, 0.6), Speed = R(14, 26), Spread = Vector2.new(30, 16), Drag = 2.5, Accel = Vector3.new(0, -25, 0),
	LE = 1, Inherit = 0.5, Rot = R(-15, 15), A = { MaxRate = 16 } })
local wob = att("Wobble", rider)
pe("Flicks", wob, { Tex = T.DOT, Color = CS(C.Cream), Size = ns({ { 0, 0.26, 0.1 }, { 1, 0.08 } }),
	Life = R(0.25, 0.4), Speed = R(6, 11), Spread = Vector2.new(70, 20), Drag = 2, Accel = Vector3.new(0, -35, 0),
	LI = 0.3, Inherit = 0.6, A = { MaxRate = 28 } })
pe("Glints", wob, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, C.Amber } }), Size = ns({ { 0, 0 }, { 0.2, 0.65 }, { 1, 0 } }),
	Transp = NS(0), Life = R(0.18, 0.3), Speed = R(2, 5), Spread = Vector2.new(80, 80), LE = 1, Inherit = 0.8,
	Rot = R(-15, 15), A = { MaxRate = 14 } })
local bs = att("BoostStream", rider)
pe("Sparks", bs, { Tex = T.FLARE, Color = cs({ { 0, C.GoldHot }, { 0.5, C.Amber }, { 1, C.Coral } }),
	Size = ns({ { 0, 0.95, 0.3 }, { 1, 0 } }), Transp = NS(0), Life = R(0.22, 0.42), Speed = R(4, 10),
	Spread = Vector2.new(35, 35), LE = 1, Drag = 3, Inherit = 0.5, Rot = R(-20, 20), A = { MaxRate = 45 } })
pe("Streaks", bs, { Tex = T.DOT, Color = cs({ { 0, C.GoldHot }, { 1, C.Amber } }), Size = ns({ { 0, 0.38 }, { 1, 0 } }),
	Squash = ns({ { 0, 2.6 }, { 1, 2.6 } }), Orient = PAR, Transp = ns({ { 0, 0.1 }, { 1, 1 } }), Life = R(0.15, 0.25),
	Speed = R(16, 26), Spread = Vector2.new(10, 10), LE = 1, Inherit = 0.2, A = { MaxRate = 40 } })
pe("Embers", bs, { Tex = T.SPARK, Color = cs({ { 0, C.GoldHot }, { 1, C.Coral } }), Size = ns({ { 0, 0.6 }, { 1, 0.1 } }),
	Transp = ns({ { 0, 0.1 }, { 1, 1 } }), Life = R(0.35, 0.6), Speed = R(3, 7), Spread = Vector2.new(50, 50), Drag = 2,
	Accel = Vector3.new(0, 4, 0), LE = 1, Inherit = 0.4, A = { MaxRate = 22 } })
local tr = Instance.new("Trail"); tr.Name = "Groove"; tr.FaceCamera = false; tr.Lifetime = 1.6
tr.Color = CS(C.Groove); tr.Transparency = ns({ { 0, 0.4 }, { 0.6, 0.65 }, { 1, 1 } }); tr.LightInfluence = 1
tr.MinLength = 0.4; tr.WidthScale = ns({ { 0, 1 }, { 1, 0.7 } }); tr.Enabled = false; tr.Parent = rider
local bt = Instance.new("Trail"); bt.Name = "BoostTrail"; bt.FaceCamera = true; bt.Lifetime = 0.4
bt.Color = cs({ { 0, C.GoldHot }, { 0.4, C.Gold }, { 1, C.Amber } }); bt.Transparency = ns({ { 0, 0.1 }, { 1, 1 } })
bt.LightEmission = 1; bt.LightInfluence = 0; bt.WidthScale = ns({ { 0, 1 }, { 1, 0 } }); bt.Enabled = false; bt.Parent = rider

-- ═══ One-shots: Folder of Attachments. Emitter attrs Emit (count), Delay (s). Attachment attrs Flat / Lift / AimUp ═══
local one = folder("OneShot")
local function burst(parent, color, s0, s1, life, z) -- white core flash (1–3 frames)
	return pe("Flash", parent, { Tex = T.BURST, Color = color, Size = ns({ { 0, s0 }, { 0.3, s1 }, { 1, s1 * 1.1 } }),
		Transp = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }), Life = R(life), LE = 1, Z = z or 1, Locked = true, A = { Emit = 1 } })
end
-- Boost: hot flash + amber ground ring + gold streaks + embers
local boost = folder("Boost", one)
local b1 = att("Core", boost)
burst(b1, cs({ { 0, C.White }, { 1, C.GoldHot } }), 3, 7, 0.16)
pe("Streaks", b1, { Tex = T.DOT, Color = cs({ { 0, C.GoldHot }, { 1, C.Amber } }), Size = ns({ { 0, 0.5 }, { 1, 0 } }),
	Squash = ns({ { 0, 2.8 }, { 1, 2.8 } }), Orient = PAR, Life = R(0.2, 0.35), Speed = R(30, 55), Spread = Vector2.new(180, 60),
	Drag = 6, LE = 1, A = { Emit = 16 } })
pe("Embers", b1, { Tex = T.SPARK, Color = cs({ { 0, C.GoldHot }, { 1, C.Coral } }), Size = ns({ { 0, 1 }, { 1, 0.2 } }),
	Transp = ns({ { 0, 0 }, { 1, 1 } }), Life = R(0.4, 0.7), Speed = R(8, 16), Spread = Vector2.new(180, 180), Drag = 3,
	Accel = Vector3.new(0, 6, 0), LE = 1, A = { Emit = 10 } })
local b2 = att("Ground", boost, { Flat = true })
pe("Ring", b2, { Tex = T.RING, Color = cs({ { 0, C.GoldHot }, { 1, C.Amber } }), Size = ns({ { 0, 1 }, { 1, 12 } }), Orient = FLAT,
	Speed = R(0.01), Transp = ns({ { 0, 0.05 }, { 0.6, 0.5 }, { 1, 1 } }), Life = R(0.35), LE = 1, Rot = R(0), A = { Emit = 1 } })
-- Land: sun-lit poof ring + puffs + chunks + a few gold glints (scaled by impact)
local land = folder("Land", one)
local l1 = att("Ground", land, { Flat = true })
pe("Ring", l1, { Tex = T.PUFF8, Grid = G8, Color = CS(C.Cream), Size = ns({ { 0, 3 }, { 1, 9.5 } }), Orient = FLAT,
	Speed = R(0.01), Transp = ns({ { 0, 0.1 }, { 1, 0.6 } }), Life = R(0.5), LI = 0.45, LE = 0.08, A = { Emit = 1 } })
pe("Puffs", l1, { Tex = T.PUFF8, Grid = G8, Color = SNOW, Size = ns({ { 0, 1.5, 0.4 }, { 1, 3.6, 0.8 } }),
	Transp = ns({ { 0, 0.05 }, { 1, 0.3 } }), Life = R(0.45, 0.65), Speed = R(8, 14), Spread = Vector2.new(75, 75), Drag = 6,
	LI = 0.45, LE = 0.08, A = { Emit = 5 } })
pe("Chunks", l1, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.4, 0.15 }, { 1, 0.1 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = R(0.4, 0.7), Speed = R(12, 22), Spread = Vector2.new(60, 60),
	Drag = 1.5, Accel = Vector3.new(0, -60, 0), LI = 0.35, A = { Emit = 12 } })
pe("Glints", l1, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.35, 0.55), Speed = R(10, 18), Spread = Vector2.new(65, 65), Drag = 3, Accel = Vector3.new(0, -14, 0),
	LE = 1, Rot = R(-15, 15), A = { Emit = 6 } })
-- Pop (take-off off a kicker): snow kicked back-up from the tails + small flat ring + glints
local pop = folder("Pop", one)
local q1 = att("Kick", pop, { Lift = 0.2 })
pe("Kick", q1, { Tex = T.PUFF8, Grid = G8, Color = SNOW, Size = ns({ { 0, 0.8, 0.3 }, { 1, 2.6, 0.5 } }),
	Transp = ns({ { 0, 0.05 }, { 1, 0.4 } }), Life = R(0.35, 0.5), Speed = R(10, 18), Spread = Vector2.new(30, 30), Drag = 6,
	LI = 0.45, LE = 0.08, A = { Emit = 4 } })
pe("Chunks", q1, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.32, 0.12 }, { 1, 0.08 } }),
	Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = R(0.35, 0.6), Speed = R(14, 26), Spread = Vector2.new(28, 28),
	Drag = 1.5, Accel = Vector3.new(0, -60, 0), LI = 0.35, A = { Emit = 12 } })
pe("Glints", q1, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.2, 0.6 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.3, 0.45), Speed = R(12, 20), Spread = Vector2.new(35, 35), Drag = 3, LE = 1, A = { Emit = 5 } })
local q2 = att("Ground", pop, { Flat = true })
pe("Ring", q2, { Tex = T.RING, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.8 }, { 1, 6 } }), Orient = FLAT,
	Speed = R(0.01), Transp = ns({ { 0, 0.1 }, { 0.6, 0.55 }, { 1, 1 } }), Life = R(0.28), LE = 0.6, Rot = R(0), A = { Emit = 1 } })
-- LandClean: gold-white shock ring on the snow + core blink + gold glints + snow boom
local lc = folder("LandClean", one)
local lc1 = att("Ground", lc, { Flat = true })
pe("Shock", lc1, { Tex = T.RING, Orient = FLAT, Speed = R(0.01), Rot = R(0, 360), Size = ns({ { 0, 2 }, { 0.4, 12 }, { 1, 16 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.4 }, { 1, 1 } }), Life = R(0.4), Color = cs({ { 0, C.White }, { 0.4, C.GoldHot }, { 1, C.Gold } }),
	LE = 1, A = { Emit = 1 } })
pe("Boom", lc1, { Tex = T.PUFF8, Grid = G8, Color = SNOW, Speed = R(14, 22), Spread = Vector2.new(80, 80),
	Size = ns({ { 0, 2, 0.5 }, { 1, 4.5, 1 } }), Transp = ns({ { 0, 0.05 }, { 1, 0.35 } }), Life = R(0.5, 0.7), Drag = 6,
	LI = 0.45, LE = 0.08, A = { Emit = 4 } })
local lc2 = att("Core", lc, { Lift = 1 })
pe("Blink", lc2, { Tex = T.BURST, Size = ns({ { 0, 1.5 }, { 0.3, 5 }, { 1, 5.5 } }), Transp = ns({ { 0, 0 }, { 1, 1 } }),
	Life = R(0.12), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }), LE = 1, A = { Emit = 1 } })
pe("Glints", lc2, { Tex = T.FLARE, Speed = R(10, 20), Spread = Vector2.new(70, 70), Drag = 3, Accel = Vector3.new(0, -12, 0),
	Size = ns({ { 0, 0 }, { 0.15, 0.9 }, { 1, 0 } }), Transp = NS(0), Life = R(0.4, 0.6), Color = GLINT, LE = 1, A = { Emit = 10 } })
-- LandSloppy: cool lavender clumps thrown sideways + dull puffs, NO glints (reads as «bad»)
local ls = folder("LandSloppy", one)
local ls1 = att("Ground", ls, { Flat = true })
pe("Clumps", ls1, { Tex = T.DOT, Speed = R(14, 26), Spread = Vector2.new(85, 30), Accel = Vector3.new(0, -60, 0),
	Size = ns({ { 0, 0.55, 0.2 }, { 1, 0.15 } }), Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Life = R(0.45, 0.75),
	Color = cs({ { 0, C.Lav }, { 1, C.LavDeep } }), LI = 0.6, A = { Emit = 18 } })
pe("Dull", ls1, { Tex = T.PUFF8, Grid = G8, Speed = R(6, 12), Spread = Vector2.new(85, 40), Size = ns({ { 0, 1.6, 0.4 }, { 1, 3.8, 0.8 } }),
	Transp = ns({ { 0, 0.1 }, { 1, 0.45 } }), Color = cs({ { 0, C.Lav }, { 1, C.LavDeep } }), Life = R(0.5, 0.75), Drag = 5,
	LI = 0.6, A = { Emit = 5 } })
-- Crash: white flash + big sun-lit blast + lingering powder + clumps + gold glitter + ground ring
local crash = folder("Crash", one)
local c1 = att("Core", crash)
pe("Flash", c1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 4 }, { 0.3, 10 }, { 1, 12 } }),
	Transp = ns({ { 0, 0 }, { 0.4, 0.5 }, { 1, 1 } }), Life = R(0.14), LE = 1, Z = 1, A = { Emit = 1 } })
pe("Blast", c1, { Tex = T.PUFF8, Grid = G8, Color = SNOW, Size = ns({ { 0, 3, 1 }, { 1, 8.5, 2 } }),
	Transp = ns({ { 0, 0 }, { 1, 0.2 } }), Life = R(0.7, 1.0), Speed = R(14, 26), Spread = Vector2.new(70, 70), Drag = 5,
	Accel = Vector3.new(0, 3, 0), LI = 0.45, LE = 0.08, A = { Emit = 8 } })
pe("Powder", c1, { Tex = T.SMOKE4, Grid = G4, Mode = RANDOM, Color = cs({ { 0, C.Peach }, { 1, C.Lav } }),
	Size = ns({ { 0, 6, 1.5 }, { 1, 14, 3 } }), Transp = ns({ { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } }), Life = R(1.6, 2.4),
	Speed = R(4, 9), Spread = Vector2.new(80, 80), Drag = 2, Accel = Vector3.new(0, 1.5, 0), LI = 0.5, LE = 0.05,
	RotSpeed = R(-20, 20), Z = -1, A = { Emit = 5, Delay = 0.05 } })
pe("Clumps", c1, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.9, 0.4 }, { 1, 0.3, 0.1 } }),
	Transp = ns({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }), Life = R(0.8, 1.3), Speed = R(20, 42), Spread = Vector2.new(55, 55),
	Drag = 0.8, Accel = Vector3.new(0, -70, 0), LI = 0.35, A = { Emit = 26 } })
pe("Glitter", c1, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.15, 0.85 }, { 1, 0 } }), Transp = NS(0),
	Life = R(0.5, 0.9), Speed = R(10, 24), Spread = Vector2.new(80, 80), Drag = 3, Accel = Vector3.new(0, -12, 0), LE = 1,
	Rot = R(-20, 20), A = { Emit = 14 } })
local c2 = att("Ground", crash, { Flat = true })
pe("Ring", c2, { Tex = T.PUFF8, Grid = G8, Color = CS(C.Cream), Size = ns({ { 0, 5 }, { 1, 16 } }), Orient = FLAT,
	Speed = R(0.01), Transp = ns({ { 0, 0 }, { 1, 0.5 } }), Life = R(0.7), LI = 0.45, A = { Emit = 1 } })
-- BoneBreak: CRACK — white core, coral shock ring (camera-facing), radial crack streaks, shards. Short, fires often.
local bone = folder("BoneBreak", one)
local k1 = att("Core", bone)
pe("Flash", k1, { Tex = T.BURST, Color = cs({ { 0, C.White }, { 1, C.Coral } }), Size = ns({ { 0, 2.5 }, { 0.25, 5.5 }, { 1, 6 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }), Life = R(0.14), LE = 1, Z = 2, A = { Emit = 1 } })
pe("Ring", k1, { Tex = T.RING, Color = cs({ { 0, C.White }, { 0.3, C.Coral }, { 1, C.Amber } }), Size = ns({ { 0, 0.6 }, { 0.5, 5.5 }, { 1, 7 } }),
	Transp = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }), Life = R(0.28), LE = 1, Rot = R(0, 360), Z = 2, A = { Emit = 1 } })
pe("Cracks", k1, { Tex = T.DOT, Color = cs({ { 0, C.White }, { 1, C.Coral } }), Size = ns({ { 0, 0.55 }, { 1, 0.1 } }),
	Squash = ns({ { 0, 3 }, { 1, 3 } }), Orient = PAR, Transp = ns({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }), Life = R(0.12, 0.2),
	Speed = R(26, 40), Spread = Vector2.new(180, 180), Drag = 10, LE = 1, Z = 2, A = { Emit = 8 } })
pe("Shards", k1, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 1, C.Coral } }), Size = ns({ { 0, 1.4, 0.3 }, { 1, 0 } }),
	Transp = NS(0), Life = R(0.18, 0.3), Speed = R(18, 30), Spread = Vector2.new(180, 180), Drag = 8, LE = 1, Rot = R(-25, 25),
	Z = 2, A = { Emit = 6 } })
-- Pickup: warm glint + flakes + ring
local pick = folder("Pickup", one)
local p1 = att("Core", pick)
burst(p1, cs({ { 0, C.White }, { 1, C.GoldHot } }), 2, 5, 0.18)
pe("Ring", p1, { Tex = T.RING, Color = cs({ { 0, C.GoldHot }, { 1, C.Gold } }), Size = ns({ { 0, 0.5 }, { 1, 6 } }),
	Transp = ns({ { 0, 0.1 }, { 1, 1 } }), Life = R(0.3), LE = 1, Rot = R(0), Locked = true, A = { Emit = 1 } })
pe("Flakes", p1, { Tex = T.FLAKE, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.9, 0.3 }, { 1, 0 } }),
	Transp = NS(0), Life = R(0.45, 0.7), Speed = R(10, 18), Spread = Vector2.new(180, 180), Drag = 5, Accel = Vector3.new(0, -6, 0),
	LE = 0.6, RotSpeed = R(-200, 200), A = { Emit = 9 } })
-- Record: confetti salvo + gold firework glints
local rec = folder("Record", one)
local r1 = att("Core", rec)
burst(r1, cs({ { 0, C.White }, { 1, C.GoldHot } }), 4, 10, 0.25)
pe("Confetti", r1, { Tex = T.CONF, Grid = G8, Color = CS(C.White), Size = ns({ { 0, 5, 1 }, { 1, 7, 1 } }), Transp = NS(0),
	Life = R(1.1, 1.4), Speed = R(16, 26), Spread = Vector2.new(60, 60), Drag = 2.5, Accel = Vector3.new(0, -6, 0), A = { Emit = 10 } })
pe("Glints", r1, { Tex = T.FLARE, Color = cs({ { 0, C.White }, { 0.5, C.GoldHot }, { 1, C.Rose } }), Size = ns({ { 0, 0 }, { 0.1, 1.3 }, { 1, 0 } }),
	Transp = NS(0), Life = R(0.8, 1.4), Speed = R(18, 34), Spread = Vector2.new(70, 70), Drag = 2.5, Accel = Vector3.new(0, -14, 0),
	LE = 1, Rot = R(-20, 20), A = { Emit = 22 } })
-- PolePlant: tiny puff + ring at the basket + a few chunks (frequent → small, 2 layers + ring)
local pp = folder("PolePlant", one)
local pp1 = att("Ground", pp, { Flat = true })
pe("Puff", pp1, { Tex = T.PUFF8, Grid = G8, Color = SNOW, Size = ns({ { 0, 0.5, 0.15 }, { 1, 1.6, 0.3 } }),
	Transp = ns({ { 0, 0.1 }, { 1, 0.5 } }), Life = R(0.35, 0.5), Speed = R(3, 6), Spread = Vector2.new(60, 60), Drag = 6,
	LI = 0.45, LE = 0.08, A = { Emit = 3 } })
pe("Ring", pp1, { Tex = T.RING, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.3 }, { 1, 2.4 } }), Orient = FLAT,
	Speed = R(0.01), Transp = ns({ { 0, 0.15 }, { 1, 1 } }), Life = R(0.25), LE = 0.5, Rot = R(0), A = { Emit = 1 } })
pe("Chunks", pp1, { Tex = T.DOT, Color = cs({ { 0, C.Cream }, { 1, C.Lav } }), Size = ns({ { 0, 0.22, 0.08 }, { 1, 0.06 } }),
	Life = R(0.3, 0.45), Speed = R(6, 11), Spread = Vector2.new(40, 40), Accel = Vector3.new(0, -50, 0), LI = 0.35, A = { Emit = 6 } })
-- SpinRing: peach→gold ring around the rotation axis (locked to the root) + swirl glints
local sr = folder("SpinRing", one)
local sr1 = att("Core", sr)
pe("Ring", sr1, { Tex = T.RING, Orient = FLAT, Speed = R(0.01), Locked = true, Size = ns({ { 0, 2.4 }, { 0.35, 5.6 }, { 1, 7.4 } }),
	Transp = ns({ { 0, 0.05 }, { 0.55, 0.45 }, { 1, 1 } }), Life = R(0.3), Color = cs({ { 0, C.White }, { 0.4, C.Peach }, { 1, C.Gold } }),
	LE = 1, RotSpeed = R(-320, -200), Z = -0.5, A = { Emit = 1 } })
pe("Swirl", sr1, { Tex = T.FLARE, Locked = true, Speed = R(7, 11), Spread = Vector2.new(88, 88), Drag = 5,
	Size = ns({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }), Transp = NS(0), Life = R(0.22, 0.32), Color = GLINT, LE = 1,
	RotSpeed = R(-200, 200), A = { Emit = 5 } })
-- Grab: tight flash + ring + glints at the hand (white → gold)
local gr = folder("Grab", one)
local g1 = att("Core", gr)
burst(g1, cs({ { 0, C.White }, { 1, C.GoldHot } }), 0.6, 2.6, 0.13)
pe("Ring", g1, { Tex = T.RING, Locked = true, Size = ns({ { 0, 0.4 }, { 0.6, 3.4 }, { 1, 4 } }), Transp = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }),
	Life = R(0.22), Color = cs({ { 0, C.White }, { 1, C.Gold } }), LE = 1, A = { Emit = 1 } })
pe("Glints", g1, { Tex = T.FLARE, Locked = true, Speed = R(8, 14), Spread = Vector2.new(180, 180), Drag = 7,
	Size = ns({ { 0, 0 }, { 0.15, 0.8 }, { 1, 0 } }), Transp = NS(0), Life = R(0.18, 0.28), Color = GLINT, LE = 1, A = { Emit = 6 } })
-- Uber: flash → double shock ring (gold, rose) → spark burst → late twinkles. Sunset rose + gold.
local ub = folder("Uber", one)
local u1 = att("Core", ub)
burst(u1, cs({ { 0, C.White }, { 1, C.Rose } }), 3, 13, 0.2)
pe("Ring", u1, { Tex = T.RING, Locked = true, Size = ns({ { 0, 1 }, { 0.5, 14 }, { 1, 18 } }), Transp = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
	Life = R(0.4), Color = cs({ { 0, C.White }, { 0.3, C.GoldHot }, { 1, C.Gold } }), LE = 1, A = { Emit = 1 } })
pe("Ring2", u1, { Tex = T.RING, Locked = true, Size = ns({ { 0, 1 }, { 0.5, 10 }, { 1, 13 } }), Transp = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
	Life = R(0.36), Color = cs({ { 0, C.White }, { 1, C.Rose } }), LE = 1, A = { Emit = 1, Delay = 0.09 } })
pe("Sparks", u1, { Tex = T.FLARE, Speed = R(26, 46), Spread = Vector2.new(180, 180), Drag = 4, Accel = Vector3.new(0, -10, 0),
	Size = ns({ { 0, 1.5, 0.4 }, { 1, 0 } }), Transp = NS(0), Life = R(0.45, 0.75), Color = cs({ { 0, C.White }, { 0.3, C.Gold }, { 1, C.Rose } }),
	LE = 1, RotSpeed = R(-120, 120), Inherit = 0.6, A = { Emit = 26 } })
pe("Streaks", u1, { Tex = T.DOT, Speed = R(40, 70), Spread = Vector2.new(180, 180), Drag = 6, Size = ns({ { 0, 0.5 }, { 1, 0 } }),
	Squash = ns({ { 0, 2.8 }, { 1, 2.8 } }), Orient = PAR, Life = R(0.2, 0.32), Color = cs({ { 0, C.GoldHot }, { 1, C.Rose } }), LE = 1,
	Inherit = 0.6, A = { Emit = 18 } })
pe("Twinkle", u1, { Tex = T.FLARE, Locked = true, Speed = R(2, 5), Spread = Vector2.new(180, 180), Drag = 2,
	Size = ns({ { 0, 0 }, { 0.3, 1.1 }, { 1, 0 } }), Transp = NS(0), Life = R(0.4, 0.7), Color = cs({ { 0, C.White }, { 1, C.GoldHot } }),
	LE = 1, A = { Emit = 10, Delay = 0.16 } })
-- ComboBank (combo ribbon closed): gold flash + ring + coin glints fountain
local cb = folder("ComboBank", one)
local cb1 = att("Core", cb)
burst(cb1, cs({ { 0, C.White }, { 1, C.Gold } }), 1.5, 5, 0.18)
pe("Ring", cb1, { Tex = T.RING, Locked = true, Size = ns({ { 0, 0.6 }, { 1, 6.5 } }), Transp = ns({ { 0, 0.05 }, { 1, 1 } }),
	Life = R(0.32), Color = cs({ { 0, C.GoldHot }, { 1, C.Gold } }), LE = 1, A = { Emit = 1 } })
pe("Coins", cb1, { Tex = T.FLARE, Locked = true, Speed = R(12, 22), Spread = Vector2.new(45, 45), Drag = 2, Accel = Vector3.new(0, -24, 0),
	Size = ns({ { 0, 0 }, { 0.12, 0.9 }, { 1, 0 } }), Transp = NS(0), Life = R(0.55, 0.8), Color = GLINT, LE = 1,
	RotSpeed = R(-160, 160), A = { Emit = 12 } })

-- ═══ Camera (client): warm snowfall motes, lobby sparkles, 3D wind streaks, screen overlays ═══
local cam = folder("Camera")
local function box(name, size, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.Transparency = 1; p.Anchored = true
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false; p.Parent = parent; return p
end
local snowP = box("SnowBox", Vector3.new(140, 2, 140), cam)
pe("Flakes", snowP, { Tex = T.FLAKE, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.3, 0.12 }, { 1, 0.3, 0.12 } }),
	Transp = ns({ { 0, 1 }, { 0.1, 0.2 }, { 0.85, 0.2 }, { 1, 1 } }), Life = R(5, 7), Speed = R(5, 9), Dir = Enum.NormalId.Bottom,
	Spread = Vector2.new(12, 12), Accel = Vector3.new(1.5, 0, 0.8), LI = 0.4, LE = 0.35, RotSpeed = R(-60, 60), Rate = 16, A = { MaxRate = 16 } })
pe("Motes", snowP, { Tex = T.DOT, Color = CS(C.GoldHot), Size = ns({ { 0, 0.16, 0.06 }, { 1, 0.16, 0.06 } }),
	Transp = ns({ { 0, 1 }, { 0.1, 0.3 }, { 0.85, 0.3 }, { 1, 1 } }), Life = R(5, 7), Speed = R(4, 7), Dir = Enum.NormalId.Bottom,
	Spread = Vector2.new(15, 15), Accel = Vector3.new(1.5, 0, 0.8), LI = 0.2, LE = 0.6, Rate = 18, A = { MaxRate = 18 } })
local lob = box("LobbySparkle", Vector3.new(220, 26, 220), cam)
pe("Glints", lob, { Tex = T.FLARE, Color = GLINT, Size = ns({ { 0, 0 }, { 0.5, 0.7, 0.25 }, { 1, 0 } }), Transp = NS(0),
	Life = R(1.2, 2.2), Speed = R(0.3, 1), Spread = Vector2.new(180, 180), Accel = Vector3.new(0.6, -0.4, 0.3), LE = 1,
	Rot = R(-10, 10), Rate = 22, A = { MaxRate = 22 } })
pe("Dust", lob, { Tex = T.DOT, Color = CS(C.GoldHot), Size = ns({ { 0, 0 }, { 0.3, 0.22, 0.08 }, { 1, 0 } }),
	Transp = ns({ { 0, 0.2 }, { 1, 0.6 } }), Life = R(4, 6), Speed = R(0.3, 0.8), Spread = Vector2.new(180, 180),
	Accel = Vector3.new(0.5, -0.25, 0.2), LE = 0.6, Rate = 18, A = { MaxRate = 18 } })
-- Wind: slabs left / right / top in camera space (attr Offset); streaks fly back past the camera (Back = toward it)
local wind = Instance.new("Model"); wind.Name = "Wind"; wind.Parent = cam
wind:SetAttribute("WindFrom", 110); wind:SetAttribute("WindFull", 210)
for _, d in { { "L", Vector3.new(7, 22, 46), CFrame.new(-16, 1, -34) }, { "R", Vector3.new(7, 22, 46), CFrame.new(16, 1, -34) },
	{ "T", Vector3.new(30, 5, 46), CFrame.new(0, 11, -34) } } do
	local p = box("Wind" .. d[1], d[2], wind); p:SetAttribute("Offset", d[3])
	pe("Streaks", p, { Tex = T.DOT, Color = cs({ { 0, C.White }, { 1, C.Peach } }), Size = ns({ { 0, 0.32 }, { 0.5, 0.42 }, { 1, 0.2 } }),
		Squash = ns({ { 0, 3 }, { 1, 3 } }), Orient = PAR, Transp = ns({ { 0, 1 }, { 0.15, 0.45 }, { 0.75, 0.55 }, { 1, 1 } }),
		Life = R(0.22, 0.34), Speed = R(150, 210), Dir = Enum.NormalId.Back, LE = 0.5, Locked = true, A = { MaxRate = 34 } })
	pe("Long", p, { Tex = T.DOT, Color = CS(C.White), Size = ns({ { 0, 0.55 }, { 1, 0.4 } }), Squash = ns({ { 0, 3 }, { 1, 3 } }),
		Orient = PAR, Transp = ns({ { 0, 1 }, { 0.2, 0.7 }, { 0.8, 0.75 }, { 1, 1 } }), Life = R(0.18, 0.26), Speed = R(220, 280),
		Dir = Enum.NormalId.Back, LE = 0.5, Locked = true, A = { MaxRate = 10 } })
end
cam:SetAttribute("LinesImage", T.LINES)
cam:SetAttribute("FrostImage", T.SNOWSCR)
cam:SetAttribute("LinesFrom", 115)
cam:SetAttribute("LinesFull", 215)
cam:SetAttribute("LinesAlpha", 0.55)
cam:SetAttribute("LinesColor", rgb(255, 238, 214))

if keepCos then keepCos.Parent = root end
root.Parent = assets
local n, m = 0, 0
for _, d in root:GetDescendants() do if d:IsA("ParticleEmitter") then n += 1 elseif d:IsA("Trail") then m += 1 end end
return "Vfx built: " .. n .. " emitters, " .. m .. " trails, " .. #root:GetDescendants() .. " instances"
