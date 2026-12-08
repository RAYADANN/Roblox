--!strict
-- Anim.Styles (coder-ride v7, Daniil 10.11 16:35 «больше различных анимаций»): every pose that is not a grab or an
-- Uber — air styles without a grab, spin styles, flip groupings, the ollie, landings, riding and rails. Channels:
-- see the Anim/Library header. Arms (FSh/FAb/FEl, RSh/RAb/REl, °) add to the riding arms (already ≈ 38° out): Ab raises the arm out to
-- the side (90 = horizontal, 160 = overhead), Sh swings it forward (+, toward the toes) / back (−), El bends it.
-- Rules (pro riders / SSX refs, docs/references/ssx/air_tricks/sheet.jpg): one silhouette per pose that reads
-- from 10 studs behind; anticipation before a big move, overshoot on arrival (OutBack), follow-through of the arms
-- (loose arm springs in Anim/Player).

local Player = require(script.Parent.Player)
type Pose = Player.Pose
type Clip = Player.Clip

local S = {}

local function hold(p: Pose, signed: { [string]: boolean }?): Clip
	return { Len = 0, Keys = { { T = 0, P = p } }, Signed = signed }
end

-- a pose reached with overshoot (the arms keep going a bit, then settle)
local function strike(p: Pose, len: number?, signed: { [string]: boolean }?): Clip
	local l = len or 0.3
	return { Len = l, Keys = { { T = 0, P = {} }, { T = l, P = p, Ease = "OutBack" } }, Signed = signed }
end

local YAW = { CYaw = true, HYaw = true, CRoll = true }

-- ── air styles without a grab (picked per air in Driver, never the same twice in a row) ─────────────────────
S.AirStyles = {
	-- arms wide, chest proud: «look at me»
	Wide = strike({ FAb = 58, RAb = 58, FEl = 4, REl = 4, CPitch = -6, HPitch = 10, Knees = 0.08 }),
	-- airplane: chest forward over the board, arms swept back like wings
	Airplane = strike({ FAb = 50, RAb = 50, FSh = -45, RSh = -45, FEl = 0, REl = 0, CPitch = 32, HPitch = 26, Knees = 0.22 }),
	-- both arms up in a V (victory)
	Victory = strike({ FAb = 155, RAb = 155, FEl = 8, REl = 8, CPitch = -12, HPitch = 22, Knees = 0.05 }, 0.35),
	-- «чек»: front fist pumped up, rear arm low behind
	Check = strike({ FAb = 165, FEl = 75, RAb = 25, RSh = -30, REl = 15, CPitch = -6, HPitch = 16, HYaw = 22, CRoll = 8 }, 0.25),
	-- point down the line with the front arm, rear arm back, look where you go
	Point = strike({ FAb = 56, FSh = 6, FEl = 0, RAb = 55, RSh = -50, REl = 18, CYaw = 18, HYaw = 30, Knees = 0.15 }),
	-- boned out: legs long, board pushed out in front, lazy lay-back, arms low
	Bone = strike({ Knees = -0.3, BZ = -0.45, BPitch = 10, CPitch = -16, FAb = 38, RAb = 38, FSh = -35, RSh = -35, HPitch = 14 }, 0.4),
	-- compact ball: knees up, hands over the knees
	Ball = strike({ Knees = 0.55, BY = 0.85, CPitch = 36, FSh = 62, RSh = 62, FEl = 70, REl = 70, FAb = 10, RAb = 10, HPitch = -6 }, 0.25),
	-- looks back over the rear shoulder, rear arm high, front arm across
	LookBack = strike({ CYaw = -32, HYaw = -55, RAb = 135, REl = 25, FAb = 30, FSh = 55, FEl = 60, Knees = 0.2, CRoll = -10 }, 0.35),
	-- swimmer: one arm up front, one back (a stretched stride in the air)
	Stride = strike({ FAb = 120, FSh = 40, FEl = 10, RAb = 70, RSh = -70, REl = 5, CYaw = 12, CPitch = 8, Knees = -0.05, HPitch = 12 }, 0.35),
}
S.AirStyleNames = { "Wide", "Airplane", "Victory", "Check", "Point", "Bone", "Ball", "LookBack", "Stride" }

-- ── spins (Signed: × spin direction): one style per air. v2 SKI (Daniil «эффектнее»): the arms THROW the spin (the
-- lead arm whips past the head, the other wraps), the chest leads by a lot, the knees come high; skis loud too ──────
local SPIN = { CYaw = true, HYaw = true, CRoll = true, TiltRoll = true, LSkiYaw = true, RSkiYaw = true }
S.Spins = {
	-- tight: knees to the chest, skis crossed a bit under the seat, arms locked over the chest — a fast drill
	Tight = hold({ CYaw = 40, HYaw = 55, Knees = 0.5, BY = 1.1, LSkiYaw = -14, RSkiYaw = 14, FSh = 78, RSh = 78, FAb = -30,
		RAb = -30, FEl = 125, REl = 125, CPitch = 22, HPitch = -10, TiltRoll = 8 }, SPIN),
	-- helicopter (old-school): upright, legs long, arms straight out in a T, poles out like rotor blades
	Open = hold({ CYaw = 36, HYaw = 50, Knees = -0.1, BY = 0.4, CPitch = -10, FAb = 92, RAb = 92, FEl = 0, REl = 0,
		HPitch = 12, LPoleOut = 70, RPoleOut = 70, LPoleTilt = 40, RPoleTilt = 40 }, SPIN),
	-- lead arm: the lead arm overhead whipping the spin, the other across the belly, the body leans into the turn
	Lead = hold({ CYaw = 50, HYaw = 66, Knees = 0.35, BY = 0.8, FAb = 165, FSh = 25, FEl = 10, RSh = 85, RAb = -20, REl = 115,
		CPitch = 14, CRoll = 18, TiltRoll = 16 }, SPIN),
	-- cross: skis crossed in a wide X, one arm up, one out — a Mute-ish spin that reads from far
	Cross = hold({ CYaw = 42, HYaw = 58, Knees = 0.4, BY = 1.2, LSkiYaw = -34, RSkiYaw = 34, FAb = 150, FEl = 10, RAb = 80,
		RSh = -40, CPitch = 26, CRoll = 10, TiltRoll = 10 }, SPIN),
}
S.SpinNames = { "Tight", "Open", "Lead", "Cross" }

-- ── flips: grouping by kind ─────────────────────────────────────────────────────────────────────────────────
-- backflip: a hard tuck — knees to the nose, skis tight under the seat, arms hug the shins, head in
S.FoldBack = hold({ Knees = 0.62, BY = 1.6, CPitch = 46, FSh = 88, RSh = 82, FEl = 92, REl = 96, FAb = -10, RAb = -10, HPitch = -24 })
-- frontflip: a pike — legs long, chest flat on the knees, arms reach past the tips
S.FoldFront = hold({ Knees = 0.05, BY = 0.9, LSkiPitch = 20, RSkiPitch = 20, CPitch = 78, FSh = 140, RSh = 135, FEl = 6,
	REl = 6, FAb = 8, RAb = 8, HPitch = -34 })
-- v2 off-axis (Signed by the spin): the WHOLE rider is laid over on a tilted axis (TiltRoll / TiltPitch), so the
-- corkscrew reads; refs sheet_A2 (RR Cork / Rodeo / Misty / Bio + real inverts)
S.FoldOffKinds = {
	-- Cork: spin-led, the axis tipped ~40°, knees up, skis crossed, lead arm wraps over the head
	Cork = hold({ TiltRoll = 40, Knees = 0.5, BY = 1.3, LSkiYaw = -18, RSkiYaw = 18, CPitch = 26, CYaw = 30, CRoll = 18,
		FAb = 150, FEl = 30, RSh = 90, RAb = -16, REl = 110, HYaw = 40, HPitch = -14 }, SPIN),
	-- Rodeo: laid back over the shoulder, skis over the head side, arms thrown back
	Rodeo = hold({ TiltRoll = 55, TiltPitch = -25, Knees = 0.35, BY = 1.1, LSkiRoll = 20, RSkiRoll = 20, CPitch = -8,
		CYaw = 34, CRoll = 22, FAb = 130, FSh = -50, RAb = 110, RSh = -40, HYaw = 52, HPitch = 20 }, SPIN),
	-- Misty: forward and over — the chest dives, the skis whip over the head, one arm reaches for the snow
	Misty = hold({ TiltRoll = 45, TiltPitch = 30, Knees = 0.45, BY = 1.2, LSkiPitch = 18, RSkiPitch = 18, CPitch = 50,
		CYaw = 28, FSh = 120, FAb = 40, FEl = 0, RSh = 60, RAb = -10, REl = 100, HYaw = 34, HPitch = -30 }, SPIN),
	-- Bio: back-ish but facing forward, skis held in a Japan-like fold (left ski up), arm thrown wide
	Bio = hold({ TiltRoll = 50, TiltPitch = -10, Knees = 0.35, LSkiY = 1.2, LSkiZ = 0.6, LSkiPitch = -35, BY = 0.8,
		CPitch = 24, CYaw = 40, CRoll = 14, FAb = 40, FSh = 60, FEl = 70, RAb = 150, REl = 5, HYaw = 50 }, SPIN),
	-- Flatspin: the body flat as a plate, legs long, arms out — a disc
	Flatspin = hold({ TiltRoll = 72, Knees = 0.0, BY = 0.6, Split = 0.25, CPitch = 8, CYaw = 20, FAb = 90, RAb = 90,
		FEl = 0, REl = 0, HYaw = 30, HPitch = 10 }, SPIN),
}
S.FoldOffNames = { "Cork", "Rodeo", "Misty", "Bio", "Flatspin" }
S.FoldOff = S.FoldOffKinds.Cork

-- ── ollie: legs snap, arms fly, then the knees tuck up (the «ollie tuck») and settle into the air pose ────────
S.AirIdle = { FAb = 22, RAb = 22, FSh = 12, RSh = -4, FEl = 18, REl = 18, CPitch = 6 }
S.Pop = {
	Len = 0.55,
	Keys = {
		{ T = 0, P = { Knees = -0.4, FSh = 50, FAb = 40, RSh = 38, RAb = 34, CPitch = -10, HPitch = 12 } },
		{ T = 0.16, P = { Knees = 0.4, BY = 0.55, CPitch = 14, FSh = 30, FAb = 55, RSh = 10, RAb = 45, FEl = 30, REl = 30 }, Ease = "Out" },
		{ T = 0.55, P = S.AirIdle, Ease = "Smooth" },
	},
} :: Clip

-- ── landing: absorb ∝ impact, arms swing through forward (follow-through), then rise ───────────────────────
S.Land = {
	Len = 0.7,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.07, P = { Knees = 0.52, CPitch = 22, FSh = 40, FAb = 28, RSh = 28, RAb = 34, HPitch = 12 }, Ease = "Out" },
		{ T = 0.24, P = { Knees = 0.3, CPitch = 12, FSh = 55, FAb = 12, RSh = 45, RAb = 14, FEl = 30, REl = 30 }, Ease = "Smooth" },
		{ T = 0.7, P = {}, Ease = "Smooth" },
	},
} :: Clip
-- sloppy: arms windmill to save it, chest wobbles side to side
S.LandSloppy = {
	Len = 0.9,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.12, P = { FAb = 130, RAb = 20, RSh = -40, CRoll = 16, Knees = 0.25, HPitch = 10 }, Ease = "Out" },
		{ T = 0.32, P = { FAb = 25, FSh = 40, RAb = 125, CRoll = -14, Knees = 0.2 }, Ease = "Smooth" },
		{ T = 0.52, P = { FAb = 95, RAb = 70, CRoll = 6, Knees = 0.12 }, Ease = "Smooth" },
		{ T = 0.9, P = {}, Ease = "Smooth" },
	},
} :: Clip

-- ── riding: the stance breathes, arms alive (loop), a bump is caught by the legs and the arms ──────────────
S.RideLoop = {
	Len = 3.2,
	Loop = true,
	Keys = {
		{ T = 0, P = { FAb = 4, RAb = -3, HYaw = 3, Knees = 0.02 } },
		{ T = 0.8, P = { FAb = -4, RAb = 6, FEl = 10, HYaw = -2, Knees = -0.02, CPitch = 2 }, Ease = "Smooth" },
		{ T = 1.6, P = { FAb = 7, RAb = 2, REl = 12, HYaw = 4, Knees = 0.03 }, Ease = "Smooth" },
		{ T = 2.4, P = { FAb = -2, RAb = -5, FEl = 6, HYaw = -3, Knees = -0.01, CPitch = 3 }, Ease = "Smooth" },
		{ T = 3.2, P = { FAb = 4, RAb = -3, HYaw = 3, Knees = 0.02 }, Ease = "Smooth" },
	},
} :: Clip
S.Catch = {
	Len = 0.5,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.06, P = { Knees = 0.32, CPitch = 10, FAb = 38, RAb = 34, FSh = 15, HPitch = 8 }, Ease = "Out" },
		{ T = 0.5, P = {}, Ease = "Smooth" },
	},
} :: Clip

-- ── SKI v1: drop-in pole push (GDD §3.2; Controller fires «PolePush» twice): reach forward and plant the poles near
-- the boots, pull through with the chest down and the arms straight back, recover. The pole tilt is added to the
-- riding tilt (RideConfig.PoleTiltDeg): −48 = almost vertical at the plant, +30 = trailing far back at the finish.
S.PolePush = {
	Len = 0.62,
	Keys = {
		{ T = 0, P = {} },
		{ T = 0.16, P = { FSh = 46, RSh = 46, FEl = -24, REl = -24, CPitch = -4, Knees = -0.08, LPoleTilt = -48, RPoleTilt = -48, HPitch = 6 }, Ease = "Out" },
		{ T = 0.42, P = { FSh = -72, RSh = -72, FEl = -38, REl = -38, CPitch = 30, Knees = 0.22, LPoleTilt = 34, RPoleTilt = 34, HPitch = -10 }, Ease = "In" },
		{ T = 0.62, P = {}, Ease = "Smooth" },
	},
} :: Clip

-- ── rails (by the slide's name; presses keep Library.Press) ───────────────────────────────────────────────
S.Rails = {
	["50-50"] = hold({ Knees = 0.28, CPitch = 10, FAb = 48, RAb = 48, FEl = 18, REl = 18, HPitch = -12 }),
	Boardslide = hold({ Knees = 0.32, CPitch = 14, CYaw = 12, FSh = 50, FAb = 62, RSh = 45, RAb = 58, FEl = 25, REl = 25, HPitch = -8 }),
	Lipslide = hold({ Knees = 0.3, CPitch = 8, CYaw = -22, HYaw = 65, FAb = 60, RAb = 40, RSh = -35, FEl = 10, HPitch = -6 }),
}
-- balance on the rail (Signed by the side it falls to, weight = |balance|): arms counter, chest leans back over
S.RailBalance = hold({ FAb = 40, RAb = -30, CRoll = 14, HPitch = 6 }, { FAb = true, RAb = true, CRoll = true })

return S
