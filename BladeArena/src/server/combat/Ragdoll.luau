--!strict
-- Рэгдолл при смерти (§3.4): Motor6D → BallSocketConstraint, физика на сервере
-- (реплицируется всем), импульс от ножа сохраняется.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local Ragdoll = {}

local groupReady = false

local function ensureCollisionGroup()
	if groupReady then
		return
	end
	groupReady = true
	local group = CombatConfig.RagdollCollisionGroup
	local ok, err = pcall(function()
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
		-- Конечности одного тела не толкают друг друга (иначе дрожь на суставах).
		PhysicsService:CollisionGroupSetCollidable(group, group, false)
	end)
	if not ok then
		Logger.warn("Combat", `ragdoll collision group: {err}`)
	end
end


local function convertMotor(motor: Motor6D)
	local part0, part1 = motor.Part0, motor.Part1
	if not part0 or not part1 then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "RagdollA0"
	a0.CFrame = motor.C0
	a0.Parent = part0
	local a1 = Instance.new("Attachment")
	a1.Name = "RagdollA1"
	a1.CFrame = motor.C1
	a1.Parent = part1

	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket"
	socket.Attachment0 = a0
	socket.Attachment1 = a1
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true
	socket.UpperAngle = CombatConfig.RagdollMaxAngleDeg
	socket.TwistLowerAngle = -CombatConfig.RagdollMaxAngleDeg * 0.6
	socket.TwistUpperAngle = CombatConfig.RagdollMaxAngleDeg * 0.6
	socket.Parent = part1
	motor.Enabled = false
end

-- Новые аватары Roblox (AnimationConstraint + BallSocketConstraint на каждом суставе): при смерти движок сам
-- выключает AnimationConstraint, а сокеты держат конечности. У сустава Root (HRP→LowerTorso) сокета нет —
-- без этого HumanoidRootPart (CanCollide = false) отрывается и падает сквозь пол. Root фиксируем жёстко,
-- остальным суставам без сокета даём шарнир с пределами.
local function convertAnimationConstraint(joint: AnimationConstraint, root: BasePart?)
	local a0, a1 = joint.Attachment0, joint.Attachment1
	joint.Enabled = false
	if not a0 or not a1 then
		return
	end
	local isRoot = root ~= nil and (a0.Parent == root or a1.Parent == root)
	if isRoot then
		if joint.Parent and joint.Parent:FindFirstChild("RagdollRootLock") then
			return
		end
		local lock = Instance.new("RigidConstraint")
		lock.Name = "RagdollRootLock"
		lock.Attachment0 = a0
		lock.Attachment1 = a1
		lock.Parent = joint.Parent
		return
	end
	local parent = joint.Parent
	if parent and parent:FindFirstChild(joint.Name .. "BallSocket") then
		return -- сокет движка уже есть
	end
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket"
	socket.Attachment0 = a0
	socket.Attachment1 = a1
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true
	socket.UpperAngle = CombatConfig.RagdollMaxAngleDeg
	socket.TwistLowerAngle = -CombatConfig.RagdollMaxAngleDeg * 0.6
	socket.TwistUpperAngle = CombatConfig.RagdollMaxAngleDeg * 0.6
	socket.Parent = parent
end

-- Смерть не от ножа (сброс, Health = 0 из кода): тот же фикс Root, чтобы HRP не проваливался.
local function lockRootOnDeath(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart")
	local rootPart = if root and root:IsA("BasePart") then root else nil
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") and rootPart and (d.Attachment0 and d.Attachment0.Parent == rootPart) then
			convertAnimationConstraint(d, rootPart)
		end
	end
end

-- Вызывать при регистрации бойца, до любой смерти: иначе Roblox сам разорвёт суставы.
function Ragdoll.prepare(humanoid: Humanoid)
	ensureCollisionGroup()
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.Died:Once(function()
		local model = humanoid.Parent
		if model and model:IsA("Model") then
			lockRootOnDeath(model)
		end
	end)
end

-- Превращает модель в рэгдолл и толкает часть hitPart импульсом скорости velocity (studs/s).
function Ragdoll.apply(model: Model, hitPart: BasePart?, hitPosition: Vector3, velocity: Vector3)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.BreakJointsOnDeath = false
		humanoid.PlatformStand = true
		humanoid.AutoRotate = false
	end

	local root = model:FindFirstChild("HumanoidRootPart")
	local rootPart = if root and root:IsA("BasePart") then root else nil
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			convertMotor(d)
		elseif d:IsA("AnimationConstraint") then
			convertAnimationConstraint(d, rootPart)
		elseif d:IsA("AlignOrientation") and d.Parent == rootPart then
			d.Enabled = false -- балансир нового аватара держал бы труп стоя
		end
	end

	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			if child == root then
				child.CanCollide = false
				child.Massless = true
			else
				child.CanCollide = true
				child.CollisionGroup = CombatConfig.RagdollCollisionGroup
			end
		end
	end

	-- Физику тела считает сервер: у убитого клиента ownership отбираем, чтобы все видели одно.
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and not child.Anchored and child:CanSetNetworkOwnership() then
			child:SetNetworkOwner(nil)
		end
	end

	if hitPart and hitPart.Parent then
		hitPart:ApplyImpulseAtPosition(velocity * hitPart.AssemblyMass, hitPosition)
	end
	if root and root:IsA("BasePart") then
		local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") and torso ~= hitPart then
			torso:ApplyImpulse(velocity * 0.5 * torso.AssemblyMass)
		end
	end
end

return Ragdoll
