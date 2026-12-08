--!strict
-- Snowboard — серверная точка входа (coder-systems). Порядок важен: данные → персонаж → экономика → заезд.
local Services = script.Parent:WaitForChild("Services")

local order = {
	"DataService",
	"TrackService",
	"CharacterService",
	"EconomyService",
	"MonetizationService",
	"LeaderboardService",
	"RunManager",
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
