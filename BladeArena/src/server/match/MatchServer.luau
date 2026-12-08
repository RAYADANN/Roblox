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
local voteWinner: number? = nil -- ui-vote: итог объявлен заранее (VoteRevealTime), enterPlaying берёт его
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

-- ui-vote: кто за что голосует (аватарки на карточках): имя и UserId — из счёта матча или игрока в лобби.
local function voterList(v: VoteLogic.State): { MatchNet.VoterEntry }
	local out: { MatchNet.VoterEntry } = {}
	for _, item in VoteLogic.voters(v) do
		if #out >= 32 then
			break
		end
		local entry = Scoreboard.entry(item.voter)
		local name, userId = "?", 0
		if entry then
			name, userId = entry.name, if entry.isBot then 0 else entry.userId
		elseif string.sub(item.voter, 1, 1) == "p" then
			local player = Players:GetPlayerByUserId(tonumber(string.sub(item.voter, 2)) or 0)
			name = if player then player.DisplayName else "?"
			userId = if player then player.UserId else 0
		end
		table.insert(out, { key = item.voter, name = string.sub(name, 1, 40), userId = userId, option = item.option })
	end
	return out
end

local function broadcastVotes()
	local v = vote
	if not v then
		return
	end
	local counts, voters = VoteLogic.counts(v), voterList(v)
	for _, player in Players:GetPlayers() do
		MatchNet.sendVoteUpdate(player, counts, v.votes[ParticipantKeys.player(player)], voters)
	end
end

local function sendVoteCounts(player: Player)
	local v = vote
	if v then
		MatchNet.sendVoteUpdate(player, VoteLogic.counts(v), v.votes[ParticipantKeys.player(player)], voterList(v))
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
	voteWinner = nil
	MatchNet.sendVoteStarted(nil, voteOptions(v), f.phaseEndsAt)
	broadcastVotes()
	-- ui-vote: боты голосуют случайно с задержкой (один голос на бота, иногда передумывают)
	local d = MatchConfig.BotVoteDelay
	for _, e in Scoreboard.ranking() do
		if not e.isBot then
			continue
		end
		local key = e.key
		local function botCast()
			if vote == v and not v.locked and VoteLogic.cast(v, key, rng:NextInteger(1, #v.options)) then
				broadcastVotes()
			end
		end
		task.delay(rng:NextNumber(d[1], d[2]), botCast)
		if rng:NextNumber() < MatchConfig.BotVoteSwitchChance then
			task.delay(rng:NextNumber(d[2], d[2] + 4), botCast)
		end
	end
end

-- ui-vote: за VoteRevealTime до конца — итог (честный подсчёт, ничья — случайно), голоса закрыты.
local function revealVote()
	local v = vote
	if not v or v.locked then
		return
	end
	VoteLogic.lock(v)
	local winner = VoteLogic.winner(v, random)
	voteWinner = winner
	if winner then
		local mapId = v.options[winner]
		MatchNet.sendVoteEnded(winner, mapId, MapService.displayName(mapId))
		Logger.info("Match", `vote: {mapId} ({table.concat(VoteLogic.counts(v), "/")})`)
	end
end

local function enterPlaying()
	local mapId = MapService.currentId()
	local v = vote
	if v and not v.locked then
		revealVote()
	end
	local winner = voteWinner
	if v and winner then
		mapId = v.options[winner]
	end
	vote = nil
	voteWinner = nil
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
		broadcastVotes()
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
		local v = vote :: VoteLogic.State
		MatchNet.sendVoteStarted(player, voteOptions(v), f.phaseEndsAt)
		sendVoteCounts(player)
		local w = voteWinner
		if v.locked and w then
			MatchNet.sendVoteEnded(w, v.options[w], MapService.displayName(v.options[w]))
		end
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
	-- perf-match (Studio): workspace.BA_DevMap = "Depot" | "TestSite" | "Harbor" — карта первого матча; смена во время
	-- матча — перезагрузка карты и респаун всех (замеры по картам без голосования). В игре не подключается.
	local function devMap(): string?
		local id = workspace:GetAttribute("BA_DevMap")
		if RunService:IsStudio() and typeof(id) == "string" and table.find(MapService.available(), id) then
			return id
		end
		return nil
	end
	MapService.load(devMap() or MapService.startMap())
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("BA_DevMap"):Connect(function()
			local id = devMap()
			if id and flow and (flow :: MatchFlowLogic.State).phase == "Playing" then
				MapService.load(id)
				BotManager.respawnAll()
				PlayerSpawner.respawnAll()
			end
		end)
	end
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
				broadcastVotes()
			end
			syncLimiter:clear(player)
			voteLimiter:clear(player)
		end,
	})
	RunService.Heartbeat:Connect(function()
		local phase = MatchFlowLogic.step(f, now(), PARAMS)
		if phase then
			enter(phase, f)
		elseif f.phase == "Voting" and vote and not (vote :: VoteLogic.State).locked
			and MatchFlowLogic.remaining(f, now()) <= MatchConfig.VoteRevealTime
		then
			revealVote()
		end
	end)
	Logger.info("Match", `started: {MatchConfig.Participants} participants, {MatchConfig.MatchDuration}s, map {MapService.currentId()}`)
end

return MatchServer
