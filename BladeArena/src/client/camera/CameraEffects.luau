--!strict
-- Эффекты камеры поверх взгляда: толчок FOV, крен на стене, наклон и просадка в слайде,
-- просадка при приземлении, кик броска, тряска (trauma²). Только визуал — направление броска не меняет
-- заметно (кик ≈ 1°, возвращается за ~0,15 с).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local Spring = require(script.Parent.Spring)

export type Context = {
	state: string, -- MoveState
	speed: number, -- горизонтальная, studs/s
	strafe: number, -- -1..1: доля скорости вбок относительно взгляда
	wallSide: number,
	reduceMotion: boolean,
}

export type Output = {
	offset: Vector3, -- в осях камеры, studs
	rotation: CFrame, -- в осях камеры
	fovAdd: number, -- градусов
}

local CameraEffects = {}

local fov = Spring.new(CameraConfig.FovSpring)
local roll = Spring.new(CameraConfig.RollSpring)
local slideDrop = Spring.new(CameraConfig.SlideDropSpring)
local land = Spring.new(CameraConfig.LandSpring) -- X: просадка (studs), Y: кивок (град)
local kick = Spring.new(CameraConfig.KickSpring) -- X: pitch, Y: yaw, Z: roll (град)
local kickFov = Spring.new(CameraConfig.KickSpring)
local trauma = 0
local noiseT = 0

local function motionScale(reduce: boolean): number
	return if reduce then CameraConfig.ReduceMotionScale else 1
end

local function speedFov(speed: number): number
	local cfg = CameraConfig.SpeedFov
	local t = math.clamp((speed - cfg.StartSpeed) / math.max(cfg.FullSpeed - cfg.StartSpeed, 1e-3), 0, 1)
	return cfg.MaxAdd * t
end

local function targetRoll(ctx: Context): number
	if ctx.state == "WallRun" then
		-- Стена справа (side = 1) — камера кренится влево (от стены).
		return CameraConfig.WallRunRollDeg * ctx.wallSide
	elseif ctx.state == "Slide" then
		return CameraConfig.SlideRollDeg
	elseif ctx.state == "Run" then
		return -CameraConfig.StrafeRollDeg * ctx.strafe
	elseif ctx.state == "Air" then
		return -CameraConfig.StrafeRollDeg * CameraConfig.AirStrafeRollScale * ctx.strafe
	end
	return 0
end

function CameraEffects.update(dt: number, ctx: Context): Output
	local scale = motionScale(ctx.reduceMotion)

	local fovTarget = speedFov(ctx.speed)
	if ctx.state == "Slide" then
		fovTarget += CameraConfig.SlideFovAdd
	elseif ctx.state == "WallRun" then
		fovTarget += CameraConfig.WallRunFovAdd
	end
	fov.target = Vector3.new(fovTarget * scale, 0, 0)
	roll.target = Vector3.new(targetRoll(ctx) * scale, 0, 0)
	slideDrop.target = Vector3.new(if ctx.state == "Slide" then CameraConfig.SlideDrop else 0, 0, 0)

	local fovValue = fov:step(dt).X + kickFov:step(dt).X
	local rollDeg = roll:step(dt).X
	local drop = slideDrop:step(dt).X
	local landValue = land:step(dt)
	local kickValue = kick:step(dt)

	-- Тряска: сила = trauma², смещение из шума (не random) — плавно и без «дребезга».
	trauma = math.max(0, trauma - CameraConfig.Shake.Decay * dt)
	noiseT += dt
	local shake = trauma * trauma * scale
	local sf = CameraConfig.Shake.Freq
	local shakeRot = Vector3.new(
		math.noise(noiseT * sf, 1.3),
		math.noise(noiseT * sf, 7.1),
		math.noise(noiseT * sf, 13.7)
	) * (CameraConfig.Shake.MaxDeg * shake)
	local shakePos = Vector3.new(math.noise(noiseT * sf, 21.2), math.noise(noiseT * sf, 29.9), 0)
		* (CameraConfig.Shake.MaxOffset * shake)

	local pitch = landValue.Y + kickValue.X + shakeRot.X
	local yaw = kickValue.Y + shakeRot.Y
	local rollTotal = rollDeg + kickValue.Z + shakeRot.Z
	return {
		offset = Vector3.new(0, -drop - landValue.X, 0) + shakePos,
		rotation = CFrame.Angles(math.rad(pitch), math.rad(yaw), math.rad(rollTotal)),
		fovAdd = fovValue,
	}
end

-- Кик броска (сила 1 = обычный бросок). hand: "Right"/"Left" — в какую сторону дёрнуть.
function CameraEffects.kick(strength: number, hand: string?)
	local cfg = CameraConfig.Kick
	local side = if hand == "Left" then 1 else -1
	local omega = 2 * math.pi * CameraConfig.KickSpring.Freq
	-- Импульс скорости ≈ амплитуда × ω: пик пружины близок к заданным градусам.
	kick:impulse(Vector3.new(cfg.PitchDeg, cfg.YawDeg * side, cfg.RollDeg * -side) * (strength * omega))
	kickFov:impulse(Vector3.new(cfg.FovPunch * strength * omega, 0, 0))
end

function CameraEffects.addTrauma(amount: number)
	trauma = math.clamp(trauma + amount, 0, 1)
end

function CameraEffects.onLanded(fallSpeed: number, hard: boolean)
	local cfg = CameraConfig.Land
	if fallSpeed < cfg.MinSpeed then
		return
	end
	local omega = 2 * math.pi * CameraConfig.LandSpring.Freq
	local drop = math.min(cfg.DropMax, fallSpeed * cfg.DropPerSpeed)
	local nod = -math.min(cfg.PitchMax, fallSpeed * cfg.PitchPerSpeed)
	land:impulse(Vector3.new(drop, nod, 0) * omega)
	if hard then
		CameraEffects.addTrauma(cfg.HardTrauma)
	end
end

-- Толчок FOV (≈ градусов пика) через пружину FOV: быстро вверх и плавно обратно.
-- У почти критической пружины пик ≈ v0 / (ω·e), поэтому импульс = deg · ω · e.
local PUNCH_PEAK = math.exp(1)
local function fovPunch(deg: number)
	if deg ~= 0 then
		fov:impulse(Vector3.new(deg * 2 * math.pi * CameraConfig.FovSpring.Freq * PUNCH_PEAK, 0, 0))
	end
end

function CameraEffects.onJumped(kind: string)
	local omega = 2 * math.pi * CameraConfig.LandSpring.Freq
	land:impulse(Vector3.new(0, CameraConfig.JumpPitchDeg, 0) * omega)
	local punch = CameraConfig.FovPunch
	if kind == "Slide" then
		fovPunch(punch.SlideJump)
	elseif kind == "BHop" then
		fovPunch(punch.BHop)
	elseif kind == "Wall" then
		fovPunch(punch.Wall)
	end
	if kind == "Wall" then
		-- Крен уходит к нулю пружиной; рывок делает отрыв от стены ощутимым.
		roll:impulse(Vector3.new(-roll.position.X * CameraConfig.WallJumpRollKick, 0, 0))
	end
end

function CameraEffects.onStateChanged(new: string, _old: string)
	local omega = 2 * math.pi * CameraConfig.LandSpring.Freq
	if new == "Slide" then
		fovPunch(CameraConfig.FovPunch.Slide)
	elseif new == "Vault" then
		land:impulse(Vector3.new(0, -CameraConfig.VaultPitchDeg, 0) * omega)
	elseif new == "Climb" then
		land:impulse(Vector3.new(0.15, -CameraConfig.ClimbPitchDeg, 0) * omega)
	end
end

function CameraEffects.reset()
	for _, s in { fov, roll, slideDrop, land, kick, kickFov } do
		s:reset()
	end
	trauma = 0
end

return CameraEffects
