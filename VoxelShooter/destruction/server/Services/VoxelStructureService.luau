local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local VoxelStore = require(script.Parent.Parent.Voxel.VoxelStore)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local NEIGHBOURS = {
	{ 0, -1, 0 },
	{ 1, 0, 0 },
	{ -1, 0, 0 },
	{ 0, 0, 1 },
	{ 0, 0, -1 },
	{ 0, 1, 0 },
}

local VoxelStructureService = {
	Name = "VoxelStructureService",
}

function VoxelStructureService:Init()
	self._log = Logger.new("VoxelStructure")
	self._pending = {}
	self._queued = {}
	self._failures = {}

	-- scratch for the column walk, reused rather than reallocated. it is filled and
	-- read inside one synchronous call and never escapes it.
	self._column = {}
	self._strains = {}
	self.Strained = Signal.new()
	self.Failed = Signal.new()
end

function VoxelStructureService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")
	self._store = self._world:GetStore()
	self._debris = ServiceLoader:Get("VoxelDebrisService")
	self._score = ServiceLoader:Get("VoxelScoreService")

	RunService.Heartbeat:Connect(function()
		self:_evaluate()
		self:_collapseFailures()
		self:_drain()
	end)
end

-- does this angled part still have a route to the ground?
--
-- it cannot answer that for itself. connectivity searches are only ever seeded from
-- carves in the WORLD store, so a wall that cuts itself free is never examined by
-- anything -- and asking merely whether it still TOUCHES something solid is not the
-- question, because what it touches may be floating too.
--
-- so it seeds a real search from one of its contacts and lets the ordinary machinery
-- answer, budgeted and parkable like any other.
function VoxelStructureService:CheckAligned(record)
	-- not until every record is in the bridge graph.
	--
	-- registration runs one record per frame, so for the first seconds of a map the
	-- graph is missing crossings. a search that hits a world cell where a crossing has
	-- not been registered yet simply stops there, and reports the structure ungrounded
	-- because it could not walk the rest of its own load path. measured: the same seed
	-- that crossed two of a pipe's four faces came back ungrounded and dropped it; once
	-- all four were registered it crossed all four and came back grounded, 1449 nodes.
	if not self._debris:AlignedSettled() then
		record.CheckDeferred = true
		return
	end

	local store = self._store
	local group = self._debris.Group(record)

	-- nothing is queued while the list is already at its cap. these are speculative
	-- checks, not carve fallout, so they wait rather than pile up and starve the
	-- searches that came from real damage.
	if #self._pending >= VoxelConfig.MaxPendingSearches then
		record.CheckDeferred = true
		return
	end

	-- seeded from anywhere the GROUP touches the world, since angled parts resting on
	-- each other stand or fall together
	for _, member in group do
		for _, key in member.Contacts or {} do
			local x, y, z = VoxelStore.UnpackKey(key)
			if store:IsSolid(x, y, z) then
				local shared = { Grounded = {}, Claimed = {}, Credit = record.Credit, Hinge = nil }
				local job = self:_begin(x, y, z, VoxelStore.CellToWorld(x, y, z), 1, shared)

				-- deliberately NOT pre-marking the group as crossed.
				--
				-- doing that condemned a whole pipe on one unlucky seed: pick a contact
				-- that happens to sit on a detached scrap of world, and the search comes
				-- back ungrounded and releases every face of the structure. the search
				-- starts ON a bridge cell, so it crosses into the record by itself and
				-- out through every other contact -- if any of those reaches the ground
				-- it is grounded, which is the actual question.
				table.insert(self._pending, job)
				return
			end
		end
	end

	-- nothing in the group is holding on to anything
	for _, member in group do
		self._debris:ReleaseAligned(member)
	end
end

-- re-examine world cells that have just lost a route they were relying on.
--
-- a carve seeds searches from its own rim, which is how the world normally discovers
-- it has been undermined. an aligned record coming loose undermines things too --
-- everything that was reaching the ground THROUGH it -- but removes no cells, so
-- nothing was ever seeded and the affected geometry simply stayed put. in play that
-- was a corner between an angled and a straight wall left hanging until a laser
-- happened to carve it, at which point it fell immediately.
--
-- one shared Claimed and Grounded set throughout, so the immediate seeds and the sweep
-- that follows them do not prove the same ground twice.
function VoxelStructureService:Wake(keys: { number }, credit: number?, origin: Vector3?): number
	if #keys == 0 then
		return 0
	end

	local store = self._store
	local shared = { Grounded = {}, Claimed = {}, Credit = credit, Hinge = nil }

	-- the cells to re-examine, in the form the sweep already understands.
	--
	-- NOT only the contacts that are still solid. the cut which frees a record usually
	-- takes its contact cells with it, and what has lost its route is whatever is still
	-- standing NEXT to them -- exactly what _boundary keeps and what _sweep seeds from.
	-- measured on a 13,440-cell record: 1,280 contacts, every one solid before the cut
	-- and none after, so the wake-up seeded nothing at all, while 360 of those same
	-- cells still had a solid neighbour nothing ever looked at.
	local cells = table.create(#keys)
	for _, key in keys do
		local x, y, z = VoxelStore.UnpackKey(key)
		cells[#cells + 1] = { x, y, z }
	end

	local rim = self:_boundary(cells)
	if #rim == 0 then
		return 0
	end

	local where = origin or VoxelStore.CellToWorld(rim[1][1], rim[1][2], rim[1][3])
	local seeded = 0

	-- a handful straight away, spread across the boundary, so an obvious collapse falls
	-- on the frame it should rather than a few frames later.
	local room = math.max(0, VoxelConfig.MaxPendingSearches - #self._pending)
	local budget = math.min(VoxelConfig.Aligned.WakeSeeds, room)

	if budget > 0 then
		local stride = math.max(1, math.ceil(#rim / budget))
		for index = 1, #rim, stride do
			local cell = rim[index]
			for _, offset in NEIGHBOURS do
				local x, y, z = cell[1] + offset[1], cell[2] + offset[2], cell[3] + offset[3]
				if store:IsSolid(x, y, z) and not self:_settled(x, y, z, shared) then
					table.insert(self._pending, self:_begin(x, y, z, where, 1, shared))
					seeded += 1
					break
				end
			end
			if seeded >= budget then
				break
			end
		end
	end

	-- and then the WHOLE boundary through the ordinary backlog, which walks every cell
	-- instead of sampling it.
	--
	-- the sample on its own is a lottery, and it lost in one specific way every time:
	-- cut a straight wall and an angled wall free at the same instant and the angled one
	-- always fell while a corner of the straight one hung in the air. releasing the
	-- record is unconditional, but everything LEANING on it depended on one of a dozen
	-- seeds happening to land on it -- and a corner contributes a handful of cells to a
	-- boundary of hundreds, so the seeds landed on stretches that were still grounded,
	-- settled at once, and the corner was never asked.
	self:_backlog(rim, 1, 1, where, 1, shared)

	return seeded
end

-- THROW AWAY QUEUED WORK ABOUT AN AREA THAT HAS SINCE BEEN CARVED AGAIN.
--
-- a search, a backlog entry or a parked failure is a question about cells as they were
-- when it was queued. carve the same place again and most of those cells are gone, so
-- the work either finds nothing or re-derives what the new carve's own resolve is
-- about to establish anyway. holding a laser on one wall, or standing in an aura, is
-- the case that piles this up faster than it drains.
--
-- HORIZONTAL DISTANCE, deliberately. a queue entry knows where its carve was, not how
-- tall the thing it was asking about is -- and a column of work above or below the same
-- footprint is about the same structure.
--
-- IT IS A REAL TRADE, not a free optimisation: cancelled work means something that
-- should have collapsed may not. that is the side CLAUDE.md already takes -- a missed
-- collapse is invisible, a freeze is not -- but it is a behaviour change and should be
-- read as one.
function VoxelStructureService:CancelWithin(centre: Vector3, radius: number): number
	local flat = Vector3.new(centre.X, 0, centre.Z)
	local cancelled = 0

	local function inside(at: Vector3?): boolean
		return at ~= nil and (Vector3.new(at.X, 0, at.Z) - flat).Magnitude <= radius
	end

	local function prune(list, key: string)
		for index = #list, 1, -1 do
			if inside(list[index][key]) then
				table.remove(list, index)
				cancelled += 1
			end
		end
	end

	-- parked searches, the backlog, and failures waiting to be collapsed. there is no
	-- _collapseDeferred here; the other game grew one and we have not.
	prune(self._pending, "Origin")
	prune(self._queued, "Center")
	prune(self._failures, "Center")

	return cancelled
end

function VoxelStructureService:PendingCount(): number
	return #self._pending
end

-- IS THERE ANYTHING TO SEARCH FOR HERE AT ALL.
--
-- three ways there is not: another seed already claimed the cell, it has already been
-- proven grounded, or it stands on an unbroken column of solid down to the ground.
function VoxelStructureService:_settled(x: number, y: number, z: number, shared): boolean
	local key = VoxelStore.CellKey(x, y, z)
	if shared.Claimed[key] or shared.Grounded[key] then
		return true
	end

	return self:_columnGrounded(x, y, z, shared)
end

-- STRAIGHT DOWN, INSTEAD OF A FLOOD FILL.
--
-- the search is already biased downward because that reaches the ground fastest, and
-- for most cells that bias is the whole answer -- they sit on unbroken solid. this
-- asks that question directly: walk down, and if the column reaches the anchor level,
-- a known anchor cell, or a cell already proven grounded, then every cell in it is
-- grounded and nothing needs searching.
--
-- it is a FAST PATH, never a different verdict. a solid column to the ground is
-- grounded by definition, and the moment the column hits air this gives up and the
-- ordinary search runs exactly as before -- which is the overhang case it was never
-- going to help with.
--
-- THE WHOLE COLUMN IS MEMOISED, which is most of the win. the cells above the one
-- asked about are proven on the way past for free, and _advance stops on the same
-- Grounded set -- so a later search walking into any of them settles on the spot
-- rather than carrying on to the floor.
function VoxelStructureService:_columnGrounded(x: number, y: number, z: number, shared): boolean
	local store = self._store
	local anchorLevel = self._world:AnchorLevel()
	local anchorCells = self._world:AnchorCells()
	local grounded = shared.Grounded
	local column = self._column

	local depth = 0
	local level = y

	while true do
		local key = VoxelStore.CellKey(x, level, z)

		if level <= anchorLevel or anchorCells[key] or grounded[key] then
			for index = 1, depth do
				grounded[column[index]] = true
			end
			return true
		end

		if not store:IsSolid(x, level, z) then
			return false
		end

		depth += 1
		column[depth] = key
		level -= 1
	end
end

function VoxelStructureService:_begin(x: number, y: number, z: number, origin: Vector3, strength: number, shared)
	local key = VoxelStore.CellKey(x, y, z)
	shared.Claimed[key] = true

	return {
		StackX = { x },
		StackY = { y },
		StackZ = { z },
		Top = 1,
		Visited = { [key] = true },
		Component = {},
		-- aligned records this search has already crossed. one crossing settles the
		-- whole record, so this stops a wall with many contact cells being walked
		-- once per contact.
		Bridged = {},
		Nodes = 0,
		Origin = origin,
		Strength = strength,
		Grounded = shared.Grounded,
		Claimed = shared.Claimed,
		Credit = shared.Credit,
		Hinge = shared.Hinge,
	}
end

function VoxelStructureService:_advance(job, budget: number): (boolean, boolean)
	local store = self._store
	local anchorLevel = self._world:AnchorLevel()
	local anchorCells = self._world:AnchorCells()
	local grounded = job.Grounded
	local claimed = job.Claimed
	local visited = job.Visited
	local component = job.Component
	local bridges = self._world:Bridges()
	local bridged = job.Bridged

	-- the popped cells, which `component` already holds verbatim -- it used to be
	-- accumulated a second time into a parallel Touched list.
	--
	-- marking the wider `visited` set here looks like a bug fix and is not: `claimed` is
	-- a superset of what gets marked, and later seeds skip claimed cells, so half of
	-- every walk is skipped without ever being proven grounded (measured: 20,975 of
	-- 43,023 cells on one carve). that is safe, because a visited-but-unpopped cell was
	-- pushed FROM a popped one -- it is face-adjacent to the component that just reached
	-- the ground, so it is grounded and there is nothing to find by seeding there.
	-- marking them anyway changed nothing on a 24,784-cell carve across the whole map
	-- (5 floating components either way, all of them authored floating) and cost 3%.
	local function settle(): (boolean, boolean)
		for _, cell in component do
			grounded[VoxelStore.CellKey(cell[1], cell[2], cell[3])] = true
		end
		return true, true
	end

	local walked = 0

	while job.Top > 0 do
		if walked >= budget then
			return false, false
		end
		walked += 1
		job.Nodes += 1

		local top = job.Top
		local x, y, z = job.StackX[top], job.StackY[top], job.StackZ[top]
		job.Top -= 1

		local key = VoxelStore.CellKey(x, y, z)
		if y <= anchorLevel or anchorCells[key] or grounded[key] then
			return settle()
		end

		table.insert(component, { x, y, z, store:Get(x, y, z) })

		if job.Nodes > VoxelConfig.ConnectivityLimit then
			return settle()
		end

		for index = #NEIGHBOURS, 1, -1 do
			local offset = NEIGHBOURS[index]
			local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
			local nkey = VoxelStore.CellKey(nx, ny, nz)
			if not visited[nkey] and store:IsSolid(nx, ny, nz) then
				visited[nkey] = true
				claimed[nkey] = true
				job.Top += 1
				job.StackX[job.Top], job.StackY[job.Top], job.StackZ[job.Top] = nx, ny, nz
			end
		end

		-- an angled part carries its own grid, so the six neighbours above can never
		-- walk into it. if one touches this cell, the search continues from every
		-- OTHER cell that part touches -- which is what makes an angled wall a load
		-- path rather than scenery hanging off one.
		--
		-- the record is atomic here on purpose: it is one rigid body, so reaching any
		-- of it reaches all of it. crossing it once is enough, hence Bridged.
		local crossings = bridges[key]
		if crossings then
			for record in crossings do
				if not bridged[record] then
					-- the whole touching group, not just the one record. angled parts
					-- resting on each other are a single rigid path, so a search that
					-- reaches any of them may continue from all of them -- which is
					-- what carries load up through something like an octagonal pipe.
					for _, member in self._debris.Group(record) do
						if not bridged[member] then
							bridged[member] = true

							for _, far in member.Contacts or {} do
								if not visited[far] then
									local fx, fy, fz = VoxelStore.UnpackKey(far)
									if store:IsSolid(fx, fy, fz) then
										visited[far] = true
										claimed[far] = true
										job.Top += 1
										job.StackX[job.Top], job.StackY[job.Top], job.StackZ[job.Top] =
											fx, fy, fz
									end
								end
							end
						end
					end
				end
			end
		end
	end

	return true, false
end

function VoxelStructureService:_park(job)
	if #self._pending >= VoxelConfig.MaxPendingSearches then
		table.remove(self._pending, 1)
		self._log:Warn("dropped the oldest parked search, backlog is full")
	end

	table.insert(self._pending, job)
	self.Strained:Fire(job.Origin)
end

function VoxelStructureService:_boundary(cells)
	if #cells <= VoxelConfig.BacklogFilterMin then
		return cells
	end

	local store = self._store
	local kept = {}

	for _, cell in cells do
		for _, offset in NEIGHBOURS do
			if store:IsSolid(cell[1] + offset[1], cell[2] + offset[2], cell[3] + offset[3]) then
				table.insert(kept, cell)
				break
			end
		end
	end

	return kept
end

function VoxelStructureService:_backlog(cells, index: number, stride: number, center: Vector3, strength: number, shared)
	if #self._queued >= VoxelConfig.MaxBacklogCarves then
		table.remove(self._queued, 1)
		self._log:Warn("dropped the oldest unfinished carve, backlog is full")
	end

	table.insert(self._queued, {
		Cells = cells,
		Index = index,
		Stride = stride,
		Center = center,
		Strength = strength,
		Shared = shared,
	})
end

function VoxelStructureService:BacklogCount(): number
	return #self._queued
end

function VoxelStructureService:_sweep(clock: number)
	while #self._queued > 0 do
		if os.clock() - clock >= VoxelConfig.ConnectivityFrameBudget then
			return
		end

		local entry = self._queued[1]
		local cell = entry.Cells[entry.Index]

		if not cell then
			table.remove(self._queued, 1)
			continue
		end

		local store = self._store
		for _, offset in NEIGHBOURS do
			local x, y, z = cell[1] + offset[1], cell[2] + offset[2], cell[3] + offset[3]
			if store:IsSolid(x, y, z) and not self:_settled(x, y, z, entry.Shared) then
				local job = self:_begin(x, y, z, entry.Center, entry.Strength, entry.Shared)
				local finished, grounded = self:_advance(job, VoxelConfig.ConnectivityBudget)
				if not finished then
					self:_park(job)
				elseif not grounded then
					self:_collapse(job)
				end
			end
		end

		entry.Index += entry.Stride
	end
end

function VoxelStructureService:_drain()
	if #self._pending == 0 and #self._queued == 0 then
		return
	end

	local clock = os.clock()

	-- THE BACKLOG IS NO LONGER STARVED BY THE PARKED SEARCHES.
	--
	-- the sweep used to run only when _pending was empty, and under sustained load it
	-- never is: every carve parks up to MaxParkedPerCarve searches, so with more than
	-- one player carving there is always something parked. the queued carves were
	-- therefore never swept, filled to MaxBacklogCarves and started dropping the
	-- oldest -- which is a carve whose severed regions are never checked at all, and
	-- reads in the world as a tree or a wall that was cut through and stayed up.
	--
	-- both warnings firing together in the log is exactly this: the backlog is not
	-- overflowing because it is too small, it is overflowing because nothing was
	-- draining it.
	--
	-- pending still goes FIRST and still gets the larger share -- those are searches
	-- already half done, and finishing one collapses something now -- but it can only
	-- take its share, and the sweep is guaranteed the remainder of the same frame
	-- budget every frame.
	local share = VoxelConfig.ConnectivityFrameBudget * (VoxelConfig.ConnectivityPendingShare or 0.5)

	while #self._pending > 0 do
		local job = self._pending[1]
		local finished, grounded = self:_advance(job, VoxelConfig.ConnectivityStep)

		if finished then
			table.remove(self._pending, 1)
			if not grounded then
				self:_collapse(job)
			end
		end

		if os.clock() - clock >= share then
			break
		end
	end

	-- the SAME clock, so the sweep spends what pending left rather than starting a
	-- second budget of its own -- the frame cost is unchanged.
	self:_sweep(clock)
end

function VoxelStructureService:ResolveAround(
	center: Vector3,
	radius: number,
	removed: { { number } }?,
	strength: number?,
	credit: number?,
	hinge: Vector3?
): number
	local store = self._store
	local push = strength or 1
	local collapsed = 0
	local parked = 0

	-- DONE HERE RATHER THAN AT THE CALL SITES. every carve in the game arrives through
	-- this one function, so one guard covers the punch, the laser, the slash, debris
	-- impacts and anything added later -- five call sites would have been five places
	-- to forget.
	--
	-- and done BEFORE this carve queues anything of its own, so it only ever discards
	-- work from earlier carves.
	if VoxelConfig.Supersede and radius >= VoxelConfig.SupersedeMinRadius then
		local reach = radius * VoxelConfig.SupersedeRadius
		local dropped = self:CancelWithin(center, reach)
		if self._debris then
			dropped += self._debris:CancelWithin(center, reach)
		end
	end

	-- credit rides the shared cache rather than being passed down separately,
	-- because the backlog already stores that table verbatim. a search that parks
	-- and finishes seconds later still knows whose shot seeded it.
	local shared = { Grounded = {}, Claimed = {}, Credit = credit, Hinge = hinge }

	local spent = 0

	local function consider(x: number, y: number, z: number)
		if spent >= VoxelConfig.ConnectivityCarveBudget then
			return
		end
		if not store:IsSolid(x, y, z) then
			return
		end
		if self:_settled(x, y, z, shared) then
			return
		end

		local job = self:_begin(x, y, z, center, push, shared)
		local before = job.Nodes
		local finished, grounded = self:_advance(job, VoxelConfig.ConnectivityBudget)
		spent += job.Nodes - before

		if not finished then
			if parked < VoxelConfig.MaxParkedPerCarve then
				parked += 1
				self:_park(job)
			else
				-- refusing to park it means nothing will ever finish it, so everything it
				-- claimed has to be handed back. `claimed` is what the backlog sweep reads
				-- to decide a cell is already accounted for, and an abandoned search
				-- accounts for nothing: it walked its budget and stopped without a verdict.
				-- leaving the marks blinds the sweep to every cell it reached, and nothing
				-- is logged, so the result is a piece left hanging with no trace of why.
				--
				-- NOT the same as the frontier a SETTLED search leaves claimed. those cells
				-- are face-adjacent to a component that reached the ground, so they are
				-- grounded and skipping them is correct. these have no verdict at all.
				--
				-- this branch is close to unreachable today and is here to stay correct if
				-- that changes: the loop above breaks on the same cap, so only the
				-- remaining neighbours of one cell can reach it, and every caller passes a
				-- removed list so the unbounded radius path never runs. measured across
				-- slashes, bores and carves: worst case 2 unfinished searches in a single
				-- carve against a cap of 2, and 0 discards.
				--
				-- un-claiming a cell some other search also claimed costs one redundant
				-- seed, which is the safe direction to be wrong in.
				for key in job.Visited do
					shared.Claimed[key] = nil
				end
			end
		elseif not grounded then
			collapsed += self:_collapse(job)
		end
	end

	if removed then
		local stride = math.max(1, math.ceil(#removed / VoxelConfig.MaxResolveSeeds))
		local index = 1

		while index <= #removed do
			if spent >= VoxelConfig.ConnectivityCarveBudget or parked >= VoxelConfig.MaxParkedPerCarve then
				break
			end

			local cell = removed[index]
			for _, offset in NEIGHBOURS do
				consider(cell[1] + offset[1], cell[2] + offset[2], cell[3] + offset[3])
			end
			index += stride
		end

		-- the strided pass only ever looks at every Nth removed cell, so on its own
		-- it leaves permanent gaps: anything severed by a cell that was skipped is
		-- never examined at all. the backlog therefore sweeps every removed cell,
		-- not just the ones this pass did not reach. it shares the claimed and
		-- grounded caches, so cells already accounted for cost a table lookup.
		if stride > 1 or index <= #removed then
			self:_backlog(self:_boundary(removed), 1, 1, center, push, shared)
		end

		self:_strain(removed, center, push, credit)

		return collapsed
	end

	local reach = Vector3.one * (radius + VoxelStore.CellSize() * 2)
	local minX, minY, minZ = VoxelStore.WorldToCell(center - reach)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(center + reach)

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				consider(x, y, z)
			end
		end
	end

	return collapsed
end

-- the weakest surviving cross-section anywhere in the band the carve passed
-- through. scanning per level is what answers "where does it break" — it breaks
-- where the least material is left, which is also the level worth measuring.
function VoxelStructureService:_weakest(removed, center: Vector3)
	local Structure = VoxelConfig.Structure
	local store = self._store

	local lowY, highY = math.huge, -math.huge

	for _, cell in removed do
		local y = cell[2]
		if y < lowY then lowY = y end
		if y > highY then highY = y end
	end

	if lowY > highY then
		return nil
	end

	-- the window is the impact plus a fixed reach, never the carve's own
	-- footprint. clipping it to the footprint means a small carve only ever sees
	-- the part of the cross-section it happened to touch: a radius 2 hit through a
	-- 6x8 pier measured 24 of its 48 cells, "failed" that half, and severed
	-- nothing while handing the other half the whole load.
	--
	-- the reach is what keeps it bounded instead: a slash spans 44 by 140 studs
	-- and scanning that footprint per level would cost more than the carve did.
	local reach = Structure.MaxSectionRadius
	local cx, cy, cz = VoxelStore.WorldToCell(center)

	local minX, maxX = cx - reach, cx + reach
	local minZ, maxZ = cz - reach, cz + reach

	lowY = math.max(lowY, cy - Structure.MaxLevels)
	if highY - lowY + 1 > Structure.MaxLevels then
		highY = lowY + Structure.MaxLevels - 1
	end

	local bestLevel, bestCount, bestCells = nil, math.huge, nil

	for y = lowY, highY do
		local cells = {}
		for x = minX, maxX do
			for z = minZ, maxZ do
				if store:IsSolid(x, y, z) then
					table.insert(cells, { x, y, z, store:Get(x, y, z) })
				end
			end
		end

		if #cells > 0 and #cells < bestCount then
			bestLevel, bestCount, bestCells = y, #cells, cells
		end
	end

	if not bestCells then
		return nil
	end

	return bestLevel, bestCells, { minX, maxX, minZ, maxZ }
end

-- mass resting on the section, as a flood fill upward from it.
--
-- this cannot be done by walking columns. a 30x30x30 cube on a 6x6 pillar has
-- 864 cells per layer hanging past that pillar, and a column walk counts none of
-- them: it measured 1,440 for a 27,000 cell cube. the load is the connected
-- region above, not the material directly overhead.
--
-- confined to strictly above the section plane so it cannot leak down and around
-- into the ground, and capped, because past the cap the only question that
-- matters is whether a thin section can hold something very heavy.
function VoxelStructureService:_load(section, level: number, limit: number, bounds): number
	local store = self._store
	local minX, maxX, minZ, maxZ = bounds[1], bounds[2], bounds[3], bounds[4]

	local visited = {}
	local stackX, stackY, stackZ = {}, {}, {}
	local top = 0

	for _, cell in section do
		local x, y, z = cell[1], level + 1, cell[3]
		local key = VoxelStore.CellKey(x, y, z)
		if not visited[key] and store:IsSolid(x, y, z) then
			visited[key] = true
			top += 1
			stackX[top], stackY[top], stackZ[top] = x, y, z
		end
	end

	-- counting stops the moment the answer is decided. the question is only ever
	-- "is this heavier than the section can carry", so a mass ten times over the
	-- limit costs exactly as much to reject as one a single cell over it.
	local nodes = 0

	while top > 0 and nodes <= limit do
		local x, y, z = stackX[top], stackY[top], stackZ[top]
		top -= 1
		nodes += 1

		for _, offset in NEIGHBOURS do
			local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
			-- held to the same window the section was measured in. without this the
			-- two sides of the comparison are different sizes: a wall's support is
			-- only counted for 14 studs either side, while the mass above it is
			-- counted forever, including the parts held up by wall outside the
			-- window. that reads every wall as catastrophically overloaded, and it
			-- was cutting horizontal slots through them, 20 failures a second
			-- during a flight bore. a wall is not a column.
			if ny > level and nx >= minX and nx <= maxX and nz >= minZ and nz <= maxZ then
				local key = VoxelStore.CellKey(nx, ny, nz)
				if not visited[key] and store:IsSolid(nx, ny, nz) then
					visited[key] = true
					top += 1
					stackX[top], stackY[top], stackZ[top] = nx, ny, nz
				end
			end
		end
	end

	return nodes
end

-- queued rather than answered on the carve's own frame. nothing about a support
-- giving way is time critical, and a structure that holds for a moment before it
-- goes reads better than one that vanishes on the same frame it was hit.
function VoxelStructureService:_strain(removed, center: Vector3, strength: number, credit: number?)
	local Structure = VoxelConfig.Structure
	if not Structure.Enabled or not removed or #removed == 0 then
		return false
	end

	-- a wide carve gets tested at several points along itself, not once at the
	-- position it was reported from. a slash is 140 studs long and is reported at
	-- the blade's start, so a single test only ever inspected the first 14 of it
	-- and everything the rest of the cut undermined was never looked at.
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	local lowY, highY = math.huge, -math.huge

	for _, cell in removed do
		local x, y, z = cell[1], cell[2], cell[3]
		if x < minX then minX = x end
		if x > maxX then maxX = x end
		if z < minZ then minZ = z end
		if z > maxZ then maxZ = z end
		if y < lowY then lowY = y end
		if y > highY then highY = y end
	end

	local reach = Structure.MaxSectionRadius
	local alongX = maxX - minX >= maxZ - minZ
	local span = if alongX then maxX - minX else maxZ - minZ
	local points = math.clamp(math.ceil(span / (reach * 2)), 1, Structure.MaxStrainPoints)

	local room = Structure.MaxPendingStrains - #self._strains
	if room <= 0 then
		return false
	end
	points = math.min(points, room)

	local midY = (lowY + highY) * 0.5

	for index = 1, points do
		local at = (index - 0.5) / points
		local x = if alongX then minX + (maxX - minX) * at else (minX + maxX) * 0.5
		local z = if alongX then (minZ + maxZ) * 0.5 else minZ + (maxZ - minZ) * at

		table.insert(self._strains, {
			Cells = removed,
			Center = if points == 1 then center else VoxelStore.CellToWorld(x, midY, z),
			Strength = strength,
			Credit = credit,
		})
	end

	return true
end

function VoxelStructureService:StrainCount(): number
	return #self._strains
end

function VoxelStructureService:_evaluate()
	local Structure = VoxelConfig.Structure
	if #self._strains == 0 then
		return
	end

	local clock = os.clock()

	repeat
		local strain = table.remove(self._strains, 1)
		local level, section, bounds = self:_weakest(strain.Cells, strain.Center)

		-- a wide section is obviously fine, and skipping it is what keeps the
		-- upward flood rare. the expensive test only runs where the support is
		-- already thin, which is also the only place it can fail.
		if section and #section <= Structure.MaxSectionCells then
			local capacity = #section * self:_strengthOf(section)
			local failed = #section < Structure.MinSection

			if not failed then
				local limit = math.min(Structure.MaxLoadNodes, capacity)
				failed = self:_load(section, level, limit, bounds) > capacity
			end

			if failed and #self._failures < Structure.MaxPendingStrains then
				table.insert(self._failures, {
					Section = section,
					Center = strain.Center,
					Strength = strain.Strength,
					Credit = strain.Credit,
				})
			end
		end
	until #self._strains == 0 or os.clock() - clock >= Structure.FrameBudget
end

function VoxelStructureService:_strengthOf(section): number
	local Structure = VoxelConfig.Structure
	local counts = {}
	local dominant, seen = 0, 0

	for _, cell in section do
		local id = cell[4]
		local tally = (counts[id] or 0) + 1
		counts[id] = tally
		if tally > seen then
			seen, dominant = tally, id
		end
	end

	local entry = VoxelPalette.Get(dominant)
	return Structure.Strength * (Structure.MaterialStrength[entry.Material.Name] or 1)
end

-- a failure is carried out on a later frame rather than inline, because removing
-- the section is itself a carve and can strain the next thing down. deferring it
-- lets the cascade spread across frames instead of recursing on one.
function VoxelStructureService:_collapseFailures()
	local Structure = VoxelConfig.Structure
	local budget = Structure.MaxFailuresPerFrame

	while #self._failures > 0 and budget > 0 do
		local failure = table.remove(self._failures, 1)
		budget -= 1

		local store = self._store
		local removed = {}
		local sumX, sumY, sumZ = 0, 0, 0

		for _, cell in failure.Section do
			if store:IsSolid(cell[1], cell[2], cell[3]) then
				store:Set(cell[1], cell[2], cell[3], 0)
				table.insert(removed, cell)
				sumX += cell[1]
				sumY += cell[2]
				sumZ += cell[3]
			end
		end

		if #removed > 0 then
			-- what gave way is also what the piece above should pivot about, so the
			-- joint is the centre of the section rather than the carve that caused it
			local hinge = VoxelStore.CellToWorld(sumX / #removed, sumY / #removed, sumZ / #removed)

			self.Failed:Fire(failure.Center, #removed)
			self:ResolveAround(failure.Center, 0, removed, failure.Strength, failure.Credit, hinge)
			self._log:Info(`section of {#removed} cells gave way under load`)
		end
	end
end

function VoxelStructureService:FailureCount(): number
	return #self._failures
end

function VoxelStructureService:_collapse(job): number
	local store = self._store

	-- an angled part the search walked through is part of the same ungrounded mass.
	-- the search proved there is no route to the ground from anything it touched, and
	-- the record is one of those things -- so it comes down with the rest rather than
	-- staying anchored where its support used to be.
	--
	-- this is the only place an aligned record can lose its footing, and it costs
	-- nothing to find: the search already recorded every record it crossed.
	--
	-- the same incomplete-graph trap as CheckAligned, reached from the other side: a
	-- search seeded by a carve can cross an aligned record while the rest of the set is
	-- still being registered. nothing comes down on a verdict like that -- the cells are
	-- untouched, so the geometry just stays put, and the deferred check re-asks once the
	-- graph is whole.
	local released = nil
	if next(job.Bridged) ~= nil and not self._debris:AlignedSettled() then
		for record in job.Bridged do
			record.CheckDeferred = true
		end
		return 0
	end

	for record in job.Bridged do
		if self._debris:ReleaseAligned(record) then
			released = released or {}
			table.insert(released, record)
		end
	end

	-- the world may have changed while this search was parked, so anything already
	-- carved away is dropped rather than resurrected as debris.
	local component = {}
	local counts = {}
	local dominant, best = 0, 0

	for _, cell in job.Component do
		if store:IsSolid(cell[1], cell[2], cell[3]) then
			table.insert(component, cell)

			local id = cell[4]
			local seen = (counts[id] or 0) + 1
			counts[id] = seen
			if seen > best then
				best, dominant = seen, id
			end
		end
	end

	local count = #component
	if count == 0 then
		return 0
	end

	if count > VoxelConfig.MaxDebrisCells then
		self._log:Warn(`left {count} detached cells standing, over the debris cap`)
		return 0
	end

	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge

	for _, cell in component do
		minX = math.min(minX, cell[1])
		minY = math.min(minY, cell[2])
		minZ = math.min(minZ, cell[3])
		maxX = math.max(maxX, cell[1])
		maxY = math.max(maxY, cell[2])
		maxZ = math.max(maxZ, cell[3])
	end

	local span = (maxX - minX + 1) * (maxY - minY + 1) * (maxZ - minZ + 1)
	if span > VoxelConfig.MaxDebrisVolume then
		self._log:Warn(`left {count} detached cells standing, bounding volume too large to mesh`)
		return 0
	end

	for _, cell in component do
		store:Set(cell[1], cell[2], cell[3], 0)
	end

	self._score:Award(job.Credit, "Collapse", count, dominant, 0)

	if count > VoxelConfig.MinRubbleCells then
		-- the angled parts that came down with this collapse are welded onto it once
		-- it exists. they cannot be part of its COMPONENT -- their cells live in their
		-- own grids, and a component is a set of world cells -- but a weld makes them
		-- one body to the solver, which is the thing that actually matters. a wall and
		-- the angled section attached to it then fall as one piece rather than as two
		-- that happen to be next to each other.
		--
		-- welded rather than merged on purpose: each keeps its own grid, so each stays
		-- separately carvable on the way down.
		--
		-- through onReady because the collapse spawn is budgeted across frames, so the
		-- assembly does not exist yet at this point.
		self._debris:Spawn(component, job.Origin, job.Strength, job.Credit, job.Hinge, released and function(assembly)
			for _, record in released do
				self._debris:Attach(assembly, record)
			end
		end)
	elseif released then
		-- too small to spawn an assembly, so nothing to weld to. they still fall.
		return count
	end

	return count
end

return VoxelStructureService
