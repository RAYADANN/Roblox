--!strict
-- Snowboard — серверная точка входа (coder-systems). Порядок важен: данные → персонаж → экономика → заезд.
local Services = script.Parent:WaitForChild("Services")

local order = {
	"DataService",
	"AnalyticsService", -- analytics 14.11: сразу после данных (OnLoaded → онбординг Joined), до всех, кто его зовёт
	"TrackService",
	"CharacterService",
	"EconomyService",
	"CosmeticService", -- v3
	"CaseService", -- v3
	"ProgressionService", -- v3
	"MonetizationService",
	"WeeklyShopService", -- v5: витрина недели (Cash)
	"GroupRewardService", -- group-reward: доска за вступление в группу
	"LeaderboardService",
	"RunManager",
	"PlayService", -- play-menu: кнопка PLAY → сразу на точку старта
	"PodiumService", -- v3
	"FxRelayService", -- v4: Uber чужих райдеров
	"DevService",
}

for _, name in order do
	local ok, err = pcall(function()
		local mod = require(Services:WaitForChild(name)) :: any
		mod.Start()
	end)
	if not ok then
		warn(("[Boot] %s failed to start: %s"):format(name, tostring(err)))
	end
end

print("[Snowboard] server ready")
