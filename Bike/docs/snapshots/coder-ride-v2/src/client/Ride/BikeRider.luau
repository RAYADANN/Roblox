--!strict
-- BikeRider (coder-ride v1, GDD §4.5): procedural pose of the R15 rider on a bicycle. Writes Motor6D.Transform only
-- (C0/C1 untouched → the ragdoll and default animations get clean joints back), like Ride/Rider for the snowboard.
--   * pelvis on the Seat, or standing over the frame (speed / downhill / air: pose.Stand 0..1), springs;
--   * feet on the pedals (two-bone leg IK onto Shared.BikeRig.Point FootL/FootR — they turn with the crank);
--   * hands on the grips (two-bone arm IK onto HandL/HandR — they turn with the bars);
--   * the whole rider is rolled with the bike (HRP), plus a little extra body lean into the turn (pose.Lean °);
--   * pose.Crouch 0..1: knees bend, chest down (ollie charge); Compress(k) = knee bounce on landings / bumps.
-- Rider space = HRP space: −Z = front, Y up; the bike frame sits RootHeight below the HRP (Ride/Bike weld).
-- Same API shape as Rider (Apply / Compress / Reset) so Ride/Feedback can drive either.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local BikeRig = require(Shared:WaitForChild("BikeRig"))
local Rider = require(script.Parent.Rider)
local RiderTricks = require(script.Parent.RiderTricks)

export type Pose = {
	Stand: number, -- 0 seated … 1 standing over the frame
	Crouch: number, -- 0..1 extra knee bend / chest down
	Lean: number, -- ° extra body lean into the turn (+ = right)
	Steer: number, -- −1..1 (shoulders / head turn a little into the turn)
}

type Spring = { x: number, v: number }

local BikeRider = {}
BikeRider.__index = BikeRider

export type BikeRider = typeof(setmetatable(
	{} :: {
		R: any, -- Ride/Rider (joints, legs, Reset)
		Rig: BikeRig.Rig?,
		RootHeight: number,
		S: { [string]: Spring },
		Comp: Spring,
		Valid: boolean,
	},
	BikeRider
))

local rad = math.rad

local function spring(x: number): Spring
	return { x = x, v = 0 }
end

local function stepSpring(s: Spring, target: number, k: number, d: number, dt: number)
	s.v += ((target - s.x) * k - s.v * d) * dt
	s.x += s.v * dt
end

function BikeRider.new(char: Model, rig: BikeRig.Rig?, rootHeight: number): BikeRider
	local r = Rider.new(char)
	local self = setmetatable({
		R = r,
		Rig = rig,
		RootHeight = rootHeight,
		S = { Stand = spring(0), Crouch = spring(0), Lean = spring(0), Steer = spring(0) },
		Comp = spring(0),
		Valid = r.Valid and rig ~= nil,
	}, BikeRider)
	if r.Valid and not rig then
		warn("[Ride.BikeRider] no bike rig — rider pose off")
	end
	return self
end

function BikeRider.Compress(self: BikeRider, amount: number)
	self.Comp.v += amount * Config.CompressKick
end

-- bike-frame point → rider (HRP) space
local function toRider(self: BikeRider, p: Vector3): Vector3
	return p - Vector3.new(0, self.RootHeight, 0)
end

function BikeRider.Apply(self: BikeRider, pose: Pose, dt: number)
	local rig = self.Rig
	local r = self.R
	if not self.Valid or not rig or not r.Root.Parent then
		return
	end
	local s = self.S
	local k, d = Config.PoseStiffness, Config.PoseDamping
	stepSpring(s.Stand, pose.Stand, k * 0.5, d * 0.8, dt)
	stepSpring(s.Crouch, pose.Crouch, k, d, dt)
	stepSpring(s.Lean, pose.Lean, k, d, dt)
	stepSpring(s.Steer, pose.Steer, k * 0.6, d * 0.8, dt)
	stepSpring(self.Comp, 0, Config.CompressStiffness, Config.CompressDamping, dt)
	local stand = math.clamp(s.Stand.x, 0, 1)
	local crouch = math.clamp(s.Crouch.x + self.Comp.x, -0.4, 1.3)

	-- pelvis: on the seat ↔ standing over the frame; crouch lowers it
	local seat = BikeRig.Point(rig, "Seat") or Vector3.new(0, 2.5, 1)
	local seated = seat + Vector3.new(0, Config.BikeSeatLift, Config.BikeSeatBack)
	local standing = seat + Vector3.new(0, Config.BikeStandLift, -Config.BikeStandFwd)
	local pelvis = toRider(self, seated:Lerp(standing, stand)) - Vector3.new(0, Config.BikeCrouchDrop * crouch, 0)
	local restLT = r.RootRestLT :: CFrame
	local pelvisPitch = rad(Config.BikePelvisSeatDeg + (Config.BikePelvisStandDeg - Config.BikePelvisSeatDeg) * stand)
		+ rad(Config.BikeCrouchPitchDeg) * math.max(crouch, 0)
	local lean = rad(s.Lean.x)
	local rootT = CFrame.new(pelvis - restLT.Position) * CFrame.Angles(-pelvisPitch, 0, -lean)
	r.Root.Transform = rootT
	local lt = r.Root.C0 * rootT * r.Root.C1:Inverse()

	-- legs: ankles over the pedals (they turn with the crank, the pedal stays level)
	for i, leg in r.Legs do
		local foot = BikeRig.Point(rig, if i == 1 then "FootL" else "FootR")
		if foot then
			local target = toRider(self, foot) + Vector3.new(0, Config.BikeAnkleAbove, Config.BikeAnkleBack)
			Rider.SolveLeg(leg, lt, target)
		end
	end

	-- chest: forward to reach the bars, a bit into the turn
	local chestPitch = rad(Config.BikeChestSeatDeg + (Config.BikeChestStandDeg - Config.BikeChestSeatDeg) * stand)
		+ rad(Config.BikeCrouchChestDeg) * math.max(crouch, 0)
	local steer = math.clamp(s.Steer.x, -1, 1)
	local waistT = CFrame.Angles(-chestPitch, -steer * rad(Config.BikeSteerTwistDeg), -lean * 0.5)
	r.Waist.Transform = waistT
	-- head: eyes on the trail (cancel most of the tilt)
	r.Neck.Transform = CFrame.Angles((pelvisPitch + chestPitch) * Config.BikeHeadLevel, -steer * rad(Config.BikeSteerTwistDeg),
		lean * 0.6)

	-- arms: hands on the grips (IK from a neutral start)
	r.LShoulder.Transform = CFrame.identity
	r.RShoulder.Transform = CFrame.identity
	r.LElbow.Transform = CFrame.identity
	r.RElbow.Transform = CFrame.identity
	local off = Vector3.new(0, Config.BikeWristAbove, Config.BikeWristBack)
	local hl, hr = BikeRig.Point(rig, "HandL"), BikeRig.Point(rig, "HandR")
	local out = table.clone(RiderTricks.Empty)
	out.Hands = {}
	if hl then
		out.Hands.Left = { Pos = toRider(self, hl) + off, W = 1 }
	end
	if hr then
		out.Hands.Right = { Pos = toRider(self, hr) + off, W = 1 }
	end
	local ut = lt * r.Waist.C0 * waistT * r.Waist.C1:Inverse()
	RiderTricks.Arms(r, ut, out)
end

function BikeRider.Reset(self: BikeRider)
	self.R:Reset()
	if self.Rig then
		BikeRig.Reset(self.Rig)
	end
end

return BikeRider
