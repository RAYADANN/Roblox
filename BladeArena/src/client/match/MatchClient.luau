--!strict
-- Клиент матча: данные и сигналы для UI (таймер, топ-5, итоги, голосование, RESPAWN). Логики и UI нет —
-- только приём Zap (раздел «-- match») и кэш последнего состояния. Контракт — docs/contracts.md → «Матч/боты».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Zap = require(script.Parent.Parent.net.NetClient)

export type Phase = "Playing" | "Results" | "Voting"

export type MatchState = {
	phase: Phase,
	endsAt: number,
	matchNumber: number,
	mapId: string,
	mapName: string,
	mode: string,
}

export type ScoreEntry = {
	key: string,
	name: string,
	userId: number,
	isBot: boolean,
	kills: number,
	deaths: number,
	streak: number,
	place: number,
}

export type ResultEntry = {
	key: string,
	name: string,
	userId: number,
	isBot: boolean,
	place: number,
	kills: number,
	deaths: number,
	bestStreak: number,
	headshots: number, -- coder-hs2
}

export type MapOption = { mapId: string, name: string }

local MatchClient = {}

MatchClient.StateChanged = Signal.new() -- (state: MatchState)
MatchClient.ScoreChanged = Signal.new() -- (top: { ScoreEntry }, you: ScoreEntry?, total: number)
MatchClient.MatchEnded = Signal.new() -- (results: { ResultEntry }, winnerKey: string?, youKey: string)
MatchClient.VoteStarted = Signal.new() -- (options: { MapOption }, endsAt: number)
MatchClient.VoteUpdated = Signal.new() -- (counts: { number }, yourVote: number?, voters: { { key, name, userId, option } }) — ui-vote
MatchClient.VoteEnded = Signal.new() -- (winner: number, mapId: string, mapName: string)
MatchClient.RespawnTimer = Signal.new() -- (readyAt: number, autoAt: number?) — экран смерти: кнопка RESPAWN

local state: MatchState? = nil
local top: { ScoreEntry } = {}
local you: ScoreEntry? = nil
local respawnReadyAt: number? = nil

function MatchClient.getState(): MatchState?
	return state
end

-- Секунды до конца фазы (таймер HUD — считать каждый кадр отсюда, сервер шлёт только endsAt).
function MatchClient.getTimeLeft(): number
	local s = state
	return if s then math.max(0, s.endsAt - workspace:GetServerTimeNow()) else 0
end

function MatchClient.getScore(): ({ ScoreEntry }, ScoreEntry?)
	return top, you
end

-- Секунды до активной кнопки RESPAWN (0 — можно жать), nil — не мёртв.
function MatchClient.getRespawnWait(): number?
	local readyAt = respawnReadyAt
	if not readyAt then
		return nil
	end
	return math.max(0, readyAt - workspace:GetServerTimeNow())
end

function MatchClient.requestRespawn()
	Zap.RequestRespawn.Fire({ clientTime = workspace:GetServerTimeNow() })
end

-- option: 1..#options из VoteStarted.
function MatchClient.castVote(option: number)
	Zap.CastMapVote.Fire({ option = option })
end

function MatchClient.start()
	Zap.MatchState.On(function(data)
		state = data
		MatchClient.StateChanged:Fire(data)
	end)
	Zap.ScoreUpdate.On(function(data)
		top = data.top
		you = data.you
		MatchClient.ScoreChanged:Fire(data.top, data.you, data.total)
	end)
	Zap.MatchEnded.On(function(data)
		respawnReadyAt = nil
		MatchClient.MatchEnded:Fire(data.results, data.winnerKey, data.youKey)
	end)
	Zap.MapVoteStarted.On(function(data)
		MatchClient.VoteStarted:Fire(data.options, data.endsAt)
	end)
	Zap.MapVoteUpdate.On(function(data)
		MatchClient.VoteUpdated:Fire(data.counts, data.yourVote, data.voters)
	end)
	Zap.MapVoteEnded.On(function(data)
		MatchClient.VoteEnded:Fire(data.winner, data.mapId, data.mapName)
	end)
	Zap.RespawnTimer.On(function(data)
		respawnReadyAt = data.readyAt
		MatchClient.RespawnTimer:Fire(data.readyAt, data.autoAt)
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		respawnReadyAt = nil
	end)
	Zap.RequestMatchSync.Fire({ clientTime = workspace:GetServerTimeNow() })
end

return MatchClient
