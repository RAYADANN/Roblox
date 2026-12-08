local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local VoxelScoreService = {
	Name = "VoxelScoreService",
}

function VoxelScoreService:Init()
	self._log = Logger.new("VoxelScore")
	self._tally = {}
	self._dirty = false
	self._nextFlush = 0
	self.Awarded = Signal.new()
end

function VoxelScoreService:Start()
	self._remote = Remotes.Unreliable("VoxelScore")

	local round = ServiceLoader:Get("VoxelRoundService")
	round.RoundStarted:Connect(function()
		self:Reset()
	end)
	round.RoundEnded:Connect(function(number: number)
		self:_report(number)
	end)

	for _, player in Players:GetPlayers() do
		self:_entry(player.UserId, player.Name)
		self:_board(player)
	end

	Players.PlayerAdded:Connect(function(player)
		self:_entry(player.UserId, player.Name)
		self:_board(player)
		self._dirty = true
	end)

	-- THE TALLY IS PRUNED. entries were created on join and never removed, so on a
	-- server that had been up for hours it held every player who had ever been in it
	-- -- and the whole thing was serialised into one broadcast every second.
	--
	-- dropped rather than kept for a final scoreboard: they are not here to be shown
	-- one, and the round report is written from whoever is still in.
	Players.PlayerRemoving:Connect(function(player)
		self._tally[player.UserId] = nil
		self._dirty = true
	end)

	RunService.Heartbeat:Connect(function()
		self:_flush()
	end)
end

function VoxelScoreService:_entry(userId: number, name: string?)
	local entry = self._tally[userId]
	if entry then
		if name then
			entry.Name = name
		end
		return entry
	end

	entry = {
		UserId = userId,
		Name = name or tostring(userId),
		Points = 0,
		Cells = 0,
		Collapses = 0,
		CollapsedCells = 0,
	}

	self._tally[userId] = entry
	return entry
end

function VoxelScoreService:_board(player: Player)
	if not VoxelConfig.Scoring.Leaderstats then
		return
	end

	-- FOUND OR CREATED, never created blind.
	--
	-- Roblox reads exactly one folder called leaderstats and ignores any second one,
	-- so two services each making their own means whichever lost the race has columns
	-- that simply never appear. this service owns the round score and another owns the
	-- profile stats; both write into the same folder and neither may assume it is
	-- first.
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end

	for _, name in { "Points", "Cells", "Drops" } do
		if not stats:FindFirstChild(name) then
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = stats
		end
	end
end

function VoxelScoreService:_post()
	if not VoxelConfig.Scoring.Leaderstats then
		return
	end

	for _, player in Players:GetPlayers() do
		local stats = player:FindFirstChild("leaderstats")
		local entry = stats and self._tally[player.UserId]
		if entry then
			stats.Points.Value = math.floor(entry.Points)
			stats.Cells.Value = entry.Cells + entry.CollapsedCells
			stats.Drops.Value = entry.Collapses
		end
	end
end

function VoxelScoreService:CreditFor(player: Player?): number?
	if not player or not player.Parent then
		return nil
	end

	-- the userId is held rather than the Player, because a parked search or a
	-- backlogged carve can resolve long after whoever caused it has left, and a
	-- reference to a destroyed instance would keep the whole character alive.
	self:_entry(player.UserId, player.Name)
	return player.UserId
end

-- what a number of cells is WORTH, with nothing credited to anyone.
--
-- split out of Award so that a payout which is not damage -- the lobby's punching
-- bags, which pay a share of what the same punch would take out of a real wall -- can
-- be priced through the EXACT arithmetic the map uses, rather than through a second
-- copy of it that drifts the first time a material value moves.
--
-- keyed on the material NAME rather than an id, because a bag is not made of voxels
-- and has no id to give. Award resolves its id and calls straight through.
function VoxelScoreService:PointsFor(cells: number, kind: string, material: string?, generation: number?): number
	if cells <= 0 then
		return 0
	end

	local scoring = VoxelConfig.Scoring
	local rate = scoring[kind]
	if not rate then
		return 0
	end

	local falloff = scoring.GenerationFalloff[(generation or 0) + 1]
	if not falloff then
		return 0
	end

	return cells * rate * (scoring.MaterialValue[material or ""] or 1) * falloff
end

function VoxelScoreService:Award(credit: number?, kind: string, cells: number, materialId: number?, generation: number?)
	if not credit or cells <= 0 then
		return 0
	end

	local material
	if materialId then
		material = VoxelPalette.Get(materialId).Material.Name
	end

	local points = self:PointsFor(cells, kind, material, generation)
	if points <= 0 then
		return 0
	end

	local entry = self:_entry(credit)
	entry.Points += points

	if kind == "Collapse" then
		entry.Collapses += 1
		entry.CollapsedCells += cells
	else
		entry.Cells += cells
	end

	self._dirty = true
	self.Awarded:Fire(credit, kind, points, cells)

	return points
end

function VoxelScoreService:Standings(): { { [string]: any } }
	local rows = {}
	for _, entry in self._tally do
		table.insert(rows, entry)
	end

	table.sort(rows, function(a, b)
		return a.Points > b.Points
	end)

	return rows
end

function VoxelScoreService:Reset()
	for _, entry in self._tally do
		entry.Points = 0
		entry.Cells = 0
		entry.Collapses = 0
		entry.CollapsedCells = 0
	end

	self._dirty = true
end

function VoxelScoreService:_flush()
	if not self._dirty then
		return
	end

	local now = os.clock()
	if now < self._nextFlush then
		return
	end

	self._nextFlush = now + VoxelConfig.Scoring.FlushInterval
	self._dirty = false
	self:_post()

	-- BOUNDED BY CONFIG, not by how many people have passed through. an unreliable
	-- event is the right channel for a once-a-second snapshot -- losing one is
	-- invisible when the next is a second behind it -- but only while it fits in the
	-- 900 bytes that channel allows. over that it is discarded whole, which turns a
	-- dropped frame into a scoreboard that never updates again.
	--
	-- PACKED POSITIONALLY, because the field names went over the wire on every row.
	-- measured, twenty rows of {UserId=,Name=,Points=,Cells=,Collapses=} came to 1,672
	-- bytes -- about 84 a row, and roughly half of that was those five keys repeated.
	-- the client rebuilds the named shape on arrival, so nothing downstream changed.
	local payload = {}
	local limit = VoxelConfig.Scoring.BroadcastMax or 20

	for _, entry in self:Standings() do
		if #payload >= limit then
			break
		end
		table.insert(payload, {
			entry.UserId,
			entry.Name,
			math.floor(entry.Points),
			entry.Cells + entry.CollapsedCells,
			entry.Collapses,
		})
	end

	self._remote:FireAllClients(payload)
end

function VoxelScoreService:_report(number: number)
	local standings = self:Standings()
	if #standings == 0 then
		return
	end

	local parts = {}
	for place, entry in standings do
		table.insert(
			parts,
			`{place}. {entry.Name} {math.floor(entry.Points)}pts`
				.. ` ({entry.Cells} cells, {entry.Collapses} collapses / {entry.CollapsedCells} cells)`
		)
	end

	self._log:Info(`round {number} standings: ` .. table.concat(parts, ", "))
end

return VoxelScoreService
