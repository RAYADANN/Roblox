--!strict
-- Обзор: мышь (захват по центру), правый стик геймпада (кривая + плавный разгон), свайп в правой зоне экрана
-- (левая — стик движения TouchStick; граница MovementConfig.TouchStick.ZoneFrac).
-- Отдаёт приращения yaw/pitch в радианах за кадр. Знаки: +yaw — влево, +pitch — вверх.
-- Чувствительность отдельно для мыши / телефона / геймпада (GDD §4.2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local TouchStick = require(script.Parent.Parent.movement.TouchStick)

export type Device = "Mouse" | "Touch" | "Gamepad"

local LookInput = {}

local sensitivity: { [Device]: number } = {
	Mouse = CameraConfig.Sensitivity.Mouse,
	Touch = CameraConfig.Sensitivity.Touch,
	Gamepad = CameraConfig.Sensitivity.Gamepad,
}

local stick = Vector2.zero
local stickRamp = 0
local lookTouch: InputObject? = nil
local lastTouchPos = Vector3.zero
local touchDelta = Vector2.zero
local mouseLocked = true -- эффективный захват = wantLocked и не forceFree
local wantLocked = true -- что просили setMouseLocked (матч/лоадаут/итоги)
local forceFree = false -- лобби: курсор всегда виден и свободен, что бы ни просили (mouse_fix 30.11)
local enabled = true
local started = false

local function onInputBegan(input: InputObject, processed: boolean)
	-- processed = касание по кнопке ui: это не обзор. Левая зона — стик движения (TouchStick), там обзора нет.
	if processed or input.UserInputType ~= Enum.UserInputType.Touch or lookTouch then
		return
	end
	if TouchStick.inZone(Vector2.new(input.Position.X, input.Position.Y)) then
		return
	end
	lookTouch = input
	lastTouchPos = input.Position
end

local function onInputChanged(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = Vector2.new(input.Position.X, input.Position.Y)
	elseif input == lookTouch then
		local delta = input.Position - lastTouchPos
		lastTouchPos = input.Position
		touchDelta += Vector2.new(delta.X, delta.Y)
	end
end

local function onInputEnded(input: InputObject)
	if input == lookTouch then
		lookTouch = nil
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = Vector2.zero
	end
end

-- Для проверки в Studio (симуляция касаний); в игре их зовёт только UserInputService.
LookInput.onTouchBegan = onInputBegan
LookInput.onTouchChanged = onInputChanged
LookInput.onTouchEnded = onInputEnded

function LookInput.start()
	if started then
		return
	end
	started = true
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
	UserInputService.WindowFocusReleased:Connect(function()
		lookTouch = nil
		stick = Vector2.zero
	end)
end

local function gamepadRate(dt: number): Vector2
	local cfg = CameraConfig.Gamepad
	local mag = stick.Magnitude
	if mag < cfg.Deadzone then
		stickRamp = 0
		return Vector2.zero
	end
	local norm = math.clamp((mag - cfg.Deadzone) / (1 - cfg.Deadzone), 0, 1)
	local curved = norm ^ cfg.Exponent
	-- Плавный выход на полную скорость: резкое отклонение стика не дёргает камеру.
	stickRamp = math.min(1, stickRamp + dt / math.max(cfg.RampTime, 1e-3))
	local dir = stick / mag
	return Vector2.new(dir.X * cfg.YawDegPerSec, dir.Y * cfg.PitchDegPerSec) * (curved * stickRamp)
end

-- Приращения за кадр (радианы). aiming — прицел M2: чувствительность ниже.
local invertY = false

function LookInput.consume(dt: number, aiming: boolean): (number, number)
	local aimScale = if aiming then CameraConfig.Sensitivity.AimScale else 1
	local yawDeg, pitchDeg = 0, 0
	if not enabled then
		touchDelta = Vector2.zero
		return 0, 0
	end

	if mouseLocked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		local md = UserInputService:GetMouseDelta()
		local k = CameraConfig.MouseDegPerPixel * sensitivity.Mouse * aimScale
		yawDeg -= md.X * k
		pitchDeg -= md.Y * k
	end

	if touchDelta.Magnitude > 0 then
		local camera = Workspace.CurrentCamera
		local height = if camera then math.max(camera.ViewportSize.Y, 1) else 1080
		local k = CameraConfig.TouchDegPerScreenHeight / height * sensitivity.Touch * aimScale
		yawDeg -= touchDelta.X * k
		pitchDeg -= touchDelta.Y * k
		touchDelta = Vector2.zero
	end

	local pad = gamepadRate(dt)
	local padK = sensitivity.Gamepad * aimScale * dt
	yawDeg -= pad.X * padK
	pitchDeg += pad.Y * padK

	if invertY then
		pitchDeg = -pitchDeg
	end
	return math.rad(yawDeg), math.rad(pitchDeg)
end

-- Настройка General → Invert Y (ui-settings 22.11): мышь, тач и правый стик по вертикали наоборот.
function LookInput.setInvertY(value: boolean)
	invertY = value
end

function LookInput.setSensitivity(device: Device, value: number)
	sensitivity[device] = math.clamp(value, 0.05, 5)
end

function LookInput.getSensitivity(device: Device): number
	return sensitivity[device]
end

local function applyMouse()
	mouseLocked = wantLocked and not forceFree
	if forceFree and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
		-- идёт ПКМ-орбита лобби: поведение вернёт LobbyClient при отпускании ПКМ
		UserInputService.MouseIconEnabled = true
		return
	end
	UserInputService.MouseBehavior = if mouseLocked then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not mouseLocked
end

-- Меню/магазин: курсор свободен, обзор мышью выключен.
function LookInput.setMouseLocked(value: boolean)
	wantLocked = value
	applyMouse()
end

-- Лобби: принудительно свободный курсор (запросы захвата запоминаются и применяются при выходе из лобби).
function LookInput.setMouseForceFree(value: boolean)
	forceFree = value
	applyMouse()
end

function LookInput.isMouseLocked(): boolean
	return mouseLocked
end

function LookInput.setEnabled(value: boolean)
	enabled = value
end

return LookInput
