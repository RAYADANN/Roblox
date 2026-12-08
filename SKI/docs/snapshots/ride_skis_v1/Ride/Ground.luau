--!strict
-- Ground: slope probing for the board. Three rays (nose, centre, tail) cast along −up from above the board;
-- their normals are averaged, so seams and small steps between Parts never jolt the board, and the contact is
-- the centre hit (or the mean of the others). Walls (normal.Y < MinGroundUp) are not ground.
-- Surface: Ice tag (or Enum.Material.Ice/Glacier) = ice; Ramp tag = ramp (when RampsEnabled).
-- v5 Terrain (lead 10.11, map on Terrain): the surface comes from RaycastResult.Material — Snow/Ground (and anything
-- unknown) = snow, Ice/Glacier = ice, Rock/Slate/Basalt (+ CrackedLava/Limestone/Sandstone/Pavement) = rock (hard
-- friction; hit fast = crash like an Obstacle — GroundStep/Landing). A Part's tags always win over its material.
-- Terrain voxels ripple: when a ray hits Terrain, two more rays go to the board's edges (5-ray normal), the contact is
-- the averaged plane under the centre (not the rippled centre hit), and GroundStep follows the normal slower.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Track = require(script.Parent.Track)

local Ground = {}

local function safeCross(a: Vector3, b: Vector3): Vector3
	local v = a:Cross(b)
	return if v.Magnitude > 1e-4 then v.Unit else Vector3.xAxis
end

export type Hit = {
	Pos: Vector3, -- contact under the board centre
	Normal: Vector3, -- averaged surface normal
	Part: BasePart,
	Ice: boolean,
	Ramp: boolean,
	Rock: boolean?, -- v5: Terrain rock (hard, crash when hit fast)
	Terrain: boolean?, -- v5: the ground is Terrain (smoother normal follow)
}

local ROCK: { [Enum.Material]: boolean } = {
	[Enum.Material.Rock] = true, [Enum.Material.Slate] = true, [Enum.Material.Basalt] = true,
	[Enum.Material.CrackedLava] = true, [Enum.Material.Limestone] = true, [Enum.Material.Sandstone] = true,
	[Enum.Material.Pavement] = true,
}
local ICE: { [Enum.Material]: boolean } = { [Enum.Material.Ice] = true, [Enum.Material.Glacier] = true }

-- Surface of a ray hit: (ice, rock, terrain). Part tags first; Terrain by the voxel material.
local function surface(r: RaycastResult): (boolean, boolean, boolean)
	local inst = r.Instance
	if inst:IsA("Terrain") then
		local m = r.Material
		return ICE[m] == true, ROCK[m] == true, true
	end
	local part = inst :: BasePart
	if Track.Has(part, "Ice") then
		return true, false, false
	end
	return ICE[part.Material] == true, false, false
end
Ground.Surface = surface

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

-- v6: on a wall (Ride/Wall) any surface facing the board counts: minUp = nil → normal.Y ≥ MinGroundUp (ground);
-- a Vector3 → normal · that ≥ 0.3 (the wall the board rides).
local wallUp: Vector3? = nil

local function ray(origin: Vector3, dir: Vector3, p: RaycastParams?): RaycastResult?
	local r = workspace:Raycast(origin, dir, p or params)
	local facing = if wallUp then r ~= nil and r.Normal:Dot(wallUp) >= 0.3 else r ~= nil and r.Normal.Y >= Config.MinGroundUp
	if r and facing and (r.Instance:IsA("BasePart") or r.Instance:IsA("Terrain")) then
		return r
	end
	return nil
end

-- pos = board contact point, fwd = board nose direction, up = current board up. reach = how far below the
-- contact the ground may be and still count (snap distance).
-- exclude (v4): a part to see through (a rail being crossed).
-- wall (v6): the board rides a wall — any surface facing `up` counts (not only ground-steep ones).
function Ground.Probe(pos: Vector3, fwd: Vector3, up: Vector3, reach: number, exclude: Instance?, wall: boolean?): Hit?
	wallUp = if wall then up else nil
	local hit = Ground.ProbeInner(pos, fwd, up, reach, exclude)
	wallUp = nil
	return hit
end

function Ground.ProbeInner(pos: Vector3, fwd: Vector3, up: Vector3, reach: number, exclude: Instance?): Hit?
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
	local main = (c or any) :: RaycastResult
	local ice, rock, terrain = surface(main)
	if terrain then
		-- voxel ripple: two more rays at the board edges, contact on the mean plane (no shaking board)
		local side = safeCross(fwd, up) * Config.TerrainSideOffset
		add(ray(pos + lift + side, dir, p))
		add(ray(pos + lift - side, dir, p))
	end
	local normal = sum.Magnitude > 1e-3 and sum.Unit or Vector3.yAxis
	local contact: Vector3
	if c and not terrain then
		contact = c.Position
	elseif terrain then
		local mean = posSum / count
		contact = pos - normal * (pos - mean):Dot(normal)
	else
		-- centre missed (gap/edge): project the mean of the others under the centre
		local mean = posSum / count
		contact = pos - normal * (pos - mean):Dot(normal)
	end
	local part = main.Instance :: BasePart
	return {
		Pos = contact,
		Normal = normal,
		Part = part,
		Ice = ice,
		Ramp = Config.RampsEnabled and Track.Has(part, "Ramp"),
		Rock = rock,
		Terrain = terrain,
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
	local ice, rock, terrain = surface(r)
	local normal = r.Normal
	if terrain then -- the landing is judged on this normal: average the voxel ripple away (4 more rays)
		local sum = normal
		local o = Config.TerrainSideOffset
		for _, d in { Vector3.new(o, 0, 0), Vector3.new(-o, 0, 0), Vector3.new(0, 0, o), Vector3.new(0, 0, -o) } do
			local extra = ray(pos + d + Vector3.yAxis * lift, Vector3.yAxis * -(lift + 3), paramsWithout(exclude))
			if extra then
				sum += extra.Normal
			end
		end
		normal = sum.Unit
	end
	return {
		Pos = r.Position,
		Normal = normal,
		Part = part,
		Ice = ice,
		Ramp = Config.RampsEnabled and Track.Has(part, "Ramp"),
		Rock = rock,
		Terrain = terrain,
	}
end

-- v9 crest lift-off: how far the ground lies below `point` along −up (the point is on the board's tangent line ahead).
-- The ray starts `lift` above the point (ground ahead may rise) and reaches `maxDrop` below it. nil = no ground within
-- maxDrop (a drop / cliff) — the caller checks separately that nothing rises in the way.
function Ground.DropBelow(point: Vector3, up: Vector3, lift: number, maxDrop: number): number?
	local r = ray(point + up * lift, -up * (lift + maxDrop))
	if not r then
		return nil
	end
	return (point - r.Position):Dot(up)
end

-- Wall / obstacle ahead (knee height) within this frame's travel + probe. v6: maxUp (default WallMaxUp) — with
-- wall rides on, surfaces up to WallRideMaxUp come back too (Contacts.HandleWall / Wall.CanEnter decide).
function Ground.Wall(pos: Vector3, up: Vector3, travel: Vector3, maxUp: number?): RaycastResult?
	local dist = travel.Magnitude
	if dist < 1e-3 then
		return nil
	end
	local origin = pos + up * 1.2
	local r = workspace:Raycast(origin, travel.Unit * (dist + Config.WallProbe), params)
	if r and r.Normal.Y < (maxUp or Config.WallMaxUp) then
		return r
	end
	return nil
end

return Ground
