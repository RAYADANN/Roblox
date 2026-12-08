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

-- ── spins (Signed: × spin direction): one style per air ────────────────────────────────────────────────────
S.Spins = {
	-- tight: arms crossed over the chest, knees in — the classic fast spin
	Tight = hold({ CYaw = 26, HYaw = 40, Knees = 0.22, FSh = 72, RSh = 72, FAb = -28, RAb = -28, FEl = 115, REl = 115, CPitch = 10 }, YAW),
	-- open: arms straight out (a helicopter), chest up
	Open = hold({ CYaw = 32, HYaw = 46, Knees = 0.05, CPitch = -6, FAb = 60, RAb = 60, FEl = 3, REl = 3, HPitch = 8 }, YAW),
	-- lead arm: the front arm overhead throws the spin, the rear one wraps the belly
	Lead = hold({ CYaw = 38, HYaw = 52, Knees = 0.15, FAb = 150, FEl = 12, RSh = 70, RAb = -10, REl = 100, CPitch = 8, CRoll = 10 }, YAW),
}
S.SpinNames = { "Tight", "Open", "Lead" }

-- ── flips: grouping by kind ─────────────────────────────────────────────────────────────────────────────────
-- backflip: tuck — knees to the chest, arms hug the shins, head in
S.FoldBack = hold({ Knees = 0.42, BY = 1.15, CPitch = 34, FSh = 80, RSh = 74, FEl = 78, REl = 82, FAb = -8, RAb = -8, HPitch = -16 })
-- frontflip: pike — legs longer, chest down to the knees, arms reach for the toes
S.FoldFront = hold({ Knees = 0.12, BY = 0.7, CPitch = 62, FSh = 120, RSh = 115, FEl = 12, REl = 12, FAb = 6, RAb = 6, HPitch = -30 })
-- off-axis (cork / rodeo / misty): laid out and twisted, the front arm leads the corkscrew, the rear one hugs
S.FoldOff = hold({ Knees = 0.2, BY = 0.7, CPitch = 18, CYaw = 28, CRoll = 22, FAb = 145, FEl = 10, RSh = 85, RAb = -12, REl = 105, HYaw = 42, HPitch = -8 }, YAW)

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
