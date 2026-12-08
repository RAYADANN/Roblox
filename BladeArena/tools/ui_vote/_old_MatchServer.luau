--!strict
-- Матч FFA (GDD §5, §14.6; RA — docs/references/ra/README.md §5–6): таймер → итоги → голосование за карту
-- → новый матч. Единственный источник правды о фазе — flow (MatchFlowLogic). Связывает состав, спавн,
-- ботов, счёт и сеть; сама логика — в shared/match/*Logic (тесты) и соседних модулях.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local MatchFlowLogic = require(ReplicatedStorage.shared.match.MatchFlowLogic)
local ScoreLogic = require(ReplicatedStorage.shared.match.ScoreLogic)
local VoteLogic = require(ReplicatedStorage.shared.match.VoteLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local CombatServer = require(script.Parent.Parent.combat.CombatServer)
local MapService = require(script.Parent.MapService)
local MatchNet = require(script.Parent.MatchNet)
local ParticipantKeys = require(script.Parent.ParticipantKeys)
local PlayerSpawner = require(script.Parent.PlayerSpawner)
local Roster = require(script.Parent.Roster)
local LobbyService = require(script.Parent.LobbyService)
local Scoreboard = require(script.Parent.Scoreboard)
local SpawnService = require(script.Parent.SpawnService)
local BotManager = require(script.Parent.bots.BotManager)
local MatchMode = require(script.Parent.MatchMode) -- ranked (этап 8): режим матча Casual | Ranked

local MatchServer = {}

-- Конец матча (фаза Results): (results: { MatchNet.ResultEntry }) — задания/уровни (quests, этап 6) считают места.
MatchServer.Ended = require(ReplicatedStorage.Packages.Signal).new()

local PARAMS: MatchFlowLogic.Params = {
	matchDuration = MatchConfig.MatchDuration,
	resultsDuration = MatchConfig.ResultsDuration,
	voteDuration = MatchConfig.VoteDuration,
}

local rng = Random.new()
local flow: MatchFlowLogic.State? = nil
local vote: VoteLogic.State? = nil
local lastResults: { MatchNet.ResultEntry } = {}
local lastWinnerKey: string? = nil
local syncLimiter = RateLimiter.new(2, 1)
local voteLimiter = RateLimiter.new(6, 1)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function random(): number
	return rng:NextNumber()
end

local function statePayload(f: MatchFlowLogic.State): MatchNet.StatePayload
	local mapId = MapService.currentId()
	return {
		phase = f.phase,
		endsAt = f.phaseEndsAt,
		matchNumber = math.min(f.matchNumber, 65535),
		mapId = mapId,
		mapName = MapService.displayName(mapId),
		mode = MatchMode.label(), -- ranked (этап 8): «Ranked · Free for all»
	}
end

local function broadcastState()
	if flow then
		MatchNet.sendState(nil, statePayload(flow))
	end
end

local function buildResults(): { MatchNet.ResultEntry }
	local out: { MatchNet.ResultEntry } = {}
	for place, e in Scoreboard.ranking() do
		table.insert(out, {
			key = e.key,
			name = e.name,
			userId = e.userId,
			isBot = e.isBot,
			place = math.min(place, 255),
			kills = math.min(e.kills, 65535),
			deaths = math.min(e.deaths, 65535),
			bestStreak = math.min(e.bestStreak, 65535),
			headshots = math.min(e.headshots or 0, 65535),
		})
	end
	return out
end

local function sendVoteCounts(player: Player)
	local v = vote
	if v then
		MatchNet.sendVoteUpdate(player, VoteLogic.counts(v), v.votes[ParticipantKeys.player(player)])
	end
end

local function voteOptions(v: VoteLogic.State): { MatchNet.MapOption }
	local out: { MatchNet.MapOption } = {}
	for _, id in v.options do
		table.insert(out, { mapId = id, name = MapService.displayName(id) })
	end
	return out
end

local function enterResults()
	BotManager.setActive(false)
	lastResults = buildResults()
	local leader = ScoreLogic.leader(Scoreboard.ranking())
	lastWinnerKey = if leader then leader.key else nil
	MatchServer.Ended:Fire(lastResults)
	for _, player in Players:GetPlayers() do
		MatchNet.sendEnded(player, lastResults, lastWinnerKey, ParticipantKeys.player(player))
	end
	Logger.info("Match", `match over, winner: {lastWinnerKey or "-"}`)
end

local function enterVoting(f: MatchFlowLogic.State)
	MatchMode.afterMatch() -- ranked (gameplay_v2): ranked-игроки остаются в матче, как в обычном режиме
	local options = VoteLogic.chooseOptions(MapService.available(), MapService.currentId(), MatchConfig.VoteOptions, random)
	local v = VoteLogic.new(options)
	vote = v
	MatchNet.sendVoteStarted(nil, voteOptions(v), f.phaseEndsAt)
	for _, player in Players:GetPlayers() do
		sendVoteCounts(player)
	end
end

local function enterPlaying()
	local mapId = MapService.currentId()
	local v = vote
	local winner = if v then VoteLogic.winner(v, random) else nil
	if v and winner then
		mapId = v.options[winner]
		MatchNet.sendVoteEnded(winner, mapId, MapService.displayName(mapId))
	end
	vote = nil
	MapService.load(mapId)
	MatchMode.beginMatch() -- ranked (gameplay_v2): матч засчитывается ranked-игрокам; боты как обычно
	Scoreboard.reset()
	BotManager.setActive(true) -- gameplay_v2: ranked = обычный FFA, боты всегда добивают состав
	BotManager.respawnAll()
	PlayerSpawner.respawnAll()
	Scoreboard.flush()
end

local function enter(phase: MatchFlowLogic.Phase, f: MatchFlowLogic.State)
	if phase == "Results" then
		enterResults()
	elseif phase == "Voting" then
		enterVoting(f)
	else
		enterPlaying()
	end
	broadcastState()
end

local function onKill(_killerKey: string?, _victimKey: string, killerKills: number)
	local f = flow
	if f and MatchConfig.KillLimit > 0 and killerKills >= MatchConfig.KillLimit then
		if MatchFlowLogic.endMatch(f, now(), PARAMS) then
			enter("Results", f)
		end
	end
end

local function onVote(player: Player, option: number)
	local v = vote
	if not v or not voteLimiter:allow(player) then
		return
	end
	if VoteLogic.cast(v, ParticipantKeys.player(player), option) then
		for _, p in Players:GetPlayers() do
			sendVoteCounts(p)
		end
	end
end

-- Всё текущее одному игроку (вход в игру, перезагрузка UI).
local function sync(player: Player)
	local f = flow
	if not f or not syncLimiter:allow(player) then
		return
	end
	MatchNet.sendState(player, statePayload(f))
	Scoreboard.sendTo(player)
	if f.phase == "Results" then
		MatchNet.sendEnded(player, lastResults, lastWinnerKey, ParticipantKeys.player(player))
	elseif f.phase == "Voting" and vote then
		MatchNet.sendVoteStarted(player, voteOptions(vote :: VoteLogic.State), f.phaseEndsAt)
		sendVoteCounts(player)
	end
end

-- §3.4 + §15.2: защищённых спавном не убивать; вне фазы Playing убийств нет.
local function canDamage(victim: Model, _attacker: Model): boolean
	if not flow or (flow :: MatchFlowLogic.State).phase ~= "Playing" then
		return false
	end
	if victim:GetAttribute(MatchConfig.InLobbyAttribute) == true then
		return false -- лобби (ui-lobby 22.11)
	end
	if victim:GetAttribute(CombatConfig.InvulnerableAttribute) == true then
		return false
	end
	return victim:FindFirstChildOfClass("ForceField") == nil
end

function MatchServer.phase(): MatchFlowLogic.Phase?
	return if flow then flow.phase else nil
end

function MatchServer.timeLeft(): number
	return if flow then MatchFlowLogic.remaining(flow, now()) else 0
end

local started = false

-- Вызывать после CombatServer.start() (бой создаёт workspace.Participants и сигналы).
function MatchServer.start()
	if started then
		return
	end
	started = true
	MapService.load(MapService.startMap())
	Scoreboard.start({ onKill = onKill, holderOf = Roster.holderOf })
	PlayerSpawner.start({
		pickSpawn = SpawnService.pick,
		place = SpawnService.place,
		protect = SpawnService.protect,
		noteDeath = Scoreboard.noteDeath,
	})
	BotManager.start({
		pickSpawn = SpawnService.pick,
		protect = SpawnService.protect,
		noteDeath = Scoreboard.noteDeath,
		statsFor = Roster.statsFor,
	})
	CombatServer.setDamageFilter(canDamage)
	MatchNet.start({ onVote = onVote, onRespawn = PlayerSpawner.request, onSync = sync })

	local f = MatchFlowLogic.new(now(), PARAMS)
	flow = f
	BotManager.setActive(true)
	if MatchConfig.LobbyEnabled then
		LobbyService.start({
			join = function(player)
				CombatServer.resetStats(player) -- новый заход в матч: счёт с нуля
				Roster.join(player)
			end,
			leave = Roster.leave,
		})
	end
	Roster.start({
		onArrive = if MatchConfig.LobbyEnabled
			then function(player: Player)
				LobbyService.enter(player)
				sync(player) -- фаза/таймер/голосование для экрана лобби
			end
			else nil,
		onJoined = sync,
		onLeft = function(player, key)
			MatchMode.onLeft(player) -- ranked (этап 8): ранний уход = последнее место
			if vote then
				VoteLogic.removeVoter(vote, key)
			end
			syncLimiter:clear(player)
			voteLimiter:clear(player)
		end,
	})
	RunService.Heartbeat:Connect(function()
		local phase = MatchFlowLogic.step(f, now(), PARAMS)
		if phase then
			enter(phase, f)
		end
	end)
	Logger.info("Match", `started: {MatchConfig.Participants} participants, {MatchConfig.MatchDuration}s, map {MapService.currentId()}`)
end

return MatchServer
