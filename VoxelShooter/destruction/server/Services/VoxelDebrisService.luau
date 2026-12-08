local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local BoxMesher = require(script.Parent.Parent.Voxel.BoxMesher)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local VoxelStore = require(script.Parent.Parent.Voxel.VoxelStore)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local SPAN = 16384
local BIAS = 8192
local CHUNK = VoxelConfig.DebrisChunkSize
local RIM_PROBE_LIMIT = 4096

local NEIGHBOURS = {
	{ 1, 0, 0 },
	{ -1, 0, 0 },
	{ 0, 1, 0 },
	{ 0, -1, 0 },
	{ 0, 0, 1 },
	{ 0, 0, -1 },
}

local VoxelDebrisService = {
	Name = "VoxelDebrisService",
}

-- cells a single frontier walks before the round robin moves on. it ramps up to this
-- from 1, so the earliest steps -- when a tiny fragment is about to run dry -- are
-- fine grained, and a long walk is not paying per-cell scheduling overhead.
local FRONTIER_STEP = 64

local function unpackKey(key: number): (number, number, number)
	local z = math.floor(key / (SPAN * SPAN))
	local y = math.floor((key - z * SPAN * SPAN) / SPAN)
	local x = key - z * SPAN * SPAN - y * SPAN
	return x - BIAS, y - BIAS, z - BIAS
end

-- the still-present cells touching anything that was just removed.
--
-- these are the ONLY places a piece can have come apart, which is what the whole
-- rim-seeded split rests on.
local function rimAround(cells: { [number]: number }, removedKeys: { number }): { number }
	local seeds = {}
	local onRim = {}

	for _, key in removedKeys do
		local x, y, z = unpackKey(key)
		for _, offset in NEIGHBOURS do
			local nkey = VoxelStore.CellKey(x + offset[1], y + offset[2], z + offset[3])
			if cells[nkey] and not onRim[nkey] then
				onRim[nkey] = true
				table.insert(seeds, nkey)
			end
		end
	end

	return seeds
end

local function chunkKeyFor(x: number, y: number, z: number): number
	return VoxelStore.CellKey(math.floor(x / CHUNK), math.floor(y / CHUNK), math.floor(z / CHUNK))
end

-- keyed by Enum.Material rather than by palette id, because palette ids are handed
-- out fresh on every map load and a cache keyed by them would serve the previous
-- map's material to the next one.
--
-- density comes from the MATERIAL, not from what the part currently reports. those
-- look equivalent and are not: parts are pooled, and one that already has custom
-- properties reports those rather than its material's, so reading them back would
-- compound the previous reuse.
local physicsCache = {}

local function physicsFor(material: Enum.Material): PhysicalProperties
	local cached = physicsCache[material]
	if not cached then
		local spec = VoxelConfig.DebrisPhysics
		cached = PhysicalProperties.new(
			PhysicalProperties.new(material).Density,
			spec.Friction,
			spec.Elasticity,
			spec.FrictionWeight,
			spec.ElasticityWeight
		)
		physicsCache[material] = cached
	end
	return cached
end

-- one integer rather than a formatted string. this is built for every box on BOTH
-- sides of every chunk rebuild, so a string key allocated twice per box per rebuild
-- for a value that is thrown away the moment the match is found.
--
-- offsets are 0..CHUNK-1 and sizes are 1..CHUNK, so with an 8-cell debris chunk and a
-- 4096-entry palette the largest key is about 1.5e9 -- exact in a double with room to
-- spare. a much larger CHUNK would need checking against 2^53.
local BOX_SPAN = CHUNK + 1

local function boxKey(box): number
	local key = box.Id
	key = key * CHUNK + box.X
	key = key * CHUNK + box.Y
	key = key * CHUNK + box.Z
	key = key * BOX_SPAN + box.SizeX
	key = key * BOX_SPAN + box.SizeY
	key = key * BOX_SPAN + box.SizeZ
	return key
end

-- turn a record's Hub into the assembly's query bound.
--
-- sized to enclose the cells while staying centred on the Hub, and the Hub sits at the
-- CENTROID, not at the middle of the bounds -- heavySide computes exactly how far apart
-- those are. a box centred on the centroid only covers a box centred on the middle if
-- it grows by twice that offset per axis.
--
-- RootPriority is pinned to the floor because Massless is IGNORED on whatever the
-- engine picks as the assembly root, and a Hub at this size becoming root would hand
-- the piece mass it should not have.
local function shapeQueryBound(record)
	local root = record.Root
	local middle, span = record.Middle, record.Span

	if middle and span then
		local offset = middle - record.BaseCFrame.Position
		root.Size = span
			+ Vector3.new(math.abs(offset.X), math.abs(offset.Y), math.abs(offset.Z)) * 2
			+ Vector3.one * VoxelConfig.QueryPadding
	end

	root.CanQuery = true
	root.CastShadow = false
	root.RootPriority = -127
	root.CollisionGroup = VoxelConfig.QueryGroup

	-- belt and braces for the same Massless-is-ignored-on-the-root rule. between the
	-- Hub being created and the first real part being welded on, the Hub IS the only
	-- part and therefore IS the root, and at this size that would be a lot of mass for
	-- an impulse to fight. the minimum density makes the worst case weigh nothing.
	root.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 0, 0)
end

-- distance from a point to the nearest face of an axis-aligned box, zero inside it.
local function boxDistance(centre: Vector3, size: Vector3, point: Vector3): number
	local half = size * 0.5
	local dx = math.max(0, math.abs(point.X - centre.X) - half.X)
	local dy = math.max(0, math.abs(point.Y - centre.Y) - half.Y)
	local dz = math.max(0, math.abs(point.Z - centre.Z) - half.Z)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- the record's bounds as a CFrame and a size, which is the shape Model:GetBoundingBox()
-- returns -- but measured from the CELLS instead of from the instances.
--
-- nothing may ask the Model for this any more. the Model contains the query Hub, and the
-- Hub is deliberately sized to cover the whole assembly (see shapeQueryBound), so
-- GetBoundingBox now reports a box noticeably larger than the geometry inside it. every
-- caller of this wants the geometry.
--
-- that inflation silently broke crumbling: _contact takes the far face of the box along
-- the direction of travel as the point that hit, and with an inflated box that point sat
-- out in open air, so the bite was computed correctly and then carved nothing. measured
-- on an 8,400-cell wall dropped from 90 studs: an 8.6 radius bite removing 0 cells,
-- three impacts running.
--
-- oriented rather than axis aligned, because the record's Span is expressed in its own
-- creation space and an angled piece would otherwise report a box bigger than it is.
local function orientedBounds(record): (CFrame, Vector3)
	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local centre = delta * (record.Middle or record.BaseCFrame.Position)
	return delta.Rotation + centre, record.Span or Vector3.one
end

-- a record's own bounds in world space, as a centre and an axis-aligned size.
--
-- deliberately NOT Model:GetBoundingBox(). that reads the instances, so it grows with
-- anything invisible inside the Model -- and the query Hub is exactly that. it is also
-- an engine call per record per comparison, where Middle and Span are already held.
--
-- Middle and Span live in the record's own creation space, so a rotated record needs
-- its span rotated into world axes: the absolute rotation matrix times the half extent
-- is the smallest world box that still encloses the oriented one.
local function worldBounds(record): (Vector3, Vector3)
	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local centre = delta * (record.Middle or record.BaseCFrame.Position)
	local span = record.Span or Vector3.one

	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = delta:GetComponents()
	local hx, hy, hz = span.X * 0.5, span.Y * 0.5, span.Z * 0.5

	return centre,
		Vector3.new(
			(math.abs(r00) * hx + math.abs(r01) * hy + math.abs(r02) * hz) * 2,
			(math.abs(r10) * hx + math.abs(r11) * hy + math.abs(r12) * hz) * 2,
			(math.abs(r20) * hx + math.abs(r21) * hy + math.abs(r22) * hz) * 2
		)
end

-- TOO BIG TO SHOVE.
--
-- not too big to break, to fall or to be carved -- only too big to be pushed around by
-- something landing on it. a severed half-house is taken apart where it lies; rubble
-- still flies.
--
-- two tests, because one was not enough upstream. cells measure VOLUME, so a long thin
-- slab -- a wall, a roof beam -- passes a cell cap easily and is still absurd to punt,
-- which is what the span is for.
local function immovable(record, shared): boolean
	if (record.Count or 0) > (shared.MaxImpulseCells or math.huge) then
		return true
	end

	local span = shared.MaxImpulseSpan
	if not span then
		return false
	end

	local _, size = worldBounds(record)
	return math.max(size.X, size.Y, size.Z) > span
end

-- every cell weighs the same, so the centroid already is the centre of mass. how
-- far it sits from the middle of the bounding box is how lopsided the piece is,
-- and which way. horizontal only: the vertical offset says nothing about which
-- way something topples.
-- returns which way the piece is lopsided, plus the middle and size of its
-- bounding box. the box is what lets something hold the piece by an edge rather
-- than by its centre.
local function heavySide(centre: Vector3, minX, maxX, minY, maxY, minZ, maxZ): (Vector3, Vector3, Vector3)
	local middle = VoxelStore.CellToWorld((minX + maxX) * 0.5, (minY + maxY) * 0.5, (minZ + maxZ) * 0.5)
	local offset = centre - middle
	local span = Vector3.new(maxX - minX + 1, maxY - minY + 1, maxZ - minZ + 1) * VoxelStore.CellSize()

	return Vector3.new(offset.X, 0, offset.Z), middle, span
end

function VoxelDebrisService:Init()
	self._log = Logger.new("VoxelDebris")
	self._records = {}
	self._byPart = {}
	self._fracturable = {}
	self._building = {}
	self._hinged = {}
	self._dirtyModels = {}
end

function VoxelDebrisService:Start()
	local existing = Workspace:FindFirstChild(VoxelConfig.DebrisFolder)
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = VoxelConfig.DebrisFolder
	folder.Parent = Workspace
	self._folder = folder

	-- the group only ever has to be non-collidable with everything else, so nothing
	-- but a query asking for it by name can see a Hub. registered here rather than in
	-- the place file: see VoxelConfig.QueryGroup.
	local group = VoxelConfig.QueryGroup
	if not PhysicsService:IsCollisionGroupRegistered(group) then
		PhysicsService:RegisterCollisionGroup(group)
	end
	for _, other in PhysicsService:GetRegisteredCollisionGroups() do
		if other.name ~= group then
			PhysicsService:CollisionGroupSetCollidable(group, other.name, false)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(group, group, true)

	-- debris bodies and client ejecta. see VoxelConfig.DebrisGroup for why both have to
	-- be named rather than just one.
	--
	-- ejecta is in two groups, differing only in whether debris is in the pairing. a
	-- fragment starts in the first and is moved to the second once its flight is over,
	-- so the collision is bounded in time rather than switched off outright -- see
	-- VoxelConfig.EjectaHitsDebris.
	local bodies = VoxelConfig.DebrisGroup
	local ejecta = VoxelConfig.EjectaGroup
	local resting = VoxelConfig.EjectaRestGroup

	for _, name in { bodies, ejecta, resting } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end

	PhysicsService:CollisionGroupSetCollidable(bodies, ejecta, VoxelConfig.EjectaHitsDebris)
	PhysicsService:CollisionGroupSetCollidable(bodies, resting, false)

	-- and none of them may see the query bounds, which were made non-collidable with
	-- everything above but are registered before these exist
	PhysicsService:CollisionGroupSetCollidable(group, bodies, false)
	PhysicsService:CollisionGroupSetCollidable(group, ejecta, false)
	PhysicsService:CollisionGroupSetCollidable(group, resting, false)

	-- asks for the query group, so it returns assembly bounds and never the rendered
	-- parts inside them. every other overlap query in the system stays on Default and
	-- therefore cannot see a Hub -- which is also what keeps ordinary raycasts from
	-- starting to hit them.
	self._query = OverlapParams.new()
	self._query.FilterType = Enum.RaycastFilterType.Include
	self._query.FilterDescendantsInstances = { folder }
	self._query.CollisionGroup = group

	-- its own params rather than reusing the one above, because an impact only has
	-- to find WHICH assemblies are at the contact point, not every part of them. a
	-- pile can put hundreds inside four studs and the answer is the same after the
	-- first couple.
	self._contactQuery = OverlapParams.new()
	self._contactQuery.FilterType = Enum.RaycastFilterType.Include
	self._contactQuery.FilterDescendantsInstances = { folder }
	self._contactQuery.MaxParts = VoxelConfig.Fracture.Transfer.MaxQueryParts
	self._damage = ServiceLoader:Get("VoxelDamageService")
	self._world = ServiceLoader:Get("VoxelWorldService")
	self._power = ServiceLoader:Get("VoxelPowerService")
	self._structure = ServiceLoader:Get("VoxelStructureService")

	RunService.Heartbeat:Connect(function()
		self:_build()
		self:_hinges()
		self:_impacts()
		self:_contacts()
		self:_sweepModels()
	end)
end

function VoxelDebrisService:ClearAll(): number
	local cleared = #self._folder:GetChildren()
	self._folder:ClearAllChildren()
	table.clear(self._records)
	table.clear(self._byPart)
	table.clear(self._fracturable)
	table.clear(self._building)
	table.clear(self._hinged)
	table.clear(self._dirtyModels)
	return cleared
end

-- a world collapse is the one spawn that can be enormous, and it is also the only
-- one whose source is not moving: it comes out of the static store, so nothing
-- goes stale while the work is spread over several frames. debris splitting off
-- other debris still builds immediately, because its parent is in flight and the
-- transform it is placed against would drift.
-- onReady is how a caller gets hold of the assembly it asked for. Spawn cannot
-- return one: the build is spread over frames, so at the moment of the call there
-- is nothing to hand back yet.
function VoxelDebrisService:Spawn(
	component: { { number } },
	origin: Vector3,
	strength: number?,
	credit: number?,
	hinge: Vector3?,
	onReady: ((any) -> ())?
)
	if #component <= 0 then
		return
	end

	table.insert(self._building, {
		Phase = "load",
		Hinge = hinge,
		OnReady = onReady,
		Component = component,
		Index = 1,
		Cells = {},
		Count = 0,
		ChunkKeys = {},
		MinX = math.huge,
		MinY = math.huge,
		MinZ = math.huge,
		MaxX = -math.huge,
		MaxY = -math.huge,
		MaxZ = -math.huge,
		SumX = 0,
		SumY = 0,
		SumZ = 0,
		Origin = origin,
		Strength = strength or 1,
		Credit = credit,
	})
end

-- a piece of the STATIC world that could not be squared to the grid, so it carries
-- its own. the cells arrive in the part's local frame, where its faces are axis
-- aligned and nothing stairsteps, and Frame is what puts that grid back where the
-- part actually sits.
--
-- it is a debris record in every other respect, which is the point: rendering,
-- carving, slashing and shockwaves all work on it already. it differs only in
-- staying anchored, because it is world geometry rather than something that fell.
function VoxelDebrisService:SpawnAligned(
	component: { { number } },
	frame: CFrame,
	credit: number?,
	onReady: ((any) -> ())?
)
	if #component <= 0 then
		return
	end

	table.insert(self._building, {
		Phase = "load",
		OnReady = onReady,
		Component = component,
		Index = 1,
		Cells = {},
		Count = 0,
		ChunkKeys = {},
		MinX = math.huge,
		MinY = math.huge,
		MinZ = math.huge,
		MaxX = -math.huge,
		MaxY = -math.huge,
		MaxZ = -math.huge,
		SumX = 0,
		SumY = 0,
		SumZ = 0,
		Origin = frame.Position,
		Strength = 0,
		Credit = credit,
		Frame = frame,
		Hold = true,
	})
end

-- `sweep` makes this the same CAPSULE the world carve uses, rather than a sphere at
-- the capsule's near end.
--
-- without it debris was cut by a different shape from the wall standing next to it, off
-- the same punch: the position handed in is the capsule's START, so the sphere sat half
-- a sweep behind the world's cut, and the radius had already been shrunk by
-- sweepCompensation to pay for a sweep this path never performed. smaller AND further
-- back, which is why grazing a fallen piece did so little at a level where the same
-- swing was opening craters in the map.
function VoxelDebrisService:CarveAt(
	position: Vector3,
	radius: number,
	strength: number?,
	credit: number?,
	sweep: Vector3?
): (number, number)
	-- probed at the real carve radius, and every assembly inside it is cut. it used
	-- to probe 0.6 studs and stop at the first part it found, which meant a bore
	-- only ever removed the piece its sample point happened to land inside. anything
	-- the sphere overlapped but whose part did not contain that exact point was left
	-- standing, and a dash hit it at speed.
	--
	-- the query now answers with one bound per assembly, so the cap can be applied to
	-- the NEAREST records rather than to whichever ones the broadphase happened to
	-- return first. it used to break out of an arbitrarily ordered list, which meant
	-- punching a rubble pile cut four pieces chosen by the engine's iteration order
	-- rather than the four being aimed at.
	-- the broadphase has to cover the whole capsule, not just its near end, or a piece
	-- only the far half reaches is never even considered
	local travel = sweep or Vector3.zero
	local middle = position + travel * 0.5
	local probe = radius + travel.Magnitude * 0.5

	local targets
	for _, bound in Workspace:GetPartBoundsInRadius(middle, probe, self._query) do
		local found = self._byPart[bound]
		if found and found.Root.Parent then
			targets = targets or {}
			local centre, size = worldBounds(found)
			table.insert(targets, { Record = found, Away = boxDistance(centre, size, middle) })
		end
	end

	if not targets then
		return 0, 0
	end

	if #targets > VoxelConfig.MaxCarveRecords then
		table.sort(targets, function(a, b)
			return a.Away < b.Away
		end)
	end

	local total, lastMaterial = 0, 0
	for index = 1, math.min(#targets, VoxelConfig.MaxCarveRecords) do
		local cut, material = self:_carveRecord(targets[index].Record, position, radius, strength, credit, sweep)
		total += cut
		if cut > 0 then
			lastMaterial = material
		end
	end

	return total, lastMaterial
end

function VoxelDebrisService:_carveRecord(
	record,
	position: Vector3,
	radius: number,
	strength: number?,
	credit: number?,
	sweep: Vector3?
): (number, number)
	local push = strength or 1
	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local localPoint = delta:Inverse() * position
	local clamped = math.clamp(radius, 0, VoxelConfig.MaxCarveRadius)

	-- the sweep is a direction, so it is ROTATED into the record's frame rather than
	-- transformed as a point. a record that has tumbled since it fell has a delta that
	-- is mostly rotation, and treating the travel as a point would bend the capsule.
	local travel = if sweep then delta:Inverse():VectorToWorldSpace(sweep) else Vector3.zero
	local span = travel.Magnitude
	local invSpan = if span > 0.001 then 1 / (span * span) else 0
	local tail = localPoint + travel

	local reach = Vector3.one * clamped
	local low = Vector3.new(
		math.min(localPoint.X, tail.X),
		math.min(localPoint.Y, tail.Y),
		math.min(localPoint.Z, tail.Z)
	) - reach
	local high = Vector3.new(
		math.max(localPoint.X, tail.X),
		math.max(localPoint.Y, tail.Y),
		math.max(localPoint.Z, tail.Z)
	) + reach

	local minX, minY, minZ = VoxelStore.WorldToCell(low)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(high)

	local radiusSquared = clamped * clamped
	local removed = 0
	local material = 0
	local dirty = {}
	local removedKeys = {}

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				local key = VoxelStore.CellKey(x, y, z)
				local id = record.Cells[key]
				if id then
					local offset = VoxelStore.CellToWorld(x, y, z) - localPoint

					if invSpan > 0 then
						local slide = math.clamp(offset:Dot(travel) * invSpan, 0, 1)
						offset -= travel * slide
					end

					if offset:Dot(offset) <= radiusSquared then
						record.Cells[key] = nil
						record.Count -= 1
						removed += 1
						material = id
						dirty[chunkKeyFor(x, y, z)] = true
						table.insert(removedKeys, key)
					end
				end
			end
		end
	end

	if removed == 0 then
		return 0, 0
	end

	self:_settle(record, delta, dirty, removedKeys, position, push, credit)
	return removed, material
end

function VoxelDebrisService:_settle(
	record,
	delta: CFrame,
	dirty,
	removedKeys,
	origin: Vector3,
	push: number,
	credit: number?
)
	if record.Count <= 0 then
		self:_discard(record)
		return
	end

	local velocity = record.Root.AssemblyLinearVelocity
	local angular = record.Root.AssemblyAngularVelocity
	-- RIM FIRST, FLOOD ONLY IF IT CANNOT ANSWER.
	--
	-- this replaced _rimStaysConnected, which asked a narrower question -- "did the rim
	-- stay in one piece" -- and answered it by flooding through the body with a node
	-- budget. two things were wrong with that: a piece big enough to blow the budget
	-- fell through to the FULL flood even when nothing had actually come apart, and
	-- when something had, the full flood then walked the survivor as well.
	--
	-- _splitFromRim answers the wider question and never walks the survivor. its own
	-- first move is cheaper too: rim cells that TOUCH are the same component by
	-- inspection, so an ordinary punch -- whose rim is one contiguous shell -- resolves
	-- without visiting a single cell of the piece.
	local seeds = rimAround(record.Cells, removedKeys)
	local pieces = self:_splitFromRim(record.Cells, record.Count, seeds)
		or self:_split(record.Cells, record.Count)

	if #pieces > 1 then
		table.sort(pieces, function(a, b)
			return a.Count > b.Count
		end)

		for index = 2, #pieces do
			local piece = pieces[index]

			for key in piece.Cells do
				local x, y, z = unpackKey(key)
				dirty[chunkKeyFor(x, y, z)] = true
			end

			self:_emit(
				piece.Cells,
				piece.Count,
				delta,
				velocity,
				angular,
				origin,
				push,
				credit or record.Credit,
				record.Generation
			)
		end

		record.Cells = pieces[1].Cells
		record.Count = pieces[1].Count
		self:_index(record)
	end

	-- FROZEN FOR THE REBUILD, rather than put back afterwards.
	--
	-- re-meshing resizes parts inside a simulated assembly, which changes its mass, its
	-- centre of mass and its inertia and invalidates every contact it had. the solver
	-- resolves all of that and the piece shifts -- from its own geometry changing, with
	-- nothing pushing it. upstream measured a 21,792 cell piece moving 37 studs without
	-- losing a single cell and with zero impulses applied.
	--
	-- this used to put the pose back AFTERWARDS and only when nothing had split off.
	-- both halves were wrong: correcting after the fact still lets the solver run for a
	-- frame, and "only when nothing split" is backwards for the case that hurts, since
	-- punching a big piece almost always shears a fragment off -- so the correction was
	-- skipped precisely when the mass was largest.
	--
	-- anchoring removes the window instead of cleaning up after it. the CFrame is
	-- restored explicitly because re-rooting an assembly can move it even while anchored,
	-- and the velocities are restored so the piece carries on as it was rather than being
	-- stopped dead by its own re-mesh.
	--
	-- HOLDING THIS ACROSS A BURST WAS TRIED AND REVERTED. it saves the toggle cost on a
	-- huge record, which is real -- 3.9 ms a pair on 3,682 parts -- but it is not worth
	-- the complexity of a deferred release near a ship date.
	local frozen = record.Root.Parent ~= nil and not record.Root.Anchored
	local heldFrame, heldVelocity, heldSpin

	if frozen then
		heldFrame = record.Root.CFrame
		heldVelocity = record.Root.AssemblyLinearVelocity
		heldSpin = record.Root.AssemblyAngularVelocity
		record.Root.Anchored = true
	end

	self:_refresh(record, delta, dirty)

	if frozen and record.Root.Parent then
		record.Root.CFrame = heldFrame
		record.Root.Anchored = false
		record.Root.AssemblyLinearVelocity = heldVelocity
		record.Root.AssemblyAngularVelocity = heldSpin
	end

	self:_kick(record, origin, velocity, angular, false, push)
	self:_track(record)

	-- an aligned record that has been cut meets the world somewhere different now,
	-- and a split may have handed part of its footprint to a piece that broke off
	if record.Aligned then
		record.ContactsDirty = true
	end

	self:_age(record)
end

function VoxelDebrisService:Shockwave(origin: Vector3, spec, heading: Vector3?): number
	if not spec or not spec.Radius or spec.Radius <= 0 then
		return 0
	end

	local shared = VoxelConfig.Shockwave
	local nearest = {}

	-- how hard a piece is hit follows the part of it that was actually near the
	-- blast, not its centre of mass. a wall struck at one end has its centre far
	-- outside the radius, and keying the falloff off that centre would leave the
	-- one case this exists for feeling nothing at all.
	--
	-- measured from the nearest face of the assembly's bound rather than from the
	-- nearest constituent part. that is a lateral move in accuracy, not a loss: the
	-- old distance was to a part's POSITION, which is its centre rather than the
	-- surface facing the blast.
	for _, bound in Workspace:GetPartBoundsInRadius(origin, spec.Radius, self._query) do
		local record = self._byPart[bound]
		if record and record.Root.Parent and not record.Root.Anchored then
			local centre, size = worldBounds(record)
			nearest[record] = boxDistance(centre, size, origin)
		end
	end

	local pushed = 0

	for record, distance in nearest do
		local root = record.Root

		if immovable(record, shared) then
			continue
		end

		local falloff = (1 - math.min(distance, spec.Radius) / spec.Radius) ^ (spec.Falloff or shared.Falloff)

		local offset = root.AssemblyCenterOfMass - origin
		local direction = if offset.Magnitude > 0.05 then offset.Unit else (heading or Vector3.yAxis)

		if heading and (spec.Heading or 0) > 0 then
			local blended = direction:Lerp(heading, spec.Heading)
			if blended.Magnitude > 0.001 then
				direction = blended.Unit
			end
		end

		if spec.Flat then
			local flat = Vector3.new(direction.X, 0, direction.Z)
			direction = if flat.Magnitude > 0.001 then flat.Unit else direction
		end

		local mass = math.max(root.AssemblyMass, 1)
		local ceiling = spec.MaxSpeed or shared.MaxSpeed
		local speed = math.min(ceiling, spec.Impulse * falloff / mass)

		-- MaxSpeed capped each application, which for a weapon that fires once is the
		-- same as capping the result and for a HOLD weapon is no cap at all: the cutter
		-- lands twenty five of these a second on the same body and every one of them
		-- added another cap's worth. debris that has been mostly carved away has almost
		-- no mass left to resist it, so it took off.
		--
		-- what has to be bounded is what the body ENDS UP doing. a shock may accelerate
		-- something up to the ceiling and may redirect something already faster, but it
		-- may not push a body past the ceiling by arriving repeatedly.
		local before = root.AssemblyLinearVelocity
		local after = before + direction * speed

		if after.Magnitude > ceiling and after.Magnitude > before.Magnitude then
			after = after.Unit * math.max(before.Magnitude, ceiling)
		end

		root.AssemblyLinearVelocity = after

		if (spec.Spin or 0) > 0 then
			local axis = Vector3.yAxis:Cross(direction)
			if axis.Magnitude > 0.001 then
				root.AssemblyAngularVelocity += axis.Unit * (spec.Spin * falloff)
			end
		end

		pushed += 1
	end

	return pushed
end

-- pulls loose pieces into a point and swallows them once they arrive. used by the
-- black hole: the carve has already taken the footing out, and this is what makes
-- the fallen chunks travel into the void instead of dropping at the player's feet.
-- one extra break per piece that the hole shakes loose, so the same collapse
-- arrives as two chunks instead of one. generation 0 only: the child is the second
-- piece and must not be split again.
function VoxelDebrisService:SplitNear(origin: Vector3, radius: number, limit: number): number
	if radius <= 0 or not self._query or not VoxelConfig.Fracture.Split then
		return 0
	end

	local split = 0
	local seen = {}

	for _, bound in Workspace:GetPartBoundsInRadius(origin, radius, self._query) do
		local record = self._byPart[bound]
		if not record or seen[record] or record.HoleSplit or (record.Generation or 0) ~= 0 then
			continue
		end
		seen[record] = true
		if record.Root.Anchored or not self:_canFracture(record) then
			continue
		end

		record.HoleSplit = true
		if self:Fracture(record, origin) then
			split += 1
			if split >= (limit or 2) then
				break
			end
		end
	end

	return split
end

-- eases loose pieces toward the point instead of stamping a speed on them, so a
-- chunk that just fell still has time to turn around and drift in.
function VoxelDebrisService:Deflect(origin: Vector3, radius: number, speed: number): number
	if radius <= 0 or speed <= 0 or not self._query then
		return 0
	end

	local seen = {}
	local pushed = 0
	for _, bound in Workspace:GetPartBoundsInRadius(origin, radius, self._query) do
		local record = self._byPart[bound]
		local root = record and record.Root
		if not record or seen[record] or not root or not root.Parent or root.Anchored then
			continue
		end
		seen[record] = true
		local away = root.AssemblyCenterOfMass - origin
		if away.Magnitude < 0.4 then
			away = Vector3.new(1, 0.2, 0)
		end
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity:Lerp(away.Unit * speed, 0.2)
		pushed += 1
	end
	return pushed
end

function VoxelDebrisService:Yank(origin: Vector3, radius: number, velocity: Vector3): number
	if radius <= 0 or not self._query then
		return 0
	end

	local seen = {}
	local pushed = 0
	for _, bound in Workspace:GetPartBoundsInRadius(origin, radius, self._query) do
		local record = self._byPart[bound]
		local root = record and record.Root
		if not record or seen[record] or not root or not root.Parent or root.Anchored then
			continue
		end
		seen[record] = true
		root.AssemblyLinearVelocity = velocity
		pushed += 1
	end
	return pushed
end

function VoxelDebrisService:Pull(origin: Vector3, radius: number, speed: number, eat: number, sharp: boolean?): number
	if radius <= 0 or speed <= 0 or not self._query then
		return 0
	end

	local swallowed = 0
	local seen = {}

	for _, bound in Workspace:GetPartBoundsInRadius(origin, radius, self._query) do
		local record = self._byPart[bound]
		local root = record and record.Root
		if not record or seen[record] or not root or not root.Parent or root.Anchored then
			continue
		end
		seen[record] = true

		local offset = origin - root.AssemblyCenterOfMass
		local distance = offset.Magnitude
		if distance <= (eat or 6) then
			self:_discard(record)
			swallowed += 1
			continue
		end

		if sharp then
			root.AssemblyLinearVelocity = offset.Unit * speed
		else
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity:Lerp(offset.Unit * speed, 0.06)
		end
		root.AssemblyAngularVelocity *= 0.92
	end

	return swallowed
end

function VoxelDebrisService:SlashAt(
	blade: CFrame,
	half: Vector3,
	strength: number?,
	credit: number?
): (number, number)
	local push = strength or 1
	local centre = blade * CFrame.new(0, 0, -half.Z)

	local touched = {}
	for _, part in Workspace:GetPartBoundsInBox(centre, half * 2, self._query) do
		local record = self._byPart[part]
		if record and record.Root.Parent then
			touched[record] = true
		end
	end

	local removed, material = 0, 0

	for record in touched do
		local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
		local box = delta:Inverse() * centre

		local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = box:GetComponents()
		local extent = Vector3.new(
			math.abs(r00) * half.X + math.abs(r01) * half.Y + math.abs(r02) * half.Z,
			math.abs(r10) * half.X + math.abs(r11) * half.Y + math.abs(r12) * half.Z,
			math.abs(r20) * half.X + math.abs(r21) * half.Y + math.abs(r22) * half.Z
		)

		local minX, minY, minZ = VoxelStore.WorldToCell(box.Position - extent)
		local maxX, maxY, maxZ = VoxelStore.WorldToCell(box.Position + extent)

		local dirty = {}
		local removedKeys = {}

		for ckey, chunk in record.Chunks do
			local baseX, baseY, baseZ = chunk.Cx * CHUNK, chunk.Cy * CHUNK, chunk.Cz * CHUNK
			local fromX = math.max(minX, baseX)
			local fromY = math.max(minY, baseY)
			local fromZ = math.max(minZ, baseZ)
			local toX = math.min(maxX, baseX + CHUNK - 1)
			local toY = math.min(maxY, baseY + CHUNK - 1)
			local toZ = math.min(maxZ, baseZ + CHUNK - 1)

			for x = fromX, toX do
				for y = fromY, toY do
					for z = fromZ, toZ do
						local key = VoxelStore.CellKey(x, y, z)
						local id = record.Cells[key]
						if id then
							local point = box:PointToObjectSpace(VoxelStore.CellToWorld(x, y, z))
							if
								math.abs(point.X) <= half.X
								and math.abs(point.Y) <= half.Y
								and math.abs(point.Z) <= half.Z
							then
								record.Cells[key] = nil
								record.Count -= 1
								removed += 1
								material = id
								dirty[ckey] = true
								table.insert(removedKeys, key)
							end
						end
					end
				end
			end
		end

		if #removedKeys > 0 then
			self:_settle(record, delta, dirty, removedKeys, centre.Position, push, credit)
		end
	end

	return removed, material
end



-- SPLIT WITHOUT WALKING THE PART THAT OBVIOUSLY SURVIVED.
--
-- a carve can only disconnect material next to the crater, so the search starts at the
-- crater and never touches the rest of the piece.
--
-- it leans on an invariant this service already holds: a record is ALWAYS one connected
-- component before a carve. _emit is handed a component, and after a split record.Cells
-- is set to one. so every component a carve creates must contain a cell that was
-- touching a removed cell -- if it did not, it was already separate, which the
-- invariant forbids. seeding from the rim therefore finds all of them.
--
-- checked before porting: the only path here that could write a possibly-disconnected
-- cell set is inside Fracture, and Fracture is disabled in this game. enable it and
-- this assumption needs re-examining.
--
-- one frontier per rim cell, stepped ROUND ROBIN, with union-find joining them as they
-- meet. a set is finished once every frontier in it runs dry, because then nothing but
-- empty space bounds it. the moment only ONE set is still open, that set is "everything
-- else" -- it needs no traversal at all, and it is the big one, so the whole cost of
-- the old flood disappears.
--
-- round robin is what makes that safe rather than merely fast: stepping every frontier
-- equally means the SMALLEST component always runs dry first, so cost tracks the piece
-- that broke off rather than the piece it broke off from. a budget-and-abandon scheme
-- was rejected for this -- two halves of equal size would both exceed any budget and
-- the split would be missed, which is a floating building.
--
-- returns nil when the rim is unusable, and the caller falls back to the full flood.
function VoxelDebrisService:_splitFromRim(cells: { [number]: number }, count: number, seeds: { number })
	local seedOf = {}
	local parent = {}
	local list = {}
	local total = 0

	for _, key in seeds do
		if cells[key] and not seedOf[key] then
			total += 1
			seedOf[key] = total
			parent[total] = total
			list[total] = key
		end
	end

	if total == 0 then
		return nil
	end

	-- one rim cell means one component, by the invariant above
	if total == 1 then
		return { { Cells = cells, Count = count } }
	end

	local function find(a: number): number
		local root = a
		while parent[root] ~= root do
			root = parent[root]
		end
		while parent[a] ~= root do
			parent[a], a = root, parent[a]
		end
		return root
	end

	-- rim cells that TOUCH are in the same component, no flooding required to know it.
	--
	-- this is the fast path and it is the one that matters, because the rim of an
	-- ordinary punch is a contiguous shell -- so it collapses to a single group and,
	-- by the invariant, a single group of seeds means a single component. the common
	-- case therefore answers without walking one cell of the piece.
	--
	-- it also caps the frontier count for the cases that do have to flood. a clean
	-- slice leaves ~2,000 rim cells in two flat faces; without this they are two
	-- thousand separate frontiers, each with its own queue and union-find traffic,
	-- and that overhead alone made bisection slower than the flood it replaced.
	local groups = total

	for id = 1, total do
		local x, y, z = unpackKey(list[id])

		for _, offset in NEIGHBOURS do
			local other = seedOf[VoxelStore.CellKey(x + offset[1], y + offset[2], z + offset[3])]
			if other then
				local mine, theirs = find(id), find(other)
				if mine ~= theirs then
					parent[theirs] = mine
					groups -= 1
				end
			end
		end
	end

	if groups == 1 then
		return { { Cells = cells, Count = count } }
	end

	local owner = {}
	local queueX, queueY, queueZ, head, tail = {}, {}, {}, {}, {}
	local live = {}

	for id = 1, total do
		local root = find(id)
		local key = list[id]
		owner[key] = root

		if not queueX[root] then
			queueX[root], queueY[root], queueZ[root] = {}, {}, {}
			head[root], tail[root] = 1, 0
			table.insert(live, root)
		end

		local put = tail[root] + 1
		tail[root] = put
		queueX[root][put], queueY[root][put], queueZ[root][put] = unpackKey(key)
	end

	local open = groups
	local finished = {}
	local step = 1

	while open > 1 do
		local write = 0
		local advanced = false

		for read = 1, #live do
			local id = live[read]
			local keep = false

			if find(id) == id then
				local qx, qy, qz = queueX[id], queueY[id], queueZ[id]

				for _ = 1, step do
					local at = head[id]
					if at > tail[id] then
						break
					end

					advanced = true

					local x, y, z = qx[at], qy[at], qz[at]
					head[id] = at + 1

					for _, offset in NEIGHBOURS do
						local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
						local nkey = VoxelStore.CellKey(nx, ny, nz)

						if cells[nkey] then
							local claim = owner[nkey]

							if not claim then
								owner[nkey] = id
								local put = tail[id] + 1
								tail[id] = put
								qx[put], qy[put], qz[put] = nx, ny, nz
							else
								local theirs = find(claim)
								if theirs ~= id then
									-- the loser's unexplored frontier has to come with it, or the
									-- merged component reports itself complete while part of its
									-- boundary was never walked
									parent[theirs] = id
									open -= 1

									for spare = head[theirs], tail[theirs] do
										local put = tail[id] + 1
										tail[id] = put
										qx[put] = queueX[theirs][spare]
										qy[put] = queueY[theirs][spare]
										qz[put] = queueZ[theirs][spare]
									end

									head[theirs] = tail[theirs] + 1
								end
							end
						end
					end
				end

				if head[id] <= tail[id] then
					keep = true
				else
					table.insert(finished, id)
					open -= 1
				end
			end

			if keep then
				write += 1
				live[write] = id
			end

			if open <= 1 then
				for ahead = read + 1, #live do
					write += 1
					live[write] = live[ahead]
				end
				break
			end
		end

		for index = #live, write + 1, -1 do
			live[index] = nil
		end

		if not advanced then
			break
		end

		if step < FRONTIER_STEP then
			step = math.min(step * 2, FRONTIER_STEP)
		end
	end

	if #finished == 0 then
		return { { Cells = cells, Count = count } }
	end

	local byRoot = {}
	for _, root in finished do
		byRoot[root] = { Cells = {}, Count = 0 }
	end

	-- only the finished components were walked to completion, so only their cells are
	-- fully present in owner. the survivor is whatever is left in the original table.
	for key, id in owner do
		local piece = byRoot[find(id)]
		if piece then
			piece.Cells[key] = cells[key]
			piece.Count += 1
		end
	end

	local pieces = {}
	local detached = 0

	for _, root in finished do
		local piece = byRoot[root]
		if piece.Count > 0 then
			for key in piece.Cells do
				cells[key] = nil
			end
			detached += piece.Count
			table.insert(pieces, piece)
		end
	end

	if detached == 0 then
		return { { Cells = cells, Count = count } }
	end

	if count - detached > 0 then
		table.insert(pieces, 1, { Cells = cells, Count = count - detached })
	end

	return pieces
end

function VoxelDebrisService:_split(cells: { [number]: number }, count: number)
	local seedKey = next(cells)
	if not seedKey then
		return {}
	end

	local visited = {}
	local first = { Cells = {}, Count = 1 }
	local seedX, seedY, seedZ = unpackKey(seedKey)
	local stackX, stackY, stackZ = { seedX }, { seedY }, { seedZ }
	local top = 1

	visited[seedKey] = true
	first.Cells[seedKey] = cells[seedKey]

	while top > 0 do
		local x, y, z = stackX[top], stackY[top], stackZ[top]
		top -= 1

		for _, offset in NEIGHBOURS do
			local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
			local key = VoxelStore.CellKey(nx, ny, nz)
			if not visited[key] and cells[key] then
				visited[key] = true
				first.Cells[key] = cells[key]
				first.Count += 1
				top += 1
				stackX[top], stackY[top], stackZ[top] = nx, ny, nz
			end
		end
	end

	if first.Count == count then
		return { first }
	end

	local pieces = { first }

	for key, id in cells do
		if not visited[key] then
			local piece = { Cells = {}, Count = 1 }
			local px, py, pz = unpackKey(key)
			stackX, stackY, stackZ = { px }, { py }, { pz }
			top = 1
			visited[key] = true
			piece.Cells[key] = id

			while top > 0 do
				local x, y, z = stackX[top], stackY[top], stackZ[top]
				top -= 1

				for _, offset in NEIGHBOURS do
					local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
					local nkey = VoxelStore.CellKey(nx, ny, nz)
					if not visited[nkey] and cells[nkey] then
						visited[nkey] = true
						piece.Cells[nkey] = cells[nkey]
						piece.Count += 1
						top += 1
						stackX[top], stackY[top], stackZ[top] = nx, ny, nz
					end
				end
			end

			table.insert(pieces, piece)
		end
	end

	return pieces
end

function VoxelDebrisService:_index(record)
	local chunks = {}

	for key in record.Cells do
		local x, y, z = unpackKey(key)
		local ckey = chunkKeyFor(x, y, z)
		local chunk = chunks[ckey]
		if not chunk then
			chunk = {
				Cx = math.floor(x / CHUNK),
				Cy = math.floor(y / CHUNK),
				Cz = math.floor(z / CHUNK),
				Parts = record.Chunks[ckey] and record.Chunks[ckey].Parts or {},
				Welds = record.Chunks[ckey] and record.Chunks[ckey].Welds or {},
				Boxes = record.Chunks[ckey] and record.Chunks[ckey].Boxes or {},
			}
			chunks[ckey] = chunk
		end
	end

	for ckey, old in record.Chunks do
		if not chunks[ckey] then
			for _, part in old.Parts do
				self._byPart[part] = nil
				part:Destroy()
			end
			for _, weld in old.Welds do
				weld:Destroy()
			end
		end
	end

	record.Chunks = chunks
end

function VoxelDebrisService:_refresh(record, delta: CFrame, dirty: { [number]: boolean }?)
	for ckey, chunk in record.Chunks do
		if not dirty or dirty[ckey] then
			self:_rebuildChunk(record, chunk, delta)
		end
	end
end

function VoxelDebrisService:_rebuildChunk(record, chunk, delta: CFrame)
	local cells = record.Cells
	local baseX, baseY, baseZ = chunk.Cx * CHUNK, chunk.Cy * CHUNK, chunk.Cz * CHUNK

	local boxes = BoxMesher.Build(CHUNK, CHUNK, CHUNK, function(lx, ly, lz)
		return cells[VoxelStore.CellKey(baseX + lx, baseY + ly, baseZ + lz)]
	end)

	local hubBase = record.BaseCFrame:Inverse()

	local function describe(box): (Vector3, CFrame, any)
		local material = VoxelPalette.Get(box.Id)
		local cframe, size = VoxelStore.BoxToWorld(
			baseX + box.X,
			baseY + box.Y,
			baseZ + box.Z,
			box.SizeX,
			box.SizeY,
			box.SizeZ
		)
		return size, cframe, material
	end

	local previousBoxes = chunk.Boxes
	local held = {}
	for index, box in previousBoxes do
		held[boxKey(box)] = index
	end

	local parts, welds = {}, {}
	local claimed = {}

	for index, box in boxes do
		local match = held[boxKey(box)]
		if match and not claimed[match] and chunk.Parts[match] then
			claimed[match] = true
			parts[index] = chunk.Parts[match]
			welds[index] = chunk.Welds[match]
		end
	end

	local spare = {}
	for index, part in chunk.Parts do
		if not claimed[index] then
			table.insert(spare, index)
		end
	end

	local nextSpare = 1

	for index, box in boxes do
		if not parts[index] then
			local size, cframe, material = describe(box)

			if nextSpare <= #spare then
				local from = spare[nextSpare]
				nextSpare += 1

				local part = chunk.Parts[from]
				part.CollisionGroup = VoxelConfig.DebrisGroup
				if VoxelConfig.NamePartsByMaterial then
					part.Name = material.Name
				end
				part.Size = size
				part.Color = material.Color
				part.Material = material.Material
				-- assigned even when blank. a variant is NOT cleared by changing
				-- Material -- verified -- so a spare handed a plain material would keep
				-- wearing the texture of the one it used to be.
				part.MaterialVariant = material.Variant or ""
				part.Transparency = material.Transparency or 0
				part.Reflectance = material.Reflectance or 0
				part.TopSurface = material.TopSurface
				part.BottomSurface = material.BottomSurface
				part.LeftSurface = material.LeftSurface
				part.RightSurface = material.RightSurface
				part.FrontSurface = material.FrontSurface
				part.BackSurface = material.BackSurface
				-- reassigned with the material. a spare part comes back as whatever the
				-- new box needs, and without this it keeps the density of the material
				-- it used to be.
				part.CustomPhysicalProperties = physicsFor(material.Material)

				-- moved explicitly, not left to the weld. a recycled part is being
				-- handed a different box, and on a FALLING assembly the weld would
				-- carry it there on the next simulation step -- but an anchored one is
				-- never simulated, so the weld is inert and the part would keep its old
				-- position with its new size. that is the stray slab that appeared
				-- across an angled wall after a punch, and never on fallen debris.
				part.CFrame = delta * cframe

				local weld = chunk.Welds[from]
				weld.C0 = hubBase * cframe

				parts[index] = part
				welds[index] = weld
			else
				local part = Instance.new("Part")
				if VoxelConfig.NamePartsByMaterial then
					part.Name = material.Name
				end
				part.CollisionGroup = VoxelConfig.DebrisGroup
				part.Size = size
				part.CFrame = delta * cframe
				part.Anchored = record.Anchored
				part.Color = material.Color
				part.Material = material.Material
				if material.Variant ~= "" and material.Variant ~= nil then
					part.MaterialVariant = material.Variant
				end
				part.Transparency = material.Transparency or 0
				part.Reflectance = material.Reflectance or 0
				part.TopSurface = material.TopSurface
				part.BottomSurface = material.BottomSurface
				part.LeftSurface = material.LeftSurface
				part.RightSurface = material.RightSurface
				part.FrontSurface = material.FrontSurface
				part.BackSurface = material.BackSurface
				part.CastShadow = VoxelConfig.CastShadows
				part.CanTouch = false
				part.EnableFluidForces = false
				part.CustomPhysicalProperties = physicsFor(material.Material)
				part.Parent = record.Model
				self._byPart[part] = record

				local weld = Instance.new("Weld")
				weld.Part0 = record.Root
				weld.Part1 = part
				weld.C0 = hubBase * cframe
				weld.C1 = CFrame.identity
				-- parented to its own part, not to the Hub. a weld then dies with
				-- the thing it holds, which means a fracture never has to move it,
				-- and a Hub being destroyed can never orphan another assembly's
				-- welds the way it once did.
				weld.Parent = part

				parts[index] = part
				welds[index] = weld
			end
		end
	end

	for index = nextSpare, #spare do
		local from = spare[index]
		local part = chunk.Parts[from]
		self._byPart[part] = nil
		part:Destroy()
		chunk.Welds[from]:Destroy()
	end

	chunk.Parts = parts
	chunk.Welds = welds
	chunk.Boxes = boxes
end

function VoxelDebrisService:_emit(
	cells: { [number]: number },
	count: number,
	delta: CFrame,
	velocity: Vector3,
	angular: Vector3,
	origin: Vector3,
	strength: number,
	credit: number?,
	generation: number?
)
	if count <= 0 then
		return
	end

	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
	local sumX, sumY, sumZ = 0, 0, 0

	for key in cells do
		local x, y, z = unpackKey(key)
		minX = math.min(minX, x)
		minY = math.min(minY, y)
		minZ = math.min(minZ, z)
		maxX = math.max(maxX, x)
		maxY = math.max(maxY, y)
		maxZ = math.max(maxZ, z)
		sumX += x
		sumY += y
		sumZ += z
	end

	local span = (maxX - minX + 1) * (maxY - minY + 1) * (maxZ - minZ + 1)
	if span > VoxelConfig.MaxDebrisVolume then
		self._log:Warn(`dropped a {count} cell piece, bounding volume too large to mesh`)
		return
	end

	local model = Instance.new("Model")
	model.Name = "Assembly"

	local centre = VoxelStore.CellToWorld(sumX / count, sumY / count, sumZ / count)

	local root = Instance.new("Part")
	root.Name = "Hub"
	root.Size = Vector3.one * 0.2
	root.CFrame = delta * CFrame.new(centre)
	root.Anchored = true
	root.Massless = true
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model

	local record = {
		Model = model,
		Root = root,
		BaseCFrame = CFrame.new(centre),
		Centre = delta * centre,
		Cells = cells,
		Count = count,
		Chunks = {},
		Anchored = true,
		Credit = credit,
		Generation = generation or 0,
	}

	record.Heavy, record.Middle, record.Span = heavySide(centre, minX, maxX, minY, maxY, minZ, maxZ)
	shapeQueryBound(record)

	model.PrimaryPart = root
	self._byPart[root] = record

	self:_index(record)
	self:_refresh(record, delta, nil)

	model.Parent = self._folder
	self._records[model] = record
	self:_track(record)

	task.spawn(function()
		RunService.Heartbeat:Wait()
		if not record.Model.Parent then
			return
		end

		record.Anchored = false
		root.Anchored = false
		for _, chunk in record.Chunks do
			for _, part in chunk.Parts do
				part.Anchored = false
			end
		end

		self:_kick(record, origin, velocity, angular, true, strength)
	end)

	self:_age(record)

	-- handed back so a caller that MADE this piece deliberately -- a rip, rather than
	-- a collapse shedding fragments -- can take hold of it
	return record
end

function VoxelDebrisService:BuildQueue(): number
	return #self._building
end

-- one fused pass instead of three. building the cell dictionary, measuring the
-- bounds and centroid, and collecting the chunk map were three separate walks of
-- the same cells, and on a 202,176 cell wall they cost 28.4, 12.0 and 16.6 ms.
-- none of it could be budgeted because all three had to finish before the first
-- chunk could be meshed.
function VoxelDebrisService:_load(job, clock: number): boolean
	local component = job.Component
	local cells = job.Cells
	local chunkKeys = job.ChunkKeys
	local total = #component
	local index = job.Index

	while index <= total do
		local cell = component[index]
		index += 1

		local x, y, z = cell[1], cell[2], cell[3]
		local key = VoxelStore.CellKey(x, y, z)

		if cells[key] == nil then
			cells[key] = cell[4]
			job.Count += 1

			if x < job.MinX then job.MinX = x end
			if y < job.MinY then job.MinY = y end
			if z < job.MinZ then job.MinZ = z end
			if x > job.MaxX then job.MaxX = x end
			if y > job.MaxY then job.MaxY = y end
			if z > job.MaxZ then job.MaxZ = z end

			job.SumX += x
			job.SumY += y
			job.SumZ += z
			chunkKeys[chunkKeyFor(x, y, z)] = true
		end

		-- the clock itself is not free at this rate, so it is read per batch
		if index % 4096 == 0 and os.clock() - clock >= VoxelConfig.DebrisBudget then
			job.Index = index
			return false
		end
	end

	job.Index = index
	return true
end

function VoxelDebrisService:_create(job): boolean
	local count = job.Count
	if count <= 0 then
		return false
	end

	local span = (job.MaxX - job.MinX + 1) * (job.MaxY - job.MinY + 1) * (job.MaxZ - job.MinZ + 1)
	if span > VoxelConfig.MaxDebrisVolume then
		self._log:Warn(`dropped a {count} cell piece, bounding volume too large to mesh`)
		return false
	end

	local model = Instance.new("Model")
	model.Name = "Assembly"

	local centre = VoxelStore.CellToWorld(job.SumX / count, job.SumY / count, job.SumZ / count)
	local heavy, middle, span = heavySide(centre, job.MinX, job.MaxX, job.MinY, job.MaxY, job.MinZ, job.MaxZ)

	local root = Instance.new("Part")
	root.Name = "Hub"
	root.Size = Vector3.one * 0.2

	-- Frame is how an ALIGNED record carries its rotation. delta works out as
	-- Root.CFrame * BaseCFrame:Inverse(), and BaseCFrame is CFrame.new(centre), so
	-- putting Frame * centre on the root makes delta exactly Frame -- which maps the
	-- record's own local grid onto where the part actually sits, rotation included.
	--
	-- an ordinary collapse leaves Frame nil and gets the unrotated behaviour it
	-- always had.
	root.CFrame = if job.Frame then job.Frame * CFrame.new(centre) else CFrame.new(centre)
	root.Anchored = true
	root.Massless = true
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model

	local record = {
		Model = model,
		Root = root,
		BaseCFrame = CFrame.new(centre),
		Centre = centre,
		Cells = job.Cells,
		Count = count,
		Chunks = {},
		Anchored = true,
		Credit = job.Credit,
		Generation = 0,
		Hinge = job.Hinge,
		Heavy = heavy,
		Middle = middle,
		Span = span,
	}

	shapeQueryBound(record)

	-- built from the keys the load pass already collected, so _index never has to
	-- walk the cells a second time
	local pending = {}
	for ckey in job.ChunkKeys do
		local cx, cy, cz = unpackKey(ckey)
		record.Chunks[ckey] = { Cx = cx, Cy = cy, Cz = cz, Parts = {}, Welds = {}, Boxes = {} }
		table.insert(pending, ckey)
	end

	model.PrimaryPart = root
	self._byPart[root] = record
	model.Parent = self._folder
	self._records[model] = record
	self:_track(record)

	job.Record = record
	-- identity for a collapse, whose cells are already in world coordinates. an
	-- ALIGNED record's cells are in the part's own local frame, so its parts have to
	-- be placed back through that frame -- without this they are built at their raw
	-- local positions, which is a pile of geometry sitting on the world origin.
	job.Delta = job.Frame or CFrame.identity
	job.Velocity = Vector3.zero
	job.Angular = Vector3.zero
	job.Pending = pending
	job.Index = 1
	job.Phase = "mesh"

	return true
end

function VoxelDebrisService:_build()
	if #self._building == 0 then
		return
	end

	local clock = os.clock()

	while #self._building > 0 do
		local job = self._building[1]

		if job.Phase == "load" then
			if not self:_load(job, clock) then
				return
			end
			if not self:_create(job) then
				table.remove(self._building, 1)
				continue
			end
			if os.clock() - clock >= VoxelConfig.DebrisBudget then
				return
			end
		end

		local record = job.Record

		if not record.Model.Parent then
			table.remove(self._building, 1)
			continue
		end

		while job.Index <= #job.Pending do
			-- a carve landing mid build can restructure the chunk map, so a key
			-- that has gone is skipped rather than assumed present
			local chunk = record.Chunks[job.Pending[job.Index]]
			job.Index += 1

			if chunk then
				self:_rebuildChunk(record, chunk, job.Delta)
			end

			if os.clock() - clock >= VoxelConfig.DebrisBudget then
				return
			end
		end

		table.remove(self._building, 1)
		self:_release(job)
	end
end

function VoxelDebrisService:_release(job)
	local record = job.Record
	if not record.Model.Parent then
		return
	end

	-- an aligned record is world geometry that happens to carry its own grid. it is
	-- not released, not kicked and not faded -- it stays exactly where the builder
	-- put it until something removes what is holding it up.
	if job.Hold then
		record.Aligned = true

		-- a new angled part changes who is touching whom, so everything already
		-- standing re-links. without this the parts built first never learn about the
		-- ones built after them.
		self._alignedAt = os.clock()
		for _, other in self._records do
			if other.Aligned and other ~= record then
				other.ContactsDirty = true
			end
		end

		-- flagged rather than computed here. walking a record's cells to find where it
		-- meets the world is ~5 ms on a large one, and doing that inline at the moment
		-- the piece finishes building is a hitch on exactly the frame the geometry
		-- appears. the sweep below picks it up on a later frame instead.
		record.ContactsDirty = true

		if job.OnReady then
			job.OnReady(record)
		end
		return
	end

	record.Anchored = false
	record.Root.Anchored = false
	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			part.Anchored = false
		end
	end

	if job.OnReady then
		job.OnReady(record)
	end

	-- a piece that has been claimed by something else is not free debris: it must
	-- not be shoved, must not break on impact and must not fade out of somebody's
	-- hands
	if record.Held then
		return
	end

	-- a hinged piece is driven by gravity about its pin, and a kick on top of that
	-- only fights the constraint
	if not self:_pin(record) then
		self:_kick(record, job.Origin, job.Velocity, job.Angular, true, job.Strength)
	end

	self:_age(record)
end

function VoxelDebrisService:_pin(record): boolean
	local Hinge = VoxelConfig.Hinge
	local point = record.Hinge

	if not Hinge.Enabled or not point then
		return false
	end
	if record.Count < Hinge.MinCells or record.Count > Hinge.MaxCells then
		return false
	end

	local root = record.Root

	-- the axis is horizontal and square to the line from the joint out to the
	-- mass, so the piece tips away from what was holding it rather than spinning
	-- about its own middle
	local offset = root.AssemblyCenterOfMass - point
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 0.1 then
		return false
	end

	local axis = Vector3.yAxis:Cross(flat.Unit)
	if axis.Magnitude < 0.001 then
		return false
	end

	local frame = CFrame.fromMatrix(point, axis.Unit, Vector3.yAxis)

	local pin = Instance.new("Part")
	pin.Name = "Pin"
	pin.Size = Vector3.one * Hinge.PinSize
	pin.CFrame = frame
	pin.Anchored = true
	pin.Transparency = 1
	pin.CanCollide = false
	pin.CanQuery = false
	pin.CanTouch = false
	pin.Parent = record.Model

	local held = Instance.new("Attachment")
	held.Parent = pin

	local free = Instance.new("Attachment")
	free.CFrame = root.CFrame:Inverse() * frame
	free.Parent = root

	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = held
	hinge.Attachment1 = free
	hinge.ActuatorType = Enum.ActuatorType.None
	hinge.Parent = pin

	record.Pin = pin
	record.Joint = hinge
	record.HingeStart = root.CFrame
	record.HingeAt = os.clock()
	self._hinged[record] = true

	return true
end

function VoxelDebrisService:_unpin(record)
	self._hinged[record] = nil

	if record.Joint then
		record.Joint:Destroy()
		record.Joint = nil
	end
	if record.Pin then
		record.Pin:Destroy()
		record.Pin = nil
	end

	record.Hinge = nil
	self:_track(record)
end

function VoxelDebrisService:_hinges()
	local Hinge = VoxelConfig.Hinge
	local now = os.clock()
	local done = nil

	for record in self._hinged do
		if not record.Model.Parent or not record.Joint then
			done = done or {}
			table.insert(done, record)
			continue
		end

		-- rotation stands in for stress on the joint. a piece that has swung this
		-- far has torn whatever was left holding it, and two CFrames are free to
		-- compare where a joint reaction force is not.
		local turned = record.HingeStart:Inverse() * record.Root.CFrame
		local _, angle = turned:ToAxisAngle()

		-- a piece that has swung and then stopped has landed on something, and
		-- holding it on the pin for the rest of MaxHold leaves it visibly pinned
		-- mid fall. the timeout is only there for one that never moved at all.
		local settled = angle >= Hinge.MinSwing
			and record.Root.AssemblyAngularVelocity.Magnitude < Hinge.SettleSpin

		if angle >= Hinge.BreakAngle or settled or now - record.HingeAt >= Hinge.MaxHold then
			done = done or {}
			table.insert(done, record)
		end
	end

	if not done then
		return
	end

	for _, record in done do
		self:_unpin(record)
	end
end

function VoxelDebrisService:HingeCount(): number
	local count = 0
	for _ in self._hinged do
		count += 1
	end
	return count
end

function VoxelDebrisService:_canFracture(record): boolean
	local Fracture = VoxelConfig.Fracture
	return Fracture.Enabled
		and Fracture.Split
		and record.Count >= Fracture.MinCells
		and record.Generation < Fracture.MaxGeneration
		and not record.Fading
		-- a swinging piece is decelerating against its pin every frame, which the
		-- impact test would read as landing
		and not record.Joint
		-- carried and thrown pieces are owned by the grab mechanic, which decides
		-- itself when they break
		and not record.Held
end

-- membership of the impact poll, which is wider than "can this split". a piece that has
-- fractured its limit can still crumble, because crumbling costs no bodies and rubble
-- that has stopped reacting to being landed on is exactly what a collapse leaves lying
-- about.
--
-- that width is also what lets each impact feature be turned off on its own: a piece
-- stays in the poll while ANY of them still wants it.
--
-- each clause names its own flag on purpose. scarring used to ride on the crumble
-- clause, which meant turning crumbling off silently took world scarring with it -- a
-- record that is not polled is a record that never reports what it landed on, whatever
-- Transfer.Enabled says. with splitting and crumbling both off that stopped being a
-- theoretical coupling and became the live configuration.
function VoxelDebrisService:_eligible(record): boolean
	if record.Fading or record.Joint or record.Held then
		return false
	end

	if self:_canFracture(record) then
		return true
	end

	local Fracture = VoxelConfig.Fracture
	local Crumble = Fracture.Crumble

	if Crumble.Enabled and Crumble.PastGeneration and record.Count >= Crumble.MinCells then
		return true
	end

	-- scarring is about pieces big enough to leave a mark, so it takes the fracture
	-- floor rather than the lower crumble one. that also keeps the poll small: with
	-- crumbling off, only substantial pieces are watched at all.
	return Fracture.Transfer.Enabled and record.Count >= Fracture.MinCells
end

-- one aligned record re-linked per frame. contacts go stale from both directions --
-- the world under a record gets carved away, and the record itself gets cut, which
-- can hand half its contacts to a piece that has since broken off. recomputing is
-- ~5 ms on a large record, so exactly one is done per frame and the rest wait.
--
-- being briefly stale is safe rather than wrong: the flood checks that a contact cell
-- is still solid before stepping onto it, so a stale entry is skipped, never trusted.
-- which other angled parts this one is touching.
--
-- contacts only ever describe where a record meets the WORLD grid, so an angled part
-- resting on another angled part has none -- and would be judged unsupported and
-- dropped. an octagonal pipe is exactly that case: its lower faces reach the ground,
-- its upper ones touch nothing but their neighbours.
--
-- the smaller record's cells are transformed into the larger one's frame, so the walk
-- is over the shorter of the two.
local function sameSet(a, b): boolean
	if a == nil and b == nil then
		return true
	end
	if a == nil or b == nil then
		return false
	end
	for key in a do
		if not b[key] then
			return false
		end
	end
	for key in b do
		if not a[key] then
			return false
		end
	end
	return true
end

function VoxelDebrisService:_neighboursFor(record)
	local found = nil
	local mine = record.Root.CFrame * record.BaseCFrame:Inverse()
	local hereBox, hereSize = worldBounds(record)
	local cell = VoxelStore.CellSize()

	for _, other in self._records do
		if other ~= record and other.Aligned and other.Model.Parent then
			local thereBox, thereSize = worldBounds(other)
			local gap = hereBox - thereBox
			local reach = (hereSize + thereSize) * 0.5 + Vector3.one * (cell * 2)

			-- cheap rejection first: boxes nowhere near each other cannot touch
			if
				math.abs(gap.X) <= reach.X
				and math.abs(gap.Y) <= reach.Y
				and math.abs(gap.Z) <= reach.Z
			then
				local theirs = other.Root.CFrame * other.BaseCFrame:Inverse()
				local intoTheirs = theirs:Inverse()

				local small, big, toBig = record, other, intoTheirs * mine
				if other.Count < record.Count then
					small, big, toBig = other, record, mine:Inverse() * theirs
				end

				local touching = false
				for key in small.Cells do
					local x, y, z = unpackKey(key)
					local at = toBig * VoxelStore.CellToWorld(x, y, z)
					local bx, by, bz = VoxelStore.WorldToCell(at)

					for _, offset in NEIGHBOURS do
						if big.Cells[VoxelStore.CellKey(bx + offset[1], by + offset[2], bz + offset[3])] then
							touching = true
							break
						end
					end
					if touching or big.Cells[VoxelStore.CellKey(bx, by, bz)] then
						touching = true
						break
					end
				end

				if touching then
					found = found or {}
					found[other] = true
				end
			end
		end
	end

	return found
end

function VoxelDebrisService:_contacts()
	local standing = nil
	local dirty = nil
	local linked = true

	for _, record in self._records do
		if record.Aligned and record.Model.Parent then
			-- a record with no Contacts table has never been through RegisterAligned, so
			-- it is not in the bridge graph yet. registration happens one record per
			-- frame, which leaves a freshly spawned set partial for as many frames as it
			-- has members -- and a search run against a partial graph reports whatever it
			-- could not cross as ungrounded.
			if record.Contacts == nil then
				linked = false
			end
			if record.ContactsDirty then
				linked = false
				dirty = dirty or record
			end

			standing = standing or {}
			table.insert(standing, record)
		end
	end

	self._alignedLinked = linked

	-- the expensive half: rebuild the whole contact list. only for a record that has
	-- actually been cut, and only one per frame.
	if dirty then
		dirty.ContactsDirty = nil

		-- captured before ForgetAligned drops them
		local had = dirty.Contacts
		self._world:ForgetAligned(dirty)
		self._world:RegisterAligned(dirty, self._world:ContactsFor(dirty))

		-- whatever was reaching the ground through a part of this record that is now
		-- carved away has just lost that route -- and CARVING A RECORD REMOVES NO WORLD
		-- CELLS, so no carve path runs and nothing else in the system will ever ask.
		-- ReleaseAligned wakes the world when a record comes loose entirely; this is the
		-- same duty for a record that merely lost a piece.
		--
		-- measured: cutting 1,200 cells out of a 2,880-cell record took its contacts
		-- from 280 to 108 and produced zero ResolveAround calls, zero Wake calls and
		-- zero collapses. 172 world cells silently lost their footing.
		--
		-- this is the whole "the angled wall falls and the straight one hangs there"
		-- report. the record's own cut cells are emitted as debris the moment they are
		-- removed, so the angled side always falls; the world leaning on it was waiting
		-- for a search nobody ever seeded. it needed the Slicer to show up because that
		-- is the one tool that cuts deep into both at once.
		if had then
			local kept = {}
			for _, key in dirty.Contacts do
				kept[key] = true
			end

			local lost = nil
			for _, key in had do
				if not kept[key] then
					lost = lost or {}
					table.insert(lost, key)
				end
			end

			if lost then
				self._structure:Wake(lost, dirty.Credit, dirty.Root.Position)
			end
		end

		local was = dirty.Neighbours
		dirty.Neighbours = self:_neighboursFor(dirty)

		-- ONLY when the set actually changed.
		--
		-- propagating unconditionally is an infinite loop: A re-links and marks B dirty,
		-- B re-links and marks A dirty, forever, one per frame, each seeding a
		-- connectivity search. measured at 594 CheckAligned calls in five IDLE seconds
		-- and 5,822 searches queued against a cap of 64.
		if not sameSet(was, dirty.Neighbours) then
			for other in dirty.Neighbours or {} do
				other.ContactsDirty = true
			end
			for other in was or {} do
				other.ContactsDirty = true
			end
		end

		-- and then ask whether what it is now holding on to still reaches the ground.
		-- touching something solid is not the same as being supported by it, and the
		-- difference is a wall left hanging off other wreckage.
		self._structure:CheckAligned(dirty)
		return
	end

	if not standing then
		return
	end

	-- checks that were asked for while the graph was still being assembled, now that it
	-- is whole. one per frame for the same reason the rebuilds are.
	if self:AlignedSettled() then
		for _, record in standing do
			if record.CheckDeferred then
				record.CheckDeferred = nil
				self._structure:CheckAligned(record)
				return
			end
		end
	end

	-- the cheap half, swept round-robin. an aligned record is never seeded into a
	-- connectivity search by its OWN carves -- searches only start from world cells --
	-- so cutting a wall free of the ground would otherwise leave it hanging with
	-- nothing ever asking whether it still had a footing. this asks.
	--
	-- checking existing contacts is a handful of solidity lookups, cheap enough to
	-- run every frame, where rebuilding the list is not.
	local store = self._world:GetStore()
	self._contactCursor = ((self._contactCursor or 0) % #standing) + 1

	if not self:AlignedSettled() then
		return
	end

	-- the whole touching GROUP is asked, not the one record. an upper wall of an
	-- octagon touches no world cell of its own; it is held by the wall below it, and
	-- judging it alone would drop it.
	local record = standing[self._contactCursor]
	for _, member in VoxelDebrisService.Group(record) do
		for _, key in member.Contacts or {} do
			local x, y, z = VoxelStore.UnpackKey(key)
			if store:IsSolid(x, y, z) then
				return
			end
		end
	end

	self:ReleaseAligned(record)
end

-- every angled part reachable from this one through touching neighbours. they behave
-- as one thing for support: if any of them still holds on to the world, none of them
-- is floating.
function VoxelDebrisService.Group(record): { any }
	local seen = { [record] = true }
	local list = { record }
	local index = 1

	while index <= #list do
		local at = list[index]
		index += 1
		for other in at.Neighbours or {} do
			if not seen[other] and other.Aligned and other.Model.Parent then
				seen[other] = true
				table.insert(list, other)
			end
		end
	end

	return list
end

-- an angled part that has lost its footing stops being world geometry and becomes
-- ordinary debris: it drops out of the reachability graph, unanchors, and from then
-- on behaves like anything else that fell. it keeps its own grid, so it stays exactly
-- as angled on the way down as it was standing up.
-- one falling body out of two records. their cells cannot be merged -- each grid is
-- its own -- but a weld between the hubs is all the solver needs, and it is the same
-- reason a collapsed wall is one assembly rather than hundreds of loose parts.
--
-- each keeps its own record, so each stays independently carvable on the way down.
function VoxelDebrisService:Attach(host, guest)
	if not host or not guest or not host.Root.Parent or not guest.Root.Parent then
		return
	end

	local weld = Instance.new("Weld")
	weld.Part0 = host.Root
	weld.Part1 = guest.Root
	weld.C0 = host.Root.CFrame:Inverse() * guest.Root.CFrame
	weld.C1 = CFrame.identity
	-- parented to the guest, so it dies with the thing it holds rather than
	-- outliving it on somebody else's hub
	weld.Parent = guest.Root

	guest.AttachedTo = host
end

-- can this angled part be judged yet? while a structure made of them is still being
-- built it is half there, and half a hexagonal pipe genuinely has faces holding on to
-- nothing. asking before the set is complete gets an answer about a building that
-- does not exist yet.
-- tear a connected lump out of an angled part and hand it back as its own piece.
--
-- the grab normally rips from the world store, which an angled part is not in, so the
-- Hulk would tear a hole in the ground beside a pipe rather than picking the pipe up.
-- this is the same rip done in the record's own frame: flood fill from the grabbed
-- point, remove those cells, and emit them through the record's transform so the lump
-- comes away still angled.
function VoxelDebrisService:RipFrom(record, point: Vector3, radius: number, limit: number?): (number, any)
	if not record or not record.Model.Parent then
		return 0, nil
	end

	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local local_ = delta:Inverse() * point
	local sx, sy, sz = VoxelStore.WorldToCell(local_)

	-- the grab point sits on a surface, so it can land a cell outside the solid
	if not record.Cells[VoxelStore.CellKey(sx, sy, sz)] then
		local found = false
		for step = 1, math.ceil(radius) do
			for _, offset in NEIGHBOURS do
				local nx, ny, nz = sx + offset[1] * step, sy + offset[2] * step, sz + offset[3] * step
				if record.Cells[VoxelStore.CellKey(nx, ny, nz)] then
					sx, sy, sz, found = nx, ny, nz, true
					break
				end
			end
			if found then
				break
			end
		end
		if not found then
			return 0, nil
		end
	end

	local ceiling = limit or math.huge
	local radiusSquared = radius * radius
	local seed = VoxelStore.CellToWorld(sx, sy, sz)

	local taken, dirty, removedKeys = {}, {}, {}
	local visited = { [VoxelStore.CellKey(sx, sy, sz)] = true }
	local stackX, stackY, stackZ = { sx }, { sy }, { sz }
	local top, count = 1, 0

	while top > 0 and count < ceiling do
		local x, y, z = stackX[top], stackY[top], stackZ[top]
		top -= 1

		local key = VoxelStore.CellKey(x, y, z)
		local id = record.Cells[key]
		if id then
			record.Cells[key] = nil
			record.Count -= 1
			taken[key] = id
			count += 1
			dirty[chunkKeyFor(x, y, z)] = true
			table.insert(removedKeys, key)

			for _, offset in NEIGHBOURS do
				local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
				local nkey = VoxelStore.CellKey(nx, ny, nz)
				if not visited[nkey] and record.Cells[nkey] then
					local away = VoxelStore.CellToWorld(nx, ny, nz) - seed
					if away:Dot(away) <= radiusSquared then
						visited[nkey] = true
						top += 1
						stackX[top], stackY[top], stackZ[top] = nx, ny, nz
					end
				end
			end
		end
	end

	if count == 0 then
		return 0, nil
	end

	-- emitted through the record's own transform, so the lump keeps its angle
	local piece = self:_emit(taken, count, delta, Vector3.zero, Vector3.zero, point, 0, record.Credit, 0)

	self:_settle(record, delta, dirty, removedKeys, point, 0, record.Credit)
	if record.Aligned then
		record.ContactsDirty = true
	end

	return count, piece
end

function VoxelDebrisService:AlignedSettled(): boolean
	-- every standing record registered and none waiting to be re-linked, so Group() is
	-- the whole structure and the bridge graph has every crossing in it
	if not self._alignedLinked then
		return false
	end

	-- only aligned builds count. ordinary debris is in the same queue and is always
	-- building during a fight, which used to keep this false for most of a round.
	for _, job in self._building do
		if job.Hold then
			return false
		end
	end

	return os.clock() - (self._alignedAt or 0) >= VoxelConfig.Aligned.SettleTime
end

function VoxelDebrisService:ReleaseAligned(record): boolean
	if not record.Aligned or not record.Model.Parent then
		return false
	end

	record.Aligned = nil

	-- captured before the contacts are dropped. anything that was reaching the ground
	-- through this record has just lost that route, and unlike a carve this removes no
	-- cells -- so without waking them nothing would ever ask, and they hang there.
	local held = record.Contacts
	self._world:ForgetAligned(record)
	if held then
		self._structure:Wake(held, record.Credit, record.Root.Position)
	end

	record.Anchored = false
	record.Root.Anchored = false
	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			part.Anchored = false
		end
	end

	self:_track(record)
	self._log:Info(`an angled part lost its support and came loose, {record.Count} cells`)
	return true
end

function VoxelDebrisService:Claim(record, held: boolean)
	record.Held = held
	self:_track(record)
end

function VoxelDebrisService:Discard(record)
	self:_discard(record)
end




function VoxelDebrisService:_track(record)
	if self:_eligible(record) then
		self._fracturable[record] = true
	else
		self._fracturable[record] = nil
	end
end

function VoxelDebrisService:_plane(record, impact: Vector3?)
	-- measured in cells, not chunks. a piece is almost never chunk aligned, so its
	-- edge chunk can hold a single cell layer, and picking the axis or the cut by
	-- chunk extent then splits 94/6 while looking like it split evenly.
	local min = { math.huge, math.huge, math.huge }
	local max = { -math.huge, -math.huge, -math.huge }

	for key in record.Cells do
		local coords = { unpackKey(key) }
		for axis = 1, 3 do
			local value = coords[axis]
			if value < min[axis] then
				min[axis] = value
			end
			if value > max[axis] then
				max[axis] = value
			end
		end
	end

	local coords = nil
	if impact then
		local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
		coords = { VoxelStore.WorldToCell(delta:Inverse() * impact) }
	end

	-- WHICH WAY the break runs, chosen by where the piece was hit rather than by which
	-- way it happens to be longest.
	--
	-- picking the longest axis is right for a roughly cubic lump and wrong for a wall.
	-- a wall 40 wide by 30 tall by 3 thick always picked its width, so every break was a
	-- vertical line somewhere along its length and the impact only chose WHERE along that
	-- line -- landing on the bottom edge was invisible to it. that is the zig-zag: a cut
	-- unrelated to the contact, following the chunk seams because nothing else guided it.
	--
	-- the axis the impact is furthest off-centre on is the one a chip should come off.
	-- a wall dropped on its base has its contact at the bottom, so height wins and the
	-- break runs horizontally across the base. hit on a corner, the two contenders are
	-- close and whichever is more extreme takes it.
	--
	-- measured as a SHARE of each axis's span, or the longest axis wins by units alone
	-- and nothing changes. axes too thin to cut are skipped, since a cut needs a chunk
	-- boundary inside the piece.
	local axis = nil
	if coords then
		local best = -1
		for index = 1, 3 do
			local reach = max[index] - min[index]
			if reach >= CHUNK then
				local centre = (min[index] + max[index]) * 0.5
				local off = math.abs(coords[index] - centre) / reach
				if off > best then
					best, axis = off, index
				end
			end
		end
	end

	if not axis then
		axis = 1
		for index = 2, 3 do
			if max[index] - min[index] > max[axis] - min[axis] then
				axis = index
			end
		end
	end

	local low, high = min[axis], max[axis]
	local span = high - low
	if span < CHUNK then
		return nil
	end

	-- a cut sends everything at or past chunk c to the child, so both sides only
	-- hold cells when c stays inside these bounds
	local first = math.floor(low / CHUNK) + 1
	local last = math.floor(high / CHUNK)
	if last < first then
		return nil
	end

	-- the impact decides where the break lands, and now it is allowed to mean it.
	--
	-- this used to be clamped to the middle third, on the grounds that a cut on the
	-- contact face "shaves a sliver off, which reads as chipping". that is the correct
	-- description and the wrong conclusion: a wall landing on its corner SHOULD lose
	-- that corner. a tidy half-split is what reads as wrong, because nothing about where
	-- it hit survives into what broke.
	--
	-- the bound is MinPieceCells rather than a fixed fraction, so the limit is "both
	-- halves are still worth being assemblies" instead of an arbitrary third. Bias moves
	-- the cut from the middle towards the impact: 0 restores the old behaviour exactly.
	--
	-- worth knowing it is CHEAPER this way. a mid-piece cut makes two large assemblies;
	-- a corner chip makes one small one and leaves the parent almost untouched, so it
	-- costs fewer parts, fewer welds and a smaller body.
	local middle = low + span / 2
	local target = middle

	if coords then
		target = middle + (coords[axis] - middle) * VoxelConfig.Fracture.ImpactBias
	end

	-- how near an end a cut may land, as a share of the span. the smaller side has to
	-- keep at least MinPieceCells, approximated by its share of the piece since the true
	-- count is not known until the cells are walked.
	local edge = math.max(
		VoxelConfig.Fracture.MinPieceCells / math.max(record.Count, 1),
		VoxelConfig.Fracture.MinSplitShare
	)
	target = math.clamp(target, low + span * edge, high - span * edge)

	return axis, math.clamp(math.floor(target / CHUNK + 0.5), first, last), min, max
end

function VoxelDebrisService:Fracture(record, impact: Vector3?): boolean
	-- checked here as well as in _canFracture, because this is public. both callers
	-- inside the service already gate on _canFracture, so today this is redundant --
	-- but a flag that only holds as long as every caller remembers to ask is not a flag.
	if not VoxelConfig.Fracture.Split then
		return false
	end

	if not record.Model.Parent or record.Root.Anchored then
		return false
	end

	local axis, cut, min, max = self:_plane(record, impact)
	if not axis then
		return false
	end

	local Fracture = VoxelConfig.Fracture
	local parent = record.Root

	-- decided before the partition, because it changes how the seam is allowed to
	-- wander as well as which way the halves are thrown.
	local normal = Vector3.new(
		if axis == 1 then 1 else 0,
		if axis == 2 then 1 else 0,
		if axis == 3 then 1 else 0
	)
	normal = (parent.CFrame:VectorToWorldSpace(normal)).Unit

	local upright = math.abs(normal.Y)
	local turned = 0
	if upright > Fracture.UprightLimit then
		turned = math.clamp(
			(upright - Fracture.UprightLimit) / math.max(1 - Fracture.UprightLimit, 0.001),
			0,
			1
		) * Fracture.UprightSlide
	end

	-- the seam steps along the normal, so it never obstructed a separation that also
	-- ran along the normal -- the far half lifted straight out of its sockets. a
	-- separation turned into the cut plane drives those steps into each other
	-- instead, and the two halves lock. the stagger relaxes by exactly as much as
	-- the push was turned.
	local jitter = math.round(Fracture.SeamJitter * (1 - turned))

	local keepCells, moveCells = {}, {}
	local keepCount, moveCount = 0, 0
	local counts = {}
	local dominant, seen = 0, 0

	-- the seam steps per column instead of running dead flat. the offset is
	-- decided once per column of chunks and reused, so cells and whole chunks
	-- always agree about which side they are on: the break is still chunk
	-- aligned, nothing is bisected, and nothing is re-meshed.
	local first = math.floor(min[axis] / CHUNK) + 1
	local last = math.floor(max[axis] / CHUNK)
	local steps = {}

	local function cutFor(a: number, b: number): number
		local key = a * 8192 + b
		local step = steps[key]
		if step == nil then
			step = math.clamp(cut + math.random(-jitter, jitter), first, last)
			steps[key] = step
		end
		return step
	end

	-- and within a chunk the seam wanders too, so the break face is not a flat
	-- panel. this is the one part that is not free: a chunk the wandering seam
	-- crosses has cells on both sides, so it cannot be handed over whole and both
	-- halves must re-mesh it. the cost is bounded by the AREA of the seam rather
	-- than the volume of the piece, which is why it stays affordable.
	--
	-- perlin rather than a hash, because a hash per cell reads as sandpaper. noise
	-- wanders smoothly, which is what a crack does. seeded per fracture so the
	-- same shape never breaks the same way twice.
	--
	-- math.noise returns roughly -0.5..0.5, not -1..1.
	local rough = Fracture.SeamRoughness
	local scale = Fracture.SeamNoiseScale
	local seedA, seedB = math.random() * 512, math.random() * 512

	local function cutCell(a: number, b: number): number
		local base = cutFor(math.floor(a / CHUNK), math.floor(b / CHUNK)) * CHUNK
		if rough <= 0 then
			return base
		end
		return base + math.noise(seedA + a * scale, seedB + b * scale) * 2 * rough
	end

	local function sideOf(x: number, y: number, z: number): number
		if axis == 1 then
			return x - cutCell(y, z)
		elseif axis == 2 then
			return y - cutCell(x, z)
		end
		return z - cutCell(x, y)
	end

	-- which chunks the seam actually passes through, discovered while partitioning
	local split = {}

	for key, id in record.Cells do
		local x, y, z = unpackKey(key)
		local ckey = chunkKeyFor(x, y, z)
		local moved = sideOf(x, y, z) >= 0

		if moved then
			moveCells[key] = id
			moveCount += 1
		else
			keepCells[key] = id
			keepCount += 1
		end

		local seenSide = split[ckey]
		if seenSide == nil then
			split[ckey] = moved
		elseif seenSide ~= moved then
			split[ckey] = "both"
		end

		local tally = (counts[id] or 0) + 1
		counts[id] = tally
		if tally > seen then
			seen, dominant = tally, id
		end
	end

	if keepCount < Fracture.MinPieceCells or moveCount < Fracture.MinPieceCells then
		return false
	end

	local velocity = parent.AssemblyLinearVelocity
	local angular = parent.AssemblyAngularVelocity

	local model = Instance.new("Model")
	model.Name = "Assembly"

	local root = Instance.new("Part")
	root.Name = "Hub"
	root.Size = Vector3.one * 0.2
	-- the child keeps the parent's creation space frame, which is what makes this
	-- cheap: every weld C0 is expressed against that frame, so handing a part over
	-- is a Part0 write and nothing else
	root.CFrame = parent.CFrame
	root.Anchored = true
	root.Massless = true
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model

	local child = {
		Model = model,
		Root = root,
		BaseCFrame = record.BaseCFrame,
		Centre = record.Centre,
		Cells = moveCells,
		Count = moveCount,
		Chunks = {},
		Anchored = false,
		Credit = record.Credit,
		Generation = record.Generation + 1,
	}

	-- a fractured child had NO bounds at all before this -- no Middle, Span or Heavy --
	-- which is why VoxelGrabService still carries `record.Middle or ...` fallbacks. it
	-- needs them to size its query bound, and computing them also fixes a quiet bug:
	-- the grab was casting from BaseCFrame.Position on anything fractured, and that is
	-- the PARENT's centroid, which can sit nowhere near the child.
	--
	-- one pass over cells the split has already partitioned, and only over the half that
	-- moved.
	local sumX, sumY, sumZ = 0, 0, 0
	local lowX, lowY, lowZ = math.huge, math.huge, math.huge
	local highX, highY, highZ = -math.huge, -math.huge, -math.huge

	for key in moveCells do
		local x, y, z = unpackKey(key)
		sumX += x
		sumY += y
		sumZ += z
		if x < lowX then lowX = x end
		if y < lowY then lowY = y end
		if z < lowZ then lowZ = z end
		if x > highX then highX = x end
		if y > highY then highY = y end
		if z > highZ then highZ = z end
	end

	child.Heavy, child.Middle, child.Span = heavySide(
		VoxelStore.CellToWorld(sumX / moveCount, sumY / moveCount, sumZ / moveCount),
		lowX,
		highX,
		lowY,
		highY,
		lowZ,
		highZ
	)
	shapeQueryBound(child)

	model.PrimaryPart = root
	self._byPart[root] = child

	local keepDirty, moveDirty = {}, {}

	for ckey, chunk in record.Chunks do
		local side = split[ckey]

		if side == "both" then
			-- the seam runs through this chunk, so neither half owns it outright.
			-- the parent keeps its existing parts and re-meshes down to what is
			-- left; the child gets an empty chunk and meshes its share fresh.
			-- these are the only chunks in the whole split that cost anything.
			keepDirty[ckey] = true
			moveDirty[ckey] = true
			child.Chunks[ckey] = { Cx = chunk.Cx, Cy = chunk.Cy, Cz = chunk.Cz, Parts = {}, Welds = {}, Boxes = {} }
		elseif side == true then
			-- nothing is reparented. moving a part between Models makes the client
			-- tear it down and rebuild it, which is visible as a blink at the exact
			-- instant of the break: a split handing over 3 parts produced exactly 3
			-- remove and 3 add events on the client. the parts stay where they are
			-- and only the weld's Part0 changes, which is what actually decides
			-- which assembly a part belongs to.
			for _, part in chunk.Parts do
				self._byPart[part] = child
			end
			for _, weld in chunk.Welds do
				weld.Part0 = root
			end
			child.Chunks[ckey] = chunk
			record.Chunks[ckey] = nil
		end
	end

	record.Cells = keepCells
	record.Count = keepCount

	local delta = parent.CFrame * record.BaseCFrame:Inverse()
	self:_refresh(record, delta, keepDirty)
	self:_refresh(child, delta, moveDirty)

	model.Parent = self._folder
	self._records[model] = child

	record.NextFracture = os.clock() + Fracture.Cooldown
	child.NextFracture = record.NextFracture
	record.Generation += 1

	-- a vertical drop cuts HORIZONTALLY, which points the separation straight up and
	-- down: the lower half is fired into the ground it just landed on and cannot
	-- move, and the upper half hops a few centimetres and settles back onto it. the
	-- break is made, both halves are real assemblies, and all that shows is the seam.
	--
	-- the blocked share is spent along the cut instead, where nothing is in the way,
	-- so the lower slice squirts out from under and the piece above drops. some of
	-- the normal is always kept -- the two faces start coincident, and sliding them
	-- past each other without parting them first only grinds.
	--
	-- the direction within the cut is random per break rather than fixed, or every
	-- flat landing sheds the same way.
	local push = normal
	if turned > 0 then
		local slide = normal:Cross(Vector3.yAxis)
		if slide.Magnitude < 0.001 then
			slide = Vector3.xAxis
		end
		slide = slide.Unit

		local across = normal:Cross(slide).Unit
		local turn = math.random() * math.pi * 2
		slide = (slide * math.cos(turn) + across * math.sin(turn)).Unit

		push = normal:Lerp(slide, turned).Unit
	end
	push = push * (Fracture.Separation * 0.5)

	root.Anchored = false

	-- split by mass, not evenly. equal and opposite VELOCITIES only conserve momentum
	-- when the halves weigh the same, and a 90/10 break is common -- giving both the
	-- same speed there hands the big half nine times the momentum of the small one
	-- and shoves the whole piece sideways. each half instead gets a share
	-- proportional to the OTHER half's mass, which is what makes m1*v1 + m2*v2 cancel.
	--
	-- cells stand in for mass, which is exact here: every cell is the same size and
	-- the same material within a piece.
	--
	-- the 2x keeps Separation meaning what it used to for an even split, where both
	-- shares are 0.5.
	local total = math.max(keepCount + moveCount, 1)
	local childShare = 2 * (keepCount / total)
	local parentShare = 2 * (moveCount / total)

	-- moved apart before it is pushed apart. the halves are cells partitioned either
	-- side of one plane, so their faces start exactly coincident and the solver
	-- resolves that as a stack of contacts and jitters -- separating velocity cannot
	-- help, because the contact is resolved before the velocity has moved anything.
	-- displacing the far half once breaks every one of those contacts on the frame
	-- they were made. scaled the same way, so a small fragment clears further.
	--
	-- along the cut NORMAL, never along push. push may have been turned into the cut
	-- plane above, and a displacement along the cut slides the half down the seam
	-- instead of off it -- which parts nothing and drives it into the staircase the
	-- jitter left.
	root.CFrame = root.CFrame + normal * (Fracture.Gap * childShare)

	root.AssemblyLinearVelocity = velocity + push * childShare
	parent.AssemblyLinearVelocity = velocity - push * parentShare

	-- a break opens like a hinge before it comes apart, so most of the tumble is
	-- about the seam rather than about nothing in particular. the random part is
	-- what stops every split looking like the same animation.
	local seam = push.Unit:Cross(Vector3.yAxis)
	local scatter = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)

	local spin = if seam.Magnitude > 0.001
		then seam.Unit:Lerp(scatter.Unit, 1 - Fracture.SeamHinge)
		else scatter

	if spin.Magnitude > 0.001 then
		spin = spin.Unit * Fracture.Spin
		root.AssemblyAngularVelocity = angular + spin
		parent.AssemblyAngularVelocity = angular - spin
	end

	if Fracture.ServerOwned then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end

	self:_track(record)
	self:_track(child)

	self:_age(child)
	self:_age(record)




	self:_seamFx(record, axis, cut, min, max, dominant, push)

	self._log:Info(
		`split {keepCount + moveCount} cells into {keepCount} and {moveCount}`,
		`on axis {axis} at chunk {cut}, generation {record.Generation}`
	)

	return true
end

function VoxelDebrisService:_seamFx(record, axis: number, cut: number, min, max, material: number, push: Vector3)
	local Fx = VoxelConfig.Fracture.Fx
	if not self._damage or not Fx or Fx.MaxPoints <= 0 then
		return
	end

	-- the two axes the seam runs across. bursts spread along the longer of them,
	-- because a crack thirty studs long puffing once in the middle reads as
	-- nothing happening.
	local across, other = 1, 2
	if axis == 1 then
		across, other = 2, 3
	elseif axis == 2 then
		across, other = 1, 3
	else
		across, other = 1, 2
	end

	if max[other] - min[other] > max[across] - min[across] then
		across, other = other, across
	end

	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local heading = if push.Magnitude > 0.001 then push.Unit else nil

	local span = max[across] - min[across]
	local length = math.max(span, 1) * VoxelStore.CellSize()
	local points = math.clamp(math.ceil(length / Fx.Spacing), 1, Fx.MaxPoints)

	local coords = {}
	coords[axis] = cut * CHUNK
	coords[other] = (min[other] + max[other]) * 0.5

	local spots = {}
	for index = 1, points do
		local along = (index - 0.5) / points
		coords[across] = min[across] + span * along

		local point = delta * VoxelStore.CellToWorld(coords[1], coords[2], coords[3])
		spots[index] = point
			+ Vector3.new(
				(math.random() - 0.5) * Fx.Scatter,
				(math.random() - 0.5) * Fx.Scatter,
				(math.random() - 0.5) * Fx.Scatter
			)
	end

	task.spawn(function()
		for index, point in spots do
			-- only the first is loud. the rest carry the same dust and ejecta with
			-- the sound and the camera shake suppressed.
			self._damage:Announce(point, Fx.Radius, material, heading, Fx.Bias, Fx.Sound, index > 1)

			if index < #spots then
				task.wait(Fx.Stagger)
			end
		end
	end)
end

function VoxelDebrisService:_impacts()
	local Fracture = VoxelConfig.Fracture
	if not Fracture.Enabled then
		return
	end

	local Crumble = Fracture.Crumble
	local Crush = Fracture.Crush
	local now = os.clock()
	local hits = nil
	local fractures, crumbles, crushes = 0, 0, 0

	-- the lowest of the three bars, so one pass serves all of them. anything under it
	-- is not an impact by any reckoning.
	local Transfer = Fracture.Transfer
	local floor = Fracture.MinSpeedDrop
	if Crumble.Enabled and Crumble.MinSpeedDrop < floor then
		floor = Crumble.MinSpeedDrop
	end
	if Transfer.Enabled and Transfer.MinSpeedDrop < floor then
		floor = Transfer.MinSpeedDrop
	end

	for record in self._fracturable do
		local root = record.Root
		if not root.Parent then
			self._fracturable[record] = nil
			continue
		end
		if root.Anchored then
			continue
		end

		-- gated on being able to SPLIT, not on being in the poll.
		--
		-- server ownership exists so the speed drop that triggers a fracture can be read
		-- without a client's smoothing blurring it, and the note on ServerOwned says it
		-- is "a handful of assemblies rather than all of them". that stopped being true
		-- when the poll widened to keep pieces in for crumbling: membership is a 55 cell
		-- floor, so nearly every piece of rubble was having ownership taken off the
		-- player watching it, and server owned debris is replicated at a throttled rate
		-- and interpolated -- which is exactly the "low frame rate but I am not lagging"
		-- that was reported.
		--
		-- with Fracture.Split off nothing can split, so nothing is taken at all.
		if Fracture.ServerOwned and not record.Owned and self:_canFracture(record) then
			record.Owned = true
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		end

		local velocity = root.AssemblyLinearVelocity
		local previous = record.LastVelocity or velocity
		record.LastVelocity = velocity

		-- stamped on first sight rather than at creation, so all three spawn paths
		-- get it without each having to remember to. LastVelocity keeps updating
		-- through the grace, so the first frame after it has a real baseline.
		if not record.Ready then
			record.Ready = now + Fracture.SpawnGrace
		end
		if now < record.Ready then
			continue
		end

		local drop = previous.Magnitude - velocity.Magnitude

		-- transfer now has its own bar rather than borrowing the fracture's, the same
		-- way crumble does. all three are independent because they cost different
		-- amounts: a fracture adds a body, a world scar re-meshes world chunks, a
		-- crumble only re-meshes the piece.
		local hard = Transfer.Enabled and drop >= Transfer.MinSpeedDrop

		-- a piece already crushing keeps going while it is still driving into what it
		-- hit, instead of waiting for another discrete impact to be detected.
		--
		-- it still reports a hard impact though. skipping the whole record while it
		-- crushed meant a piece that crumbled on its first frame of contact could
		-- never scar the ground afterwards: the crush swallowed every later impact,
		-- and the landing left no mark at all.
		if record.Crush then
			local normal = record.Crush.Normal
			local grind = crushes < Crush.MaxPerFrame and self:_crushing(record, velocity, now)
			if grind then
				crushes += 1
			end

			if grind or hard then
				hits = hits or {}
				table.insert(hits, {
					Record = record,
					Course = normal,
					Drop = drop,
					Hard = hard,
					Grind = grind,
				})
			end
			continue
		end

		if drop < floor then
			continue
		end

		local wantsFracture = drop >= Fracture.MinSpeedDrop
			and fractures < Fracture.MaxPerFrame
			and (not record.NextFracture or now >= record.NextFracture)
			and self:_canFracture(record)

		-- no cooldown term. a piece being stopped should shed on every frame it is being
		-- stopped; the cooldown is what made this an event rather than a process.
		local wantsCrumble = Crumble.Enabled
			and drop >= Crumble.MinSpeedDrop
			and crumbles < Crumble.MaxPerFrame
			and record.Count >= Crumble.MinCells

		-- `hard` on its own is enough to make a hit worth reporting.
		--
		-- this used to read `wantsFracture or wantsCrumble`, so a scar could only ever
		-- ride along with one of the other two. with splitting and crumbling both off
		-- nothing was ever added to `hits` and world scarring stopped completely, while
		-- Transfer.Enabled still said it was on -- the record was polled, the impact was
		-- detected, and it was dropped one line before it could be acted on.
		if wantsFracture or wantsCrumble or hard then
			hits = hits or {}
			table.insert(hits, {
				Record = record,
				Course = previous,
				Drop = drop,
				Hard = hard,
				Fracture = wantsFracture,
				Crumble = wantsCrumble,
			})

			if wantsFracture then
				fractures += 1
			end
			if wantsCrumble then
				crumbles += 1
			end

			if fractures >= Fracture.MaxPerFrame and crumbles >= Crumble.MaxPerFrame then
				break
			end
		end
	end

	if not hits then
		return
	end

	-- fracturing inserts into _records, which cannot happen while that table is
	-- being traversed, so the hits are collected first and acted on after
	for _, hit in hits do
		local record = hit.Record
		local contact = self:_contact(record, hit.Course)
		local energy = self:_energy(record, hit.Drop)

		if hit.Hard then
			self:_transfer(record, contact, hit.Course, energy, now)
		end

		-- a grind only ever eats the piece. the world side is the transfer above,
		-- which is gated on a real impact rather than firing on every slice, so a
		-- crush does not dig a shaft into the ground.
		if hit.Grind then
			self:_grind(record, hit.Course)
			continue
		end

		-- no cooldown. this fires every frame the piece is still being stopped, which is
		-- what makes it a continuous carve instead of one bite and a wait -- see the note
		-- in _crumble. the per-frame thickness cap is what bounds it.
		if hit.Crumble then
			self:_crumble(record, contact, hit.Course, hit.Drop)
		end

		if hit.Fracture and not self:Fracture(record, contact) then
			record.NextFracture = now + Fracture.Cooldown
		end
	end
end

function VoxelDebrisService:_energy(record, drop: number): number
	return record.Count * drop * drop * VoxelConfig.Fracture.Transfer.EnergyScale
end

-- the piece giving way where it landed, rather than arriving intact and splitting
-- somewhere tidy. it runs before the fracture so the bite comes out of the contact
-- face first and whatever survives still splits as it always did.
function VoxelDebrisService:_crumble(
	record,
	contact: Vector3?,
	course: Vector3,
	drop: number,
	share: number?
)
	local Crumble = VoxelConfig.Fracture.Crumble
	if not Crumble.Enabled or not contact or not record.Root.Parent then
		return
	end

	if course.Magnitude < 0.001 then
		return
	end
	local heading = course.Unit

	-- HOW MUCH: the motion it just lost, converted straight into material.
	--
	-- this is the dash's model, not an impact model. the dash carves beautifully because
	-- it never detects a hit -- it carves along the path it is ACTUALLY travelling, every
	-- tick, so the carve follows the motion. a landing was built the other way round:
	-- detect a discrete impact, take one bite, then re-qualify the next bite against
	-- physics that has already bounced away. that failed on every axis -- windows
	-- expiring, speed gates skipping, cooldowns refusing -- and it failed because the
	-- event was the wrong thing to hang it on.
	--
	-- a piece being stopped is a piece whose momentum has to go somewhere. spend it on
	-- material: thickness proportional to the speed lost THIS FRAME, applied every frame
	-- it is still being stopped. a wall arriving fast sheds a lot over the frames it
	-- takes to stop; a piece settling gently sheds almost nothing; and it ends when the
	-- deceleration does, with nothing to time out or skip.
	local portion
	if share then
		portion = math.min(share, Crumble.MaxLoss)
	else
		portion = nil
	end

	-- WHERE, and this is the part that was wrong. it used to take a SPHERE at the single
	-- contact point, so a wall landing flat on its long bottom edge lost one round
	-- crater somewhere along it and kept its full height. what a landing should do is
	-- shave the face that hit -- the whole face -- and leave the piece shorter.
	--
	-- _carveSlab already does exactly that for the crush accordion. it takes the contact
	-- as a PLANE and removes what sits behind it, so material comes off evenly across
	-- whatever was touching, and a 30 stud wall that loses a fifth comes back up 24.
	--
	-- the slab also removes the need to inset the contact. a sphere centred on the
	-- surface wastes half of itself in open air and misses entirely on a piece that
	-- tipped; a slab is measured backwards from that surface, so the contact point being
	-- exactly on the face is correct rather than marginal.
	local box, size = orientedBounds(record)
	local along = box:VectorToObjectSpace(heading)
	local half = size * 0.5
	local depth = (math.abs(along.X) * half.X + math.abs(along.Y) * half.Y + math.abs(along.Z) * half.Z) * 2

	-- share of the piece's extent ALONG the blow, which falls out of the share of its
	-- volume: a slab across the whole cross section removes thickness/depth of it.
	--
	local thickness
	if portion then
		thickness = portion * depth
	else
		thickness = drop * Crumble.StudsPerSpeed
	end

	thickness = math.min(thickness, Crumble.MaxSlice, depth * Crumble.MaxLoss)
	if thickness < VoxelStore.CellSize() then
		return
	end

	local removed, material = self:_carveSlab(record, contact, heading, thickness, record.Credit)
	if removed == 0 then
		return
	end

	-- announced at the contact face, which is the point the material leaves from and so
	-- the point the cover has to sit on
	self._damage:Announce(
		contact,
		math.clamp(thickness, Crumble.MinRadius, Crumble.MaxRadius),
		material,
		-heading,
		Crumble.EjectaBias,
		nil,
		nil,
		removed,
		Crumble.Vfx
	)
end

function VoxelDebrisService:_grind(record, course: Vector3)
	local Crush = VoxelConfig.Fracture.Crush
	local contact = self:_contact(record, course)
	if not contact or not record.Root.Parent or record.Count > Crush.MaxSliceCells then
		record.Crush = nil
		return
	end

	local removed, material = self:_carveSlab(record, contact, course.Unit, Crush.SliceThickness, record.Credit)
	if removed == 0 then
		record.Crush = nil
		return
	end

	self._damage:Announce(
		contact,
		Crush.FxRadius,
		material,
		-course.Unit,
		VoxelConfig.Fracture.Crumble.EjectaBias,
		nil,
		true,
		removed
	)
end

-- a slice off the contact face, across the piece's WHOLE cross section, rather than
-- a sphere out of the middle of it.
--
-- this is the difference between an accordion and a dimple. a wall's base is far
-- wider than any bite radius, so a sphere takes a divot and leaves the wall standing
-- on the rest of its base -- it never falls into its own gap, and the crush stalls
-- after one step. removing the entire layer is what actually shortens the piece and
-- lets gravity carry it down into the next one.
--
-- the record's cells are walked directly, which is O(Count). that is affordable
-- because a slice is thin and the walk is one pass with no allocation, but it is why
-- Crush.MaxSliceCells exists.
function VoxelDebrisService:_carveSlab(
	record,
	plane: Vector3,
	normal: Vector3,
	thickness: number,
	credit: number?
): (number, number)
	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local localPlane = delta:PointToObjectSpace(plane)
	local localNormal = delta:VectorToObjectSpace(normal)

	local removed, material = 0, 0
	local dirty, removedKeys = {}, {}

	local function take(x: number, y: number, z: number, key: number, id: number)
		local depth = (VoxelStore.CellToWorld(x, y, z) - localPlane):Dot(localNormal)

		-- cells sit BEHIND the contact plane along the heading, since the plane is the
		-- face that is touching and the piece is the material above it
		if depth <= 0 and depth >= -thickness then
			record.Cells[key] = nil
			record.Count -= 1
			removed += 1
			material = id
			dirty[chunkKeyFor(x, y, z)] = true
			table.insert(removedKeys, key)
		end
	end

	-- small pieces walk their cells directly. culling visits a chunk's whole cell
	-- range, so on anything small that is more probes than there are cells -- see
	-- Crush.CullMinCells for the measured crossover.
	if record.Count < VoxelConfig.Fracture.Crush.CullMinCells then
		for key, id in record.Cells do
			local x, y, z = unpackKey(key)
			take(x, y, z, key, id)
		end

		if removed == 0 then
			return 0, 0
		end

		self:_settle(record, delta, dirty, removedKeys, plane, 0, credit)
		return removed, material
	end

	-- above that, chunks are culled against the slab before any cell is touched. a
	-- chunk is a box, the slice is a slab, and a box-versus-slab test is one dot
	-- product against the chunk's projected radius -- so most of a large piece is
	-- dismissed without ever looking at a cell.
	local cell = VoxelStore.CellSize()
	local reach = (CHUNK * 0.5 * cell)
		* (math.abs(localNormal.X) + math.abs(localNormal.Y) + math.abs(localNormal.Z))

	for _, chunk in record.Chunks do
		local baseX, baseY, baseZ = chunk.Cx * CHUNK, chunk.Cy * CHUNK, chunk.Cz * CHUNK
		local middle = VoxelStore.CellToWorld(
			baseX + CHUNK * 0.5 - 0.5,
			baseY + CHUNK * 0.5 - 0.5,
			baseZ + CHUNK * 0.5 - 0.5
		)
		local reachTo = (middle - localPlane):Dot(localNormal)

		if reachTo - reach <= 0 and reachTo + reach >= -thickness then
			for x = baseX, baseX + CHUNK - 1 do
				for y = baseY, baseY + CHUNK - 1 do
					for z = baseZ, baseZ + CHUNK - 1 do
						local key = VoxelStore.CellKey(x, y, z)
						local id = record.Cells[key]
						if id then
							take(x, y, z, key, id)
						end
					end
				end
			end
		end
	end

	if removed == 0 then
		return 0, 0
	end

	self:_settle(record, delta, dirty, removedKeys, plane, 0, credit)
	return removed, material
end

-- the impact bite opens a crush; the crush is what keeps eating afterwards
function VoxelDebrisService:_startCrush(record, course: Vector3)
	local Crush = VoxelConfig.Fracture.Crush
	if not Crush.Enabled or course.Magnitude < 0.001 then
		return
	end

	local now = os.clock()
	record.Crush = {
		Normal = course.Unit,
		Steps = 0,
		Next = now + Crush.Interval,
		Until = now + Crush.MaxTime,
		Floor = record.Count * (1 - Crush.MaxTotalLoss),
	}
end

-- the crush ends when the piece stops driving into what it hit, which happens on
-- its own as it shortens and the ground takes the weight. the counters are
-- backstops rather than the intended exit.
function VoxelDebrisService:_crushing(record, velocity: Vector3, now: number): boolean
	local Crush = VoxelConfig.Fracture.Crush
	local crush = record.Crush

	if
		not Crush.Enabled
		or crush.Steps >= Crush.MaxSteps
		or now > crush.Until
		or record.Count <= crush.Floor
		or not self:_eligible(record)
	then
		record.Crush = nil
		return false
	end

	if now < crush.Next then
		return false
	end

	-- the FIRST slice is not gated on speed, because nothing has shortened the piece
	-- yet: the impact bite is a sphere, which dimples the contact face without taking
	-- the piece's height, so it is still standing on its base and will never fall on
	-- its own. slice one is what starts the cycle.
	--
	-- from there being stopped only SKIPS a step rather than ending the crush. each
	-- slice leaves the piece hanging over its own gap and gravity has to pull it back
	-- down before it is driving into anything again -- ending there is what made the
	-- whole feature inert on the first attempt.
	if crush.Steps > 0 and velocity:Dot(crush.Normal) < Crush.MinSpeed then
		return false
	end

	crush.Next = now + Crush.Interval
	crush.Steps += 1
	return true
end

-- the impact damaging what it hit rather than only itself. everything up to here
-- knew a piece had STOPPED and never asked what stopped it, which is the whole
-- gap: one query at a contact point that has already been worked out, on an event
-- that is already capped at MaxPerFrame.
--
-- measured in cells rather than in mass, because cells are what both sides store,
-- what the score is paid in and what every budget is written against.
function VoxelDebrisService:_transfer(record, contact: Vector3?, course: Vector3, energy: number, now: number)
	local Transfer = VoxelConfig.Fracture.Transfer
	if not Transfer.Enabled or not contact then
		return
	end

	local heading = if course.Magnitude > 0.001 then course.Unit else nil
	local landed = false

	if Transfer.ToDebris then
		landed = self:_transferDebris(record, contact, energy, now)
	end

	if Transfer.ToWorld and energy >= Transfer.MinWorldEnergy then
		-- probed ALONG the heading, not just around the contact. the contact is the
		-- piece's own leading face, and on the frame an impact registers the piece is
		-- still short of what it is hitting -- a symmetric box around that point finds
		-- nothing but air. measured: a 3,360 cell wall with 11,556 energy against a
		-- threshold of 150 was skipping the world entirely because the probe returned
		-- 0, so a landing left no mark whatever it arrived at.
		local material = self._world:MaterialAt(contact)
		if material == 0 and heading then
			for step = 1, Transfer.ProbeSteps do
				material = self._world:MaterialAt(contact + heading * step)
				if material ~= 0 then
					break
				end
			end
		end

		-- last resort: straight down from the piece's underside. a gentle landing
		-- TIPS rather than falls, so the recorded heading is sideways and the leading
		-- face it picks is a side face -- probing along that finds only air however
		-- far it reaches. gravity is the one direction a landing is always about.
		if material == 0 then
			local box, size = orientedBounds(record)
			local under = box.Position - Vector3.yAxis * (size.Y * 0.5)

			for step = 0, Transfer.ProbeSteps do
				material = self._world:MaterialAt(under - Vector3.yAxis * step)
				if material ~= 0 then
					contact = under
					break
				end
			end
		end

		if material ~= 0 then
			local radius = math.clamp(
				(energy / self._power:Hardness(material)) ^ (1 / 3) * Transfer.CraterScale,
				Transfer.MinCrater,
				Transfer.MaxCrater
			)

			local shape = if Transfer.ShapeImprint then self:_footprint(record, contact, course) else nil

			local removed = if shape
				then self._damage:Imprint(
					shape,
					contact,
					radius,
					record.Credit,
					Transfer.Impulse,
					true,
					heading,
					Transfer.EjectaBias,
					nil,
					"an impact"
				)
				else self._damage:CarveWorld(
					contact,
					radius,
					record.Credit,
					Transfer.Impulse,
					true,
					heading,
					Transfer.EjectaBias,
					nil,
					"an impact"
				)

			landed = landed or removed > 0
		end
	end

	-- a slab that shatters a wall should slow down doing it. without this it ploughs
	-- straight through at the speed it arrived and reads as weightless.
	if landed then
		record.Root.AssemblyLinearVelocity *= Transfer.Retained
	end
end

function VoxelDebrisService:_transferDebris(record, contact: Vector3, energy: number, now: number): boolean
	local Fracture = VoxelConfig.Fracture
	local Transfer = Fracture.Transfer

	local parts = Workspace:GetPartBoundsInRadius(contact, Transfer.QueryRadius, self._contactQuery)
	if #parts == 0 then
		return false
	end

	-- a big assembly is hundreds of parts, so the query returns the same handful of
	-- records over and over. deduped before anything is decided about them.
	local targets, count = {}, 0
	for _, part in parts do
		local other = self._byPart[part]
		if other and other ~= record and not targets[other] then
			targets[other] = true
			count += 1
			if count >= Transfer.MaxTargets then
				break
			end
		end
	end

	local landed = false

	for other in targets do
		local resisting = other.NextFracture and now < other.NextFracture
		if self:_canFracture(other) and not resisting then
			local resistance = other.Count * self._power:Hardness(self:_materialOf(other)) * Transfer.Threshold

			if energy >= resistance then
				landed = true
				if not self:Fracture(other, contact) then
					other.NextFracture = now + Fracture.Cooldown
				end
				self:_kick(other, contact, Vector3.zero, Vector3.zero, false, Transfer.Impulse)
			end
		end
	end

	return landed
end

-- the box the imprint is tested inside: the piece's own footprint, cut down to a
-- slab around the contact so a tall wall stamps its cross section rather than its
-- whole height. clamped on the dominant axis of the heading only, so a falling
-- piece stamps down and one driven sideways stamps in.
function VoxelDebrisService:_footprint(record, contact: Vector3, course: Vector3)
	local Transfer = VoxelConfig.Fracture.Transfer

	local cframe, size = orientedBounds(record)
	local half = size * 0.5
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()

	local reach = Vector3.new(
		math.abs(r00) * half.X + math.abs(r01) * half.Y + math.abs(r02) * half.Z,
		math.abs(r10) * half.X + math.abs(r11) * half.Y + math.abs(r12) * half.Z,
		math.abs(r20) * half.X + math.abs(r21) * half.Y + math.abs(r22) * half.Z
	)

	local low = cframe.Position - reach
	local high = cframe.Position + reach

	local cell = VoxelStore.CellSize()
	local depth = Transfer.ImprintDepth
	local direction = if course.Magnitude > 0.001 then course.Unit else Vector3.yAxis * -1
	local ax, ay, az = math.abs(direction.X), math.abs(direction.Y), math.abs(direction.Z)

	-- the two axes across the heading keep the piece's own footprint. the axis ALONG
	-- it is replaced outright rather than clamped, because the ground being stamped
	-- is outside the piece's bounding box: collision holds the piece at the surface,
	-- so everything worth carving is past where the piece actually is.
	local ahead = depth
	local behind = cell

	if ay >= ax and ay >= az then
		local a, b = contact.Y + direction.Y * ahead, contact.Y - direction.Y * behind
		low = Vector3.new(low.X, math.min(a, b), low.Z)
		high = Vector3.new(high.X, math.max(a, b), high.Z)
	elseif ax >= az then
		local a, b = contact.X + direction.X * ahead, contact.X - direction.X * behind
		low = Vector3.new(math.min(a, b), low.Y, low.Z)
		high = Vector3.new(math.max(a, b), high.Y, high.Z)
	else
		local a, b = contact.Z + direction.Z * ahead, contact.Z - direction.Z * behind
		low = Vector3.new(low.X, low.Y, math.min(a, b))
		high = Vector3.new(high.X, high.Y, math.max(a, b))
	end

	local span = high - low
	if span.X <= 0 or span.Y <= 0 or span.Z <= 0 then
		return nil
	end

	local steps = math.max(1, math.round(depth / cell))

	-- the sweep multiplies the work, so it is counted in the ceiling rather than
	-- left out of it
	if (span.X / cell) * (span.Y / cell) * (span.Z / cell) * (steps + 1) > Transfer.MaxImprintCells then
		return nil
	end

	return {
		Cells = record.Cells,
		Delta = record.Root.CFrame * record.BaseCFrame:Inverse(),
		Low = low,
		High = high,
		Sweep = direction * depth,
		Steps = steps,
	}
end

function VoxelDebrisService:RecordFor(part: Instance?)
	if not part then
		return nil
	end
	return self._byPart[part]
end

function VoxelDebrisService:MaterialOf(record): number
	return self:_materialOf(record)
end

function VoxelDebrisService:_materialOf(record): number
	for _, id in record.Cells do
		return id
	end
	return 0
end

function VoxelDebrisService:_contact(record, course: Vector3): Vector3?
	if course.Magnitude < 0.001 then
		return nil
	end

	-- the contact point is not tracked, because tracking it means collision
	-- connections on every part. the piece was travelling along course when it
	-- stopped, so the face that hit is the one furthest along that heading.
	local cframe, size = orientedBounds(record)
	local heading = course.Unit
	local local_ = cframe:VectorToObjectSpace(heading)
	local half = size * 0.5

	local reach = math.abs(local_.X) * half.X + math.abs(local_.Y) * half.Y + math.abs(local_.Z) * half.Z
	return cframe.Position + heading * reach
end

function VoxelDebrisService:_kick(
	record,
	origin: Vector3,
	velocity: Vector3,
	angular: Vector3,
	replace: boolean,
	strength: number
)
	local root = record.Root
	if not root.Parent or root.Anchored or strength <= 0 then
		return
	end

	-- CHIPPING A LARGE PIECE MUST NOT SHOVE IT -- and the distinction below matters
	-- more than the cap does.
	--
	-- replace=true is a piece breaking free, and that kick IS the topple, so it always
	-- runs. gate it and buildings stop falling over.
	--
	-- replace=false is a carve landing on something that already exists, and it ADDS to
	-- the velocity every single time -- so a laser at twenty ticks a second adds twenty
	-- pushes a second to whatever it is pointed at. on a half-house each push is
	-- individually tiny and none of them ever stops, which is why it creeps rather than
	-- jumps: it walks across the floor over a few seconds of fire.
	if not replace and immovable(record, VoxelConfig.Shockwave) then
		return
	end

	local away = record.Root.Position - origin
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.001 then
		away = Vector3.xAxis
	end
	away = away.Unit

	-- a lopsided piece goes the way its own mass is hanging, not the way the shot
	-- was pointing. blended rather than replaced, because a piece that is evenly
	-- balanced has no heavy side to fall toward and should still be shoved.
	-- stored in creation space, so it has to come through the piece's own rotation
	local heavy = record.Heavy and record.Root.CFrame:VectorToWorldSpace(record.Heavy)
	if heavy and heavy.Magnitude > 0.25 then
		local flat = Vector3.new(heavy.X, 0, heavy.Z)
		local leaned = if flat.Magnitude > 0.001 then away:Lerp(flat.Unit, VoxelConfig.CollapseHeavyBias) else away
		if leaned.Magnitude > 0.001 then
			away = leaned.Unit
		end
	end

	local push = (away + Vector3.yAxis * VoxelConfig.CollapseLift).Unit
	local mass = math.max(root.AssemblyMass, 1)
	local ceiling = VoxelConfig.MaxCollapseSpeed * strength
	local speed = math.min(ceiling, VoxelConfig.CollapseImpulse * strength / mass)

	-- bounded on the RESULT, not on the arrival. the same mistake Shockwave had: a
	-- ceiling per kick is a real ceiling for a weapon that carves once and no ceiling
	-- at all for a beam, which carves twenty five times a second and had every one of
	-- them add another kick's worth.
	--
	-- a piece already moving faster keeps its speed and may be redirected; what it may
	-- not do is be driven past the ceiling by being hit repeatedly.
	local before = if replace then velocity else root.AssemblyLinearVelocity
	local after = before + push * speed

	if after.Magnitude > ceiling and after.Magnitude > before.Magnitude then
		after = after.Unit * math.max(before.Magnitude, ceiling)
	end

	root.AssemblyLinearVelocity = after

	local spinAxis = Vector3.yAxis:Cross(away)
	if spinAxis.Magnitude > 0.001 then
		-- the floor scales with strength now. it did not, so a 5% strength tick earned
		-- a ratio of 0.05 and was handed 0.2 -- four times the spin it had coming, on
		-- every tick, which is exactly what jitter looks like. at full strength this is
		-- unchanged.
		local floor = VoxelConfig.MinCollapseSpin * math.min(strength, 1)
		local ratio = math.max(floor, speed / VoxelConfig.MaxCollapseSpeed)

		local spun = (if replace then angular else root.AssemblyAngularVelocity)
			+ spinAxis.Unit * (VoxelConfig.CollapseSpin * ratio)

		-- and bounded the same way, for the same reason. one kick can contribute at
		-- most CollapseSpin, so that is what repeated kicks may not exceed either.
		local spinCap = VoxelConfig.CollapseSpin
		local held = (if replace then angular else root.AssemblyAngularVelocity).Magnitude

		if spun.Magnitude > spinCap and spun.Magnitude > held then
			spun = spun.Unit * math.max(held, spinCap)
		end

		root.AssemblyAngularVelocity = spun
	end
end

-- the counterpart to VoxelStructureService.CancelWithin, and needed for the same
-- reason: a piece part way through being built out of cells that have since been
-- carved away again is building something nobody will ever see.
--
-- a job far enough along to hold a record already has parts in the world, so it goes
-- through _discard -- the only thing that unhooks them from _byPart and _records as
-- well as destroying them. dropping the job alone would leak the parts.
function VoxelDebrisService:CancelWithin(centre: Vector3, radius: number): number
	local flat = Vector3.new(centre.X, 0, centre.Z)
	local cancelled = 0

	for index = #self._building, 1, -1 do
		local job = self._building[index]
		local record = job.Record
		local at

		if record and record.Root then
			at = record.Root.Position
		else
			local cell = job.Component and job.Component[1]
			at = if cell then VoxelStore.CellToWorld(cell[1], cell[2], cell[3]) else job.Origin
		end

		if at and (Vector3.new(at.X, 0, at.Z) - flat).Magnitude <= radius then
			if record then
				self:_discard(record)
			end
			table.remove(self._building, index)
			cancelled += 1
		end
	end

	return cancelled
end

function VoxelDebrisService:_discard(record)
	self._records[record.Model] = nil
	self._byPart[record.Root] = nil
	self._fracturable[record] = nil
	self._hinged[record] = nil
	-- parts are destroyed one by one rather than by dropping the Model, because a
	-- fractured child leaves its parts in the Model it was split from and dropping
	-- that Model would take them with it. welds are parented to their own part, so
	-- they go with it and never need chasing.
	local dirty = self._dirtyModels

	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			self._byPart[part] = nil
			-- the part's ACTUAL parent, which is not always record.Model -- see above.
			-- marking the record's own Model instead would leave the Model a fracture
			-- was split from standing empty forever.
			local host = part.Parent
			if host then
				dirty[host] = true
			end
			part:Destroy()
		end
	end

	if record.Pin then
		record.Pin:Destroy()
		record.Pin = nil
		record.Joint = nil
	end

	local hub = record.Root.Parent
	if hub then
		dirty[hub] = true
	end
	record.Root:Destroy()
end

-- only the Models that actually lost a part, and once a frame rather than once a
-- discard.
--
-- this used to walk every Model in the debris folder, and every child of each, on
-- every single discard. discards arrive in bursts -- a rubble field reaching the end
-- of its fade together -- so the cost was the number of assemblies dying multiplied
-- by the number alive, for an answer that only ever concerns the handful of Models a
-- part was actually removed from.
function VoxelDebrisService:_sweepModels()
	local dirty = self._dirtyModels
	if next(dirty) == nil then
		return
	end

	for model in dirty do
		dirty[model] = nil

		if model.Parent == self._folder and not self._records[model] then
			local occupied = false
			for _, child in model:GetChildren() do
				if child:IsA("BasePart") then
					occupied = true
					break
				end
			end
			if not occupied then
				model:Destroy()
			end
		end
	end
end

-- anything small enough to be litter is retired, on a timer chosen by how big it is.
--
-- one tier was not enough. under MinDebrisCells is chips, and those go quickly. what
-- was accumulating is the tier above: pieces a few studs across, too big to read as
-- dust and too small to be worth keeping, which nothing removed at all. carving into
-- one wall for a while buried it in them.
--
-- the larger tier gets a much longer delay because it is scenery while it lasts --
-- rubble at the foot of a wall is the point of the whole system, and it should be
-- there for a while before it goes.
function VoxelDebrisService:_age(record)
	local count = record.Count

	if count <= VoxelConfig.MinDebrisCells then
		self:_fade(record)
	elseif count <= VoxelConfig.MidDebrisCells then
		self:_fade(record, VoxelConfig.MidFadeDelay)
	end
end

function VoxelDebrisService:_fade(record, delay: number?)
	if record.Fading then
		return
	end
	record.Fading = true
	self._fracturable[record] = nil

	task.delay(delay or VoxelConfig.DebrisFadeDelay, function()
		if not record.Model.Parent then
			return
		end

		local info = TweenInfo.new(VoxelConfig.DebrisFadeTime, Enum.EasingStyle.Linear)
		for _, chunk in record.Chunks do
			for _, part in chunk.Parts do
				if part.Parent then
					part.CanCollide = false
					part.CanTouch = false
					TweenService:Create(part, info, { Transparency = 1 }):Play()
				end
			end
		end

		task.delay(VoxelConfig.DebrisFadeTime + 0.25, function()
			if record.Model.Parent then
				self:_discard(record)
			end
		end)
	end)
end

return VoxelDebrisService
