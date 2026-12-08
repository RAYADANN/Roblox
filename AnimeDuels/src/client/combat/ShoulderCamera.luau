--!strict
-- Камера из-за плеча (shift-lock, прицел по центру), флаг FPV, тряска «травмой»,
-- отдача, хит-стоп-заморозка, всплеск FOV, kill-cam. Стандартная камера Roblox остаётся
-- (свайп/мышь/стик работают как обычно); мы только добавляем смещение и эффекты:
--   до камеры Roblox  — снимаем прошлый временный сдвиг (тряска не копится);
--   после камеры      — аим-ассист (постоянно), затем временный сдвиг (тряска/отдача/заморозка).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local SettingsManager = require(script.Parent.Parent.core.SettingsManager)

local CFG = CombatConfig.Camera
local ShoulderCamera = {}

type AimFilter = (prevLook: Vector3, curLook: Vector3, camPos: Vector3) -> Vector3

local player = Players.LocalPlayer
local trauma = 0
local recoil = 0 -- градусы вверх, затухает
local lastOffset = CFrame.identity
local frozenUntil = 0
local frozenCF: CFrame? = nil
local killCamUntil = 0
local killCamTarget: (() -> Vector3?)? = nil
local prevLook: Vector3? = nil
local aimFilter: AimFilter? = nil
local enabled = true
local firstPerson = CFG.useFirstPerson
local started = false

local function camera(): Camera
	return workspace.CurrentCamera
end

local function applyCharacter(character: Model?)
	if character == nil then
		return
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum == nil then
		return
	end
	hum.AutoRotate = not enabled
	hum.CameraOffset = if enabled and not firstPerson then Vector3.new(CFG.shoulderX, CFG.shoulderY, 0) else Vector3.zero
	player.CameraMode = if enabled and firstPerson then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
end

function ShoulderCamera.setEnabled(on: boolean)
	enabled = on
	applyCharacter(player.Character)
	if not on then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

function ShoulderCamera.setFirstPerson(on: boolean)
	firstPerson = on
	applyCharacter(player.Character)
end

function ShoulderCamera.setAimFilter(filter: AimFilter?)
	aimFilter = filter
end

-- Травма 0..1: тряска = trauma² (GDD-feel: шум, а не random; затухает).
function ShoulderCamera.addTrauma(amount: number)
	if SettingsManager.isReduceMotion() then
		amount *= 0.3
	end
	trauma = math.clamp(trauma + amount, 0, 1)
end

function ShoulderCamera.kick(deg: number)
	recoil = math.min(recoil + deg, 8)
end

-- Хит-стоп: камера замирает на duration.
function ShoulderCamera.freeze(duration: number)
	frozenCF = camera().CFrame
	frozenUntil = os.clock() + duration
end

-- Всплеск FOV (отрицательный — «зум» для slow-mo отбивания).
function ShoulderCamera.fovPunch(delta: number, duration: number)
	local cam = camera()
	cam.FieldOfView = CFG.fov + delta
	TweenService:Create(cam, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = CFG.fov,
	}):Play()
end

-- Kill-cam: камера показывает убийцу duration секунд (без повтора, GDD §4.3).
function ShoulderCamera.killCam(getKillerPos: () -> Vector3?, duration: number)
	killCamTarget = getKillerPos
	killCamUntil = os.clock() + duration
	camera().CameraType = Enum.CameraType.Scriptable
end

local function endKillCam()
	killCamUntil = 0
	killCamTarget = nil
	local cam = camera()
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
end

local function updateKillCam(now: number, dt: number): boolean
	if killCamUntil == 0 then
		return false
	end
	if now >= killCamUntil then
		endKillCam()
		return false
	end
	local cam = camera()
	local target = killCamTarget and killCamTarget()
	if target then
		local from = cam.CFrame.Position
		local want = CFrame.lookAt(from, target)
		cam.CFrame = cam.CFrame:Lerp(want, math.clamp(dt * 8, 0, 1))
		cam.FieldOfView = cam.FieldOfView + (CFG.fov - 15 - cam.FieldOfView) * math.clamp(dt * 3, 0, 1)
	end
	return true
end

local function faceCamera(cam: Camera)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and hum) or hum.Health <= 0 or hum.Sit then
		return
	end
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	root.CFrame = CFrame.lookAlong(root.Position, flat.Unit)
end

local function undoStep()
	if killCamUntil ~= 0 then
		return
	end
	local cam = camera()
	if cam.CameraType == Enum.CameraType.Scriptable then
		return
	end
	cam.CFrame = cam.CFrame * lastOffset:Inverse()
	lastOffset = CFrame.identity
end

local function applyStep(dt: number)
	local now = os.clock()
	if updateKillCam(now, dt) then
		return
	end
	if not enabled then
		return
	end
	local cam = camera()
	if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
	-- аим-ассист (постоянный поворот) — до временного сдвига
	local base = cam.CFrame
	if aimFilter and prevLook then
		local newLook = aimFilter(prevLook, base.LookVector, base.Position)
		if newLook ~= base.LookVector then
			base = CFrame.lookAlong(base.Position, newLook)
			cam.CFrame = base
		end
	end
	prevLook = base.LookVector
	faceCamera(cam)

	-- временный сдвиг: заморозка > тряска + отдача
	local offset = CFrame.identity
	if frozenCF and now < frozenUntil then
		offset = base:Inverse() * frozenCF
	else
		frozenCF = nil
		local shake = trauma * trauma
		if shake > 0.001 then
			local t = now * CFG.shakeFreq
			local maxRad = math.rad(CFG.maxShakeDeg)
			offset = CFrame.Angles(
				maxRad * shake * math.noise(t, 0.1),
				maxRad * shake * math.noise(0.2, t),
				maxRad * shake * 0.5 * math.noise(t, t + 0.3)
			)
		end
		if recoil > 0.01 then
			offset = CFrame.Angles(math.rad(recoil), 0, 0) * offset
		end
	end
	trauma = math.max(0, trauma - CFG.traumaDecay * dt)
	recoil = recoil * math.exp(-14 * dt)
	lastOffset = offset
	cam.CFrame = base * offset
end

function ShoulderCamera.start()
	if started then
		return
	end
	started = true
	camera().FieldOfView = CFG.fov
	RunService:BindToRenderStep("ADCamUndo", Enum.RenderPriority.Camera.Value - 1, undoStep)
	RunService:BindToRenderStep("ADCamApply", Enum.RenderPriority.Camera.Value + 1, applyStep)
	player.CharacterAdded:Connect(function(character)
		if killCamUntil ~= 0 then
			endKillCam()
		end
		character:WaitForChild("Humanoid", 5)
		applyCharacter(character)
	end)
	applyCharacter(player.Character)
end

return ShoulderCamera
