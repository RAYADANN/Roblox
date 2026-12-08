--!strict
-- Progression (progression, 11.11): запуск заданий, наград за время и табло лобби отдельно от Boot (Boot — общий файл).
-- Сервисы ждут профили через DataService.OnLoaded и сами подхватывают уже загруженных игроков.
local Progression = script.Parent:WaitForChild("Progression")

for _, name in { "QuestService", "PlaytimeService", "StatBoardService", "StatChampionService" } do
	local ok, err = pcall(function()
		local mod = require(Progression:WaitForChild(name)) :: any
		mod.Start()
	end)
	if not ok then
		warn(("[Progression] %s failed to start: %s"):format(name, tostring(err)))
	end
end
print("[Progression] quests / playtime / stat boards / champions ready")
