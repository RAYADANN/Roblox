--!strict
-- Anim.Ubers (coder-tricks v5; v7 moved out of Library; v2 SKI coder-ride 15.11, GDD §4.4, Daniil «Uber — совсем
-- безумные»): the 6 ski Uber clips on normalised time 0..1 (Driver plays them at the Uber progress). Each: anticipation
-- (deep crouch, arms loaded) → the move snaps in with overshoot (OutBack) → a held, still-moving peak → by 0.8
-- (Driver CLIP_SAFE ↔ TrickConfig.UberSafeAt) the skis are back on the boots and the poles in the hands → settle.
-- Channels: Anim/Library + Ride/SkiPose headers (Tilt* = the whole rider, L/RSkiFree = a ski off the boot,
-- L/RPoleFree = a pole out of the hand). Rider space: −Z = forward, +Y = up, the boots at SOLE (≈ −3 studs).

local Player = require(script.Parent.Player)
type Pose = Player.Pose
type Clip = Player.Clip
type Key = Player.Key

local SOLE = -3.0 -- studs: the boot point under the hips on the R15 rig (Rider.SoleY ≈ −HipHeight − 1)
local HALF = 0.46 -- RideConfig.SkiStanceHalf

local function merge(a: Pose, b: Pose): Pose
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

local function uber(keys: { Key }): Clip
	return { Len = 1, Keys = keys }
end

-- anticipation shared by all: deep crouch, chest down, arms thrown back (the load before the explosion)
local LOAD: Pose = { Knees = 0.7, BY = 0.9, CPitch = 34, FSh = -55, RSh = -55, FAb = 30, RAb = 30, FEl = 10, REl = 10, HPitch = 10 }
-- landing-ready: skis on, knees soft, arms forward
local BACK: Pose = { Knees = 0.45, BY = 0.7, CPitch = 18, FAb = 45, RAb = 45, FSh = 25, RSh = 25 }

local U = {} :: { [string]: Clip }

-- Superman: kicks both skis off, catches them overhead and flies flat like Superman, skis out in front crossed
local SUPER: Pose = {
	TiltPitch = 82, FeetFree = 1, FFy = 0.05, RFy = 0.05, FFz = 0.15, RFz = 0.15, Knees = -0.2,
	LSkiFree = 1, LSkiFX = -0.45, LSkiFY = 3.4, LSkiFZ = -0.3, LSkiFPitch = 90, LSkiFYaw = 10,
	RSkiFree = 1, RSkiFX = 0.45, RSkiFY = 3.4, RSkiFZ = -0.3, RSkiFPitch = 90, RSkiFYaw = -10,
	FGrip = 1, FGx = 0, FGz = 0, RGrip = 1, RGx = 0, RGz = 0, FAb = 165, RAb = 165, CPitch = -12, HPitch = 40,
	LPoleTilt = 150, RPoleTilt = 150, TiltRoll = 24,
}
U.Superman = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = LOAD, Ease = "Out" },
	{ T = 0.22, P = merge(SUPER, { TiltPitch = 40, LSkiFY = 0.5, RSkiFY = 0.5, LSkiFZ = -1.4, RSkiFZ = -1.4, LSkiFPitch = 55,
		RSkiFPitch = 55, FGrip = 0, RGrip = 0, FAb = 150, RAb = 150 }), Ease = "Out" },
	{ T = 0.34, P = SUPER, Ease = "OutBack" },
	{ T = 0.62, P = merge(SUPER, { TiltPitch = 88, FFz = -0.4, RFz = 0.45, LSkiFYaw = 22, RSkiFYaw = -22 }) },
	{ T = 0.8, P = BACK, Ease = "Smooth" },
	{ T = 1, P = {}, Ease = "Smooth" },
})

-- Helicopter Poles: throws both poles up, they spin as a rotor over the head (one hand under the hub), legs in a
-- wide Daffy, the whole rider turns a flat 360 under the rotor; catches the poles back
local function heli(th: number, extra: Pose?): Pose
	local p: Pose = {
		LPoleFree = 1, LPoleFX = -0.2, LPoleFY = 3.7, LPoleFZ = 0, LPoleFRoll = 90, LPoleFYaw = th,
		RPoleFree = 1, RPoleFX = -0.2, RPoleFY = 3.7, RPoleFZ = 0, RPoleFRoll = 90, RPoleFYaw = th + 180,
		FAb = 172, FSh = 0, FEl = 5, RAb = 95, RSh = -20, REl = 0, SplitZ = 0.8, LSkiPitch = 20, RSkiPitch = -18,
		Knees = -0.1, BY = 0.8, CPitch = -8, HPitch = 34,
	}
	return if extra then merge(p, extra) else p
end
do
	local keys: { Key } = {
		{ T = 0, P = {} },
		{ T = 0.12, P = merge(LOAD, { FSh = 40, RSh = 40, FAb = 60, RAb = 60, LPoleTilt = -40, RPoleTilt = -40 }), Ease = "Out" },
		{ T = 0.22, P = heli(0, { LPoleFY = 2.6, RPoleFY = 2.6 }), Ease = "Out" },
	}
	for i = 1, 8 do
		table.insert(keys, { T = 0.22 + 0.055 * i, P = heli(180 * i, { TiltYaw = 45 * i }), Ease = "Linear" })
	end
	table.insert(keys, { T = 0.8, P = merge(BACK, { TiltYaw = 360 }), Ease = "Smooth" })
	table.insert(keys, { T = 1, P = { TiltYaw = 360 }, Ease = "Smooth" })
	U["Helicopter Poles"] = uber(keys)
end

-- Pole Handstand: rolls forward over the tips into a handstand on the crossed poles, skis to the sky in a V
local STAND: Pose = {
	TiltPitch = 180, Knees = -0.3, Split = 0.35, LSkiYaw = 22, RSkiYaw = -22, LSkiRoll = 15, RSkiRoll = -15,
	FAb = 176, RAb = 176, FSh = 0, RSh = 0, FEl = 0, REl = 0, CPitch = -14, HPitch = 50,
	LPoleTilt = 150, RPoleTilt = 150, LPoleOut = -28, RPoleOut = -28,
}
U["Pole Handstand"] = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = merge(LOAD, { FSh = 70, RSh = 70 }), Ease = "Out" },
	{ T = 0.24, P = merge(STAND, { TiltPitch = 100, Knees = 0.4, Split = 0.1 }), Ease = "In" },
	{ T = 0.36, P = STAND, Ease = "OutBack" },
	{ T = 0.66, P = merge(STAND, { TiltPitch = 188, Split = 0.6, LSkiYaw = 34, RSkiYaw = -34 }) },
	{ T = 0.8, P = merge(BACK, { TiltPitch = 330 }), Ease = "Smooth" },
	{ T = 1, P = { TiltPitch = 360 }, Ease = "Out" },
})

-- Kip Flip: kicks the skis off (they hang under him, flipping on their own), a full backflip without them in a
-- tuck, the boots find the skis again
local function hang(roll: number, y: number, extra: Pose?): Pose
	local p: Pose = {
		LSkiFree = 1, LSkiFX = -HALF - 0.15, LSkiFY = SOLE - y, LSkiFZ = -0.4, LSkiFRoll = roll, LSkiFPitch = 12, LSkiFYaw = 65,
		RSkiFree = 1, RSkiFX = HALF + 0.15, RSkiFY = SOLE - y, RSkiFZ = -0.4, RSkiFRoll = -roll, RSkiFPitch = 12, RSkiFYaw = -65,
		FeetFree = 1,
	}
	return if extra then merge(p, extra) else p
end
U["Kip Flip"] = uber({
	{ T = 0, P = {} },
	{ T = 0.1, P = LOAD, Ease = "Out" },
	{ T = 0.2, P = hang(60, 0.4, { FFy = 0.6, RFy = 0.6, BodyPitch = -70, FSh = 160, RSh = 160, FAb = 30, RAb = 30 }), Ease = "Out" },
	{ T = 0.45, P = hang(200, 0.9, { FFy = 1.5, RFy = 1.5, FFz = -0.6, RFz = -0.6, BodyPitch = -200, FSh = 85, RSh = 85,
		FEl = 100, REl = 100, CPitch = 30 }), Ease = "Linear" },
	{ T = 0.66, P = hang(330, 0.5, { FFy = 0.4, RFy = 0.4, BodyPitch = -320, FSh = 120, RSh = 120, FAb = 70, RAb = 70 }), Ease = "Linear" },
	{ T = 0.8, P = merge(BACK, { BodyPitch = -360 }), Ease = "Out" },
	{ T = 1, P = { BodyPitch = -360 }, Ease = "Smooth" },
})

-- Iron Cross Sky: a giant Iron Cross laid back on the air, tails flung wide, the poles up in a V like antlers
local ICS: Pose = {
	TiltPitch = -24, Knees = 0.45, BY = 1.2, LSkiYaw = -55, RSkiYaw = 55, LSkiPitch = -34, RSkiPitch = -34, LSkiRoll = 26,
	RSkiRoll = -26, Split = 0.3, LSkiZ = 0.4, RSkiZ = 0.4, CPitch = -20, FAb = 150, RAb = 150, FSh = -10, RSh = -10,
	FEl = 0, REl = 0, HPitch = 36, LPoleTilt = 150, RPoleTilt = 150, LPoleOut = 40, RPoleOut = 40,
}
U["Iron Cross Sky"] = uber({
	{ T = 0, P = {} },
	{ T = 0.12, P = LOAD, Ease = "Out" },
	{ T = 0.32, P = ICS, Ease = "OutBack" },
	{ T = 0.62, P = merge(ICS, { TiltPitch = -32, LSkiYaw = -62, RSkiYaw = 62, LPoleOut = 55, RPoleOut = 55 }) },
	{ T = 0.8, P = BACK, Ease = "Smooth" },
	{ T = 1, P = {}, Ease = "Smooth" },
})

-- Ski Juggle: both skis snap off and orbit the body twice like moons (crossing), the rider stands in the air,
-- arms conducting; the skis come back under the boots
local function orbit(th: number, r: number, y: number, extra: Pose?): Pose
	local a = math.rad(th)
	local p: Pose = {
		LSkiFree = 1, LSkiFX = r * math.sin(a), LSkiFY = y + 0.6 * math.sin(a * 2), LSkiFZ = r * math.cos(a), LSkiFYaw = th + 90,
		LSkiFRoll = 25,
		RSkiFree = 1, RSkiFX = -r * math.sin(a), RSkiFY = y - 0.6 * math.sin(a * 2), RSkiFZ = -r * math.cos(a),
		RSkiFYaw = th + 90, RSkiFRoll = -25,
		FeetFree = 1, FFy = 0.25, RFy = 0.25, FFx = 0.1, RFx = 0.1,
		FAb = 110 + 30 * math.sin(a), RAb = 110 - 30 * math.sin(a), FSh = 20, RSh = 20, FEl = 25, REl = 25,
		CYaw = 18 * math.sin(a), CPitch = -4, HYaw = 30 * math.sin(a), HPitch = 14,
	}
	return if extra then merge(p, extra) else p
end
do
	local keys: { Key } = {
		{ T = 0, P = {} },
		{ T = 0.12, P = LOAD, Ease = "Out" },
		{ T = 0.2, P = orbit(0, 1.0, SOLE + 1.2), Ease = "Out" },
	}
	for i = 1, 10 do
		table.insert(keys, { T = 0.2 + 0.048 * i, P = orbit(72 * i, 2.6, -0.6), Ease = "Linear" })
	end
	table.insert(keys, { T = 0.8, P = BACK, Ease = "Out" })
	table.insert(keys, { T = 1, P = {}, Ease = "Smooth" })
	U["Ski Juggle"] = uber(keys)
end

return U
