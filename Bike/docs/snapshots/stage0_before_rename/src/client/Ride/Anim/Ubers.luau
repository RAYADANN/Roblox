--!strict
-- Anim.Ubers (coder-tricks v5; v7 moved out of Library): the 6 Uber clips on normalised time 0..1 (Driver plays them
-- at the Uber progress). Each: anticipation (crouch + grab), the move with overshoot, the board back under the feet
-- by ~UberSafeAt, settle. Channels: Anim/Library header.

local Player = require(script.Parent.Player)
type Pose = Player.Pose
type Clip = Player.Clip
type Key = Player.Key

local L = {}

local function merge(a: Pose, b: Pose): Pose
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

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

return L.Ubers
