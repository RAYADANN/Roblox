--!strict
-- Replay boot (coder-replay): wires the run replay to RunClient / Ride (same module instances as the game uses).
local Replay = require(script.Parent)
local client = script.Parent.Parent
local RunClient = require(client:WaitForChild("RunClient"))
local ok, Ride = pcall(function()
	return require(client:WaitForChild("Ride", 10) :: ModuleScript)
end)
Replay.Start(RunClient, if ok then Ride else nil)
