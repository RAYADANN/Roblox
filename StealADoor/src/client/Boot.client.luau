--!strict
-- Steal a Door — клиентская точка входа (coder-systems). Systems — обвязка систем для ui; затем модуль coder-core
-- src/client/Run/init.luau (если есть, Start()). UI-точку входа подключает ui (src/client/ui).
local Systems = require(script.Parent:WaitForChild("Systems")) :: any
Systems.Start()

local run = script.Parent:FindFirstChild("Run")
if run and run:IsA("ModuleScript") then
	local ok, err = pcall(function()
		(require(run) :: any).Start()
	end)
	if not ok then
		warn("[Boot] Run failed to start:", err)
	end
end

print("[StealADoor] client ready")
