--!strict
-- Общее состояние ядра паркура и помощники, которыми пользуются модули состояний.
-- Состояние живёт в одной записи MotorData (один источник правды), модули состояний — функции над ней.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local ParkourMath = require(script.Parent.ParkourMath)
local ParkourProbe = require(script.Parent.ParkourProbe)
local Types = require(script.Parent.ParkourTypes)

type MoveState = Types.MoveState
type MoveInput = Types.MoveInput

export type Traverse = {
	kind: "Vault" | "Climb",
	p0: Vector3,
	control: Vector3,
	p2: Vector3,
	t: number,
	duration: number,
	exitVelocity: Vector3,
	lastPos: Vector3,
}

-- Минимальный интерфейс Signal (sleitnick/signal), чтобы ядро не зависело от его типов.
export type SignalLike = { Fire: (self: any, ...any) -> () }

export type MotorData = {
	body: Types.Body,
	probe: ParkourProbe.Probe,
	input: MoveInput,
	state: MoveState,
	stateTime: number,
	now: number,
	planar: Vector3, -- горизонтальная скорость, которую ведём сами (импульс)
	blockedFor: number, -- с подряд, сколько импульс выше бега упирается (OverspeedClampDelay)

	prevJump: boolean,
	prevSlide: boolean,
	jumpAt: number, -- время последнего нажатия (буфер)
	slideAt: number,

	groundedAt: number,
	landedAt: number, -- время последнего приземления из полёта (окно бхопа)
	lostGroundAt: number, -- когда Humanoid перестал считать себя на полу (NEVER — на полу)
	groundNormal: Vector3,
	groundIgnoreUntil: number, -- сразу после прыжка пол не считается
	jumpedSinceGround: boolean,
	fallSpeed: number, -- макс. скорость падения за полёт (для приземления)

	slideDir: Vector3,
	slideSpeed: number,
	slideBoostAt: number,
	slideEndAt: number,

	wallNormal: Vector3,
	wallSide: number,
	wallAlong: Vector3,
	wallSpeed: number,
	wallVy: number,
	wallsThisAir: number,
	lastWallNormal: Vector3?,
	wallEndAt: number,

	trav: Traverse?,
	travEndAt: number,

	stateChanged: SignalLike,
	jumped: SignalLike,
	landed: SignalLike,
}

local MotorCore = {}

local UP = Vector3.yAxis
local NEVER = -math.huge
MotorCore.NEVER = NEVER
MotorCore.JUMP_GROUND_IGNORE = 0.12 -- с: после отрыва пол не считается (Humanoid ещё «видит» его кадр-два)

MotorCore.flat = ParkourProbe.flat

function MotorCore.gravity(): number
	return workspace.Gravity
end

-- Отладка переходов: workspace-атрибут BA_MoveDebug = true (ставится руками/скриптом в Studio).
-- Читается только в момент перехода — в обычной игре стоимость ноль.
local DEBUG_ATTR = "BA_MoveDebug"
function MotorCore.debugOn(): boolean
	return workspace:GetAttribute(DEBUG_ATTR) == true
end

-- Studio A/B замеров: workspace-атрибут BA_MoveLegacy = true возвращает поведение до movement_slowdown_fix
-- (хорда при повороте, без скольжения вдоль стен, мгновенная обрезка импульса). В опубликованной игре — всегда false.
local IS_STUDIO = game:GetService("RunService"):IsStudio()
function MotorCore.legacy(): boolean
	return IS_STUDIO and workspace:GetAttribute("BA_MoveLegacy") == true
end

function MotorCore.debugLog(m: MotorData, msg: string)
	if MotorCore.debugOn() then
		local p = m.body.root.Position
		print(string.format("[MoveDbg] t=%.2f %s pos=(%.1f,%.1f,%.1f) %s", m.now, m.body.character.Name, p.X, p.Y, p.Z, msg))
	end
end

-- reason — для лога переходов (что и почему переключило состояние).
function MotorCore.setState(m: MotorData, new: MoveState, reason: string?)
	if m.state == new then
		return
	end
	local old = m.state
	if MotorCore.debugOn() then
		MotorCore.debugLog(m, `{old}->{new} [{reason or "?"}]`)
	end
	m.state = new
	m.stateTime = 0
	m.stateChanged:Fire(new, old)
end

-- Направление ввода по горизонтали (единичное или ноль) и его сила 0..1.
function MotorCore.moveDir(m: MotorData): (Vector3, number)
	local mv = m.input.move
	local f = Vector3.new(mv.X, 0, mv.Z)
	local mag = math.min(f.Magnitude, 1)
	if mag < 0.05 then
		return Vector3.zero, 0
	end
	return f.Unit, mag
end

-- Куда «вперёд» для препятствий: ввод, иначе взгляд.
function MotorCore.forwardDir(m: MotorData): Vector3
	local dir = MotorCore.moveDir(m)
	if dir.Magnitude > 0 then
		return dir
	end
	return MotorCore.flat(m.input.look)
end

function MotorCore.horizontalSpeed(m: MotorData): number
	local v = m.body.root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

-- Humanoid ведёт горизонталь сам: скорость = WalkSpeed, направление = Move.
-- Так движение стабильно реплицируется и работает и у игрока, и у бота на сервере.
-- Свой персонаж на клиенте: направление ещё уходит в body.driveDir — его отдаёт движку стандартный ControlModule
-- вместо сырого WASD (MovementInput.setDriveSource). Без этого Player:Move ControlModule перебивал Humanoid:Move ядра
-- (замер movement_slowdown_fix: ядро задавало только WalkSpeed, бег шёл сырым вводом — в т.ч. «в стену», где залипал).
function MotorCore.driveHumanoid(m: MotorData, planar: Vector3)
	local h = m.body.humanoid
	local speed = planar.Magnitude
	if speed < 0.05 then
		h:Move(Vector3.zero, false)
		m.body.driveDir = Vector3.zero
		return
	end
	h.WalkSpeed = speed
	h:Move(planar / speed, false)
	m.body.driveDir = planar / speed
end

function MotorCore.setVelocity(m: MotorData, v: Vector3)
	m.body.root.AssemblyLinearVelocity = v
end

-- Humanoid на полу (его собственная машина состояний + материал пола).
function MotorCore.humanoidGrounded(m: MotorData): boolean
	if m.now < m.groundIgnoreUntil then
		return false
	end
	local h = m.body.humanoid
	if h.FloorMaterial == Enum.Material.Air then
		return false
	end
	local s = h:GetState()
	return s == Enum.HumanoidStateType.Running
		or s == Enum.HumanoidStateType.RunningNoPhysics
		or s == Enum.HumanoidStateType.Landed
		or s == Enum.HumanoidStateType.Climbing
end

function MotorCore.refreshGround(m: MotorData)
	local hit = m.probe:ground(m.body)
	m.groundNormal = if hit then hit.Normal else UP
end

function MotorCore.pressedJump(m: MotorData): boolean
	return ParkourMath.within(m.now, m.jumpAt, MovementConfig.JumpBuffer)
end

function MotorCore.consumeJump(m: MotorData)
	m.jumpAt = NEVER
end

function MotorCore.pressedSlide(m: MotorData): boolean
	return ParkourMath.within(m.now, m.slideAt, MovementConfig.Slide.BufferTime)
end

function MotorCore.consumeSlide(m: MotorData)
	m.slideAt = NEVER
end

-- Отрыв от земли/стены с заданной скоростью. kind уходит в сигнал Jumped.
function MotorCore.launch(m: MotorData, kind: string, planar: Vector3, vy: number)
	m.planar = planar
	m.groundIgnoreUntil = m.now + MotorCore.JUMP_GROUND_IGNORE
	m.jumpedSinceGround = true
	m.fallSpeed = 0
	MotorCore.setVelocity(m, Vector3.new(planar.X, vy, planar.Z))
	m.body.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	MotorCore.driveHumanoid(m, planar)
	MotorCore.setState(m, "Air", "jump:" .. kind)
	m.jumped:Fire(kind)
end

function MotorCore.jumpVelocity(scale: number?): number
	return ParkourMath.jumpVelocity(MovementConfig.JumpHeight * (scale or 1), MotorCore.gravity())
end

-- Уступ/препятствие по направлению forward, если ввод смотрит на него.
-- minHeight / climbMin — нижние пороги для этого вызова (nil — из MovementConfig: Vault.MinHeight / Climb.MinHeight).
function MotorCore.ledgeAhead(m: MotorData, maxHeight: number, minDot: number, minHeight: number?, climbMin: number?): Types.Ledge?
	local fwd = MotorCore.forwardDir(m)
	if fwd.Magnitude < 0.5 then
		return nil
	end
	local speed = m.planar.Magnitude
	local vault = MovementConfig.Vault
	local distance = m.body.rootHalf + vault.CheckBase + speed * vault.CheckPerSpeed
	local ledge = m.probe:ledge(m.body, fwd, distance, maxHeight, minHeight, climbMin)
	if ledge and fwd:Dot(ledge.forward) >= minDot then
		return ledge
	end
	return nil
end

-- Обнулить счётчики «полёта» при касании земли.
function MotorCore.touchGround(m: MotorData)
	m.groundedAt = m.now
	m.lostGroundAt = NEVER
	m.jumpedSinceGround = false
	m.wallsThisAir = 0
	m.lastWallNormal = nil
end

return MotorCore
