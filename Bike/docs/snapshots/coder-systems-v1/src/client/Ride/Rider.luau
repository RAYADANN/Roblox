--!strict
-- Rider: procedural snowboard pose for an R15 character (GDD §4.4, Daniil 21:12). Writes Motor6D.Transform
-- only (C0/C1 untouched → the ragdoll of coder-systems and default animations get clean joints back).
-- Stance: regular, left foot to the nose; the body faces the toe edge (bike +X). Bike-fixed feet: the legs are
-- solved by a small two-bone IK every frame, so the pelvis can sink, tilt, slide and twist while the feet stay
-- in the bindings. Everything goes through springs — no snaps. Used for the own rider, the ghost and others.
--   pose.Lean    −1..1 weight to nose(+)/tail(−) → hips slide, torso tilts, arms counter-swing
--   pose.Steer   −1..1 → shoulders/pelvis turn into the arc
--   pose.Crouch  0..1 knee bend target (ride / tuck / air)
--   pose.Tuck    0..1 → chest down, arms in
--   pose.Yellow  0..1 → arms flail for balance (either axis near its limit)
--   pose.Edge    ° body inclination onto the edge (v2, + = right = toe side for regular): hips over the toes /
--                sitting back over the heels, chest follows, knees bend into the arc. Optional (ghost: 0).
--   pose.Fail    0..1 the pose "breaks" just before a fall (v2): arms thrown up, torso over-leans and jerks.
--   pose.Ang     ° (v3) body inclination minus bike edge, toe side + (the HRP is rolled with the bike): the pelvis
--                tilts by it — angulation in the arcs (knees in, chest upright) or the body still on the old side.
--   pose.Switch  0..1 (v3) the leading end is behind the rig's front (switch / goofy): head and shoulders turn
--                to look over the other shoulder.
--   pose.Brake   0..1 (v3) hockey stop: deep, wide stance, arms out front for balance.
--   v4 (RiderTricks): pose.NoseX (−1 regular / +1 goofy). v5: pose.Anim = channel pose (Ride/Anim/Library header):
--                bike offset, free feet, IK grips, whole-body rotation, chest/head/arm additions. Grab/Uber fields
--                of v4 are ignored (the Anim driver plays them). All optional — the ghost / others pass none.
-- Rider:Compress(k) adds a knee bounce (bumps, landings); negative = legs snap straight (ollie pop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local RiderTricks = require(script.Parent.RiderTricks)

export type Pose = {
	Lean: number,
	Steer: number,
	Crouch: number,
	Tuck: number,
	Yellow: number,
	Edge: number?,
	Fail: number?,
	Ang: number?,
	Switch: number?,
	Brake: number?,
	Grab: number?,
	GrabName: string?,
	Uber: number?,
	UberName: string?,
	UberT: number?,
	NoseX: number?,
	Anim: { [string]: number }?, -- v5: channel pose from Ride/Anim (Driver → Player); nil = plain riding
}

type Spring = { x: number, v: number }
type Leg = {
	Hip: Motor6D,
	Knee: Motor6D,
	Ankle: Motor6D,
	Upper: number,
	Lower: number,
	Target: Vector3, -- ankle joint in HRP space (on the binding)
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
		RootRestLT: CFrame, -- LowerTorso in HRP space at rest
		S: { [string]: Spring },
		Comp: Spring,
		T: number,
		Seed: number,
		WeldRest: CFrame?,
		WeldRef: Weld?,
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

function Rider.new(char: Model): Rider
	local self = setmetatable({}, Rider) :: any
	self.Character = char
	self.S = {
		Lean = spring(0), Steer = spring(0), Crouch = spring(Config.RideCrouch), Tuck = spring(0), Yellow = spring(0),
		Edge = spring(0), Fail = spring(0), Ang = spring(0), Switch = spring(0), Brake = spring(0),
	}
	self.Comp = spring(0)
	self.T = 0
	self.Seed = Random.new():NextNumber(0, 100)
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
	end
	self.Valid = ok
	if not ok then
		warn("[Ride.Rider] character is not a complete R15 rig — procedural pose off (set Avatar to R15)")
		return self
	end
	-- ankle targets in HRP space: rest leg straight down from the hip, feet moved to the bindings (±StanceHalf)
	self.RootRestLT = self.Root.C0 * self.Root.C1:Inverse()
	for i, leg in self.Legs do
		-- rest chain (all Transforms identity): real ankle height and foot orientation in HRP space
		local ankleRest = self.RootRestLT * leg.Hip.C0 * leg.Hip.C1:Inverse() * leg.Knee.C0 * leg.Knee.C1:Inverse()
			* leg.Ankle.C0
		local footRest = ankleRest * leg.Ankle.C1:Inverse()
		leg.FootRest = footRest.Rotation
		local x = (i == 1 and -1 or 1) * Config.StanceHalf -- left foot to the nose (−X): regular stance
		leg.Target = Vector3.new(x, ankleRest.Position.Y, ankleRest.Position.Z)
	end
	return self
end

function Rider.Compress(self: Rider, amount: number)
	self.Comp.v += amount * Config.CompressKick
end

-- Two-bone leg solve (law of cosines) in the hip joint frame; the ankle undoes the chain so the foot keeps its
-- rest orientation relative to the HRP = flat in the binding. Hip = aim(swing, abduct) * thigh-bend, so the
-- bend stays in the aimed plane and the knees point to the toe edge. Works with any C0/C1 rotations.
local function solveLeg(leg: Leg, lt: CFrame, target: Vector3)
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
	leg.Ankle.Transform = chain.Rotation:Inverse() * leg.FootRest * leg.Ankle.C1.Rotation
end

Rider.SolveLeg = solveLeg -- bike v1: Ride/BikeRider puts the feet on the pedals with the same solver

function Rider.Apply(self: Rider, pose: Pose, dt: number)
	if not self.Valid or not self.Root.Parent then
		return
	end
	self.T += dt
	local k, d = Config.PoseStiffness, Config.PoseDamping
	local s = self.S
	stepSpring(s.Lean, pose.Lean, k, d, dt)
	stepSpring(s.Steer, pose.Steer, k * 0.6, d * 0.8, dt)
	stepSpring(s.Crouch, pose.Crouch, k, d, dt)
	stepSpring(s.Tuck, pose.Tuck, k * 0.7, d, dt)
	stepSpring(s.Yellow, pose.Yellow, k * 0.5, d, dt)
	stepSpring(s.Edge, math.clamp((pose.Edge or 0) / Config.EdgeRefDeg, -1.5, 1.5), k, d, dt)
	stepSpring(s.Fail, pose.Fail or 0, k * 1.5, d, dt) -- fast: the break must read before the fall
	stepSpring(s.Ang, math.clamp(pose.Ang or 0, -60, 60), k, d, dt)
	stepSpring(s.Switch, pose.Switch or 0, k * 0.3, d * 0.6, dt) -- the head turn takes a moment
	stepSpring(s.Brake, pose.Brake or 0, k, d, dt)
	stepSpring(self.Comp, 0, Config.CompressStiffness, Config.CompressDamping, dt)

	local fail = math.clamp(s.Fail.x, 0, 1)
	local lean = s.Lean.x * (1 + Config.FailLeanAmp * fail)
	local steer, tuck, yellow = s.Steer.x, math.clamp(s.Tuck.x, 0, 1), math.clamp(s.Yellow.x, 0, 1)
	local edge = s.Edge.x -- + = toe side
	local anim = pose.Anim
	local noseX = pose.NoseX or -1
	local crouch = math.clamp(s.Crouch.x + self.Comp.x + Config.EdgeCrouch * math.abs(edge) * (edge < 0 and 1.4 or 1)
		+ (if anim then anim.Knees or 0 else 0), 0, 1.3)
	local jerk = rad(Config.FailJerkDeg) * fail * math.noise(self.T * 9, self.Seed + 41) * 2

	-- pelvis: sink, slide toward nose/tail, tip forward, roll with Lean, open toward the arc
	-- hip height from the wanted knee bend: leg length = full × cos(bend), feet stay on the bindings
	local leg1 = self.Legs[1]
	local full = leg1.Upper + leg1.Lower
	local hipRest = self.RootRestLT * leg1.Hip.C0.Position
	local horiz = Vector2.new(leg1.Target.X - hipRest.X, leg1.Target.Z - hipRest.Z).Magnitude
	local len = full * math.cos(rad(Config.KneeMaxDeg) * crouch)
	local vertical = math.sqrt(math.max(len * len - horiz * horiz, (full * 0.3) ^ 2))
	-- v5: the knee bend is measured to the bike where the trick holds it (a grab lifts the bike: the knees come
	-- up to the chest, the pelvis does not sink under the bike)
	local lift = if anim then math.max(anim.BY or 0, 0) else 0
	local drop = math.max((hipRest.Y - (leg1.Target.Y + lift)) - vertical, -0.4)
	local sw = math.clamp(s.Switch.x, 0, 1)
	local brake = math.clamp(s.Brake.x, 0, 1)
	local flip = 1 - 2 * sw -- +1 looking over the front shoulder, −1 over the back one (switch)
	local twist = (rad(Config.TwistBaseDeg) - steer * rad(Config.TwistSteerDeg)) * flip
	local ang = rad(s.Ang.x * Config.AngBodyShare)
	-- HRP faces −Z = the toe edge = right of travel (Controller.BikeCFrame). Toe carve: hips over the toes (−Z);
	-- heel carve: sit back over the heels (+Z) and lower
	local rootT = CFrame.new(-Config.LeanHipShift * lean, -drop, -Config.EdgeHipShift * edge)
		* CFrame.Angles(-rad(Config.PelvisPitchDeg) * crouch - ang, twist * Config.PelvisTwistShare, rad(Config.LeanRootDeg) * lean)
	rootT = RiderTricks.Body(anim, noseX) * rootT
	self.Root.Transform = rootT
	local lt = self.Root.C0 * rootT * self.Root.C1:Inverse()
	local trick = RiderTricks.Prepare(self, anim, noseX, lt)
	if self.WeldRef or trick.Off ~= CFrame.identity then
		RiderTricks.Bike(self, trick.Off)
	end
	for i, leg in self.Legs do
		solveLeg(leg, lt, RiderTricks.LegTarget(trick, i, leg.Target))
	end

	-- chest: forward with crouch/tuck, sideways with Lean, rest of the twist
	local chestPitch = rad(Config.CrouchTorsoDeg) * crouch + rad(Config.TuckTorsoDeg) * tuck
	chestPitch += rad(Config.EdgeChestDeg) * edge + jerk + trick.ChestPitch
	local chestRoll = rad(Config.LeanTorsoDeg) * lean + jerk * 0.6 + trick.ChestRoll
	local waistT = CFrame.Angles(-chestPitch, twist * (1 - Config.PelvisTwistShare) + trick.ChestYaw, chestRoll)
	self.Waist.Transform = waistT

	-- head: looks down the line (toward the nose = body −X), keeps the eyes level
	local totalPitch = rad(Config.PelvisPitchDeg) * crouch + chestPitch
	local totalRoll = rad(Config.LeanRootDeg + Config.LeanTorsoDeg) * lean
	totalPitch += ang
	self.Neck.Transform = CFrame.Angles(totalPitch * Config.HeadLevel + trick.HeadPitch,
		rad(Config.HeadLookDeg) * flip - twist - trick.ChestYaw + trick.HeadYaw, -totalRoll * Config.HeadLevel)

	-- arms: out for balance, counter-swing against the Lean, flail in yellow, tucked in on Tuck
	local t = self.T
	local waveAmp = rad(Config.ArmWaveDeg + (Config.ArmWaveYellowDeg - Config.ArmWaveDeg) * yellow)
	local f = Config.ArmWaveFreq * (1 + yellow)
	local wl = math.noise(t * f, self.Seed) * 2 * waveAmp
	local wr = math.noise(t * f, self.Seed + 17) * 2 * waveAmp
	local out = rad(Config.ArmOutDeg + (Config.ArmOutTuckDeg - Config.ArmOutDeg) * tuck + Config.FailArmUpDeg * fail
		+ Config.BrakeArmOutDeg * brake)
	local counter = rad(Config.ArmCounterDeg) * lean
	local front = rad(Config.ArmFrontDeg + (Config.ArmTuckFrontDeg - Config.ArmFrontDeg) * tuck)
	local back = rad(Config.ArmBackDeg + (Config.ArmTuckFrontDeg - Config.ArmBackDeg) * tuck)
	local aL, aR = trick.Arm.Left, trick.Arm.Right -- v5 anim: (forward, out, elbow) added
	self.LShoulder.Transform = CFrame.Angles(front + wl * 0.5 + aL.X, 0, -out + counter + wl - aL.Y)
	self.RShoulder.Transform = CFrame.Angles(back + wr * 0.5 + aR.X, 0, out + counter + wr + aR.Y)
	local elbow = rad(Config.ElbowDeg + (Config.ElbowTuckDeg - Config.ElbowDeg) * tuck)
	self.LElbow.Transform = CFrame.Angles(elbow + aL.Z, 0, 0)
	self.RElbow.Transform = CFrame.Angles(elbow + aR.Z, 0, 0)
	-- v4: hands to the bike (grab / uber), over the arms above
	RiderTricks.Arms(self, lt * self.Waist.C0 * waistT * self.Waist.C1:Inverse(), trick)
end

-- Back to the bind pose (before handing the rig to default animation).
function Rider.Reset(self: Rider)
	if not self.Valid then
		return
	end
	RiderTricks.Restore(self)
	for _, m in { self.Root, self.Waist, self.Neck, self.LShoulder, self.RShoulder, self.LElbow, self.RElbow } do
		m.Transform = CFrame.identity
	end
	for _, leg in self.Legs do
		leg.Hip.Transform, leg.Knee.Transform, leg.Ankle.Transform = CFrame.identity, CFrame.identity, CFrame.identity
	end
end

-- Offset from the bike's top centre to the HumanoidRootPart for this character (feet on the deck).
function Rider.RootHeight(char: Model): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local half = root and root.Size.Y / 2 or 1
	if hum and hum.RigType == Enum.HumanoidRigType.R6 then
		return half + 2 -- R6: HipHeight is 0, legs are 2 studs
	end
	return (hum and hum.HipHeight or 2) + half
end

return Rider
