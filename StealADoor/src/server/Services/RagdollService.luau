--!strict
-- RagdollService (coder-systems): короткий рэгдолл персонажа (удар битой ~1 с, GDD §7). Образец — Snowboard Ragdoll.
-- API (можно и coder-core для поимки хранителем, GDD §4.6): RagdollService.Ragdoll(player, seconds, impulse: Vector3?).
-- Сервер: при появлении персонажа строит риг (BallSocket/Hinge + коллайдеры, выключены); Ragdoll → Motor6D выкл.,
-- суставы вкл., PlatformStand; через seconds — обратно. Атрибут персонажа Ragdolled (bool) — клиент владельца
-- (Systems/Ragdoll) переводит Humanoid в Physics, даёт импульс и поднимает игрока (физика персонажа у клиента).
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RagdollConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RagdollConfig"))

local RagdollService = {}

local FOLDER = "RagdollRig"
local GROUP = RagdollConfig.CollisionGroup
local AXIS_DOWN = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
local AXIS_UP = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0))

local tokens: { [Model]: number } = {}

local function isJoint(d: Instance): boolean
	return d:IsA("Motor6D") and RagdollConfig.Joints[d.Name] ~= nil
end

local function attachment(part: BasePart, name: string, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = part
	return a
end

local function makeJoint(motor: Motor6D, folder: Folder)
	local cfg = RagdollConfig.Joints[motor.Name]
	local p0, p1 = motor.Part0, motor.Part1
	if not (p0 and p1) then
		return
	end
	local axis = if cfg.Kind == "Hinge" then CFrame.identity elseif cfg.Axis == "Up" then AXIS_UP else AXIS_DOWN
	local a0 = attachment(p0, "RagA0_" .. motor.Name, motor.C0 * axis)
	local a1 = attachment(p1, "RagA1_" .. motor.Name, motor.C1 * axis)
	local torque = cfg.Friction * RagdollConfig.FrictionScale
	local c: Constraint
	if cfg.Kind == "Hinge" then
		local h = Instance.new("HingeConstraint")
		h.LimitsEnabled = true
		h.LowerAngle = cfg.Lower or -90
		h.UpperAngle = cfg.Upper or 90
		h.ActuatorType = Enum.ActuatorType.Motor
		h.AngularVelocity = 0
		h.MotorMaxTorque = torque
		h.MotorMaxAcceleration = math.huge
		c = h
	else
		local b = Instance.new("BallSocketConstraint")
		b.LimitsEnabled = true
		b.UpperAngle = cfg.Cone or 45
		b.TwistLimitsEnabled = true
		b.TwistLowerAngle = -(cfg.Twist or 30)
		b.TwistUpperAngle = cfg.Twist or 30
		b.MaxFrictionTorque = torque
		c = b
	end
	c.Name = motor.Name
	c.Attachment0, c.Attachment1 = a0, a1
	c.Enabled = false
	c.Parent = folder
end

local function makeCollider(part: BasePart, folder: Folder)
	local col = Instance.new("Part")
	col.Name = "Col_" .. part.Name
	col.Size = part.Size * 0.85
	col.CFrame = part.CFrame
	col.Transparency = 1
	col.Massless = true
	col.CanCollide = false
	col.CanQuery = false
	col.CanTouch = false
	col.CollisionGroup = GROUP
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = part, col
	w.Parent = col
	col.Parent = folder
end

-- Идемпотентно; только R15 (R6 → без рэгдолла, просто PlatformStand).
-- Аксессуары (Handle) тоже уходят в группу — не мешает: они без коллизий.
function RagdollService.Build(char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 or char:FindFirstChild(FOLDER) then
		return
	end
	hum.BreakJointsOnDeath = false
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for _, d in char:GetDescendants() do
		if isJoint(d) then
			makeJoint(d :: Motor6D, folder)
		elseif d:IsA("BasePart") then
			-- всё тело в одной группе: коллайдеры не толкают свои же части (нет «желе»); игроки проходят сквозь друг друга
			d.CollisionGroup = GROUP
			if d.Parent == char and d.Name ~= "HumanoidRootPart" then
				makeCollider(d, folder)
			end
		end
	end
	folder.Parent = char
end

local function setEnabled(char: Model, on: boolean)
	for _, d in char:GetDescendants() do
		if isJoint(d) then
			(d :: Motor6D).Enabled = not on
		end
	end
	local folder = char:FindFirstChild(FOLDER)
	if folder then
		for _, c in folder:GetChildren() do
			if c:IsA("Constraint") then
				c.Enabled = on
			elseif c:IsA("BasePart") then
				c.CanCollide = on
			end
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = on
		hum.AutoRotate = not on
	end
end

function RagdollService.IsRagdolled(player: Player): boolean
	local char = player.Character
	return char ~= nil and char:GetAttribute("Ragdolled") == true
end

-- Рэгдолл на seconds; повторный вызов продлевает. impulse — скорость отброса (studs/с), применяет клиент владельца.
function RagdollService.Ragdoll(player: Player, seconds: number, impulse: Vector3?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then
		return
	end
	local token = (tokens[char] or 0) + 1
	tokens[char] = token
	char:SetAttribute("RagdollImpulse", impulse or Vector3.zero)
	char:SetAttribute("Ragdolled", true)
	setEnabled(char, true)
	task.delay(seconds, function()
		if tokens[char] ~= token or char.Parent == nil then
			return
		end
		tokens[char] = nil
		setEnabled(char, false)
		char:SetAttribute("Ragdolled", false)
	end)
end

function RagdollService.Start()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP)
	end)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	local function onChar(char: Model)
		char:WaitForChild("Humanoid", 10)
		task.wait() -- суставы R15 появляются вместе с частями
		RagdollService.Build(char)
		char.Destroying:Connect(function()
			tokens[char] = nil
		end)
	end
	local function onPlayer(p: Player)
		p.CharacterAdded:Connect(onChar)
		if p.Character then
			task.spawn(onChar, p.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
end

return RagdollService
