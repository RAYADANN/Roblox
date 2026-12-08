--!strict
-- Wall (v6, Daniil 14:45 «стенки = трамплины: врезаешься — весь кайф пропадает; хоть по всей карте летать»).
-- Any steep surface that is not an Obstacle (Terrain canyon / gully walls, steep banks, kerbs, untagged Parts) met
-- at speed behaves like a quarterpipe:
--   Enter  — the speed turns along the surface: the glancing part stays, the part going INTO the wall is sent up it
--            (WallUpBias), a little is lost head-on (WallKeep…HeadOn); the bike snaps onto the wall by its normal
--            (the rendered rider blends onto it — Controller.VisUp, the camera never sees a snap).
--   Step   — rides the wall: gravity along it (the arc of a wall ride), light friction, the bike turns with the
--            motion, the normal is followed from the 5-ray probe (curved Terrain), corners ahead re-enter.
--   Launch — at the lip (no wall under the bike), at the apex (climb speed gone after climbing) or after
--            WallMaxTime: momentum + a kick off the wall (+ up) → AirStep (a real jump: tricks armed).
--            Back onto gentle ground (normal.Y ≥ WallExitUp) → GroundStep again, no air.
-- Flown into from the air: the air is judged softly and paid (Landing.WallTouch) — never a crash, only an
-- unfinished Uber. Crashes stay only for Obstacles and really bad landings.
-- State c.Wall = { T, Climbed, Entry }. Events: "WallEnter"(speed), "WallLaunch"{time, reason}, "WallExit".
-- `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)
local Landing = require(script.Parent.Landing)
local Util = require(script.Parent.Util)

local flatten, safeUnit, lerpRate = Util.flatten, Util.safeUnit, Util.lerpRate
local UP = Util.UP

local Wall = {}

export type State = { T: number, Climbed: boolean, Entry: number }

-- Up the wall (in its plane); a floor-like normal has no "up" → nil.
local function upAlong(n: Vector3): Vector3?
	local u = UP - n * n.Y
	return if u.Magnitude > 0.05 then u.Unit else nil
end

-- Can this hit become a wall ride? (Obstacles and service tags are filtered by Contacts.HandleWall before.)
function Wall.CanEnter(c: any, r: RaycastResult): boolean
	if not Config.WallRideEnabled then
		return false
	end
	local n = r.Normal
	if n.Y < Config.WallMinNormalY or n.Y >= Config.WallRideMaxUp then
		return false -- a ceiling, or plain ground
	end
	local v = c.Vel
	if v.Magnitude < Config.WallRideMinSpeed or -v:Dot(n) < Config.WallMinInto then
		return false
	end
	if not c.Airborne then
		-- on the snow / on a wall: it must really turn the surface (voxel ripple ahead is not a wall)
		if math.deg(math.acos(math.clamp(n:Dot(c.Up), -1, 1))) < Config.WallEnterTurnDeg then
			return false
		end
	end
	if n.Y >= Config.WallMaxUp then
		-- steep bank but not a wall: only when it rises across the travel (a downhill landing slope is ground)
		local vh, nh = Vector3.new(v.X, 0, v.Z), Vector3.new(n.X, 0, n.Z)
		if vh:Dot(nh) >= 0 then
			return false
		end
	end
	return true
end

function Wall.Enter(c: any, r: RaycastResult)
	local n = r.Normal
	local fromAir = c.Airborne
	if fromAir and not Landing.WallTouch(c) then
		return -- an unfinished Uber hit the wall: crash
	end
	local v = c.Vel
	local speed = v.Magnitude
	local into = math.max(0, -v:Dot(n))
	local headOn = math.clamp(into / math.max(speed, 1e-3), 0, 1)
	local up = upAlong(n) or safeUnit(flatten(c.Heading, n), c.Heading)
	local dir = safeUnit(flatten(v, n) + up * into * Config.WallUpBias, up)
	local keep = Config.WallKeep + (Config.WallKeepHeadOn - Config.WallKeep) * headOn
	local nv = dir * speed * keep
	local climb = nv:Dot(up)
	if climb > Config.WallMaxClimb then
		nv -= up * (climb - Config.WallMaxClimb)
	end
	c.Vel = nv
	c.Pos = r.Position
	c.Up = n
	c.Airborne, c.Air, c.AirTime = false, nil, 0
	c.OnRamp, c.Braking, c.Spin = false, false, 0
	c.Heading = safeUnit(nv, c.Heading)
	c.Nose = c.Heading * c.Dir
	c.Wall = { T = 0, Climbed = nv:Dot(up) > Config.WallStallSpeed, Entry = speed } :: State
	c.OnEvent("WallEnter", speed)
end

function Wall.Launch(c: any, reason: string)
	local w = c.Wall :: State
	local n = c.Up
	-- coder-ride v3: on the bike no free push off the wall (Bike* = 0 by default): the launch keeps its own speed
	local bike = Config.BikeMode
	local kick = if reason == "lip" then (if bike then Config.BikeWallLipKickUp else Config.WallLipKickUp)
		else (if bike then Config.BikeWallKickUp else Config.WallKickUp)
	c.Vel += n * (if bike then Config.BikeWallPushOff else Config.WallPushOff) + UP * kick
	c.Wall = nil
	c.OnEvent("WallLaunch", { time = w.T, reason = reason })
	c:BeginAir({ wall = true })
end

local function exit(c: any)
	c.Wall = nil
	-- level the motion onto the ground plane, same magnitude (GroundStep picks it up next sub-step)
	local m = c.Vel.Magnitude
	c.Heading = safeUnit(flatten(c.Heading, c.Up), c.Heading)
	c.Nose = c.Heading * c.Dir
	c.Vel = safeUnit(flatten(c.Vel, c.Up), c.Heading) * m
	c.OnEvent("WallExit", nil)
end

function Wall.Step(c: any, dt: number)
	local w = c.Wall :: State
	w.T += dt
	c.Edge:AirStep(dt, 0)
	local n = c.Up
	-- gravity along the wall + light friction
	local g = Vector3.new(0, -Config.AirGravity * Config.WallGravityMul, 0)
	local v = c.Vel + (g - n * g:Dot(n)) * dt
	local sp = math.max(0, v.Magnitude - Config.WallFriction * dt)
	v = safeUnit(v, c.Heading) * sp
	c.Vel = v
	if sp > 3 then -- the bike turns with the motion
		local h = safeUnit(c.Heading:Lerp(v.Unit, lerpRate(Config.WallNoseFollow, dt)), v.Unit)
		c.Heading = safeUnit(flatten(h, n), h)
		c.Nose = c.Heading * c.Dir
	end
	c.YawRate = 0
	-- apex / stall / too long → launch (a wall ride that dropped without climbing just rides to the lip / ground)
	local up = upAlong(n)
	local climb = if up then v:Dot(up) else 0
	if up and climb > Config.WallStallSpeed then
		w.Climbed = true
	end
	-- near-vertical wall met at a glance (little climb): a short wall ride, then the bounce up
	local bounce = not w.Climbed and n.Y < Config.WallBounceMaxUp and w.T > Config.WallBounceTime
	if (w.Climbed and climb <= Config.WallStallSpeed) or bounce or w.T > Config.WallMaxTime
		or sp < Config.WallStallSpeed then
		Wall.Launch(c, "stall")
		return
	end
	-- a new wall ahead (corner / steeper curve): ride onto it; the floor ahead (riding down the wall): back on it
	local ahead = Ground.Wall(c.Pos, n, v * dt, 2)
	if ahead then
		if Track.Has(ahead.Instance, "Obstacle") then
			c:Crash("obstacle")
			return
		end
		if Wall.CanEnter(c, ahead) then
			Wall.Enter(c, ahead)
			return
		end
		if ahead.Normal.Y >= Config.WallExitUp and -v:Dot(ahead.Normal) > 0 then
			c.Pos, c.Up = ahead.Position, ahead.Normal
			exit(c)
			c.OnEvent("Land", -v:Dot(ahead.Normal))
			return
		end
	end
	-- move and stick to the surface (its normal from the probe: curved Terrain)
	local newPos = c.Pos + v * dt
	local hit = Ground.Probe(newPos, c.Heading, n, Config.WallSnapDist, nil, true)
	if not hit then
		c.Pos = newPos
		Wall.Launch(c, "lip")
		return
	end
	if Track.Has(hit.Part, "Obstacle") then
		c:Crash("obstacle")
		return
	end
	c.Pos = hit.Pos
	c.Up = safeUnit(n:Lerp(hit.Normal, lerpRate(Config.WallNormalFollow, dt)), hit.Normal)
	-- remove the speed into the (new) surface only, keep the magnitude (a rounder curve = no loss)
	c.Vel = safeUnit(flatten(v, c.Up), c.Heading) * sp
	c.Ice, c.Rock = hit.Ice, hit.Rock == true
	if c.Up.Y >= Config.WallExitUp then
		exit(c)
	end
end

return Wall
