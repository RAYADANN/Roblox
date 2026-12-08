--!strict
-- LeaderboardService (coder-systems): рейтинг СЕРВЕРА по участку (GDD §6) — из сохранённых рекордов игроков,
-- которые сейчас на сервере. Порядок: прошедшие участок — по лучшему времени (меньше = выше), затем остальные —
-- по лучшей дистанции. Топ RunConfig/здесь Top.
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

type Entry = { userId: number, name: string, distance: number, time: number, finished: boolean }

function LeaderboardService.Build(zone: number): { Entry }
	local list: { Entry } = {}
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		local r = d and d.Records[tostring(zone)]
		if r and (tonumber(r.BestDistance) or 0) > 0 then
			table.insert(list, {
				userId = p.UserId,
				name = string.sub(p.DisplayName, 1, 32),
				distance = tonumber(r.BestDistance) or 0,
				time = if r.Finished then tonumber(r.BestTime) or 0 else 0,
				finished = r.Finished == true,
			})
		end
	end
	table.sort(list, function(a, b)
		if a.finished ~= b.finished then
			return a.finished
		end
		if a.finished then
			return a.time < b.time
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
