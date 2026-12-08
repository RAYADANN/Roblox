--!strict
-- Controller: the descent itself (GDD §3.4, §4.2). Owns the kinematic state of the rider on the client
-- (network owner) and writes it into the HumanoidRootPart every frame (PlatformStand; board welded to HRP).
-- State: deck contact point, smoothed slope normal, board heading, velocity (along-board speed + sideways slip).
-- Ground: gravity pull along the board (fades toward board MaxSpeed), friction Snow/Ice, carve loss, grip
-- (sideways slip decay — ice drifts). Air: ballistic, board levels, input only sets the lean for the landing.
-- Elements by tag through Track.Contacts. Logic only: everything the player should feel is announced
-- through self.OnEvent(kind, value) — init routes it to camera, audio, Fx and the body.
-- Events: "Boost", "Bump", "Soft", "Wall", "Takeoff", "Land"(impact), "LandClean", "LandBad", "Zone"(zone),
-- "Finish", "Crash"(reason).
-- v2 (Daniil 23:32): two balance axes. Fore/aft (Balance) now changes the physics: nose down = more pull, less
-- drag, higher top speed, twitchier; tail down = brakes. Sideways = Edge (catch an edge / washout). Every crash
-- carries a CrashType (OverNose / OnBack / EdgeCatch / Washout / Impact / Fall / Generic) for the ragdoll.
-- Zone/Danger = the worse of both axes (what the HUD, sound, camera and body show as the warning).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Balance = require(script.Parent.Balance)
local Edge = require(script.Parent.Edge)
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)

export type Stats = { MaxSpeed: number, Stability: number, Grip: number }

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
		Zone: Balance.Zone, -- worse of fore/aft and edge
		Danger: number, -- 0..1 how close to a fall (either axis)
		YawRate: number, -- rad/s, + = right (carve demand)
		CrashType: string,
		Pos: Vector3, -- deck contact point (under the board centre)
		Up: Vector3,
		Heading: Vector3, -- board nose direction (tangent to the ground)
		Vel: Vector3,
		Speed: number,
		Accel: number, -- smoothed d(speed)/dt (camera lag)
		Steer: number, -- smoothed −1..1
		Tuck: number, -- blend 0..1
		Roll: number, -- board/body roll onto the edge, rad (= −Edge.Phi)
		Pitch: number, -- board pitch from Lean, rad (+ = nose down)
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

function Controller.new(root: BasePart, rootHeight: number, start: CFrame, stats: Stats, track: Track.Track): Controller
	local self = setmetatable({}, Controller) :: any
	self.Root, self.RootHeight, self.Stats, self.Track = root, rootHeight, stats, track
	self.Balance = Balance.new(stats.Stability)
	self.Edge = Edge.new(stats.Grip)
	self.Zone, self.Danger, self.YawRate, self.CrashType, self.Pitch = "Green", 0, 0, "", 0
	local look = safeUnit(Vector3.new(start.LookVector.X, 0, start.LookVector.Z), Vector3.new(0, 0, -1))
	-- drop onto the snow under the gate (service parts are CanQuery=false, so the ray skips the gate itself)
	local hit = Ground.Probe(start.Position, look, UP, 60)
	self.Pos = hit and hit.Pos or start.Position
	self.Up = hit and hit.Normal or UP
	self.Heading = safeUnit(flatten(look, self.Up), look)
	self.Vel = self.Heading * Config.StartSpeed
	self.Speed = Config.StartSpeed
	self.Accel, self.Steer, self.Tuck, self.Roll = 0, 0, 0, 0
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

-- Crash type from the cause when the caller doesn't know it (external ForceCrash, died, …).
local REASON_TYPE: { [string]: string } = {
	edge = "EdgeCatch", washout = "Washout", wall = "Impact", obstacle = "Impact", fall = "Fall",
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
	if not t and (reason == "balance" or reason == "landing") then
		t = if self.Balance.Lean >= 0 then "OverNose" else "OnBack"
	end
	self.Crashed, self.CrashReason, self.CrashType = true, reason, t or "Generic"
	self.OnEvent("Crash", reason)
end

-- Body velocity + spin for the ragdoll so the tumble matches the cause (GDD §5, v2).
-- Up moves toward axis × Up: over the nose = −side, onto the right side = +heading.
function Controller.CrashMotion(self: Controller): (Vector3, Vector3)
	local h, up = self.Heading, self.Up
	local side = h:Cross(up) -- right of travel
	local v = self.Vel + Vector3.yAxis * Config.CrashHop
	local w = Vector3.zero
	local t = self.CrashType
	if t == "OverNose" then
		w = -side * Config.CrashSpinNose
	elseif t == "OnBack" then
		v = self.Vel * Config.CrashBackVelMul + Vector3.yAxis * (Config.CrashHop + Config.CrashBackHop)
		w = side * Config.CrashSpinNose
	elseif t == "EdgeCatch" then
		local s = if self.Edge.Phi >= 0 then 1 else -1
		v += side * s * Config.CrashEdgeThrow
		w = h * s * Config.CrashSpinEdge + up * s * Config.CrashEdgeTwist
	elseif t == "Washout" then
		local s = if self.YawRate >= 0 then 1 else -1 -- turning right → fall on the right (inside) hip
		v += -side * s * Config.CrashWashSlide
		w = h * s * Config.CrashSpinWash
	elseif t == "Impact" then
		w = -side * Config.CrashImpactSpin
	end
	return v, w
end

function Controller.BoardCFrame(self: Controller): CFrame
	local x = -self.Heading -- board +X = tail (nose = −X, see Board.luau)
	local cf = CFrame.fromMatrix(self.Pos, x, self.Up)
	local lift = Config.BoardHalfWidth * math.abs(math.sin(self.Roll))
		+ Config.BoardLength / 2 * math.abs(math.sin(self.Pitch)) + Config.BoardThickness
	-- pitch about the board's cross axis (+ = nose (−X) down), then roll onto the edge
	return CFrame.new(self.Up * lift) * cf * CFrame.Angles(0, 0, self.Pitch) * CFrame.Angles(self.Roll, 0, 0)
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
		-- snow bank: never a crash, the board slides along it (the contact push sends it back to the line)
		if into > 0 then
			self.Vel += r.Normal * into
			self.OnEvent("Wall", into)
		end
		return
	end
	for _, t in PASS_TAGS do
		if tags[t] then
			return -- handled as a contact
		end
	end
	if into <= 0 then
		return
	end
	if into > Config.WallCrashSpeed then
		self:Crash("wall")
		return
	end
	self.Vel += r.Normal * into -- slide along
	self.Heading = safeUnit(flatten(self.Heading + r.Normal * 0.3, self.Up), self.Heading)
	self.OnEvent("Wall", into)
end

-- ── ground ─────────────────────────────────────────────────────────────────────────────────────────────
local function turnRate(self: Controller): number
	local u = math.clamp((self.Speed - Config.TurnSpeedLow) / (Config.TurnSpeedHigh - Config.TurnSpeedLow), 0, 1)
	local deg = Config.TurnRateLowDeg + (Config.TurnRateHighDeg - Config.TurnRateLowDeg) * u
	return math.rad(deg) * (1 + (Config.TuckTurnMul - 1) * self.Tuck)
end

local function groundStep(self: Controller, dt: number)
	local n = self.Up
	-- carve: yaw the board about the normal toward its right side
	self.YawRate = self.Steer * turnRate(self)
	local a = self.YawRate * dt
	local side = self.Heading:Cross(n)
	self.Heading = safeUnit(self.Heading * math.cos(a) + side * math.sin(a), self.Heading)
	side = self.Heading:Cross(n)

	local speed, lat = self.Vel:Dot(self.Heading), self.Vel:Dot(side)
	local g = Vector3.new(0, -1, 0) + n * n.Y -- slope pull, |g| = sin(slope)
	local along = g:Dot(self.Heading)
	-- fore/aft lean is physics: nose down = more pull, less drag, higher top; tail down = brake
	local lean = self.Balance.Lean
	local fwd, back = math.clamp(lean, 0, 1), math.clamp(-lean, 0, 1)
	local maxS = self.Stats.MaxSpeed * Config.MaxSpeedMul * (1 + (Config.TuckMaxSpeedMul - 1) * self.Tuck)
		* (1 + Config.LeanFwdMaxSpeed * fwd) * (1 - Config.LeanBackMaxSpeed * back)
	local pull = Config.SlopeAccel * along
	if pull > 0 then
		pull *= (1 + (Config.TuckAccelMul - 1) * self.Tuck) * (1 + Config.LeanFwdAccel * fwd)
			* math.max(0, 1 - (math.max(speed, 0) / maxS) ^ 2)
	end
	local friction = (self.Ice and Config.IceFriction or Config.SnowFriction) * (1 - Config.LeanFwdDrag * fwd)
	speed += (pull - friction - Config.LeanBackBrake * back) * dt
	speed *= 1 - Config.CarveLoss * math.abs(self.Steer) * dt
	if self.Zone ~= "Green" then
		speed *= 1 - Config.YellowSpeedLoss * dt
	end
	if speed > maxS then
		speed = math.max(maxS, speed - Config.OverSpeedDecay * dt)
	end
	if self.Finished then
		speed = math.max(0, speed - Config.FinishBrake * dt)
	else
		speed = math.clamp(speed, Config.MinSpeed, Config.AbsoluteMaxSpeed)
	end
	local grip = (self.Ice and Config.IceGrip or Config.SnowGrip) * self.Stats.Grip
	lat = (lat + Config.SlopeAccel * g:Dot(side) * dt) * math.exp(-grip * dt)
	-- washout warning: the board starts drifting to the outside of the turn as the edge lets go
	lat -= (if self.YawRate >= 0 then 1 else -1) * Config.WashSlide * self.Edge.Wash * dt
	self.Vel = self.Heading * speed + side * lat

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
	local mag = self.Vel.Magnitude
	self.Heading = safeUnit(flatten(self.Heading, self.Up), self.Heading)
	self.Vel = safeUnit(flatten(self.Vel, self.Up), self.Heading) * mag
	self.Ice, self.OnRamp = hit.Ice, hit.Ramp
end

-- ── air ────────────────────────────────────────────────────────────────────────────────────────────────
local function land(self: Controller, hit: Ground.Hit)
	local n = hit.Normal
	local impact = math.max(0, -self.Vel:Dot(n))
	local vt = flatten(self.Vel, n)
	local h = safeUnit(flatten(self.Heading, n), self.Heading)
	local angle = math.deg(math.acos(math.clamp(h:Dot(safeUnit(vt, h)), -1, 1)))
	self.Airborne, self.Pos, self.Up, self.Heading = false, hit.Pos, n, h
	self.Ice, self.OnRamp = hit.Ice, hit.Ramp
	local speed = vt:Dot(h)
	-- knees take the impact backward; a nose-down touch-down throws you over the nose, tail-down onto the back
	self.Balance:Kick(-Config.LandImpactKick * impact + Config.LandLeanGain * impact * self.Balance.Lean)
	self.OnEvent("Land", impact)
	if self.AirTime >= Config.LandMinAir then
		local roll = math.abs(self.Edge.Phi)
		if self.Balance:LandCrash() then
			self.Vel = vt
			self:Crash("landing")
			return
		elseif angle > Config.LandSidewaysBadDeg or roll > Config.LandEdgeCrashDeg then
			self.Vel = vt
			self:Crash("landing", "EdgeCatch") -- landed sideways / on the edge: the edge bites at once
			return
		elseif angle <= Config.LandSidewaysOkDeg and roll <= Config.LandEdgeOkDeg
			and self.Balance:ZoneOf(self.Balance.Lean) == "Green" then
			speed += Config.LandBoost
			self.OnEvent("LandClean", impact)
		else
			speed *= Config.LandBadSpeedMul
			local s = self.Balance.Lean >= 0 and 1 or -1
			self.Balance:Kick(s * Config.LandBadKick * math.clamp(self:Disturb(), 0.5, 2))
			if roll > Config.LandEdgeOkDeg then
				local k = (roll - Config.LandEdgeOkDeg) / (Config.LandEdgeCrashDeg - Config.LandEdgeOkDeg)
				self.Edge:AddCatch(Config.LandEdgeCatch * k)
			end
			self.OnEvent("LandBad", impact)
		end
	end
	self.Vel = h * speed
end

local function airStep(self: Controller, dt: number)
	self.AirTime += dt
	self.Vel += Vector3.new(0, -Config.AirGravity, 0) * dt
	local a = self.Steer * turnRate(self) * Config.AirTurnMul * dt
	self.Heading = safeUnit(CFrame.fromAxisAngle(UP, -a):VectorToWorldSpace(self.Heading), self.Heading)
	self.Up = safeUnit(self.Up:Lerp(UP, lerpRate(Config.AirUpFollow, dt)), UP)
	self.Heading = safeUnit(flatten(self.Heading, self.Up), self.Heading)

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
	self.Vel += push * Config.SoftWallPush * dt
	self.Vel *= 1 - Config.SoftWallSpeedLoss * dt
	local steer = push * Config.SoftWallSteer * dt
	self.Heading = safeUnit(flatten(self.Heading + steer, self.Up), self.Heading)
end

-- Hits push the body further onto the edge it already leans on (deterministic: same lean → same push).
local function edgeKick(self: Controller, mul: number)
	local phi = self.Edge.Phi
	if math.abs(phi) > 0.5 then
		self.Edge:Kick((if phi > 0 then 1 else -1) * Config.BumpEdgeDeg * mul * self:Disturb())
	end
end

local function contacts(self: Controller, dt: number)
	self.WasInside, self.Inside = self.Inside, self.WasInside
	-- box from just under the deck (flat boosters lying on the snow) up over the head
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
			local speed = math.min(self.Vel:Dot(self.Heading) + Config.BoosterAdd, Config.AbsoluteMaxSpeed)
			self.Vel = self.Heading * speed + flatten(self.Vel, self.Heading)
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
			self.OnEvent("Pickup", part) -- collecting/paying is coder-systems' (Ride.Event)
		elseif entered and tag == "Soft" then
			self.Vel *= Config.SoftSpeedMul
			self.Balance:Kick(Config.SoftKick * self:Disturb())
			edgeKick(self, 1)
			self.OnEvent("Soft", self.Speed)
		end
	end
end

-- Worse of the two axes → one zone/danger for HUD, sound, camera and the body.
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

-- 0..1 warning level (yellow level of either axis): shake, creak, arm flailing, Fx.Wobble.
function Controller.Warn(self: Controller): number
	local e = math.clamp((self.Edge:Danger() - Config.DangerEdgeYellow) / (1 - Config.DangerEdgeYellow), 0, 1)
	return math.max(self.Balance:YellowLevel(), e)
end

-- ── frame ──────────────────────────────────────────────────────────────────────────────────────────────
local function approach(x: number, target: number, rise: number, fall: number, dt: number): number
	local rate = math.abs(target) > math.abs(x) and target * x >= 0 and rise or fall
	local d = target - x
	return x + math.clamp(d, -rate * dt, rate * dt)
end

function Controller.Step(self: Controller, rawDt: number, steerIn: number, leanIn: number, tuckIn: boolean)
	if self.Crashed then
		return
	end
	local dt = math.min(rawDt, Config.MaxStepDt)
	self.Time += dt
	if self.Finished then
		leanIn, tuckIn = 0, false
	end
	self.Steer = approach(self.Steer, steerIn, Config.SteerRise, Config.SteerFall, dt)
	self.Tuck += ((tuckIn and 1 or 0) - self.Tuck) * lerpRate(Config.TuckBlend, dt)
	local before = self.Speed

	if self.Airborne then
		airStep(self, dt)
	else
		groundStep(self, dt)
	end
	if self.Crashed then
		return
	end
	contacts(self, dt)
	if self.Crashed then
		return
	end

	self.Speed = self.Vel.Magnitude
	self.Accel += ((self.Speed - before) / dt - self.Accel) * lerpRate(6, dt)
	self.MaxSpeed = math.max(self.MaxSpeed, self.Speed)
	local zoneBefore = self.Zone
	local fell = self.Balance:Step(dt, {
		input = leanIn, speed = self.Speed, steer = self.Steer, tuck = self.Tuck,
		airborne = self.Airborne, ice = self.Ice, time = self.Time,
	})
	local lost: string? = nil
	if self.Airborne then
		self.Edge:AirStep(dt, self.Steer)
	elseif not self.Finished then
		lost = self.Edge:Step(dt, self.Speed, self.YawRate, self.Ice)
	end
	updateZone(self)
	if self.Zone ~= zoneBefore then
		self.OnEvent("Zone", self.Zone)
	end
	if not self.Finished then
		if fell then
			self:Crash("balance")
			return
		elseif lost then
			self:Crash(lost)
			return
		end
	end

	-- the board shows both axes: rolled onto the edge (= body inclination), pitched by the fore/aft lean
	self.Roll = -math.rad(self.Edge.Phi)
	self.Pitch = math.rad(Config.BoardPitchDeg) * math.clamp(self.Balance.Lean, -1, 1)

	self.Distance = self.Track:Progress(self.Pos)
	self.Root.CFrame = self:BoardCFrame() * CFrame.new(0, self.RootHeight, 0)
	self.Root.AssemblyLinearVelocity = self.Vel
	self.Root.AssemblyAngularVelocity = Vector3.zero
end

return Controller
