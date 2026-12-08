--!nonstrict
-- CameraDirector (client): runs right after KartCamera and only overrides it when needed:
-- intro fly-over → swoop into the chase cam during 3-2-1, hit-stop freeze frames, kill cam while knocked out
-- (looks at whoever got me until the respawn), podium orbit around #1.
-- flow 07.11: lobby players (no own kart) keep their walking camera through Intro / Countdown / Play; the podium
-- cut-scene flies around workspace.PodiumStage.Focus (attributes CamRadius / CamHeight) for EVERYONE, and when it
-- ends the camera goes back to the default avatar camera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))

local Dir = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local KartCamera = nil
local Hud = nil

local phase, phaseT = "Waiting", 0
local stopUntil, stopCF = 0, nil
local winnerName: string? = nil
local podiumTime = 6
local killCam: { From: Vector3, Look: Vector3 }? = nil
Dir.LastAttacker = nil :: string?

local function karts()
	return workspace:FindFirstChild("Karts")
end

local function myKart(): Model?
	local f = karts()
	return f and f:FindFirstChild(tostring(player.UserId))
end

local function arenaCenter(): Vector3
	local a = workspace:FindFirstChild("Arena")
	if a then
		local ok, cf = pcall(function()
			return (a :: Model):GetBoundingBox()
		end)
		if ok then
			return Vector3.new(cf.Position.X, 0, cf.Position.Z)
		end
	end
	return Vector3.zero
end
local center = Vector3.zero

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Dir.SetPhase(p: string, data: any)
	phase, phaseT = p, os.clock()
	if p == "Podium" then
		podiumTime = type(data) == "table" and data.Time or Config.Match.PodiumTime
		winnerName = type(data) == "table" and data.Kart or nil
		killCam = nil
	elseif p == "Intro" then
		center = arenaCenter()
		winnerName = nil
		killCam = nil
	end
end

function Dir.HitStop(seconds: number)
	stopUntil = os.clock() + seconds
	stopCF = camera.CFrame
end

local function orbitCF(t: number): CFrame
	local ang = 0.6 + t * 0.32
	local pos = center + Vector3.new(math.cos(ang) * 150, 75 - t * 8, math.sin(ang) * 150)
	return CFrame.lookAt(pos, center + Vector3.new(0, 4, 0))
end

-- knocked out: rise above the wreck and turn to the killer (or the leader) until the respawn
local function killCamStep(own: Model): boolean
	if own:GetAttribute("Dead") ~= true then
		killCam = nil
		return false
	end
	local f = karts()
	local killedBy = own:GetAttribute("KilledBy") -- server credit (also lava after a hit); else the last Hit attacker
	local byName = (type(killedBy) == "string" and killedBy ~= "") and killedBy or Dir.LastAttacker
	local by = byName and f and f:FindFirstChild(byName)
	local bc = by and by:GetAttribute("Dead") ~= true and by:FindFirstChild("Chassis")
	if not killCam then
		killCam = { From = camera.CFrame.Position, Look = camera.CFrame.Position + camera.CFrame.LookVector * 20 }
	end
	local oc = own:FindFirstChild("Chassis")
	local base = oc and oc.Position or killCam.From
	local want = bc and bc.Position or base
	killCam.Look = killCam.Look:Lerp(want, 0.08)
	local from = base + Vector3.new(0, 16, 0)
	local dir = (want - base) * Vector3.new(1, 0, 1)
	if dir.Magnitude > 1 then
		from = base - dir.Unit * 14 + Vector3.new(0, 14, 0)
	end
	killCam.From = killCam.From:Lerp(from, 0.06)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(killCam.From, killCam.Look)
	return true
end

local directing = false -- this module set the camera Scriptable last frame (restore it when it stops)

-- podium cut-scene: a slow half orbit in front of the stage (front = Focus.LookVector), from the right to the left
local function stageStep(t: number): boolean
	local s = workspace:FindFirstChild("PodiumStage")
	local focus = s and s:FindFirstChild("Focus")
	if not (focus and focus:IsA("BasePart")) then
		return false
	end
	local dur = math.max(1, podiumTime)
	local radius = focus:GetAttribute("CamRadius") or 34
	local height = focus:GetAttribute("CamHeight") or 12
	local k = smooth(t / dur)
	local ang = math.rad(-55 + 110 * k)
	local dir = (CFrame.Angles(0, ang, 0) * focus.CFrame.LookVector * Vector3.new(1, 0, 1))
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.zAxis
	local pos = focus.Position + dir * radius * (1 - 0.18 * k) + Vector3.new(0, height * (1 - 0.3 * k), 0)
	camera.CameraType = Enum.CameraType.Scriptable
	local want = CFrame.lookAt(pos, focus.Position + Vector3.new(0, 3, 0))
	camera.CFrame = t < 0.05 and want or camera.CFrame:Lerp(want, math.min(1, 0.12 + t))
	return true
end

local function restoreCamera()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	camera.CameraType = Enum.CameraType.Custom
	if hum then
		camera.CameraSubject = hum
	end
end

local function update()
	local now = os.clock()
	local own = myKart()
	local was = directing
	directing = (phase == "Intro" or phase == "Countdown" or phase == "Podium") and (own ~= nil or phase == "Podium")
		or (phase == "Play" and own ~= nil and own:GetAttribute("Dead") == true)
	if was and not directing and not own then
		restoreCamera()
	end
	if now < stopUntil and stopCF then
		camera.CFrame = stopCF -- freeze frame: the hit lands
		return
	end
	local t = now - phaseT
	if phase == "Podium" and stageStep(t) then
		return
	end
	if not own and phase ~= "Podium" then
		return -- lobby spectator: the default avatar camera
	end
	if phase == "Intro" then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = orbitCF(t)
	elseif phase == "Countdown" and own then
		-- swoop: blend from the orbit into KartCamera's chase frame (computed this frame, before us)
		local w = smooth(t / (Config.Match.CountdownFrom - 0.4))
		camera.CFrame = orbitCF(Config.Match.IntroTime + t):Lerp(camera.CFrame, w)
	elseif phase == "Countdown" then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = orbitCF(Config.Match.IntroTime + t)
	elseif phase == "Play" and own then
		killCamStep(own)
	elseif phase == "Podium" and winnerName then
		local k = karts() and karts():FindFirstChild(winnerName)
		local c = k and k:FindFirstChild("Chassis")
		if c then
			camera.CameraType = Enum.CameraType.Scriptable
			local s = k:GetAttribute("Scale") or 1
			local ang = t * 0.5
			local pos = c.Position + Vector3.new(math.cos(ang) * 17 * s, 7 * s, math.sin(ang) * 17 * s)
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(pos, c.Position + Vector3.new(0, 2, 0)), math.min(1, t * 2.5))
		end
	end
end

function Dir.Start(kartCamera, hud)
	KartCamera, Hud = kartCamera, hud
	center = arenaCenter()
	phase = workspace:GetAttribute("MatchPhase") or "Waiting"
	RunService:BindToRenderStep("CombatCamera", Enum.RenderPriority.Camera.Value + 2, update)
end

return Dir
