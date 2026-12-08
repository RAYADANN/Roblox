--!strict
-- Steal a Door — серверная точка входа (coder-systems). Порядок важен: данные → экономика → базы → системы.
-- Затем модули coder-core: src/server/Doors/init.luau и src/server/Run/init.luau (если есть) — у каждого Start().
-- Сервисы coder-systems для coder-core: require(ServerScriptService.Server.Services.<Имя>).
local Services = script.Parent:WaitForChild("Services")

local order = {
	"DataService",
	"EconomyService",
	"RagdollService",
	"BaseService",
	"StealService",
	"LootboxService",
	"PetService",
	"RebirthService",
	"SpeedService",
	"MonetizationService",
	"LeaderboardService", -- v1.3: доски TOP CASH / TOP SPEED
}

local function start(mod: Instance, name: string)
	local ok, err = pcall(function()
		local m = require(mod :: ModuleScript) :: any
		m.Start()
	end)
	if not ok then
		warn(("[Boot] %s failed to start: %s"):format(name, tostring(err)))
	end
end

for _, name in order do
	start(Services:WaitForChild(name), name)
end

-- coder-core (зона Doors/Run): необязательные, стартуют после систем (используют их API).
for _, name in { "Doors", "Run" } do
	local mod = script.Parent:FindFirstChild(name)
	if mod and mod:IsA("ModuleScript") then
		start(mod, name)
	end
end

-- Тест-хук (ServerStorage.__SAD_TEST / _G.__SAD_TEST) — только в Studio; в проде не стартует и ничего не создаёт.
if game:GetService("RunService"):IsStudio() then
	local hook = script.Parent:FindFirstChild("TestHook")
	if hook and hook:IsA("ModuleScript") then
		start(hook, "TestHook")
	end
end

print("[StealADoor] server ready")
