--!strict
-- Помощь прицеливания для телефона/геймпада (§4.4, как в RA):
--   * притяжение — угловая поправка, которую камера coder-feel добавляет к yaw/pitch
--     (AimAssist.getDelta); сам модуль камеру не двигает — камера не наша зона;
--   * magnetism — бросок чуть докручивается к цели (AimAssist.adjustThrow);
--   * авто-бросок — отдельный модуль AutoThrow (gameplay_v2: луч против хитбокса, без кнопки на телефоне).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local Relation = require(ReplicatedStorage.shared.combat.Relation)

export type Device = "Mouse" | "Touch" | "Gamepad"

local AimAssist = {}

local device: Device = "Mouse"
local target: Model? = nil
local targetPoint: Vector3? = nil
local targetAngle = math.huge
local lastSearch = -math.huge
local aiming = false

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.RespectCanCollide = true
losParams.IgnoreWater = true

local function deviceFromInput(t: Enum.UserInputType): Device?
	if t == Enum.UserInputType.Touch then
		return "Touch"
	end
	if t.Name:sub(1, 7) == "Gamepad" then
		return "Gamepad"
	end
	if t == Enum.UserInputType.Keyboard or t.Name:sub(1, 5) == "Mouse" then
		return "Mouse"
	end
	return nil
end

function AimAssist.device(): Device
	return device
end

function AimAssist.setAiming(value: boolean)
	aiming = value
end

-- притяжение камеры
local function assistEnabled(): boolean
	local cfg = CombatConfig.AimAssist
	return (device == "Touch" and cfg.Touch) or (device == "Gamepad" and cfg.Gamepad)
end

-- докрутка броска (на телефоне может работать без притяжения камеры)
local function magnetismEnabled(): boolean
	return assistEnabled() or (device == "Touch" and CombatConfig.AimAssist.TouchMagnetism == true)
end

local function aimPointOf(model: Model): Vector3?
	for _, name in CombatConfig.AimAssist.TargetPartNames do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p.Position
		end
	end
	return nil
end

local function visible(from: Vector3, to: Vector3, model: Model): boolean
	local localChar = Players.LocalPlayer.Character
	losParams.FilterDescendantsInstances = if localChar then { localChar, model } else { model }
	return workspace:Raycast(from, to - from, losParams) == nil
end

-- Поиск лучшей цели в конусе (SearchHz раз в секунду, не каждый кадр).
local function search(camera: CFrame)
	local cfg = CombatConfig.AimAssist
	local best: Model? = nil
	local bestPoint: Vector3? = nil
	local bestAngle = math.rad(cfg.ConeDeg)
	local localChar = Players.LocalPlayer.Character
	for _, model in Participants.listAlive() do
		if model ~= localChar and Relation.isEnemy(model) then -- союзники (командные режимы) не притягивают
			local point = aimPointOf(model)
			if point then
				local offset = point - camera.Position
				local dist = offset.Magnitude
				if dist > 1 and dist <= cfg.MaxDistance then
					local angle = math.acos(math.clamp(camera.LookVector:Dot(offset / dist), -1, 1))
					if angle < bestAngle and visible(camera.Position, point, model) then
						best, bestPoint, bestAngle = model, point, angle
					end
				end
			end
		end
	end
	target, targetPoint, targetAngle = best, bestPoint, bestAngle
end

-- Вызывается каждый кадр из CombatClient.
function AimAssist.update(camera: CFrame, now: number)
	if not magnetismEnabled() then
		target, targetPoint = nil, nil
		return
	end
	if now - lastSearch >= 1 / CombatConfig.AimAssist.SearchHz then
		lastSearch = now
		search(camera)
	elseif target then
		if Participants.isAlive(target) then
			targetPoint = aimPointOf(target)
			if targetPoint then
				local offset = targetPoint - camera.Position
				targetAngle = math.acos(math.clamp(camera.LookVector:Dot(offset.Unit), -1, 1))
			end
		else
			target, targetPoint = nil, nil
		end
	end
end

-- Угловая поправка камеры (рад) за кадр: (yaw, pitch). Камера прибавляет к своим углам.
function AimAssist.getDelta(camera: CFrame, dt: number): (number, number)
	local point = targetPoint
	if not assistEnabled() or not point then
		return 0, 0
	end
	local cfg = CombatConfig.AimAssist
	local localDir = camera:VectorToObjectSpace((point - camera.Position).Unit)
	local yawErr = math.atan2(-localDir.X, -localDir.Z)
	local pitchErr = math.atan2(localDir.Y, math.sqrt(localDir.X * localDir.X + localDir.Z * localDir.Z))
	local strength = cfg.PullStrength * (if aiming then cfg.AimingMultiplier else 1)
	local maxStep = math.rad(cfg.MaxPullDegPerSec) * dt
	local yaw = math.clamp(yawErr * strength * dt, -maxStep, maxStep)
	local pitch = math.clamp(pitchErr * strength * dt, -maxStep, maxStep)
	return yaw, pitch
end

-- Magnetism: докрутить направление броска к цели, если она почти в прицеле.
function AimAssist.adjustThrow(origin: Vector3, direction: Vector3): Vector3
	local point = targetPoint
	if not magnetismEnabled() or not point then
		return direction
	end
	local toTarget = (point - origin).Unit
	local angle = math.acos(math.clamp(direction:Dot(toTarget), -1, 1))
	if angle > math.rad(CombatConfig.AimAssist.MagnetismConeDeg) then
		return direction
	end
	return KnifeBallistics.rotateToward(direction, toTarget, CombatConfig.AimAssist.MagnetismMaxDeg)
end

function AimAssist.target(): Model?
	return target
end

function AimAssist.start()
	local last = deviceFromInput(UserInputService:GetLastInputType())
	device = last or (if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Touch" else "Mouse")
	UserInputService.LastInputTypeChanged:Connect(function(t)
		local d = deviceFromInput(t)
		if d then
			device = d
		end
	end)
end

return AimAssist
