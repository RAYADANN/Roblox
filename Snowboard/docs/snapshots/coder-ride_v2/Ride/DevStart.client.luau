--!strict
-- Dev hook (coder-ride / coder-fix): workspace attribute RideDevAutoStart = true → on spawn the run starts the
-- normal game way, RunClient.RequestRun(1) (same as the lobby gate): server puts us on StartGate, RunStart,
-- countdown, Ride.Start. After a crash/finish → RunClient.Again() in RESTART_DELAY s (R is handled by RunClient).
-- No client-side lookup of Mountain: with StreamingEnabled it may not be streamed in yet.
-- Off by default; never ships on (the attribute is set by hand in Studio).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Ride = require(script.Parent)
local RunClient = require(script.Parent.Parent:WaitForChild("RunClient"))

local player = Players.LocalPlayer
local RESTART_DELAY = 3
local ZONE = 1

local function enabled(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("RideDevAutoStart") == true
end

local function start()
	if not enabled() then
		return
	end
	local char = player.Character
	if char then
		char:WaitForChild("HumanoidRootPart", 5)
	end
	task.wait(1) -- Boot → RunClient.Start() and the first PlayerDataSync
	if player.Character == char and RunClient.Phase() == "Lobby" then
		print("[Ride.Dev] auto start zone", ZONE)
		RunClient.RequestRun(ZONE)
	end
end

player.CharacterAdded:Connect(start)
if player.Character then
	task.spawn(start)
end

local function restartSoon()
	if enabled() then
		task.delay(RESTART_DELAY, function()
			if enabled() then
				RunClient.Again()
			end
		end)
	end
end
Ride.Crashed:Connect(restartSoon)
Ride.Finished:Connect(restartSoon)
