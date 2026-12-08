--!strict
-- Track: what the rider is on and in. (1) Distance = progress along the TrackNode polyline of the zone
-- (contracts: tag TrackNode, attributes Zone + Index, top → bottom). (2) Tag lookups for track elements
-- (GDD §3.4), incl. a model tagged as a whole. (3) Which tagged elements overlap the rider this frame —
-- by spatial query for queryable parts and by a box test for invisible service volumes (CanQuery=false).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Track = {}
Track.__index = Track

-- Tags the controller reacts to on contact (Snow/Ice/Ramp come from the ground ray, not from overlap).
Track.ContactTags = { "Booster", "Bump", "Soft", "Obstacle", "SoftWall", "Finish", "Pickup", "Rail", "Box" } -- v4: + Rail, Box

local tagCache: { [Instance]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- Tags of a part plus its ancestors below workspace (a tree model may be tagged Obstacle as a whole).
function Track.TagsOf(inst: Instance): { [string]: boolean }
	local cached = tagCache[inst]
	if cached then
		return cached
	end
	local set: { [string]: boolean } = {}
	local node: Instance? = inst
	local depth = 0
	while node and node ~= workspace and depth < 6 do
		for _, t in CollectionService:GetTags(node) do
			set[t] = true
		end
		node = node.Parent
		depth += 1
	end
	tagCache[inst] = set
	return set
end

function Track.Has(inst: Instance, tag: string): boolean
	return Track.TagsOf(inst)[tag] == true
end

export type Track = typeof(setmetatable(
	{} :: {
		Zone: number,
		Points: { Vector3 },
		Cum: { number },
		Seg: number,
		Best: number,
		StartPos: Vector3,
		StartDir: Vector3,
		Volumes: { BasePart },
		VolumeAge: number,
		Overlap: OverlapParams,
	},
	Track
))

local function zoneOf(inst: Instance): number?
	local z = inst:GetAttribute("Zone")
	if typeof(z) == "number" then
		return z
	end
	local node: Instance? = inst.Parent
	while node and node ~= workspace do
		local n = string.match(node.Name, "^Zone(%d+)$")
		if n then
			return tonumber(n)
		end
		node = node.Parent
	end
	return nil
end

-- Invisible service volumes (Finish etc.) can't be found by spatial queries: test them by hand. With
-- StreamingEnabled they appear on the client only when the rider gets close, so the list is re-collected
-- every VOLUME_REFRESH seconds (Track.Contacts).
local VOLUME_REFRESH = 1
local function collectVolumes(zone: number): { BasePart }
	local volumes: { BasePart } = {}
	for _, tag in Track.ContactTags do
		for _, inst in CollectionService:GetTagged(tag) do
			if inst:IsA("BasePart") and not inst.CanQuery and inst:IsDescendantOf(workspace) then
				local z = zoneOf(inst)
				if z == nil or z == zone then
					table.insert(volumes, inst)
				end
			end
		end
	end
	return volumes
end

-- `serverPoints` (RunStart.track from the server) wins: with StreamingEnabled the client sees only the
-- TrackNodes near it. Without it (dev/edit use) the tagged nodes in the client tree are used.
function Track.new(zone: number, startPos: Vector3, startDir: Vector3, ignore: { Instance }, serverPoints: { Vector3 }?): Track
	local points: { Vector3 } = {}
	if serverPoints and #serverPoints >= 2 then
		points = table.clone(serverPoints)
	else
		local nodes: { BasePart } = {}
		for _, inst in CollectionService:GetTagged("TrackNode") do
			if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and zoneOf(inst) == zone then
				table.insert(nodes, inst)
			end
		end
		table.sort(nodes, function(a, b)
			return (tonumber(a:GetAttribute("Index")) or 0) < (tonumber(b:GetAttribute("Index")) or 0)
		end)
		for i, p in nodes do
			points[i] = p.Position
		end
	end
	local cum = { 0 }
	for i = 2, #points do
		cum[i] = cum[i - 1] + (points[i] - points[i - 1]).Magnitude
	end
	if #points == 1 then
		warn("[Ride.Track] zone", zone, "has a single TrackNode — distance falls back to straight-line")
	elseif #points == 0 then
		warn("[Ride.Track] zone", zone, "has no TrackNode — distance falls back to straight-line")
	end
	local volumes = collectVolumes(zone)

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore
	overlap.RespectCanCollide = false
	overlap.MaxParts = 24
	pcall(function()
		overlap.CollisionGroup = "Rider" -- v4: other riders are never "contacts"
	end)

	local flat = Vector3.new(startDir.X, 0, startDir.Z)
	return setmetatable({
		Zone = zone,
		Points = points,
		Cum = cum,
		Seg = 1,
		Best = 0,
		StartPos = startPos,
		StartDir = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1),
		Volumes = volumes,
		VolumeAge = os.clock(),
		Overlap = overlap,
	}, Track)
end

function Track.Length(self: Track): number
	return self.Cum[#self.Cum] or 0
end

-- Progress (studs) along the polyline; searched near the last segment so loops/close lines can't jump.
function Track.Progress(self: Track, pos: Vector3): number
	local pts = self.Points
	if #pts < 2 then
		local d = (pos - self.StartPos):Dot(self.StartDir)
		self.Best = math.max(self.Best, d)
		return self.Best
	end
	local bestD, bestP, bestSeg = math.huge, 0, self.Seg
	for i = math.max(1, self.Seg - 2), math.min(#pts - 1, self.Seg + 3) do
		local a, b = pts[i], pts[i + 1]
		local ab = b - a
		local len2 = ab:Dot(ab)
		local t = len2 > 1e-6 and math.clamp((pos - a):Dot(ab) / len2, 0, 1) or 0
		local d = (pos - (a + ab * t)).Magnitude
		if d < bestD then
			bestD, bestSeg = d, i
			bestP = self.Cum[i] + math.sqrt(len2) * t
		end
	end
	self.Seg = bestSeg
	self.Best = math.max(self.Best, bestP) -- riding back up never lowers the record
	return self.Best
end

local function inside(part: BasePart, p: Vector3, margin: number): boolean
	local lp = part.CFrame:PointToObjectSpace(p)
	local h = part.Size / 2 + Vector3.one * margin
	return math.abs(lp.X) <= h.X and math.abs(lp.Y) <= h.Y and math.abs(lp.Z) <= h.Z
end

-- Tagged parts touching the rider box (boxCf = board frame lifted to the body centre). Reuses `out`.
function Track.Contacts(self: Track, boxCf: CFrame, out: { [BasePart]: string })
	table.clear(out)
	local parts = workspace:GetPartBoundsInBox(boxCf, Config.ContactBox, self.Overlap)
	for _, part in parts do
		local tags = Track.TagsOf(part)
		for _, tag in Track.ContactTags do
			if tags[tag] then
				out[part] = tag
				break
			end
		end
	end
	local centre = boxCf.Position
	if os.clock() - self.VolumeAge >= VOLUME_REFRESH then
		self.VolumeAge = os.clock()
		self.Volumes = collectVolumes(self.Zone)
	end
	for _, vol in self.Volumes do
		if vol.Parent and inside(vol, centre, Config.VolumeMargin) then
			local tags = Track.TagsOf(vol)
			for _, tag in Track.ContactTags do
				if tags[tag] then
					out[vol] = tag
					break
				end
			end
		end
	end
end

return Track
