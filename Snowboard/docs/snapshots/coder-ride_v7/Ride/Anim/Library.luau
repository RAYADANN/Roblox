--!strict
-- Anim.Library (coder-tricks v5, GDD §3-ter): key poses and clips of the rider's tricks. Values are tuned by eye on
-- the R15 rig (Edit-mode previews, docs/reports/shots/tricks_*.jpg). Pro-rider rules: knees to the chest, the hand
-- really on the edge (IK grips), the chest twisted against the spin, anticipation before every big move, overshoot
-- on arrival, the body opens before the landing and absorbs it.
--
-- Channels (all optional, 0 = the plain riding pose). Rider space: «nose» = the physical nose of the board, «toe» /
-- «heel» = the rider's toe / heel side (he faces his toe edge), «front» = the hand / foot on the nose side.
--   Knees            extra knee bend (+ = deeper; legs stay in the bindings)
--   BX BY BZ         board offset, studs: toward the nose / up / toward the heel side (behind the rider)
--   BRoll BPitch BYaw board tilt, °: heel edge up / nose up / nose toward the heel side
--   BSpinY BSpinX    board spin, ° (wrapped): about its up axis / about its long axis (kickflip)
--   PX PY PZ         pelvis offset, studs (toward the nose / up / back)
--   BodyPitch BodyRoll BodyYaw  whole body about the hips, ° (wrapped): chest down / head toward the nose / chest
--                    turned toward the nose (Superman = Pitch 85 + Yaw 90; handstand = Roll 180)
--   CPitch CYaw CRoll chest, °: forward / turned toward the nose / bent toward the nose
--   HPitch HYaw      head, °: up / toward the nose
--   FeetFree         0..1 feet leave the bindings → FF* / RF* (front / rear foot), studs from a straight leg in the
--                    pelvis frame: x toward the nose, y up (+ = knee bent), z back
--   FGrip RGrip      0..1 front / rear hand on the board at FG* / RG*: x along the board toward the nose, z edge
--                    (toe −0.62 … heel +0.62), y above the deck
--   FSh FAb FEl      front arm, °: forward-raise / out-raise / elbow bend (RSh RAb REl = rear arm); added to the
--                    riding arms, the grip IK overrides them for that hand
-- Clip.Signed channels are × the instance Sign (spin direction etc.; see Driver).

local Player = require(script.Parent.Player)
type Pose = Player.Pose
type Clip = Player.Clip
type Key = Player.Key

local L = {}

local function pose(p: Pose): Pose
	return p
end

local function hold(p: Pose, signed: { [string]: boolean }?): Clip
	return { Len = 0, Keys = { { T = 0, P = p } }, Signed = signed }
end

local function merge(a: Pose, b: Pose): Pose
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

-- ── air basics ──────────────────────────────────────────────────────────────────────────────────────────────
L.AirIdle = pose({ FAb = 22, RAb = 22, FSh = 12, RSh = -4, FEl = 18, REl = 18, CPitch = 6 })
-- pop: legs snap, arms thrown up and out, then the air pose
L.Pop = {
	Len = 0.4,
	Keys = {
		{ T = 0, P = { Knees = -0.35, FSh = 45, FAb = 35, RSh = 35, RAb = 30, CPitch = -8, HPitch = 10 } },
		{ T = 0.4, P = L.AirIdle, Ease = "Smooth" },
	},
} :: Clip
-- wind-up on the snow (A/D while charging the ollie / up the kicker): shoulders and head turn AGAINST the coming
-- spin, arms load. Signed: × spin direction.
L.Wind = hold({ CYaw = -48, HYaw = 20, Knees = 0.12, FSh = 25, FAb = 40, RSh = -20, RAb = 30, FEl = 30 },
	{ CYaw = true, HYaw = true })
-- spinning: the chest leads, the head looks over the lead shoulder (spotting), arms wrap in (faster = tighter)
L.Spin = hold({ CYaw = 24, HYaw = 38, Knees = 0.18, FSh = 30, RSh = 26, FAb = -18, RAb = -18, FEl = 55, REl = 55 },
	{ CYaw = true, HYaw = true })
-- flipping / off-axis: grouped — knees to the chest, arms hug the shins, head tucked
L.Fold = hold({ Knees = 0.4, BY = 1.15, CPitch = 34, FSh = 78, RSh = 72, FEl = 75, REl = 80, FAb = -8, RAb = -8, HPitch = -14 })
-- opening before the landing: legs reach, arms out wide, chest up, eyes on the landing
L.Open = hold({ Knees = -0.35, BY = -0.1, CPitch = -6, FAb = 50, RAb = 46, FSh = 18, RSh = 6, FEl = -8, REl = -8, HPitch = -14 })
-- landing: absorb deep and fast, arms forward-down for balance, then rise
L.Land = {
	Len = 0.6,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.07, P = { Knees = 0.5, CPitch = 20, FSh = 38, FAb = 26, RSh = 26, RAb = 32, HPitch = 12 }, Ease = "Out" },
		{ T = 0.6, P = {}, Ease = "Smooth" },
	},
} :: Clip
-- rail press (Signed: +1 nose, −1 tail): weight over the end, the other end up
L.Press = hold({ BPitch = -14, PX = 0.45, CRoll = 14, CPitch = 10, FSh = 30, FAb = 20, RAb = 45 },
	{ BPitch = true, PX = true, CRoll = true })

-- ── grabs: Hold (reached), Tweak (stretched); the clip = anticipation reach → hold with overshoot ──────────────
local function grab(holdP: Pose, tweakP: Pose): { Clip: Clip, Tweak: Pose }
	local reach: Pose = {}
	for k, v in holdP do
		-- halfway there, the grip already on (the hand travels with the IK), the chest dives a bit deeper
		reach[k] = if k == "FGrip" or k == "RGrip" or string.match(k, "^[FR]G[xyz]$") then v
			elseif k == "CPitch" then v * 0.8 + 8 else v * 0.55
	end
	return {
		Clip = { Len = 0.2, Keys = { { T = 0, P = {} }, { T = 0.07, P = reach, Ease = "Out" }, { T = 0.2, P = holdP, Ease = "OutBack" } } },
		Tweak = merge(holdP, tweakP),
	}
end

L.Grabs = {
	Indy = grab(
		{ Knees = 0.25, BY = 1.45, CPitch = 36, CRoll = -6, RGrip = 1, RGx = -0.15, RGz = -0.62, FSh = 40, FAb = 75, FEl = 20, HYaw = 20 },
		{ BY = 1.65, BZ = 0.7, BRoll = 22, BPitch = 12, CPitch = 42, CYaw = -15, FSh = -10, FAb = 115, FEl = 10, HYaw = 35 }
	),
	Mute = grab(
		{ Knees = 0.25, BY = 1.45, CPitch = 38, CYaw = 15, FGrip = 1, FGx = 0.35, FGz = -0.62, RSh = -25, RAb = 65, REl = 20, HYaw = 15 },
		{ BY = 1.65, BYaw = -20, BRoll = -25, BPitch = -12, CPitch = 46, CYaw = 25, RSh = -40, RAb = 100, HYaw = -10 }
	),
	Melon = grab(
		{ Knees = 0.3, BY = 1.5, BZ = 0.45, BRoll = 25, CPitch = 20, CRoll = 10, FGrip = 1, FGx = 0.15, FGz = 0.62, RSh = 30, RAb = 80, REl = 15, HYaw = 25 },
		{ BY = 1.8, BZ = 0.9, BRoll = 45, BPitch = 18, CPitch = 12, CRoll = 18, RSh = 60, RAb = 115, HYaw = 40 }
	),
	Method = grab(
		{ Knees = 0.35, BY = 1.7, BZ = 0.9, BRoll = 45, BPitch = 8, CPitch = 8, FGrip = 1, FGx = 0.2, FGz = 0.62, RSh = 80, RAb = 60, REl = 10, HYaw = 30, HPitch = 10 },
		{ Knees = 0.45, BY = 2.4, BZ = 1.7, BRoll = 80, BPitch = 20, CPitch = -18, CRoll = 10, RSh = 150, RAb = 40, HYaw = 45, HPitch = 20 }
	),
	Stalefish = grab(
		{ Knees = 0.3, BY = 1.45, BZ = 0.55, BRoll = 28, BPitch = -8, CPitch = 20, CYaw = -12, RGrip = 1, RGx = -0.4, RGz = 0.62, FSh = 60, FAb = 45, FEl = 15 },
		{ BY = 1.7, BZ = 0.7, BRoll = 55, BPitch = -20, CPitch = 22, CRoll = -14, CYaw = -20, FSh = 95, FAb = 70 }
	),
	Japan = grab(
		{ Knees = 0.35, BY = 1.5, BZ = 0.6, BRoll = -30, BPitch = -20, BYaw = 12, CPitch = 40, FGrip = 1, FGx = 0.55, FGz = -0.62, RSh = -20, RAb = 70 },
		{ BY = 1.75, BZ = 0.8, BRoll = -55, BPitch = -40, BYaw = 20, CPitch = 54, CYaw = 15, RSh = -45, RAb = 100, HPitch = 15 }
	),
	Nose = grab(
		{ BY = 1.15, BPitch = 30, BX = -0.3, CPitch = 40, CRoll = 18, FGrip = 1, FGx = 2.1, FGz = 0, RSh = -10, RAb = 75, HYaw = 20 },
		{ BY = 1.3, BPitch = 50, BX = -0.6, CPitch = 46, CRoll = 28, Knees = -0.1, RSh = -40, RAb = 105 }
	),
	Tail = grab(
		{ BY = 1.15, BPitch = -30, BX = 0.3, CPitch = 32, CRoll = -18, RGrip = 1, RGx = -2.1, RGz = 0, FSh = 40, FAb = 75, HYaw = -10 },
		{ BY = 1.3, BPitch = -50, BX = 0.6, CPitch = 36, CRoll = -28, FSh = 80, FAb = 105, HYaw = -25 }
	),
}

-- ── Ubers: clips on normalised time 0..1 (Driver plays them at Uber progress). Each: anticipation (crouch + grab),
-- the move with overshoot, the board back under the feet by ~0.8 (TrickConfig.UberSafeAt), settle. ────────────
local function uber(keys: { Key }): Clip
	return { Len = 1, Keys = keys }
end

L.Ubers = {} :: { [string]: Clip }

-- Superman: grabs both heel-edge corners, throws the body out flat behind the board, head first down the hill
local SUPER: Pose = { BodyPitch = 82, BodyYaw = 90, FeetFree = 1, FFy = 0.15, RFy = 0.15, BY = 2.7, BX = 2.4, HPitch = 55,
	FGrip = 1, RGrip = 1, FGx = 0.7, FGz = 0.62, RGx = -0.7, RGz = 0.62, Knees = 0 }
L.Ubers.Superman = uber({
	{ T = 0, P = {} },
	{ T = 0.13, P = { Knees = 0.45, BY = 1.35, CPitch = 32, FGrip = 1, RGrip = 1, FGx = 0.7, FGz = 0.62, RGx = -0.7, RGz = 0.62 }, Ease = "Out" },
	{ T = 0.32, P = SUPER, Ease = "OutBack" },
	{ T = 0.6, P = merge(SUPER, { FFz = -0.35, RFz = 0.35, BodyPitch = 86 }) },
	{ T = 0.8, P = { Knees = 0.35, BY = 1.2, CPitch = 25, FGrip = 1, RGrip = 1, FGx = 0.7, FGz = 0.62, RGx = -0.7, RGz = 0.62 }, Ease = "Smooth" },
	{ T = 1, P = {}, Ease = "Smooth" },
})

-- Handstand: grabs the toe edge, rolls over the nose into a handstand on the board, legs to the sky
local STAND: Pose = { BodyRoll = 180, PY = 1.2, FeetFree = 1, FFx = 0.35, RFx = -0.35, BY = 0, CPitch = -5, HPitch = 30,
	FGrip = 1, RGrip = 1, FGx = 0.55, FGz = -0.4, RGx = -0.55, RGz = -0.4 }
L.Ubers.Handstand = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = { Knees = 0.5, BY = 1.0, CPitch = 36, FGrip = 1, RGrip = 1, FGx = 0.55, FGz = -0.62, RGx = -0.55, RGz = -0.62 }, Ease = "Out" },
	{ T = 0.24, P = merge(STAND, { BodyRoll = 95, PY = 0.6 }), Ease = "In" },
	{ T = 0.36, P = STAND, Ease = "OutBack" },
	{ T = 0.66, P = merge(STAND, { FFz = -0.45, RFz = 0.45, BodyRoll = 186 }) },
	{ T = 0.82, P = { BodyRoll = 330, FGrip = 0.6, RGrip = 0.6, FGx = 0.55, RGx = -0.55, Knees = 0.4, FAb = 40, RAb = 40 }, Ease = "Smooth" },
	{ T = 1, P = { BodyRoll = 360 }, Ease = "Out" },
})

-- Ghost Flip: kicks the board up (it flips twice by itself), backflips without it in a tuck, catches it
L.Ubers["Ghost Flip"] = uber({
	{ T = 0, P = {} },
	{ T = 0.1, P = { Knees = 0.55, CPitch = 26, FSh = 30, RSh = 30 }, Ease = "Out" },
	{ T = 0.22, P = { FeetFree = 1, FFy = 0.8, RFy = 0.8, BY = 3.5, BZ = -0.5, BSpinX = 180, BodyPitch = -60, FSh = 150, RSh = 150, FAb = 20, RAb = 20 }, Ease = "Out" },
	{ T = 0.45, P = { FeetFree = 1, FFy = 1.4, RFy = 1.4, FFz = -0.6, RFz = -0.6, BY = 5.0, BSpinX = 450, BodyPitch = -200, FSh = 80, RSh = 80, FEl = 95, REl = 95 }, Ease = "Linear" },
	{ T = 0.65, P = { FeetFree = 1, FFy = 0.3, RFy = 0.3, BY = 3.0, BSpinX = 650, BodyPitch = -330, FSh = 120, FAb = 60, RSh = 120, RAb = 60 }, Ease = "Linear" },
	{ T = 0.8, P = { FeetFree = 0.25, BY = 0.8, BSpinX = 720, BodyPitch = -360, Knees = 0.5, FAb = 50, RAb = 50 }, Ease = "Out" },
	{ T = 1, P = { BSpinX = 720, BodyPitch = -360 }, Ease = "Smooth" },
})

-- Around the World: the board circles the waist hand to hand, legs split
do
	local keys: { Key } = {
		{ T = 0, P = {} },
		{ T = 0.12, P = { Knees = 0.4, BY = 1.2, CPitch = 26, FGrip = 1, FGx = 0.3, FGz = -0.62 }, Ease = "Out" },
	}
	local r, y = 2.7, 3.1
	local grips = { { 1, 1 }, { 1, 0 }, { 0.6, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0.6 }, { 0, 1 }, { 1, 1 } }
	for i = 0, 8 do
		local th = 45 * i
		local th_ = math.rad(th)
		table.insert(keys, {
			T = 0.24 + 0.055 * i,
			P = {
				BX = r * math.sin(th_), BZ = -r * math.cos(th_), BY = y, BSpinY = th, BRoll = -20,
				FeetFree = 1, FFx = 0.7, RFx = -0.7, FFy = 0.35, RFy = 0.35,
				FGrip = grips[i + 1][1], RGrip = grips[i + 1][2], FGz = 0, RGz = 0, FGx = 0.4, RGx = -0.4,
				CYaw = 25 * math.sin(th_), CPitch = 6, FAb = 40, RAb = 40, FSh = 30, RSh = 30,
			},
			Ease = if i == 0 then "Out" else "Linear",
		})
	end
	table.insert(keys, { T = 0.82, P = { Knees = 0.35, BY = 1.1, BSpinY = 360, FGrip = 1, FGx = 0.3, FGz = -0.62, CPitch = 20 }, Ease = "Smooth" })
	table.insert(keys, { T = 1, P = { BSpinY = 360 }, Ease = "Smooth" })
	L.Ubers["Around the World"] = uber(keys)
end

-- Rocket Man: grabs the nose, the board goes vertical in both hands, the legs hang straight together
local ROCKET: Pose = { BPitch = 88, BY = 3.4, BX = 0, BZ = -1.0, FeetFree = 1, FFy = 0.05, RFy = 0.05, FFx = -0.15, RFx = 0.15,
	FGrip = 1, RGrip = 1, FGx = 2.0, RGx = 1.5, FGz = 0, RGz = 0, CPitch = -6, HPitch = 24, Knees = -0.3 }
L.Ubers["Rocket Man"] = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = { Knees = 0.45, BY = 1.2, BPitch = 20, FGrip = 1, FGx = 1.9, FGz = 0, CPitch = 34 }, Ease = "Out" },
	{ T = 0.3, P = ROCKET, Ease = "OutBack" },
	{ T = 0.62, P = merge(ROCKET, { FFz = -0.45, RFz = 0.35, FFy = 0.35 }) },
	{ T = 0.8, P = { Knees = 0.35, BY = 1.05, BPitch = 18, FGrip = 1, FGx = 1.9, FGz = 0, CPitch = 26 }, Ease = "Smooth" },
	{ T = 1, P = {}, Ease = "Smooth" },
})

-- Handplant: tips over the tail onto one hand, body upside down, the board (still on the feet) to the sky
local PLANT: Pose = { BodyRoll = -180, PY = 1.0, BY = 4.8, BPitch = 180, FSh = 172, FAb = 8, FEl = 0, RSh = 140, RAb = 55,
	CPitch = -10, HPitch = 35, Knees = 0.2 }
L.Ubers.Handplant = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = { Knees = 0.5, BY = 1.0, RGrip = 1, RGx = -0.3, RGz = -0.62, CPitch = 32 }, Ease = "Out" },
	{ T = 0.36, P = PLANT, Ease = "OutBack" },
	{ T = 0.66, P = merge(PLANT, { BodyRoll = -172, FSh = 178 }) },
	{ T = 0.82, P = { Knees = 0.4, BY = 0.6, FAb = 45, RAb = 45, CPitch = 20 }, Ease = "Smooth" },
	{ T = 1, P = {}, Ease = "Smooth" },
})

-- Every pose name the library knows (Edit previews).
function L.Names(): { string }
	local out = {}
	for n in L.Grabs do
		table.insert(out, "Grab:" .. n)
	end
	for n in L.Ubers do
		table.insert(out, "Uber:" .. n)
	end
	table.sort(out)
	return out
end

return L
