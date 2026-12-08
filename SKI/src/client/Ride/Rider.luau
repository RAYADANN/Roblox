--!strict
-- Rider (SKI v1, coder-ride 15.11; GDD §3.1, §3.2, §6): procedural SKIER pose for an R15 character. Writes
-- Motor6D.Transform only (C0/C1 untouched → the ragdoll and default animations get clean joints back) and, through
-- Ride/SkiPose, the ski / pole welds of Ride/Skis. The rig faces down the line (ski noses = HRP −Z), feet hip-wide,
-- each leg solved by a two-bone IK onto the boot of its own ski, the poles in the hands. Everything goes through
-- springs — no snaps. Used for the own rider, the ghost and other riders (they pass only the first five fields).
--   pose.Lean    −1..1 weight toward the leading end (+) / the trailing end → hips slide, pelvis/chest tip
--   pose.Steer   −1..1 (+ = right) → pelvis and chest face the outside of the arc (counter-rotation, down the hill)
--   pose.Crouch  0..1 knee bend target (ride / tuck / air)
--   pose.Tuck    0..1 → TUCK: chest down flat, hands in front of the face, poles under the arms
--   pose.Yellow  0..1 → arms flail for balance
--   pose.Edge    ° body inclination φ (+ = right): the chest counter-tilts toward level (shoulders level)
--   pose.Ang     ° φ − θ (body minus skis' edge): the pelvis tilts by it × AngBodyShare — knees and hips in the arc
--   pose.SkiRoll ° the skis' edge θ (the HRP is rolled by it): SkiPose keeps both skis on the snow
--   pose.Air     0..1 off the snow (no snow contact for the skis/poles)
--   pose.Fail    0..1 the pose breaks just before a fall: arms thrown up, torso jerks
--   pose.Switch  0..1 riding backwards: chest and head turn to look over the right shoulder down the hill
--   pose.Brake   0..1 hockey stop: deep, chest/head turned toward the travel (BrakeYaw), arms forward
--   pose.BrakeYaw rad, angle from the ski noses to the travel (+ = travel to the left of the noses)
--   pose.Anim    channel pose (Ride/Anim/Library header + SkiPose header): tricks, pushes, landings
-- Rider:Compress(k) adds a knee bounce (bumps, landings); negative = legs snap straight (ollie pop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local RiderTricks = require(script.Parent.RiderTricks)
local SkiPose = require(script.Parent.SkiPose)

export type Pose = {
	Lean: number,
	Steer: number,
	Crouch: number,
	Tuck: number,
	Yellow: number,
	Edge: number?,
	Ang: number?,
	SkiRoll: number?,
	Air: number?,
	Fail: number?,
	Switch: number?,
	Brake: number?,
	BrakeYaw: number?,
	NoseX: number?, -- board game field, ignored (kept so old callers still type-check)
	Anim: { [string]: number }?,
}

type Spring = { x: number, v: number }
type Leg = {
	Hip: Motor6D,
	Knee: Motor6D,
	Ankle: Motor6D,
	Upper: number,
	Lower: number,
	Target: Vector3, -- rest ankle joint in HRP space (above the boot)
	FootRest: CFrame, -- foot rotation in HRP space at rest
}

local Rider = {}
Rider.__index = Rider

export type Rider = typeof(setmetatable(
	{} :: {
		Character: Model,
		Valid: boolean,
		Root: Motor6D,
		Waist: Motor6D,
		Neck: Motor6D,
		LShoulder: Motor6D,
		RShoulder: Motor6D,
		LElbow: Motor6D,
		RElbow: Motor6D,
		Legs: { Leg },
		RootRestLT: CFrame,
		SoleY: number, -- HRP space height of the boot soles (= −RootHeight)
		AnkleUp: number, -- ankle joint above the sole
		GripPos: { [string]: Vector3 }, -- grip point in hand space
		S: { [string]: Spring },
		Comp: Spring,
		T: number,
		Seed: number,
	},
	Rider
))

local rad = math.rad

-- R15 joints are Motor6D (classic) or AnimationConstraint (Avatar Joint Upgrade). The latter is wrapped so the
-- pose code keeps one shape: C0/C1 = Attachment0/1.CFrame (read), Transform = the constraint's Transform.
local function wrapConstraint(c: AnimationConstraint): Motor6D?
	local a0, a1 = c.Attachment0, c.Attachment1
	if not (a0 and a1) then
		return nil
	end
	local proxy = setmetatable({}, {
		__index = function(_, k)
			if k == "C0" then
				return a0.CFrame
			elseif k == "C1" then
				return a1.CFrame
			end
			return (c :: any)[k]
		end,
		__newindex = function(_, k, v)
			(c :: any)[k] = v
		end,
	})
	return proxy :: any
end

local function motor(char: Model, part: string, name: string): Motor6D?
	local p = char:FindFirstChild(part)
	local m = p and p:FindFirstChild(name)
	if m and m:IsA("Motor6D") then
		return m
	elseif m and m:IsA("AnimationConstraint") then
		return wrapConstraint(m)
	end
	return nil
end

local function spring(x: number): Spring
	return { x = x, v = 0 }
end

local function stepSpring(s: Spring, target: number, k: number, d: number, dt: number)
	s.v += ((target - s.x) * k - s.v * d) * dt
	s.x += s.v * dt
end

-- Offset from the boot soles (deck) to the HumanoidRootPart for this character.
function Rider.RootHeight(char: Model): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local half = root and root.Size.Y / 2 or 1
	if hum and hum.RigType == Enum.HumanoidRigType.R6 then
		return half + 2 -- R6: HipHeight is 0, legs are 2 studs
	end
	return (hum and hum.HipHeight or 2) + half
end

function Rider.new(char: Model): Rider
	local self = setmetatable({}, Rider) :: any
	self.Character = char
	self.S = {
		Lean = spring(0), Steer = spring(0), Crouch = spring(Config.RideCrouch), Tuck = spring(0), Yellow = spring(0),
		Edge = spring(0), Fail = spring(0), Ang = spring(0), Switch = spring(0), Brake = spring(0), BrakeYaw = spring(0),
		Air = spring(0),
	}
	self.Comp = spring(0)
	self.T = 0
	self.Seed = Random.new():NextNumber(0, 100)
	self.GripPos = { Left = Vector3.new(0, -0.3, 0), Right = Vector3.new(0, -0.3, 0) }
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok = hum ~= nil and hum.RigType == Enum.HumanoidRigType.R15
	local names = {
		Root = { "LowerTorso", "Root" }, Waist = { "UpperTorso", "Waist" }, Neck = { "Head", "Neck" },
		LShoulder = { "LeftUpperArm", "LeftShoulder" }, RShoulder = { "RightUpperArm", "RightShoulder" },
		LElbow = { "LeftLowerArm", "LeftElbow" }, RElbow = { "RightLowerArm", "RightElbow" },
	}
	for key, pn in names do
		local m = ok and motor(char, pn[1], pn[2]) or nil
		if not m then
			ok = false
		end
		self[key] = m
	end
	self.Legs = {}
	for i, side in { "Left", "Right" } do
		local hip = motor(char, side .. "UpperLeg", side .. "Hip")
		local knee = motor(char, side .. "LowerLeg", side .. "Knee")
		local ankle = motor(char, side .. "Foot", side .. "Ankle")
		if not (hip and knee and ankle) then
			ok = false
			continue
		end
		local upper = (knee.C0.Position - hip.C1.Position).Magnitude
		local lower = (ankle.C0.Position - knee.C1.Position).Magnitude
		self.Legs[i] = {
			Hip = hip, Knee = knee, Ankle = ankle, Upper = upper, Lower = lower,
			Target = Vector3.zero, FootRest = CFrame.identity,
		}
		local hand = char:FindFirstChild(side .. "Hand")
		local g = hand and hand:FindFirstChild(side .. "GripAttachment")
		if g and g:IsA("Attachment") then
			self.GripPos[side] = g.Position
		end
	end
	self.Valid = ok
	if not ok then
		warn("[Ride.Rider] character is not a complete R15 rig — procedural pose off (set Avatar to R15)")
		return self
	end
	local rootHeight = Rider.RootHeight(char)
	self.SoleY = -rootHeight
	self.RootRestLT = self.Root.C0 * self.Root.C1:Inverse()
	local ankleY = 0
	for i, leg in self.Legs do
		-- rest chain (all Transforms identity): real ankle height and foot orientation in HRP space
		local ankleRest = self.RootRestLT * leg.Hip.C0 * leg.Hip.C1:Inverse() * leg.Knee.C0 * leg.Knee.C1:Inverse()
			* leg.Ankle.C0
		local footRest = ankleRest * leg.Ankle.C1:Inverse()
		leg.FootRest = footRest.Rotation
		local x = (i == 1 and -1 or 1) * Config.SkiStanceHalf -- hip-wide, each foot on its own ski
		leg.Target = Vector3.new(x, ankleRest.Position.Y, ankleRest.Position.Z)
		ankleY += ankleRest.Position.Y / 2
	end
	self.AnkleUp = math.max(ankleY + rootHeight, 0.1)
	return self
end

function Rider.Compress(self: Rider, amount: number)
	self.Comp.v += amount * Config.CompressKick
end

-- Two-bone leg solve (law of cosines) in the hip joint frame; the ankle sets the foot to footRot × rest (flat on its
-- ski). Hip = aim(swing, abduct) * thigh-bend, so the knees point along the skis. Works with any C0/C1 rotations.
local function solveLeg(leg: Leg, lt: CFrame, target: Vector3, footRot: CFrame)
	local hipFrame = lt * leg.Hip.C0
	local v = hipFrame.Rotation:Inverse() * (target - hipFrame.Position)
	local u, l = leg.Upper, leg.Lower
	local dist = math.clamp(v.Magnitude, math.abs(u - l) + 0.05, (u + l) * 0.999)
	local a1 = math.acos(math.clamp((u * u + dist * dist - l * l) / (2 * u * dist), -1, 1))
	local a2 = math.acos(math.clamp((l * l + dist * dist - u * u) / (2 * l * dist), -1, 1))
	local m = math.max(v.Magnitude, 1e-3)
	local abduct = math.asin(math.clamp(v.X / m, -1, 1))
	local swing = math.atan2(-v.Z, -v.Y)
	local hipRot = CFrame.Angles(swing, 0, 0) * CFrame.Angles(0, 0, abduct) * CFrame.Angles(a1, 0, 0)
	local kneeRot = CFrame.Angles(-(a1 + a2), 0, 0)
	leg.Hip.Transform = hipRot
	leg.Knee.Transform = kneeRot
	local chain = hipFrame * hipRot * leg.Hip.C1:Inverse() * leg.Knee.C0 * kneeRot * leg.Knee.C1:Inverse() * leg.Ankle.C0
	leg.Ankle.Transform = chain.Rotation:Inverse() * footRot * leg.FootRest * leg.Ankle.C1.Rotation
end

local function steps(self: Rider, pose: Pose, dt: number)
	local k, d = Config.PoseStiffness, Config.PoseDamping
	local s = self.S
	stepSpring(s.Lean, pose.Lean, k, d, dt)
	stepSpring(s.Steer, pose.Steer, k * 0.6, d * 0.8, dt)
	stepSpring(s.Crouch, pose.Crouch, k, d, dt)
	stepSpring(s.Tuck, pose.Tuck, k * 0.7, d, dt)
	stepSpring(s.Yellow, pose.Yellow, k * 0.5, d, dt)
	stepSpring(s.Edge, math.clamp(pose.Edge or 0, -70, 70), k, d, dt)
	stepSpring(s.Fail, pose.Fail or 0, k * 1.5, d, dt) -- fast: the break must read before the fall
	stepSpring(s.Ang, math.clamp(pose.Ang or 0, -60, 60), k, d, dt)
	stepSpring(s.Switch, pose.Switch or 0, k * 0.3, d * 0.6, dt) -- the head turn takes a moment
	stepSpring(s.Brake, pose.Brake or 0, k, d, dt)
	stepSpring(s.BrakeYaw, math.clamp(pose.BrakeYaw or 0, -2.2, 2.2), k * 0.6, d, dt)
	stepSpring(s.Air, pose.Air or 0, k, d, dt)
	stepSpring(self.Comp, 0, Config.CompressStiffness, Config.CompressDamping, dt)
end

function Rider.Apply(self: Rider, pose: Pose, dt: number)
	if not self.Valid or not self.Root.Parent then
		return
	end
	self.T += dt
	steps(self, pose, dt)
	local s = self.S
	local fail = math.clamp(s.Fail.x, 0, 1)
	local lean = s.Lean.x * (1 + Config.FailLeanAmp * fail)
	local steer, tuck, yellow = s.Steer.x, math.clamp(s.Tuck.x, 0, 1), math.clamp(s.Yellow.x, 0, 1)
	local phi = s.Edge.x -- ° body inclination (+ right)
	local edgeN = math.clamp(math.abs(phi) / Config.EdgeRefDeg, 0, 1.5)
	local anim = pose.Anim
	local air = math.clamp(s.Air.x, 0, 1)
	local sw = math.clamp(s.Switch.x, 0, 1)
	local brake = math.clamp(s.Brake.x, 0, 1)
	local crouch = math.clamp(s.Crouch.x + self.Comp.x + Config.EdgeCrouch * edgeN * (1 - air)
		+ (if anim then anim.Knees or 0 else 0), 0, 1.3)
	local jerk = rad(Config.FailJerkDeg) * fail * math.noise(self.T * 9, self.Seed + 41) * 2

	-- pelvis: sink (leg length from the knee bend, feet stay on the skis), hips back as the knees bend, forward with
	-- the lean; tilts by the angulation (body − skis) about the travel axis; counter-rotates (faces the outside of the
	-- arc) / turns back toward the travel in a hockey stop
	local leg1 = self.Legs[1]
	local full = leg1.Upper + leg1.Lower
	local hipRest = self.RootRestLT * leg1.Hip.C0.Position
	local horiz = Vector2.new(leg1.Target.X - hipRest.X, leg1.Target.Z - hipRest.Z).Magnitude
	local len = full * math.cos(rad(Config.KneeMaxDeg) * crouch)
	local vertical = math.sqrt(math.max(len * len - horiz * horiz, (full * 0.3) ^ 2))
	-- a grab lifts the skis: the knees come up to the chest, the pelvis does not sink under them
	local lift = if anim then math.max(anim.BY or 0, 0) else 0
	local drop = math.max((hipRest.Y - (leg1.Target.Y + lift)) - vertical, -0.4)
	local ang = rad(s.Ang.x * Config.AngBodyShare) * (1 - air)
	local bYaw = s.BrakeYaw.x * brake
	local pelvisYaw = steer * rad(Config.SkiPelvisSteerDeg) * (1 - air) + bYaw * Config.SkiBrakeHipShare
	local pelvisPitch = rad(Config.PelvisPitchDeg) * crouch + rad(Config.LeanRootDeg) * lean
	local rootT = CFrame.new(0, -drop, Config.SkiHipBack * crouch - Config.LeanHipShift * lean)
		* CFrame.Angles(-pelvisPitch, pelvisYaw, -ang)
	rootT = RiderTricks.Body(anim) * rootT
	-- v2: whole-rider tilt about the HRP origin (= the pivot of the skis' tilt), expressed in the Root joint frame
	local whole = RiderTricks.Whole(anim)
	if whole ~= CFrame.identity then
		local c0 = self.Root.C0
		rootT = c0:Inverse() * whole * c0 * rootT
	end
	self.Root.Transform = rootT
	local lt = self.Root.C0 * rootT * self.Root.C1:Inverse()
	local trick = RiderTricks.Prepare(self, anim, lt)
	local mix: SkiPose.Mix = { theta = rad(pose.SkiRoll or 0) * (1 - air), tuck = tuck, air = air, brake = brake }
	local feet = SkiPose.Feet(self, anim, trick, mix)
	for i, leg in self.Legs do
		local f = feet[i]
		solveLeg(leg, lt, f.Target, f.Boot.Rotation)
	end

	-- chest: forward with crouch / TUCK / lean, counter-tilts toward level (shoulders level), stays down the fall line
	local chestPitch = rad(Config.CrouchTorsoDeg) * crouch + rad(Config.TuckTorsoDeg) * tuck + rad(Config.LeanTorsoDeg) * lean
		+ jerk + trick.ChestPitch
	local chestRoll = rad(phi * Config.SkiChestLevel) * (1 - air) + jerk * 0.6 + trick.ChestRoll
	local chestYaw = steer * rad(Config.SkiChestCounterDeg) * (1 - air) + bYaw * Config.SkiBrakeChestShare
		- sw * rad(Config.SwitchChestDeg) + trick.ChestYaw
	local waistT = CFrame.Angles(-chestPitch, chestYaw, chestRoll)
	self.Waist.Transform = waistT

	-- head: eyes level, looks down the line (switch: over the right shoulder, a bit down)
	local worldRoll = rad(pose.SkiRoll or 0) * (1 - air) + ang - chestRoll -- what is left of the tilt at the shoulders
	local totalPitch = pelvisPitch + chestPitch
	self.Neck.Transform = CFrame.Angles(totalPitch * Config.HeadLevel - sw * rad(Config.SwitchHeadPitchDeg) + trick.HeadPitch,
		-sw * rad(Config.SwitchHeadDeg) + bYaw * Config.SkiBrakeHeadShare + trick.HeadYaw, worldRoll * Config.HeadLevel)

	-- arms hold the poles: forward and a little out; TUCK: hands in front of the face; flail in yellow / before a fall
	local t = self.T
	local waveAmp = rad(Config.ArmWaveDeg + (Config.ArmWaveYellowDeg - Config.ArmWaveDeg) * yellow)
	local f = Config.ArmWaveFreq * (1 + yellow)
	local wl = math.noise(t * f, self.Seed) * 2 * waveAmp
	local wr = math.noise(t * f, self.Seed + 17) * 2 * waveAmp
	local fwd = rad(Config.SkiArmFwdDeg + (Config.SkiArmTuckFwdDeg - Config.SkiArmFwdDeg) * tuck
		+ Config.SkiArmBrakeFwdDeg * brake - Config.ArmCounterDeg * lean)
	local out = rad(Config.SkiArmOutDeg + (Config.SkiArmTuckOutDeg - Config.SkiArmOutDeg) * tuck + Config.FailArmUpDeg * fail
		+ Config.BrakeArmOutDeg * brake + Config.SkiArmAirOutDeg * air)
	local elbow = rad(Config.SkiElbowDeg + (Config.SkiElbowTuckDeg - Config.SkiElbowDeg) * tuck)
	local aL, aR = trick.Arm.Left, trick.Arm.Right -- anim: (forward, out, elbow) added
	self.LShoulder.Transform = CFrame.Angles(fwd + wl * 0.5 + aL.X, 0, -out + wl - aL.Y)
	self.RShoulder.Transform = CFrame.Angles(fwd + wr * 0.5 + aR.X, 0, out + wr + aR.Y)
	self.LElbow.Transform = CFrame.Angles(elbow + aL.Z, 0, 0)
	self.RElbow.Transform = CFrame.Angles(elbow + aR.Z, 0, 0)
	-- hands to the skis (grabs), then the poles into the hands
	local ut = lt * self.Waist.C0 * waistT * self.Waist.C1:Inverse()
	RiderTricks.Arms(self, ut, trick)
	SkiPose.Poles(self, anim, lt, ut, mix)
end

-- Back to the bind pose (before handing the rig to default animation).
function Rider.Reset(self: Rider)
	if not self.Valid then
		return
	end
	for _, m in { self.Root, self.Waist, self.Neck, self.LShoulder, self.RShoulder, self.LElbow, self.RElbow } do
		m.Transform = CFrame.identity
	end
	for _, leg in self.Legs do
		leg.Hip.Transform, leg.Knee.Transform, leg.Ankle.Transform = CFrame.identity, CFrame.identity, CFrame.identity
	end
end

return Rider
