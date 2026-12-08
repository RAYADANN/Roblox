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
L.Fold = Styles.FoldBack
-- wind-up on the snow (A/D while charging the ollie / up the kicker): shoulders and head turn AGAINST the coming
-- spin, arms load. Signed: × spin direction.
L.Wind = hold({ CYaw = -52, HYaw = 22, Knees = 0.14, FSh = 28, FAb = 45, RSh = -25, RAb = 34, FEl = 32 },
	{ CYaw = true, HYaw = true })
-- opening before the landing: legs reach, arms out wide, chest up, eyes on the landing
L.Open = hold({ Knees = -0.35, BY = -0.1, CPitch = -6, FAb = 50, RAb = 46, FSh = 18, RSh = 6, FEl = -8, REl = -8, HPitch = -14 })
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

-- v7 (Daniil 16:35 «по сути всего две анимации»): every grab = its own silhouette from behind — where the board goes
-- (in front / nose down / behind the back / tail down / pitched up), which hand, what the free arm does (up, back,
-- pointing), how the chest bends. The tweak changes the shape a lot (board boned out / pulled behind the head).
L.Grabs = {
	-- rear hand on the toe edge, board level in front; free front arm high toward the nose. Tweak «poke»: rear leg
	-- boned, board pushed out in front, front arm straight up
	Indy = grab(
		{ Knees = 0.3, BY = 1.5, CPitch = 32, CRoll = -8, RGrip = 1, RGx = -0.15, RGz = -0.62, FAb = 125, FSh = 20, FEl = 15, HYaw = 25 },
		{ Knees = -0.05, BY = 1.45, BZ = -0.75, BRoll = -22, BPitch = 16, CPitch = 46, FAb = 168, FSh = 0, FEl = 0, HYaw = 42, HPitch = 10 }
	),
	-- front hand on the toe edge, chest twisted toward the nose, rear arm swept back. Tweak: board twisted nose-down
	-- across the body, rear arm straight back like a wing
	Mute = grab(
		{ Knees = 0.3, BY = 1.5, CPitch = 42, CYaw = 22, CRoll = 10, FGrip = 1, FGx = 0.35, FGz = -0.62, RSh = -55, RAb = 50, REl = 10, HYaw = 12, HPitch = -8 },
		{ BY = 1.7, BYaw = -38, BRoll = -32, BPitch = -24, CPitch = 56, CYaw = 36, RSh = -85, RAb = 90, REl = 0, HPitch = 12 }
	),
	-- front hand on the heel edge behind the front leg, board behind, rear arm up. Tweak: board pulled far behind,
	-- rolled up, rear arm overhead, head looks down the line
	Melon = grab(
		{ Knees = 0.35, BY = 1.5, BZ = 0.55, BRoll = 32, CPitch = 22, CRoll = 14, FGrip = 1, FGx = 0.15, FGz = 0.62, RAb = 105, RSh = 35, REl = 12, HYaw = 30 },
		{ BY = 1.85, BZ = 1.05, BRoll = 58, BPitch = 26, CPitch = 10, CRoll = 24, CYaw = -18, RAb = 155, RSh = 15, REl = 0, HYaw = 52, HPitch = 16 }
	),
	-- method: board pulled up behind the back, rolled heel-up, rear arm forward-up. Tweak: board at head height
	-- behind, the body arched back, rear arm overhead
	Method = grab(
		{ Knees = 0.48, BY = 1.85, BZ = 1.05, BRoll = 52, BPitch = 10, CPitch = 4, FGrip = 1, FGx = 0.2, FGz = 0.62, RSh = 95, RAb = 40, REl = 10, HYaw = 35, HPitch = 14 },
		{ Knees = 0.58, BY = 2.65, BZ = 1.95, BRoll = 88, BPitch = 26, CPitch = -28, CRoll = 12, RSh = 172, RAb = 18, REl = 0, HYaw = 52, HPitch = 32 }
	),
	-- rear hand behind the rear leg on the heel edge, board tail-down behind; front arm points down the line.
	-- Tweak: board higher behind, tail down hard, chest turned to the tail
	Stalefish = grab(
		{ Knees = 0.35, BY = 1.5, BZ = 0.6, BRoll = 32, BPitch = -12, CPitch = 26, CYaw = -20, RGrip = 1, RGx = -0.4, RGz = 0.62, FAb = 60, FSh = 25, FEl = 0, HYaw = 36 },
		{ BY = 1.85, BZ = 0.95, BRoll = 62, BPitch = -34, CPitch = 30, CYaw = -30, CRoll = -16, FAb = 110, FSh = 70, HYaw = 55 }
	),
	-- front hand on the toe edge, board pulled behind and up by the front knee, rear arm out back. Tweak: board
	-- almost vertical behind (nose to the sky), chest deep, rear arm high
	Japan = grab(
		{ Knees = 0.42, BY = 1.6, BZ = 0.65, BRoll = -36, BPitch = -22, BYaw = 16, CPitch = 44, FGrip = 1, FGx = 0.55, FGz = -0.62, RAb = 60, RSh = -35, HPitch = -10 },
		{ BY = 1.95, BZ = 1.05, BRoll = -68, BPitch = -48, BYaw = 26, CPitch = 60, CYaw = 18, RAb = 145, RSh = -45, HPitch = 22 }
	),
	-- front hand on the nose, nose up, rear arm up-back. Tweak: nose pitched high (rear leg long), rear arm straight up
	Nose = grab(
		{ BY = 1.2, BPitch = 34, BX = -0.3, Knees = 0.1, CPitch = 46, CRoll = 22, FGrip = 1, FGx = 2.1, FGz = 0, RAb = 110, RSh = -25, HYaw = 20 },
		{ BY = 1.35, BPitch = 58, BX = -0.6, Knees = -0.18, CPitch = 52, CRoll = 34, RAb = 165, RSh = -30, REl = 0, HPitch = 16 }
	),
	-- rear hand on the tail, nose down, front arm points ahead. Tweak: tail pulled high (front leg long), arm higher
	Tail = grab(
		{ BY = 1.2, BPitch = -34, BX = 0.3, Knees = 0.1, CPitch = 34, CRoll = -22, RGrip = 1, RGx = -2.1, RGz = 0, FAb = 60, FSh = 10, FEl = 0, HYaw = 25 },
		{ BY = 1.35, BPitch = -58, BX = 0.6, Knees = -0.18, CPitch = 38, CRoll = -34, FAb = 135, FSh = 30, HYaw = 42, HPitch = 16 }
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
	table.sort(out)
	return out
end

return L
