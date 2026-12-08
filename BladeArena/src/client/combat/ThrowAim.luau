--!strict
-- Откуда и куда летит свой нож: луч прицела (центр экрана) + разброс по состоянию движения.
-- Логический старт — камера в 1-м лице (= голова, это проверяет сервер); в 3-м лице
-- (дев-камера) — голова, направленная в точку, куда смотрит камера.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local CombatTypes = require(ReplicatedStorage.shared.combat.CombatTypes)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)

export type Aim = { origin: Vector3, direction: Vector3 }

local ThrowAim = {}

local rng = Random.new()
local handProvider: ((CombatTypes.HandName) -> Vector3?)? = nil
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.RespectCanCollide = true

function ThrowAim.setHandPointProvider(provider: ((CombatTypes.HandName) -> Vector3?)?)
	handProvider = provider
end

-- Разброс по атрибуту MoveState (ставит coder-feel), иначе по скорости и полу.
local function spreadDeg(char: Model, aiming: boolean): number
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	local state = char:GetAttribute("MoveState")
	local deg: number
	if state == "Air" or (state == nil and humanoid and humanoid.FloorMaterial == Enum.Material.Air) then
		deg = CombatConfig.SpreadAirDeg
	elseif state == "Slide" then
		deg = CombatConfig.SpreadSlideDeg
	elseif state == "WallRun" then
		deg = CombatConfig.SpreadWallRunDeg
	else
		local v = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
		local planar = Vector3.new(v.X, 0, v.Z).Magnitude
		deg = if planar > CombatConfig.SpreadMovingSpeed then CombatConfig.SpreadMovingDeg else CombatConfig.SpreadStandingDeg
	end
	return deg * (if aiming then CombatConfig.AimSpreadMultiplier else 1)
end

function ThrowAim.compute(char: Model, aiming: boolean): Aim?
	local camera = workspace.CurrentCamera
	local head = char:FindFirstChild("Head")
	if not camera or not head or not head:IsA("BasePart") then
		return nil
	end
	local cam = camera.CFrame
	local origin: Vector3
	local direction: Vector3
	if (cam.Position - head.Position).Magnitude <= CombatConfig.FirstPersonOriginMax then
		origin = cam.Position
		direction = cam.LookVector
	else
		aimParams.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(cam.Position, cam.LookVector * CombatConfig.MaxRange, aimParams)
		local aimPoint = if hit then hit.Position else cam.Position + cam.LookVector * CombatConfig.MaxRange
		origin = head.Position
		local toAim = aimPoint - origin
		direction = if toAim.Magnitude > 1e-3 then toAim.Unit else cam.LookVector
	end
	direction = KnifeBallistics.applySpread(direction, spreadDeg(char, aiming), rng)
	return { origin = origin, direction = direction }
end

-- Визуальная точка вылета (рука вьюмодели или смещение от камеры).
function ThrowAim.handPoint(hand: number): Vector3?
	local name = CombatTypes.handName(hand)
	if handProvider then
		local p = handProvider(name)
		if p then
			return p
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local offset = if name == "Left" then CombatConfig.HandOffsetLeft else CombatConfig.HandOffsetRight
	return camera.CFrame:PointToWorldSpace(offset)
end

-- Точка руки чужого бойца (3-е лицо) для визуального старта его ножа.
function ThrowAim.remoteHandPoint(shooter: Model, hand: number): Vector3?
	local names = if hand == CombatTypes.HandLeft then { "LeftHand", "Left Arm" } else { "RightHand", "Right Arm" }
	for _, n in names do
		local p = shooter:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p.Position
		end
	end
	return nil
end

return ThrowAim
