--!nonstrict
-- RoundService (server, GDD v2 §2): one match = spawn 8 karts (bots fill up) → fly-over → 3-2-1-GO → 5:00
-- free-for-all with respawns (score = knockouts) → podium top-3 for 6 s → payout → again.
-- Single source of truth for the phase: workspace MatchPhase / MatchEndsAt (+ legacy RoundPhase / RoundEndsAt)
-- and RoundState(phase, data) events. HP/death: Health; coins (KO reward only): Coins; leader growth: Growth.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local KartConfig = require(Shared.KartConfig)
local Fx = require(Shared.Fx)
local fx = require(Shared.CombatFx)
local KartService = require(script.Parent:WaitForChild("KartService"))
local Hazard = require(script.Hazard)
local Health = require(script.Health)
local Coins = require(script.Coins)
local Growth = require(script.Growth)
local Status = require(script.Status)

local M = Config.Match
local RoundService = {}
RoundService.Phase = "Waiting"
RoundService.Participants = {} :: { [Model]: { Player: Player?, Slot: number, Name: string } }
RoundService.OnPhase = Instance.new("BindableEvent") -- (phase)
RoundService.OnKO = Instance.new("BindableEvent") -- (victim, killer, card)
RoundService.BeforeMatch = nil :: (() -> ())? -- ItemService clears projectiles/boxes here
RoundService.OnKartSpawned = nil :: ((kart: Model, player: Player?) -> ())? -- ItemService sets the deck
RoundService.Health, RoundService.Coins, RoundService.Growth, RoundService.Status = Health, Coins, Growth, Status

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
	local pts = CollectionService:GetTagged("KartSpawn")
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

local function freeSlot(): number
	local used = {}
	for _, e in RoundService.Participants do
		used[e.Slot] = true
	end
	for i = 1, M.Karts do
		if not used[i] then
			return i
		end
	end
	return M.Karts + 1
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
end

local function spawnAll()
	clearKarts()
	local pts = spawnPoints()
	local slot = 0
	for _, player in Players:GetPlayers() do
		if slot >= M.Karts then
			break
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
end

-- a player joining mid-match takes a bot's place (8 karts total)
local function joinMidMatch(player: Player)
	if RoundService.Phase ~= "Play" or kartOf(player) then
		return
	end
	local victim, slot = nil, nil
	for kart, e in RoundService.Participants do
		if not e.Player and (not victim or (kart:GetAttribute("Kills") or 0) < (victim:GetAttribute("Kills") or 0)) then
			victim, slot = kart, e.Slot
		end
	end
	if victim then
		RoundService.Participants[victim] = nil
		KartService.Despawn(victim)
	end
	local kart = spawnPlayer(player, groundCF(nil), slot or freeSlot())
	Health.Respawn(kart)
	print("[Round] mid-match join", player.Name)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		local kart = kartOf(player)
		if kart then
			unparkCharacter(player)
			KartService.SeatCharacter(kart)
		elseif RoundService.Phase == "Play" then
			joinMidMatch(player)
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
	local top, karts = {}, {}
	for i = 1, math.min(3, #ranking) do
		local k = ranking[i]
		table.insert(karts, k)
		table.insert(top, { Kart = k.Name, Name = Health.NameOf(k), Kills = k:GetAttribute("Kills") or 0, Coins = paid[k] or 0, Car = k:GetAttribute("Car") })
	end
	for kart in RoundService.Participants do
		if kart.Parent then
			KartService.SetFrozen(kart, true)
		end
	end
	fx("Podium", karts)
	if type(Fx.Podium) ~= "function" and karts[1] and Health.IsAlive(karts[1]) then
		fx("Victory", karts[1]) -- v1 fireworks until vfx ships Podium
	end
	local t = podiumTime()
	setPhase("Podium", { Top = top, Time = t, Kart = top[1] and top[1].Kart, Name = top[1] and top[1].Name })
	print("[Round] podium", top[1] and top[1].Kart or "-", top[2] and top[2].Kart or "-", top[3] and top[3].Kart or "-")
	task.wait(t)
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
	Hazard.Start(RoundService.AliveKarts, Health.OnHazard)
	Growth.Start()
	Status.Start()
	task.spawn(function()
		while true do
			while #Players:GetPlayers() < M.MinPlayers do
				task.wait(0.5)
			end
			workspace:SetAttribute("MatchEndsAt", 0)
			workspace:SetAttribute("RoundEndsAt", 0)
			Health.Reset()
			Growth.Clear()
			if RoundService.BeforeMatch then
				RoundService.BeforeMatch()
			end
			spawnAll()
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
		end
	end)
end

return RoundService
