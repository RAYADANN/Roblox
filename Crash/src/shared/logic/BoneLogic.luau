--!strict
-- Кости и детали машины (contracts §12): по какой части тела какая кость, цена с лимитом за заход.
-- Чистые функции — их используют клиент (всплывающие суммы) и сервер (итог, проверка).

export type BoneDef = { coins: number, limit: number }
export type ImpactCurve = { RefSpeed: number, Power: number, Min: number, Max: number }
export type ComboStep = { hits: number, mult: number }

local BoneLogic = {}

-- Часть тела (R15 и R6) → тип кости.
local PART_TO_BONE: { [string]: string } = {
    Head = "Skull",
    UpperTorso = "Ribs",
    LowerTorso = "Pelvis",
    Torso = "Ribs",
    LeftUpperArm = "Arm",
    LeftLowerArm = "Arm",
    LeftHand = "Arm",
    RightUpperArm = "Arm",
    RightLowerArm = "Arm",
    RightHand = "Arm",
    ["Left Arm"] = "Arm",
    ["Right Arm"] = "Arm",
    LeftUpperLeg = "Leg",
    LeftLowerLeg = "Leg",
    LeftFoot = "Leg",
    RightUpperLeg = "Leg",
    RightLowerLeg = "Leg",
    RightFoot = "Leg",
    ["Left Leg"] = "Leg",
    ["Right Leg"] = "Leg",
}

-- Очень сильный удар в торс — позвоночник, а не рёбра.
function BoneLogic.boneOf(partName: string, deltaV: number, spineDv: number): string?
    local bone = PART_TO_BONE[partName]
    if bone == "Ribs" and deltaV >= spineDv then
        return "Spine"
    end
    return bone
end

-- Сколько монет даёт ещё одна кость этого типа, если уже сломано `count` за заход (0 — лимит исчерпан).
-- zoneMult — множитель цены по зоне, где сломана кость (глубже — дороже, contracts §13).
function BoneLogic.price(
    bone: string,
    count: number,
    types: { [string]: BoneDef },
    zoneMult: number?,
    impactMult: number?
): number
    local def = types[bone]
    if not def or count >= def.limit then
        return 0
    end
    return math.floor(def.coins * (zoneMult or 1) * (impactMult or 1) + 0.5)
end

-- Множитель цены по силе удара (решение Даниила, 2в): (скорость / RefSpeed)^Power в пределах [Min, Max].
-- Растёт с силой удара — быстрая машина ломает меньше костей, но каждая дороже.
function BoneLogic.impactMult(impactSpeed: number, curve: ImpactCurve): number
    if impactSpeed <= 0 or curve.RefSpeed <= 0 then
        return curve.Min
    end
    return math.clamp((impactSpeed / curve.RefSpeed) ^ curve.Power, curve.Min, curve.Max)
end

function BoneLogic.zoneMult(zoneIndex: number, mults: { number }): number
    if #mults == 0 then
        return 1
    end
    return mults[math.clamp(zoneIndex, 1, #mults)]
end

function BoneLogic.carPartPrice(
    rarity: string,
    coinsPerPart: number,
    rarityMult: { [any]: number }
): number
    return coinsPerPart * (rarityMult[rarity] or 1)
end

-- Серия костей (3а): кость продолжает серию, если с прошлой прошло не больше window.
-- Возвращает новую длину серии (1 — серия началась заново).
function BoneLogic.chainNext(chain: number, lastAt: number, now: number, window: number): number
    if now - lastAt <= window then
        return chain + 1
    end
    return 1
end

-- Множитель денег за серию: последняя ступень, до которой дошла серия (×1 до первой ступени).
function BoneLogic.comboMult(chain: number, steps: { ComboStep }): number
    local mult = 1
    for _, s in steps do
        if chain >= s.hits then
            mult = math.max(mult, s.mult)
        end
    end
    return mult
end

-- CRIT: удар сильнее порога — кость ×critMult.
function BoneLogic.isCrit(impact: number, critImpact: number): boolean
    return impact >= critImpact
end

return BoneLogic
