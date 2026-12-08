--!strict
-- Ворота по рангу (GDD-core-v3 §4.1, contracts §26 Q1/Q2/Q4). Ранг машины = ранг редкости + мутация
-- (Gold/Neon +1, Rainbow +2; у Exclusive не поднимает) + Drill (R6 +1, R12 +2), потолок 8.
-- Зона N пускает машину ранга ≥ GateRank зоны. Решает сервер; клиент только показывает и отскакивает.

local GateLogic = {}

-- Бонус Drill за число перерождений: наибольший порог, до которого дошёл игрок.
function GateLogic.drill(rebirths: number, drillTable: { [number]: number }): number
    local best = 0
    for need, bonus in drillTable do
        if rebirths >= need then
            best = math.max(best, bonus)
        end
    end
    return best
end

function GateLogic.vehicleRank(B: any, rarity: string, mutation: string, rebirths: number): number
    local rd = B.Rarity[rarity]
    local rank = if rd then rd.rank else 1
    if rarity == "Exclusive" then
        rank = B.Gates.ExclusiveRank
    else
        rank += B.Mutations.GateBonus[mutation] or 0
    end
    rank += GateLogic.drill(rebirths, B.Rebirth.Drill)
    return math.clamp(rank, 1, B.Gates.MaxRank)
end

-- Самая глубокая зона, куда пускает ранг (зоны идут подряд: запертая зона закрывает все ниже).
function GateLogic.reachZone(zones: { any }, rank: number): number
    local reach = 1
    for _, z in zones do
        if z.gateRank <= rank then
            reach = math.max(reach, z.index)
        else
            break
        end
    end
    return reach
end

function GateLogic.isBlocked(zoneIndex: number, reach: number): boolean
    return zoneIndex > reach
end

-- Минимальный ранг редкости (по лестнице) для зоны — «Need a <RARITY> ride».
function GateLogic.rarityForZone(B: any, zoneIndex: number): string?
    local z = B.Zones[zoneIndex]
    if not z then
        return nil
    end
    for _, r in B.RARITY_LADDER do
        if B.Rarity[r].rank >= z.gateRank then
            return r
        end
    end
    return nil
end

-- §31: скорость тела после прохода ворот = max(текущая, GateLaunchSpeed, entrySpeed × k), не выше maxSpeed.
-- entrySpeed — скорость вылета машины захода: быстрые/прокачанные машины уходят глубже в зонах 4–8.
-- Тело ворота никогда не тормозят (если оно уже быстрее maxSpeed — скорость не трогаем).
function GateLogic.launchSpeed(
    current: number,
    gateLaunchSpeed: number,
    entrySpeed: number,
    k: number,
    maxSpeed: number
): number
    local want = math.max(current, gateLaunchSpeed, entrySpeed * k)
    return math.min(want, math.max(maxSpeed, current))
end

return GateLogic
