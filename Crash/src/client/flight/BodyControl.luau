--!strict
-- Включение рэгдолла на клиенте-владельце и общие операции с телом (скорости). Слоумо — fx/SlowMo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientStore = require(script.Parent.Parent.state.ClientStore)
local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)

local BodyControl = {}

local DISABLED_STATES = {
    Enum.HumanoidStateType.GettingUp,
    Enum.HumanoidStateType.Running,
    Enum.HumanoidStateType.Jumping,
    Enum.HumanoidStateType.Climbing,
    Enum.HumanoidStateType.Swimming,
    Enum.HumanoidStateType.Freefall,
    Enum.HumanoidStateType.FallingDown,
    Enum.HumanoidStateType.Ragdoll,
    Enum.HumanoidStateType.Seated,
}

function BodyControl.profile(): RagdollProfiles.Profile
    return RagdollProfiles.Profiles[ClientStore.get().ragdollMode]
end

function BodyControl.torso(character: Model): BasePart?
    local t = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    return if t and t:IsA("BasePart") then t else nil
end

-- Гуманоид не должен вставать и бороться с физикой; конечности получают коллизию.
function BodyControl.enableRagdoll(character: Model, humanoid: Humanoid)
    for _, s in DISABLED_STATES do
        humanoid:SetStateEnabled(s, false)
    end
    humanoid.AutoRotate = false
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if animator then
        for _, track in animator:GetPlayingAnimationTracks() do
            track:Stop(0)
        end
    end
    RagdollRig.setEnabled(character, true)
    RagdollRig.applyProfile(character, BodyControl.profile())
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then
        -- HRP НЕ делаем Massless: иначе корнем сборки становится LowerTorso, и сборка тела выпадает
        -- из владения клиента — тело замирает в воздухе (найдено в Play-тесте).
        hrp.CanCollide = false
    end
    BodyControl.ensureCollision(character)
end

-- Гуманоид R15 может сбрасывать CanCollide конечностей — проверяем каждый кадр (дёшево, ~15 деталей).
function BodyControl.ensureCollision(character: Model)
    for _, p in RagdollRig.bodyParts(character) do
        if not p.CanCollide then
            p.CanCollide = true
        end
    end
end

function BodyControl.setVelocity(character: Model, v: Vector3)
    for _, p in RagdollRig.bodyParts(character) do
        p.AssemblyLinearVelocity = v
    end
end

function BodyControl.addVelocity(character: Model, dv: Vector3)
    for _, p in RagdollRig.bodyParts(character) do
        p.AssemblyLinearVelocity += dv
    end
end

function BodyControl.scaleVelocity(parts: { BasePart }, k: number)
    for _, p in parts do
        if p.Parent and not p.Anchored then
            p.AssemblyLinearVelocity *= k
            p.AssemblyAngularVelocity *= k
        end
    end
end

return BodyControl
