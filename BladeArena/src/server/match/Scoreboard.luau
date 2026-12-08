--!strict
-- Счёт матча на сервере: зеркало ScoreLogic по ключам участников (модель бота меняется на респауне,
-- ключ — нет). Источник событий — CombatServer.Kill (атрибуты Kills/Deaths/Streak ставит бой).
-- Смерть без убийцы (падение в пустоту) засчитывает сам. Рассылает топ-5 пачкой не чаще ScoreSyncInterval.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local ScoreLogic = require(ReplicatedStorage.shared.match.ScoreLogic)
local CombatServer = require(script.Parent.Parent.combat.CombatServer)
local MatchNet = require(script.Parent.MatchNet)
local ParticipantKeys = require(script.Parent.ParticipantKeys)

export type Deps = {
	onKill: (killerKey: string?, victimKey: string, killerKills: number) -> (),
	holderOf: (key: string) -> Instance?, -- Player или текущая модель бота (для атрибутов)
}

local Scoreboard = {}

local board = ScoreLogic.new()
local dirty = false
local lastFlush = 0
local recentlyKilled: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local deps: Deps? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function toNet(e: ScoreLogic.Entry, place: number): MatchNet.ScoreEntry
	return {
		key = e.key,
		name = e.name,
		userId = e.userId,
		isBot = e.isBot,
		kills = math.min(e.kills, 65535),
		deaths = math.min(e.deaths, 65535),
		streak = math.min(e.streak, 65535),
		place = math.min(place, 255),
	}
end

local function sendTo(player: Player, ranking: { ScoreLogic.Entry })
	local top: { MatchNet.ScoreEntry } = {}
	for i = 1, math.min(MatchConfig.TopCount, #ranking) do
		table.insert(top, toNet(ranking[i], i))
	end
	local key = ParticipantKeys.player(player)
	local place = ScoreLogic.placeOf(ranking, key)
	local you = if place then toNet(ranking[place], place) else nil
	MatchNet.sendScore(player, top, you, math.min(#ranking, 255))
	player:SetAttribute("Place", place or 0)
end

function Scoreboard.flush()
	dirty = false
	lastFlush = now()
	local ranking = ScoreLogic.ranking(board)
	for _, player in Players:GetPlayers() do
		sendTo(player, ranking)
	end
end

function Scoreboard.sendTo(player: Player)
	sendTo(player, ScoreLogic.ranking(board))
end

local function markDirty()
	dirty = true
end

function Scoreboard.add(key: string, name: string, userId: number, isBot: boolean)
	ScoreLogic.add(board, key, name, userId, isBot)
	markDirty()
end

function Scoreboard.remove(key: string)
	ScoreLogic.remove(board, key)
	markDirty()
end

function Scoreboard.entry(key: string): ScoreLogic.Entry?
	return board.entries[key]
end

function Scoreboard.ranking(): { ScoreLogic.Entry }
	return ScoreLogic.ranking(board)
end

-- Новый матч: счёт в ноль и атрибуты боя через CombatServer.resetStats.
function Scoreboard.reset()
	ScoreLogic.reset(board)
	if deps then
		for key in board.entries do
			local holder = deps.holderOf(key)
			if holder then
				CombatServer.resetStats(holder)
			end
		end
	end
	markDirty()
end

local function onCombatKill(killer: Model, victim: Model, _coins: number?, headshot: boolean?)
	recentlyKilled[victim] = true
	local victimKey = ParticipantKeys.fromModel(victim)
	if not victimKey then
		return
	end
	local killerKey = ParticipantKeys.fromModel(killer)
	ScoreLogic.recordKill(board, killerKey, victimKey, now())
	if headshot == true and killerKey ~= victimKey then
		ScoreLogic.recordHeadshot(board, killerKey)
	end
	markDirty()
	local killerEntry = if killerKey then board.entries[killerKey] else nil
	if deps then
		deps.onKill(killerKey, victimKey, if killerEntry then killerEntry.kills else 0)
	end
end

--[[ Смерть модели (Humanoid.Died). Если её убил нож — уже засчитано через CombatServer.Kill.
	Иначе (пустота, сброс) — смерть без убийцы: Deaths +1, стрик 0, атрибуты тоже. ]]
function Scoreboard.noteDeath(model: Model)
	task.defer(function()
		if recentlyKilled[model] then
			return
		end
		local key = ParticipantKeys.fromModel(model)
		local entry = if key then board.entries[key] else nil
		if not key or not entry then
			return
		end
		ScoreLogic.recordKill(board, nil, key, now())
		local holder = if deps then deps.holderOf(key) else nil
		if holder then
			holder:SetAttribute("Deaths", entry.deaths)
			holder:SetAttribute("Streak", 0)
		end
		markDirty()
	end)
end

function Scoreboard.start(d: Deps)
	deps = d
	CombatServer.Kill:Connect(onCombatKill)
	RunService.Heartbeat:Connect(function()
		if dirty and now() - lastFlush >= MatchConfig.ScoreSyncInterval then
			Scoreboard.flush()
		end
	end)
end

return Scoreboard
