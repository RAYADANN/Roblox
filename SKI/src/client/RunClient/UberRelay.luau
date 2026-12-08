--!strict
-- UberRelay (coder-systems v4): Uber чужих райдеров виден всем.
--   Свой: Ride.Event("UberStart", name) → Zap UberFx(name) (сервер FxRelayService проверяет и рассылает).
--   Чужой: Zap UberFxShow(userId, name) → Fx.Uber(его персонаж, name) — эффект по атрибуту Fx_UberFx того игрока.
--   Дальше FAR studs от камеры не рисуем (не видно, бережём частицы).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local UberRelay = {}

local FAR = 400
local Fx: any = nil

local function fx(): any
	if not Fx then
		local ok, m = pcall(require, ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fx"))
		Fx = if ok then m else false
	end
	return Fx or nil
end

-- Вызывает RunClient из своего Ride.Event.
function UberRelay.OnRideEvent(kind: string, value: any)
	if kind == "UberStart" then
		Net.UberFx.Fire({ name = if type(value) == "string" then string.sub(value, 1, 32) else "" })
	end
end

local function onShow(v: { userId: number, name: string })
	local p = Players:GetPlayerByUserId(v.userId)
	local char = p and p ~= Players.LocalPlayer and p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = workspace.CurrentCamera
	if not (char and root) or (cam and (cam.CFrame.Position - root.Position).Magnitude > FAR) then
		return
	end
	local F = fx()
	if F and F.Uber then
		local ok, err = pcall(F.Uber, char, v.name)
		if not ok then
			warn("[UberRelay] Fx.Uber failed:", err)
		end
	end
end

function UberRelay.Start()
	Net.UberFxShow.On(onShow)
end

return UberRelay
