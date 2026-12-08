--!nonstrict
-- Lobby (server, flow 07.11): the sky island above the arena. Players who are not in a match walk there as
-- avatars and watch the fight below (Player attribute InLobby = true → the client shows the lobby HUD and lets the
-- avatar walk). PLAY = Zap JoinMatch → Player attribute Queued = true (LeaveQueue = false). At the next match start
-- RoundService takes the queued players in queue order (+ bots up to Match.Karts); the rest stay and watch.
-- Builder contract: workspace.LobbyIsland.Spawns = SpawnLocations / BaseParts where avatars appear (top face);
-- everything else in LobbyIsland is visual and free to replace.
local Players = game:GetService("Players")

local Lobby = {}
Lobby.InMatch = nil :: ((Player) -> boolean)? -- RoundService: the player drives a kart in the current match
Lobby.OnQueueChanged = Instance.new("BindableEvent") -- RoundService: shorten the lobby when everyone queued

local queue: { Player } = {} -- queue order (first come = first seat when more than Match.Karts queue)

local function spawnParts(): { BasePart }
	local island = workspace:FindFirstChild("LobbyIsland")
	local folder = island and island:FindFirstChild("Spawns")
	local list = {}
	for _, p in folder and folder:GetChildren() or {} do
		if p:IsA("BasePart") then
			table.insert(list, p)
		end
	end
	return list
end

-- a random lobby spawn, a little scattered so avatars do not stack
function Lobby.SpawnCF(): CFrame
	local list = spawnParts()
	if #list == 0 then
		warn("[Lobby] workspace.LobbyIsland.Spawns is empty")
		return CFrame.new(0, 300, 0)
	end
	local p = list[math.random(1, #list)]
	local off = Vector3.new(math.random(-30, 30) / 10, p.Size.Y * 0.5 + 3, math.random(-30, 30) / 10)
	return CFrame.new(p.Position + off) * p.CFrame.Rotation
end

function Lobby.PlaceCharacter(player: Player)
	local char = player.Character
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if root and char.Parent then
		char:PivotTo(Lobby.SpawnCF())
	end
end

local function setQueued(player: Player, on: boolean)
	local i = table.find(queue, player)
	if on and not i then
		table.insert(queue, player)
	elseif not on and i then
		table.remove(queue, i)
	end
	player:SetAttribute("Queued", on)
	Lobby.OnQueueChanged:Fire()
end

-- queued players in queue order (max n); they leave the queue (RoundService puts them into the match)
function Lobby.TakeQueued(n: number): { Player }
	local out = {}
	while #out < n and #queue > 0 do
		local p = table.remove(queue, 1)
		if p.Parent == Players then
			p:SetAttribute("Queued", false)
			table.insert(out, p)
		end
	end
	return out
end

function Lobby.QueuedCount(): number
	return #queue
end

-- InLobby = UI flag (lobby HUD + walking); false for match drivers and for everyone during the podium cut-scene
function Lobby.SetInLobby(player: Player, on: boolean)
	player:SetAttribute("InLobby", on)
end

-- after a match: a fresh walking avatar on the island (the seated kart rider is replaced, CharacterAdded places it)
function Lobby.Return(player: Player)
	Lobby.SetInLobby(player, true)
	task.spawn(function()
		if player.Parent == Players then
			player:LoadCharacter()
		end
	end)
end

function Lobby.Start(Net)
	local function onPlayer(player: Player)
		player:SetAttribute("Queued", false)
		Lobby.SetInLobby(player, true)
		local function onChar()
			task.wait() -- after the default spawn
			if not (Lobby.InMatch and Lobby.InMatch(player)) then
				Lobby.PlaceCharacter(player)
			end
		end
		player.CharacterAdded:Connect(onChar)
		if player.Character then
			task.spawn(onChar)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayer, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local i = table.find(queue, player)
		if i then
			table.remove(queue, i)
			Lobby.OnQueueChanged:Fire()
		end
	end)
	-- fell off the island (no rail yet / jumped over): back to a lobby spawn instead of walking among the karts
	task.spawn(function()
		while true do
			task.wait(1)
			local island = workspace:FindFirstChild("LobbyIsland")
			local floor = island and island:GetAttribute("FallY")
			if not floor then
				local spawns = spawnParts()
				floor = spawns[1] and spawns[1].Position.Y - 25
			end
			for _, p in Players:GetPlayers() do
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if floor and root and root.Position.Y < floor and not (Lobby.InMatch and Lobby.InMatch(p)) then
					root.AssemblyLinearVelocity = Vector3.zero
					char:PivotTo(Lobby.SpawnCF())
				end
			end
		end
	end)
	Net.JoinMatch.On(function(player)
		if Lobby.InMatch and Lobby.InMatch(player) then
			return -- already driving
		end
		setQueued(player, true)
		print("[Lobby] queued", player.Name, "#" .. #queue)
	end)
	Net.LeaveQueue.On(function(player)
		setQueued(player, false)
		print("[Lobby] left queue", player.Name)
	end)
end

return Lobby
