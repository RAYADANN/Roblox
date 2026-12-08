--!strict
-- Чистая логика наград и уровней (без game API — тестируется Lune). Конфиг передаётся аргументом (EconomyConfig).

export type MatchStats = {
	kills: number,
	roundsWon: number,
	wonMatch: boolean,
	mvp: boolean,
	vsBot: boolean,
	vip: boolean,
	repeatStreak: number, -- сколько матчей подряд с теми же соперниками (включая этот)
}
export type Reward = { gems: number, xp: number }

local ProgressionLogic = {}

function ProgressionLogic.matchReward(s: MatchStats, cfg: any): Reward
	local g = cfg.Gems
	local x = cfg.Xp
	local gems = g.RoundWin * s.roundsWon + g.Kill * s.kills
	local xp = x.Played + x.RoundWin * s.roundsWon + x.Kill * s.kills
	if s.wonMatch then
		gems += g.MatchWin
		xp += x.MatchWin
	end
	if s.mvp then
		gems += g.MVP
		xp += x.MVP
	end
	local mult = 1
	if s.vsBot then
		mult *= cfg.BotMultiplier
	end
	if s.repeatStreak >= cfg.RepeatOpponentStreak then
		mult *= cfg.RepeatOpponentMultiplier
	end
	gems *= mult
	xp *= mult
	if s.vip then
		gems *= cfg.VipGemMultiplier
	end
	gems = math.min(math.floor(gems + 0.5), cfg.MaxGemsPerMatch)
	return { gems = math.max(gems, 0), xp = math.max(math.floor(xp + 0.5), 0) }
end

function ProgressionLogic.xpToNext(level: number, cfg: any): number
	return cfg.Level.Base + cfg.Level.PerLevel * (math.max(level, 1) - 1)
end

-- Добавляет XP, возвращает новый (level, xp, levelsGained).
function ProgressionLogic.addXp(level: number, xp: number, add: number, cfg: any): (number, number, number)
	local lvl, cur, gained = level, xp + math.max(add, 0), 0
	while lvl < cfg.Level.Max do
		local need = ProgressionLogic.xpToNext(lvl, cfg)
		if cur < need then
			break
		end
		cur -= need
		lvl += 1
		gained += 1
	end
	if lvl >= cfg.Level.Max then
		cur = 0
	end
	return lvl, cur, gained
end

-- MVP: больше всего убийств; при равенстве — первый в списке. 0 убийств — MVP нет.
function ProgressionLogic.pickMvp(kills: { [string]: number }, order: { string }): string?
	local best, bestKills = nil, 0
	for _, id in order do
		local k = kills[id] or 0
		if k > bestKills then
			best, bestKills = id, k
		end
	end
	return best
end

return ProgressionLogic
