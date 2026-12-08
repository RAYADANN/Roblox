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

-- RideDevAutoStart: true = зона 1, число = номер зоны (2 = CANYONS).
local function devZone(): number
	local v = workspace:GetAttribute("RideDevAutoStart")
	return if type(v) == "number" then math.max(1, math.floor(v)) else 1
end

local function enabled(): boolean
	local v = workspace:GetAttribute("RideDevAutoStart")
	return RunService:IsStudio() and (v == true or type(v) == "number")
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
		local zone = devZone()
		print("[Ride.Dev] auto start zone", zone)
		RunClient.RequestRun(zone)
	end
end

player.CharacterAdded:Connect(start)
if player.Character then
	task.spawn(start)
end

-- crash-fix: рестарт через RESTART_DELAY обрывал падение на ~3 с (Again → Restart → Crash.FinishNow) — ждём конца краха.
local function restartSoon()
	if enabled() then
		task.spawn(function()
			local t0 = os.clock()
			while RunClient.Phase() == "Crashed" and os.clock() - t0 < 30 do
				task.wait(0.25)
			end
			task.wait(RESTART_DELAY)
			if enabled() then
				RunClient.Again()
			end
		end)
	end
end
Ride.Crashed:Connect(restartSoon)
Ride.Finished:Connect(restartSoon)
