--!strict
-- BikeRider (coder-ride v1, GDD §4.5; v2 = trick channels): procedural pose of the R15 rider on a bicycle. Writes
-- Motor6D.Transform only (C0/C1 untouched → the ragdoll and default animations get clean joints back), like
-- Ride/Rider for the snowboard.
--   * pelvis on the Seat, or standing over the frame (speed / downhill / air: pose.Stand 0..1), springs;
--   * feet on the pedals (two-bone leg IK onto Shared.BikeRig.Point FootL/FootR — they turn with the crank);
--   * hands on the grips (two-bone arm IK onto HandL/HandR — they turn with the bars);
--   * the whole rider is rolled with the bike (HRP), plus a little extra body lean into the turn (pose.Lean °);
--   * pose.Crouch 0..1: knees bend, chest down (ollie charge); Compress(k) = knee bounce on landings / bumps.
--   * v2: pose.Anim = channel pose of Ride/Anim (BikeLib header): the bike moves under the rider through the HRP
--     BikeWeld (offset, tilt, whip round the steer axis, loop round the rider, wheelie about the back wheel), the
--     hands leave the grips (free arm angles) or go to the seat, the feet leave the pedals (free targets) or go to
--     the bars, the body / chest / head turn. The bars and the fork stay in the hands during a whip (init.luau turns
--     the fork motor back by the whip angle — BikeRider.SteerExtra).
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
	Anim: { [string]: number }?, -- v2: channel pose (Ride/Anim/BikeLib header); nil = plain riding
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
local NONE: { [string]: number } = {}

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

-- v2: extra fork angle (rad, steer sign) for the trick channels — the bars spin (BarSpin), are turned (BSteer), and
-- are held still in the hands while the frame whips round them (BWhip). init.luau adds it to the steer of Drive.
function BikeRider.SteerExtra(anim: { [string]: number }?): number
	if not anim then
		return 0
	end
	return rad((anim.BarSpin or 0) + (anim.BSteer or 0) - (anim.BWhip or 0))
end

-- bike-frame point → rider (HRP) space
local function toRider(self: BikeRider, p: Vector3): Vector3
	return p - Vector3.new(0, self.RootHeight, 0)
end

local function about(pivot: Vector3, rot: CFrame): CFrame
	return CFrame.new(pivot) * rot * CFrame.new(-pivot)
end

-- v2: the bike's offset in rider space from the channels (applied to the BikeWeld). Order (first applied last):
-- whip round the steer axis → loop round the rider → wheelie about the back wheel → tilt about the centre → move.
local function bikeOffset(self: BikeRider, rig: BikeRig.Rig, A: { [string]: number }): CFrame
	local P = rig.P
	local off = CFrame.new(A.BX or 0, A.BY or 0, A.BZ or 0)
	local pitch, roll, yaw = A.BPitch or 0, A.BRoll or 0, A.BYaw or 0
	if pitch ~= 0 or roll ~= 0 or yaw ~= 0 then
		local centre = toRider(self, Vector3.new(0, rig.WheelR + 0.6, 0))
		off *= about(centre, CFrame.Angles(0, -rad(yaw), 0) * CFrame.Angles(rad(pitch), 0, -rad(roll)))
	end
	local manual = A.BManual or 0
	if manual ~= 0 then
		local back = toRider(self, P.TrailPoint or Vector3.new(0, 0, rig.WheelBase / 2))
		off *= about(back, CFrame.Angles(rad(manual), 0, 0))
	end
	local flip = A.BFlip or 0
	if flip ~= 0 or (A.BFlipR or 0) ~= 0 then
		local pivot = Vector3.new(0, Config.BikeFlipPivotY, 0)
		off *= CFrame.new(pivot) * CFrame.Angles(rad(flip), 0, 0) * CFrame.new(0, -(A.BFlipR or 0), 0) * CFrame.new(-pivot)
	end
	local whip = A.BWhip or 0
	if whip ~= 0 and P.SteerBottom then
		off *= about(toRider(self, P.SteerBottom), CFrame.fromAxisAngle(rig.SteerAxis, -rad(whip)))
	end
	return off
end

function BikeRider.Apply(self: BikeRider, pose: Pose, dt: number)
	local rig = self.Rig
	local r = self.R
	if not self.Valid or not rig or not r.Root.Parent then
		return
	end
	local A = pose.Anim or NONE
	local s = self.S
	local k, d = Config.PoseStiffness, Config.PoseDamping
	stepSpring(s.Stand, pose.Stand, k * 0.5, d * 0.8, dt)
	stepSpring(s.Crouch, pose.Crouch, k, d, dt)
	stepSpring(s.Lean, pose.Lean, k, d, dt)
	stepSpring(s.Steer, pose.Steer, k * 0.6, d * 0.8, dt)
	stepSpring(self.Comp, 0, Config.CompressStiffness, Config.CompressDamping, dt)
	local stand = math.clamp(s.Stand.x, 0, 1)
	local crouch = math.clamp(s.Crouch.x + self.Comp.x + (A.Knees or 0), -0.4, 1.3)

	-- the bike under the rider (v2): moved through the HRP weld (restored by Reset)
	local off = bikeOffset(self, rig, A)
	RiderTricks.Bike(r, off)
	local offRot = off.Rotation

	-- pelvis: on the seat ↔ standing over the frame; crouch lowers it; the trick moves / turns the whole body
	local seat = BikeRig.Point(rig, "Seat") or Vector3.new(0, 2.5, 1)
	local seated = seat + Vector3.new(0, Config.BikeSeatLift, Config.BikeSeatBack)
	local standing = seat + Vector3.new(0, Config.BikeStandLift, -Config.BikeStandFwd)
	local pelvis = toRider(self, seated:Lerp(standing, stand)) - Vector3.new(0, Config.BikeCrouchDrop * crouch, 0)
		+ Vector3.new(A.PX or 0, A.PY or 0, A.PZ or 0)
	local restLT = r.RootRestLT :: CFrame
	local pelvisPitch = rad(Config.BikePelvisSeatDeg + (Config.BikePelvisStandDeg - Config.BikePelvisSeatDeg) * stand)
		+ rad(Config.BikeCrouchPitchDeg) * math.max(crouch, 0)
	local bodyPitch = rad(A.BodyPitch or 0)
	local lean = rad(s.Lean.x)
	local rootT = CFrame.new(pelvis - restLT.Position) * CFrame.Angles(0, -rad(A.BodyYaw or 0), 0)
		* CFrame.Angles(-pelvisPitch - bodyPitch, 0, -lean - rad(A.BodyRoll or 0))
	r.Root.Transform = rootT
	local lt = r.Root.C0 * rootT * r.Root.C1:Inverse()

	-- legs: ankles over the pedals (they turn with the crank) → or on the bars → or free (pelvis frame targets)
	for i, leg in r.Legs do
		local pre = if i == 1 then "L" else "R"
		local foot = BikeRig.Point(rig, if i == 1 then "FootL" else "FootR")
		local target = if foot then off * (toRider(self, foot) + offRot:VectorToObjectSpace(Vector3.zero)
			+ Vector3.new(0, Config.BikeAnkleAbove, Config.BikeAnkleBack)) else leg.Target
		local barW = math.clamp(A[pre .. "Bar"] or 0, 0, 1)
		if barW > 0.001 then
			local hand = BikeRig.Point(rig, if i == 1 then "HandL" else "HandR")
			if hand then
				target = target:Lerp(off * (toRider(self, hand) + Config.BikeFootOnBar), barW)
			end
		end
		local freeW = math.clamp(A[pre .. "Free"] or 0, 0, 1)
		if freeW > 0.001 then
			local len = (leg.Upper + leg.Lower) * 0.97
			local hip = leg.Hip.C0.Position
			local free = lt * (hip + Vector3.new(A[pre .. "Fx"] or 0, -len + (A[pre .. "Fy"] or 0), A[pre .. "Fz"] or 0))
			target = target:Lerp(free, freeW)
		end
		Rider.SolveLeg(leg, lt, target)
	end

	-- chest: forward to reach the bars, a bit into the turn, + the trick
	local chestPitch = rad(Config.BikeChestSeatDeg + (Config.BikeChestStandDeg - Config.BikeChestSeatDeg) * stand)
		+ rad(Config.BikeCrouchChestDeg) * math.max(crouch, 0) + rad(A.CPitch or 0)
	local steer = math.clamp(s.Steer.x, -1, 1)
	local chestYaw = -steer * rad(Config.BikeSteerTwistDeg) - rad(A.CYaw or 0)
	local waistT = CFrame.Angles(-chestPitch, chestYaw, -lean * 0.5 - rad(A.CRoll or 0))
	r.Waist.Transform = waistT
	-- head: eyes on the trail (cancel most of the tilt) + the trick look
	r.Neck.Transform = CFrame.Angles((pelvisPitch + chestPitch + bodyPitch) * Config.BikeHeadLevel + rad(A.HPitch or 0),
		-steer * rad(Config.BikeSteerTwistDeg) - rad(A.HYaw or 0), lean * 0.6)

	-- arms: the free pose (trick angles), then the hands to the grips / the seat by their weights (IK)
	r.LShoulder.Transform = CFrame.Angles(rad(A.LSh or 0), 0, -rad(A.LAb or 0))
	r.RShoulder.Transform = CFrame.Angles(rad(A.RSh or 0), 0, rad(A.RAb or 0))
	r.LElbow.Transform = CFrame.Angles(rad(A.LEl or 0), 0, 0)
	r.RElbow.Transform = CFrame.Angles(rad(A.REl or 0), 0, 0)
	local wrist = offRot * Vector3.new(0, Config.BikeWristAbove, Config.BikeWristBack)
	local seatPt = off * (toRider(self, seat) + Config.BikeHandOnSeat)
	local out = table.clone(RiderTricks.Empty)
	out.Hands = {}
	for _, side in { "Left", "Right" } do
		local pre = string.sub(side, 1, 1)
		local grip = BikeRig.Point(rig, "Hand" .. pre)
		if grip then
			local onSeat = math.clamp(A[pre .. "Seat"] or 0, 0, 1)
			local w = math.max(1 - math.clamp(A[pre .. "Off"] or 0, 0, 1), onSeat)
			if w > 0.001 then
				local pos = (off * toRider(self, grip) + wrist):Lerp(seatPt, onSeat)
				out.Hands[side] = { Pos = pos, W = w }
			end
		end
	end
	local ut = lt * r.Waist.C0 * waistT * r.Waist.C1:Inverse()
	RiderTricks.Arms(r, ut, out)
end

function BikeRider.Reset(self: BikeRider)
	self.R:Reset() -- also puts the BikeWeld back (RiderTricks.Restore)
	if self.Rig then
		BikeRig.Reset(self.Rig)
	end
end

return BikeRider
