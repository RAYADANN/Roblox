--!strict
-- Contacts (v3 logic, moved out of Controller in v4): walls, snow banks, and the tagged track elements the rider
-- overlaps (Booster, Bump, Soft, Obstacle, SoftWall, Finish, Pickup) + v4 Rail / Box lock-on. `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Track = require(script.Parent.Track)
local Grind = require(script.Parent.Grind)
local Landing = require(script.Parent.Landing)
local Wall = require(script.Parent.Wall)
local Util = require(script.Parent.Util)

local flatten, safeUnit, sgn, ramp, yaw, angleAbout = Util.flatten, Util.safeUnit, Util.sgn, Util.ramp, Util.yaw, Util.angleAbout

local Contacts = {}

-- The bike turns together with its velocity when something else bends the motion (snow banks, slide along a
-- wall): no fake sideways slip → no edge catch from simply brushing a bank.
function Contacts.TurnNoseWith(c: any, before: Vector3)
	local n = c.Up
	local a, b = flatten(before, n), flatten(c.Vel, n)
	if a.Magnitude < 2 or b.Magnitude < 2 then
		return
	end
	c.Nose = yaw(c.Nose, n, angleAbout(a.Unit, b.Unit, n))
	c.Heading = c.Nose * c.Dir
end

-- Walls are never Rail/Box (v4: crossing a rail at an angle passes through it), nor service volumes. v6: Snow / Ice
-- tagged parts are surfaces — steep ones are ridden as walls (Ride/Wall), not passed through.
local PASS_TAGS = { "Soft", "Booster", "Bump", "Pickup", "Finish", "Ramp", "Rail", "Box", "DropIn" }

function Contacts.HandleWall(c: any, r: RaycastResult)
	local tags = Track.TagsOf(r.Instance)
	if tags.Obstacle then
		c:Crash("obstacle")
		return
	end
	local into = -c.Vel:Dot(r.Normal)
	if tags.SoftWall then
		if into > 0 then
			local before = c.Vel
			c.Vel += r.Normal * into
			Contacts.TurnNoseWith(c, before)
			c.OnEvent("Wall", into)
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
	-- v6 (Daniil 14:45): any steep non-Obstacle surface met at speed = a ramp (wall ride → launch → air)
	if Wall.CanEnter(c, r) then
		Wall.Enter(c, r)
		return
	end
	if r.Normal.Y >= Config.WallMaxUp then
		return -- a steep bank that is still ground (GroundStep / Landing handle it)
	end
	if into > Config.WallCrashSpeed then
		c:Crash("wall")
		return
	end
	-- slow, or a ceiling: slide along it (no crash)
	local before = c.Vel
	c.Vel += r.Normal * into
	Contacts.TurnNoseWith(c, before)
	c.OnEvent("Wall", into)
end

local function softWallPush(c: any, part: BasePart, dt: number)
	local lp = part.CFrame:PointToObjectSpace(c.Pos)
	local h = part.Size / 2
	local closest = part.CFrame:PointToWorldSpace(Vector3.new(
		math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z)))
	local away = flatten(c.Pos - closest, c.Up)
	if away.Magnitude < 0.05 then
		away = flatten(c.Pos - part.Position, c.Up)
	end
	local push = safeUnit(away, -c.Heading:Cross(c.Up))
	local before = c.Vel
	c.Vel += push * Config.SoftWallPush * dt
	c.Vel *= 1 - Config.SoftWallSpeedLoss * dt
	-- and back toward the line: the motion AND the bike turn away from the bank together (no fake slip)
	local side = push:Dot(c.Heading:Cross(c.Up)) -- + = the bank pushes us to the right
	local a = math.clamp(side, -1, 1) * Config.SoftWallSteer * dt * 0.2
	c.Vel = yaw(flatten(c.Vel, c.Up), c.Up, a) * c.Vel.Magnitude
	Contacts.TurnNoseWith(c, before)
end

-- Bumps hit the edge: deeper onto the edge you're on; flat at speed (mid-transition) = the downhill edge bites.
function Contacts.EdgeKick(c: any, mul: number)
	if Config.BikeMode then
		return -- bike v1: no edges to catch on a bump
	end
	local theta = c.Edge.Theta
	local d = c:Disturb()
	local sliding = c.Skid >= Config.SkidFrom
	if (math.abs(theta) <= Config.BumpFlatDeg or sliding) and c.Speed >= Config.BumpCatchSpeed then
		local side = if sliding then sgn(c.Vel:Dot(c:BikeRight()))
			else sgn((Vector3.new(0, -1, 0) + c.Up * c.Up.Y):Dot(c:BikeRight()))
		local k = ramp(c.Speed, Config.BumpCatchSpeed, Config.BumpCatchFullSpeed)
		c.Edge:AddCatch(Config.BumpCatchAdd * mul * (0.4 + 0.6 * k), side)
	elseif math.abs(theta) > Config.BumpFlatDeg then
		c.Edge:Kick(sgn(theta) * Config.BumpEdgeKickDeg * mul * d)
	end
end

local function rail(c: any, part: BasePart)
	if c.Grind then
		return
	end
	if c.Airborne then
		Landing.TouchRail(c, part)
	else
		local ok, k = Grind.Check(c, part, false)
		if ok then
			Grind.Enter(c, part, k)
		end
	end
end

function Contacts.Step(c: any, dt: number)
	c.WasInside, c.Inside = c.Inside, c.WasInside
	local box = c:BikeCFrame() * CFrame.new(0, Config.ContactBox.Y / 2 - Config.ContactBelow, 0)
	c.Track:Contacts(box, c.Inside)
	for part, tag in c.Inside do
		local entered = c.WasInside[part] == nil
		if tag == "Obstacle" then
			c:Crash("obstacle")
			return
		elseif tag == "Finish" then
			-- race (coder-ride race): the finish is the last RaceGate (RunClient/Race), the map Finish is ignored
			if not c.Finished and not c.NoFinish then
				c.Finished = true
				c.OnEvent("Finish", nil)
			end
		elseif tag == "Rail" or tag == "Box" then
			rail(c, part)
			if c.Crashed then
				return
			end
		elseif c.Grind then
			continue -- on a rail nothing on the snow touches the bike
		elseif tag == "SoftWall" then
			softWallPush(c, part, dt)
			if entered then
				c.OnEvent("Wall", c.Speed)
			end
		elseif entered and tag == "Booster" and (not Config.BikeMode or Config.BikeBoosters) then -- v3: off on the bike
			local L = c.Heading
			local speed = math.min(c.Vel:Dot(L) + Config.BoosterAdd, Config.AbsoluteMaxSpeed)
			c.Vel = L * speed + flatten(c.Vel, L)
			c.Balance:Kick(-Config.BoosterKick * c:Disturb())
			Contacts.EdgeKick(c, 0.5)
			c.OnEvent("Boost", speed)
		elseif tag == "Bump" and not c.Airborne then
			local last = c.BumpAt[part]
			if entered or (last and c.Time - last > Config.BumpRepeat) then
				c.BumpAt[part] = c.Time
				c.Balance:BumpKick(c:Disturb())
				Contacts.EdgeKick(c, 1)
				c.OnEvent("Bump", c.Speed)
			end
		elseif entered and tag == "Pickup" then
			c.OnEvent("Pickup", part)
		elseif entered and tag == "Soft" then
			c.Vel *= Config.SoftSpeedMul
			c.Balance:Kick(Config.SoftKick * c:Disturb())
			Contacts.EdgeKick(c, 1)
			c.OnEvent("Soft", c.Speed)
		end
	end
end

return Contacts
