--!strict
-- Запуск «ощущения» (coder-feel): паркур, камера 1-го лица, вьюмодель, и их связь с боем.
-- Отдельный LocalScript, чтобы не править общий init.client.luau (запускается как потомок PlayerScripts).
-- Бой (coder-combat) подключается мягко: если CombatClient нет — камера/руки работают без него.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local clientRoot = script.Parent
local Logger = require(ReplicatedStorage.shared.util.Logger)
local SettingsManager = require(script.Parent.core.SettingsManager)
local MovementController = require(script.Parent.movement.MovementController)
local FirstPersonCamera = require(script.Parent.camera.FirstPersonCamera)
local CameraModelGuard = require(script.Parent.camera.CameraModelGuard)
local Viewmodel = require(script.Parent.viewmodel.Viewmodel)

local function loadCombat(): any
	local combat = clientRoot:FindFirstChild("combat")
	local module = combat and combat:FindFirstChild("CombatClient")
	if not module or not module:IsA("ModuleScript") then
		Logger.info("Feel", "CombatClient не найден — камера и руки без сигналов боя")
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok then
		Logger.warn("Feel", `CombatClient не загрузился: {result}`)
		return nil
	end
	return result
end

local CombatClient = loadCombat()

local function reloadTime(): number?
	local ok, cfg = pcall(function()
		return require(ReplicatedStorage.shared.config.CombatConfig) :: any
	end)
	return if ok and type(cfg) == "table" then cfg.ReloadTime else nil
end

-- До вьюмодели: её части у глаз не должны толкать своего персонажа (иначе он «сам подпрыгивает»).
CameraModelGuard.start()
MovementController.start()

FirstPersonCamera.start({
	getState = MovementController.getState,
	getVelocity = MovementController.getVelocity,
	getWallSide = MovementController.getWallSide,
	getAimAssistDelta = if CombatClient and CombatClient.getAimAssistDelta then CombatClient.getAimAssistDelta else nil,
	isReduceMotion = SettingsManager.isReduceMotion,
})

Viewmodel.start({
	getState = MovementController.getState,
	-- Сглаженная скорость камеры: руки не дрожат от неровных шагов физики (movement_v2).
	getVelocity = FirstPersonCamera.getSmoothVelocity,
	getWallSide = MovementController.getWallSide,
	getLookDelta = FirstPersonCamera.getLookDelta,
	getKnives = function(): (number, boolean)
		if CombatClient and CombatClient.getKnives then
			return CombatClient.getKnives()
		end
		local player = Players.LocalPlayer
		local n = player:GetAttribute("Knives")
		return if typeof(n) == "number" then n else 8, player:GetAttribute("Reloading") == true
	end,
	isReduceMotion = SettingsManager.isReduceMotion,
})

FirstPersonCamera.Updated:Connect(Viewmodel.update)

-- Движение → камера и руки.
MovementController.Landed:Connect(function(speed: number, hard: boolean)
	FirstPersonCamera.onLanded(speed, hard)
	Viewmodel.onLanded(speed)
end)
MovementController.Jumped:Connect(function(kind: string)
	FirstPersonCamera.onJumped(kind)
	Viewmodel.onJumped()
end)
MovementController.StateChanged:Connect(function(new: string, old: string)
	FirstPersonCamera.onStateChanged(new, old)
	Viewmodel.onStateChanged(new, old)
end)

-- Бой → руки и кик камеры (контракт: CombatClient.Thrown(hand, knivesLeft), ReloadStart).
if CombatClient then
	CombatClient.Thrown:Connect(function(hand: string)
		Viewmodel.play(if hand == "Left" then "throw_L" else "throw_R")
		FirstPersonCamera.kick(1, hand)
	end)
	CombatClient.ReloadStart:Connect(function()
		Viewmodel.play("reload", { duration = reloadTime() })
	end)
	if CombatClient.setHandPointProvider then
		CombatClient.setHandPointProvider(Viewmodel.getKnifePoint)
	end
end

Logger.info("Feel", "movement / camera / viewmodel started")
