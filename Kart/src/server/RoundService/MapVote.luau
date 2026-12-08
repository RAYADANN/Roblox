--!nonstrict
-- MapVote (server, flow 07.11): in the Lobby phase players vote for one of 3 maps; the majority wins, a tie (or no
-- votes) = random among the tied. The winner is loaded into workspace.Arena before the match.
-- Builder contract:
--   ServerStorage.Maps.<MapId> — Model = a whole arena (tags KartSpawn / ItemBoxSpawn / BotWaypoint / Hazard /
--     RespawnPoint / Cover inside, as workspace.Arena today). Attributes: DisplayName (string), Preview (image
--     "rbxassetid://…", "" = placeholder card), CloneOf (stubs only: load ServerStorage.Maps.<CloneOf> instead).
--   workspace.Arena — attribute MapId = the loaded map. The edit-time arena is cached into ServerStorage.Maps.<MapId>
--     at server start when Maps has no model with that id (so the real arena is not stored twice in the place).
-- Client state (UI reads, never writes): ReplicatedStorage.MapVote — attributes Open (bool), EndsAt (server time),
--   Winner (MapId after the vote); children Option1..3 (Folder; attributes Map, Display, Image, Votes).
--   Player attribute VotedMap = 1..3 (0 = not voted).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MapLighting = require(script.Parent.MapLighting)

local MapVote = {}
MapVote.OnLoaded = Instance.new("BindableEvent") -- (mapId) after a NEW arena instance was put into workspace
MapVote.Options = 3

local votes: { [Player]: number } = {}
local options: { string } = {}
local open = false

local state = ReplicatedStorage:FindFirstChild("MapVote") or Instance.new("Folder")
state.Name = "MapVote"
state.Parent = ReplicatedStorage

local function mapsFolder(): Folder
	local f = ServerStorage:FindFirstChild("Maps")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Maps"
		f.Parent = ServerStorage
	end
	return f
end

local function source(id: string): Model?
	local m = mapsFolder():FindFirstChild(id)
	local alias = m and m:GetAttribute("CloneOf")
	if type(alias) == "string" and alias ~= "" and alias ~= id then
		return mapsFolder():FindFirstChild(alias)
	end
	return m
end

local function allMaps(): { string }
	local out = {}
	for _, m in mapsFolder():GetChildren() do
		if m:IsA("Model") and source(m.Name) then
			table.insert(out, m.Name)
		end
	end
	table.sort(out)
	return out
end

local function publish()
	local counts = {}
	for _, i in votes do
		counts[i] = (counts[i] or 0) + 1
	end
	for i = 1, MapVote.Options do
		local f = state:FindFirstChild("Option" .. i)
		if not f then
			f = Instance.new("Folder")
			f.Name = "Option" .. i
			f.Parent = state
		end
		local id = options[i]
		local m = id and mapsFolder():FindFirstChild(id)
		f:SetAttribute("Map", id or "")
		f:SetAttribute("Display", m and (m:GetAttribute("DisplayName") or id) or "")
		f:SetAttribute("Image", m and (m:GetAttribute("Preview") or "") or "")
		f:SetAttribute("Votes", counts[i] or 0)
	end
	state:SetAttribute("Open", open)
end

-- start a vote: up to 3 random different maps
function MapVote.Open(endsAt: number)
	local pool = allMaps()
	table.clear(options)
	while #options < MapVote.Options and #pool > 0 do
		table.insert(options, table.remove(pool, math.random(1, #pool)))
	end
	table.clear(votes)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("VotedMap", 0)
	end
	open = true
	state:SetAttribute("EndsAt", endsAt)
	state:SetAttribute("Winner", "")
	publish()
	print("[MapVote] open:", table.concat(options, ", "))
end

function MapVote.SetEndsAt(endsAt: number)
	state:SetAttribute("EndsAt", endsAt)
end

-- end the vote → winning MapId (nil when there are no maps at all)
function MapVote.Close(): string?
	open = false
	local counts = {}
	for _, i in votes do
		counts[i] = (counts[i] or 0) + 1
	end
	local best, tied = -1, {}
	for i, id in options do
		local n = counts[i] or 0
		if n > best then
			best, tied = n, { id }
		elseif n == best then
			table.insert(tied, id)
		end
	end
	local winner = #tied > 0 and tied[math.random(1, #tied)] or nil
	state:SetAttribute("Winner", winner or "")
	publish()
	print("[MapVote] winner:", winner, "votes", best)
	return winner
end

-- put the map into workspace.Arena. Same MapId as the loaded arena = kept as is (no reload). true = new arena.
function MapVote.Load(id: string?): boolean
	local cur = workspace:FindFirstChild("Arena")
	if not id or (cur and cur:GetAttribute("MapId") == id) then
		return false
	end
	local src = source(id)
	if not src then
		warn("[MapVote] no map", id)
		return false
	end
	local arena = src:Clone()
	arena.Name = "Arena"
	arena:SetAttribute("MapId", id)
	arena:SetAttribute("CloneOf", nil)
	if cur then
		cur:Destroy()
	end
	arena.Parent = workspace
	MapLighting.Apply(src:FindFirstChild("LightingPreset"), id) -- coder 07.11: the map's own light/sky
	print("[MapVote] loaded", id)
	MapVote.OnLoaded:Fire(id)
	return true
end

function MapVote.Start(Net)
	-- cache the edit-time arena (pristine) so another map can replace it and it can come back later
	local cur = workspace:FindFirstChild("Arena")
	if cur then
		local id = cur:GetAttribute("MapId")
		if type(id) ~= "string" or id == "" then
			id = "Arena"
			cur:SetAttribute("MapId", id)
		end
		if not mapsFolder():FindFirstChild(id) then
			local was = cur.Archivable
			cur.Archivable = true
			local copy = cur:Clone()
			cur.Archivable = was
			copy.Name = id
			copy.Parent = mapsFolder()
		end
	end
	-- coder 07.11: snapshot the original Lighting, then the light of the arena already in workspace
	MapLighting.Snapshot()
	if cur then
		local id = cur:GetAttribute("MapId")
		local src = type(id) == "string" and source(id)
		MapLighting.Apply((src or cur):FindFirstChild("LightingPreset"), id)
	end
	Net.VoteMap.On(function(player, option)
		if not open or type(option) ~= "number" or not options[option] then
			return
		end
		votes[player] = option
		player:SetAttribute("VotedMap", option)
		publish()
	end)
	Players.PlayerRemoving:Connect(function(player)
		if votes[player] then
			votes[player] = nil
			publish()
		end
	end)
	publish()
end

return MapVote
