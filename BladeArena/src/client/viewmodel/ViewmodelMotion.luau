--!strict
-- Процедурная «жизнь» рук: покачивание при беге (bob), дыхание, инерция при повороте (sway),
-- отставание от скорости, реакция на прыжок/приземление, позы слайда/стены/прицела.
-- Всё в «единицах рук» относительно якоря; не зависит от FPS (угловая скорость, а не дельта кадра).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Spring = require(script.Parent.Parent.camera.Spring)

export type Input = {
	dt: number,
	camera: CFrame,
	state: string,
	velocity: Vector3,
	wallSide: number,
	aiming: boolean,
	yawRate: number, -- рад/с
	pitchRate: number,
	reduceMotion: boolean,
}

local VM = CameraConfig.Viewmodel
local TWO_PI = 2 * math.pi

local ViewmodelMotion = {}

local sway = Spring.new(VM.SwaySpring) -- X: pitch, Y: yaw (град)
local swayPos = Spring.new(VM.SwaySpring)
local move = Spring.new(VM.MoveSpring) -- смещение, единицы
local posePos = Spring.new(VM.PoseSpring)
local poseRot = Spring.new(VM.PoseSpring)
local bobPhase = 0
local bobAmp = 0
local clock = 0

local function poseFor(state: string, wallSide: number, aiming: boolean): (Vector3, Vector3)
	if state == "Slide" then
		return VM.SlidePose.Offset, VM.SlidePose.RotDeg
	elseif state == "WallRun" then
		local r = VM.WallRunPose.RotDeg
		return VM.WallRunPose.Offset, Vector3.new(r.X, r.Y, r.Z * wallSide)
	elseif aiming then
		return VM.AimPose.Offset, VM.AimPose.RotDeg
	end
	return Vector3.zero, Vector3.zero
end

local function bob(input: Input, planarSpeed: number): (Vector3, number)
	local grounded = input.state == "Run"
	local target = if grounded then math.clamp(planarSpeed / MovementConfig.RunSpeed, 0, 1.25) else 0
	-- Амплитуда плавно догоняет цель: прыжок не «обрывает» покачивание.
	bobAmp += (target - bobAmp) * math.min(1, input.dt * 10)
	local rate = math.max(planarSpeed / MovementConfig.RunSpeed, 0.2)
	bobPhase = (bobPhase + input.dt * VM.BobFreq * TWO_PI * rate) % (TWO_PI * 2)
	local amp = bobAmp * (if input.aiming then 0.35 else 1)
	local x = math.sin(bobPhase) * VM.BobX * amp
	local y = math.sin(bobPhase * 2) * VM.BobY * amp
	local breath = math.sin(clock * TWO_PI * VM.IdleBreathFreq) * VM.IdleBreath * (1 - math.min(bobAmp, 1))
	return Vector3.new(x, y + breath, 0), math.sin(bobPhase) * VM.BobRollDeg * amp
end

function ViewmodelMotion.update(input: Input): CFrame
	local dt = input.dt
	clock += dt
	local scale = if input.reduceMotion then CameraConfig.ReduceMotionScale else 1

	-- Инерция поворота: руки отстают от взгляда (в градусах на 1/60 с, чтобы не зависеть от FPS).
	local yawDegPerFrame = math.deg(input.yawRate) / 60
	local pitchDegPerFrame = math.deg(input.pitchRate) / 60
	local maxSway = VM.SwayMaxDeg
	sway.target = Vector3.new(
		math.clamp(-pitchDegPerFrame * VM.SwayRotPerDeg * 10, -maxSway, maxSway),
		math.clamp(-yawDegPerFrame * VM.SwayRotPerDeg * 10, -maxSway, maxSway),
		0
	)
	swayPos.target = Vector3.new(yawDegPerFrame * VM.SwayPerDeg, -pitchDegPerFrame * VM.SwayPerDeg, 0)
	local swayRot = sway:step(dt)
	local swayOffset = swayPos:step(dt)

	-- Отставание от скорости (в осях камеры).
	local vLocal = input.camera:VectorToObjectSpace(input.velocity)
	move.target = Vector3.new(
		-vLocal.X * VM.MoveLag,
		math.clamp(-vLocal.Y * VM.VerticalLag, -VM.VerticalLagMax, VM.VerticalLagMax),
		-vLocal.Z * VM.MoveLag * 0.5
	)
	local lag = move:step(dt)

	local poseOffset, poseRotDeg = poseFor(input.state, input.wallSide, input.aiming)
	posePos.target = poseOffset
	poseRot.target = poseRotDeg
	local pPos = posePos:step(dt)
	local pRot = poseRot:step(dt)

	local planar = Vector3.new(input.velocity.X, 0, input.velocity.Z).Magnitude
	local bobOffset, bobRoll = bob(input, planar)

	local pos = (swayOffset + lag + bobOffset) * scale + pPos
	local rotDeg = (Vector3.new(swayRot.X, swayRot.Y, bobRoll)) * scale + pRot
	return CFrame.new(pos) * CFrame.Angles(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z))
end

-- Толчки событий движения.
function ViewmodelMotion.onLanded(fallSpeed: number)
	local omega = TWO_PI * VM.MoveSpring.Freq
	local drop = math.min(VM.LandKickMax, fallSpeed * VM.LandKick)
	move:impulse(Vector3.new(0, -drop * omega, 0))
end

function ViewmodelMotion.onJumped()
	local omega = TWO_PI * VM.MoveSpring.Freq
	move:impulse(Vector3.new(0, -VM.JumpKick * omega, 0))
end

-- Фаза и сила покачивания (для синхрона циклов ходьбы/бега рук, ViewmodelAnimator).
function ViewmodelMotion.getBob(): (number, number)
	return bobPhase, bobAmp
end

function ViewmodelMotion.reset()
	for _, s in { sway, swayPos, move, posePos, poseRot } do
		s:reset()
	end
	bobPhase, bobAmp = 0, 0
end

return ViewmodelMotion
