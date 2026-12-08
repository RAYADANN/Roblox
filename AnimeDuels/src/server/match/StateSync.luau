--!strict
-- Отправка MatchState игроку + атрибуты игрока MatchState/Team/ArenaId/MatchId (contracts §4).

local Zap = require(script.Parent.Parent.net.NetServer)

export type Payload = {
	state: string,
	mode: string?,
	team: string?,
	scoreA: number?,
	scoreB: number?,
	round: number?,
	aliveA: number?,
	aliveB: number?,
	endsAt: number?,
	arena: string?,
	result: string?,
	matchId: string?,
}

local StateSync = {}

-- Атрибут MatchState: "Lobby"/"Queued"/"Countdown"/"Round"/"Dead"/"RoundEnd"/"Results".
function StateSync.send(player: Player, p: Payload)
	if player.Parent == nil then
		return
	end
	player:SetAttribute("MatchState", p.state)
	player:SetAttribute("Team", p.team)
	-- Для клиента: свет арены (ArenaId) и обводка врагов своего матча (MatchId; у ботов тот же атрибут).
	player:SetAttribute("ArenaId", p.arena)
	player:SetAttribute("MatchId", p.matchId)
	Zap.MatchState.Fire(player, {
		state = p.state :: any,
		mode = p.mode,
		team = p.team,
		scoreA = math.clamp(p.scoreA or 0, 0, 255),
		scoreB = math.clamp(p.scoreB or 0, 0, 255),
		round = math.clamp(p.round or 0, 0, 255),
		aliveA = math.clamp(p.aliveA or 0, 0, 255),
		aliveB = math.clamp(p.aliveB or 0, 0, 255),
		endsAt = p.endsAt or 0,
		arena = p.arena,
		result = p.result,
	})
end

function StateSync.lobby(player: Player)
	StateSync.send(player, { state = "Lobby" })
end

return StateSync
