--!strict
-- Dev hook (coder-ride / coder-fix): workspace attribute RideDevAutoStart = true → on spawn the run starts the
-- normal game way, RunClient.RequestRun(1) (same as the lobby gate): server puts us on StartGate, RunStart,
-- countdown, Ride.Start. After a crash/finish → RunClient.Again() in RESTART_DELAY s (R is handled by RunClient).
-- No client-side lookup of Mountain: with StreamingEnabled it may not be streamed in yet.
-- Off by default; never ships on (the attribute is set by hand in Studio).
-- bugfix-autorun (11.11): ДВОЙНОЙ ЗАМОК. Нужны ОБА атрибута workspace: RideDevAutoStart (true|номер зоны) И
-- RideDevAutoStartArmed = true. После первого автостарта DevStart снимает Armed (в Play-копии) и дальше крутит
-- рестарты только в этой Play-сессии. Забытый RideDevAutoStart без Armed больше не запускает заезды Daniil.
-- Агент после Stop сбрасывает в Edit ОБА атрибута в nil.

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

local sessionArmed = false -- взведено в этой Play-сессии (Armed уже снят)

local function enabled(): boolean
	local v = workspace:GetAttribute("RideDevAutoStart")
	local on = RunService:IsStudio() and (v == true or type(v) == "number")
	if on and not sessionArmed and workspace:GetAttribute("RideDevAutoStartArmed") ~= true then
		return false
	end
	return on
end

local function start()
	if not enabled() then
		if workspace:GetAttribute("RideDevAutoStart") ~= nil and RunService:IsStudio() then
			warn("[Ride.Dev] RideDevAutoStart =", workspace:GetAttribute("RideDevAutoStart"), "без RideDevAutoStartArmed — автостарт ОТКЛЮЧЁН (сбросьте атрибут в nil)")
		end
		return
	end
	local char = player.Character
	if char then
		char:WaitForChild("HumanoidRootPart", 5)
	end
	task.wait(1) -- Boot → RunClient.Start() and the first PlayerDataSync
	if player.Character == char and RunClient.Phase() == "Lobby" then
		local zone = devZone()
		sessionArmed = true
		workspace:SetAttribute("RideDevAutoStartArmed", nil) -- одноразовый: снят в этой Play-копии
		-- bugfix-autorun: атрибут не раз оставался в place после чужого Play → «игра сама начинается в лобби».
		warn("[Ride.Dev] AUTOSTART ON: workspace.RideDevAutoStart =", workspace:GetAttribute("RideDevAutoStart"), "→ зона", zone, "(сбросить в nil после Play!)")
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
