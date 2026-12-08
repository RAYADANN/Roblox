--!strict
-- Anim.BikeUbers (coder-ride v2, GDD §4.4): the 6 bicycle Uber clips on normalised time 0..1 (Anim/Driver plays them
-- at the Uber progress, remapped so 0.8 = TrickConfig.UberSafeAt). Each: anticipation (knees load, bike pulled up),
-- the move with overshoot, hands and feet back on the bike by 0.8, settle. Channels: Anim/BikeLib header. The whole
-- turns (Double Tailwhip = BWhip 720, Bike Flip = BFlip 360) are procedural (Anim/BikeTurns), the clips only pose
-- the body around them.

local Player = require(script.Parent.Player)
type Pose = Player.Pose
type Clip = Player.Clip
type Key = Player.Key

local U = {} :: { [string]: Clip }

local function merge(a: Pose, b: Pose): Pose
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

local LOAD: Pose = { Knees = 0.5, BY = 0.55, CPitch = 20, HPitch = -6 } -- anticipation: crouch, the bike pulled up
local CATCH: Pose = { Knees = 0.38, BY = 0.3, CPitch = 10 } -- back on the bike before the landing

local function uber(move: Pose, mid: Pose?, at: number?): Clip
	local t = at or 0.3
	return {
		Len = 1,
		Keys = {
			{ T = 0, P = {} },
			{ T = 0.12, P = LOAD, Ease = "Out" },
			{ T = t, P = move, Ease = "OutBack" },
			{ T = 0.62, P = if mid then merge(move, mid) else move, Ease = "Smooth" },
			{ T = 0.8, P = CATCH, Ease = "Smooth" },
			{ T = 1, P = {}, Ease = "Smooth" },
		},
	}
end

-- Nothing: hands AND feet off, the rider floats over the bike, arms up wide, legs spread back
U.Nothing = uber(
	{ LOff = 1, ROff = 1, LFree = 1, RFree = 1, LAb = 130, RAb = 130, LSh = 20, RSh = 20, LEl = 8, REl = 8,
		LFx = -0.7, RFx = 0.7, LFy = 0.2, RFy = 0.2, LFz = 0.6, RFz = 0.6, BodyPitch = 22, PY = 0.9, BY = -0.35, CPitch = -20, HPitch = 28 },
	{ LAb = 160, RAb = 160, LFx = -0.9, RFx = 0.9, PY = 1.1 }
)

-- Superman Indian Air: superman flat behind the bars, the legs run a stride (scissor, swapped mid-air)
do
	local base: Pose = { LFree = 1, RFree = 1, BodyPitch = 82, PY = 0.8, PZ = 1.5, BY = -0.4, BZ = -0.2, HPitch = 55, CPitch = -8 }
	local a = merge(base, { LFx = -0.2, LFy = 0.9, LFz = -1.1, RFx = 0.2, RFy = 0.0, RFz = 0.7 })
	local b = merge(base, { LFx = -0.2, LFy = 0.0, LFz = 0.7, RFx = 0.2, RFy = 0.9, RFz = -1.1 })
	U["Superman Indian Air"] = {
		Len = 1,
		Keys = {
			{ T = 0, P = {} },
			{ T = 0.12, P = LOAD, Ease = "Out" },
			{ T = 0.3, P = a, Ease = "OutBack" },
			{ T = 0.47, P = b, Ease = "Smooth" },
			{ T = 0.64, P = a, Ease = "Smooth" },
			{ T = 0.8, P = CATCH, Ease = "Smooth" },
			{ T = 1, P = {}, Ease = "Smooth" },
		},
	}
end

-- Bike Flip: hands and feet let go, the rider tucks into a ball, the bike loops round him (BFlip), he catches it
U["Bike Flip"] = uber(
	{ LOff = 1, ROff = 1, LFree = 1, RFree = 1, LFy = 1.2, RFy = 1.2, LFz = -0.5, RFz = -0.5, LFx = -0.2, RFx = 0.2,
		LAb = 70, RAb = 70, LSh = 40, RSh = 40, LEl = 60, REl = 60, PY = 0.6, CPitch = 22, HPitch = 14 },
	{ LAb = 85, RAb = 85, HPitch = 30 },
	0.2
)

-- Double Tailwhip: feet up and apart, body over the bars looking down at the frame whipping twice (BWhip 720)
U["Double Tailwhip"] = uber(
	{ LFree = 1, RFree = 1, LFx = -0.6, RFx = 0.6, LFy = 1.0, RFy = 1.0, LFz = 0.2, RFz = 0.2, PY = 0.8, CPitch = 22, HPitch = -30, BY = -0.2 },
	{ LFx = -0.75, RFx = 0.75, HPitch = -38 },
	0.2
)

-- Cliffhanger: hands off, the feet hooked under the bars, leaning back, arms wide like wings
U.Cliffhanger = uber(
	{ LBar = 1, RBar = 1, LOff = 1, ROff = 1, LAb = 120, RAb = 120, LSh = -20, RSh = -20, LEl = 10, REl = 10,
		BodyPitch = -25, PY = 0.9, PZ = 0.6, BY = 0.3, BPitch = 10, CPitch = -20, HPitch = 20 },
	{ LAb = 150, RAb = 150, BodyPitch = -32 }
)

-- Lazy Boy: lying back along the bike, feet up on the bars, hands behind the head
U["Lazy Boy"] = uber(
	{ LBar = 1, RBar = 1, LOff = 1, ROff = 1, LAb = 150, RAb = 150, LSh = 20, RSh = 20, LEl = 125, REl = 125,
		BodyPitch = -72, PY = 0.9, PZ = 0.9, BY = 0.4, CPitch = -10, HPitch = 40 },
	{ BodyPitch = -80, HPitch = 46 }
)

return U
