--!nonstrict
-- RoundService (server, GDD v2 §2 + flow 07.11): the server runs matches in a loop:
--   Lobby (LobbyTime s: map vote + PLAY queue; avatars walk on workspace.LobbyIsland and watch the arena below)
--   → map load (MapVote) → spawn 8 karts = queued players + bots → Intro fly-over → 3-2-1-GO → Play (5:00
--   free-for-all with respawns, score = knockouts) → Podium cut-scene (top-3 on workspace.PodiumStage, PodiumTime s)
--   → payout → drivers back to the lobby → again. Players who did not press PLAY stay in the lobby and watch.
-- Single source of truth for the phase: workspace MatchPhase / MatchEndsAt (+ legacy RoundPhase / RoundEndsAt)
-- and RoundState(phase, data) events. HP/death: Health; coins (KO reward only): Coins; leader growth: Growth.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local KartConfig = require(Shared.KartConfig)
local fx = require(Shared.CombatFx)
local KartService = require(script.Parent:WaitForChild("KartService"))
local Hazard = require(script.Hazard)
local Health = require(script.Health)
local Coins = require(script.Coins)
local Growth = require(script.Growth)
local Status = require(script.Status)
local Lobby = require(script.Lobby)
local MapVote = require(script.MapVote)
local PodiumStage = require(script.PodiumStage)
local MidJoin = require(script.MidJoin) -- coder 07.11: PLAY during a match = take a bot's seat now

local M = Config.Match
local RoundService = {}
RoundService.Phase = "Waiting"
RoundService.Participants = {} :: { [Model]: { Player: Player?, Slot: number, Name: string } }
RoundService.OnPhase = Instance.new("BindableEvent") -- (phase)
RoundService.OnKO = Instance.new("BindableEvent") -- (victim, killer, card)
RoundService.BeforeMatch = nil :: (() -> ())? -- ItemService clears projectiles/boxes here
RoundService.OnKartSpawned = nil :: ((kart: Model, player: Player?) -> ())? -- ItemService sets the deck
RoundService.Health, RoundService.Coins, RoundService.Growth, RoundService.Status = Health, Coins, Growth, Status
RoundService.Lobby, RoundService.MapVote, RoundService.PodiumStage = Lobby, MapVote, PodiumStage
RoundService.OnMapLoaded = MapVote.OnLoaded -- (mapId) a new arena instance is in workspace: ItemService / BotService reload

-- network: Zap (net.zap). RoundState / Feed S→C.
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))

local goTime = 0
local startBoostUsed: { [Model]: boolean } = {}
local botCounter = 0

KartConfig.AutoSpawnOnJoin = false -- matches spawn karts themselves (contract)

local function now()
	return workspace:GetServerTimeNow()
end

-- dev overrides (Studio autotest): workspace attributes CombatMatchTime / CombatPodiumTime
local function matchTime(): number
	return workspace:GetAttribute("CombatMatchTime") or M.MatchTime
end
local function podiumTime(): number
	return workspace:GetAttribute("CombatPodiumTime") or M.PodiumTime
end
local function lobbyTime(): number
	return workspace:GetAttribute("CombatLobbyTime") or M.LobbyTime
end

-- legacy data table → Zap struct RoundState (fields: net.zap)
local function sendRound(phase: string, data: any?)
	local d = type(data) == "table" and data or {}
	local top = nil
	if d.Top then
		top = {}
		for i, e in d.Top do
			if i > 3 then
				break
			end
			top[i] = { kart = tostring(e.Kart), name = tostring(e.Name), kills = math.clamp(e.Kills or 0, 0, 65535),
				coins = math.clamp(e.Coins or 0, 0, 4294967295), car = e.Car }
		end
	end
	Net.RoundState.FireAll({
		phase = phase,
		time = d.Time,
		from = d.From,
		count = type(data) == "number" and data or nil,
		goTime = d.GoTime,
		endsAt = d.EndsAt,
		top = top,
		kart = d.Kart,
		name = d.Name,
	})
end

local function setPhase(phase: string, data: any?)
	RoundService.Phase = phase
	workspace:SetAttribute("MatchPhase", phase)
	workspace:SetAttribute("RoundPhase", phase) -- legacy readers
	sendRound(phase, data)
	RoundService.OnPhase:Fire(phase)
	print("[Round] phase", phase)
end

function RoundService.IsLive(): boolean
	return RoundService.Phase == "Play"
end

RoundService.NameOf = Health.NameOf
RoundService.IsAlive = Health.IsAlive
-- Main entry for every damage source: (applied, knockedOut)
function RoundService.Damage(victim: Model, attacker: Model?, amount: number, card: string, opts: any?): (boolean, boolean)
	return Health.Damage(victim, attacker, amount, card, opts)
end

function RoundService.AliveKarts(): { Model }
	local list = {}
	for kart in RoundService.Participants do
		if Health.IsAlive(kart) then
			table.insert(list, kart)
		end
	end
	return list
end

-- Characters ------------------------------------------------------------------

local function unparkCharacter(player: Player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
end

local function kartOf(player: Player): Model?
	for kart, p in RoundService.Participants do
		if p.Player == player and kart.Parent then
			return kart
		end
	end
	return nil
end

-- Spawning ----------------------------------------------------------------------

local function spawnPoints(): { BasePart }
	local pts = arenaTagged("KartSpawn")
	table.sort(pts, function(a, b)
		return (a:GetAttribute("Index") or 99) < (b:GetAttribute("Index") or 99)
	end)
	return pts
end

local function groundCF(p: BasePart?): CFrame
	if not p then
		return CFrame.new(0, 10, 0)
	end
	return CFrame.new(p.Position - Vector3.new(0, p.Size.Y * 0.5, 0)) * p.CFrame.Rotation
end

local function addKart(kart: Model, player: Player?, slot: number)
	kart:SetAttribute("Slot", slot)
	kart:SetAttribute("Color", Config.SlotColors[(slot - 1) % #Config.SlotColors + 1])
	kart:SetAttribute("Kills", 0)
	Coins.Reset(kart)
	RoundService.Participants[kart] = { Player = player, Slot = slot, Name = Health.NameOf(kart) }
	Health.Setup(kart)
	Growth.Reset(kart)
	if RoundService.OnKartSpawned then
		RoundService.OnKartSpawned(kart, player)
	end
end

local function spawnPlayer(player: Player, cf: CFrame, slot: number): Model
	unparkCharacter(player)
	local kart = KartService.Spawn(player, tostring(player.UserId), cf, KartConfig.DefaultVisual)
	addKart(kart, player, slot)
	return kart
end

local function spawnBot(cf: CFrame, slot: number): Model
	botCounter += 1
	local car = KartConfig.CarOrder[math.random(1, #KartConfig.CarOrder)]
	local kart = KartService.Spawn(nil, "Bot_" .. botCounter, cf, car)
	kart:SetAttribute("DisplayName", Config.Bot.Names[(botCounter - 1) % #Config.Bot.Names + 1])
	addKart(kart, nil, slot)
	return kart
end

local function clearKarts()
	local folder = workspace:FindFirstChild("Karts")
	for _, k in folder and folder:GetChildren() or {} do
		KartService.Despawn(k)
	end
	table.clear(RoundService.Participants)
	table.clear(startBoostUsed)
	botCounter = 0
	MidJoin.Publish()
end

local function spawnAll(players: { Player })
	clearKarts()
	local pts = spawnPoints()
	local slot = 0
	for _, player in players do
		if slot >= M.Karts or player.Parent ~= Players then
			continue
		end
		local t0 = os.clock()
		while not player.Character and os.clock() - t0 < 5 do
			task.wait(0.1)
		end
		slot += 1
		local kart = spawnPlayer(player, groundCF(pts[(slot - 1) % math.max(#pts, 1) + 1]), slot)
		KartService.SetFrozen(kart, true)
	end
	while slot < M.Karts do
		slot += 1
		local kart = spawnBot(groundCF(pts[(slot - 1) % math.max(#pts, 1) + 1]), slot)
		KartService.SetFrozen(kart, true)
	end
	MidJoin.Publish()
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		local kart = kartOf(player)
		if kart then -- a driver's avatar respawned: back into the seat (lobby players: Lobby places them)
			unparkCharacter(player)
			KartService.SeatCharacter(kart)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local kart = kartOf(player)
	if not kart then
		return
	end
	local slot = RoundService.Participants[kart].Slot
	RoundService.Participants[kart] = nil
	KartService.Despawn(kart)
	if RoundService.Phase == "Play" then
		Health.Respawn(spawnBot(groundCF(nil), slot))
	end
end)

-- Knockout wiring ------------------------------------------------------------

Health.OnKO = function(victim: Model, killer: Model?, card: string)
	local wasBoss = (victim:GetAttribute("GrowthLevel") or 0) >= Config.Growth.BossLevel
	local c = victim:FindFirstChild("Chassis")
	local pos = c and c.Position or Vector3.zero
	Growth.Reset(victim)
	if wasBoss then
		fx("BossKilled", pos)
	end
	if killer and killer.Parent and RoundService.Participants[killer] then
		killer:SetAttribute("Kills", (killer:GetAttribute("Kills") or 0) + 1)
		killer:SetAttribute("LastKOReward", Coins.RewardKO(killer)) -- HUD: «YOU KNOCKED OUT X! +25»
		if Health.IsAlive(killer) then
			Growth.OnKill(killer)
			KartService.PerkTrigger(killer, "KO")
		end
	end
	RoundService.OnKO:Fire(victim, killer, card)
end

KartService.Event.Event:Connect(function(kart, kind)
	if kind == "Fell" and RoundService.Participants[kart] then
		Health.OnHazard(kart)
	end
end)

-- Start boost (gas right on GO). Players ask via UseItem("StartBoost"); validated against the server GO time.
function RoundService.TryStartBoost(kart: Model?)
	if not M.StartBoostEnabled or not kart or startBoostUsed[kart] or RoundService.Phase ~= "Play" then
		return
	end
	local dt = now() - goTime
	if dt >= -0.15 and dt <= M.StartBoostLate + 0.6 then
		startBoostUsed[kart] = true
		KartService.Boost(kart, M.StartBoostTime)
	end
end

-- Ranking: kills, then match coins, then slot
function RoundService.Ranking(): { Model }
	local list = {}
	for kart in RoundService.Participants do
		if kart.Parent then
			table.insert(list, kart)
		end
	end
	table.sort(list, function(a, b)
		local ka, kb = a:GetAttribute("Kills") or 0, b:GetAttribute("Kills") or 0
		if ka ~= kb then
			return ka > kb
		end
		local ca, cb = Coins.Get(a), Coins.Get(b)
		if ca ~= cb then
			return ca > cb
		end
		return (a:GetAttribute("Slot") or 9) < (b:GetAttribute("Slot") or 9)
	end)
	for i, k in list do
		k:SetAttribute("Rank", i)
	end
	return list
end

-- Main loop -------------------------------------------------------------------

local function podium()
	local ranking = RoundService.Ranking()
	local paid = Coins.Payout()
	local top, entries = {}, {}
	for i = 1, math.min(3, #ranking) do
		local k = ranking[i]
		local e = RoundService.Participants[k]
		table.insert(entries, { Kart = k, Player = e and e.Player, Name = Health.NameOf(k), Kills = k:GetAttribute("Kills") or 0 })
		table.insert(top, { Kart = k.Name, Name = Health.NameOf(k), Kills = k:GetAttribute("Kills") or 0, Coins = paid[k] or 0, Car = k:GetAttribute("Car") })
	end
	for kart in RoundService.Participants do
		if kart.Parent then
			KartService.SetFrozen(kart, true)
		end
	end
	-- cut-scene: top-3 on workspace.PodiumStage, everyone (drivers and lobby) watches the camera fly-around
	local winners = PodiumStage.Build(entries)
	for _, p in Players:GetPlayers() do
		Lobby.SetInLobby(p, false)
	end
	local t = podiumTime()
	setPhase("Podium", { Top = top, Time = t, Kart = top[1] and top[1].Kart, Name = top[1] and top[1].Name })
	task.delay(0.6, fx, "Podium", winners) -- fireworks over #1, confetti over #2/#3 (Chassis of the winner models)
	print("[Round] podium", top[1] and top[1].Kart or "-", top[2] and top[2].Kart or "-", top[3] and top[3].Kart or "-")
	task.wait(t)
end

-- after the podium: karts gone, drivers get a fresh avatar on the island, everyone sees the full lobby HUD
local function backToLobby()
	local drivers = {}
	for _, e in RoundService.Participants do
		if e.Player then
			table.insert(drivers, e.Player)
		end
	end
	clearKarts()
	PodiumStage.Clear()
	for _, p in Players:GetPlayers() do
		if table.find(drivers, p) then
			Lobby.Return(p)
		else
			Lobby.SetInLobby(p, true)
		end
	end
end

-- Lobby phase: vote + queue. Everyone queued → the timer drops to LobbyAllQueued.
local function lobbyPhase()
	local endsAt = now() + lobbyTime()
	local function publishEnd()
		workspace:SetAttribute("MatchEndsAt", endsAt)
		workspace:SetAttribute("RoundEndsAt", endsAt)
		MapVote.SetEndsAt(endsAt)
	end
	MapVote.Open(endsAt)
	publishEnd()
	setPhase("Lobby", { EndsAt = endsAt })
	local conn = Lobby.OnQueueChanged.Event:Connect(function()
		local n = #Players:GetPlayers()
		local fast = now() + M.LobbyAllQueued
		if n > 0 and Lobby.QueuedCount() >= n and endsAt > fast then
			endsAt = fast
			publishEnd()
			sendRound("Lobby", { EndsAt = endsAt })
		end
	end)
	while now() < endsAt do
		task.wait(0.1)
	end
	conn:Disconnect()
	local map = MapVote.Close()
	MapVote.Load(map)
end

local function play()
	local endsAt = now() + matchTime()
	workspace:SetAttribute("MatchEndsAt", endsAt)
	workspace:SetAttribute("RoundEndsAt", endsAt)
	local lastRank = 0
	while now() < endsAt do
		task.wait(0.1)
		if os.clock() - lastRank > 0.5 then
			lastRank = os.clock()
			RoundService.Ranking()
		end
	end
	Net.Feed.FireAll({ text = "Time's up!" })
end

function RoundService.Start()
	Health.Round, Health.KartService = RoundService, KartService
	Status.Round, Status.KartService = RoundService, KartService
	Coins.Round = RoundService
	Growth.Round, Growth.Health, Growth.KartService, Growth.Feed = RoundService, Health, KartService, Net.Feed
	Lobby.InMatch = function(player)
		return kartOf(player) ~= nil
	end
	Lobby.Start(Net)
	MidJoin.Start({ Round = RoundService, Health = Health, KartService = KartService, Lobby = Lobby, Feed = Net.Feed,
		fx = fx, BossLevel = Config.Growth.BossLevel,
		SpawnPlayer = function(player: Player, slot: number): Model
			local pts = spawnPoints()
			return spawnPlayer(player, groundCF(pts[(slot - 1) % math.max(#pts, 1) + 1]), slot)
		end,
		SpawnBot = function(slot: number): Model
			return spawnBot(groundCF(nil), slot)
		end,
	})
	MapVote.Start(Net)
	Hazard.Start(RoundService.AliveKarts, Health.OnHazard)
	Growth.Start()
	Status.Start()
	task.spawn(function()
		while true do
			while #Players:GetPlayers() < M.MinPlayers do
				task.wait(0.5)
			end
			lobbyPhase()
			workspace:SetAttribute("MatchEndsAt", 0)
			workspace:SetAttribute("RoundEndsAt", 0)
			Health.Reset()
			Growth.Clear()
			if RoundService.BeforeMatch then
				RoundService.BeforeMatch()
			end
			local drivers = Lobby.TakeQueued(M.Karts)
			for _, p in drivers do
				Lobby.SetInLobby(p, false)
			end
			spawnAll(drivers)
			print(("[Round] match: %d players + %d bots on %s"):format(#drivers, M.Karts - #drivers,
				tostring(workspace:FindFirstChild("Arena") and workspace.Arena:GetAttribute("MapId"))))
			setPhase("Intro", { Time = M.IntroTime })
			task.wait(M.IntroTime)
			setPhase("Countdown", { From = M.CountdownFrom })
			for n = M.CountdownFrom, 1, -1 do
				sendRound("Count", n)
				fx("StartCountdown", n)
				task.wait(1)
			end
			goTime = now()
			workspace:SetAttribute("GoTime", goTime)
			fx("StartCountdown", 0)
			for kart, p in RoundService.Participants do
				KartService.SetFrozen(kart, false)
				if M.StartBoostEnabled and not p.Player and math.random() < M.StartBoostBotChance then
					task.delay(0.05 + math.random() * 0.1, KartService.Boost, kart, M.StartBoostTime)
				end
			end
			setPhase("Play", { GoTime = goTime, EndsAt = now() + matchTime() })
			play()
			podium()
			backToLobby()
		end
	end)
end

return RoundService
