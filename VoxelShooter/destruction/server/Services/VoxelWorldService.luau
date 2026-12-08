local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local VoxelStore = require(script.Parent.Parent.Voxel.VoxelStore)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local STAMP_BUDGET = 1 / 60
local CAPTURE_BUDGET = 1 / 60

local VoxelWorldService = {
	Name = "VoxelWorldService",
}

local function paletteIdFor(part: BasePart, _log): number
	return VoxelPalette.Register(
		part.Color,
		part.Material,
		part.Name,
		part.Transparency,
		part.Reflectance,
		part.MaterialVariant,
		part.TopSurface,
		part.BottomSurface,
		part.LeftSurface,
		part.RightSurface,
		part.FrontSurface,
		part.BackSurface
	)
end

local function isAnchorPart(part: BasePart): boolean
	return part:GetAttribute(VoxelConfig.AnchorAttribute) == true or part.Name == VoxelConfig.AnchorPartName
end

-- the cell itself plus its six faces. an aligned record's cell lands somewhere inside
-- the world grid rather than neatly on it, so the cell it falls in counts as a
-- crossing too, not only the neighbours.
local CONTACT_OFFSETS = {
	{ 0, 0, 0 },
	{ 1, 0, 0 },
	{ -1, 0, 0 },
	{ 0, 1, 0 },
	{ 0, -1, 0 },
	{ 0, 0, 1 },
	{ 0, 0, -1 },
}

-- every world cell this record touches. walked once when the record is built, and
-- again whenever a carve changes either side of the boundary.
function VoxelWorldService:ContactsFor(record): { number }
	local store = self._store
	local delta = record.Root.CFrame * record.BaseCFrame:Inverse()
	local seen, list = {}, {}

	for key in record.Cells do
		local z = math.floor(key / (16384 * 16384))
		local y = math.floor((key - z * 16384 * 16384) / 16384)
		local x = key - z * 16384 * 16384 - y * 16384

		local world = delta * VoxelStore.CellToWorld(x - 8192, y - 8192, z - 8192)
		local wx, wy, wz = VoxelStore.WorldToCell(world)

		for _, offset in CONTACT_OFFSETS do
			local nx, ny, nz = wx + offset[1], wy + offset[2], wz + offset[3]
			if store:IsSolid(nx, ny, nz) then
				local wkey = VoxelStore.CellKey(nx, ny, nz)
				if not seen[wkey] then
					seen[wkey] = true
					table.insert(list, wkey)
				end
			end
		end
	end

	return list
end

function VoxelWorldService:Init()
	self._log = Logger.new("VoxelWorld")
	self._store = VoxelStore.new()
	self._snapshot = nil
	self._anchorCells = {}
	self._bridges = {}
	self._alignedSource = {}
	self._anchorLevel = VoxelConfig.AnchorLevel
	self._voxelising = false
end

function VoxelWorldService:IsVoxelising(): boolean
	return self._voxelising
end

function VoxelWorldService:GetStore()
	return self._store
end

function VoxelWorldService:HasTemplate(): boolean
	return self._snapshot ~= nil
end

function VoxelWorldService:AnchorLevel(): number
	return self._anchorLevel
end

function VoxelWorldService:AnchorCells(): { [number]: boolean }
	return self._anchorCells
end

-- where aligned records touch the world grid, keyed by the WORLD cell.
--
-- an aligned record carries its own grid, so the connectivity flood cannot walk into
-- it the way it walks between neighbouring world cells. these are the crossings: a
-- flood that reaches one of these cells may continue from every other cell the same
-- record touches, which is what lets an angled wall carry load rather than merely sit
-- there. the record is atomic for this purpose -- it is one rigid body, so reaching
-- any of it reaches all of it.
function VoxelWorldService:Bridges(): { [number]: { [any]: boolean } }
	return self._bridges
end

function VoxelWorldService:RegisterAligned(record, contacts: { number })
	record.Contacts = contacts

	for _, key in contacts do
		local at = self._bridges[key]
		if not at then
			at = {}
			self._bridges[key] = at
		end
		at[record] = true
	end
end

function VoxelWorldService:ForgetAligned(record)
	for _, key in record.Contacts or {} do
		local at = self._bridges[key]
		if at then
			at[record] = nil
			if next(at) == nil then
				self._bridges[key] = nil
			end
		end
	end
	record.Contacts = nil
end

-- does the part's box overlap this cell at all, rather than does it contain the
-- cell's centre. six separating axes, the two boxes' own faces. the nine
-- cross-product axes are skipped deliberately: leaving them out can only ever
-- report an overlap that is not there, never miss one that is, which is the safe
-- direction for a test whose whole job is to stop things vanishing.
local function boxOverlapTest(cframe: CFrame, half: Vector3, reach: number): (Vector3) -> boolean
	local px, py, pz, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local centre = Vector3.new(px, py, pz)

	local axisX = Vector3.new(r00, r10, r20)
	local axisY = Vector3.new(r01, r11, r21)
	local axisZ = Vector3.new(r02, r12, r22)

	local ax = { math.abs(r00) + 1e-6, math.abs(r10) + 1e-6, math.abs(r20) + 1e-6 }
	local ay = { math.abs(r01) + 1e-6, math.abs(r11) + 1e-6, math.abs(r21) + 1e-6 }
	local az = { math.abs(r02) + 1e-6, math.abs(r12) + 1e-6, math.abs(r22) + 1e-6 }

	return function(point: Vector3): boolean
		local t = point - centre

		if math.abs(t:Dot(axisX)) > half.X + reach * (ax[1] + ax[2] + ax[3]) then
			return false
		end
		if math.abs(t:Dot(axisY)) > half.Y + reach * (ay[1] + ay[2] + ay[3]) then
			return false
		end
		if math.abs(t:Dot(axisZ)) > half.Z + reach * (az[1] + az[2] + az[3]) then
			return false
		end

		if math.abs(t.X) > half.X * ax[1] + half.Y * ay[1] + half.Z * az[1] + reach then
			return false
		end
		if math.abs(t.Y) > half.X * ax[2] + half.Y * ay[2] + half.Z * az[2] + reach then
			return false
		end
		if math.abs(t.Z) > half.X * ax[3] + half.Y * ay[3] + half.Z * az[3] + reach then
			return false
		end

		return true
	end
end

function VoxelWorldService:_solidTest(part: BasePart): ((Vector3) -> boolean, boolean, boolean)
	local cframe = part.CFrame
	local half = part.Size * 0.5
	local shape = part:IsA("Part") and part.Shape or nil

	-- thinner than a cell on any axis, so a centre sample would be a coin toss
	-- between one cell and none. tested against its box for every shape: a
	-- sub-cell ball or cylinder is a speck either way, and filling its box is the
	-- outcome that leaves something behind.
	-- Threshold is in cells, multiplied up here, so it follows CellSize on its own
	-- rather than needing a place in the derivation list
	local thin = VoxelConfig.ThinFill
	if thin.Enabled and math.min(part.Size.X, part.Size.Y, part.Size.Z) < thin.Threshold * VoxelStore.CellSize() then
		return boxOverlapTest(cframe, half, VoxelStore.CellSize() * 0.5), false, true
	end

	if part.ClassName == "WedgePart" then
		-- measured against the collision geometry: the slope rises toward +Z, so a
		-- point is solid when its height fraction is under its depth fraction.
		return function(point: Vector3): boolean
			local p = cframe:PointToObjectSpace(point)
			if
				p.X < -half.X
				or p.X >= half.X
				or p.Y < -half.Y
				or p.Y >= half.Y
				or p.Z < -half.Z
				or p.Z >= half.Z
			then
				return false
			end
			return (p.Y + half.Y) * half.Z <= (p.Z + half.Z) * half.Y
		end, false
	end

	if shape == Enum.PartType.Ball then
		return function(point: Vector3): boolean
			local p = cframe:PointToObjectSpace(point)
			local x, y, z = p.X / half.X, p.Y / half.Y, p.Z / half.Z
			return x * x + y * y + z * z <= 1
		end, false
	end

	if shape == Enum.PartType.Cylinder then
		return function(point: Vector3): boolean
			local p = cframe:PointToObjectSpace(point)
			if p.X < -half.X or p.X >= half.X then
				return false
			end
			local y, z = p.Y / half.Y, p.Z / half.Z
			return y * y + z * z <= 1
		end, false
	end

	if shape == Enum.PartType.Block or part.ClassName == "TrussPart" then
		return function(point: Vector3): boolean
			local p = cframe:PointToObjectSpace(point)
			return p.X >= -half.X
				and p.X < half.X
				and p.Y >= -half.Y
				and p.Y < half.Y
				and p.Z >= -half.Z
				and p.Z < half.Z
		end, false
	end

	local probe = self._probe
	local params = self._probeParams
	params.FilterDescendantsInstances = { part }

	local restoreQuery = part.CanQuery
	part.CanQuery = true
	self._restore[part] = restoreQuery

	return function(point: Vector3): boolean
		probe.CFrame = CFrame.new(point)
		return #Workspace:GetPartsInPart(probe, params) > 0
	end, true
end

-- a rotation "conforms" when its matrix is a signed permutation: every axis of the
-- part still points down some world axis. that is exactly 0/90/180/270 in any
-- combination, and nothing else. the tolerance only absorbs float error, since a
-- rotation authored by hand lands on exact multiples.
local function conformsToWorld(cframe: CFrame): boolean
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local rows = { { r00, r01, r02 }, { r10, r11, r12 }, { r20, r21, r22 } }
	local tolerance = VoxelConfig.Aligned.Tolerance

	for _, row in rows do
		local ones, zeros = 0, 0
		for _, value in row do
			local size = math.abs(value)
			if size > 1 - tolerance then
				ones += 1
			elseif size < tolerance then
				zeros += 1
			end
		end
		if ones ~= 1 or zeros ~= 2 then
			return false
		end
	end

	return true
end

-- the part's cells, in the part's OWN frame. no rotation is involved here, which is
-- the entire point: in local space an angled box is axis aligned, so the same test
-- that stairsteps it in world space fills it exactly.
--
-- returns cells keyed the way a debris record wants them, plus the transform that
-- maps that local grid back to where the part actually sits.
function VoxelWorldService:_alignedCells(part: BasePart, id: number): ({ { number } }, CFrame)
	local half = part.Size * 0.5
	local cellSize = VoxelStore.CellSize()

	local thin = VoxelConfig.ThinFill
	local grow = if thin.Enabled and math.min(part.Size.X, part.Size.Y, part.Size.Z) < thin.Threshold * cellSize
		then cellSize * 0.5
		else 0

	local minX = math.floor((-half.X - grow) / cellSize)
	local minY = math.floor((-half.Y - grow) / cellSize)
	local minZ = math.floor((-half.Z - grow) / cellSize)
	local maxX = math.ceil((half.X + grow) / cellSize)
	local maxY = math.ceil((half.Y + grow) / cellSize)
	local maxZ = math.ceil((half.Z + grow) / cellSize)

	local cells = {}

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				local point = VoxelStore.CellToWorld(x, y, z)
				if
					math.abs(point.X) <= half.X + grow
					and math.abs(point.Y) <= half.Y + grow
					and math.abs(point.Z) <= half.Z + grow
				then
					table.insert(cells, { x, y, z, id })
				end
			end
		end
	end

	return cells, part.CFrame
end

function VoxelWorldService:_stampPart(part: BasePart, id: number, anchor: boolean): (number, boolean)
	local store = self._store
	local cframe = part.CFrame
	local half = part.Size * 0.5

	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local extent = Vector3.new(
		math.abs(r00) * half.X + math.abs(r01) * half.Y + math.abs(r02) * half.Z,
		math.abs(r10) * half.X + math.abs(r11) * half.Y + math.abs(r12) * half.Z,
		math.abs(r20) * half.X + math.abs(r21) * half.Y + math.abs(r22) * half.Z
	)

	-- resolved before the scan range, because an overlap test reaches a cell further
	-- than a centre test does: a part can touch a cell whose centre lies outside it.
	-- without the extra ring, the very cells this exists to save are never visited.
	local inside, usedProbe, expand = self:_solidTest(part)
	if expand then
		extent += Vector3.one * VoxelStore.CellSize()
	end

	local minX, minY, minZ = VoxelStore.WorldToCell(cframe.Position - extent)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(cframe.Position + extent)

	local span = (maxX - minX + 1) * (maxY - minY + 1) * (maxZ - minZ + 1)
	if span > VoxelConfig.MaxCellsPerPart then
		self._log:Warn(`skipped {part:GetFullName()}: {span} cells is past the per-part cap`)
		return 0, false
	end
	local anchorCells = self._anchorCells
	local filled = 0
	local clock = os.clock()

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				if inside(VoxelStore.CellToWorld(x, y, z)) then
					if store:Set(x, y, z, id) then
						filled += 1
					end
					if anchor then
						anchorCells[VoxelStore.CellKey(x, y, z)] = true
					end
				end
			end
		end
		if not VoxelConfig.InstantBuild and os.clock() - clock > STAMP_BUDGET then
			task.wait()
			clock = os.clock()
		end
	end

	return filled, usedProbe
end

-- keepSnapshot defaults to TRUE, so the startup build always leaves a restore point
-- and every caller that does not care keeps the old behaviour. only a caller that
-- knows the next map will be different should pass false.
function VoxelWorldService:Voxelise(keepSnapshot: boolean?)
	local source = Workspace:FindFirstChild(VoxelConfig.SourceFolder)
	if not source then
		if self._snapshot then
			self:Reset()
			return
		end
		self._log:Warn(`no "{VoxelConfig.SourceFolder}" folder in Workspace, nothing to voxelise`)
		return
	end

	local started = os.clock()

	VoxelPalette.Clear()
	table.clear(self._anchorCells)
	table.clear(self._bridges)
	table.clear(self._alignedSource)

	self._probe = Instance.new("Part")
	self._probe.Name = "VoxelProbe"
	self._probe.Size = Vector3.one * (VoxelStore.CellSize() * 0.4)
	self._probe.Anchored = true
	self._probe.CanCollide = false
	self._probe.CanQuery = false
	self._probe.CanTouch = false
	self._probe.Transparency = 1
	self._probe.Parent = Workspace

	self._probeParams = OverlapParams.new()
	self._probeParams.FilterType = Enum.RaycastFilterType.Include
	self._probeParams.MaxParts = 1
	self._restore = {}

	local parts, filled, probed, aligned, alignedCells = 0, 0, 0, 0, 0
	local Aligned = VoxelConfig.Aligned

	self._voxelising = true
	-- dropped before the store is emptied, so a half built map is never measured
	-- against the last map's total. leaving it set made the top bar sweep toward
	-- 100% as the old world was cleared, which reads as "you destroyed everything"
	self._builtCells = nil

	-- the store is emptied first, because voxelising REPLACES a world rather than
	-- adding to one.
	--
	-- without this a second map is written on top of the first and the two merge:
	-- measured, Crossroad's 3.58M cells plus Headquarters' 1.38M rendered as one
	-- 4.95M cell world. worse, the map after that reported only 7,764 cells -- Set
	-- reports a change, and almost nothing it wrote was a change any more, so a map
	-- came up empty while the log claimed it had built.
	--
	-- harmless at boot, where the store is empty already. it was invisible until a
	-- second map existed to collide with the first.
	self._store:Clear()

	-- and the rendered world goes with it, in one piece. leaving it to the renderer
	-- meant ~2,000 container folders destroyed one at a time under the frame budget,
	-- which is the "devoxelising" half of the swap that could be felt
	if self._render then
		self._render:Poof()
	end

	for _, descendant in source:GetDescendants() do
		if descendant:IsA("BasePart") then
			parts += 1
			local id = paletteIdFor(descendant, self._log)

			-- a part that no longer squares to the world grid gets its own, rather
			-- than being sampled against a grid it does not line up with and coming
			-- out as a staircase. the rotation is the only signal needed.
			local squared = conformsToWorld(descendant.CFrame)
			if not squared and Aligned.Enabled and aligned < Aligned.MaxAligned then
				local cells, frame = self:_alignedCells(descendant, id)
				if #cells > 0 then
					aligned += 1
					alignedCells += #cells

					-- kept so a round reset can rebuild them. the snapshot only covers
					-- the world store, and these are not in it -- without this they are
					-- cleared with the debris at the end of a round and never come back.
					table.insert(self._alignedSource, { Cells = cells, Frame = frame })
					self._debris:SpawnAligned(cells, frame)
				end
			else
				if not squared and Aligned.Enabled then
					self._log:Warn(
						`{descendant:GetFullName()} is angled but the aligned cap of {Aligned.MaxAligned}`
							.. ` is used up, so it falls back to the world grid and will stairstep`
					)
				end

				local added, usedProbe = self:_stampPart(descendant, id, isAnchorPart(descendant))
				filled += added
				if usedProbe then
					probed += 1
				end
			end
		end
	end

	for part, canQuery in self._restore do
		part.CanQuery = canQuery
	end
	self._probe:Destroy()
	self._probe = nil
	self._restore = nil

	self._anchorLevel = self:_lowestSolidLayer()

	-- a snapshot is only worth its price if the very next build wants THIS map back.
	-- it costs 128 MB and a walk of the whole chunk volume, and on a rotation that
	-- alternates between two maps it was captured every swap and never once read.
	--
	-- cleared rather than left behind when it is skipped: a stale snapshot is worse
	-- than none, because Reset would restore the PREVIOUS map's cells into the
	-- current one's world
	if keepSnapshot == false then
		self._snapshot = nil
	else
		self._snapshot = self:_capture()
	end

	-- what a full map is, for this map. read once here rather than assumed, because
	-- the rotation's maps differ by a factor of four and a shared constant would
	-- have one of them reading 300% destroyed and the other never passing 25%
	self._builtCells = self._store:SolidCount()
	self._warnedBuilt = false
	self._voxelising = false

	source:Destroy()

	self._log:Info(
		`voxelised {parts} parts ({probed} by shape probe) into {filled} cells`,
		`plus {aligned} angled parts carrying their own grid ({alignedCells} cells),`,
		`across {self._store:ChunkCount()} chunks, {VoxelPalette.Count()} palette entries,`,
		`anchor level y={self._anchorLevel}, {self:_anchorCount()} anchor cells,`,
		`in {string.format("%.0f", (os.clock() - started) * 1000)}ms`
	)
end

function VoxelWorldService:_anchorCount(): number
	local n = 0
	for _ in self._anchorCells do
		n += 1
	end
	return n
end

function VoxelWorldService:_lowestSolidLayer(): number
	local lowest = nil
	for _, chunk in self._store:Chunks() do
		if chunk.Count > 0 then
			for ly = 0, VoxelStore.ChunkSize() - 1 do
				local y = chunk.Cy * VoxelStore.ChunkSize() + ly
				if not lowest or y < lowest then
					for lx = 0, VoxelStore.ChunkSize() - 1 do
						for lz = 0, VoxelStore.ChunkSize() - 1 do
							if self._store:ChunkCell(chunk, lx, ly, lz) ~= 0 then
								lowest = y
								break
							end
						end
						if lowest == y then
							break
						end
					end
				end
			end
		end
	end
	return lowest or VoxelConfig.AnchorLevel
end

-- a flat copy of every solid cell, for restoring the same map without rebuilding it.
--
-- BUDGETED, because this walks the whole chunk volume rather than the solid set:
-- 4,502 chunks by 4,096 cells is 18.4 million visits. measured unbudgeted it was a
-- single 1,556ms frame on a 3.58M cell map and 2,429ms on a 4.54M cell one -- by a
-- wide margin the biggest hitch in a map swap, and it landed right as the new map
-- finished building.
--
-- yielding here is safe because Voxelise holds _voxelising across the call, which
-- is what the renderer checks before flushing.
function VoxelWorldService:_capture(): { [number]: number }
	local snapshot = {}
	local chunkSize = VoxelStore.ChunkSize()
	local clock = os.clock()

	for _, chunk in self._store:Chunks() do
		if chunk.Count > 0 then
			for lx = 0, chunkSize - 1 do
				for ly = 0, chunkSize - 1 do
					for lz = 0, chunkSize - 1 do
						local id = self._store:ChunkCell(chunk, lx, ly, lz)
						if id ~= 0 then
							snapshot[VoxelStore.CellKey(
								chunk.Cx * chunkSize + lx,
								chunk.Cy * chunkSize + ly,
								chunk.Cz * chunkSize + lz
							)] = id
						end
					end
				end
			end
		end

		if not VoxelConfig.InstantBuild and os.clock() - clock > CAPTURE_BUDGET then
			task.wait()
			clock = os.clock()
		end
	end

	return snapshot
end

-- what is about to be hit, so a carve can size itself against the material before
-- removing any of it. the cell under the point is almost always the answer; the
-- search out from it exists because a shot resolved against a surface lands
-- fractionally shy of it as often as inside it.
--
-- nearest rather than dominant on purpose: what a punch is up against is the face
-- it lands on, not the average of everything the sphere will eventually reach.
function VoxelWorldService:MaterialAt(position: Vector3, reach: number?): number
	local store = self._store
	local x, y, z = VoxelStore.WorldToCell(position)

	local id = store:Get(x, y, z)
	if id ~= 0 then
		return id
	end

	local limit = reach or VoxelConfig.Toughness.ProbeReach
	local best, nearest = 0, math.huge

	for dx = -limit, limit do
		for dy = -limit, limit do
			for dz = -limit, limit do
				local distance = math.max(math.abs(dx), math.abs(dy), math.abs(dz))
				if distance < nearest then
					local found = store:Get(x + dx, y + dy, z + dz)
					if found ~= 0 then
						best, nearest = found, distance
					end
				end
			end
		end
	end

	return best
end

-- the hole a falling piece leaves, shaped like the piece. every world cell in the
-- given box is asked whether the piece has a cell of its own in the same place,
-- which is exactly the test CarveAt does, walked the other way round.
--
-- the cost is the volume of the BOX, not the size of the piece, so a long thin wall
-- landing flat is cheaper than the sphere it replaces.
-- swept, not just overlapped. collision stops a falling piece AT the surface, so
-- what actually intersects the ground on the frame of impact is a cell or less --
-- testing plain overlap would imprint almost nothing. each ground cell is instead
-- walked back along the heading and asked whether the piece is there NOW, which
-- projects the piece's own cross section forward into the ground.
--
-- the inner walk breaks on its first hit, so the sweep costs well under its step
-- count on anything solid.
function VoxelWorldService:CarveShape(
	cells: { [number]: number },
	delta: CFrame,
	low: Vector3,
	high: Vector3,
	sweep: Vector3,
	steps: number
): (number, { { number } })
	local store = self._store
	local inverse = delta:Inverse()
	local removed = {}

	local minX, minY, minZ = VoxelStore.WorldToCell(low)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(high)

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				local id = store:Get(x, y, z)
				if id ~= 0 then
					local world = VoxelStore.CellToWorld(x, y, z)

					for step = 0, steps do
						local point = inverse * (world - sweep * (step / steps))
						local lx, ly, lz = VoxelStore.WorldToCell(point)

						if cells[VoxelStore.CellKey(lx, ly, lz)] then
							if store:Set(x, y, z, 0) then
								table.insert(removed, { x, y, z, id })
							end
							break
						end
					end
				end
			end
		end
	end

	return #removed, removed
end

-- a sphere, or a CAPSULE when a sweep is given: the same shape the flight bore already
-- makes, which is why the bore's cuts read as angled and a punch's did not. a sphere
-- meets a flat wall in a circle whatever direction it arrived from, so the only thing
-- an impact angle could change was where that circle sat. a swept shape has an axis, so
-- the wall cuts it obliquely and the opening comes out elongated along the blow.
--
-- swept as a true capsule rather than as N spheres along the line. the bore does the
-- latter because it is carving progressively along a path it does not know the end of;
-- here the whole segment is known up front, so one distance-to-segment test per cell is
-- both cheaper and free of the scalloping that discrete steps leave.
-- `floor` is a world Y below which nothing is removed.
--
-- it exists because a large crater is a sphere WIDER THAN THE PLAYER IS TALL centred at
-- their chest: at level 30 the radius is 12.26 and the root sits 6 studs up even at
-- double size, so a horizontal punch at a wall digs six studs into the ground and drops
-- the player into their own crater. no amount of aiming avoids that.
--
-- deliberately NOT the surface-normal clip that was tried and reverted. that derived a
-- plane by SAMPLING geometry, and every carved face in this system is a staircase, so
-- the sample was a step rather than a surface -- and inside a carved room one plane
-- cannot represent the five surfaces a sphere spans. this plane comes from the player
-- and from gravity instead: it is always horizontal, never sampled, and means one thing
-- everywhere -- do not dig out from under the person swinging.
--
-- applied by raising the loop's lower bound rather than by testing each cell, so it
-- costs nothing per cell and actually makes the carve slightly cheaper.
function VoxelWorldService:CarveDish(position: Vector3, width: number, depth: number, normal: Vector3): (number, { { number } })
	width = math.clamp(width, 0, VoxelConfig.MaxCarveRadius)
	depth = math.clamp(depth, 0, VoxelConfig.MaxCarveRadius)
	if width == 0 or depth == 0 then return 0, {} end
	local sphere = (width * width + depth * depth) / (2 * depth)
	local center = position - normal * (depth * 0.5)
	local reach = Vector3.new(
		width * math.sqrt(math.max(0, 1 - normal.X * normal.X)) + math.abs(normal.X) * depth * 0.5,
		width * math.sqrt(math.max(0, 1 - normal.Y * normal.Y)) + math.abs(normal.Y) * depth * 0.5,
		width * math.sqrt(math.max(0, 1 - normal.Z * normal.Z)) + math.abs(normal.Z) * depth * 0.5
	)
	local minX, minY, minZ = VoxelStore.WorldToCell(center - reach)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(center + reach)
	local removed, store = {}, self._store
	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				local offset = VoxelStore.CellToWorld(x, y, z) - position
				local inward = -offset:Dot(normal)
				if inward >= 0 and inward <= depth
					and offset:Dot(offset) + 2 * (sphere - depth) * inward <= width * width then
					local id = store:Get(x, y, z)
					if id ~= 0 and store:Set(x, y, z, 0) then table.insert(removed, { x, y, z, id }) end
				end
			end
		end
	end
	return #removed, removed
end

function VoxelWorldService:Carve(
	center: Vector3,
	radius: number,
	sweep: Vector3?,
	floor: number?
): (number, { { number } })
	local store = self._store
	local clamped = math.clamp(radius, 0, VoxelConfig.MaxCarveRadius)

	local travel = sweep or Vector3.zero
	local span = travel.Magnitude
	local tail = center + travel

	local reach = Vector3.one * clamped
	local low = Vector3.new(
		math.min(center.X, tail.X),
		math.min(center.Y, tail.Y),
		math.min(center.Z, tail.Z)
	) - reach
	local high = Vector3.new(
		math.max(center.X, tail.X),
		math.max(center.Y, tail.Y),
		math.max(center.Z, tail.Z)
	) + reach

	local minX, minY, minZ = VoxelStore.WorldToCell(low)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(high)

	if floor then
		local _, floorCell = VoxelStore.WorldToCell(Vector3.new(low.X, floor, low.Z))

		-- the cell WorldToCell lands on is the one the plane passes THROUGH, and its
		-- lower half is below the plane. keeping it took one cell layer off the top of
		-- whatever the player was standing on -- a shallow scrape rather than a hole,
		-- which is why it read as the guard nearly working instead of being off by one.
		--
		-- cells are included by their CENTRE below, so the bound is set the same way:
		-- the first cell whose centre is at or above the plane. no extra work in the
		-- loop, just a bound that agrees with the test it feeds.
		if VoxelStore.CellToWorld(0, floorCell, 0).Y < floor then
			floorCell += 1
		end

		minY = math.max(minY, floorCell)
	end

	local radiusSquared = clamped * clamped
	local removed = {}
	local invSpan = if span > 0.001 then 1 / (span * span) else 0

	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				local offset = VoxelStore.CellToWorld(x, y, z) - center

				if invSpan > 0 then
					local slide = math.clamp(offset:Dot(travel) * invSpan, 0, 1)
					offset -= travel * slide
				end

				if offset:Dot(offset) <= radiusSquared then
					local id = store:Get(x, y, z)
					if id ~= 0 and store:Set(x, y, z, 0) then
						table.insert(removed, { x, y, z, id })
					end
				end
			end
		end
	end

	return #removed, removed
end

-- a carve that only takes material connected to where it started, bounded by a
-- radius. a plain sphere carve reaches through gaps: standing on a floor with
-- another slab a few studs under it, the sphere takes a bite out of both. a flood
-- fill cannot cross the gap, so what comes away is always one attached mass.
local RIP_NEIGHBOURS = {
	{ 1, 0, 0 },
	{ -1, 0, 0 },
	{ 0, 1, 0 },
	{ 0, -1, 0 },
	{ 0, 0, 1 },
	{ 0, 0, -1 },
}

function VoxelWorldService:CarveConnected(seed: Vector3, radius: number, limit: number?): (number, { { number } })
	local store = self._store
	local clamped = math.clamp(radius, 0, VoxelConfig.MaxCarveRadius)
	local ceiling = limit or math.huge

	local sx, sy, sz = VoxelStore.WorldToCell(seed)

	-- the seed sits below the surface, but a thin floor can put it in open air
	if not store:IsSolid(sx, sy, sz) then
		local found = false
		for step = 1, math.ceil(clamped) do
			if store:IsSolid(sx, sy + step, sz) then
				sy, found = sy + step, true
				break
			end
			if store:IsSolid(sx, sy - step, sz) then
				sy, found = sy - step, true
				break
			end
		end
		if not found then
			return 0, {}
		end
	end

	local radiusSquared = clamped * clamped
	local visited = { [VoxelStore.CellKey(sx, sy, sz)] = true }
	local stackX, stackY, stackZ = { sx }, { sy }, { sz }
	local top = 1
	local removed = {}

	while top > 0 and #removed < ceiling do
		local x, y, z = stackX[top], stackY[top], stackZ[top]
		top -= 1

		local id = store:Get(x, y, z)
		if id ~= 0 and store:Set(x, y, z, 0) then
			table.insert(removed, { x, y, z, id })
		end

		for _, offset in RIP_NEIGHBOURS do
			local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
			local key = VoxelStore.CellKey(nx, ny, nz)

			if not visited[key] and store:IsSolid(nx, ny, nz) then
				local delta = VoxelStore.CellToWorld(nx, ny, nz) - seed
				if delta:Dot(delta) <= radiusSquared then
					visited[key] = true
					top += 1
					stackX[top], stackY[top], stackZ[top] = nx, ny, nz
				end
			end
		end
	end

	return #removed, removed
end

-- `fringe` finishes a cut that nearly went through.
--
-- what holds the two sides of a cut together is not a structural abstraction -- it is
-- literally the cells still solid where the cut just went. so this needs no flood, no
-- graph and no approximation: carve the slab, then look at what survived in the same
-- plane, and if it is a small enough share of what came out, take it too.
--
-- the margin inflates the WIDTH and the KERF and never the depth. inflating depth
-- would quietly make Depth mean something other than what it says, and material
-- surviving past the far face is that dial working, not a missed cut.
function VoxelWorldService:CarveBox(
	cframe: CFrame,
	half: Vector3,
	limit: number?,
	fringe: { Margin: number, Share: number, Min: number }?
): (number, { { number } })
	local removed = {}
	local ceiling = limit or math.huge
	local tile = VoxelConfig.SliceTile

	local acrossX = math.max(1, math.ceil(half.X * 2 / tile))
	local acrossZ = math.max(1, math.ceil(half.Z * 2 / tile))
	local subX = half.X / acrossX
	local subZ = half.Z / acrossZ
	local subHalf = Vector3.new(subX, half.Y, subZ)

	for ix = 1, acrossX do
		for iz = 1, acrossZ do
			local piece = cframe
				* CFrame.new(-half.X + subX * (2 * ix - 1), 0, -half.Z + subZ * (2 * iz - 1))

			self:_scanBox(piece, subHalf, ceiling, removed)

			if #removed >= ceiling then
				return #removed, removed
			end
		end
	end

	-- nothing came out means the cut was aimed at air, and there is no "nearly" to
	-- finish. a cut that hit its ceiling is not nearly through either -- it stopped
	-- early, and sweeping its fringe would hide that.
	if not fringe or #removed == 0 or #removed >= ceiling then
		return #removed, removed
	end

	local outer = Vector3.new(half.X + fringe.Margin, half.Y + fringe.Margin, half.Z)
	local left = {}
	self:_scanBox(cframe, outer, ceiling, left, true)

	-- normalised against what the cut itself took, so the rule reads the same at every
	-- kerf, depth and power level without knowing any of them. Min is what lets a cut
	-- that barely grazed still clear a couple of stragglers.
	local allowed = math.max(fringe.Min, math.floor(#removed * fringe.Share))
	if #left == 0 or #left > allowed then
		return #removed, removed
	end

	local store = self._store
	for _, cell in left do
		if store:Set(cell[1], cell[2], cell[3], 0) then
			table.insert(removed, cell)
		end
	end

	return #removed, removed
end

function VoxelWorldService:_scanBox(
	cframe: CFrame,
	half: Vector3,
	ceiling: number,
	removed: { { number } },
	probe: boolean?
)
	local store = self._store

	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local extent = Vector3.new(
		math.abs(r00) * half.X + math.abs(r01) * half.Y + math.abs(r02) * half.Z,
		math.abs(r10) * half.X + math.abs(r11) * half.Y + math.abs(r12) * half.Z,
		math.abs(r20) * half.X + math.abs(r21) * half.Y + math.abs(r22) * half.Z
	)

	local minX, minY, minZ = VoxelStore.WorldToCell(cframe.Position - extent)
	local maxX, maxY, maxZ = VoxelStore.WorldToCell(cframe.Position + extent)

	local chunkSize = VoxelStore.ChunkSize()

	local minCx, minCy, minCz = VoxelStore.ChunkOf(minX, minY, minZ)
	local maxCx, maxCy, maxCz = VoxelStore.ChunkOf(maxX, maxY, maxZ)

	for cx = minCx, maxCx do
		for cy = minCy, maxCy do
			for cz = minCz, maxCz do
				local chunk = store:GetChunk(cx, cy, cz)

				if chunk and chunk.Count > 0 then
					local baseX, baseY, baseZ = VoxelStore.ChunkMinCell(cx, cy, cz)
					local fromX = math.max(minX, baseX)
					local fromY = math.max(minY, baseY)
					local fromZ = math.max(minZ, baseZ)
					local toX = math.min(maxX, baseX + chunkSize - 1)
					local toY = math.min(maxY, baseY + chunkSize - 1)
					local toZ = math.min(maxZ, baseZ + chunkSize - 1)

					for x = fromX, toX do
						for y = fromY, toY do
							for z = fromZ, toZ do
								if #removed >= ceiling then
									return
								end

								local id = store:ChunkCell(chunk, x - baseX, y - baseY, z - baseZ)
								if id ~= 0 then
									local point = cframe:PointToObjectSpace(VoxelStore.CellToWorld(x, y, z))
									if
										math.abs(point.X) <= half.X
										and math.abs(point.Y) <= half.Y
										and math.abs(point.Z) <= half.Z
									then
										-- a probe reports what is there and leaves it alone, so
										-- the caller can decide before anything is dirtied
										if probe then
											table.insert(removed, { x, y, z, id })
										elseif store:Set(x, y, z, 0) then
											table.insert(removed, { x, y, z, id })
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

-- how much of the map is gone, 0 to 1.
--
-- measured against the cell count the map was BUILT with rather than a constant,
-- so it stays honest across a rotation where one map is four times the other. a
-- map that has lost half its cells reads 0.5 whether that is 700 thousand or two
-- million.
-- a map being built or torn down has no meaningful percent, so it reports nothing
-- rather than a number derived from a store that is mid-write. voxelising takes
-- nine seconds on the larger map and the hud pushes four times a second, so this
-- window is thirty six frames of whatever the half filled store happened to say.
function VoxelWorldService:Destroyed(): number
	if self._voxelising then
		return 0
	end

	local built = self._builtCells
	if not built or built <= 0 then
		-- said once per build rather than every frame. a zero here is
		-- indistinguishable from an untouched map on screen, which is exactly how
		-- it went unnoticed. the flag is cleared by Voxelise, because a warning
		-- that can only ever fire once is spent on the first startup and then
		-- silent for the rest of the session -- which is how it misled twice
		if not self._warnedBuilt then
			self._warnedBuilt = true
			self._log:Warn(`Destroyed() has no built cell count ({tostring(built)}), the map percent will read 0`)
		end
		return 0
	end

	local left = self._store:SolidCount()
	return math.clamp(1 - left / built, 0, 1)
end

-- the raw numbers behind the percent, for when it disagrees with the screen
function VoxelWorldService:DestroyedDebug(): (number, number)
	return self._builtCells or 0, self._store:SolidCount()
end

function VoxelWorldService:Reset(): number
	if not self._snapshot then
		-- not an error on its own: a build that knew the next map would be different
		-- deliberately kept no restore point. it IS worth saying, because the caller
		-- asked for the map back and is not getting it
		self._log:Warn("Reset() with no snapshot, the map is left as it stands")
		return 0
	end

	local started = os.clock()

	self._voxelising = true
	self._store:Clear()
	if self._render then
		self._render:Poof()
	end

	local filled = 0
	for key, id in self._snapshot do
		local x, y, z = VoxelStore.UnpackKey(key)
		self._store:Set(x, y, z, id)
		filled += 1
	end
	self._voxelising = false

	-- the angled parts are rebuilt rather than restored. they never lived in the
	-- store the snapshot captures, and the round wipes all debris before calling
	-- this -- so without rebuilding them a reset returns a map with every angled
	-- piece missing, and the second round is a different map from the first.
	table.clear(self._bridges)

	for _, source in self._alignedSource do
		self._debris:SpawnAligned(source.Cells, source.Frame)
	end

	self._log:Info(
		`reset to {filled} cells and {#self._alignedSource} angled parts`,
		`in {string.format("%.0f", (os.clock() - started) * 1000)}ms`
	)

	return filled
end

function VoxelWorldService:Start()
	self._debris = ServiceLoader:Get("VoxelDebrisService")

	-- fetched before the first Voxelise, which happens on the line below. the render
	-- service's own Start may not have run yet, so its folders can be missing --
	-- Poof handles that, and there is nothing to drop at boot anyway
	self._render = ServiceLoader:Get("VoxelRenderService")
	self:Voxelise()
end

return VoxelWorldService
