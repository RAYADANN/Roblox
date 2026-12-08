--!strict
-- BikeGround (coder-ride v1, GDD §4.2): one ground sub-step of the BICYCLE (replaces the snowboard carve of
-- GroundStep when RideConfig.BikeMode). Forgiving by design: no edges, no edge catch, no switch.
--   * Steer (A/D, stick X → c.EdgeIn): the bike turns on an arc of radius R(speed) (tight slow, wide fast);
--     the tyres kill the sideways slide up to their grip (that push = the turn force).
--   * W = pedals (c.Pedal 0..1): push up to PedalMaxSpeed (fades on the way); downhill the slope pull is faster.
--   * v3: no pedals = coasting like a real bike: slope pull − rolling − air drag; stops fully on a flat / rise.
--   * S / brake = brakes (c.Braking): strong deceleration, the rear wheel skids a bit (Skid for sound / dust).
--   * Lean (c.BikeLean, °): the frame leans into the turn ≈ atan(v·ω / g), smoothed (Controller renders it).
-- Also: FitWheels — two rays (front / rear contact) so the frame pitches until both wheels touch (render only).
-- `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local Ground = require(script.Parent.Ground)
local Util = require(script.Parent.Util)

local safeUnit, sgn, yaw, lerpRate, ramp = Util.safeUnit, Util.sgn, Util.yaw, Util.lerpRate, Util.ramp

local BikeGround = {}

-- Turn radius (studs) at this speed.
function BikeGround.Radius(speed: number): number
	local k = ramp(speed, Config.BikeTurnSpeedLo, Config.BikeTurnSpeedHi)
	return Config.BikeTurnRadiusLow + (Config.BikeTurnRadiusHigh - Config.BikeTurnRadiusLow) * k
end

-- Handlebar angle (rad, + = right) for the rendered fork.
function BikeGround.BarAngle(c: any): number
	local k = ramp(c.Speed, Config.BikeTurnSpeedLo, Config.BikeTurnSpeedHi)
	local deg = Config.BikeBarLowDeg + (Config.BikeBarHighDeg - Config.BikeBarLowDeg) * k
	return math.rad(deg) * math.clamp(c.EdgeIn, -1, 1)
end

-- One sub-step on the ground. Returns the sideways force (right of travel), like GroundStep's carve.
function BikeGround.Ride(c: any, dt: number): number
	local n = c.Up
	c.Dir = 1
	local L = c.Nose
	local fw = c.Vel:Dot(L)
	local speed = math.max(fw, 0)
	-- yaw: arc of radius R(v); a crawl still turns a little (walking the bike round)
	local steer = math.clamp(c.EdgeIn, -1, 1)
	local want = steer * math.max(speed / BikeGround.Radius(speed), math.rad(Config.BikeCrawlYawDeg) * math.min(speed / 3, 1))
	want = math.clamp(want, -math.rad(Config.BikeYawMaxDeg), math.rad(Config.BikeYawMaxDeg))
	if c.Braking then
		want *= Config.BikeBrakeTurnMul
	end
	c.YawRate += (want - c.YawRate) * lerpRate(Config.BikeYawFollow, dt)
	c.Nose = yaw(c.Nose, n, c.YawRate * dt)
	L = c.Nose
	c.Heading = L
	local rl = L:Cross(n)
	fw = c.Vel:Dot(L)
	local wl = c.Vel:Dot(rl)
	-- along: slope + pedals + boost − rolling friction − brakes
	local g = Vector3.new(0, -1, 0) + n * n.Y -- slope pull, |g| = sin(slope)
	local maxS = c.Stats.MaxSpeed * Config.MaxSpeedMul * (1 + (Trick.BoostMaxSpeedMul - 1) * c.Boost)
	local pull = Config.SlopeAccel * g:Dot(L)
	if pull > 0 then
		pull *= math.max(0, 1 - (math.max(fw, 0) / maxS) ^ 2)
	end
	if c.Pedal > 0 and not c.Braking then
		local cap = Config.PedalMaxSpeed
		pull += Config.PedalAccel * c.Pedal * math.max(0, 1 - (math.max(fw, 0) / cap) ^ 2)
	end
	if c.Boost > 0.01 and fw >= 0 then
		pull += Trick.BoostAccel * c.Boost * math.max(0, 1 - (fw / maxS) ^ 2)
	end
	-- v3 (Daniil 13.11): resistance (rolling + air) only slows toward 0, never pushes the other way → a real stop
	local friction = if c.Ice then Config.IceFriction elseif c.Rock then Config.RockFriction else Config.BikeRollFriction
	fw += pull * dt
	local resist = (friction + Config.BikeAirDrag * fw * fw) * dt
	fw = if fw > 0 then math.max(0, fw - resist) else math.min(0, fw + resist)
	if c.Braking then
		fw = if fw > 0 then math.max(0, fw - Config.BikeBrakeDecel * dt) else math.min(0, fw + Config.BikeBrakeDecel * dt)
	end
	if fw > maxS then
		fw = math.max(maxS, fw - Config.OverSpeedDecay * dt)
	end
	-- a bike never rolls backwards for long: a stall on a rise holds it (pedal to go on)
	if fw < 0 then
		fw = math.min(0, fw + Config.BikeBackRollBrake * dt)
	end
	-- tyres: kill the sideways slide up to their grip (that push IS the turn force)
	wl += Config.SlopeAccel * g:Dot(rl) * dt
	local grip = Config.BikeLatGrip * c.Stats.Grip * (if c.Ice then Config.IceGripMul else 1)
		* (if c.Braking then Config.BikeBrakeGripMul else 1)
	local kill = math.min(math.abs(wl) * (1 - math.exp(-Config.BikeLatRate * dt)), grip * dt)
	local force = -sgn(wl) * kill / dt
	wl -= sgn(wl) * kill
	local mag = math.sqrt(fw * fw + wl * wl)
	local slide = if mag > 1 then math.abs(wl) / mag else 0
	local brakeSkid = if c.Braking and fw > 4 then Config.BikeBrakeSkid * math.min(fw / 60, 1) else 0
	c.Skid = math.max(slide, brakeSkid)
	if c.Finished then
		if mag > 0 then
			local f = math.max(0, mag - Config.FinishBrake * dt) / mag
			fw *= f
			wl *= f
		end
	elseif c.Braking then
		if mag < Config.StopSpeed then
			if fw ~= 0 or wl ~= 0 then
				c.OnEvent("Stopped", nil)
			end
			fw, wl = 0, 0
		end
	elseif c.StartHold or (c.Pedal < 0.05 and math.abs(fw) < Config.BikeHoldSpeed
		and Config.SlopeAccel * g:Dot(L) <= friction) then
		-- v3: standing still (no snowboard anti-softlock MinSpeed): before the first W, or slow without pedals where
		-- the slope can't beat rolling resistance (flat, uphill) → fully stopped, no endless crawl / side creep
		fw, wl = 0, 0
	end
	if c.StartHold and c.Pedal > 0.05 then
		c.StartHold = false
	end
	fw = math.min(fw, Config.AbsoluteMaxSpeed)
	c.Vel = L * fw + rl * wl
	return force
end

-- Lean into the turn (°, + = right), smoothed. On the ground from the real turn; in the air it levels out.
function BikeGround.Lean(c: any, dt: number, grounded: boolean)
	local target = 0
	if grounded then
		local v = math.max(c.Vel:Dot(c.Nose), 0)
		target = math.deg(math.atan(v * c.YawRate / Config.BikeLeanG))
		target = math.clamp(target, -Config.BikeLeanMaxDeg, Config.BikeLeanMaxDeg)
	end
	local rate = if grounded then Config.BikeLeanFollow else Config.BikeAirLevel
	c.BikeLean += (target - c.BikeLean) * lerpRate(rate, dt)
end

-- Two wheel rays: the rendered frame pitches so both wheels touch (c.WheelUp, c.WheelLift). Render only — the
-- physics keeps its smoothed normal (no new jolts). In the air both ease back.
function BikeGround.FitWheels(c: any, dt: number, grounded: boolean, halfBase: number)
	local up = c.Up
	local wantUp, wantLift = up, 0
	if grounded and c.Wall == nil and c.Grind == nil then
		local fwd = safeUnit(c.Nose - up * c.Nose:Dot(up), c.Nose)
		local lift = Config.RayLift
		local reach = lift + Config.BikeWheelReach
		local params = Ground.Params()
		local front = workspace:Raycast(c.Pos + fwd * halfBase + up * lift, -up * reach, params)
		local rear = workspace:Raycast(c.Pos - fwd * halfBase + up * lift, -up * reach, params)
		if front and rear then
			local d = front.Position - rear.Position
			local right = fwd:Cross(up)
			local u = safeUnit(right:Cross(d), up)
			if u:Dot(up) >= math.cos(math.rad(Config.BikeWheelMaxDeg)) then
				wantUp = u
				wantLift = ((front.Position + rear.Position) / 2 - c.Pos):Dot(up)
				wantLift = math.clamp(wantLift, -Config.BikeWheelReach, Config.BikeWheelReach)
			end
		end
	end
	local k = lerpRate(if grounded then Config.BikeWheelFollow else Config.BikeAirLevel, dt)
	c.WheelUp = safeUnit(c.WheelUp:Lerp(wantUp, k), up)
	c.WheelLift += (wantLift - c.WheelLift) * k
end

return BikeGround
