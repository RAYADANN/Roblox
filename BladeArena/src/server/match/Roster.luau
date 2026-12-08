--!strict
-- Состав матча (GDD §14.6): всегда MatchConfig.Participants мест. Сервер стартует с ботами;
-- зашёл игрок — вытесняет бота (сначала мёртвого, потом с меньшим счётом), вышел — бот возвращается.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local RosterLogic = require(ReplicatedStorage.shared.match.RosterLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ParticipantKeys = require(script.Parent.ParticipantKeys)
local PlayerSpawner = require(script.Parent.PlayerSpawner)
local Scoreboard = require(script.Parent.Scoreboard)
local BotManager = require(script.Parent.bots.BotManager)
local OutfitService = require(script.Parent.OutfitService)

export type Deps = {
	onJoined: (player: Player) -> (),
	onLeft: (player: Player, key: string) -> (),
	-- Лобби (ui-lobby 22.11): задан — вошедший игрок НЕ встаёт в состав, а уходит сюда (LobbyService.enter);
	-- в матч его ставит Roster.join (PLAY).
	onArrive: ((player: Player) -> ())?,
}

local Roster = {}

local roster = RosterLogic.new(MatchConfig.Participants)
local savedDeps: Deps? = nil
local members: { [Player]: boolean } = {}
local botsEnabled = true -- ranked (этап 8): false — матч без ботов (места ботов пустуют)

local function addBot(botId: number)
	if not botsEnabled then
		return
	end
	OutfitService.assign(ParticipantKeys.bot(botId), RosterLogic.findBot(roster, botId)) -- наряд = место (до модели)
	local name = BotManager.add(botId)
	Scoreboard.add(ParticipantKeys.bot(botId), name, 0, true)
end

local function removeBot(botId: number)
	BotManager.remove(botId)
	Scoreboard.remove(ParticipantKeys.bot(botId))
	OutfitService.release(ParticipantKeys.bot(botId))
end

-- Цена вытеснения бота: мёртвый — 0 (никто не заметит), живой — 1 + его убийства.
local function evictionCost(botId: number): number
	if not BotManager.isAlive(botId) then
		return 0
	end
	local entry = Scoreboard.entry(ParticipantKeys.bot(botId))
	return 1 + (if entry then entry.kills else 0)
end

local function onJoin(deps: Deps, player: Player)
	members[player] = true
	local slot, replaced = RosterLogic.addPlayer(roster, player.UserId, evictionCost)
	if replaced then
		removeBot(replaced)
	end
	if not slot then
		Logger.warn("Match", `{player.Name} joined over capacity ({MatchConfig.Participants}); playing without a slot`)
	end
	Scoreboard.add(ParticipantKeys.player(player), player.DisplayName, player.UserId, false)
	OutfitService.assign(ParticipantKeys.player(player), slot, player.UserId) -- место вытесненного бота → его наряд
	PlayerSpawner.spawn(player) -- §5.1: вход в идущий матч — сразу в бой
	deps.onJoined(player)
end

local function onLeave(deps: Deps, player: Player)
	members[player] = nil
	local key = ParticipantKeys.player(player)
	Scoreboard.remove(key)
	OutfitService.release(key)
	local _, newBot = RosterLogic.removePlayer(roster, player.UserId)
	if newBot then
		addBot(newBot)
	end
	deps.onLeft(player, key)
end

-- Player или текущая модель бота по ключу участника (для атрибутов боя).
function Roster.holderOf(key: string): Instance?
	local kind, id = string.sub(key, 1, 1), tonumber(string.sub(key, 2))
	if not id then
		return nil
	end
	if kind == "p" then
		return Players:GetPlayerByUserId(id)
	end
	return BotManager.model(id)
end

-- Счёт бота для новой модели после респауна (Kills, Deaths).
function Roster.statsFor(botId: number): (number, number)
	local entry = Scoreboard.entry(ParticipantKeys.bot(botId))
	if not entry then
		return 0, 0
	end
	return entry.kills, entry.deaths
end

function Roster.counts(): (number, number)
	return RosterLogic.count(roster, "player"), RosterLogic.count(roster, "bot")
end

-- Лобби: игрок встаёт в состав матча (вытесняет бота) и появляется на карте. Уже в составе — ничего.
function Roster.join(player: Player)
	local deps = savedDeps
	if deps and not members[player] and player.Parent == Players then
		onJoin(deps, player)
	end
end

-- Лобби: игрок уходит из состава (его место снова у бота), сам остаётся на сервере.
function Roster.leave(player: Player)
	local deps = savedDeps
	if deps and members[player] then
		onLeave(deps, player)
	end
end

-- Ranked (этап 8, MatchMode): выключить/включить ботов. Места в RosterLogic остаются за ботами (игрок вытесняет
-- «спящего» бота как обычно), меняется только присутствие ботов в мире и в счёте.
function Roster.setBotsEnabled(enabled: boolean)
	if enabled == botsEnabled then
		return
	end
	if enabled then
		botsEnabled = true
		for _, botId in RosterLogic.botIds(roster) do
			addBot(botId)
		end
	else
		for _, botId in RosterLogic.botIds(roster) do
			removeBot(botId)
		end
		botsEnabled = false
	end
end

function Roster.has(player: Player): boolean
	return members[player] == true
end

function Roster.start(deps: Deps)
	savedDeps = deps
	OutfitService.start()
	local function arrive(player: Player)
		if deps.onArrive then
			deps.onArrive(player)
		else
			onJoin(deps, player)
		end
	end
	for _, botId in RosterLogic.botIds(roster) do
		addBot(botId)
	end
	Players.PlayerAdded:Connect(arrive)
	Players.PlayerRemoving:Connect(function(player)
		if members[player] then
			onLeave(deps, player)
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(arrive, player)
	end
end

return Roster
