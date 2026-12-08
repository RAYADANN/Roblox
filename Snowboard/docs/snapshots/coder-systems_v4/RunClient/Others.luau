--!strict
-- Others (coder-systems v4, общий спуск): поза ЧУЖИХ райдеров у этого клиента.
-- Что реплицируется само: CFrame корня (клиент-владелец, Ride ставит корень боком по доске) и доска (BoardService,
-- сервер, сварена с корнем). Что НЕ реплицируется: Motor6D.Transform (процедурная поза Ride) и атрибуты, которые
-- клиент ставит своему персонажу (Lean, Tuck…). Поэтому у чужих райдеров позу строим здесь тем же Ride/Rider, что и
-- у призрака: поворот (скорость рыскания) → Steer, вертикальная скорость → присед в воздухе.
-- Кто едет: атрибут игрока RideState == "Riding" (ставит сервер) и тело не рэгдолл. Дальше FarDistance — не считаем.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RideConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig")) :: any

local Others = {}

local FAR_DISTANCE = 450 -- studs от камеры: дальше поза не видна
local AIR_VY = 10 -- studs/s вверх → присед полёта

type Entry = { Char: Model, Root: BasePart, Rider: any, LastYaw: number, Steer: number, Crouch: number }

local entries: { [Player]: Entry } = {}
local RiderMod: any = nil

local function drop(p: Player)
	local e = entries[p]
	if e then
		entries[p] = nil
		if e.Char.Parent then
			pcall(e.Rider.Reset, e.Rider)
		end
	end
end

local function riding(p: Player): (Model?, BasePart?)
	if p:GetAttribute("RideState") ~= "Riding" then
		return nil, nil
	end
	local c = p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not c or not root or c:GetAttribute("Ragdolled") == true then
		return nil, nil
	end
	return c, root
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	for _, p in Players:GetPlayers() do
		if p == Players.LocalPlayer then
			continue
		end
		local c, root = riding(p)
		local e: Entry? = entries[p]
		if e and e.Char ~= c then
			drop(p)
			e = nil
		end
		if not c or not root then
			continue
		end
		if not e then
			local ok, r = pcall(RiderMod.new, c)
			if not ok or not r then
				continue
			end
			local _, yaw = root.CFrame:ToOrientation()
			e = { Char = c, Root = root, Rider = r, LastYaw = yaw, Steer = 0, Crouch = RideConfig.RideCrouch or 0.35 }
			entries[p] = e
		end
		local en = e :: Entry
		if (root.Position - camPos).Magnitude > FAR_DISTANCE then
			continue
		end
		local _, yaw = root.CFrame:ToOrientation()
		local dyaw = (yaw - en.LastYaw + math.pi) % (2 * math.pi) - math.pi
		en.LastYaw = yaw
		local ref = RideConfig.RemoteSteerRefDeg or 70
		local steerNow = math.clamp(-math.deg(dyaw / math.max(dt, 1e-3)) / ref, -1, 1)
		local k = 1 - math.exp(-6 * dt)
		en.Steer += (steerNow - en.Steer) * k
		local crouchT = if root.AssemblyLinearVelocity.Y > AIR_VY then (RideConfig.AirCrouch or 0.7) else (RideConfig.RideCrouch or 0.35)
		en.Crouch += (crouchT - en.Crouch) * k
		en.Rider:Apply({ Lean = 0, Steer = en.Steer, Crouch = en.Crouch, Tuck = 0, Yellow = 0 }, dt)
	end
end

function Others.Start()
	local ok, mod = pcall(function()
		return require(script.Parent.Parent:WaitForChild("Ride"):WaitForChild("Rider") :: ModuleScript)
	end)
	if not ok then
		warn("[RunClient] Others: Ride/Rider missing — other riders stay unposed:", mod)
		return
	end
	RiderMod = mod
	Players.PlayerRemoving:Connect(function(p)
		entries[p] = nil
	end)
	-- PreSimulation: после Animator (как Ride и призрак), иначе Transform перезапишется
	RunService.PreSimulation:Connect(function(dt)
		local ok2, err = pcall(step, dt)
		if not ok2 then
			warn("[RunClient] Others:", err)
		end
	end)
end

return Others
