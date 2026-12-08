--!nonstrict
-- KartClient: drives the local player's kart (KartController stepped here = network owner), feeds input,
-- camera, audio and visuals; renders every other kart (bots/players) from replicated physics + KartFx events.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.KartConfig)
local KartController = require(Shared.KartController)
local KartInput = require(script.Parent:WaitForChild("KartInput"))
local KartCamera = require(script.Parent:WaitForChild("KartCamera"))
local KartAudio = require(script.Parent:WaitForChild("KartAudio"))
local KartVisual = require(script.Parent:WaitForChild("KartVisual"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local KartState = remotes:WaitForChild("KartState") :: RemoteEvent
local KartFx = remotes:WaitForChild("KartFx") :: RemoteEvent
local KartCommand = remotes:WaitForChild("KartCommand") :: RemoteEvent
local kartsFolder = workspace:WaitForChild("Karts")

-- camera trauma / FOV kick per event (local kart). Event strength table: docs/contracts.md
local TRAUMA = {} -- v5 (Daniil 04.11): walls/bumps/landings no longer shake the camera (was WallHit 0.3, Bump 0.3, Land 0.12)

local views: { [Model]: { Visual: any, Audio: any } } = {}
local own: { Model: Model, Ctrl: any }? = nil

local function onKartEvent(model: Model, kind: string, a, b, c)
	local view = views[model]
	if not view then
		return
	end
	if kind == "State" then
		local drifting, level = a, b
		view.Visual:SetDriftLevel(drifting and level or 0)
		view.Audio:SetDriftLevel(drifting and level or 0)
		view.Drifting = drifting
		view.Visual.Drifting = drifting
		return
	end
	view.Visual:OnEvent(kind, a, b, c)
	view.Audio:OnEvent(kind, a, b, c)
	if own and own.Model == model then
		local impact = (kind == "Land" and a) or (kind == "Bump" and b) or (kind == "WallHit" and c) or 40
		local tr = TRAUMA[kind]
		if tr then
			local k = math.clamp((tonumber(impact) or 40) / 60, 0.3, 1.2)
			if kind == "Land" and (tonumber(impact) or 0) < Config.LandImpactMin then
				k = 0.2
			end
			KartCamera.AddTrauma(tr * k)
		end
		-- relay to the server so other clients see/hear it and the model attributes update
		if kind ~= "State" then
			KartFx:FireServer(kind, a, b, c)
		end
	end
end

local function attach(model: Model)
	if views[model] or not model:IsA("Model") then
		return
	end
	local chassis = model:WaitForChild("Chassis", 10)
	if not chassis then
		return
	end
	local isOwn = model.Name == tostring(player.UserId)
	views[model] = { Visual = KartVisual.new(model), Audio = KartAudio.new(model, isOwn), Drifting = false }
	if isOwn then
		local ctrl
		ctrl = KartController.new(model, function(kind, ...)
			if kind == "State" then
				local drifting, level, boosting = ...
				KartState:FireServer(drifting, level, boosting)
			end
			onKartEvent(model, kind, ...)
		end)
		own = { Model = model, Ctrl = ctrl }
		KartCamera.Follow(model, ctrl)
	else
		local function syncDrift()
			local lvl = model:GetAttribute("DriftLevel") or 0
			onKartEvent(model, "State", model:GetAttribute("Drifting") == true or lvl > 0, lvl, model:GetAttribute("Boosting"))
		end
		model:GetAttributeChangedSignal("DriftLevel"):Connect(syncDrift)
		model:GetAttributeChangedSignal("Drifting"):Connect(syncDrift)
	end
end

local function detach(model: Model)
	local view = views[model]
	if view then
		view.Audio:Destroy()
		view.Visual:Destroy()
		views[model] = nil
	end
	if own and own.Model == model then
		own.Ctrl:Destroy()
		own = nil
		KartCamera.Follow(nil)
	end
end

kartsFolder.ChildAdded:Connect(function(m)
	task.spawn(attach, m)
end)
kartsFolder.ChildRemoved:Connect(detach)
for _, m in kartsFolder:GetChildren() do
	task.spawn(attach, m)
end

KartFx.OnClientEvent:Connect(function(model, kind, a, b, c)
	if typeof(model) == "Instance" and not (own and own.Model == model) then
		onKartEvent(model, kind, a, b, c)
	end
end)

KartCommand.OnClientEvent:Connect(function(cmd, ...)
	if own and (cmd == "SpinOut" or cmd == "ResetTo") then -- v3: no "Boost" command
		own.Ctrl[cmd](own.Ctrl, ...)
	end
end)

KartInput.Start()
KartCamera.Start()

RunService.PreSimulation:Connect(function(dt)
	if own then
		local thr, steer, drift = KartInput.Get()
		own.Ctrl.Frozen = own.Model:GetAttribute("Frozen") == true
		own.Ctrl:SetInput(thr, steer, drift)
		own.Ctrl:Step(dt)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	for model, view in views do
		local isOwn = own and own.Model == model
		local ctrl = isOwn and own.Ctrl or nil
		view.Visual:Update(dt, ctrl)
		local thr = ctrl and ctrl.Throttle or 0.6
		local grounded = (ctrl == nil) or ctrl.Grounded
		view.Audio:Update(dt, thr, view.Drifting, grounded)
	end
end)

-- Dev hook for tests/agents (_G only in Studio): _G.KartDev.Own() → controller
if RunService:IsStudio() then
	_G.KartDev = {
		Own = function()
			return own and own.Ctrl
		end,
		Input = KartInput,
		Camera = KartCamera,
	}
end
