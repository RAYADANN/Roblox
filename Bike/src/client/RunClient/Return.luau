--!strict
-- Return (coder-systems v4, GDD §3-bis): «подъёмник» наверх после итогов / по R — затемнение RunConfig.ReturnFadeOut,
-- телепорт к LobbyReturn (сервер по LeaveResults; после краха — новый персонаж), камера за спиной, проявление.
-- Затемнение — служебный ScreenGui (не UI-дизайн): чёрный кадр поверх всего, DisplayOrder 100.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))
local DropIn = require(script.Parent:WaitForChild("DropIn"))

local Return = {}

local player = Players.LocalPlayer
local busy = false
local frame: Frame? = nil

local function fader(): Frame
	if frame and frame.Parent and (frame.Parent :: Instance).Parent then
		return frame
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "ReturnFade"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	frame = f
	return f
end

local function fade(to: number, t: number)
	local tw = TweenService:Create(fader(), TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { BackgroundTransparency = to })
	tw:Play()
	if t > 0 then
		task.wait(t)
	end
end

-- coder-ride race: the same black frame for a race respawn (to = BackgroundTransparency: 0 black, 1 clear; yields t)
Return.Fade = fade

function Return.Busy(): boolean
	return busy
end

-- Точка возврата (если LobbyReturn уже подгружен на клиенте).
function Return.Target(): CFrame?
	local p = DropIn.LobbyReturn()
	if not p then
		return nil
	end
	local look = Vector3.new(p.CFrame.LookVector.X, 0, p.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	local pos = p.Position + Vector3.new(0, p.Size.Y / 2 + RunConfig.ReturnHeight, 0)
	return CFrame.lookAt(pos, pos + look)
end

local function arrived(oldChar: Model?, oldPos: Vector3?): Model?
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (c and root) or c:GetAttribute("Ragdolled") == true then
		return nil
	end
	local target = Return.Target()
	if target then
		return if (root.Position - target.Position).Magnitude < 20 then c else nil
	end
	if c ~= oldChar then
		return c
	end
	return if oldPos and (root.Position - oldPos).Magnitude > 50 then c else nil
end

local function snapCamera(c: Model)
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = c:FindFirstChildOfClass("Humanoid")
	local cam = workspace.CurrentCamera
	if not (root and hum and cam) then
		return
	end
	cam.CameraType = Enum.CameraType.Custom
	cam.CameraSubject = hum
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	cam.CFrame = CFrame.lookAt(root.Position - look * 14 + Vector3.yAxis * 6, root.Position + look * 10)
end

-- leave(): остановить езду/падение и отправить LeaveResults (зовётся под чёрным экраном). onDone — после проявления.
function Return.Run(leave: () -> (), onDone: (() -> ())?)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		fade(0, RunConfig.ReturnFadeOut)
		local oldChar = player.Character
		local oldRoot = oldChar and oldChar:FindFirstChild("HumanoidRootPart") :: BasePart?
		local oldPos = oldRoot and oldRoot.Position
		local ok, err = pcall(leave)
		if not ok then
			warn("[RunClient] return: leave failed:", err)
		end
		-- без краха телом владеет клиент: переносим сразу (сервер сделает то же), чтобы не ждать сеть
		local target = Return.Target()
		if target and oldChar and oldChar.Parent and oldChar:GetAttribute("Ragdolled") ~= true then
			oldChar:PivotTo(target)
			if oldRoot then
				oldRoot.AssemblyLinearVelocity = Vector3.zero
			end
		end
		local t0 = os.clock()
		local c = arrived(oldChar, oldPos)
		while not c and os.clock() - t0 < RunConfig.ReturnWait do
			task.wait(0.05)
			c = arrived(oldChar, oldPos)
		end
		if c then
			snapCamera(c)
		else
			warn("[RunClient] return: no character at LobbyReturn in", RunConfig.ReturnWait, "s")
		end
		fade(1, RunConfig.ReturnFadeIn)
		busy = false
		if onDone then
			onDone()
		end
	end)
end

-- zone2-wire: пад в лобби → на вершину участка. Затемнение, fire() шлёт ZoneTravel (сервер переносит к ZoneArrival),
-- ждём, пока персонаж окажется далеко от старой точки (или рядом с Arrival), камера по взгляду, проявление.
local TRAVEL_MIN = 100 -- studs: так далеко от старой позиции = перенос состоялся
function Return.Travel(zone: number, fire: () -> (), onDone: ((ok: boolean) -> ())?)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		fade(0, RunConfig.ReturnFadeOut)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local oldPos = root and root.Position
		fire()
		local ok = false
		local t0 = os.clock()
		while os.clock() - t0 < RunConfig.ReturnWait + 3 do
			task.wait(0.1)
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and oldPos and (r.Position - oldPos).Magnitude > TRAVEL_MIN then
				task.wait(0.4) -- дать устояться и догрузиться
				snapCamera(c :: Model)
				ok = true
				break
			end
		end
		if not ok then
			warn("[RunClient] travel: no arrival for zone", zone)
		end
		fade(1, RunConfig.ReturnFadeIn)
		busy = false
		if onDone then
			onDone(ok)
		end
	end)
end

-- play-menu (11.11): PLAY / QUICK PLAY / AGAIN. Затемнение → prep() (остановить заезд/итоги) → fire() (PlayStart) →
-- ждём started() ≤ timeout (сервер переносит, стримит, RunStart, Ride стартует) → проявление → onDone(ok).
function Return.Play(prep: () -> (), fire: () -> (), started: () -> boolean, timeout: number, onDone: ((ok: boolean) -> ())?)
	if busy then
		return false
	end
	busy = true
	task.spawn(function()
		fade(0, RunConfig.ReturnFadeOut)
		local okPrep, err = pcall(prep)
		if not okPrep then
			warn("[RunClient] play: prep failed:", err)
		end
		fire()
		local t0 = os.clock()
		local ok = started()
		while not ok and os.clock() - t0 < timeout do
			task.wait(0.05)
			ok = started()
		end
		if not ok then
			warn("[RunClient] play: no RunStart in", timeout, "s")
			local c = player.Character
			if c then
				snapCamera(c)
			end
		end
		fade(1, RunConfig.ReturnFadeIn)
		busy = false
		if onDone then
			onDone(ok)
		end
	end)
	return true
end

return Return
