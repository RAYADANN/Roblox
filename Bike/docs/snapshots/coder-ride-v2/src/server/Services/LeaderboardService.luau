--!strict
-- LeaderboardService (coder-systems): рейтинг СЕРВЕРА по участку (GDD §6) — из сохранённых рекордов игроков,
-- которые сейчас на сервере. v3 systems: порядок — лучший Style Score заезда, затем Cash, комбо, дистанция. Старые записи без Cash (до v4) — в конце по дистанции. Топ = Top.
-- Отдача клиентам: Zap LeaderboardSync (zone, entries) — при входе игрока по всем участкам, потом всем при каждом
-- изменении участка. Табло в лобби (тег LeaderBoard) рисует ui/builder на клиенте через RunClient.Leaderboard(zone)
-- / RunClient.LeaderboardChanged.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local LeaderboardService = {}
LeaderboardService.Top = 10

type Entry = {
	userId: number,
	name: string,
	distance: number,
	time: number,
	finished: boolean,
	bestCash: number,
	bestCombo: number,
	bestStyle: number,
}

function LeaderboardService.Build(zone: number): { Entry }
	local list: { Entry } = {}
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		local r = d and d.Records[tostring(zone)]
		if r and ((tonumber(r.BestDistance) or 0) > 0 or (tonumber(r.BestCash) or 0) > 0 or (tonumber(r.BestStyle) or 0) > 0) then
			table.insert(list, {
				userId = p.UserId,
				name = string.sub(p.DisplayName, 1, 32),
				distance = tonumber(r.BestDistance) or 0,
				time = if r.Finished then tonumber(r.BestTime) or 0 else 0,
				finished = r.Finished == true,
				bestCash = math.clamp(math.floor(tonumber(r.BestCash) or 0), 0, 4294967295),
				bestCombo = math.clamp(math.floor(tonumber(r.BestCombo) or 0), 0, 4294967295),
				bestStyle = math.clamp(math.floor(tonumber(r.BestStyle) or 0), 0, 4294967295),
			})
		end
	end
	table.sort(list, function(a, b)
		if a.bestStyle ~= b.bestStyle then -- v3: рейтинг = очки крутости
			return a.bestStyle > b.bestStyle
		end
		if a.bestCash ~= b.bestCash then
			return a.bestCash > b.bestCash
		end
		if a.bestCombo ~= b.bestCombo then
			return a.bestCombo > b.bestCombo
		end
		return a.distance > b.distance
	end)
	while #list > LeaderboardService.Top do
		table.remove(list)
	end
	return list
end

function LeaderboardService.Broadcast(zone: number)
	Net.LeaderboardSync.FireAll({ zone = zone, entries = LeaderboardService.Build(zone) })
end

function LeaderboardService.SendAll(player: Player)
	for z = 1, RunConfig.ZoneCount do
		Net.LeaderboardSync.Fire(player, { zone = z, entries = LeaderboardService.Build(z) })
	end
end

function LeaderboardService.Start()
	DataService.OnLoaded:Connect(function(player: Player)
		LeaderboardService.SendAll(player)
		for z = 1, RunConfig.ZoneCount do -- новый игрок мог попасть в топ
			LeaderboardService.Broadcast(z)
		end
	end)
	Players.PlayerRemoving:Connect(function(leaving: Player)
		task.defer(function()
			if leaving.Parent == nil then
				for z = 1, RunConfig.ZoneCount do
					LeaderboardService.Broadcast(z)
				end
			end
		end)
	end)
end

return LeaderboardService
