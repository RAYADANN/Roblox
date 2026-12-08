--!strict
-- Ragdoll (coder-systems): рэгдолл R15 для краха. Общий для сервера и клиента.
-- Суставы R15 бывают двух видов: Motor6D (классика) или AnimationConstraint (новое «Avatar Joint Upgrade»
--   Roblox — так собирает CreateHumanoidModelFromDescription). Поддерживаются оба (Joint ниже).
-- Build(char) — один раз при появлении персонажа (сервер, CharacterService): для каждого сустава из
--   BoneConfig.Joints создаёт пару Attachment (ось X вдоль кости) + BallSocketConstraint / HingeConstraint с
--   лимитами и трением (выключены), коллайдер на каждую часть тела (невидимый, выключен).
-- Enable(char) — крах: Motor6D.Enabled = false, суставы/коллайдеры включены. Root-мотор (HRP ↔ LowerTorso)
--   не трогаем: HRP едет с тазом, камера/импульс не теряются. Клиент владельца зовёт сразу (плавно, без задержки
--   сети), сервер — по RunCrashed (чтобы остальные игроки видели рэгдолл, а не «деревянное» тело).
-- Коллизии: всё тело в группе "Rider" (Rider↔Rider не сталкиваются: игроки проходят сквозь друг друга, GDD §12.4,
--   и соседние коллайдеры суставов не толкают друг друга → нет «желе»).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BoneConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoneConfig"))

local Ragdoll = {}

Ragdoll.Group = "Rider"
local FOLDER = "RagdollRig"

local AXIS_DOWN = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
local AXIS_UP = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0))

local function attachment(part: BasePart, name: string, cf: CFrame): Attachment
	local old = part:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = part
	return a
end

-- Сустав персонажа → (Part0, Part1, C0 в Part0, C1 в Part1). В покое Part0.CFrame*C0 == Part1.CFrame*C1.
local function jointFrames(j: Instance): (BasePart?, BasePart?, CFrame, CFrame)
	if j:IsA("Motor6D") then
		return j.Part0, j.Part1, j.C0, j.C1
	elseif j:IsA("AnimationConstraint") then
		local a0, a1 = j.Attachment0, j.Attachment1
		local p0 = a0 and a0.Parent
		local p1 = a1 and a1.Parent
		if a0 and a1 and p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
			return p0, p1, a0.CFrame, a1.CFrame
		end
	end
	return nil, nil, CFrame.identity, CFrame.identity
end

local function isJoint(d: Instance): boolean
	return (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and BoneConfig.Joints[d.Name] ~= nil
end

local function makeJoint(motor: Instance, cfg: BoneConfig.Joint, folder: Folder)
	local p0, p1, c0, c1 = jointFrames(motor)
	if not (p0 and p1) then
		return
	end
	local axis = if cfg.Kind == "Hinge" then CFrame.identity elseif cfg.Axis == "Up" then AXIS_UP else AXIS_DOWN
	local a0 = attachment(p0, "RagA0_" .. motor.Name, c0 * axis)
	local a1 = attachment(p1, "RagA1_" .. motor.Name, c1 * axis)
	local torque = cfg.Friction * BoneConfig.JointFrictionScale
	local c: Constraint
	if cfg.Kind == "Hinge" then
		local h = Instance.new("HingeConstraint")
		h.LimitsEnabled = true
		h.LowerAngle = cfg.Lower or -90
		h.UpperAngle = cfg.Upper or 90
		h.Restitution = 0
		-- мотор с нулевой скоростью = вязкое трение сустава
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
		b.Restitution = 0
		b.MaxFrictionTorque = torque
		c = b
	end
	c.Name = motor.Name
	c.Attachment0, c.Attachment1 = a0, a1
	c.Enabled = false
	c:SetAttribute("Motor", motor:GetFullName())
	c.Parent = folder
end

local function makeCollider(part: BasePart, folder: Folder)
	local col = Instance.new("Part")
	col.Name = "Col_" .. part.Name
	col.Shape = if part.Name == "Head" then Enum.PartType.Ball else Enum.PartType.Block
	local s = part.Size * BoneConfig.ColliderScale
	col.Size = if part.Name == "Head" then Vector3.one * math.min(s.X, s.Y, s.Z) * 1.15 else s
	col.CFrame = part.CFrame
	col.Transparency = 1
	col.Massless = true
	col.CanCollide = false
	col.CanQuery = false
	col.CanTouch = true -- Crash/Bones слушает Touched
	col.CollisionGroup = Ragdoll.Group
	col.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.35, 0.05, 1, 1) -- снег: умеренное трение, без отскока
	col:SetAttribute("BodyPart", part.Name)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = part, col
	w.Parent = col
	col.Parent = folder
end

-- Идемпотентно. Возвращает false, если персонаж не R15.
function Ragdoll.Build(char: Model): boolean
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then
		return false
	end
	if char:FindFirstChild(FOLDER) then
		return true
	end
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for _, d in char:GetDescendants() do
		if isJoint(d) then
			makeJoint(d, BoneConfig.Joints[d.Name], folder)
		elseif d:IsA("BasePart") then
			d.CollisionGroup = Ragdoll.Group
			if d.Parent == char and d.Name ~= "HumanoidRootPart" then
				makeCollider(d, folder)
			end
		end
	end
	folder.Parent = char
	return true
end

function Ragdoll.IsBuilt(char: Model): boolean
	return char:FindFirstChild(FOLDER) ~= nil
end

function Ragdoll.Colliders(char: Model): { BasePart }
	local out = {}
	local folder = char:FindFirstChild(FOLDER)
	if folder then
		for _, c in folder:GetChildren() do
			if c:IsA("BasePart") then
				table.insert(out, c)
			end
		end
	end
	return out
end

function Ragdoll.Enable(char: Model)
	local folder = char:FindFirstChild(FOLDER)
	if not folder then
		return
	end
	for _, d in char:GetDescendants() do
		if isJoint(d) then
			(d :: any).Enabled = false
		end
	end
	for _, c in folder:GetChildren() do
		if c:IsA("Constraint") then
			c.Enabled = true
		elseif c:IsA("BasePart") then
			c.CanCollide = true
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
		hum.AutoRotate = false
	end
end

return Ragdoll
