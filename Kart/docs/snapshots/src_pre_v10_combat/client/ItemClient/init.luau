--!nonstrict
-- ItemClient (client): shot button (KartInput.Fire) → UseItem("Forward"), start-boost timing on GO, hit feel
-- (freeze frame, camera kick, ping for the shooter, red edge for the victim), card knock effects on the own kart
-- (remote Knock → CombatMotion), match events → Hud + CameraDirector.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local Fx = require(Shared.Fx)
local Motion = require(Shared.CombatMotion)
local Client = script.Parent
local KartInput = require(Client:WaitForChild("KartInput"))
local KartCamera = require(Client:WaitForChild("KartCamera"))
local CameraDirector = require(script.CameraDirector)
local WorldFx = require(script.WorldFx)
local TargetLock = require(script.TargetLock)

local ItemClient = {}
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local UseItem = remotes:WaitForChild("UseItem") :: RemoteEvent
local F = Config.Feel
local M = Config.Match

local Hud = nil
local gasSince: number? = nil
local goAt: number? = nil
local boostSent = false

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId))
end

local function displayName(kartName: string?): string
	local f = workspace:FindFirstChild("Karts")
	local k = kartName and f and f:FindFirstChild(kartName)
	return k and (k:GetAttribute("DisplayName") or k.Name) or (kartName or "?")
end

-- short 2D "ding" for the shooter (sound from Assets.Sfx, nothing uploaded)
local function ping(pitch: number, volume: number)
	local sfx = ReplicatedStorage:FindFirstChild("Assets") and ReplicatedStorage.Assets:FindFirstChild("Sfx")
	local src = sfx and (sfx:FindFirstChild("HitConfirm") or sfx:FindFirstChild("ItemBox") or sfx:FindFirstChild("RouletteTick"))
	if src and src:IsA("Sound") then
		local s = src:Clone()
		s.PlaybackSpeed = pitch * (0.95 + math.random() * 0.1)
		s.Volume = volume
		s.Parent = SoundService
		s:Play()
		task.delay(1.5, function()
			s:Destroy()
		end)
	end
end

local function onHit(data)
	if type(data) ~= "table" then
		return
	end
	local me = tostring(player.UserId)
	local amount = tonumber(data.Amount) or 0
	if data.Victim == me then
		CameraDirector.LastAttacker = data.Attacker
		local big = amount >= F.SmallHit or data.Out
		if big then
			CameraDirector.HitStop(data.Out and F.HitStopKO or F.HitStopVictim)
			KartCamera.Kick(F.FovKickVictim)
		end
		KartCamera.AddTrauma(F.TraumaVictim * math.clamp(amount / 30, 0.25, 1.4))
		Hud.Hurt(data.Shield == true)
		if data.Out then
			Hud.KnockedOut(displayName(data.Attacker), data.Card)
		end
	elseif data.Attacker == me then
		local big = amount >= F.SmallHit or data.Out
		if big then
			CameraDirector.HitStop(data.Out and F.HitStopKO or F.HitStopAttacker)
			KartCamera.Kick(F.FovKickAttacker)
		end
		KartCamera.AddTrauma(F.TraumaAttacker * (big and 1 or 0.3))
		ping(data.Out and 1.2 or (big and 1.7 or 2.1), big and 0.8 or 0.35)
		Hud.HitConfirm(displayName(data.Victim), data.Out == true, amount, data.Shield == true)
	end
end

local function onRound(state: string, data)
	if state == "Count" then
		Hud.Countdown(data)
		return
	end
	CameraDirector.SetPhase(state, data)
	if state == "Intro" then
		gasSince, goAt, boostSent = nil, nil, false
		CameraDirector.LastAttacker = nil
		Hud.Flash("KART ARENA", Color3.fromRGB(255, 230, 60), 1.4)
	elseif state == "Play" then
		Hud.Countdown(0)
		goAt = os.clock()
	elseif state == "Podium" then
		Hud.Podium(type(data) == "table" and data.Top or {}, (type(data) == "table" and data.Time) or M.PodiumTime)
	end
end

-- Gas held at most StartBoostEarly before GO (or pressed up to StartBoostLate after) = start boost.
local function startBoostStep()
	local phase = workspace:GetAttribute("MatchPhase")
	local thr = KartInput.Get()
	local held = thr > 0.5
	if phase == "Countdown" then
		if held and not gasSince then
			gasSince = os.clock()
		elseif not held then
			gasSince = nil
		end
	elseif phase == "Play" and goAt and not boostSent then
		local now = os.clock()
		local ok = false
		if gasSince and goAt - gasSince <= M.StartBoostEarly and held then
			ok = true
		elseif not gasSince and held and now - goAt <= M.StartBoostLate then
			ok = true
		end
		if ok then
			boostSent = true
			-- v3: no start boost (Daniil 03.11)
			-- (popup removed)
		elseif now - goAt > M.StartBoostLate or (gasSince and goAt - gasSince > M.StartBoostEarly) then
			boostSent = true -- missed (too early or too late)
		end
	end
end

function ItemClient.Start(hud)
	Hud = hud
	Fx.ShakeHook = function(amount: number)
		KartCamera.AddTrauma(amount)
	end
	-- the single shot button (LMB / Space / gamepad / touch); KartInput swallows double presses
	KartInput.Fire.Event:Connect(function()
		local kart = myKart()
		if kart and (kart:GetAttribute("Card") or "") ~= "" and kart:GetAttribute("Dead") ~= true then
			UseItem:FireServer("Forward", TargetLock.Current()) -- v7: the lock frame's car (server re-checks it)
		end
	end)
	remotes:WaitForChild("Hit").OnClientEvent:Connect(onHit)
	remotes:WaitForChild("Feed").OnClientEvent:Connect(function(text, data)
		if type(text) == "string" then
			Hud.Feed(text, type(data) == "table" and data or nil)
		end
	end)
	remotes:WaitForChild("ItemRoll").OnClientEvent:Connect(function(card)
		if type(card) == "string" then
			Hud.Roll(card)
			if Fx.ItemRoll then
				Fx.ItemRoll(card)
			end
		end
	end)
	remotes:WaitForChild("Knock").OnClientEvent:Connect(function(kind, data)
		local kart = myKart()
		if kart and type(kind) == "string" then
			Motion.Apply(kart:FindFirstChild("Chassis"), kind, data)
		end
	end)
	remotes:WaitForChild("RoundState").OnClientEvent:Connect(onRound)
	CameraDirector.Start(KartCamera, Hud)
	WorldFx.Start()
	TargetLock.Start()
	RunService.RenderStepped:Connect(startBoostStep)
end

return ItemClient
