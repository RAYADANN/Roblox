--!strict
-- Статистика лидербордов в профиле: PlayerData.stats = { robux, playtime, kills, wins } (целые; playtime — секунды).
-- Пишут: PurchaseServer (robux — в той же мутации, что PurchaseId: идемпотентно) и LeaderboardServer (остальное).

local LeaderStats = {}

LeaderStats.Fields = { "robux", "playtime", "kills", "wins" }

function LeaderStats.ensure(data: any): { [string]: number }
	local s = data.stats
	if type(s) ~= "table" then
		s = {}
		data.stats = s
	end
	for _, f in LeaderStats.Fields do
		if type(s[f]) ~= "number" then
			s[f] = 0
		end
	end
	return s
end

function LeaderStats.add(data: any, field: string, n: number)
	if n <= 0 or n ~= n then
		return
	end
	local s = LeaderStats.ensure(data)
	s[field] = math.floor((s[field] or 0) + n + 0.5)
end

return LeaderStats
