--!strict
-- Controller (v3, GDD §4-bis): the descent on a real snowboard. Owns the kinematic state of the rider on the client
-- (network owner) and writes it into the HumanoidRootPart every frame (PlatformStand; board welded to HRP).
-- State: contact point, smoothed slope normal, board NOSE direction, velocity (the board can point elsewhere than
-- it moves: slip angle), Dir (+1 nose first / −1 switch = tail first), stance (+1 Regular / −1 Goofy), edge θ and
-- body φ (Edge.luau), fore/aft weight (Balance.luau).
-- Ground: gravity along the slope, base friction (< edge drag), carve on the edge (radius ≈ SidecutRadius·cos θ),
-- pivot (slow speed / weight back), lateral grip of the edge (over it → skid: braking + Skid 0..1 for spray/sound),
-- hockey stop (Brake: board across, uphill edge, stops), switch 180 (spin through sideways — risky at speed).
-- Elements by tag through Track.Contacts. Logic only: everything the player should feel is announced through
-- self.OnEvent(kind, value). Events: "Boost", "Bump", "Soft", "Wall", "Takeoff", "Land"(impact), "LandClean",
-- "LandBad", "Zone"(zone), "Finish", "Crash"(reason), "Switch"(isSwitch), "EdgeChange"("Toe"/"Heel"/"Flat"),
-- "BrakeStart", "Stopped".
-- High speed (Daniil 11:44: cruise 110–150, peaks ~220): each frame is cut into sub-steps of ≤ MaxStepTravel studs,
-- so rays, ramps and thin boosters are never skipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Balance = require(script.Parent.Balance)
local Edge = require(script.Parent.Edge)
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)

export type Stats = { MaxSpeed: number, Stability: number, Grip: number }
export type Input = {
	edge: number, -- −1..1, + = edge toward the right of travel (A/D, stick X)
	weight: number, -- −1..1, + = toward the leading end (W/S, stick Y)
	tuck: boolean,
	brake: boolean,
	switch: boolean, -- pressed this frame
	digital: boolean, -- edge from keys (ramped) vs analog (direct)
	sens: number?, -- Setting_TiltSensitivity: × key ramp speed
}

local Controller = {}
Controller.__index = Controller

export type Controller = typeof(setmetatable(
	{} :: {
		Root: BasePart,
		RootHeight: number,
		Stats: Stats,
		Track: Track.Track,
		Balance: Balance.Balance,
		Edge: Edge.Edge,
		Zone: Balance.Zone,
		Danger: number,
		CrashType: string,
		Pos: Vector3,
		Up: Vector3,
		Nose: Vector3, -- physical board nose (tangent)
		Heading: Vector3, -- leading direction = Nose × Dir (what the rider rides toward)
		Vel: Vector3,
		Speed: number,
		Accel: number,
		Dir: number, -- +1 nose first, −1 switch
		Stance: number, -- +1 Regular (faces board-right), −1 Goofy
		EdgeIn: number, -- smoothed edge input (travel-right)
		Steer: number, -- = EdgeIn (compat)
		Weight: number, -- raw weight input
		Tuck: number,
		Braking: boolean,
		Brake: number, -- 0..1 blend (pose/camera)
		BrakeSign: number,
		BrakeOff: number, -- s since the brake was released
		Spin: number, -- rad left of a switch 180
		SpinSign: number,
		Skid: number, -- 0..1 |sin slip|
		YawRate: number,
		Roll: number, -- board edge θ, rad (board frame)
		Pitch: number,
		EdgeName: string, -- "Toe" / "Heel" / "Flat"
		Airborne: boolean,
		AirTime: number,
		OnRamp: boolean,
		Ice: boolean,
		Finished: boolean,
		Crashed: boolean,
		CrashReason: string,
		Time: number,
		Distance: number,
		MaxSpeed: number,
		Inside: { [BasePart]: string },
		WasInside: { [BasePart]: string },
		BumpAt: { [BasePart]: number },
		OnEvent: (kind: string, value: any) -> (),
	},
	Controller
))

local UP = Vector3.yAxis

local function flatten(v: Vector3, n: Vector3): Vector3
	return v - n * v:Dot(n)
end

local function safeUnit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else fallback
end

local function lerpRate(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function ramp(x: number, a: number, b: number): number
	return math.clamp((x - a) / (b - a), 0, 1)
end

local function sgn(x: number): number
	return if x >= 0 then 1 else -1
end

-- Rotates v (tangent) about n by a radians toward v × n (its right side).
local function yaw(v: Vector3, n: Vector3, a: number): Vector3
	return safeUnit(v * math.cos(a) + v:Cross(n) * math.sin(a), v)
end

function Controller.new(root: BasePart, rootHeight: number, start: CFrame, stats: Stats, track: Track.Track, stance: number?): Controller
	local self = setmetatable({}, Controller) :: any
	self.Root, self.RootHeight, self.Stats, self.Track = root, rootHeight, stats, track
	self.Balance = Balance.new(stats.Stability)
	self.Edge = Edge.new(stats.Grip)
	self.Zone, self.Danger, self.CrashType = "Green", 0, ""
	local look = safeUnit(Vector3.new(start.LookVector.X, 0, start.LookVector.Z), Vector3.new(0, 0, -1))
	-- drop onto the snow under the gate (service parts are CanQuery=false, so the ray skips the gate itself)
	local hit = Ground.Probe(start.Position, look, UP, 60)
	self.Pos = hit and hit.Pos or start.Position
	self.Up = hit and hit.Normal or UP
	self.Nose = safeUnit(flatten(look, self.Up), look)
	self.Heading = self.Nose
	self.Vel = self.Nose * Config.StartSpeed
	self.Speed = Config.StartSpeed
	self.Dir, self.Stance = 1, if stance == -1 then -1 else 1
	self.Accel, self.EdgeIn, self.Steer, self.Weight, self.Tuck = 0, 0, 0, 0, 0
	self.Braking, self.Brake, self.BrakeSign, self.BrakeOff = false, 0, 0, 99
	self.Spin, self.SpinSign, self.Skid, self.YawRate, self.Roll, self.Pitch = 0, 1, 0, 0, 0, 0
	self.EdgeName = "Flat"
	self.Airborne = hit == nil
	self.AirTime = 0
	self.OnRamp, self.Ice = false, hit ~= nil and hit.Ice
	self.Finished, self.Crashed, self.CrashReason = false, false, ""
	self.Time, self.Distance, self.MaxSpeed = 0, 0, Config.StartSpeed
	self.Inside, self.WasInside, self.BumpAt = {}, {}, {}
	self.OnEvent = function() end
	if not hit then
		warn("[Ride.Controller] no ground under the start — starting in the air")
	end
	return self
end

function Controller.Disturb(self: Controller): number
	return Balance.Disturb(self.Speed, self.Tuck)
end

function Controller.IsSwitch(self: Controller): boolean
	return self.Dir < 0
end

-- board-right vector (world)
function Controller.BoardRight(self: Controller): Vector3
	return self.Nose:Cross(self.Up)
end

-- Body inclination toward the right of travel, ° (camera, EdgeLean attribute).
function Controller.LeanRight(self: Controller): number
	return self.Edge.Phi * self.Dir
end

-- ── crash ──────────────────────────────────────────────────────────────────────────────────────────────
local REASON_TYPE: { [string]: string } = {
	washout = "Washout", wall = "Impact", obstacle = "Impact", fall = "Fall",
}

function Controller.Crash(self: Controller, reason: string, crashType: string?)
	if self.Crashed then
		return
	end
	if self.Finished then
		self.Vel = Vector3.zero -- past the finish line nothing is a crash: just stop
		return
	end
	local t = crashType or REASON_TYPE[reason]
	if not t and reason == "edge" then
		t = if self.Edge.CatchSide * self.Stance > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
	end
	if not t and (reason == "balance" or reason == "landing") then
		t = if self.Balance.Lean >= 0 then "OverNose" else "OnBack"
	end
	self.Crashed, self.CrashReason, self.CrashType = true, reason, t or "Generic"
	self.OnEvent("Crash", reason)
end

-- Body velocity + spin for the ragdoll so the tumble matches the cause (GDD §4-bis «Падение v2»).
-- Spin ω moves the head toward ω × up: an edge catch slams the body over the caught edge (axis = the board), heel
-- = backward flip onto the back/head, toe = face first over the head; the body keeps its momentum + a small hop.
function Controller.CrashMotion(self: Controller): (Vector3, Vector3)
	local L, up = self.Heading, self.Up
	local rl = L:Cross(up) -- right of travel
	local v = self.Vel + UP * Config.CrashHop
	local w = Vector3.zero
	local t = self.CrashType
	if t == "OverNose" then
		w = -rl * Config.CrashSpinNose
	elseif t == "OnBack" then
		v = self.Vel * Config.CrashBackVelMul + UP * (Config.CrashHop + Config.CrashBackHop)
		w = rl * Config.CrashSpinNose
	elseif t == "EdgeCatchHeel" or t == "EdgeCatchToe" or t == "EdgeCatch" then
		local edgeDir = self:BoardRight() * self.Edge.CatchSide -- toward the caught edge = where the body is thrown
		local heel = t == "EdgeCatchHeel"
		local spin = if heel then Config.CatchSpinHeel else Config.CatchSpinToe
		w = up:Cross(edgeDir) * spin - rl * Config.CatchTravelSpin
		v = self.Vel * Config.CatchVelKeep + edgeDir * Config.CatchThrow
			+ UP * (if heel then Config.CatchHopHeel else Config.CatchHopToe)
	elseif t == "Washout" then
		local fall = self:BoardRight() * sgn(self.Edge.Phi) -- inside of the arc
		v += -fall * Config.CrashWashSlide
		w = up:Cross(fall) * Config.CrashSpinWash
	elseif t == "Impact" then
		w = -rl * Config.CrashImpactSpin
	end
	return v, w
end

-- Render frame: Regular = model nose (−X) on the physical nose, rider faces board-right (toe). Goofy = the model is
-- turned 180° (twin board): right foot on the physical nose, rider faces board-left (his toe edge).
function Controller.BoardCFrame(self: Controller): CFrame
	local n, nose = self.Up, self.Nose
	local x = if self.Stance > 0 then -nose else nose
	local base = CFrame.fromMatrix(Vector3.zero, x, n)
	local lift = Config.BoardHalfWidth * math.abs(math.sin(self.Roll))
		+ Config.BoardLength / 2 * math.abs(math.sin(self.Pitch)) + Config.BoardThickness
	-- roll onto the edge about the nose (+ = board-right edge down), pitch the leading end down by the weight
	local rot = CFrame.fromAxisAngle(nose, self.Roll) * CFrame.fromAxisAngle(nose:Cross(n), -self.Pitch * self.Dir)
	return CFrame.new(self.Pos + n * lift) * rot * base
end

-- The board turns together with its velocity when something else bends the motion (snow banks, slide along a
-- wall): no fake sideways slip → no edge catch from simply brushing a bank.
local function turnNoseWith(self: Controller, before: Vector3)
	local n = self.Up
	local a, b = flatten(before, n), flatten(self.Vel, n)
	if a.Magnitude < 2 or b.Magnitude < 2 then
		return
	end
	local ang = math.atan2(b.Unit:Dot(a.Unit:Cross(n)), b.Unit:Dot(a.Unit))
	self.Nose = yaw(self.Nose, n, ang)
	self.Heading = self.Nose * self.Dir
end

-- ── walls ──────────────────────────────────────────────────────────────────────────────────────────────
local PASS_TAGS = { "Soft", "Booster", "Bump", "Pickup", "Finish", "Ramp", "Snow", "Ice" }

local function handleWall(self: Controller, r: RaycastResult)
	local tags = Track.TagsOf(r.Instance)
	if tags.Obstacle then
		self:Crash("obstacle")
		return
	end
	local into = -self.Vel:Dot(r.Normal)
	if tags.SoftWall then
		if into > 0 then
			local before = self.Vel
			self.Vel += r.Normal * into
			turnNoseWith(self, before)
			self.OnEvent("Wall", into)
		end
		return
	end
	for _, t in PASS_TAGS do
		if tags[t] then
			return
		end
	end
	if into <= 0 then
		return
	end
	if into > Config.WallCrashSpeed then
		self:Crash("wall")
		return
	end
	local before = self.Vel
	self.Vel += r.Normal * into
	turnNoseWith(self, before)
	self.OnEvent("Wall", into)
end

-- ── edge target / yaw ──────────────────────────────────────────────────────────────────────────────────
-- Trailing edge (board-right sign) for a board slid along v: the edge that faces away from the motion.
local function trailingOf(boardRight: Vector3, v: Vector3, fallback: number): number
	local w = v:Dot(boardRight)
	if math.abs(w) < 3 then
		return fallback
	end
	return if w > 0 then -1 else 1
end

-- Rotation sign (yaw toward the right = +) that leaves the HEEL edge uphill/trailing after a quarter turn.
local function heelTrailingTurn(self: Controller): number
	for _, s in { 1, -1 } do
		local nose = yaw(self.Nose, self.Up, s * math.pi / 2)
		local heel = nose:Cross(self.Up) * -self.Stance
		if heel:Dot(self.Vel) < 0 then
			return s
		end
	end
	return 1
end

local function startSpin(self: Controller)
	if self.Spin > 0 or self.Braking then
		return
	end
	self.Spin = math.pi
	self.SpinSign = if math.abs(self.EdgeIn) > 0.3 then sgn(self.EdgeIn) else heelTrailingTurn(self)
	self.OnEvent("SpinStart", self.SpinSign)
end

local function edgeTarget(self: Controller, boardRight: Vector3): (number, boolean)
	if self.Spin > 0 then
		return trailingOf(boardRight, self.Vel, -self.Stance) * Config.SpinEdgeDeg, true
	elseif self.Braking then
		local fallback = -self.Stance -- heel uphill unless the rider steers into the stop
		if self.BrakeSign ~= 0 then
			local after = yaw(self.Nose, self.Up, self.BrakeSign * math.pi / 2):Cross(self.Up)
			fallback = if after:Dot(self.Vel) < 0 then 1 else -1
		end
		local trail = trailingOf(boardRight, self.Vel, fallback)
		return trail * (Config.BrakeEdgeDeg + Config.BrakeEdgeSteerDeg * math.abs(self.EdgeIn)), true
	end
	local maxDeg = Config.EdgeMaxDeg * (1 + (Config.TuckTurnMul - 1) * self.Tuck)
	return self.EdgeIn * maxDeg * self.Dir, false
end

-- yaw rate (rad/s, + = right) from carve / pivot / brake / spin / stop alignment
local function yawRate(self: Controller, dt: number, carve: number, fw: number): number
	if self.Spin > 0 then
		local a = math.min(math.rad(Config.SpinRateDeg) * dt, self.Spin)
		self.Spin -= a
		if self.Spin <= 1e-4 then
			self.Spin = 0
			self.Dir = -self.Dir
			self.OnEvent("Switch", self.Dir < 0)
		end
		return self.SpinSign * a / dt
	end
	local speed = self.Vel.Magnitude
	if self.Braking then
		if speed < 2 then
			return 0
		end
		local s = self.BrakeSign
		if s == 0 then
			s = heelTrailingTurn(self)
			self.BrakeSign = s
		end
		-- the nose goes a quarter turn off the motion (board across the slope)
		local want = yaw(safeUnit(self.Vel, self.Heading) * self.Dir, self.Up, s * math.pi / 2)
		local ang = math.atan2(want:Dot(self.Nose:Cross(self.Up)), want:Dot(self.Nose))
		local mx = math.rad(Config.BrakePivotDeg) * dt
		return carve + math.clamp(ang, -mx, mx) / dt
	end
	local back = math.max(0, -self.Balance.Lean)
	local pivot = self.EdgeIn * (math.rad(Config.PivotLowDeg) * (1 - ramp(fw, Config.PivotFadeLo, Config.PivotFadeHi))
		+ math.rad(Config.PivotBackDeg) * back)
	-- stopped across the slope (after a hockey stop): the board swings back into the fall line, nearer end first
	if speed < Config.AlignSpeed and self.BrakeOff > Config.BrakeReleaseHold * 0.5 and not self.Finished then
		local fall = safeUnit(flatten(-UP, self.Up), self.Heading)
		local lead = if fall:Dot(self.Nose) >= 0 then self.Nose else -self.Nose
		local ang = math.atan2(fall:Dot(lead:Cross(self.Up)), fall:Dot(lead))
		local mx = math.rad(Config.AlignRateDeg) * dt
		pivot += math.clamp(ang, -mx, mx) / dt * (1 - math.abs(self.EdgeIn))
	end
	return carve + pivot
end

-- ── ground ─────────────────────────────────────────────────────────────────────────────────────────────
local function groundStep(self: Controller, dt: number)
	local n = self.Up
	local right = self:BoardRight()
	local tgt, hold = edgeTarget(self, right)
	local toeTarget = tgt * self.Stance > 0
	local rateMul = (if toeTarget then Config.ToeRateMul else Config.HeelRateMul)
		* (if self.Dir < 0 then Config.SwitchEdgeRateMul else 1)
	self.Edge:MoveEdge(dt, tgt, rateMul, hold)
	local theta = self.Edge.Theta
	local toe = theta * self.Stance > 0
	local gripMul = (if self.Ice then Config.IceGripMul else 1) * (if self.Braking then Config.BrakeGripMul else 1)
		* (if self.Spin > 0 then Config.SpinGripMul else 1)
	local cap = self.Edge:Capacity(theta, gripMul)
	local eng = Edge.Engage(theta)

	-- yaw: the edge carves its arc (as far as its grip holds) + pivot / brake / spin
	local L = self.Nose * self.Dir
	local fw = math.max(self.Vel:Dot(L), 0)
	local carve = sgn(theta * self.Dir) * Edge.Curvature(theta, toe) * fw
	local demand = math.abs(carve) * fw
	if demand > cap then
		carve *= cap / demand
	end
	self.YawRate = yawRate(self, dt, carve, fw)
	self.Nose = yaw(self.Nose, n, self.YawRate * dt)
	L = self.Nose * self.Dir
	local rl = L:Cross(n)
	self.Heading = L

	-- velocity in the leading frame: along (fw) and sideways (wl)
	fw = self.Vel:Dot(L)
	local wl = self.Vel:Dot(rl)
	local g = Vector3.new(0, -1, 0) + n * n.Y -- slope pull, |g| = sin(slope)
	local lean = self.Balance.Lean
	local fwdW, backW = math.clamp(lean, 0, 1), math.clamp(-lean, 0, 1)
	local maxS = self.Stats.MaxSpeed * Config.MaxSpeedMul * (1 + (Config.TuckMaxSpeedMul - 1) * self.Tuck)
		* (1 + Config.LeanFwdMaxSpeed * fwdW) * (1 - Config.LeanBackMaxSpeed * backW)
	local pull = Config.SlopeAccel * g:Dot(L)
	if pull > 0 then
		pull *= (1 + (Config.TuckAccelMul - 1) * self.Tuck) * (1 + Config.LeanFwdAccel * fwdW)
			* math.max(0, 1 - (math.max(fw, 0) / maxS) ^ 2)
	end
	local friction = (if self.Ice then Config.IceFriction else Config.SnowFriction)
		* (1 + Config.EdgeDragMul * eng) * (1 - Config.LeanFwdDrag * fwdW)
	fw += (pull - friction * sgn(fw) - Config.LeanBackBrake * backW * sgn(fw)) * dt
	wl += Config.SlopeAccel * g:Dot(rl) * dt
	if fw > maxS then
		fw = math.max(maxS, fw - Config.OverSpeedDecay * dt)
	end
	if self.Zone ~= "Green" then
		fw *= 1 - Config.YellowSpeedLoss * dt
	end
	-- the edge (or the flat base) kills the sideways slide as far as its grip holds: that push IS the turn force
	local k = eng * Config.EdgeLatRate + (1 - eng) * Config.BaseLatRate
	local kill = math.min(math.abs(wl) * (1 - math.exp(-k * dt)), cap * dt)
	local force = -sgn(wl) * kill / dt -- right of travel
	wl -= sgn(wl) * kill
	-- sliding sideways plows snow: strong braking (+ spray / scrape)
	local mag = math.sqrt(fw * fw + wl * wl)
	self.Skid = if mag > 1 then math.abs(wl) / mag else 0
	if mag > 0 then
		local f = math.max(0, mag - Config.SkidBrake * self.Skid * dt) / mag
		fw *= f
		wl *= f
	end
	if self.Finished then
		local m = math.sqrt(fw * fw + wl * wl)
		if m > 0 then
			local f = math.max(0, m - Config.FinishBrake * dt) / m
			fw *= f
			wl *= f
		end
	elseif self.Braking then
		if math.sqrt(fw * fw + wl * wl) < Config.StopSpeed then
			if fw ~= 0 or wl ~= 0 then
				self.OnEvent("Stopped", nil)
			end
			fw, wl = 0, 0 -- standing on the uphill edge
		end
	elseif self.Spin <= 0 and self.BrakeOff > Config.BrakeReleaseHold and g:Dot(L) > -0.05 then
		fw = math.max(fw, Config.MinSpeed) -- anti-softlock: the board never stalls on a flat (leading end downhill)
	end
	if fw > Config.AbsoluteMaxSpeed then
		fw = Config.AbsoluteMaxSpeed
	end
	self.Vel = L * fw + rl * wl

	-- slid backwards (not a spin): the tail leads now → switch
	local speed = self.Vel.Magnitude
	if self.Spin <= 0 and not self.Braking and speed > 4 and self.Vel:Dot(L) < -0.5 * speed then
		self.Dir = -self.Dir
		self.Heading = self.Nose * self.Dir
		self.OnEvent("Switch", self.Dir < 0)
	end

	-- body + failure meters
	local free = self.Spin > 0 or self.Braking
	self.Edge:BodyStep(dt, force * self.Dir, toeTarget, free)
	if not self.Finished then
		local lost = self.Edge:Meters(dt, {
			speed = speed,
			skid = self.Skid,
			slideSide = sgn(self.Vel:Dot(self:BoardRight())),
			switch = self.Dir < 0,
			free = free,
		})
		if lost then
			self:Crash(lost)
			return
		end
	end

	local wall = Ground.Wall(self.Pos, n, self.Vel * dt)
	if wall then
		handleWall(self, wall)
		if self.Crashed then
			return
		end
	end
	local newPos = self.Pos + self.Vel * dt
	local hit = Ground.Probe(newPos, self.Heading, n, self.OnRamp and Config.RampSnapDist or Config.SnapDist)
	if not hit then
		self.Airborne, self.AirTime = true, 0
		if self.OnRamp then
			self.Vel += n * Config.RampPop
		end
		self.Pos = newPos
		self.OnEvent("Takeoff", self.OnRamp)
		return
	end
	if Track.Has(hit.Part, "Obstacle") then
		self:Crash("obstacle")
		return
	end
	self.Pos = hit.Pos
	self.Up = safeUnit(n:Lerp(hit.Normal, lerpRate(Config.NormalFollow, dt)), hit.Normal)
	-- keep the speed over seams and slope changes: re-project onto the new plane, same magnitude
	local m = self.Vel.Magnitude
	self.Nose = safeUnit(flatten(self.Nose, self.Up), self.Nose)
	self.Heading = self.Nose * self.Dir
	self.Vel = safeUnit(flatten(self.Vel, self.Up), self.Heading) * m
	self.Ice, self.OnRamp = hit.Ice, hit.Ramp
end

-- ── air ────────────────────────────────────────────────────────────────────────────────────────────────
local function land(self: Controller, hit: Ground.Hit)
	local n = hit.Normal
	local impact = math.max(0, -self.Vel:Dot(n))
	local vt = flatten(self.Vel, n)
	self.Airborne, self.Pos, self.Up = false, hit.Pos, n
	self.Nose = safeUnit(flatten(self.Nose, n), self.Nose)
	self.Ice, self.OnRamp = hit.Ice, hit.Ramp
	local vdir = safeUnit(vt, self.Nose * self.Dir)
	local along = self.Nose:Dot(vdir)
	local slip = math.deg(math.acos(math.clamp(math.abs(along), 0, 1)))
	if self.Spin <= 0 then
		local newDir = sgn(along)
		if newDir ~= self.Dir then
			self.Dir = newDir -- landed the other way round (air 180)
			self.OnEvent("Switch", self.Dir < 0)
		end
	end
	self.Heading = self.Nose * self.Dir
	-- knees take the impact backward; a nose-down touch-down throws you over the nose, tail-down onto the back
	self.Balance:Kick(-Config.LandImpactKick * impact + Config.LandLeanGain * impact * self.Balance.Lean)
	self.OnEvent("Land", impact)
	self.Vel = vt
	if self.AirTime < Config.LandMinAir then
		return
	end
	local theta = math.abs(self.Edge.Theta)
	if self.Balance:LandCrash() then
		self:Crash("landing")
		return
	elseif slip > Config.LandSidewaysBadDeg then
		self.Edge.CatchSide = sgn(vt:Dot(self:BoardRight())) -- landed sideways: the downhill edge bites at once
		self:Crash("edge")
		return
	elseif theta > Config.LandEdgeCrashDeg then
		self.Edge.CatchSide = sgn(self.Edge.Theta)
		self:Crash("edge")
		return
	end
	local speed = vt.Magnitude
	if slip <= Config.LandSidewaysOkDeg and theta <= Config.LandEdgeOkDeg
		and self.Balance:ZoneOf(self.Balance.Lean) == "Green" then
		self.Vel = vdir * (speed + Config.LandBoost)
		self.OnEvent("LandClean", impact)
	else
		self.Vel = vt * Config.LandBadSpeedMul
		local s = self.Balance.Lean >= 0 and 1 or -1
		self.Balance:Kick(s * Config.LandBadKick * math.clamp(self:Disturb(), 0.5, 2))
		if theta > Config.LandEdgeOkDeg then
			local k = (theta - Config.LandEdgeOkDeg) / (Config.LandEdgeCrashDeg - Config.LandEdgeOkDeg)
			self.Edge:AddCatch(Config.LandEdgeCatch * k, sgn(self.Edge.Theta))
		end
		self.OnEvent("LandBad", impact)
	end
end

local function airStep(self: Controller, dt: number)
	self.AirTime += dt
	self.Vel += Vector3.new(0, -Config.AirGravity, 0) * dt
	self.Edge:AirStep(dt, self.EdgeIn * Config.EdgeMaxDeg * self.Dir)
	local a = self.EdgeIn * math.rad(Config.AirPivotDeg) * dt
	if self.Spin > 0 then -- a 180 in the air is safe; it is judged at the landing
		local s = math.min(math.rad(Config.SpinRateDeg) * dt, self.Spin)
		self.Spin -= s
		a = self.SpinSign * s
		if self.Spin <= 1e-4 then
			self.Spin = 0
		end
	end
	self.Up = safeUnit(self.Up:Lerp(UP, lerpRate(Config.AirUpFollow, dt)), UP)
	self.Nose = yaw(safeUnit(flatten(self.Nose, self.Up), self.Nose), self.Up, a)
	self.Heading = self.Nose * self.Dir
	self.YawRate = a / dt

	local wall = Ground.Wall(self.Pos, self.Up, self.Vel * dt)
	if wall then
		handleWall(self, wall)
		if self.Crashed then
			return
		end
	end
	local travel = self.Vel * dt
	local newPos = self.Pos + travel
	local hit = if self.AirTime > 0.05 then Ground.Landing(newPos, -travel.Y) else nil
	if hit then
		if Track.Has(hit.Part, "Obstacle") then
			self:Crash("obstacle")
			return
		end
		land(self, hit)
		return
	end
	self.Pos = newPos
	if self.AirTime > Config.MaxAirTime or newPos.Y < workspace.FallenPartsDestroyHeight + Config.FallKillMargin then
		self:Crash("fall")
	end
end

-- ── elements (contacts) ────────────────────────────────────────────────────────────────────────────────
local function softWallPush(self: Controller, part: BasePart, dt: number)
	local lp = part.CFrame:PointToObjectSpace(self.Pos)
	local h = part.Size / 2
	local closest = part.CFrame:PointToWorldSpace(Vector3.new(
		math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z)))
	local away = flatten(self.Pos - closest, self.Up)
	if away.Magnitude < 0.05 then
		away = flatten(self.Pos - part.Position, self.Up)
	end
	local push = safeUnit(away, -self.Heading:Cross(self.Up))
	local before = self.Vel
	self.Vel += push * Config.SoftWallPush * dt
	self.Vel *= 1 - Config.SoftWallSpeedLoss * dt
	-- and back toward the line: the motion AND the board turn away from the bank together (no fake slip)
	local away = push:Dot(self.Heading:Cross(self.Up)) -- + = the bank pushes us to the right
	local a = math.clamp(away, -1, 1) * Config.SoftWallSteer * dt * 0.2
	self.Vel = yaw(flatten(self.Vel, self.Up), self.Up, a) * self.Vel.Magnitude
	turnNoseWith(self, before)
end

-- Bumps hit the edge: deeper onto the edge you're on; flat at speed (mid-transition) = the downhill edge bites.
local function edgeKick(self: Controller, mul: number)
	local theta = self.Edge.Theta
	local d = self:Disturb()
	local sliding = self.Skid >= Config.SkidFrom
	if (math.abs(theta) <= Config.BumpFlatDeg or sliding) and self.Speed >= Config.BumpCatchSpeed then
		-- flat mid-transition, or sliding sideways (hockey stop at speed): the bump digs the downhill/leading edge
		local side = if sliding then sgn(self.Vel:Dot(self:BoardRight()))
			else sgn((Vector3.new(0, -1, 0) + self.Up * self.Up.Y):Dot(self:BoardRight()))
		local k = ramp(self.Speed, Config.BumpCatchSpeed, Config.BumpCatchFullSpeed)
		self.Edge:AddCatch(Config.BumpCatchAdd * mul * (0.4 + 0.6 * k), side)
	elseif math.abs(theta) > Config.BumpFlatDeg then
		self.Edge:Kick(sgn(theta) * Config.BumpEdgeKickDeg * mul * d)
	end
end

local function contacts(self: Controller, dt: number)
	self.WasInside, self.Inside = self.Inside, self.WasInside
	local box = self:BoardCFrame() * CFrame.new(0, Config.ContactBox.Y / 2 - Config.ContactBelow, 0)
	self.Track:Contacts(box, self.Inside)
	for part, tag in self.Inside do
		local entered = self.WasInside[part] == nil
		if tag == "Obstacle" then
			self:Crash("obstacle")
			return
		elseif tag == "Finish" then
			if not self.Finished then
				self.Finished = true
				self.OnEvent("Finish", nil)
			end
		elseif tag == "SoftWall" then
			softWallPush(self, part, dt)
			if entered then
				self.OnEvent("Wall", self.Speed)
			end
		elseif entered and tag == "Booster" then
			local L = self.Heading
			local speed = math.min(self.Vel:Dot(L) + Config.BoosterAdd, Config.AbsoluteMaxSpeed)
			self.Vel = L * speed + flatten(self.Vel, L)
			self.Balance:Kick(-Config.BoosterKick * self:Disturb())
			edgeKick(self, 0.5)
			self.OnEvent("Boost", speed)
		elseif tag == "Bump" and not self.Airborne then
			local last = self.BumpAt[part]
			if entered or (last and self.Time - last > Config.BumpRepeat) then
				self.BumpAt[part] = self.Time
				self.Balance:BumpKick(self:Disturb())
				edgeKick(self, 1)
				self.OnEvent("Bump", self.Speed)
			end
		elseif entered and tag == "Pickup" then
			self.OnEvent("Pickup", part)
		elseif entered and tag == "Soft" then
			self.Vel *= Config.SoftSpeedMul
			self.Balance:Kick(Config.SoftKick * self:Disturb())
			edgeKick(self, 1)
			self.OnEvent("Soft", self.Speed)
		end
	end
end

local function updateZone(self: Controller)
	local e = self.Edge:Danger()
	local z: Balance.Zone = self.Balance.Zone
	if e >= Config.DangerEdgeRed then
		z = "Red"
	elseif e >= Config.DangerEdgeYellow and z == "Green" then
		z = "Yellow"
	end
	self.Zone = z
	self.Danger = math.max(self.Balance:Danger(), e)
end

-- 0..1 warning level (either axis): shake, creak, arm flailing, Fx.Wobble.
function Controller.Warn(self: Controller): number
	local e = math.clamp((self.Edge:Danger() - Config.DangerEdgeYellow) / (1 - Config.DangerEdgeYellow), 0, 1)
	return math.max(self.Balance:YellowLevel(), e)
end

-- ── frame ──────────────────────────────────────────────────────────────────────────────────────────────
local function smoothEdgeInput(self: Controller, inp: Input, dt: number)
	local x, t = self.EdgeIn, math.clamp(inp.edge, -1, 1)
	if inp.digital then
		-- keys: the edge builds up while held (not a snap), lets go faster
		local rate = (if math.abs(t) > math.abs(x) and t * x >= 0 then Config.KeyEdgeRise else Config.KeyEdgeFall)
			* (inp.sens or 1)
		x += math.clamp(t - x, -rate * dt, rate * dt)
	else
		x += (t - x) * lerpRate(Config.AnalogEdgeFollow, dt)
	end
	self.EdgeIn, self.Steer = x, x
end

local function edgeName(self: Controller): string
	local th = self.Edge.Theta
	if math.abs(th) < Config.FlatDeg then
		return "Flat"
	end
	return if th * self.Stance > 0 then "Toe" else "Heel"
end

function Controller.Step(self: Controller, rawDt: number, inp: Input)
	if self.Crashed then
		return
	end
	local dt = math.min(rawDt, Config.MaxStepDt)
	self.Time += dt
	if self.Finished then
		inp = { edge = 0, weight = 0, tuck = false, brake = false, switch = false, digital = false }
	end
	smoothEdgeInput(self, inp, dt)
	self.Weight = inp.weight
	self.Tuck += ((inp.tuck and 1 or 0) - self.Tuck) * lerpRate(Config.TuckBlend, dt)
	local braking = inp.brake and not self.Airborne and self.Spin <= 0
	if braking and not self.Braking then
		self.BrakeSign = if math.abs(self.EdgeIn) > 0.3 then sgn(self.EdgeIn) else 0
		self.OnEvent("BrakeStart", nil)
	end
	if self.Braking and not braking then
		self.BrakeOff = 0
	end
	self.Braking = braking
	self.BrakeOff += if braking then 0 else dt
	self.Brake += ((braking and 1 or 0) - self.Brake) * lerpRate(8, dt)
	if inp.switch then
		startSpin(self)
	end
	self.Balance.Stability = self.Stats.Stability * (if self.Dir < 0 then Config.SwitchStabilityMul else 1)
	local before = self.Speed

	-- sub-steps: at 200+ studs/s one frame is several studs — never skip a seam, ramp lip or thin booster
	local steps = math.clamp(math.ceil(self.Vel.Magnitude * dt / Config.MaxStepTravel), 1, Config.MaxSubSteps)
	local sdt = dt / steps
	for _ = 1, steps do
		if self.Airborne then
			airStep(self, sdt)
		else
			groundStep(self, sdt)
		end
		if self.Crashed then
			return
		end
		contacts(self, sdt)
		if self.Crashed then
			return
		end
	end

	self.Speed = self.Vel.Magnitude
	self.Accel += ((self.Speed - before) / dt - self.Accel) * lerpRate(6, dt)
	self.MaxSpeed = math.max(self.MaxSpeed, self.Speed)
	local zoneBefore = self.Zone
	local fell = self.Balance:Step(dt, {
		input = inp.weight, speed = self.Speed, steer = math.abs(self.Edge.Theta) / Config.EdgeMaxDeg, tuck = self.Tuck,
		airborne = self.Airborne, ice = self.Ice, time = self.Time,
	})
	updateZone(self)
	if self.Zone ~= zoneBefore then
		self.OnEvent("Zone", self.Zone)
	end
	local en = edgeName(self)
	if en ~= self.EdgeName then
		self.EdgeName = en
		self.OnEvent("EdgeChange", en)
	end
	if fell and not self.Finished then
		self:Crash("balance")
		return
	end

	self.Roll = math.rad(self.Edge.Theta)
	self.Pitch = math.rad(Config.BoardPitchDeg) * math.clamp(self.Balance.Lean, -1, 1)
	self.Distance = self.Track:Progress(self.Pos)
	self.Root.CFrame = self:BoardCFrame() * CFrame.new(0, self.RootHeight, 0)
	self.Root.AssemblyLinearVelocity = self.Vel
	self.Root.AssemblyAngularVelocity = Vector3.zero
end

return Controller
