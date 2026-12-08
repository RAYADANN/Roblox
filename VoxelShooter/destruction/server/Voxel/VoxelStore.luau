local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VoxelConfig = require(Shared.Voxel.VoxelConfig)

local CHUNK = VoxelConfig.ChunkSize
local CHUNK_AREA = CHUNK * CHUNK
local CHUNK_VOLUME = CHUNK * CHUNK * CHUNK
local CELL = VoxelConfig.CellSize
local ORIGIN = VoxelConfig.Origin

local KEY_BIAS = 1024
local KEY_SPAN = KEY_BIAS * 2

-- Cells is a BUFFER, two bytes per cell, not a sparse hash. see §30 of Efficiency.md.
--
-- measured on this Luau, the hash cost 45.3 bytes per cell; a chunk buffer costs 2
-- flat and allocates its whole volume up front. the memory is the smaller half of
-- the win -- the real one is teardown, where dropping a map frees ONE object per
-- chunk instead of millions of table nodes, and that collection landed exactly when
-- players were being moved between maps.
--
-- two bytes rather than one deliberately. a palette id up to 255 would fit in one,
-- and this map uses about 33, but MaxPaletteEntries allows 4096 -- and a silent
-- truncation corrupting a map is the precise failure §45 already cost a session.
export type Chunk = {
	Cx: number,
	Cy: number,
	Cz: number,
	Key: number,
	Count: number,
	Cells: buffer,
}

local CELL_BYTES = 2
local MAX_ID = 65535

-- checked ONCE at load rather than on every write. Set is the hottest function in
-- the place -- a carve calls it thousands of times a frame -- and a branch there to
-- catch a config value that cannot change at runtime would be paid forever.
--
-- it fails loudly instead of clamping, because a palette id wider than a cell would
-- wrap and write a different material: the map would come up wrong rather than
-- broken, which is the failure that hides longest.
assert(
	VoxelConfig.MaxPaletteEntries <= MAX_ID,
	`VoxelStore holds {CELL_BYTES} bytes per cell (ids to {MAX_ID}) but MaxPaletteEntries is `
		.. `{VoxelConfig.MaxPaletteEntries}. widen CELL_BYTES to 4 and use buffer.readu32/writeu32.`
)

local VoxelStore = {}
VoxelStore.__index = VoxelStore

local function chunkKey(cx: number, cy: number, cz: number): number
	return (cx + KEY_BIAS) + (cy + KEY_BIAS) * KEY_SPAN + (cz + KEY_BIAS) * KEY_SPAN * KEY_SPAN
end

-- BYTE offset into a chunk's buffer, so zero based rather than the one based table
-- index this replaced. the multiply is what makes it a byte offset and not a cell
-- number -- passing a cell number to buffer.readu16 reads a neighbour's low half.
local function cellOffset(lx: number, ly: number, lz: number): number
	return (lx + ly * CHUNK + lz * CHUNK_AREA) * CELL_BYTES
end

function VoxelStore.CellOffset(lx: number, ly: number, lz: number): number
	return cellOffset(lx, ly, lz)
end

function VoxelStore.CellKey(x: number, y: number, z: number): number
	return (x + 8192) + (y + 8192) * 16384 + (z + 8192) * 16384 * 16384
end

function VoxelStore.UnpackKey(key: number): (number, number, number)
	local z = math.floor(key / (16384 * 16384))
	local y = math.floor((key - z * 16384 * 16384) / 16384)
	local x = key - z * 16384 * 16384 - y * 16384
	return x - 8192, y - 8192, z - 8192
end

function VoxelStore.BoxToWorld(gx: number, gy: number, gz: number, sx: number, sy: number, sz: number): (CFrame, Vector3)
	local size = Vector3.new(sx, sy, sz) * CELL
	local corner = ORIGIN + Vector3.new(gx, gy, gz) * CELL
	return CFrame.new(corner + size * 0.5), size
end

function VoxelStore.new()
	return setmetatable({
		_chunks = {} :: { [number]: Chunk },
		_dirty = {} :: { [number]: Chunk },
		_solidCount = 0,
		_chunkCount = 0,
	}, VoxelStore)
end

function VoxelStore.ChunkSize(): number
	return CHUNK
end

function VoxelStore.CellSize(): number
	return CELL
end

function VoxelStore.ChunkOf(x: number, y: number, z: number): (number, number, number)
	return math.floor(x / CHUNK), math.floor(y / CHUNK), math.floor(z / CHUNK)
end

function VoxelStore.CellToWorld(x: number, y: number, z: number): Vector3
	return ORIGIN + Vector3.new((x + 0.5) * CELL, (y + 0.5) * CELL, (z + 0.5) * CELL)
end

function VoxelStore.WorldToCell(position: Vector3): (number, number, number)
	local offset = position - ORIGIN
	return math.floor(offset.X / CELL), math.floor(offset.Y / CELL), math.floor(offset.Z / CELL)
end

function VoxelStore.ChunkMinCell(cx: number, cy: number, cz: number): (number, number, number)
	return cx * CHUNK, cy * CHUNK, cz * CHUNK
end

function VoxelStore:GetChunk(cx: number, cy: number, cz: number): Chunk?
	return self._chunks[chunkKey(cx, cy, cz)]
end

function VoxelStore:_ensureChunk(cx: number, cy: number, cz: number): Chunk
	local key = chunkKey(cx, cy, cz)
	local chunk = self._chunks[key]
	if not chunk then
		-- the whole volume up front, zero filled. a buffer pays for its holes, which
		-- is the trade: this map runs about 56% occupancy across its solid chunks and
		-- is comfortably on the right side of it. re-check on a map made of thin
		-- scattered geometry before assuming it still holds.
		chunk = {
			Cx = cx,
			Cy = cy,
			Cz = cz,
			Key = key,
			Count = 0,
			Cells = buffer.create(CHUNK_VOLUME * CELL_BYTES),
		}
		self._chunks[key] = chunk
		self._chunkCount += 1
	end
	return chunk
end

function VoxelStore:Get(x: number, y: number, z: number): number
	local chunk = self._chunks[chunkKey(math.floor(x / CHUNK), math.floor(y / CHUNK), math.floor(z / CHUNK))]
	if not chunk then
		return 0
	end
	return buffer.readu16(chunk.Cells, cellOffset(x % CHUNK, y % CHUNK, z % CHUNK))
end

function VoxelStore:IsSolid(x: number, y: number, z: number): boolean
	return self:Get(x, y, z) ~= 0
end

function VoxelStore:Set(x: number, y: number, z: number, id: number): boolean
	local cx, cy, cz = math.floor(x / CHUNK), math.floor(y / CHUNK), math.floor(z / CHUNK)
	local index = cellOffset(x % CHUNK, y % CHUNK, z % CHUNK)

	if id == 0 then
		local chunk = self._chunks[chunkKey(cx, cy, cz)]
		if not chunk then
			return false
		end
		-- 0 IS the empty value now, where the hash used nil. the distinction the old
		-- code drew between "never written" and "written empty" no longer exists,
		-- and never meant anything to a caller
		if buffer.readu16(chunk.Cells, index) == 0 then
			return false
		end
		buffer.writeu16(chunk.Cells, index, 0)
		chunk.Count -= 1
		self._solidCount -= 1
		self._dirty[chunk.Key] = chunk
		return true
	end

	local chunk = self:_ensureChunk(cx, cy, cz)
	local previous = buffer.readu16(chunk.Cells, index)
	if previous == id then
		return false
	end
	if previous == 0 then
		chunk.Count += 1
		self._solidCount += 1
	end
	buffer.writeu16(chunk.Cells, index, id)
	self._dirty[chunk.Key] = chunk
	return true
end

function VoxelStore:FillBox(minX: number, minY: number, minZ: number, maxX: number, maxY: number, maxZ: number, id: number): number
	local changed = 0
	for x = minX, maxX do
		for y = minY, maxY do
			for z = minZ, maxZ do
				if self:Set(x, y, z, id) then
					changed += 1
				end
			end
		end
	end
	return changed
end

function VoxelStore:Clear()
	for _, chunk in self._chunks do
		if chunk.Count > 0 then
			-- one memset over the chunk rather than dropping thousands of hash nodes
			-- for the collector to walk later. this is the teardown half of §30
			buffer.fill(chunk.Cells, 0, 0)
			chunk.Count = 0
			self._dirty[chunk.Key] = chunk
		end
	end
	self._solidCount = 0
end

function VoxelStore:MarkDirty(cx: number, cy: number, cz: number)
	local chunk = self._chunks[chunkKey(cx, cy, cz)]
	if chunk then
		self._dirty[chunk.Key] = chunk
	end
end

function VoxelStore:ConsumeDirty(): { Chunk }
	local out = {}
	for _, chunk in self._dirty do
		table.insert(out, chunk)
	end
	table.clear(self._dirty)
	return out
end

function VoxelStore:HasDirty(): boolean
	return next(self._dirty) ~= nil
end

function VoxelStore:Chunks(): { [number]: Chunk }
	return self._chunks
end

function VoxelStore:SolidCount(): number
	return self._solidCount
end

function VoxelStore:ChunkCount(): number
	return self._chunkCount
end

function VoxelStore:ChunkCell(chunk: Chunk, lx: number, ly: number, lz: number): number
	return buffer.readu16(chunk.Cells, cellOffset(lx, ly, lz))
end

function VoxelStore:Bounds(): (Vector3?, Vector3?)
	local minCell, maxCell
	for _, chunk in self._chunks do
		if chunk.Count > 0 then
			local lo = Vector3.new(chunk.Cx, chunk.Cy, chunk.Cz) * CHUNK
			local hi = lo + Vector3.one * (CHUNK - 1)
			minCell = if minCell then minCell:Min(lo) else lo
			maxCell = if maxCell then maxCell:Max(hi) else hi
		end
	end
	return minCell, maxCell
end

VoxelStore.ChunkVolume = CHUNK_VOLUME

return VoxelStore
