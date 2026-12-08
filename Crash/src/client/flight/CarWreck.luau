--!strict
-- Машина после разделения (contracts §12): сильный удар корпуса о препятствие отрывает деталь
-- Debris_* (её сварку к Body) — за деталь деньги × редкость. Сервер рвёт сварку для всех и платит.
-- Удар без отрыва (деталей не осталось) — Feedback car_hit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BoneLogic = require(ReplicatedStorage.shared.logic.BoneLogic)
local BreakFeed = require(script.Parent.BreakFeed)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Net = require(script.Parent.Parent.net.NetClient)

local CarWreck = {}
CarWreck.__index = CarWreck

export type Wreck = typeof(setmetatable(
    {} :: {
        runId: number,
        body: BasePart,
        model: Model,
        rarity: string,
        prev: Vector3?,
        last: number,
        params: RaycastParams,
        broken: number,
        opts: Opts,
    },
    CarWreck
))

-- v3: деталь × редкость × зона машины × множитель денег; платят только первые partLimit деталей (PARTS).
export type Opts = { moneyMult: number, partLimit: number, zoneOf: (y: number) -> number }

local rng = Random.new()

-- Материал для звука/VFX: строковый атрибут Material препятствия (Wood/Metal/Rubber/Rock/Glass/Dirt)
-- на детали или её предке-модели, иначе Enum.Material детали.
function CarWreck.materialOf(inst: Instance, fallback: Enum.Material): string
    local cur: Instance? = inst
    for _ = 1, 4 do
        if not cur or cur == workspace then
            break
        end
        local a = cur:GetAttribute("Material")
        if typeof(a) == "string" then
            return a
        end
        cur = cur.Parent
    end
    return fallback.Name
end
local materialOf = CarWreck.materialOf

local function rayParams(model: Model): RaycastParams
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ignore: { Instance } = { model }
    local char = game:GetService("Players").LocalPlayer.Character
    if char then
        table.insert(ignore, char)
    end
    p.FilterDescendantsInstances = ignore
    return p
end

-- Скорости поменял скрипт (слоумо) — следующий кадр не удар.
function CarWreck.reset(self: Wreck)
    self.prev = nil
end

function CarWreck.new(
    runId: number,
    model: Model,
    body: BasePart,
    rarity: string,
    opts: Opts?
): Wreck
    return setmetatable({
        runId = runId,
        body = body,
        model = model,
        rarity = rarity,
        prev = nil,
        last = 0,
        params = rayParams(model),
        broken = 0,
        opts = opts or {
            moneyMult = 1,
            partLimit = 99,
            zoneOf = function(_y: number)
                return 1
            end,
        },
    }, CarWreck)
end

local function attachedDebris(model: Model): { BasePart }
    local list = {}
    for _, d in model:GetDescendants() do
        if d:IsA("WeldConstraint") then
            local p = if d.Part1 and string.sub(d.Part1.Name, 1, 7) == "Debris_"
                then d.Part1
                else d.Part0
            if p and string.sub(p.Name, 1, 7) == "Debris_" then
                table.insert(list, p)
            end
        end
    end
    return list
end

local function detach(model: Model, part: BasePart)
    for _, d in model:GetDescendants() do
        if d:IsA("WeldConstraint") and (d.Part0 == part or d.Part1 == part) then
            d:Destroy()
        end
    end
    part.Massless = false
end

function CarWreck.step(self: Wreck, dt: number, now: number)
    if not self.body.Parent then
        return
    end
    local v = self.body.AssemblyLinearVelocity
    local prev = self.prev
    self.prev = v
    if not prev then
        return
    end
    local C = Balance.CarParts
    local dvVec = v - prev - Vector3.new(0, -workspace.Gravity * dt, 0)
    local dv = dvVec.Magnitude
    if dv < C.MinImpactDv or now - self.last < C.Cooldown then
        return
    end
    -- 3а: поверхность удара (для звука/VFX) — атрибут Material препятствия, иначе материал детали
    local material: string? = nil
    local hitPos = self.body.Position
    local normal: Vector3? = if dv > 1e-3 then dvVec.Unit else nil
    local ray = workspace:Raycast(self.body.Position, -dvVec.Unit * 8, self.params)
    if ray then
        material = materialOf(ray.Instance, ray.Material)
        hitPos = ray.Position
        normal = ray.Normal
    end
    local debris = attachedDebris(self.model)
    if #debris == 0 or self.broken >= self.opts.partLimit then
        -- деталей не осталось — просто удар машины
        self.last = now
        Feedback.play("car_hit", {
            strength = math.clamp(dv / 80, 0.5, 1.5),
            position = hitPos,
            material = material,
            rarity = self.rarity,
            impact = dv,
            normal = normal,
            velocity = v,
        })
        return
    end
    self.last = now
    local part = debris[rng:NextInteger(1, #debris)]
    detach(self.model, part)
    part.AssemblyLinearVelocity = v
        + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.3, 1), rng:NextNumber(-1, 1)) * 15
    self.broken += 1
    local amount = math.floor(
        BoneLogic.carPartPrice(self.rarity, C.CoinsPerPart, C.RarityMult)
                * BoneLogic.zoneMult(self.opts.zoneOf(self.body.Position.Y), Balance.Bones.ZoneMult)
                * self.opts.moneyMult
            + 0.5
    )
    Net.CarPartBroken.Fire({ runId = self.runId, part = part.Name })
    BreakFeed.push("car", part.Name, amount, part.Position)
    Feedback.play("car_part", {
        strength = math.clamp(dv / 80, 0.5, 1.5),
        position = part.Position,
        part = part.Name,
        rarity = self.rarity,
        impact = dv,
        material = material or part.Material.Name,
        normal = normal,
        velocity = v,
    })
end

return CarWreck
