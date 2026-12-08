--!strict
-- Anim.BikeLib (coder-ride v2, GDD §4.4 / §4.5): key poses of the rider ON A BICYCLE — the same keys as Anim/Library
-- (the snowboard one), so Anim/Driver directs both. Refs: docs/references/bikes_tricks (MAVRIX / Streetdog 2026).
-- Rules: one silhouette per trick that reads from behind at 10 studs; anticipation before (knees load, bike pulled
-- up), overshoot on arrival (OutBack), the hands / feet really leave the bars / pedals and come back before the
-- landing (the Open pose and the clip ends put them back).
--
-- Channels (all optional, 0 = the plain riding pose of Ride/BikeRider). Rider space = HRP space: X right, Y up,
-- Z back (front = −Z). Degrees unless said.
--   Knees              extra crouch (+ deeper; −0.3 = legs long)
--   PX PY PZ           pelvis offset, studs (right / up / back)
--   BodyPitch BodyRoll BodyYaw  whole body about the hips: chest down-forward (Superman 75) / to the right / turned right
--   CPitch CYaw CRoll  chest: forward / turned right / bent right;  HPitch HYaw  head: up / right
--   BX BY BZ           bike offset, studs (right / up / back);  BPitch BRoll BYaw  bike: nose up / right side down /
--                      nose right (about the bike centre);  BSteer  bars turned right (static, Turndown)
--   LOff ROff          0..1 left / right hand off the grip → arm from LSh LAb LEl / RSh RAb REl (forward-raise,
--                      out-raise, elbow bend; 0 = hanging down)
--   LSeat RSeat        0..1 hand on the seat instead of the grip
--   LFree RFree        0..1 foot off the pedal → LFx LFy LFz / RFx RFy RFz: studs from a straight leg in the pelvis
--                      frame (x right, y up = knee bends, z back)
--   LBar RBar          0..1 foot on the handlebar (Cliffhanger / Lazy Boy)
-- Procedural, NOT in the clips (Anim/BikeTurns — whole turns must not cross-fade backwards): BWhip (frame round the
-- steer axis), BarSpin (bars), BFlip (bike round the rider), BManual (wheelie pitch about the back wheel).
-- Clip.Signed channels are × the instance Sign (spin direction, rail balance side).

local Player = require(script.Parent.Player)
local BikeUbers = require(script.Parent.BikeUbers)
type Pose = Player.Pose
type Clip = Player.Clip

local L = {}

local function hold(p: Pose, signed: { [string]: boolean }?): Clip
	return { Len = 0, Keys = { { T = 0, P = p } }, Signed = signed }
end

local function strike(p: Pose, len: number?, signed: { [string]: boolean }?): Clip
	local l = len or 0.3
	return { Len = l, Keys = { { T = 0, P = {} }, { T = l, P = p, Ease = "OutBack" } }, Signed = signed }
end

local function merge(a: Pose, b: Pose): Pose
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

local YAW = { CYaw = true, HYaw = true, CRoll = true, BRoll = true }

-- ── air without a trick: one style per air (Driver never repeats the last two) ────────────────────────────
L.AirStyles = {
	-- «proud»: legs long, bike low, chest up, eyes on the horizon
	Proud = strike({ Knees = -0.2, BY = -0.25, CPitch = -10, HPitch = 14 }, 0.35),
	-- scrub to the right: bike laid over, body counters (the classic «whip» look of MTB slopestyle)
	ScrubR = strike({ BRoll = 30, BYaw = 14, CRoll = -12, PX = -0.2, Knees = 0.15, HYaw = -10 }, 0.35),
	ScrubL = strike({ BRoll = -30, BYaw = -14, CRoll = 12, PX = 0.2, Knees = 0.15, HYaw = 10 }, 0.35),
	-- tucked: bike pulled up into the body, knees high
	Tuck = strike({ Knees = 0.4, BY = 0.55, CPitch = 18, HPitch = -6 }, 0.25),
	-- «nac»: nose pulled high, body behind the bars
	Crank = strike({ BPitch = 14, BY = 0.2, CPitch = -8, PZ = 0.3, HPitch = 10 }, 0.35),
}
L.AirStyleNames = { "Proud", "ScrubR", "ScrubL", "Tuck", "Crank" }

-- ── spins (Signed × spin direction): the chest and head lead the turn ─────────────────────────────────────
L.Spins = {
	Tight = hold({ CYaw = 24, HYaw = 42, Knees = 0.25, BY = 0.35, CPitch = 10 }, YAW),
	Open = hold({ CYaw = 30, HYaw = 48, Knees = 0.05, CPitch = -6, BRoll = 10 }, YAW),
	Lead = hold({ CYaw = 36, HYaw = 56, CRoll = 10, Knees = 0.15, BRoll = 16 }, YAW),
}
L.SpinNames = { "Tight", "Open", "Lead" }

-- ── flips: grouping by kind ─────────────────────────────────────────────────────────────────────────────
L.FoldBack = hold({ Knees = 0.45, BY = 0.6, CPitch = 20, HPitch = -12 }) -- tuck: bike pulled into the chest
L.FoldFront = hold({ Knees = 0.3, BY = 0.4, CPitch = 34, HPitch = -22, BPitch = -10 })
L.FoldOff = hold({ Knees = 0.3, BY = 0.5, CPitch = 14, CYaw = 24, CRoll = 14, HYaw = 36, BRoll = 14 }, YAW)

-- ── take-off (bunny hop: legs snap, the bike is pulled up to the body) / air / landing ─────────────────────
L.AirIdle = { Knees = 0.1, CPitch = 4 }
L.Pop = {
	Len = 0.5,
	Keys = {
		{ T = 0, P = { Knees = -0.3, BY = -0.1, CPitch = -6, HPitch = 8 } },
		{ T = 0.15, P = { Knees = 0.35, BY = 0.4, CPitch = 10, BPitch = 6 }, Ease = "Out" },
		{ T = 0.5, P = L.AirIdle, Ease = "Smooth" },
	},
} :: Clip
-- before the landing: legs reach, the bike is pushed down to the ground, eyes on the landing
L.Open = hold({ Knees = -0.25, BY = -0.2, CPitch = -4, HPitch = -10 })
L.Land = {
	Len = 0.7,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.07, P = { Knees = 0.55, CPitch = 14, HPitch = 8 }, Ease = "Out" },
		{ T = 0.24, P = { Knees = 0.3, CPitch = 8 }, Ease = "Smooth" },
		{ T = 0.7, P = {}, Ease = "Smooth" },
	},
} :: Clip
-- sloppy: the body wobbles side to side over the bike, the bike shimmies
L.LandSloppy = {
	Len = 0.9,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.12, P = { CRoll = 16, BRoll = -8, Knees = 0.3, PX = 0.25, HPitch = 10 }, Ease = "Out" },
		{ T = 0.32, P = { CRoll = -14, BRoll = 7, Knees = 0.22, PX = -0.25 }, Ease = "Smooth" },
		{ T = 0.52, P = { CRoll = 6, BRoll = -3, Knees = 0.12 }, Ease = "Smooth" },
		{ T = 0.9, P = {}, Ease = "Smooth" },
	},
} :: Clip
L.RideLoop = {
	Len = 3.2,
	Loop = true,
	Keys = {
		{ T = 0, P = { HYaw = 4, CYaw = 2, Knees = 0.02 } },
		{ T = 1.1, P = { HYaw = -5, CYaw = -2, Knees = -0.02, CPitch = 2 }, Ease = "Smooth" },
		{ T = 2.2, P = { HYaw = 3, HPitch = -3, Knees = 0.03 }, Ease = "Smooth" },
		{ T = 3.2, P = { HYaw = 4, CYaw = 2, Knees = 0.02 }, Ease = "Smooth" },
	},
} :: Clip
L.Catch = {
	Len = 0.5,
	Keys = { { T = 0, P = {} }, { T = 0.06, P = { Knees = 0.32, CPitch = 8 }, Ease = "Out" }, { T = 0.5, P = {}, Ease = "Smooth" } },
} :: Clip
-- wind-up (A/D while charging the hop): shoulders turn against the coming spin (Signed)
L.Wind = hold({ CYaw = -30, HYaw = 16, Knees = 0.15 }, { CYaw = true, HYaw = true })
L.Press = hold({}) -- (snowboard presses; the bike has Feeble / Smith as their own rail poses)
-- manual: weight back over the back wheel, arms long, eyes up the line
L.Manual = hold({ CPitch = -24, Knees = 0.1, PZ = 0.45, PY = -0.15, HPitch = 16 })

-- ── peg grinds (by Grind name) and balance (Signed by the side it falls to) ────────────────────────────────
L.Rails = {
	["Double Peg"] = hold({ Knees = 0.32, CPitch = 12, HPitch = -8 }),
	-- front wheel over the far side of the rail, back peg on it
	Feeble = hold({ BYaw = 18, BRoll = 14, CRoll = -10, PX = -0.2, Knees = 0.3, CPitch = 10, HYaw = -12 }),
	-- front wheel down on the near side, weight forward
	Smith = hold({ BYaw = -18, BRoll = -14, BPitch = -8, CRoll = 10, PX = 0.2, Knees = 0.36, CPitch = 16, HYaw = 12 }),
}
L.RailBalance = hold({ CRoll = -16, PX = -0.25, BRoll = 5 }, { CRoll = true, PX = true, BRoll = true })

-- ── the 8 tricks: Hold (reached) and Tweak (stretched, held longer) — the clip = anticipation → hold with overshoot
local function trick(holdP: Pose, tweakP: Pose, reachAt: number?): { Clip: Clip, Tweak: Pose }
	local reach: Pose = {}
	for k, v in holdP do
		-- halfway there; hands / feet already leaving (Off / Free / Seat / Bar channels jump ahead)
		local lead = string.match(k, "Off$") or string.match(k, "Free$") or string.match(k, "Seat$") or string.match(k, "Bar$")
		reach[k] = if lead then v elseif k == "Knees" then v * 0.5 + 0.2 else v * 0.5
	end
	local t = reachAt or 0.08
	return {
		Clip = { Len = 0.22, Keys = { { T = 0, P = {} }, { T = t, P = reach, Ease = "Out" }, { T = 0.22, P = holdP, Ease = "OutBack" } } },
		Tweak = merge(holdP, tweakP),
	}
end

local SUPER: Pose = { LFree = 1, RFree = 1, LFx = -0.15, RFx = 0.15, LFy = 0.1, RFy = 0.1, BodyPitch = 70, PY = 0.55,
	PZ = 1.0, BY = -0.2, CPitch = -8, HPitch = 42 }

L.Grabs = {
	-- ↑ Superman: hands on the bars, the body flown out flat behind the bike, legs together
	Superman = trick(SUPER, { BodyPitch = 86, PY = 0.8, PZ = 1.5, BY = -0.45, BZ = -0.3, LFx = -0.25, RFx = 0.25, HPitch = 58 }),
	-- ↗ Superman Seat Grab: left hand on the seat, right fist flown forward, bike pushed ahead and turned
	["Superman Seat Grab"] = trick(
		merge(SUPER, { LSeat = 1, ROff = 1, RSh = 160, RAb = 12, REl = 6, BZ = -0.9, BY = -0.3, BYaw = 12, PZ = 1.6, PY = 0.6, BodyPitch = 64 }),
		{ BodyPitch = 82, RSh = 176, BYaw = 24, BRoll = 16, PZ = 2.0, PY = 0.9, BY = -0.5, LFx = -0.35, RFx = 0.35, HPitch = 55 }
	),
	-- → Barspin: the bars are thrown round (Anim/BikeTurns), hands open wide for the catch, bike pulled up, eyes on the bars
	Barspin = trick(
		{ Knees = 0.25, BY = 0.35, CPitch = 8, HPitch = -15, LAb = 38, RAb = 38, LSh = 32, RSh = 32, LEl = 40, REl = 40 },
		{ CPitch = 14, HPitch = -22, BY = 0.5, LAb = 48, RAb = 48 }
	),
	-- ↘ Tailwhip: kicks the frame round the bars (Anim/BikeTurns), feet up and apart, the body over the bars looking down
	Tailwhip = trick(
		{ LFree = 1, RFree = 1, LFx = -0.55, RFx = 0.55, LFy = 0.9, RFy = 0.9, LFz = 0.2, RFz = 0.2, PY = 0.6, CPitch = 18, HPitch = -25, BY = -0.3 },
		{ LFx = -1.0, RFx = 1.0, LFy = 0.55, RFy = 0.55, LFz = 0.6, RFz = 0.6, HPitch = -5, CPitch = 10 } -- no-footer
	),
	-- ↓ No-Hander: both hands off, arms wide, knees pinch the seat, chest proud
	["No-Hander"] = trick(
		{ LOff = 1, ROff = 1, LAb = 95, RAb = 95, LSh = 10, RSh = 10, LEl = 10, REl = 10, CPitch = -12, HPitch = 12, Knees = 0.15, BY = 0.25, PY = 0.2 },
		{ LAb = 140, RAb = 140, LSh = -30, RSh = -30, CPitch = -22, HPitch = 22, BY = 0.15 }
	),
	-- ↙ Can-Can: the left foot crosses over the top tube to the right side, head turned to it
	["Can-Can"] = trick(
		{ LFree = 1, LFx = 1.5, LFy = 0.7, LFz = -0.4, CRoll = -10, CYaw = -12, HYaw = 25, BRoll = -8, PX = -0.2 },
		{ LFx = 2.0, LFy = 1.3, LFz = -0.7, CRoll = -16, BRoll = -14, HYaw = 32 }
	),
	-- ← Tabletop: the bike laid flat on its side under the body, knees up, chest over it
	Tabletop = trick(
		{ BRoll = -60, BYaw = -25, BY = 0.6, Knees = 0.4, CRoll = 18, CPitch = 18, HYaw = -20, PX = 0.3 },
		{ BRoll = -85, BYaw = -35, BY = 0.9, CRoll = 26, CPitch = 24, PX = 0.45 }
	),
	-- ↖ Turndown: bars turned down, bike rolled the other way, the body twisted to look back over the shoulder
	Turndown = trick(
		{ BSteer = -60, BRoll = 35, BYaw = 18, CYaw = -25, CRoll = -14, HYaw = 30, HPitch = -10, Knees = 0.3, BY = 0.3 },
		{ BSteer = -85, BRoll = 55, BYaw = 26, CYaw = -40, HYaw = 45, CRoll = -20 }
	),
}

L.Ubers = BikeUbers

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
	for n in L.Rails do
		table.insert(out, "Rail:" .. n)
	end
	table.sort(out)
	return out
end

return L
