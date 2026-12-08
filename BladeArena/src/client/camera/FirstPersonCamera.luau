--!strict
-- Камера от первого лица (GDD §4.2): своя Scriptable-камера у глаз персонажа.
-- Обзор — LookInput (+ aim assist боя), эффекты — CameraEffects, FOV ~80 (настройка 70–100),
-- прицел M2 сужает FOV (атрибут игрока Aiming ставит coder-combat).
-- Публичное: kick, addTrauma, setFov, setSensitivity, setMouseLocked, getYawPitch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Signal = require(ReplicatedStorage.Packages.Signal)
local CameraEffects = require(script.Parent.CameraEffects)
local LookInput = require(script.Parent.LookInput)
local Spring = require(script.Parent.Spring)

local FirstPersonCamera = {}

-- Поставщики данных (подключает FeelBoot): движение и бой не требуются жёстко.
export type Providers = {
	getState: () -> string,
	getVelocity: () -> Vector3,
	getWallSide: () -> number,
	getAimAssistDelta: ((CFrame, number) -> (number, number))?,
	isReduceMotion: (() -> boolean)?,
}

FirstPersonCamera.Updated = Signal.new() -- (cameraCFrame: CFrame, dt: number) — после установки камеры (вьюмодель)

local RENDER_NAME = "BA_FirstPersonCamera"
local player = Players.LocalPlayer
local providers: Providers? = nil
local yaw, pitch = 0, 0
local lastYaw, lastPitch = 0, 0
local userFov = CameraConfig.Fov
local eyeAboveRoot = 1.65 -- уточняется по позе спавна
local eyeSpring = Spring.new(CameraConfig.EyeHeightSpring)
local hiddenParts: { Instance } = {}
local lastEye: Vector3? = nil
local started = false

-- Сглаженная позиция корня и скорость (CameraConfig.EyeSmoothing): камера не повторяет неровные шаги физики.
local smoothRoot: Vector3? = nil
local smoothVel = Vector3.zero
local SMOOTH = CameraConfig.EyeSmoothing
-- История позиций корня за последние SMOOTH.VelocityWindow секунд (время камеры, позиция): скорость по ней
-- не зависит от того, сколько шагов физики попало в кадр, и от провалов AssemblyLinearVelocity на одном кадре.
local history: { { t: number, p: Vector3 } } = {}
local camClock = 0

local function aimFovScale(): number
	local ok, combatConfig = pcall(function()
		return require(ReplicatedStorage.shared.config.CombatConfig) :: any
	end)
	if ok and type(combatConfig) == "table" and typeof(combatConfig.AimFovScale) == "number" then
		return combatConfig.AimFovScale
	end
	return CameraConfig.AimFovScale
end
local AIM_FOV_SCALE = aimFovScale()

local function isAiming(): boolean
	return player:GetAttribute("Aiming") == true
end

local function hideCharacter(character: Model)
	table.clear(hiddenParts)
	local function track(d: Instance)
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(hiddenParts, d)
		end
	end
	for _, d in character:GetDescendants() do
		track(d)
	end
	character.DescendantAdded:Connect(track)
end

local function applyHidden()
	for _, p in hiddenParts do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		elseif p:IsA("Decal") then
			p.LocalTransparencyModifier = 1
		end
	end
end

local function onCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local head = character:WaitForChild("Head", 10)
	if root and head and root:IsA("BasePart") and head:IsA("BasePart") then
		eyeAboveRoot = (head.Position.Y - root.Position.Y) + CameraConfig.EyeAboveHead
		local look = root.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = 0
		eyeSpring:reset(Vector3.new(root.Position.Y + eyeAboveRoot, 0, 0))
	end
	lastEye = nil
	smoothRoot = nil
	smoothVel = Vector3.zero
	table.clear(history)
	CameraEffects.reset()
	hideCharacter(character)
end

-- Позиция корня для камеры: предсказание по сглаженной скорости + мягкая подтяжка к настоящему корню.
-- Почему: корень сдвигается шагами физики, не совпадающими с кадрами (см. docs/reports/movement_v2.md);
-- прямое следование давало скачки скорости камеры 12…22 studs/s при ровном беге 22.
local function resetSmoothing(pos: Vector3, vel: Vector3)
	smoothRoot, smoothVel = pos, vel
	table.clear(history)
	table.insert(history, { t = camClock, p = pos })
end

-- Скорость по истории позиций за окно (studs/s).
local function windowVelocity(pos: Vector3): Vector3
	table.insert(history, { t = camClock, p = pos })
	while #history > 2 and history[2].t <= camClock - SMOOTH.VelocityWindow do
		table.remove(history, 1)
	end
	local first = history[1]
	local span = camClock - first.t
	return if span > 1e-4 then (pos - first.p) / span else Vector3.zero
end

local function smoothedRoot(root: BasePart, dt: number): Vector3
	local pos = root.Position
	local vel = root.AssemblyLinearVelocity
	camClock += dt
	if not SMOOTH.Enabled or dt <= 0 then
		resetSmoothing(pos, vel)
		return pos
	end
	local prev = smoothRoot
	if not prev or (pos - prev).Magnitude > SMOOTH.SnapDistance then
		resetSmoothing(pos, vel)
		return pos
	end
	smoothVel = windowVelocity(pos)
	-- Резкая остановка/упор (настоящая скорость вдвое ниже оконной): идём по настоящей, чтобы камера не
	-- «уезжала» в стену. Провал скорости на одном кадре окно сглаживает.
	local stepVel = if vel.Magnitude < smoothVel.Magnitude * SMOOTH.StopRatio then vel else smoothVel
	local predicted = prev + stepVel * dt
	local err = pos - predicted
	predicted += err * (1 - math.exp(-SMOOTH.CatchUpRate * dt))
	local off = predicted - pos
	if off.Magnitude > SMOOTH.MaxError then
		predicted = pos + off.Unit * SMOOTH.MaxError
	end
	smoothRoot = predicted
	return predicted
end

local function eyePosition(dt: number): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return lastEye -- смерть: камера остаётся на месте (как в RA)
	end
	local rootPos = smoothedRoot(root, dt)
	local targetY = rootPos.Y + eyeAboveRoot
	local state = if providers then providers.getState() else "Run"
	if state == "Run" or state == "Slide" then
		-- На земле пружина сглаживает ступеньки, но не отстаёт больше чем на полметра.
		eyeSpring.target = Vector3.new(targetY, 0, 0)
		local y = eyeSpring:step(dt).X
		y = math.clamp(y, targetY - 0.5, targetY + 0.5)
		eyeSpring.position = Vector3.new(y, eyeSpring.position.Y, 0)
	else
		-- В воздухе/на стене/в перелазе высота уже сглажена предсказанием: пружина только «едет» вместе с ней,
		-- без отставания на взлёте и без скачка при упоре в ограничение.
		eyeSpring.position = Vector3.new(targetY, 0, 0)
		eyeSpring.velocity = Vector3.zero -- приземление «проседает» только эффектом CameraEffects.Land, без двойной просадки
		eyeSpring.target = eyeSpring.position
	end
	lastEye = Vector3.new(rootPos.X, eyeSpring.position.X, rootPos.Z)
	return lastEye
end

local function effectsContext(): CameraEffects.Context
	local p = providers
	local state = if p then p.getState() else "Run"
	local vel = if smoothRoot then smoothVel elseif p then p.getVelocity() else Vector3.zero
	local planar = Vector3.new(vel.X, 0, vel.Z)
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local strafe = if planar.Magnitude > 1 then math.clamp(planar:Dot(right) / MovementConfig.RunSpeed, -1, 1) else 0
	return {
		state = state,
		speed = planar.Magnitude,
		strafe = strafe,
		wallSide = if p then p.getWallSide() else 0,
		reduceMotion = if p and p.isReduceMotion then p.isReduceMotion() else false,
	}
end

local function update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local aiming = isAiming()
	local dYaw, dPitch = LookInput.consume(dt, aiming)
	lastYaw, lastPitch = yaw, pitch
	yaw += dYaw
	pitch += dPitch
	local p = providers
	if p and p.getAimAssistDelta then
		local aYaw, aPitch = p.getAimAssistDelta(camera.CFrame, dt)
		yaw += aYaw
		pitch += aPitch
	end
	local limit = math.rad(CameraConfig.PitchLimitDeg)
	pitch = math.clamp(pitch, -limit, limit)

	local eye = eyePosition(dt)
	if not eye then
		return
	end
	local fx = CameraEffects.update(dt, effectsContext())
	local base = CFrame.new(eye) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local cf = base * CFrame.new(fx.offset) * fx.rotation
	camera.CFrame = cf
	camera.Focus = cf
	local fovBase = userFov * (if aiming then AIM_FOV_SCALE else 1)
	camera.FieldOfView = math.clamp(fovBase + fx.fovAdd, 1, 120)
	applyHidden()
	FirstPersonCamera.Updated:Fire(cf, dt)
end

function FirstPersonCamera.start(p: Providers)
	if started then
		return
	end
	started = true
	providers = p
	LookInput.start()
	LookInput.setMouseLocked(true)
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, update)
end

-- Кик камеры (бросок). strength 1 = обычный; hand "Right"/"Left".
function FirstPersonCamera.kick(strength: number, hand: string?)
	CameraEffects.kick(strength, hand)
end

function FirstPersonCamera.addTrauma(amount: number)
	CameraEffects.addTrauma(amount)
end

-- Эффекты движения (подключает FeelBoot к сигналам MovementController).
FirstPersonCamera.onLanded = CameraEffects.onLanded
FirstPersonCamera.onJumped = CameraEffects.onJumped
FirstPersonCamera.onStateChanged = CameraEffects.onStateChanged

-- Настройки игрока (ui).
function FirstPersonCamera.setFov(value: number)
	userFov = math.clamp(value, CameraConfig.FovMin, CameraConfig.FovMax)
end

function FirstPersonCamera.getFov(): number
	return userFov
end

FirstPersonCamera.setSensitivity = LookInput.setSensitivity
FirstPersonCamera.getSensitivity = LookInput.getSensitivity
FirstPersonCamera.setInvertY = LookInput.setInvertY -- Settings → General (ui-settings 22.11)
FirstPersonCamera.setMouseLocked = LookInput.setMouseLocked
FirstPersonCamera.setMouseForceFree = LookInput.setMouseForceFree -- лобби: курсор всегда свободен (mouse_fix)
FirstPersonCamera.setLookEnabled = LookInput.setEnabled

-- Текущий взгляд (радианы) и его изменение за кадр — для sway вьюмодели.
function FirstPersonCamera.getYawPitch(): (number, number)
	return yaw, pitch
end

-- Скорость персонажа, сглаженная так же, как позиция камеры (для вьюмодели: без дрожи от шагов физики).
function FirstPersonCamera.getSmoothVelocity(): Vector3
	if smoothRoot then
		return smoothVel
	end
	return if providers then providers.getVelocity() else Vector3.zero
end

function FirstPersonCamera.getLookDelta(): (number, number)
	return yaw - lastYaw, pitch - lastPitch
end

-- Повернуть взгляд (спавн, катсцена). Радианы.
function FirstPersonCamera.setYawPitch(newYaw: number, newPitch: number)
	yaw, pitch = newYaw, newPitch
	lastYaw, lastPitch = newYaw, newPitch
end

return FirstPersonCamera
