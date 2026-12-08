--!strict
-- Рэгдолл-риг персонажа (GDD 4.4). Поддерживает два вида суставов Roblox:
-- 1) новые суставы аватара (AnimationConstraint + встроенный BallSocketConstraint с человеческими
--    пределами: локти/колени гнутся в одну сторону). Рэгдолл = выключить AnimationConstraint,
--    дальше тело держат встроенные шаровые суставы;
-- 2) старые Motor6D (R6 и старые R15) — сервер сам строит шаровые/шарнирные суставы.
-- Сервер готовит риг заранее (реплицируется, другие игроки видят тело правильно); клиент-владелец
-- включает его в момент вылета и задаёт режим Soft/Real (это свойства симуляции, она идёт на клиенте).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)

type Profile = RagdollProfiles.Profile

local RagdollRig = {}
RagdollRig.FOLDER = "RagdollRig"

local ROOT_JOINTS = { Root = true, RootJoint = true }
local JOINT_ATTR = "RagJoint" -- метка сустава рэгдолла (свой или встроенный)
local LEGACY_FRICTION = 20 -- базовое трение для суставов, которые строим сами

-- Поворот с осью X вдоль dir (ось конуса/конечности); вторичная ось — от «вправо», чтобы у пары
-- вложений в позе покоя не было лишнего скручивания.
local function frameFromDir(dir: Vector3): CFrame
    local x = dir.Unit
    local ref = Vector3.xAxis
    if math.abs(x:Dot(ref)) > 0.9 then
        ref = Vector3.zAxis
    end
    local y = (ref - x * x:Dot(ref)).Unit
    return CFrame.fromMatrix(Vector3.zero, x, y)
end

local function mirrorX(v: Vector3, mirror: boolean): Vector3
    return if mirror then Vector3.new(-v.X, v.Y, v.Z) else v
end

local function newAttachment(name: string, parent: BasePart, cf: CFrame): Attachment
    local a = Instance.new("Attachment")
    a.Name = name
    a.CFrame = cf
    a.Parent = parent
    return a
end

local function noCollide(name: string, p0: BasePart, p1: BasePart, folder: Folder)
    local nc = Instance.new("NoCollisionConstraint")
    nc.Name = "NoCol_" .. name
    nc.Part0, nc.Part1 = p0, p1
    nc.Parent = folder
end

local function markBall(c: BallSocketConstraint, friction: number)
    c:SetAttribute(JOINT_ATTR, true)
    c:SetAttribute("BaseCone", c.UpperAngle)
    c:SetAttribute("BaseTwistLower", c.TwistLowerAngle)
    c:SetAttribute("BaseTwistUpper", c.TwistUpperAngle)
    c:SetAttribute("BaseFriction", friction)
end

-- Старый Motor6D: вложения из C0/C1 (в позе покоя совпадают в мире, P0*C0 = P1*C1).
-- A0 смотрит осью X в центр конуса, A1 — вдоль конечности.
local function buildMotorJoint(motor: Motor6D, folder: Folder): boolean
    local def, mirror = RagdollProfiles.resolve(motor.Name)
    local p0, p1 = motor.Part0, motor.Part1
    if not def or not p0 or not p1 then
        return false
    end
    local rot0Inv = motor.C0.Rotation:Inverse()
    local constraint: Constraint
    if def.kind == "Ball" then
        local a0 = newAttachment(
            "RagA0_" .. motor.Name,
            p0,
            CFrame.new(motor.C0.Position) * frameFromDir(mirrorX(def.center, mirror))
        )
        local a1 = newAttachment(
            "RagA1_" .. motor.Name,
            p1,
            motor.C1 * rot0Inv * frameFromDir(mirrorX(def.limb, mirror))
        )
        local c = Instance.new("BallSocketConstraint")
        c.LimitsEnabled = true
        c.TwistLimitsEnabled = true
        c.UpperAngle = def.cone
        c.TwistLowerAngle = -def.twist
        c.TwistUpperAngle = def.twist
        c.Attachment0, c.Attachment1 = a0, a1
        markBall(c, LEGACY_FRICTION)
        constraint = c
    else
        -- Шарнир: ось X = «вправо» персонажа, сгиб в сагиттальной плоскости.
        local a0 = newAttachment("RagA0_" .. motor.Name, p0, CFrame.new(motor.C0.Position))
        local a1 = newAttachment("RagA1_" .. motor.Name, p1, motor.C1 * rot0Inv)
        local c = Instance.new("HingeConstraint")
        c.LimitsEnabled = true
        c.LowerAngle = def.lower
        c.UpperAngle = def.upper
        -- Мотор с нулевой скоростью = трение в суставе
        c.ActuatorType = Enum.ActuatorType.Motor
        c.AngularVelocity = 0
        c.MotorMaxTorque = 0
        c.Attachment0, c.Attachment1 = a0, a1
        c:SetAttribute(JOINT_ATTR, true)
        c:SetAttribute("BaseFriction", LEGACY_FRICTION)
        constraint = c
    end
    constraint.Name = "Rag_" .. motor.Name
    constraint.Enabled = false
    constraint.Parent = folder
    noCollide(motor.Name, p0, p1, folder)
    return true
end

-- Новый сустав аватара: встроенный BallSocket лежит рядом с AnimationConstraint («<Имя>BallSocket»).
local function prepareNativeJoint(ac: AnimationConstraint, folder: Folder): boolean
    local a0, a1 = ac.Attachment0, ac.Attachment1
    local p0 = a0 and a0.Parent
    local p1 = a1 and a1.Parent
    if not p0 or not p1 or not p0:IsA("BasePart") or not p1:IsA("BasePart") then
        return false
    end
    local bs = ac.Parent and ac.Parent:FindFirstChild(ac.Name .. "BallSocket")
    if bs and bs:IsA("BallSocketConstraint") then
        markBall(bs, bs.MaxFrictionTorque)
    else
        Logger.warn(
            "Ragdoll",
            `{ac.Name}: нет встроенного BallSocket — сустав будет свободным`
        )
    end
    noCollide(ac.Name, p0, p1, folder)
    return true
end

local function torso(character: Model): BasePart?
    local t = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    return if t and t:IsA("BasePart") then t else nil
end

local function isJointToToggle(d: Instance, folder: Instance): boolean
    if ROOT_JOINTS[d.Name] then
        return false
    end
    if d:IsA("AnimationConstraint") then
        return true
    end
    return d:IsA("Motor6D") and folder:FindFirstChild("Rag_" .. d.Name) ~= nil
end

-- Сервер: подготовить риг. Повторный вызов ничего не делает.
function RagdollRig.build(character: Model)
    if character:FindFirstChild(RagdollRig.FOLDER) then
        return
    end
    local folder = Instance.new("Folder")
    folder.Name = RagdollRig.FOLDER
    local native, legacy = 0, 0
    for _, d in character:GetDescendants() do
        if ROOT_JOINTS[d.Name] then
            continue
        end
        if d:IsA("AnimationConstraint") then
            if prepareNativeJoint(d, folder) then
                native += 1
            end
        elseif d:IsA("Motor6D") then
            if buildMotorJoint(d, folder) then
                legacy += 1
            end
        end
    end
    local t = torso(character)
    if t then
        local att = newAttachment("RagDamperAtt", t, CFrame.identity)
        local damper = Instance.new("AngularVelocity")
        damper.Name = "RagDamper"
        damper.Attachment0 = att
        damper.RelativeTo = Enum.ActuatorRelativeTo.World
        damper.AngularVelocity = Vector3.zero
        damper.MaxTorque = 0
        damper.Enabled = false
        damper.Parent = folder
    end
    folder.Parent = character
    Logger.debug(
        "Ragdoll",
        `{character.Name}: риг готов, новых суставов {native}, Motor6D {legacy}`
    )
    if native + legacy == 0 then
        Logger.warn(
            "Ragdoll",
            `{character.Name}: не найдено ни одного сустава`
        )
    end
end

-- Клиент и сервер: включить/выключить рэгдолл (анимационные суставы ↔ физические).
function RagdollRig.setEnabled(character: Model, on: boolean): boolean
    local folder = character:FindFirstChild(RagdollRig.FOLDER)
    if not folder then
        Logger.warn("Ragdoll", `{character.Name}: нет RagdollRig`)
        return false
    end
    for _, d in character:GetDescendants() do
        if isJointToToggle(d, folder) then
            (d :: any).Enabled = not on
        end
    end
    for _, c in folder:GetChildren() do
        if c:IsA("Constraint") then -- свои шарниры/шаровые и гаситель вращения
            c.Enabled = on
        end
    end
    return true
end

-- Части тела, участвующие в физике (без HumanoidRootPart).
function RagdollRig.bodyParts(character: Model): { BasePart }
    local list = {}
    for _, c in character:GetChildren() do
        if c:IsA("BasePart") and c.Name ~= "HumanoidRootPart" then
            table.insert(list, c)
        end
    end
    return list
end

local function joints(character: Model): { Instance }
    local list = {}
    for _, d in character:GetDescendants() do
        if d:GetAttribute(JOINT_ATTR) == true then
            table.insert(list, d)
        end
    end
    return list
end

local function setFriction(c: Instance, mult: number)
    local base = c:GetAttribute("BaseFriction")
    local torque = (if typeof(base) == "number" then base else LEGACY_FRICTION) * mult
    if c:IsA("BallSocketConstraint") then
        c.MaxFrictionTorque = torque
    elseif c:IsA("HingeConstraint") then
        c.MotorMaxTorque = torque
    end
end

-- Клиент: применить режим Soft/Real (свойства симуляции, локально у владельца).
function RagdollRig.applyProfile(character: Model, profile: Profile)
    for _, c in joints(character) do
        if c:IsA("BallSocketConstraint") then
            local cone, lo, hi =
                c:GetAttribute("BaseCone"),
                c:GetAttribute("BaseTwistLower"),
                c:GetAttribute("BaseTwistUpper")
            if typeof(cone) == "number" and typeof(lo) == "number" and typeof(hi) == "number" then
                local k = profile.coneScale
                c.UpperAngle = math.min(cone * k, 175)
                c.TwistLowerAngle = math.clamp(lo * k, -175, 175)
                c.TwistUpperAngle = math.clamp(hi * k, -175, 175)
            end
            c.Restitution = profile.limitRestitution
        elseif c:IsA("HingeConstraint") then
            c.Restitution = profile.limitRestitution
        end
        setFriction(c, profile.jointFrictionMult)
    end
    local folder = character:FindFirstChild(RagdollRig.FOLDER)
    local damper = folder and folder:FindFirstChild("RagDamper")
    if damper and damper:IsA("AngularVelocity") then
        damper.MaxTorque = profile.spinDamping
    end
    local props =
        PhysicalProperties.new(profile.density, profile.friction, profile.elasticity, 1, 1)
    for _, p in RagdollRig.bodyParts(character) do
        p.CustomPhysicalProperties = props
    end
end

-- Клиент: «обмякание» — суставы без трения на короткое время после сильного удара.
function RagdollRig.setSlack(character: Model, slack: boolean, profile: Profile)
    local mult = if slack then 0 else profile.jointFrictionMult
    for _, c in joints(character) do
        setFriction(c, mult)
    end
end

return RagdollRig
