--!strict
-- Snowboard — клиентская точка входа (coder-systems). Ride (coder-ride) — модуль, RunClient его подключает;
-- UI (ui) берёт RunClient: require(StarterPlayerScripts.Client.RunClient) — один экземпляр модуля на клиент.
local RunClient = require(script.Parent:WaitForChild("RunClient"))
RunClient.Start()

print("[Snowboard] client ready")
