--!strict
-- MicroAir (v10, Daniil 19:39 «на большой скорости мелкие кочки подбрасывают ~10 см — и начинаются трюки, а хочешь
-- просто рулить»): an unintended take-off (crest / lump / lip without an ollie, kicker, wall or rail) that the
-- ballistic forecast at the lip lands within MicroAirMaxTime and below MicroAirMaxHeight is a micro-air — the snow
-- for the controls: A/D keep carving (the nose and the travel turn like on the snow), W/S lean like on the snow
-- (Balance), no spin / flip / grab / Uber, no trick name, no combo hold, the snow pose and the snow camera; the
-- touch-down is never judged (no crash from a rotation the rider never made) and the board meets the snow below.
-- A micro-air that outgrows the limits in flight (a lump that was a launcher) is promoted to a real air at that
-- moment: tricks unlock, but A/D / W/S held from the carve must be released once first (no accidental spin / flip).
-- State: c.Air.Micro (AirStep.Air). `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Edge = require(script.Parent.Edge)
local Ground = require(script.Parent.Ground)
local Steering = require(script.Parent.Steering)
local Util = require(script.Parent.Util)

local safeUnit, sgn, yaw, lerpRate = Util.safeUnit, Util.sgn, Util.yaw, Util.lerpRate
local UP = Util.UP
local STUDIO = RunService:IsStudio()

local MicroAir = {}

-- Studio-only take-off / landing log (workspace attribute RideAirDebug = true): counts micro vs real airs in a test.
function MicroAir.Log(fmt: string, ...: any)
	if STUDIO and workspace:GetAttribute("RideAirDebug") == true then
		print("[Ride.Air] " .. string.format(fmt, ...))
	end
end

-- Is the rider in a micro-air right now (the controls / pose / camera treat it as the snow)?
function MicroAir.Is(c: any): boolean
	local a = c.Air
	return c.Airborne == true and a ~= nil and a.Micro == true
end

-- Ballistic forecast from the lip with the current velocity (same gravity + apex hang as AirStep). true = it lands
-- within MicroAirMaxTime and never rises MicroAirMaxHeight above the snow under it (along the snow normal).
-- Returns also the forecast time / height for the log. ≤ 2 rays per step (≤ 24 per take-off).
function MicroAir.Predict(c: any): (boolean, number, number)
	local p, v = c.Pos, c.Vel
	local step, maxT, maxH = Config.MicroAirPredictDt, Config.MicroAirMaxTime, Config.MicroAirMaxHeight
	local g = Config.AirGravity
	local t, top = 0, 0
	while t < maxT do
		local hang = Config.HangMul + (1 - Config.HangMul) * math.clamp(math.abs(v.Y) / Config.HangVy, 0, 1)
		v -= Vector3.new(0, g * hang * step, 0)
		local prev = p
		p += v * step
		t += step
		-- the segment first: at speed one step is 4–8 studs and may end deep inside a rising face (a ray from
		-- inside Terrain sees nothing) — crossing the snow on the way = it touches down here
		if workspace:Raycast(prev + UP * 0.3, p - prev, Ground.Params()) then -- +0.3: not the lip it leaves
			return top < maxH, t, top
		end
		local r = workspace:Raycast(p + UP * 0.5, -UP * (0.5 + maxH * 2 + 2), Ground.Params())
		-- no snow within reach below: a drop (or a seam / gap the ray slipped through) — keep forecasting; a real
		-- drop never touches down inside MicroAirMaxTime and ends as a real air below
		if r then
			local gap = p.Y - r.Position.Y
			if gap <= 0 then
				return top < maxH, t, top -- touches down inside the limits
			end
			top = math.max(top, gap * math.max(r.Normal.Y, 0))
			if top >= maxH then
				return false, t, top
			end
		end
	end
	return false, t, top
end

-- One air sub-step of a micro-air: the edge keeps carving (target from the stick as on the snow), the nose and the
-- horizontal travel turn by the carve's yaw rate (× MicroAirSteerMul, capped by the edge grip like on the snow),
-- the board keeps meeting the snow below. No rotation, no grab.
function MicroAir.Step(c: any, a: any, dt: number)
	local right = c:BoardRight()
	local tgt, hold = Steering.EdgeTarget(c, right)
	local toeTarget = tgt * c.Stance > 0
	c.Edge:MoveEdge(dt, tgt, if toeTarget then Config.ToeRateMul else Config.HeelRateMul, hold)
	local theta = c.Edge.Theta
	local toe = theta * c.Stance > 0
	local L = c.Nose * c.Dir
	local fw = math.max(Vector3.new(c.Vel.X, 0, c.Vel.Z):Dot(L), 0)
	local carve = sgn(theta * c.Dir) * Edge.Curvature(theta, toe) * fw
	local cap = c.Edge:Capacity(theta, if c.Ice then Config.IceGripMul else 1)
	local demand = math.abs(carve) * fw
	if demand > cap then
		carve *= cap / demand
	end
	local rate = carve * Config.MicroAirSteerMul
	c.Edge:BodyStep(dt, rate * fw * c.Dir, toe, false)
	-- turn: the nose about the board normal, the travel about world up (vertical speed untouched)
	local ang = rate * dt
	c.Nose = yaw(c.Nose, c.Up, ang)
	local h = Vector3.new(c.Vel.X, 0, c.Vel.Z)
	if h.Magnitude > 1e-3 then
		local hr = h * math.cos(ang) + h:Cross(UP) * math.sin(ang)
		c.Vel = Vector3.new(hr.X, c.Vel.Y, hr.Z)
	end
	c.Heading = c.Nose * c.Dir
	c.YawRate = rate
	-- the board meets the snow below (a lump's far side): lands flush instead of on the lip's angle
	c.Up = safeUnit(c.Up:Lerp(a.LandNormal, lerpRate(Config.MicroAirUpFollow, dt)), UP)
	c.Nose = safeUnit(c.Nose - c.Up * c.Nose:Dot(c.Up), c.Nose)
	c.Heading = c.Nose * c.Dir
end

-- Outgrown in flight? (probe height at 15 Hz along the snow normal, or the time.)
function MicroAir.Outgrown(c: any, a: any): boolean
	return c.AirTime > Config.MicroAirMaxTime or a.Height * math.max(a.LandNormal.Y, 0) > Config.MicroAirMaxHeight
end

-- Micro → real air from now on. Held A/D / W/S / GRAB (the carve) must be released once before they trick.
function MicroAir.Promote(c: any, a: any, inp: any)
	a.Micro = false
	a.SpinTarget = nil
	local edgeHeld, weightHeld = math.abs(inp.edge) > 0.2, math.abs(inp.weight) > 0.3
	a.SpinArmed, a.SpinLock = not edgeHeld, edgeHeld
	a.FlipArmed, a.FlipLock = not weightHeld, weightHeld
	a.GrabArmed = not inp.grab
	MicroAir.Log("promote t=%.2f h=%.1f", c.AirTime, a.Height)
	c.OnEvent("Takeoff", false)
end

return MicroAir
