--!nonstrict
-- Leaderboards (server, flow 07.11): all-time top-10 boards on the lobby island — Kills, Wins, Played, BucksSpent.
-- Every Match.LeaderboardInterval s (and when a player leaves) the players' saved Stats are written to an
-- OrderedDataStore per board, then the top-10 of each board is read and published for the clients.
-- Studio = always a MOCK (in-memory store: the current players only), so tests never touch live boards.
-- Source of the numbers: PlayerData Stats.Kills / Stats.Wins / Stats.Matches (= Played) / Stats.BucksSpent.
-- Client data (read with Shared.LeaderboardData): ReplicatedStorage.Leaderboards (attribute UpdatedAt) /
--   <Board> (Folder) / "1".."10" (IntValue: Value = score; attributes UserId, Name).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig")).Match
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local Leaderboards = {}
Leaderboards.Version = "v1"
-- board → Stats field
Leaderboards.Boards = {
	{ Id = "Kills", Field = "Kills" },
	{ Id = "Wins", Field = "Wins" },
	{ Id = "Played", Field = "Matches" },
	{ Id = "BucksSpent", Field = "BucksSpent" },
}

local mock = RunService:IsStudio()
local mockData: { [string]: { [number]: number } } = {}
local names: { [number]: string } = {}
local stores = {}

local root = ReplicatedStorage:FindFirstChild("Leaderboards") or Instance.new("Folder")
root.Name = "Leaderboards"
root.Parent = ReplicatedStorage

local function store(id: string)
	if not stores[id] then
		stores[id] = DataStoreService:GetOrderedDataStore("LB_" .. id .. "_" .. Leaderboards.Version)
	end
	return stores[id]
end

local function retry(fn)
	for i = 1, 3 do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		warn("[Leaderboards]", res)
		task.wait(i * 2)
	end
	return false, nil
end

local function write(id: string, userId: number, value: number)
	value = math.max(0, math.floor(value))
	if mock then
		mockData[id] = mockData[id] or {}
		mockData[id][userId] = value
		return
	end
	retry(function()
		store(id):SetAsync(tostring(userId), value)
	end)
end

local function readTop(id: string): { { UserId: number, Value: number } }
	local out = {}
	if mock then
		for uid, v in mockData[id] or {} do
			table.insert(out, { UserId = uid, Value = v })
		end
		table.sort(out, function(a, b)
			return a.Value > b.Value
		end)
		while #out > Config.LeaderboardSize do
			table.remove(out)
		end
		return out
	end
	local ok, page = retry(function()
		return store(id):GetSortedAsync(false, Config.LeaderboardSize):GetCurrentPage()
	end)
	for _, e in ok and page or {} do
		table.insert(out, { UserId = tonumber(e.key) or 0, Value = e.value })
	end
	return out
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	if userId <= 0 then
		return "Player" -- Studio test users
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = ok and n or ("#" .. userId)
	return names[userId]
end

local function saveStats(player: Player)
	local data = PlayerData.Get(player)
	local stats = data and data.Stats
	if not stats then
		return
	end
	names[player.UserId] = player.DisplayName
	for _, b in Leaderboards.Boards do
		write(b.Id, player.UserId, stats[b.Field] or 0)
	end
end

local function publish(id: string, rows)
	local f = root:FindFirstChild(id)
	if not f then
		f = Instance.new("Folder")
		f.Name = id
		f.Parent = root
	end
	for i = 1, Config.LeaderboardSize do
		local v = f:FindFirstChild(tostring(i))
		local r = rows[i]
		if r then
			if not v then
				v = Instance.new("IntValue")
				v.Name = tostring(i)
				v.Parent = f
			end
			v.Value = r.Value
			v:SetAttribute("UserId", r.UserId)
			v:SetAttribute("Name", nameOf(r.UserId))
		elseif v then
			v.Parent = nil -- fewer rows than before (rare): the slot is removed from the board
		end
	end
end

function Leaderboards.Refresh()
	for _, p in Players:GetPlayers() do
		saveStats(p)
	end
	for _, b in Leaderboards.Boards do
		publish(b.Id, readTop(b.Id))
	end
	root:SetAttribute("UpdatedAt", workspace:GetServerTimeNow())
	root:SetAttribute("Mock", mock)
end

local started = false
function Leaderboards.Start()
	if started then
		return
	end
	started = true
	Players.PlayerRemoving:Connect(saveStats)
	PlayerData.OnLoaded:Connect(function(player)
		saveStats(player) -- a new player shows up on the boards right away (mock) / at the next refresh
	end)
	task.spawn(function()
		task.wait(5)
		while true do
			Leaderboards.Refresh()
			task.wait(workspace:GetAttribute("LeaderboardInterval") or Config.LeaderboardInterval)
		end
	end)
	if mock then
		print("[Leaderboards] Studio: OrderedDataStore MOCK (current players only)")
	end
end

return Leaderboards
