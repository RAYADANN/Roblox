--!strict
-- Anim.Library (coder-tricks v5, GDD §3-ter; v7: + Styles / Ubers modules, 8 grabs redone as distinct silhouettes): key poses and clips of the rider's tricks. Values are tuned by eye on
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
-- SKI v1 (coder-ride 15.11) — the rider faces the ski noses; «front» = LEFT, «rear» = RIGHT; the board channels above
-- move both skis together (mapping in Ride/RiderTricks header). New per-ski / per-pole channels (Ride/SkiPose header):
--   LSkiX LSkiY LSkiZ, LSkiYaw LSkiPitch LSkiRoll (RSki* = right ski), Split, SplitZ,
--   LPoleTilt LPoleOut, LPoleFree + LPoleFX/FY/FZ/FPitch/FYaw/FRoll (RPole* = right pole).
-- Clip.Signed channels are × the instance Sign (spin direction etc.; see Driver).

local Player = require(script.Parent.Player)
local Styles = require(script.Parent.Styles)
local Ubers = require(script.Parent.Ubers)
type Pose = Player.Pose
type Clip = Player.Clip
type Key = Player.Key

local L = {}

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

-- ── air basics / ollie / landing / riding / rails (v7: the poses live in Anim/Styles) ───────────────────────
L.AirIdle = Styles.AirIdle
L.Pop = Styles.Pop
L.Land = Styles.Land
L.LandSloppy = Styles.LandSloppy
L.RideLoop = Styles.RideLoop
L.Catch = Styles.Catch
L.Rails = Styles.Rails
L.RailBalance = Styles.RailBalance
L.PolePush = Styles.PolePush -- SKI v1: drop-in pole push
L.AirStyles = Styles.AirStyles
L.AirStyleNames = Styles.AirStyleNames
L.Spins = Styles.Spins
L.SpinNames = Styles.SpinNames
L.Spin = Styles.Spins.Tight
L.FoldBack = Styles.FoldBack
L.FoldFront = Styles.FoldFront
L.FoldOff = Styles.FoldOff
L.FoldOffKinds = Styles.FoldOffKinds -- v2: Cork / Rodeo / Misty / Bio / Flatspin
L.FoldOffNames = Styles.FoldOffNames
L.Fold = Styles.FoldBack
-- wind-up on the snow (A/D while charging the ollie / up the kicker): shoulders and head turn AGAINST the coming
-- spin, arms load. Signed: × spin direction.
L.Wind = hold({ CYaw = -70, HYaw = 30, CRoll = -8, Knees = 0.3, FSh = 40, FAb = 60, RSh = -55, RAb = 48, FEl = 40 }, -- v2: a bigger load-up
	{ CYaw = true, HYaw = true, CRoll = true })
-- opening before the landing: legs reach, arms out wide, chest up, eyes on the landing
L.Open = hold({ Knees = -0.4, BY = -0.15, CPitch = -10, FAb = 78, RAb = 74, FSh = 24, RSh = 10, FEl = -8, REl = -8, HPitch = -16,
	LPoleOut = 25, RPoleOut = 25 }) -- v2: arms wide like wings, the poles flare out
-- rail press (Signed: +1 nose, −1 tail): weight over the end, the other end up
L.Press = hold({ BPitch = -16, PX = 0.5, CRoll = 16, CPitch = 12, FSh = 30, FAb = 30, RAb = 70 },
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

-- v2 SKI (coder-ride 15.11, Daniil «у нас игра, а не жизнь»): the 9 ski grabs of GDD §4.2, refs docs/references/
-- sheet_A.jpg (names + the base of the pose), then pushed far past a real skier: skis far from the body at loud angles,
-- the free arm thrown wide / up, the chest arched, the head on the ski. Each grab = its own silhouette from the game
-- camera (behind, above): Safety «/» skis rolled under the hip, Truck Driver skis up in front like a V, Tail one ski
-- diagonal behind the back, Mute an X under the body, Critical skis thrown to the side, Japan one leg folded with the
-- ski standing up behind, Iron Cross a wide V of tails, Blunt one ski vertical, Daffy the splits. The TWEAK is a much
-- bigger second shape (not a nudge). Per-ski channels LSki*/RSki*/Split (Ride/SkiPose); F* = left hand, R* = right.
L.Grabs = {
	-- right hand on the outer edge of the right ski under the boot; skis rolled hard under the right hip, left arm up.
	-- Tweak: skis kicked out to the left and rolled almost on their side, whole rider leans in, arm straight up
	Safety = grab(
		{ Knees = 0.45, BY = 1.6, LSkiRoll = -38, RSkiRoll = -38, LSkiYaw = -10, RSkiYaw = -10, CPitch = 30, CRoll = -14,
			CYaw = -18, RGrip = 1, RGx = 0, RGz = -0.62, FAb = 150, FSh = -10, FEl = 8, HYaw = -28, HPitch = -14 },
		{ BY = 1.8, LSkiRoll = -72, RSkiRoll = -72, LSkiX = -0.7, RSkiX = -0.7, LSkiYaw = -24, RSkiYaw = -24, TiltRoll = 18,
			CRoll = -24, CPitch = 36, FAb = 172, FSh = 0, FEl = 0, HYaw = -45, HPitch = -22 }
	),
	-- both hands on both tips, skis pulled up in front. Tweak: skis almost vertical in a V, legs long, body folded
	-- over them, head up
	["Truck Driver"] = grab(
		{ Knees = 0.35, BY = 1.4, LSkiPitch = 38, RSkiPitch = 38, Split = 0.15, CPitch = 52, TiltYaw = 28, FGrip = 1, FGx = 2.3, FGz = -0.62,
			RGrip = 1, RGx = 2.3, RGz = -0.62, HPitch = 24 },
		{ Knees = -0.1, BY = 1.5, LSkiPitch = 58, RSkiPitch = 58, LSkiYaw = 16, RSkiYaw = -16, Split = 0.35, CPitch = 66,
			TiltPitch = -12, TiltYaw = 40, FGx = 2.6, RGx = 2.6, HPitch = 34 }
	),
	-- right hand on the right tail, the ski pulled up behind the back; left ski reaches forward, left arm up-front.
	-- Tweak: the right ski stands up behind the shoulder, the left one far ahead (a stride), arm overhead, eyes back
	Tail = grab(
		{ Knees = 0.3, BY = 0.9, RSkiY = 1.0, RSkiZ = 0.8, RSkiPitch = -42, LSkiZ = -0.5, LSkiPitch = 12, CPitch = 18,
			CYaw = -32, CRoll = -10, RGrip = 1, RGx = -2.3, RGz = -0.62, FAb = 120, FSh = 45, FEl = 5, HYaw = -40 },
		{ RSkiY = 1.6, RSkiZ = 1.2, RSkiPitch = -74, LSkiZ = -1.2, LSkiY = -0.2, LSkiPitch = 24, CPitch = 8, CYaw = -44,
			TiltRoll = -12, FAb = 168, FSh = 20, FEl = 0, HYaw = -62, HPitch = 12 }
	),
	-- skis crossed in an X under the body, the right hand on the left ski in front of the binding, left arm wide back.
	-- Tweak: the X opens to 90°, skis rolled, body leans over the cross
	Mute = grab(
		{ Knees = 0.45, BY = 1.6, LSkiYaw = -30, RSkiYaw = 30, LSkiY = 0.15, Split = -0.1, CPitch = 38, CYaw = 14, CRoll = 8,
			RGrip = 1, RGx = 0.7, RGz = 0.62, FAb = 110, FSh = -45, FEl = 0, HYaw = 10, HPitch = -18 },
		{ BY = 1.8, LSkiYaw = -48, RSkiYaw = 48, LSkiRoll = 24, RSkiRoll = -24, CPitch = 48, CYaw = 24, CRoll = 16,
			TiltRoll = 14, FAb = 150, FSh = -70, HYaw = 20, HPitch = -28 }
	),
	-- left hand across to the inner edge of the right ski; skis thrown to the right side and rolled, right arm swept
	-- back. Tweak: skis far out to the side, noses down, the whole rider tips over them, arm straight up-back
	Critical = grab(
		{ Knees = 0.4, BY = 1.4, LSkiX = 0.7, RSkiX = 0.7, LSkiRoll = 18, RSkiRoll = 18, LSkiYaw = -14, RSkiYaw = -14, TiltYaw = -30,
			CPitch = 34, CYaw = -26, CRoll = 16, FGrip = 1, FGx = 0.6, FGz = 0.62, RAb = 120, RSh = -40, REl = 5, HYaw = -24, HPitch = -16 },
		{ LSkiX = 1.3, RSkiX = 1.3, LSkiRoll = 34, RSkiRoll = 34, LSkiPitch = -26, RSkiPitch = -26, TiltRoll = -20, TiltYaw = -42,
			CYaw = -38, CRoll = 26, RAb = 165, RSh = -25, REl = 0, HYaw = -40, HPitch = -24 }
	),
	-- the left leg folded up, left hand from under the knee on its ski, the ski standing up behind; the right leg long,
	-- right arm up. Tweak: the left ski vertical behind the head, right leg straight down, body arched
	Japan = grab(
		{ Knees = 0.2, LSkiY = 1.6, LSkiZ = 0.7, LSkiPitch = -48, LSkiYaw = 14, RSkiY = 0.1, RSkiPitch = 6, CPitch = 32,
			CYaw = 12, FGrip = 1, FGx = 0.3, FGz = 0.0, RAb = 135, RSh = 15, REl = 10, HYaw = 22 },
		{ LSkiY = 2.1, LSkiZ = 1.1, LSkiPitch = -82, LSkiYaw = 22, LSkiRoll = -18, RSkiY = -0.35, RSkiPitch = 14,
			Knees = -0.05, CPitch = 18, CYaw = 22, CRoll = -12, RAb = 170, RSh = 0, REl = 0, HYaw = 40, HPitch = 14 }
	),
	-- old-school: tips crossed in front, tails wide apart, knees bent so the tails come up behind, arms out in a T
	-- (no grab). Tweak: the cross goes huge (tails way apart, skis rolled), arms up in a V, chest proud
	["Iron Cross"] = grab(
		{ Knees = 0.35, BY = 1.0, LSkiYaw = -28, RSkiYaw = 28, LSkiPitch = -42, RSkiPitch = -42, LSkiZ = 0.3, RSkiZ = 0.3,
			Split = 0.1, CPitch = -6, FAb = 92, RAb = 92, FEl = 0, REl = 0, HPitch = 12 },
		{ BY = 1.3, LSkiYaw = -36, RSkiYaw = 36, LSkiPitch = -62, RSkiPitch = -62, LSkiRoll = 22, RSkiRoll = -22, Split = 0.25,
			CPitch = -18, TiltPitch = -10, FAb = 140, RAb = 140, FSh = -15, RSh = -15, HPitch = 26 }
	),
	-- left hand on the very end of the left tail, the ski almost vertical beside the body, right arm out low.
	-- Tweak: the ski fully vertical and high (tail at the shoulder), the right leg kicked out, arm overhead
	Blunt = grab(
		{ Knees = 0.3, BY = 0.6, LSkiY = 1.3, LSkiPitch = -70, LSkiZ = -0.2, LSkiX = -0.3, RSkiPitch = 10, RSkiX = 0.2,
			CPitch = 20, CRoll = 18, CYaw = 10, FGrip = 1, FGx = -2.65, FGz = -0.62, RAb = 100, RSh = -20, HYaw = 30 },
		{ LSkiY = 2.0, LSkiPitch = -92, LSkiX = -0.5, RSkiX = 0.6, RSkiRoll = -20, RSkiPitch = 18, Knees = 0.1,
			CRoll = 30, TiltRoll = 16, RAb = 168, RSh = 0, REl = 0, HYaw = 48, HPitch = 10 }
	),
	-- old-school splits: the left ski forward, the right one back, legs long, arms wide (no grab). Tweak: full split
	-- in the air, the front ski nose-up, the back one tail-up, arms up and back like a jump in a ballet
	Daffy = grab(
		{ Knees = -0.15, BY = 0.9, SplitZ = 0.95, LSkiPitch = 18, RSkiPitch = -14, CPitch = 6, TiltYaw = 32, FAb = 110, RAb = 110,
			FSh = 20, RSh = -20, FEl = 0, REl = 0, HPitch = 10 },
		{ Knees = -0.25, BY = 1.0, SplitZ = 1.45, LSkiPitch = 32, RSkiPitch = -30, LSkiY = 0.3, RSkiY = 0.3, CPitch = -10, TiltYaw = 48,
			TiltPitch = -8, FAb = 150, RAb = 150, FSh = 30, RSh = -40, HPitch = 20 }
	),
}

L.Ubers = Ubers

-- Every pose name the library knows (Edit previews).
function L.Names(): { string }
	local out = {}
	for n in L.Grabs do
		table.insert(out, "Grab:" .. n)
	end
	for n in L.Ubers do
		table.insert(out, "Uber:" .. n)
	end
	for n in L.AirStyles do
		table.insert(out, "Air:" .. n)
	end
	for n in L.Spins do
		table.insert(out, "Spin:" .. n)
	end
	for n in L.Rails do
		table.insert(out, "Rail:" .. n)
	end
	for n in L.FoldOffKinds do
		table.insert(out, "Off:" .. n)
	end
	table.sort(out)
	return out
end

return L
