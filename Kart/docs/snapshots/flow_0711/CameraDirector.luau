--!nonstrict
-- CameraDirector (client): runs right after KartCamera and only overrides it when needed:
-- intro fly-over → swoop into the chase cam during 3-2-1, hit-stop freeze frames, kill cam while knocked out
-- (looks at whoever got me until the respawn), podium orbit around #1.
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

local function update()
	local now = os.clock()
	if now < stopUntil and stopCF then
		camera.CFrame = stopCF -- freeze frame: the hit lands
		return
	end
	local t = now - phaseT
	local own = myKart()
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
