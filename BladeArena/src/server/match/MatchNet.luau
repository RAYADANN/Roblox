--!strict
-- Сеть матча (сервер). Только Zap (net.zap, раздел «-- match»). Логики нет.

local Zap = require(script.Parent.Parent.net.NetServer)

export type Phase = "Playing" | "Results" | "Voting"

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

export type StatePayload = {
	phase: Phase,
	endsAt: number,
	matchNumber: number,
	mapId: string,
	mapName: string,
	mode: string,
}

export type MapOption = { mapId: string, name: string }
export type VoterEntry = { key: string, name: string, userId: number, option: number } -- ui-vote: аватарки на карточках

export type Handlers = {
	onVote: (player: Player, option: number) -> (),
	onRespawn: (player: Player) -> (),
	onSync: (player: Player) -> (),
}

local MatchNet = {}

function MatchNet.start(handlers: Handlers)
	Zap.CastMapVote.SetCallback(function(player, data)
		handlers.onVote(player, data.option)
	end)
	Zap.RequestRespawn.SetCallback(function(player, _data)
		handlers.onRespawn(player)
	end)
	Zap.RequestMatchSync.SetCallback(function(player, _data)
		handlers.onSync(player)
	end)
end

-- player nil — всем.
function MatchNet.sendState(player: Player?, state: StatePayload)
	if player then
		Zap.MatchState.Fire(player, state)
	else
		Zap.MatchState.FireAll(state)
	end
end

function MatchNet.sendScore(player: Player, top: { ScoreEntry }, you: ScoreEntry?, total: number)
	Zap.ScoreUpdate.Fire(player, { top = top, you = you, total = total })
end

function MatchNet.sendEnded(player: Player, results: { ResultEntry }, winnerKey: string?, youKey: string)
	Zap.MatchEnded.Fire(player, { results = results, winnerKey = winnerKey, youKey = youKey })
end

function MatchNet.sendVoteStarted(player: Player?, options: { MapOption }, endsAt: number)
	local payload = { options = options, endsAt = endsAt }
	if player then
		Zap.MapVoteStarted.Fire(player, payload)
	else
		Zap.MapVoteStarted.FireAll(payload)
	end
end

function MatchNet.sendVoteUpdate(player: Player, counts: { number }, yourVote: number?, voters: { VoterEntry })
	Zap.MapVoteUpdate.Fire(player, { counts = counts, yourVote = yourVote, voters = voters })
end

function MatchNet.sendVoteEnded(winner: number, mapId: string, mapName: string)
	Zap.MapVoteEnded.FireAll({ winner = winner, mapId = mapId, mapName = mapName })
end

function MatchNet.sendRespawnTimer(player: Player, readyAt: number, autoAt: number?)
	Zap.RespawnTimer.Fire(player, { readyAt = readyAt, autoAt = autoAt })
end

return MatchNet
