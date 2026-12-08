--!strict
-- GroundStep (v3 physics, moved out of Controller in v4): one sub-step on the snow. Edge θ → carve (as far as the
-- edge grip holds) + pivot / brake / spin; slope pull, base/edge friction, sideways slide killed by the edge (that
-- push is the turn force), skid braking, hockey stop, finish glide, anti-softlock; body + failure meters (Edge);
-- walls; ground follow; take-off (lip / crest) → AirStep. v4: a Box / Rail under the bike from the snow → lock on.
-- `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local Edge = require(script.Parent.Edge)
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)
local Steering = require(script.Parent.Steering)
local Contacts = require(script.Parent.Contacts)
local Grind = require(script.Parent.Grind)
local AirStep = require(script.Parent.AirStep)
local Util = require(script.Parent.Util)
local BikeGround = require(script.Parent.BikeGround)

local flatten, safeUnit, sgn, yaw, lerpRate = Util.flatten, Util.safeUnit, Util.sgn, Util.yaw, Util.lerpRate

local GroundStep = {}

-- Edge, yaw, along/sideways speed. Returns the lateral force (right of travel) for the body.
local function carveAndSpeed(c: any, dt: number): number
	local n = c.Up
	local right = c:BikeRight()
	local tgt, hold = Steering.EdgeTarget(c, right)
	local toeTarget = tgt * c.Stance > 0
	local rateMul = (if toeTarget then Config.ToeRateMul else Config.HeelRateMul)
		* (if c.Dir < 0 then Config.SwitchEdgeRateMul else 1)
	c.Edge:MoveEdge(dt, tgt, rateMul, hold)
	local theta = c.Edge.Theta
	local toe = theta * c.Stance > 0
	local gripMul = (if c.Ice then Config.IceGripMul else 1) * (if c.Braking then Config.BrakeGripMul else 1)
		* (if c.Spin > 0 then Config.SpinGripMul else 1)
	local cap = c.Edge:Capacity(theta, gripMul)
	local eng = Edge.Engage(theta)

	-- yaw: the edge carves its arc (as far as its grip holds) + pivot / brake / spin
	local L = c.Nose * c.Dir
	local fw = math.max(c.Vel:Dot(L), 0)
	local carve = sgn(theta * c.Dir) * Edge.Curvature(theta, toe) * fw
	local demand = math.abs(carve) * fw
	if demand > cap then
		carve *= cap / demand
	end
	c.YawRate = Steering.YawRate(c, dt, carve, fw)
	c.Nose = yaw(c.Nose, n, c.YawRate * dt)
	L = c.Nose * c.Dir
	local rl = L:Cross(n)
	c.Heading = L

	-- velocity in the leading frame: along (fw) and sideways (wl)
	fw = c.Vel:Dot(L)
	local wl = c.Vel:Dot(rl)
	local g = Vector3.new(0, -1, 0) + n * n.Y -- slope pull, |g| = sin(slope)
	local lean = c.Balance.Lean
	local fwdW, backW = math.clamp(lean, 0, 1), math.clamp(-lean, 0, 1)
	local tuckSpd = if Config.AutoTuckSpeed then 1 else c.Tuck -- Daniil 11.11: быстрая езда всегда, без Shift
	local maxS = c.Stats.MaxSpeed * Config.MaxSpeedMul * (1 + (Config.TuckMaxSpeedMul - 1) * tuckSpd)
		* (1 + Config.LeanFwdMaxSpeed * fwdW) * (1 - Config.LeanBackMaxSpeed * backW)
		* (1 + (Trick.BoostMaxSpeedMul - 1) * c.Boost)
	local pull = Config.SlopeAccel * g:Dot(L)
	if pull > 0 then
		pull *= (1 + (Config.TuckAccelMul - 1) * tuckSpd) * (1 + Config.LeanFwdAccel * fwdW)
			* math.max(0, 1 - (math.max(fw, 0) / maxS) ^ 2)
	end
	-- v5 Boost (Hype): a straight push along the leading end, fading at the boosted top speed
	if c.Boost > 0.01 and fw >= 0 then
		pull += Trick.BoostAccel * c.Boost * math.max(0, 1 - (fw / maxS) ^ 2)
	end
	local friction = (if c.Ice then Config.IceFriction elseif c.Rock then Config.RockFriction else Config.SnowFriction)
		* (1 + Config.EdgeDragMul * eng) * (1 - Config.LeanFwdDrag * fwdW)
	fw += (pull - friction * sgn(fw) - Config.LeanBackBrake * backW * sgn(fw)) * dt
	wl += Config.SlopeAccel * g:Dot(rl) * dt
	if fw > maxS then
		fw = math.max(maxS, fw - Config.OverSpeedDecay * dt)
	end
	if c.Zone ~= "Green" then
		fw *= 1 - Config.YellowSpeedLoss * dt
	end
	-- the edge (or the flat base) kills the sideways slide as far as its grip holds: that push IS the turn force
	local k = eng * Config.EdgeLatRate + (1 - eng) * Config.BaseLatRate
	local kill = math.min(math.abs(wl) * (1 - math.exp(-k * dt)), cap * dt)
	local force = -sgn(wl) * kill / dt -- right of travel
	wl -= sgn(wl) * kill
	-- sliding sideways plows snow: strong braking (+ spray / scrape)
	local mag = math.sqrt(fw * fw + wl * wl)
	c.Skid = if mag > 1 then math.abs(wl) / mag else 0
	if mag > 0 then
		local f = math.max(0, mag - Config.SkidBrake * c.Skid * dt) / mag
		fw *= f
		wl *= f
	end
	if c.Finished then
		local m = math.sqrt(fw * fw + wl * wl)
		if m > 0 then
			local f = math.max(0, m - Config.FinishBrake * dt) / m
			fw *= f
			wl *= f
		end
	elseif c.Braking then
		if math.sqrt(fw * fw + wl * wl) < Config.StopSpeed then
			if fw ~= 0 or wl ~= 0 then
				c.OnEvent("Stopped", nil)
			end
			fw, wl = 0, 0 -- standing on the uphill edge
		end
	elseif c.Spin <= 0 and c.BrakeOff > Config.BrakeReleaseHold and g:Dot(L) > -0.05 then
		fw = math.max(fw, Config.MinSpeed) -- anti-softlock: the bike never stalls on a flat (leading end downhill)
	end
	fw = math.min(fw, Config.AbsoluteMaxSpeed)
	c.Vel = L * fw + rl * wl
	return force
end

-- v9 crest lift-off (Daniil 20:16 «доска приварена к земле»): the bike stays on the snow only while the snow can
-- hold it — on a convex roll the ground must not fall away faster than a free flight would. Ahead along the travel by
-- d = v·CrestLookTime the flight drops below the tangent line by ½·g⊥·t² (g⊥ = AirGravity · normal.Y); if the snow
-- there lies lower by more than that × CrestMargin + CrestMinGap (and already a quarter of it half-way — a circular
-- roll, not a dip far ahead) the rider leaves the snow with the current velocity (= v²/R > g·cosθ with a margin).
-- Voxel ripple (≈0.2 studs) stays under CrestMinGap: no micro-hops on a plain slope.
local function crestLiftOff(c: any, n: Vector3): boolean
	local v = c.Vel.Magnitude
	if not Config.CrestLiftOff or v < Config.CrestMinSpeed or c.OnRamp or c.Braking then
		return false
	end
	local dir = c.Vel / v
	local d = math.max(v * Config.CrestLookTime, Config.CrestMinLook)
	local t = d / v
	local need = 0.5 * Config.AirGravity * math.max(n.Y, 0) * t * t * Config.CrestMargin + Config.CrestMinGap
	local far = Ground.DropBelow(c.Pos + dir * d, n, 3 + d * 0.6, need + 1)
	if far and far < need then
		return false
	end
	if not far then -- nothing under the far point: a drop — unless the snow rises in the way (a wall / rise ahead)
		local block = workspace:Raycast(c.Pos + n * 1.2, dir * d, Ground.Params())
		if block then
			return false
		end
	end
	local near = Ground.DropBelow(c.Pos + dir * (d * 0.5), n, 3 + d * 0.3, need)
	return near == nil or near >= need * 0.25
end

function GroundStep.Step(c: any, dt: number)
	local n = c.Up
	local bike = Config.BikeMode
	local force = if bike then BikeGround.Ride(c, dt) else carveAndSpeed(c, dt)
	-- slid backwards (not a spin): the tail leads now → switch (bike v1: never)
	local speed = c.Vel.Magnitude
	if not bike and c.Spin <= 0 and not c.Braking and speed > 4 and c.Vel:Dot(c.Heading) < -0.5 * speed then
		c.Dir = -c.Dir
		c.Heading = c.Nose * c.Dir
		c.OnEvent("Switch", c.Dir < 0)
	end

	-- body + failure meters
	local free = c.Spin > 0 or c.Braking
	if not bike then
		c.Edge:BodyStep(dt, force * c.Dir, c.Edge.Target * c.Stance > 0, free)
	end
	if not c.Finished and not bike then -- bike v1: no edge catch / washout (GDD §4.2 «езда прощающая»)
		local lost = c.Edge:Meters(dt, {
			speed = speed,
			skid = c.Skid,
			slideSide = sgn(c.Vel:Dot(c:BikeRight())),
			switch = c.Dir < 0,
			free = free,
		})
		if lost and c.Time < Config.StartMeterGrace then
			-- drop-in grace: the meters warn but never finish
			c.Edge.Catch, c.Edge.Wash = math.min(c.Edge.Catch, 0.9), math.min(c.Edge.Wash, 0.9)
			lost = nil
		end
		if lost then
			c:Crash(lost)
			return
		end
	end

	local wall = Ground.Wall(c.Pos, n, c.Vel * dt, if Config.WallRideEnabled then Config.WallRideMaxUp else nil)
	if wall then
		Contacts.HandleWall(c, wall)
		if c.Crashed or c.Wall then
			return -- v6: rode onto a wall (Ride/Wall)
		end
	end
	local newPos = c.Pos + c.Vel * dt
	if crestLiftOff(c, n) then -- v9: the ground falls away faster than a flight: fly off with the current velocity
		c.Pos = newPos
		AirStep.Begin(c, {})
		return
	end
	local reach = if c.OnRamp then Config.RampSnapDist else Config.SnapDist
	local hit = Ground.Probe(newPos, c.Heading, n, reach)
	if hit and Grind.IsRail(hit.Part) then
		c.Pos = newPos
		local ok, k = Grind.Check(c, hit.Part, false)
		if ok then
			Grind.Enter(c, hit.Part, k)
			return
		end
		-- not along it: a box is just ground; a rail is seen through (never ridden up onto sideways)
		local _, box = Grind.IsRail(hit.Part)
		if not box then
			hit = Ground.Probe(newPos, c.Heading, n, reach, hit.Part)
		end
	end
	if not hit then
		local ramp = c.OnRamp
		if ramp then
			local rp = c.RampPart
			local size = rp and (rp:GetAttribute("Size") or (rp.Parent and rp.Parent:GetAttribute("Size")))
			c.Vel += n * (Config.RampPop + (Config.RampSizePop[size] or 0))
		end
		c.Pos = newPos
		AirStep.Begin(c, { ramp = ramp })
		return
	end
	if Track.Has(hit.Part, "Obstacle") or (hit.Rock and c.Speed >= Config.RockCrashSpeed) then
		c:Crash("obstacle") -- v5: Terrain rock hit fast = an obstacle
		return
	end
	c.Pos = hit.Pos
	local follow = if hit.Terrain then Config.TerrainNormalFollow else Config.NormalFollow
	c.Up = safeUnit(n:Lerp(hit.Normal, lerpRate(follow, dt)), hit.Normal)
	-- keep the speed over seams and slope changes: re-project onto the new plane, same magnitude
	local m = c.Vel.Magnitude
	c.Nose = safeUnit(flatten(c.Nose, c.Up), c.Nose)
	c.Heading = c.Nose * c.Dir
	c.Vel = safeUnit(flatten(c.Vel, c.Up), c.Heading) * m
	c.Ice, c.OnRamp = hit.Ice, hit.Ramp
	c.Rock = hit.Rock == true
	c.RampPart = if hit.Ramp then hit.Part else nil
end

return GroundStep
