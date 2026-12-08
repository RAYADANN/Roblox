--!strict
-- Перелаз (Vault) и подъём (Climb): корень ведётся по кривой Безье, путь заранее проверен ParkourProbe.
-- Humanoid на это время в Physics (не борется с нами); на выходе — импульс вперёд и Freefall → приземление.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local MotorCore = require(script.Parent.MotorCore)
local ParkourMath = require(script.Parent.ParkourMath)
local ParkourProbe = require(script.Parent.ParkourProbe)
local Types = require(script.Parent.ParkourTypes)

type MotorData = MotorCore.MotorData
type Ledge = Types.Ledge

local VAULT = MovementConfig.Vault
local CLIMB = MovementConfig.Climb
local FACE_INSET = 0.35

local TraverseState = {}

local function bezier3(a: Vector3, c: Vector3, b: Vector3, t: number): Vector3
	local u = 1 - t
	return a * (u * u) + c * (2 * u * t) + b * (t * t)
end

local function overPoint(ledge: Ledge): Vector3
	local face = Vector3.new(ledge.facePoint.X, 0, ledge.facePoint.Z)
	return face + ledge.forward * FACE_INSET
end

local function planVault(m: MotorData, ledge: Ledge): MotorCore.Traverse
	local body = m.body
	local stand = ParkourProbe.standOffset(body)
	local p0 = body.root.Position
	local depth = if ledge.depth == math.huge then 0 else ledge.depth
	local over = overPoint(ledge) + ledge.forward * (depth * 0.5)
	local apexY = ledge.topY + body.rootHalf + VAULT.ApexClearance
	local land = over + ledge.forward * (depth * 0.5 + 1.6)
	local landY = if ledge.landY then ledge.landY + stand else math.min(p0.Y, apexY)
	local p2 = Vector3.new(land.X, landY, land.Z)
	local apex = Vector3.new(over.X, apexY, over.Z)
	-- Контроль так, чтобы середина кривой прошла через вершину над препятствием.
	local control = apex * 2 - (p0 + p2) * 0.5
	local speed = math.max(m.planar.Magnitude, MotorCore.horizontalSpeed(m))
	local exitSpeed = math.max(VAULT.ExitSpeedMin, speed * VAULT.SpeedBoost)
	return {
		kind = "Vault",
		p0 = p0,
		control = control,
		p2 = p2,
		t = 0,
		duration = ParkourMath.scaledDuration(VAULT.Duration, VAULT.MinDuration, MovementConfig.RunSpeed / math.max(speed, 1)),
		exitVelocity = ledge.forward * exitSpeed,
		lastPos = p0,
	}
end

local function planClimb(m: MotorData, ledge: Ledge): MotorCore.Traverse
	local body = m.body
	local stand = ParkourProbe.standOffset(body)
	local p0 = body.root.Position
	local onTop = overPoint(ledge) + ledge.forward * CLIMB.ForwardOnTop
	local p2 = Vector3.new(onTop.X, ledge.topY + stand, onTop.Z)
	-- Сначала вверх у стены, потом вперёд: контроль над стартом на уровне чуть выше финиша.
	local control = Vector3.new(p0.X, p2.Y + 0.6, p0.Z) + ledge.forward * 0.3
	local ratio = math.max(ledge.height, 0) / CLIMB.MaxHeight
	return {
		kind = "Climb",
		p0 = p0,
		control = control,
		p2 = p2,
		t = 0,
		duration = ParkourMath.scaledDuration(CLIMB.Duration, CLIMB.MinDuration, ratio),
		exitVelocity = ledge.forward * CLIMB.ExitSpeed,
		lastPos = p0,
	}
end

function TraverseState.canStart(m: MotorData): boolean
	return m.now - m.travEndAt >= CLIMB.Cooldown
end

function TraverseState.enter(m: MotorData, ledge: Ledge)
	local trav = if ledge.kind == "Vault" then planVault(m, ledge) else planClimb(m, ledge)
	m.trav = trav
	MotorCore.consumeJump(m)
	m.body.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	m.body.humanoid:Move(Vector3.zero, false)
	MotorCore.setState(m, trav.kind, `{trav.kind}:{ledge.instance.Name} h={string.format("%.1f", ledge.height)} d={if ledge.depth == math.huge then "inf" else string.format("%.1f", ledge.depth)}`)
end

local function ease(trav: MotorCore.Traverse, t: number): number
	if trav.kind == "Climb" then
		return ParkourMath.easeInOutSine(t)
	end
	-- Перелаз: быстрый вход, мягкий выход — «перемахнул».
	return ParkourMath.easeOutQuad(t)
end

-- Поворот корпуса по взгляду (горизонтально).
local function yawFrame(m: MotorData, pos: Vector3, fallback: Vector3): CFrame
	local look = MotorCore.flat(m.input.look)
	if look.Magnitude < 0.5 then
		look = fallback
	end
	return CFrame.lookAt(pos, pos + look)
end

-- true — движение по кривой продолжается.
function TraverseState.step(m: MotorData, dt: number): boolean
	local trav = m.trav
	if not trav then
		MotorCore.setState(m, "Air", "trav:none")
		return false
	end
	trav.t = math.min(1, trav.t + dt / trav.duration)
	local pos = bezier3(trav.p0, trav.control, trav.p2, ease(trav, trav.t))
	local root = m.body.root
	root.CFrame = yawFrame(m, pos, MotorCore.flat(trav.exitVelocity))
	root.AssemblyAngularVelocity = Vector3.zero
	-- Скорость = производная пути: чужие клиенты интерполируют плавно.
	root.AssemblyLinearVelocity = if dt > 0 then (pos - trav.lastPos) / dt else Vector3.zero
	trav.lastPos = pos

	if trav.t < 1 then
		return true
	end
	m.trav = nil
	m.travEndAt = m.now
	m.planar = Vector3.new(trav.exitVelocity.X, 0, trav.exitVelocity.Z)
	MotorCore.setVelocity(m, m.planar)
	m.groundIgnoreUntil = m.now -- сразу можно приземлиться
	m.fallSpeed = 0
	m.body.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	MotorCore.driveHumanoid(m, m.planar)
	MotorCore.setState(m, "Air", "trav:done")
	return false
end

-- Прервать (смерть/уничтожение): вернуть Humanoid к обычной физике.
function TraverseState.abort(m: MotorData)
	if m.trav then
		m.trav = nil
		m.travEndAt = m.now
		local h = m.body.humanoid
		if h.Health > 0 and h.Parent then -- мёртвого не «оживляем» сменой состояния
			h:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end
end

return TraverseState
