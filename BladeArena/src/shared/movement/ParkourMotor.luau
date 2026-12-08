--!strict
-- Ядро паркура для ОДНОГО персонажа (игрок на клиенте или бот на сервере).
-- Ввод — MoveInput (намерения), выход — движение Humanoid/корня, атрибуты MoveState/Speed/WallSide и сигналы.
--
--   local motor = ParkourMotor.new(character)
--   RunService.PreSimulation:Connect(function(dt) motor:step(dt, input) end)
--   motor.StateChanged:Connect(function(new, old) ... end)
--   motor:destroy()
--
-- Состояния: Run, Air, Slide, WallRun, Vault, Climb. Логика каждого — в своём модуле.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Signal = require(ReplicatedStorage.Packages.Signal)
local LocomotionState = require(script.Parent.LocomotionState)
local MotorCore = require(script.Parent.MotorCore)
local ParkourMath = require(script.Parent.ParkourMath)
local ParkourProbe = require(script.Parent.ParkourProbe)
local SlideState = require(script.Parent.SlideState)
local TraverseState = require(script.Parent.TraverseState)
local Types = require(script.Parent.ParkourTypes)
local WallRunState = require(script.Parent.WallRunState)
local WallSlide = require(script.Parent.WallSlide)

export type MoveState = Types.MoveState
export type MoveInput = Types.MoveInput

local ATTR = MovementConfig.Attributes
local NEVER = MotorCore.NEVER
local FACE_EPS = math.rad(0.15)

local ParkourMotor = {}
ParkourMotor.__index = ParkourMotor

export type Options = {
	writeAttributes: boolean?, -- false — не писать атрибуты (например, чужой клиент-предсказатель)
}

type Saved = {
	jumping: boolean,
	climbing: boolean,
	autoRotate: boolean,
	autoJump: boolean,
	walkSpeed: number,
}

export type ParkourMotor = typeof(setmetatable(
	{} :: {
		data: MotorCore.MotorData,
		StateChanged: any, -- Signal<(new: MoveState, old: MoveState)>
		Jumped: any, -- Signal<(kind: "Ground"|"Coyote"|"Slide"|"Wall"|"BHop")>
		Landed: any, -- Signal<(fallSpeed: number, hard: boolean)>
		_saved: Saved,
		_writeAttributes: boolean,
		_lastSpeedAttr: number,
		_lastSide: number,
		_destroyed: boolean,
	},
	ParkourMotor
))

local function emptyInput(): MoveInput
	return { move = Vector3.zero, look = Vector3.new(0, 0, -1), jump = false, slide = false }
end

local function makeBody(character: Model): Types.Body?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end
	return {
		character = character,
		humanoid = humanoid,
		root = root,
		rootHalf = root.Size.Y / 2,
		hip = humanoid.HipHeight,
		driveDir = Vector3.zero,
	}
end

-- nil, если у модели нет Humanoid/HumanoidRootPart.
function ParkourMotor.new(character: Model, options: Options?): ParkourMotor?
	local body = makeBody(character)
	if not body then
		warn(`[Movement] ParkourMotor.new: у {character:GetFullName()} нет Humanoid/HumanoidRootPart`)
		return nil
	end
	local h = body.humanoid
	local stateChanged: any, jumped: any, landed: any = Signal.new(), Signal.new(), Signal.new()
	local data: MotorCore.MotorData = {
		body = body,
		probe = ParkourProbe.new(character),
		input = emptyInput(),
		state = "Run",
		stateTime = 0,
		now = 0,
		planar = Vector3.zero,
		blockedFor = 0,
		prevJump = false,
		prevSlide = false,
		jumpAt = NEVER,
		slideAt = NEVER,
		groundedAt = 0,
		landedAt = NEVER,
		lostGroundAt = NEVER,
		groundNormal = Vector3.yAxis,
		groundIgnoreUntil = 0,
		jumpedSinceGround = false,
		fallSpeed = 0,
		slideDir = Vector3.new(0, 0, -1),
		slideSpeed = 0,
		slideBoostAt = NEVER,
		slideEndAt = NEVER,
		wallNormal = Vector3.xAxis,
		wallSide = 0,
		wallAlong = Vector3.zAxis,
		wallSpeed = 0,
		wallVy = 0,
		wallsThisAir = 0,
		lastWallNormal = nil,
		wallEndAt = NEVER,
		trav = nil,
		travEndAt = NEVER,
		stateChanged = stateChanged,
		jumped = jumped,
		landed = landed,
	}
	local self: ParkourMotor = setmetatable({
		data = data,
		StateChanged = stateChanged,
		Jumped = jumped,
		Landed = landed,
		_saved = {
			jumping = h:GetStateEnabled(Enum.HumanoidStateType.Jumping),
			climbing = h:GetStateEnabled(Enum.HumanoidStateType.Climbing),
			autoRotate = h.AutoRotate,
			autoJump = h.AutoJumpEnabled,
			walkSpeed = h.WalkSpeed,
		},
		_writeAttributes = not (options and options.writeAttributes == false),
		_lastSpeedAttr = -1,
		_lastSide = 0,
		_destroyed = false,
	}, ParkourMotor) :: any

	-- Прыжок, поворот и лестницы ведёт ядро, а не Humanoid.
	h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	if MovementConfig.DisableHumanoidClimbing then
		h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	end
	h.AutoRotate = false
	h.AutoJumpEnabled = false
	h.WalkSpeed = MovementConfig.RunSpeed
	WallSlide.applyBodyFriction(character)
	self:_writeState()
	return self
end

-- Поворот корпуса по взгляду (1-е лицо: тело смотрит туда же, куда камера; бот — куда целится).
local function faceLook(m: MotorCore.MotorData)
	local look = MotorCore.flat(m.input.look)
	if look.Magnitude < 0.5 then
		return
	end
	local root = m.body.root
	local current = MotorCore.flat(root.CFrame.LookVector)
	if current.Magnitude > 0.5 and math.acos(math.clamp(current:Dot(look), -1, 1)) < FACE_EPS then
		return
	end
	local pos = root.Position
	root.CFrame = CFrame.lookAt(pos, pos + look)
	root.AssemblyAngularVelocity = Vector3.zero
end

local function readEdges(m: MotorCore.MotorData, input: MoveInput)
	if input.jump and not m.prevJump then
		m.jumpAt = m.now
	end
	if input.slide and not m.prevSlide then
		m.slideAt = m.now
	end
	m.prevJump = input.jump
	m.prevSlide = input.slide
end

function ParkourMotor.step(self: ParkourMotor, dt: number, input: MoveInput)
	if self._destroyed then
		return
	end
	local m = self.data
	local h = m.body.humanoid
	if h.Health <= 0 or not m.body.root.Parent then
		return
	end
	dt = math.clamp(dt, 0, MovementConfig.MaxStepDt)
	m.now += dt
	m.stateTime += dt
	m.input = input
	readEdges(m, input)

	local state = m.state
	if state == "Run" then
		LocomotionState.run(m, dt)
	elseif state == "Air" then
		LocomotionState.air(m, dt)
	elseif state == "Slide" then
		if SlideState.step(m, dt) then
			LocomotionState.tryAutoVault(m, true) -- слайд → перелаз
		end
	elseif state == "WallRun" then
		WallRunState.step(m, dt)
	else
		TraverseState.step(m, dt)
	end

	if m.state ~= "Vault" and m.state ~= "Climb" then
		faceLook(m)
	end
	self:_writeState()
end

function ParkourMotor._writeState(self: ParkourMotor)
	if not self._writeAttributes then
		return
	end
	local m = self.data
	local char = m.body.character
	if char:GetAttribute(ATTR.MoveState) ~= m.state then
		char:SetAttribute(ATTR.MoveState, m.state)
	end
	local speed = ParkourMath.quantize(MotorCore.horizontalSpeed(m), MovementConfig.SpeedAttributeStep)
	if speed ~= self._lastSpeedAttr then
		self._lastSpeedAttr = speed
		char:SetAttribute(ATTR.Speed, speed)
	end
	local side = if m.state == "WallRun" then m.wallSide else 0
	if side ~= self._lastSide then
		self._lastSide = side
		char:SetAttribute(ATTR.WallSide, side)
	end
end

-- Направление привода Humanoid в последнем шаге (для ControlModule, см. MovementInput.setDriveSource).
function ParkourMotor.getDriveDir(self: ParkourMotor): Vector3
	return self.data.body.driveDir
end

-- Чтение для камеры / вьюмодели / ИИ ботов.
function ParkourMotor.getState(self: ParkourMotor): MoveState
	return self.data.state
end

function ParkourMotor.getStateTime(self: ParkourMotor): number
	return self.data.stateTime
end

function ParkourMotor.getSpeed(self: ParkourMotor): number
	return MotorCore.horizontalSpeed(self.data)
end

function ParkourMotor.getVelocity(self: ParkourMotor): Vector3
	return self.data.body.root.AssemblyLinearVelocity
end

-- -1 стена слева, 1 справа, 0 — не бежим по стене.
function ParkourMotor.getWallSide(self: ParkourMotor): number
	return if self.data.state == "WallRun" then self.data.wallSide else 0
end

-- Доля прошедшего перелаза/подъёма 0..1 (для анимаций), 0 вне их.
function ParkourMotor.getTraverseAlpha(self: ParkourMotor): number
	local trav = self.data.trav
	return if trav then trav.t else 0
end

function ParkourMotor.getCharacter(self: ParkourMotor): Model
	return self.data.body.character
end

-- Сброс импульса (респаун, телепорт спавна).
function ParkourMotor.reset(self: ParkourMotor)
	local m = self.data
	if m.state == "Slide" then
		SlideState.abort(m)
	end
	TraverseState.abort(m)
	m.planar = Vector3.zero
	m.jumpAt, m.slideAt = NEVER, NEVER
	MotorCore.touchGround(m)
	MotorCore.setState(m, "Run", "reset")
end

function ParkourMotor.destroy(self: ParkourMotor)
	if self._destroyed then
		return
	end
	self._destroyed = true
	local m = self.data
	if m.state == "Slide" then
		SlideState.abort(m)
	end
	TraverseState.abort(m)
	local h = m.body.humanoid
	if h.Parent then
		h:SetStateEnabled(Enum.HumanoidStateType.Jumping, self._saved.jumping)
		h:SetStateEnabled(Enum.HumanoidStateType.Climbing, self._saved.climbing)
		h.AutoRotate = self._saved.autoRotate
		h.AutoJumpEnabled = self._saved.autoJump
		h.WalkSpeed = self._saved.walkSpeed
	end
	self.StateChanged:DisconnectAll()
	self.Jumped:DisconnectAll()
	self.Landed:DisconnectAll()
end

return ParkourMotor
