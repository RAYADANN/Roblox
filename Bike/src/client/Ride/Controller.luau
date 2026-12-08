--!strict
-- Controller (v3 core, v4 split + tricks): the kinematic state of the rider on the client (network owner), written
-- into the HumanoidRootPart every frame (PlatformStand; bike welded to HRP). State: contact point, slope normal,
-- bike NOSE, velocity (slip angle between them), Dir (+1 nose first / −1 switch), stance (+1 Regular / −1 Goofy),
-- edge θ and body φ (Edge), fore/aft weight (Balance), v4: Air (spins/flips/grabs/Uber), Grind (rail), ollie charge,
-- Boost. Each frame is cut into sub-steps of ≤ MaxStepTravel studs; each sub-step is one of:
--   GroundStep (snow: carve, brake, switch 180, take-off) · AirStep (flight, tricks) · Grind.Step (rail/box) ·
--   v6 Wall.Step (a steep surface ridden as a quarterpipe → launch)
-- followed by Contacts.Step (tagged elements). Landings are judged in Landing. Logic only: everything the player
-- should feel goes out through self.OnEvent(kind, value). Events: "Boost", "Bump", "Soft", "Wall", "Takeoff"(ramp),
-- "Pop"(charge), "Land"(impact), "LandClean", "LandBad", "Landed"{quality, air}, "Zone", "Finish", "Crash"(reason),
-- "Switch", "EdgeChange", "BrakeStart", "Stopped", "SpinStart", "Grab"(name), "UberStart"(name), "GrindStart",
-- "GrindEnd", "RailBounce", "Pickup".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local Trick = require(Shared:WaitForChild("TrickConfig"))
local Balance = require(script.Parent.Balance)
local Edge = require(script.Parent.Edge)
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)
local Steering = require(script.Parent.Steering)
local GroundStep = require(script.Parent.GroundStep)
local Manual = require(script.Parent.Manual)
local AirStep = require(script.Parent.AirStep)
local Grind = require(script.Parent.Grind)
local Contacts = require(script.Parent.Contacts)
local Wall = require(script.Parent.Wall)
local Util = require(script.Parent.Util)
local BikeGround = require(script.Parent.BikeGround)

local flatten, safeUnit, sgn, lerpRate, ramp = Util.flatten, Util.safeUnit, Util.sgn, Util.lerpRate, Util.ramp
local UP = Util.UP

export type Stats = { MaxSpeed: number, Stability: number, Grip: number }
export type Input = {
	edge: number, -- −1..1, + = right of travel (A/D, stick X); in the air = spin
	weight: number, -- −1..1, + = toward the leading end (W/S, stick Y); in the air = flip
	tuck: boolean, -- Grab/Tuck held: tuck on the snow, grab in the air
	brake: boolean,
	switch: boolean, -- pressed this frame
	digital: boolean, -- edge from keys (ramped) vs analog (direct)
	sens: number?, -- Setting_TiltSensitivity: × key ramp speed
	jump: boolean?, -- v4: held (press/release = ollie)
	grab: boolean?, -- v4: held (same button as tuck on PC/pad)
	boost: boolean?, -- v5: held
}

local Controller = {}
Controller.__index = Controller

export type Controller = any -- the state table below (sub-modules take it as `c`)

local NEUTRAL: Input = { edge = 0, weight = 0, tuck = false, brake = false, switch = false, digital = false }

function Controller.new(root: BasePart, rootHeight: number, start: CFrame, stats: Stats, track: Track.Track,
	stance: number?, initialVelocity: Vector3?): Controller
	local self = setmetatable({}, Controller) :: any
	self.Root, self.RootHeight, self.Stats, self.Track = root, rootHeight, stats, track
	self.Balance = Balance.new(stats.Stability)
	self.Edge = Edge.new(stats.Grip)
	self.Zone, self.Danger, self.CrashType = "Green", 0, ""
	-- drop-in (v4): start with the walking velocity, along it; otherwise the gate push-off along the gate
	local flatV = if initialVelocity then Vector3.new(initialVelocity.X, 0, initialVelocity.Z) else Vector3.zero
	local look = safeUnit(Vector3.new(start.LookVector.X, 0, start.LookVector.Z), Vector3.new(0, 0, -1))
	if flatV.Magnitude > 2 then
		look = flatV.Unit
	end
	local hit = Ground.Probe(start.Position, look, UP, 60)
	self.Pos = hit and hit.Pos or start.Position
	self.Up = hit and hit.Normal or UP
	self.Nose = safeUnit(flatten(look, self.Up), look)
	self.Heading = self.Nose
	local speed = if initialVelocity then math.max(initialVelocity.Magnitude, Config.DropInMinSpeed) else Config.StartSpeed
	if Config.BikeMode and Config.BikeStandStart then
		speed = 0 -- coder-ride v3 (Daniil 13.11): no push-off, the bike stands until W (the drop-in velocity only aims it)
	end
	self.Vel = self.Nose * speed
	self.Speed = speed
	self.Dir, self.Stance = 1, if stance == -1 then -1 else 1
	self.Accel, self.EdgeIn, self.Steer, self.Weight, self.Tuck = 0, 0, 0, 0, 0
	self.Braking, self.Brake, self.BrakeSign, self.BrakeOff = false, 0, 0, 99
	self.Spin, self.SpinSign, self.Skid, self.YawRate, self.Roll, self.Pitch = 0, 1, 0, 0, 0, 0
	self.EdgeName = "Flat"
	self.Airborne, self.AirTime, self.Air, self.LastAir = false, 0, nil, nil
	self.Grind, self.GrindIgnore = nil, {}
	self.Wall = nil -- v6: Ride/Wall state while riding a wall
	self.VisUp = self.Up -- v6: rendered surface normal (blends onto a wall; the physics snaps)
	self.Charge, self.JumpHeld, self.JumpUsed = 0, false, false
	self.Wind, self.WindSign, self.BoostHeld = 0, 0, false -- v5: spin wind-up (A/D while charging / on a kicker)
	self.Boost, self.Boosting, self.BoostAllowed, self.UberReady = 0, false, false, false
	self.UberQueue = 0 -- v7: buffered Uber press (s left)
	self.AirGravityMul, self.Forgive = 1, false -- tutorial v2: Ride.SetAssist (× air gravity, landings always CLEAN)
	self.LastInput = NEUTRAL
	self.OnRamp, self.Ice, self.Rock = false, hit ~= nil and hit.Ice, hit ~= nil and hit.Rock == true
	self.Finished, self.Crashed, self.CrashReason = false, false, ""
	self.Time, self.Distance, self.MaxSpeed = 0, 0, speed
	self.Inside, self.WasInside, self.BumpAt = {}, {}, {}
	self.OnEvent = function() end
	-- bike v1 (GDD §4.2): pedals 0..1, frame lean into the turn (°), wheel fit (render), half wheelbase (Ride sets it
	-- from the rig)
	self.Pedal, self.BikeLean, self.WheelUp, self.WheelLift = 0, 0, self.Up, 0
	self.StartHold = Config.BikeMode and Config.BikeHoldUntilPedal == true -- v3: held still until the first W
	self.HalfBase = Config.BikeHalfBaseDefault
	if not hit then
		warn("[Ride.Controller] no ground under the start — starting in the air")
		AirStep.Begin(self, {})
	end
	return self
end

function Controller.Disturb(self: Controller): number
	return Balance.Disturb(self.Speed, self.Tuck)
end

function Controller.IsSwitch(self: Controller): boolean
	return self.Dir < 0
end

function Controller.BikeRight(self: Controller): Vector3
	return self.Nose:Cross(self.Up)
end

-- Body inclination toward the right of travel, ° (camera, EdgeLean attribute).
function Controller.LeanRight(self: Controller): number
	return self.Edge.Phi * self.Dir
end

-- Starts the flight (Grind uses it to leave a rail without a require cycle).
function Controller.BeginAir(self: Controller, opts: AirStep.BeginOpts)
	AirStep.Begin(self, opts)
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
	if not t and (reason == "edge" or reason == "rail") then
		t = if self.Edge.CatchSide * self.Stance > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
	end
	if not t and (reason == "balance" or reason == "landing") then
		t = if self.Balance.Lean >= 0 then "OverNose" else "OnBack"
	end
	self.Crashed, self.CrashReason, self.CrashType = true, reason, t or "Generic"
	self.OnEvent("Crash", reason)
end

-- Body velocity + spin for the ragdoll so the tumble matches the cause (GDD §4-bis «Падение v2»). In the air the
-- spin/flip in progress carries on into the tumble.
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
		local edgeDir = self:BikeRight() * self.Edge.CatchSide -- toward the caught edge = where the body is thrown
		local heel = t == "EdgeCatchHeel"
		local spin = if heel then Config.CatchSpinHeel else Config.CatchSpinToe
		w = up:Cross(edgeDir) * spin - rl * Config.CatchTravelSpin
		v = self.Vel * Config.CatchVelKeep + edgeDir * Config.CatchThrow
			+ UP * (if heel then Config.CatchHopHeel else Config.CatchHopToe)
	elseif t == "Washout" then
		local fall = self:BikeRight() * sgn(self.Edge.Phi) -- inside of the arc
		v += -fall * Config.CrashWashSlide
		w = up:Cross(fall) * Config.CrashSpinWash
	elseif t == "Impact" then
		w = -rl * Config.CrashImpactSpin
	end
	local a = self.Air
	if a then
		w += AirStep.FlipAxis(self) * a.FlipVel * Config.CrashAirSpinKeep + UP * a.SpinVel * Config.CrashAirSpinKeep
	end
	return v, w
end

-- Render frame: Regular = model nose (−X) on the physical nose, rider faces bike-right (toe). Goofy = the model is
-- turned 180° (twin bike): right foot on the physical nose, rider faces bike-left (his toe edge). In the air the
-- flip turns the whole rider about the centre of mass.
function Controller.BikeCFrame(self: Controller): CFrame
	if Config.BikeMode then
		return Controller.BicycleCFrame(self)
	end
	local n, nose = self.Up, self.Nose
	local x = if self.Stance > 0 then -nose else nose
	local base = CFrame.fromMatrix(Vector3.zero, x, n)
	local lift = Config.BikeHalfWidth * math.abs(math.sin(self.Roll))
		+ Config.BikeLength / 2 * math.abs(math.sin(self.Pitch)) + Config.BikeThickness
	local rot = CFrame.fromAxisAngle(nose, self.Roll) * CFrame.fromAxisAngle(nose:Cross(n), -self.Pitch * self.Dir)
	local cf = CFrame.new(self.Pos + n * lift) * rot * base
	local a = self.Air
	if a and math.abs(a.Flip) > 1e-4 then
		local com = self.Pos + n * Trick.ComHeight
		cf = CFrame.new(com) * CFrame.fromAxisAngle(AirStep.FlipAxis(self), a.Flip) * CFrame.new(-com) * cf
	end
	return cf
end

-- bike v1: bike frame (ground between the wheels, LookVector = front). The wheel fit pitches it (both wheels on the
-- ground), the lean rolls it about the contact line, an air flip turns it about the centre of mass.
function Controller.BicycleCFrame(self: Controller): CFrame
	local n = self.WheelUp
	local nose = safeUnit(self.Nose - n * self.Nose:Dot(n), self.Nose)
	local right = nose:Cross(n)
	local base = CFrame.fromMatrix(Vector3.zero, right, n)
	local cf = CFrame.new(self.Pos + self.Up * self.WheelLift) * CFrame.fromAxisAngle(nose, math.rad(self.BikeLean)) * base
	local a = self.Air
	if a and math.abs(a.Flip) > 1e-4 then
		local com = self.Pos + self.Up * Trick.ComHeight
		cf = CFrame.new(com) * CFrame.fromAxisAngle(AirStep.FlipAxis(self), a.Flip) * CFrame.new(-com) * cf
	end
	return cf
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
	local g = Grind.Balance(self)
	return math.max(self.Balance:YellowLevel(), e, if g then math.clamp(math.abs(g) * 1.4 - 0.4, 0, 1) else 0)
end

-- ── input that is not physics: jump (ollie / Uber), brake, switch, boost ───────────────────────────────
local function actions(self: Controller, inp: Input, dt: number)
	local grounded = not self.Airborne and self.Grind == nil
	local onSnow = grounded and self.Wall == nil -- v6: on a wall only jump / tricks
	if inp.jump then
		if not self.JumpHeld then
			self.JumpHeld = true
			if self.Airborne and self.UberReady and AirStep.StartUber(self, inp) then
				self.JumpUsed = true
			end
		end
		self.Charge = math.min(1, self.Charge + dt / Trick.OllieChargeTime)
	elseif self.JumpHeld then
		self.JumpHeld = false
		if not self.JumpUsed then
			AirStep.Pop(self, self.Charge)
		end
		self.JumpUsed, self.Charge = false, 0
	end
	-- v5 Uber by BOOST in the air (GDD §3-ter: E = Boost on the snow / Uber in the air)
	local boostPress = inp.boost == true and not self.BoostHeld
	self.BoostHeld = inp.boost == true
	-- v7 (Daniil 16:35 «Uber слишком редкие»): a press a moment early (on the kicker, before the coyote time) is
	-- buffered for UberBuffer s and fires as soon as the Uber can start
	if boostPress and self.UberReady then
		self.UberQueue = Trick.UberBuffer
	end
	if (self.UberQueue or 0) > 0 then
		self.UberQueue -= dt
		if self.Airborne and AirStep.StartUber(self, inp) then
			self.UberQueue = 0
		end
	end
	-- v5 wind-up: A/D held while charging the ollie or riding up a kicker → the shoulders wind against the spin
	local winding = onSnow and math.abs(inp.edge) > 0.3 and (self.JumpHeld or self.OnRamp)
	if winding then
		self.WindSign = sgn(inp.edge)
		self.Wind = math.min(1, self.Wind + dt / Trick.PrewindTime)
	elseif grounded then
		self.Wind = math.max(0, self.Wind - dt / 0.2)
	end
	local brakeIn = inp.brake or (Config.BikeMode and inp.weight < -Config.BrakeInputFrom)
	local braking = brakeIn and onSnow and self.Spin <= 0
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
	if inp.switch and onSnow and not Config.BikeMode then -- bike v1: no switch (GDD §4.2)
		Steering.StartSpin(self)
	end
	local boosting = inp.boost == true and self.BoostAllowed and onSnow and not braking and not self.Finished
	if boosting ~= self.Boosting then
		self.Boosting = boosting
		self.OnEvent("BoostToggle", boosting)
	end
	self.Boost += ((boosting and 1 or 0) - self.Boost) * lerpRate(10, dt)
end

-- ── frame ──────────────────────────────────────────────────────────────────────────────────────────────
function Controller.Step(self: Controller, rawDt: number, inp: Input)
	if self.Crashed then
		return
	end
	local dt = math.min(rawDt, Config.MaxStepDt)
	self.Time += dt
	if self.Finished then
		inp = NEUTRAL
	end
	self.LastInput = inp
	local grounded = not self.Airborne and self.Grind == nil
	-- v10: a micro-air (Ride/MicroAir) is the snow for the body: W/S lean, Shift tucks, the balance keeps working
	local micro = self.Airborne and self.Air ~= nil and self.Air.Micro == true
	local snowLike = grounded or micro
	Steering.SmoothEdgeInput(self, inp, dt)
	self.Weight = if snowLike and not Config.BikeMode then inp.weight else 0
	if Config.BikeMode then -- W = pedals on the ground (not while braking), smoothed
		local want = if grounded and self.Wall == nil and not self.Finished
			then ramp(inp.weight, Config.PedalInputFrom, 1) else 0
		self.Pedal += (want - self.Pedal) * lerpRate(Config.PedalFollow, dt)
	end
	-- bike v2: no tuck on a bicycle — TRICK on the ground is the manual (Ride/Manual)
	local tuckIn = snowLike and inp.tuck and not Config.BikeMode
	self.Tuck += ((if tuckIn then 1 else 0) - self.Tuck) * lerpRate(Config.TuckBlend, dt)
	actions(self, inp, dt)
	if Config.BikeMode then
		Manual.Step(self, dt, inp, grounded and self.Wall == nil)
	end
	self.Balance.Stability = self.Stats.Stability * (if self.Dir < 0 then Config.SwitchStabilityMul else 1)
	local before = self.Speed
	local airInp = { edge = inp.edge, weight = inp.weight, grab = inp.grab or inp.tuck, brake = inp.brake }

	-- sub-steps: at 200+ studs/s one frame is several studs — never skip a seam, ramp lip, rail or thin booster
	local steps = math.clamp(math.ceil(self.Vel.Magnitude * dt / Config.MaxStepTravel), 1, Config.MaxSubSteps)
	local sdt = dt / steps
	for _ = 1, steps do
		if self.Grind then
			Grind.Step(self, sdt, inp)
		elseif self.Airborne then
			AirStep.Step(self, sdt, airInp)
		elseif self.Wall then
			Wall.Step(self, sdt)
		else
			GroundStep.Step(self, sdt)
		end
		if self.Crashed then
			return
		end
		Contacts.Step(self, sdt)
		if self.Crashed then
			return
		end
	end

	if self.Manual and self.Vel.Magnitude > 1 then -- bike v2: the back wheel alone rolls a bit slower
		local v = self.Vel.Magnitude
		self.Vel *= math.max(v - Manual.Drag(self) * dt, 0) / v
	end
	self.Speed = self.Vel.Magnitude
	self.Accel += ((self.Speed - before) / dt - self.Accel) * lerpRate(6, dt)
	self.MaxSpeed = math.max(self.MaxSpeed, self.Speed)
	local zoneBefore = self.Zone
	local offSnow = (self.Airborne and not (self.Air ~= nil and self.Air.Micro == true)) or self.Grind ~= nil
		or self.Wall ~= nil
	local fell = false
	if Config.BikeMode then -- bike v1: no fore/aft balance falls (the risk is in tricks and landings)
		local b = self.Balance
		b.Lean, b.LeanVel, b.RedTime, b.Zone = 0, 0, 0, "Green"
		local e = self.Edge
		e.Catch, e.Wash, e.Pre = 0, 0, 0
	else fell = self.Balance:Step(dt, {
		input = self.Weight, speed = self.Speed, steer = math.abs(self.Edge.Theta) / Config.EdgeMaxDeg, tuck = self.Tuck,
		airborne = offSnow, ice = self.Ice, time = self.Time,
	}) end
	updateZone(self)
	if self.Zone ~= zoneBefore then
		self.OnEvent("Zone", self.Zone)
	end
	local en = Steering.EdgeName(self)
	if en ~= self.EdgeName then
		self.EdgeName = en
		self.OnEvent("EdgeChange", en)
	end
	if fell and not self.Finished then
		self:Crash("balance")
		return
	end

	if Config.BikeMode then
		local onGround = not self.Airborne and self.Grind == nil and self.Wall == nil
		BikeGround.Lean(self, dt, onGround)
		BikeGround.FitWheels(self, dt, onGround, self.HalfBase)
		self.Edge.Theta, self.Edge.Phi, self.Edge.PhiVel = self.BikeLean, self.BikeLean, 0
		self.Roll, self.Pitch = math.rad(self.BikeLean), 0
	else
		self.Roll = math.rad(self.Edge.Theta)
		self.Pitch = math.rad(Config.BikePitchDeg) * math.clamp(self.Balance.Lean, -1, 1)
	end
	self.Distance = self.Track:Progress(self.Pos)
	-- v6: the rendered rider turns onto a new surface (wall entry / exit) over ~0.1 s instead of snapping
	self.VisUp = safeUnit(self.VisUp:Lerp(self.Up, lerpRate(Config.WallVisualFollow, dt)), self.Up)
	local cf = self:BikeCFrame() * CFrame.new(0, self.RootHeight, 0)
	local dot = self.VisUp:Dot(self.Up)
	if dot < 0.9998 then
		local fix = CFrame.fromRotationBetweenVectors(self.Up, self.VisUp)
		cf = CFrame.new(self.Pos) * fix * CFrame.new(-self.Pos) * cf
	end
	self.Root.CFrame = cf
	self.Root.AssemblyLinearVelocity = self.Vel
	self.Root.AssemblyAngularVelocity = Vector3.zero
end

return Controller
