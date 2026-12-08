local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VoxelConfig = require(Shared.Voxel.VoxelConfig)

local BoxMesher = require(script.Parent.BoxMesher)
local VoxelStore = require(script.Parent.VoxelStore)

local CHUNK = VoxelConfig.ChunkSize

-- hoisted out of the closure below, which BoxMesher calls several times per cell --
-- roughly a hundred thousand times per chunk. these are two table lookups each that
-- do not need repeating.
--
-- the offset still comes from VoxelStore rather than being reproduced here on
-- purpose: inlining it measured 4% and would put the cell layout in two files, so a
-- store that later widened to four bytes per cell would leave this reading halves of
-- neighbouring cells with nothing to catch it.
local cellOffset = VoxelStore.CellOffset
local readCell = buffer.readu16

local ChunkMesher = {}

export type Box = BoxMesher.Box

function ChunkMesher.Build(chunk: VoxelStore.Chunk): { Box }
	if chunk.Count == 0 then
		return {}
	end

	-- 0 is converted back to nil, and that is load bearing.
	--
	-- BoxMesher tests solidity with `if id then`, and in Lua 0 IS TRUTHY -- handing
	-- it the buffer's raw read would mesh every empty cell as solid and emit each
	-- chunk as one filled block. BoxMesher is left alone on purpose: VoxelDebrisService
	-- shares it with a hash keyed by global cell key that still yields nil, so the
	-- conversion belongs here rather than in the contract both of them use.
	local cells = chunk.Cells
	return BoxMesher.Build(CHUNK, CHUNK, CHUNK, function(lx, ly, lz)
		local id = readCell(cells, cellOffset(lx, ly, lz))
		return if id ~= 0 then id else nil
	end)
end

return ChunkMesher
