--!strict
-- Паркур локального игрока: держит ParkourMotor текущего персонажа, кормит его вводом каждый
-- физический кадр, пересылает сигналы (стабильные между респаунами) камере, вьюмодели, ui, звуку.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ParkourMotor = require(ReplicatedStorage.shared.movement.ParkourMotor)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MovementInput = require(script.Parent.MovementInput)

type MoveState = ParkourMotor.MoveState

local MovementController = {}

MovementController.StateChanged = Signal.new() -- (new: MoveState, old: MoveState)
MovementController.Jumped = Signal.new() -- (kind: "Ground"|"Coyote"|"Slide"|"Wall"|"BHop")
MovementController.Landed = Signal.new() -- (fallSpeed: number, hard: boolean)
MovementController.CharacterReady = Signal.new() -- (character: Model)

local player = Players.LocalPlayer
local motor: ParkourMotor.ParkourMotor? = nil
local stepConn: RBXScriptConnection? = nil
local started = false

local function teardown()
	if stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
	if motor then
		motor:destroy()
		motor = nil
	end
end

local function onCharacter(character: Model)
	teardown()
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or not root or character ~= player.Character then
		Logger.warn("Movement", "персонаж без Humanoid/HumanoidRootPart — паркур не запущен")
		return
	end
	local m = ParkourMotor.new(character)
	if not m then
		return
	end
	motor = m
	m.StateChanged:Connect(function(new: MoveState, old: MoveState)
		MovementController.StateChanged:Fire(new, old)
	end)
	m.Jumped:Connect(function(kind: string)
		MovementController.Jumped:Fire(kind)
	end)
	m.Landed:Connect(function(speed: number, hard: boolean)
		MovementController.Landed:Fire(speed, hard)
	end)
	humanoid.Died:Once(teardown)

	-- PreSimulation: после ввода/камеры (RenderStep), до физики — скорость применяется в этом же кадре.
	stepConn = RunService.PreSimulation:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not motor or not camera then
			return
		end
		motor:step(dt, MovementInput.read(camera, humanoid))
	end)
	MovementController.CharacterReady:Fire(character)
end

function MovementController.start()
	if started then
		return
	end
	started = true
	MovementInput.start()
	MovementInput.setDriveSource(function(): Vector3?
		return if motor then motor:getDriveDir() else nil
	end)
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function(character)
		if motor and motor:getCharacter() == character then
			teardown()
		end
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

-- Чтение состояния (nil-безопасно: без персонажа — "Run", 0).
function MovementController.getState(): MoveState
	return if motor then motor:getState() else "Run"
end

function MovementController.getStateTime(): number
	return if motor then motor:getStateTime() else 0
end

function MovementController.getSpeed(): number
	return if motor then motor:getSpeed() else 0
end

function MovementController.getVelocity(): Vector3
	return if motor then motor:getVelocity() else Vector3.zero
end

function MovementController.getWallSide(): number
	return if motor then motor:getWallSide() else 0
end

function MovementController.getTraverseAlpha(): number
	return if motor then motor:getTraverseAlpha() else 0
end

function MovementController.getMotor(): ParkourMotor.ParkourMotor?
	return motor
end

-- Мобильные кнопки / меню (проброс в MovementInput, чтобы ui знал один модуль).
MovementController.setJump = MovementInput.setJump
MovementController.setSlide = MovementInput.setSlide
MovementController.setMoveOverride = MovementInput.setMoveOverride
MovementController.setInputEnabled = MovementInput.setEnabled
MovementController.setLookOverride = MovementInput.setLookOverride -- lobby_v3: корпус по ходу (камера 3-го лица)

return MovementController
