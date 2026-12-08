--!strict
-- Слайд: разгон на входе, трение, склон, ограниченный руль, низкий профиль.
-- Выходы: прыжок (слайд-прыжок с импульсом), перелаз (авто), конец скорости/времени, обрыв → Air.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local MotorCore = require(script.Parent.MotorCore)
local ParkourMath = require(script.Parent.ParkourMath)

type MotorData = MotorCore.MotorData

local CFG = MovementConfig.Slide
local DOWNHILL_KEEP = 0.08 -- sin уклона: на таком спуске слайд не кончается по времени

local SlideState = {}

local originalHip: { [Humanoid]: number } = {}

local function setLowProfile(m: MotorData, on: boolean)
	if CFG.HipDrop <= 0 then
		return
	end
	local h = m.body.humanoid
	if on then
		originalHip[h] = h.HipHeight
		h.HipHeight = math.max(0.1, h.HipHeight - CFG.HipDrop)
	elseif originalHip[h] then
		h.HipHeight = originalHip[h]
		originalHip[h] = nil
	end
end

function SlideState.canStart(m: MotorData): boolean
	if m.now - m.slideEndAt < CFG.Cooldown then
		return false
	end
	return math.max(m.planar.Magnitude, MotorCore.horizontalSpeed(m)) >= CFG.MinStartSpeed
end

function SlideState.enter(m: MotorData)
	local speed = math.max(m.planar.Magnitude, MotorCore.horizontalSpeed(m))
	local dir = if m.planar.Magnitude > 0.1 then m.planar.Unit else MotorCore.forwardDir(m)
	local boostReady = m.now - m.slideBoostAt >= CFG.BoostCooldown
	if boostReady then
		m.slideBoostAt = m.now
	end
	m.slideDir = dir
	m.slideSpeed = ParkourMath.slideEntrySpeed(speed, CFG.EntryBoost, boostReady, CFG.MaxSpeed)
	MotorCore.consumeSlide(m)
	setLowProfile(m, true)
	MotorCore.setState(m, "Slide", "slide:input")
end

local function exit(m: MotorData)
	m.slideEndAt = m.now
	m.planar = m.slideDir * m.slideSpeed
	setLowProfile(m, false)
end

-- Склон вдоль направления: > 0 — под горку.
local function slopeSin(m: MotorData): number
	local n = m.groundNormal
	return m.slideDir:Dot(Vector3.new(n.X, 0, n.Z))
end

local function steer(m: MotorData, dt: number)
	local input = MotorCore.moveDir(m)
	if input.Magnitude == 0 or input:Dot(m.slideDir) < -0.2 then
		return -- назад слайд не разворачивается
	end
	local angle = math.acos(math.clamp(m.slideDir:Dot(input), -1, 1))
	if angle < 1e-3 then
		return
	end
	local maxStep = math.rad(CFG.SteerRateDeg) * dt
	local alpha = math.min(1, maxStep / angle)
	m.slideDir = m.slideDir:Lerp(input, alpha).Unit
end

-- Возвращает true, если слайд продолжается (состояние не сменилось).
function SlideState.step(m: MotorData, dt: number): boolean
	local grounded = MotorCore.humanoidGrounded(m)
	if grounded then
		MotorCore.touchGround(m)
		MotorCore.refreshGround(m)
	end

	-- Слайд-прыжок: импульс сохраняется (слайд → стена → бросок).
	if MotorCore.pressedJump(m) and (grounded or m.now - m.groundedAt <= MovementConfig.CoyoteTime) then
		MotorCore.consumeJump(m)
		exit(m)
		local planar = m.slideDir * (m.slideSpeed + CFG.JumpBoost)
		MotorCore.launch(m, "Slide", planar, MotorCore.jumpVelocity(CFG.JumpHeightScale))
		return false
	end

	if not grounded and m.now - m.groundedAt > MovementConfig.CoyoteTime then
		exit(m)
		MotorCore.setState(m, "Air", "slide:offEdge") -- съехал с края: импульс уходит в полёт
		return false
	end

	steer(m, dt)
	local sinSlope = slopeSin(m)
	m.slideSpeed = ParkourMath.slideSpeed(
		m.slideSpeed,
		dt,
		CFG.Friction,
		sinSlope,
		CFG.SlopeAccel,
		MotorCore.gravity(),
		CFG.MaxSpeed
	)
	-- Упёрся в стену/препятствие — реальная скорость ниже: не копим «фантомный» импульс.
	local actual = MotorCore.horizontalSpeed(m)
	if m.stateTime > 0.1 and actual + MovementConfig.OverspeedSlack < m.slideSpeed then
		m.slideSpeed = actual + MovementConfig.OverspeedSlack
	end

	local timedOut = m.stateTime >= CFG.MaxDuration and sinSlope < DOWNHILL_KEEP
	local released = CFG.CancelOnRelease and not m.input.slide
	if m.slideSpeed <= CFG.EndSpeed or timedOut or released then
		exit(m)
		MotorCore.setState(m, "Run", "slide:end")
		return false
	end

	MotorCore.driveHumanoid(m, m.slideDir * m.slideSpeed)
	return true
end

-- Прервать слайд извне (перелаз, смерть).
function SlideState.abort(m: MotorData)
	exit(m)
end

return SlideState
