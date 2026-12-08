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
-- network: Zap (net.zap → src/client/net/NetClient.luau)
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
require(script.Parent:WaitForChild("PlayerState")) -- listens to PlayerDataSync from the first frame (UI reads it)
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
		if kind == "Fell" then
			Net.KartFell.Fire() -- Reliable: the server counts the fall
		elseif kind == "Land" then
			Net.KartFx.Fire({ kind = "Land", impact = tonumber(a) })
		elseif kind == "WallHit" then
			Net.KartFx.Fire({ kind = "WallHit", pos = typeof(a) == "Vector3" and a or nil,
				normal = typeof(b) == "Vector3" and b or nil, impact = tonumber(c) })
		elseif kind == "Bump" then
			Net.KartFx.Fire({ kind = "Bump", pos = typeof(a) == "Vector3" and a or nil, impact = tonumber(b) })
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
	-- coder 06.11: the server swapped the car look (KartService.SetCar on respawn after inventory Equip) → new wheels
	model:GetAttributeChangedSignal("Car"):Connect(function()
		task.spawn(function()
			model:WaitForChild("Visual", 3)
			local view = views[model]
			if view and model.Parent and model:FindFirstChild("Visual") then
				view.Visual:Destroy()
				view.Visual = KartVisual.new(model)
				view.Visual.Drifting = view.Drifting
			end
		end)
	end)
	if isOwn then
		local ctrl
		ctrl = KartController.new(model, function(kind, ...)
			if kind == "State" then
				local drifting, level, boosting = ...
				Net.KartState.Fire({ drifting = drifting == true, level = math.clamp(math.floor(tonumber(level) or 0), 0, 3),
					boosting = boosting == true })
			end
			onKartEvent(model, kind, ...)
		end)
		own = { Model = model, Ctrl = ctrl }
		KartInput.SetWalking(false) -- flow 07.11: driving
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
		KartInput.SetWalking(true) -- flow 07.11: back on foot (lobby island)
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

-- Zap struct → the old positional (kind, a, b, c): Land(impact), WallHit(pos, normal, impact), Bump(pos, impact), Fell
Net.KartFxOut.On(function(v)
	local model = v.kart
	if not model or (own and own.Model == model) then
		return
	end
	if v.kind == "Land" then
		onKartEvent(model, "Land", v.impact)
	elseif v.kind == "WallHit" then
		onKartEvent(model, "WallHit", v.pos, v.normal, v.impact)
	elseif v.kind == "Bump" then
		onKartEvent(model, "Bump", v.pos, v.impact)
	else
		onKartEvent(model, v.kind)
	end
end)

Net.KartCommand.On(function(v)
	if not own then
		return
	end
	if v.cmd == "SpinOut" then -- v3: no "Boost" command
		own.Ctrl:SpinOut(v.seconds)
	elseif v.cmd == "ResetTo" and v.cframe then
		own.Ctrl:ResetTo(v.cframe)
	end
end)

KartInput.Start()
KartCamera.Start()
if not own then
	KartInput.SetWalking(true) -- flow 07.11: players start in the lobby on foot
end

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
