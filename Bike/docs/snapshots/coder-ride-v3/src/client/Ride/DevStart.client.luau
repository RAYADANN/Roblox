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

-- ── coder-ride v1: dev free ride on the V2 map (Studio only) ──────────────────────────────────────────
-- The V2 map has no Lobby / DropIn / StartGate yet (builder). While workspace has no DropIn, Play starts a ride
-- straight from RideConfig.DevFreeRide.Start (V2 lobby edge, downhill +Z) without the server run (no Cash/results);
-- a crash / finish / R → back to the start. Turns itself off as soon as a DropIn exists (the normal game path).
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RideConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local function freeRideOn(): boolean
	local cfg = RideConfig.DevFreeRide
	return RunService:IsStudio() and cfg ~= nil and cfg.Enabled == true and #CollectionService:GetTagged("DropIn") == 0
		and not enabled()
end

local freeBusy = false
local function freeStart()
	if freeBusy or not freeRideOn() then
		return
	end
	freeBusy = true
	local char = player.Character
	local root = char and char:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) or hum.Health <= 0 then
		freeBusy = false
		return
	end
	local cfg = RideConfig.DevFreeRide
	Ride.Stop()
	pcall(function()
		player:RequestStreamAroundAsync(cfg.Start, 5)
	end)
	-- ground under the start point (the terrain may still be streaming in)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = nil
	for _ = 1, 30 do
		hit = workspace:Raycast(cfg.Start + Vector3.new(0, 200, 0), Vector3.new(0, -600, 0), params)
		if hit then
			break
		end
		task.wait(0.2)
	end
	local pos = if hit then hit.Position + Vector3.new(0, 3, 0) else cfg.Start
	local look = cfg.Look.Unit
	char:PivotTo(CFrame.lookAt(pos, pos + look))
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.3)
	if player.Character == char and freeRideOn() then
		print("[Ride.Dev] free ride on V2 (no DropIn in workspace) — R = restart")
		Ride.Start(CFrame.lookAt(pos, pos + look), 1, tostring(player:GetAttribute("Bike") or "Rookie"), nil, look * 20)
	end
	freeBusy = false
end

local function freeRestart()
	if not freeRideOn() then
		return
	end
	task.delay(RideConfig.DevFreeRide.RestartDelay, freeStart)
end

player.CharacterAdded:Connect(function()
	task.delay(1.5, freeStart)
end)
if player.Character then
	task.delay(1.5, freeStart)
end
Ride.Crashed:Connect(freeRestart)
Ride.Finished:Connect(freeRestart)
UserInputService.InputBegan:Connect(function(io, processed)
	if not processed and io.KeyCode == Enum.KeyCode.R and freeRideOn() then
		task.spawn(freeStart)
	end
end)
