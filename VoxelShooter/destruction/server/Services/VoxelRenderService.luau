local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local ChunkMesher = require(script.Parent.Parent.Voxel.ChunkMesher)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local VoxelStore = require(script.Parent.Parent.Voxel.VoxelStore)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local VoxelRenderService = {
	Name = "VoxelRenderService",
}

function VoxelRenderService:Init()
	self._log = Logger.new("VoxelRender")
	self._containers = {}
	self._queue = {}
	self._queued = {}
	self._partCount = 0
	self._settled = false
end

function VoxelRenderService:Start()
	local world = ServiceLoader:Get("VoxelWorldService")
	self._world = world
	self._store = world:GetStore()

	local existing = Workspace:FindFirstChild(VoxelConfig.RenderFolder)
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = VoxelConfig.RenderFolder
	folder.Parent = Workspace
	self._folder = folder
	self:_newGeneration()

	RunService.Heartbeat:Connect(function()
		self:_flush()
	end)
end

-- chunk containers live one level down, in a folder that is REPLACED rather than
-- emptied.
--
-- VoxelWorld itself has to keep its identity: VoxelGrabService and the weapon and
-- spike controllers each cache it once as a raycast filter root, and destroying it
-- would leave them filtering against a dead instance for the rest of the session.
-- they all filter by DESCENDANTS, so parts sitting a level deeper still match.
function VoxelRenderService:_newGeneration()
	local generation = Instance.new("Folder")
	generation.Name = "Generation"
	generation.Parent = self._folder
	self._generation = generation
end

-- drop the entire rendered world in one go.
--
-- the per-chunk path releases ~2,000 container folders one at a time, each its own
-- removal replicated to every client, spread over frames by the render budget.
-- destroying their shared parent is a SINGLE removal and the client discards the
-- subtree without being told about the pieces -- which is the version a phone wants,
-- and it is one sharp frame instead of a smear.
function VoxelRenderService:Poof(): number
	if not self._generation then
		return 0
	end

	local dropped = self._partCount

	self._generation:Destroy()
	self:_newGeneration()

	-- the queue is dropped with them. every chunk in it refers to geometry that no
	-- longer exists, and anything the next map wants will be dirtied again by the
	-- build that follows
	table.clear(self._containers)
	table.clear(self._queue)
	table.clear(self._queued)
	self._partCount = 0
	self._settled = false

	return dropped
end

function VoxelRenderService:PartCount(): number
	return self._partCount
end

-- whether the world is STANDING, rather than merely stored.
--
-- the store being full and the map existing are different moments: the cells are
-- written in one pass and the parts are emitted after, over a budget, across as many
-- frames as it takes. anything that has to know the ground is really there -- the
-- round loop opening the lobby floor -- wants this and not the store.
--
-- false while a queue is draining and false again the moment anything is dirtied, so
-- it answers for right now and is not a one time build flag.
function VoxelRenderService:IsSettled(): boolean
	return self._settled
end

function VoxelRenderService:RebuildAll()
	for _, chunk in self._store:Chunks() do
		self._store:MarkDirty(chunk.Cx, chunk.Cy, chunk.Cz)
	end
	self._settled = false
end

function VoxelRenderService:_flush()
	if self._world:IsVoxelising() then
		return
	end

	local queue = self._queue
	for _, chunk in self._store:ConsumeDirty() do
		if not self._queued[chunk.Key] then
			self._queued[chunk.Key] = true
			table.insert(queue, chunk)
		end
	end

	if #queue == 0 then
		if not self._settled and self._partCount > 0 then
			self._settled = true
			-- the join loading screen waits on this: the first time the map is fully
			-- built, it is safe to let players see and walk on it
			if not game:GetService("Workspace"):GetAttribute("WorldReady") then
				game:GetService("Workspace"):SetAttribute("WorldReady", true)
			end
			self._log:Info(
				`built {self._partCount} parts from {self._store:SolidCount()} cells`,
				`across {self._store:ChunkCount()} chunks`
			)
		end
		return
	end

	self._settled = false

	-- the budget decides how much re-meshing happens; this decides which. without
	-- it the queue is consumed in whatever order chunks were dirtied, so a crater
	-- behind a player can be rebuilt before the one they are standing in, and the
	-- same budget feels far slower than it is.
	--
	-- a single partitioning pass rather than a sort. sorting the queue every frame
	-- costs about as much as the budget it is protecting, while one pass is linear
	-- and only has to separate near from far, not order them.
	self:_prioritise(queue)

	-- a whole map queued is a different job from a carve. the queue depth is the tell,
	-- so nothing has to be told what phase the round is in -- which keeps the
	-- renderer dependent on the store and nothing else.
	local bulk = #queue > VoxelConfig.RenderBulkThreshold
	local instant = bulk and VoxelConfig.InstantBuild
	local budget = if bulk then self:_bulkBudget(#queue) else VoxelConfig.RenderBudget

	local started = os.clock()
	local done = 0
	repeat
		local chunk = table.remove(queue)
		self._queued[chunk.Key] = nil
		self:_rebuildChunk(chunk)
		done += 1
	until #queue == 0 or (not instant and os.clock() - started > budget)

	-- what a chunk actually costs on THIS machine and THIS map, rather than a
	-- constant. it is the only input the target has, so it is measured rather than
	-- assumed, and smoothed so one unusually heavy chunk does not swing the budget.
	if done > 0 then
		local each = (os.clock() - started) / done
		self._perChunk = if self._perChunk then self._perChunk * 0.8 + each * 0.2 else each
	end

	if #queue == 0 then
		self._deadline = nil
	end
end

-- how much of this frame a whole-map build may take, to land on RenderBulkSeconds.
--
-- the deadline is set once when a bulk drain begins and then divided into: work left
-- over frames left. so a build that falls behind speeds up and one that is ahead
-- eases off, and both maps aim at the same wall clock without either being tuned.
function VoxelRenderService:_bulkBudget(remaining: number): number
	local target = VoxelConfig.RenderBulkSeconds
	if not target or target <= 0 then
		return VoxelConfig.RenderBulkMaxFrame
	end

	if not self._deadline then
		self._deadline = os.clock() + target
	end

	local perChunk = self._perChunk or 0.004
	local left = math.max(self._deadline - os.clock(), 1 / 60)
	local frames = math.max(left * 60, 1)

	-- clamped at both ends: never below the gameplay budget (or a build that is
	-- already late would crawl), never above the cap (or the server stops ticking)
	return math.clamp(remaining * perChunk / frames, VoxelConfig.RenderBudget, VoxelConfig.RenderBulkMaxFrame)
end

function VoxelRenderService:_prioritise(queue)
	if #queue < 2 then
		return
	end

	local eyes = nil
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			eyes = eyes or {}
			table.insert(eyes, root.Position)
		end
	end

	if not eyes then
		return
	end

	local reach = VoxelConfig.RenderNearRadius * VoxelConfig.RenderNearRadius
	local half = VoxelConfig.ChunkSize * 0.5
	local near, far = {}, {}

	for _, chunk in queue do
		-- cached on the chunk. a chunk's centre is fixed by its coordinates, so this
		-- was recomputing the same handful of Vector3s for every queued chunk on every
		-- frame the queue was not empty. survives a store Clear intact, since Clear
		-- reuses the chunk tables and the coordinates do not move.
		local centre = chunk.Centre
		if not centre then
			local cx, cy, cz = VoxelStore.ChunkMinCell(chunk.Cx, chunk.Cy, chunk.Cz)
			centre = VoxelStore.CellToWorld(cx + half, cy + half, cz + half)
			chunk.Centre = centre
		end

		local close = false
		for _, eye in eyes do
			local offset = centre - eye
			if offset:Dot(offset) <= reach then
				close = true
				break
			end
		end

		table.insert(if close then near else far, chunk)
	end

	-- rebuilt from the end, so the near ones go last and are taken first
	table.clear(queue)
	for _, chunk in far do
		table.insert(queue, chunk)
	end
	for _, chunk in near do
		table.insert(queue, chunk)
	end
end

-- keyed by Enum.Material rather than by palette id, because palette ids are handed
-- out fresh on every map load and a cache keyed by them would serve the previous
-- map's material to the next one.
local physicsCache = {}

local function physicsFor(material: Enum.Material): PhysicalProperties
	local cached = physicsCache[material]
	if not cached then
		local base = PhysicalProperties.new(material)
		cached = PhysicalProperties.new(
			base.Density,
			base.Friction,
			VoxelConfig.WorldPhysics.Elasticity,
			base.FrictionWeight,
			VoxelConfig.WorldPhysics.ElasticityWeight
		)
		physicsCache[material] = cached
	end
	return cached
end

function VoxelRenderService:_rebuildChunk(chunk)
	local entry = self._containers[chunk.Key]

	if chunk.Count == 0 then
		if entry then
			self._partCount -= #entry.Parts
			entry.Folder:Destroy()
			self._containers[chunk.Key] = nil
		end
		return
	end

	if not entry then
		local folder = Instance.new("Folder")
		folder.Name = `Chunk_{chunk.Cx}_{chunk.Cy}_{chunk.Cz}`
		folder.Parent = self._generation
		entry = { Folder = folder, Parts = {} }
		self._containers[chunk.Key] = entry
	end

	local boxes = ChunkMesher.Build(chunk)
	local baseX, baseY, baseZ = VoxelStore.ChunkMinCell(chunk.Cx, chunk.Cy, chunk.Cz)
	local parts = entry.Parts
	local previous = #parts
	local wanted = math.min(#boxes, VoxelConfig.MaxPartsPerChunk)

	if #boxes > wanted then
		self._log:Warn(`{entry.Folder.Name} meshed to {#boxes} parts, truncated at {wanted}`)
	end

	local function boxToPart(index: number): (Vector3, CFrame, any)
		local box = boxes[index]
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

	for index = previous + 1, wanted do
		local size, cframe, material = boxToPart(index)
		local part = Instance.new("Part")
		if VoxelConfig.NamePartsByMaterial then
			part.Name = material.Name
		end
		part.Size = size
		part.CFrame = cframe
		part.Anchored = true
		part.Color = material.Color
		part.Material = material.Material
		-- only when there is one. a fresh part is already blank, and this is a string
		-- property on every part of the map.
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
		part.Parent = entry.Folder
		parts[index] = part
	end

	for index = 1, math.min(previous, wanted) do
		local size, cframe, material = boxToPart(index)
		local part = parts[index]
		if VoxelConfig.NamePartsByMaterial then
			part.Name = material.Name
		end
		part.Size = size
		part.CFrame = cframe
		part.Color = material.Color
		part.Material = material.Material
		-- assigned even when blank, unlike the create path above. a variant is NOT
		-- cleared by changing Material -- verified -- so a pooled part handed a plain
		-- material would keep wearing the texture of the one it used to be.
		part.MaterialVariant = material.Variant or ""
		part.Transparency = material.Transparency or 0
		part.Reflectance = material.Reflectance or 0
		part.TopSurface = material.TopSurface
		part.BottomSurface = material.BottomSurface
		part.LeftSurface = material.LeftSurface
		part.RightSurface = material.RightSurface
		part.FrontSurface = material.FrontSurface
		part.BackSurface = material.BackSurface
		-- reassigned with the material, since a pooled part can come back as a
		-- different one and would otherwise keep the previous material's density
		part.CustomPhysicalProperties = physicsFor(material.Material)
	end

	for index = previous, wanted + 1, -1 do
		parts[index]:Destroy()
		parts[index] = nil
	end

	self._partCount += wanted - previous
end

return VoxelRenderService
