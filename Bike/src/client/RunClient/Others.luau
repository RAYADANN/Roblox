--!strict
-- Others (coder-systems v4, общий спуск): поза ЧУЖИХ райдеров у этого клиента.
-- Что реплицируется само: CFrame корня (клиент-владелец, Ride ставит корень боком по доске) и доска (BikeService,
-- сервер, сварена с корнем). Что НЕ реплицируется: Motor6D.Transform (процедурная поза Ride) и атрибуты, которые
-- клиент ставит своему персонажу (Lean, Tuck…). Поэтому у чужих райдеров позу строим здесь тем же Ride/BikeRider, что и
-- у призрака (Bike v1: велосипедная поза — таз на седле, ступни на педалях, руки на руле): поворот (скорость рыскания)
-- → Steer, скорость / полёт → встал над рамой; колёса и шатун крутятся по скорости (Shared.BikeRig.Drive).
-- Кто едет: атрибут игрока RideState == "Riding" (ставит сервер) и тело не рэгдолл. Дальше FarDistance — не считаем.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RideConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig")) :: any

local Others = {}

local FAR_DISTANCE = 450 -- studs от камеры: дальше поза не видна
local AIR_VY = 10 -- studs/s вверх → присед полёта

type Entry = { Char: Model, Root: BasePart, Rider: any, Rig: any, LastYaw: number, Steer: number, Crouch: number, Stand: number }

local entries: { [Player]: Entry } = {}
local RiderMod: any = nil -- Ride/Rider (RootHeight)
local BikeRiderMod: any = nil -- Ride/BikeRider (поза на велосипеде)
local BikeRig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BikeRig")) :: any
local STAND_SPEED = 70 -- studs/s: быстрее — встаёт над рамой (как BikeRider у своего)
local PEDAL_RATE = 0.35 -- оборотов шатуна на оборот колеса (вид педалирования)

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
			local bike = c:FindFirstChild("Bike")
			local rig = if bike and bike:IsA("Model") then BikeRig.Read(bike) else nil
			if not rig then
				continue -- велосипед ещё не пришёл (стриминг) — попробуем в следующем кадре
			end
			local ok, r = pcall(BikeRiderMod.new, c, rig, RiderMod.RootHeight(c))
			if not ok or not r then
				continue
			end
			local _, yaw = root.CFrame:ToOrientation()
			e = { Char = c, Root = root, Rider = r, Rig = rig, LastYaw = yaw, Steer = 0, Crouch = 0, Stand = 0 }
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
		local vel = root.AssemblyLinearVelocity
		local air = vel.Y > AIR_VY
		local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local standT = if air or speed > STAND_SPEED then 1 else 0
		en.Stand += (standT - en.Stand) * k
		en.Crouch += ((if air then 0.3 else 0) - en.Crouch) * k
		en.Rider:Apply({ Stand = en.Stand, Crouch = en.Crouch, Lean = 0, Steer = en.Steer }, dt)
		local rig = en.Rig
		if rig and rig.WheelR > 0 then
			local roll = (if air then 0 else speed) / rig.WheelR * dt
			pcall(BikeRig.Drive, rig, en.Steer * 0.25, -roll, -roll * PEDAL_RATE)
		end
	end
end

function Others.Start()
	local ok, mod = pcall(function()
		local ride = script.Parent.Parent:WaitForChild("Ride")
		return {
			R = require(ride:WaitForChild("Rider") :: ModuleScript),
			B = require(ride:WaitForChild("BikeRider") :: ModuleScript),
		}
	end)
	if not ok then
		warn("[RunClient] Others: Ride/Rider or Ride/BikeRider missing — other riders stay unposed:", mod)
		return
	end
	RiderMod, BikeRiderMod = mod.R, mod.B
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
