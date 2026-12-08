--!strict
-- Удары тела (GDD 4.4): обнаружение по резкому изменению скорости, импульс на ударившую конечность,
-- «обмякание» после сильного удара, сломанные кости, группировка перед ударом (руки вперёд, голова к груди).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.BodyControl)
local CarWreck = require(script.Parent.CarWreck)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local ImpactLogic = require(ReplicatedStorage.shared.logic.ImpactLogic)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)

local TUCK_LOOKAHEAD = 0.25 -- с: на сколько вперёд смотрим, чтобы сгруппироваться
local TUCK_COOLDOWN = 0.6
local HANDS = { "LeftHand", "RightHand", "Left Arm", "Right Arm" }

local ImpactSystem = {}
ImpactSystem.__index = ImpactSystem

export type Impact = {
    strength: ImpactLogic.Strength,
    deltaV: number,
    part: BasePart,
    material: string?, -- 3а: материал поверхности удара (для звука/VFX)
    speedBefore: number, -- 3а: скорость торса кадром раньше (для «брони» машины)
}

export type System = typeof(setmetatable(
    {} :: {
        character: Model,
        parts: { BasePart },
        prev: { [BasePart]: Vector3 },
        lastTuck: number,
        slackUntil: number,
        params: RaycastParams,
        lastImpactAt: number,
        forgivenAt: number,
    },
    ImpactSystem
))

function ImpactSystem.new(character: Model, params: RaycastParams): System
    return setmetatable({
        character = character,
        parts = RagdollRig.bodyParts(character),
        prev = {},
        lastTuck = 0,
        slackUntil = 0,
        params = params,
        lastImpactAt = -math.huge,
        forgivenAt = -math.huge,
    }, ImpactSystem)
end

-- Скорость меняли скриптом (батут, тормоз, слоумо) — следующий кадр не считать ударом.
function ImpactSystem.reset(self: System)
    table.clear(self.prev)
end

function ImpactSystem._tuck(self: System, torso: BasePart, now: number)
    if now - self.lastTuck < TUCK_COOLDOWN then
        return
    end
    local v = torso.AssemblyLinearVelocity
    if v.Magnitude < 15 then
        return
    end
    local hit = workspace:Raycast(torso.Position, v * TUCK_LOOKAHEAD, self.params)
    if not hit then
        return
    end
    self.lastTuck = now
    local profile = BodyControl.profile()
    for _, name in HANDS do
        local hand = self.character:FindFirstChild(name)
        if hand and hand:IsA("BasePart") then
            local dir = (hit.Position - hand.Position).Unit
            hand:ApplyImpulse(dir * profile.tuckImpulse * hand.AssemblyMass)
        end
    end
    local head = self.character:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        local dir = (torso.Position - head.Position).Unit
        head:ApplyImpulse(dir * profile.tuckImpulse * 0.5 * head.AssemblyMass)
    end
end

-- Шаг кадра. Возвращает удар, если он был.
function ImpactSystem.step(self: System, dt: number, now: number): Impact?
    local torso = BodyControl.torso(self.character)
    if not torso then
        return nil
    end
    self:_tuck(torso, now)

    local torsoBefore = self.prev[torso]
    local g = Vector3.new(0, -workspace.Gravity * dt, 0)
    local torsoDv = 0
    local maxDv, maxPart, maxVec = 0, nil :: BasePart?, Vector3.zero
    for _, p in self.parts do
        local v = p.AssemblyLinearVelocity
        local before = self.prev[p]
        if before then
            local dv = v - before - g
            local m = dv.Magnitude
            if p == torso then
                torsoDv = m
            end
            if m > maxDv then
                maxDv, maxPart, maxVec = m, p, dv
            end
        end
        self.prev[p] = v
    end

    local strength = ImpactLogic.classify(torsoDv, Balance.Body)
    if strength == "None" then
        return nil
    end
    local profile = BodyControl.profile()
    -- Удар по конечности: доп. импульс по направлению удара, тело разворачивает вокруг точки удара.
    if maxPart and maxPart ~= torso and profile.limbImpulseMult > 1 and maxDv > 0 then
        maxPart:ApplyImpulse(maxVec * (profile.limbImpulseMult - 1) * maxPart.AssemblyMass)
    end
    -- Закрутка торса при ударе (Б4): ось ⟂ направлению удара — тело переворачивается через точку удара
    local dvDir = if maxVec.Magnitude > 1e-3 then maxVec.Unit else Vector3.yAxis
    local axis = dvDir:Cross(
        torso.AssemblyLinearVelocity.Magnitude > 1 and torso.AssemblyLinearVelocity.Unit
            or Vector3.zAxis
    )
    if axis.Magnitude > 1e-3 then
        torso.AssemblyAngularVelocity += axis.Unit * profile.impactSpin * (torsoDv / 100)
    end
    self.lastImpactAt = now
    -- 3а: поверхность удара — по лучу против направления Δv от ударившей части
    local hitPart = maxPart or torso
    local material: string? = nil
    local hitPos = hitPart.Position
    local normal: Vector3? = if maxVec.Magnitude > 1e-3 then maxVec.Unit else nil
    if maxVec.Magnitude > 1e-3 then
        local ray = workspace:Raycast(hitPart.Position, -maxVec.Unit * 4, self.params)
        if ray then
            material = CarWreck.materialOf(ray.Instance, ray.Material)
            hitPos = ray.Position
            normal = ray.Normal
        end
    end
    local data = {
        strength = math.clamp(torsoDv / 120, 0.5, 1.5),
        position = hitPos,
        material = material,
        part = hitPart.Name,
        impact = torsoDv,
        speed = torso.AssemblyLinearVelocity.Magnitude,
        normal = normal,
        velocity = torso.AssemblyLinearVelocity,
    }
    if strength == "Heavy" then
        Feedback.play("body_hit_heavy", data)
        if now > self.slackUntil then
            RagdollRig.setSlack(self.character, true, profile)
        end
        self.slackUntil = now + profile.slackTime
    else
        data.strength = 1
        Feedback.play("body_hit_light", data)
    end
    return {
        strength = strength :: ImpactLogic.Strength,
        deltaV = torsoDv,
        part = hitPart,
        material = material,
        speedBefore = if torsoBefore then torsoBefore.Magnitude else 0,
    }
end

-- Удар о помощника (батут, бустер) — не травма: FlightController не ломает кость, если помощник
-- сработал в пределах 0.15 с от удара (касание приходит позже кадра с резким Δv).
function ImpactSystem.forgiveRecent(self: System, now: number)
    self.forgivenAt = now
end

function ImpactSystem.isForgiven(self: System, now: number): boolean
    return now - self.forgivenAt < 0.15
end

-- Конец «обмякания» проверяется каждый кадр.
function ImpactSystem.updateSlack(self: System, now: number)
    if self.slackUntil > 0 and now > self.slackUntil then
        self.slackUntil = 0
        RagdollRig.setSlack(self.character, false, BodyControl.profile())
    end
end

return ImpactSystem
