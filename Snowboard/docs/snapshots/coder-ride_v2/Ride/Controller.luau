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

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Balance = require(script.Parent.Balance)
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
		Pos: Vector3, -- deck contact point (under the board centre)
		Up: Vector3,
		Heading: Vector3, -- board nose direction (tangent to the ground)
		Vel: Vector3,
		Speed: number,
		Accel: number, -- smoothed d(speed)/dt (camera lag)
		Steer: number, -- smoothed −1..1
		Tuck: number, -- blend 0..1
		Roll: number, -- carve roll, rad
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

function Controller.Crash(self: Controller, reason: string)
	if self.Crashed then
		return
	end
	if self.Finished then
		self.Vel = Vector3.zero -- past the finish line nothing is a crash: just stop
		return
	end
	self.Crashed, self.CrashReason = true, reason
	self.OnEvent("Crash", reason)
end

function Controller.BoardCFrame(self: Controller): CFrame
	local x = -self.Heading -- board +X = tail (nose = −X, see Board.luau)
	local cf = CFrame.fromMatrix(self.Pos, x, self.Up)
	local lift = Config.BoardHalfWidth * math.abs(math.sin(self.Roll)) + Config.BoardThickness
	return CFrame.new(self.Up * lift) * cf * CFrame.Angles(self.Roll, 0, 0)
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
	local a = self.Steer * turnRate(self) * dt
	local side = self.Heading:Cross(n)
	self.Heading = safeUnit(self.Heading * math.cos(a) + side * math.sin(a), self.Heading)
	side = self.Heading:Cross(n)

	local speed, lat = self.Vel:Dot(self.Heading), self.Vel:Dot(side)
	local g = Vector3.new(0, -1, 0) + n * n.Y -- slope pull, |g| = sin(slope)
	local along = g:Dot(self.Heading)
	local maxS = self.Stats.MaxSpeed * (1 + (Config.TuckMaxSpeedMul - 1) * self.Tuck)
	local pull = Config.SlopeAccel * along
	if pull > 0 then
		pull *= (1 + (Config.TuckAccelMul - 1) * self.Tuck) * math.max(0, 1 - (math.max(speed, 0) / maxS) ^ 2)
	end
	speed += (pull - (self.Ice and Config.IceFriction or Config.SnowFriction)) * dt
	speed *= 1 - Config.CarveLoss * math.abs(self.Steer) * dt
	if self.Balance.Zone ~= "Green" then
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
	self.Balance:Kick(-Config.LandImpactKick * impact)
	self.OnEvent("Land", impact)
	if self.AirTime >= Config.LandMinAir then
		if angle > Config.LandSidewaysBadDeg or self.Balance:LandCrash() then
			self.Vel = vt
			self:Crash("landing")
			return
		elseif angle <= Config.LandSidewaysOkDeg and self.Balance:ZoneOf(self.Balance.Lean) == "Green" then
			speed += Config.LandBoost
			self.OnEvent("LandClean", impact)
		else
			speed *= Config.LandBadSpeedMul
			local s = self.Balance.Lean >= 0 and 1 or -1
			self.Balance:Kick(s * Config.LandBadKick)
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
			self.OnEvent("Boost", speed)
		elseif tag == "Bump" and not self.Airborne then
			local last = self.BumpAt[part]
			if entered or (last and self.Time - last > Config.BumpRepeat) then
				self.BumpAt[part] = self.Time
				self.Balance:BumpKick(self:Disturb())
				self.OnEvent("Bump", self.Speed)
			end
		elseif entered and tag == "Pickup" then
			self.OnEvent("Pickup", part) -- collecting/paying is coder-systems' (Ride.Event)
		elseif entered and tag == "Soft" then
			self.Vel *= Config.SoftSpeedMul
			self.Balance:Kick(Config.SoftKick * self:Disturb())
			self.OnEvent("Soft", self.Speed)
		end
	end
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
	local zoneBefore = self.Balance.Zone
	local fell = self.Balance:Step(dt, {
		input = leanIn, speed = self.Speed, steer = self.Steer, tuck = self.Tuck,
		airborne = self.Airborne, ice = self.Ice,
	})
	if self.Balance.Zone ~= zoneBefore then
		self.OnEvent("Zone", self.Balance.Zone)
	end
	if fell and not self.Finished then
		self:Crash("balance")
		return
	end

	-- carve roll: board on its edge, body lies into the arc (less at a crawl, flat in the air)
	local u = math.clamp(self.Speed / Config.CarveRollSpeedFull, 0, 1)
	local frac = Config.CarveRollMinFrac + (1 - Config.CarveRollMinFrac) * u
	local want = if self.Airborne then 0 else -self.Steer * math.rad(Config.CarveRollMaxDeg) * frac
	self.Roll += (want - self.Roll) * lerpRate(Config.CarveRollRate, dt)

	self.Distance = self.Track:Progress(self.Pos)
	self.Root.CFrame = self:BoardCFrame() * CFrame.new(0, self.RootHeight, 0)
	self.Root.AssemblyLinearVelocity = self.Vel
	self.Root.AssemblyAngularVelocity = Vector3.zero
end

return Controller
