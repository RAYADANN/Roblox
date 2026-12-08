--!strict
-- Ground: slope probing for the board. Three rays (nose, centre, tail) cast along −up from above the board;
-- their normals are averaged, so seams and small steps between Parts never jolt the board, and the contact is
-- the centre hit (or the mean of the others). Walls (normal.Y < MinGroundUp) are not ground.
-- Surface: Ice tag (or Enum.Material.Ice/Glacier) = ice; Ramp tag = ramp (when RampsEnabled).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Track = require(script.Parent.Track)

local Ground = {}

export type Hit = {
	Pos: Vector3, -- contact under the board centre
	Normal: Vector3, -- averaged surface normal
	Part: BasePart,
	Ice: boolean,
	Ramp: boolean,
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- service volumes / VFX never count as ground
pcall(function()
	params.CollisionGroup = "Rider" -- v4 (coder-systems): rays never hit other riders (Rider↔Rider not collidable)
end)

function Ground.SetIgnore(list: { Instance })
	params.FilterDescendantsInstances = list
end

function Ground.Params(): RaycastParams
	return params
end

local function isIce(part: BasePart): boolean
	if Track.Has(part, "Ice") then
		return true
	end
	local m = part.Material
	return m == Enum.Material.Ice or m == Enum.Material.Glacier
end

-- v4: the same filter + one more part (a rail the rider is crossing, not sliding: it must not become ground).
local function paramsWithout(exclude: Instance?): RaycastParams
	if not exclude then
		return params
	end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.RespectCanCollide = true
	p.CollisionGroup = params.CollisionGroup
	local list = table.clone(params.FilterDescendantsInstances)
	table.insert(list, exclude)
	p.FilterDescendantsInstances = list
	return p
end

local function ray(origin: Vector3, dir: Vector3, p: RaycastParams?): RaycastResult?
	local r = workspace:Raycast(origin, dir, p or params)
	if r and r.Normal.Y >= Config.MinGroundUp and r.Instance:IsA("BasePart") then
		return r
	end
	return nil
end

-- pos = board contact point, fwd = board nose direction, up = current board up. reach = how far below the
-- contact the ground may be and still count (snap distance).
-- exclude (v4): a part to see through (a rail being crossed).
function Ground.Probe(pos: Vector3, fwd: Vector3, up: Vector3, reach: number, exclude: Instance?): Hit?
	local lift = up * Config.RayLift
	local dir = -up * (Config.RayLift + reach)
	local p = paramsWithout(exclude)
	local c = ray(pos + lift, dir, p)
	local n = ray(pos + lift + fwd * Config.ProbeOffset, dir, p)
	local t = ray(pos + lift - fwd * Config.ProbeOffset, dir, p)
	local any = c or n or t
	if not any then
		return nil
	end
	local sum, count = Vector3.zero, 0
	local posSum = Vector3.zero
	local function add(r: RaycastResult?)
		if r then
			sum += r.Normal
			count += 1
			posSum += r.Position
		end
	end
	add(c)
	add(n)
	add(t)
	local normal = sum.Magnitude > 1e-3 and sum.Unit or Vector3.yAxis
	local contact: Vector3
	if c then
		contact = c.Position
	else
		-- centre missed (gap/edge): project the mean of the others under the centre
		local mean = posSum / count
		contact = pos - normal * (pos - mean):Dot(normal)
	end
	local part = ((c or any) :: RaycastResult).Instance :: BasePart
	return {
		Pos = contact,
		Normal = normal,
		Part = part,
		Ice = isIce(part),
		Ramp = Config.RampsEnabled and Track.Has(part, "Ramp"),
	}
end

-- Air: is there ground between the previous and the new position (falling)? Returns the hit when landing.
function Ground.Landing(pos: Vector3, fallStep: number, exclude: Instance?): Hit?
	local lift = Config.RayLift + math.max(fallStep, 0)
	local r = ray(pos + Vector3.yAxis * lift, Vector3.yAxis * -(lift + 0.15), paramsWithout(exclude))
	if not r then
		return nil
	end
	local part = r.Instance :: BasePart
	return {
		Pos = r.Position,
		Normal = r.Normal,
		Part = part,
		Ice = isIce(part),
		Ramp = Config.RampsEnabled and Track.Has(part, "Ramp"),
	}
end

-- Wall / obstacle ahead (knee height) within this frame's travel + probe.
function Ground.Wall(pos: Vector3, up: Vector3, travel: Vector3): RaycastResult?
	local dist = travel.Magnitude
	if dist < 1e-3 then
		return nil
	end
	local origin = pos + up * 1.2
	local r = workspace:Raycast(origin, travel.Unit * (dist + Config.WallProbe), params)
	if r and r.Normal.Y < Config.WallMaxUp then
		return r
	end
	return nil
end

return Ground
