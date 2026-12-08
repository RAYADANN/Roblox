--!nonstrict
-- KartBoot: spawns a kart for every joining player and seats the avatar (prototype free-drive).
-- RoundService (coder-combat) can set KartConfig.AutoSpawnOnJoin = false and call KartService itself.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KartConfig"))
local KartService = require(script.Parent:WaitForChild("KartService"))
require(script.Parent:WaitForChild("PlayerData")).Start() -- saved data (ProfileStore); idempotent

local function spawnPoint(player: Player): CFrame
	-- dev: spawn on coder-kart's test pad only when explicitly asked (workspace attribute KartTestSpawn)
	local test = workspace:GetAttribute("KartTestSpawn") == true and workspace:FindFirstChild("_KartTestPad")
	local start = test and test:FindFirstChild("Start")
	if start and start:IsA("BasePart") then
		return start.CFrame
	end
	local points = arenaTagged("KartSpawn")
	table.sort(points, function(a, b)
		return (a:GetAttribute("Index") or 99) < (b:GetAttribute("Index") or 99)
	end)
	local idx = (#Players:GetPlayers() - 1) % math.max(#points, 1) + 1
	local p = points[idx]
	if p and p:IsA("BasePart") then
		return CFrame.new(p.Position - Vector3.new(0, p.Size.Y * 0.5, 0)) * p.CFrame.Rotation
	end
	return CFrame.new(0, 10, 0)
end

local function onCharacter(player: Player, char: Model)
	if not Config.AutoSpawnOnJoin then
		return
	end
	char:WaitForChild("Humanoid")
	char:WaitForChild("HumanoidRootPart")
	task.wait(0.2)
	local kart = KartService.GetKart(player)
	if kart then
		KartService.SeatCharacter(kart)
	else
		KartService.Spawn(player, tostring(player.UserId), spawnPoint(player), Config.DefaultCar)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Players.PlayerRemoving:Connect(function(player)
	local kart = KartService.GetKart(player)
	if kart then
		KartService.Despawn(kart)
	end
end)

-- DEV (Studio + KartTestSpawn only): workspace attributes drive car tests without a second KartService copy.
--   KartTestCar = "<car>"     → respawn every player's kart as that car on the test pad
--   KartTestScale = number    → KartService.SetScale on every player's kart
--   KartTestLineup = "park"|"drive"|"" → 8 bot karts (one per car) in a row; "drive" = full throttle + full lock
local RunService = game:GetService("RunService")
if RunService:IsStudio() then
	-- DevMenu «APPLY» car (Zap event SetCar): the car is used from the next spawn of the kart
	require(script.Parent:WaitForChild("net"):WaitForChild("NetServer")).SetCar.On(function(player, car)
		if Config.Cars[car] then
			player:SetAttribute("SelectedCar", car)
			print("[Kart] DevMenu car", player.Name, car, "(next spawn)")
		end
	end)
	local function testOn()
		return workspace:GetAttribute("KartTestSpawn") == true
	end
	workspace:GetAttributeChangedSignal("KartTestCar"):Connect(function()
		local car = workspace:GetAttribute("KartTestCar")
		if not testOn() or type(car) ~= "string" or not Config.Cars[car] then
			return
		end
		for _, p in Players:GetPlayers() do
			p:SetAttribute("SelectedCar", car)
			KartService.Spawn(p, tostring(p.UserId), spawnPoint(p), car)
		end
	end)
	workspace:GetAttributeChangedSignal("KartTestScale"):Connect(function()
		local s = workspace:GetAttribute("KartTestScale")
		if not testOn() or type(s) ~= "number" then
			return
		end
		for _, p in Players:GetPlayers() do
			local k = KartService.GetKart(p)
			if k then
				KartService.SetScale(k, s)
			end
		end
	end)
	local lineup = {}
	local driveConn
	workspace:GetAttributeChangedSignal("KartTestLineup"):Connect(function()
		local mode = workspace:GetAttribute("KartTestLineup")
		for _, k in lineup do
			if k.Parent then
				KartService.Despawn(k)
			end
		end
		table.clear(lineup)
		if driveConn then
			driveConn:Disconnect()
			driveConn = nil
		end
		if not testOn() or (mode ~= "park" and mode ~= "drive") then
			return
		end
		local base = spawnPoint(Players:GetPlayers()[1] or nil)
		for i, car in Config.CarOrder do
			local cf = base * CFrame.new((i - 4.5) * 14, 0, -40)
			table.insert(lineup, KartService.Spawn(nil, "Test_" .. car, cf, car))
		end
		if mode == "drive" then
			driveConn = RunService.Heartbeat:Connect(function()
				for _, k in lineup do
					KartService.SetBotInput(k, 1, 1)
				end
			end)
		end
	end)
	-- KartTestBump = "Rammer>Target": Rammer drives full throttle into a parked Target; result (JSON) in
	-- KartTestBumpResult: target's peak speed after the hit and rammer's speed before/after.
	workspace:GetAttributeChangedSignal("KartTestBump"):Connect(function()
		local spec = workspace:GetAttribute("KartTestBump")
		local a, b
		if type(spec) == "string" then
			a, b = spec:match("^(%w+)>(%w+)$")
		end
		if not testOn() or not (a and Config.Cars[a] and Config.Cars[b]) then
			return
		end
		local base = spawnPoint(Players:GetPlayers()[1]) * CFrame.new(-150, 0, -20)
		local A = KartService.Spawn(nil, "Bump_A", base, a)
		local B = KartService.Spawn(nil, "Bump_B", base * CFrame.new(0, 0, -60), b)
		task.wait(0.8)
		local ca, cb = A.Chassis, B.Chassis
		local before, after, peakB = 0, -1, 0
		local hitAt = nil
		local t0 = os.clock()
		while os.clock() - t0 < 4 do
			KartService.SetBotInput(A, hitAt and 0 or 1, 0)
			KartService.SetBotInput(B, 0, 0)
			RunService.Heartbeat:Wait()
			local va, vb = ca.AssemblyLinearVelocity.Magnitude, cb.AssemblyLinearVelocity.Magnitude
			if not hitAt then
				before = math.max(before, va)
				if vb > 4 then
					hitAt = os.clock()
				end
			else
				peakB = math.max(peakB, vb)
				if after < 0 and os.clock() - hitAt > 0.25 then
					after = va -- rammer speed 0.25 s after contact
				end
			end
		end
		local res = string.format('{"rammer":"%s","target":"%s","rammer_in":%.1f,"rammer_after":%.1f,"target_peak":%.1f}',
			a, b, before, after, peakB)
		workspace:SetAttribute("KartTestBumpResult", res)
		print("[KartTestBump]", res)
		KartService.Despawn(A)
		KartService.Despawn(B)
	end)
end
