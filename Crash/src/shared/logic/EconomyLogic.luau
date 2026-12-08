--!strict
-- Монеты (GDD 8, 9.1, 9.3, 10; contracts §13): награда за заход, цены мест, продажа машин.

local EconomyLogic = {}

function EconomyLogic.rebirthMult(rebirths: number, perRebirth: number): number
    return 1 + math.max(rebirths, 0) * perRebirth
end

-- Монеты за заход = за глубину + за удары × множитель лучшего комбо; всё × перерождение.
function EconomyLogic.runCoins(
    depthStuds: number,
    hits: number,
    bestCombo: number,
    comboMultPerPoint: number,
    coinsPerStud: number,
    coinsPerHit: number,
    rebirthMult: number
): number
    local comboMult = 1 + math.max(bestCombo, 0) * comboMultPerPoint
    local raw = math.max(depthStuds, 0) * coinsPerStud + math.max(hits, 0) * coinsPerHit * comboMult
    return math.floor(raw * rebirthMult + 0.5)
end

export type ZoneSpan = { topDepth: number, bottomDepth: number }

-- Деньги за глубину по зонам (калибровка v2, 02.11): каждый метр в зоне i стоит perMeter[i],
-- плюс бонус bonus[stopZone] за зону остановки (зона — главный множитель денег, balance-v3 §1.4).
-- stopZone — зона для денег по серверу (не глубже разрешённой). Без множителя денег.
function EconomyLogic.zoneCoins(
    depth: number,
    zones: { ZoneSpan },
    perMeter: { number },
    bonus: { number },
    stopZone: number
): number
    local d = math.max(depth, 0)
    local sum = 0
    for i, z in zones do
        if d > z.topDepth then
            local rate = perMeter[math.clamp(i, 1, math.max(#perMeter, 1))] or 0
            sum += (math.min(d, z.bottomDepth) - z.topDepth) * rate
        end
    end
    if #bonus > 0 and stopZone >= 1 then
        sum += bonus[math.clamp(stopZone, 1, #bonus)]
    end
    return sum
end

export type BandPay = { Lo: number, Hi: number, Base: number, Slope: number }

-- Деньги за зону по полосе скорости (balance-v3 §1.3–1.4, speed bands 02.11): f — доля полосы скорости зоны
-- остановки: (speed / BaseSpeed ранга зоны − Lo) / (Hi − Lo), 0..1. Множитель = (Base + Slope f) / (то же при f
-- машины Lv1 с таймингом Good), т. е. Lv1 Good = 1 (цели §1.4 не меняются), Lv10 / Perfect / мутация — больше.
-- speed — скорость вылета машины захода (сервер), zoneIndex — зона для денег.
function EconomyLogic.bandPayMult(B: any, speed: number, zoneIndex: number): number
    local band: BandPay = B.Rewards.BandPay
    local zone = B.Zones[math.clamp(zoneIndex, 1, #B.Zones)]
    local ladder = B.RARITY_LADDER
    local base = B.Rarity[ladder[#ladder]].baseSpeed -- зоны глубже Mythic — полоса Mythic (balance-v3 §1.3)
    for _, r in ladder do
        if B.Rarity[r].rank >= (zone and zone.gateRank or 1) then
            base = B.Rarity[r].baseSpeed
            break
        end
    end
    local function frac(ratio: number): number
        return math.clamp((ratio - band.Lo) / (band.Hi - band.Lo), 0, 1)
    end
    local f = frac(math.max(speed, 0) / base)
    local fRef = frac(1 + B.Timing.GoodBonus)
    return (band.Base + band.Slope * f) / (band.Base + band.Slope * fRef)
end

-- Сервер не верит числу ударов: не больше maxPerSecond в секунду полёта.
function EconomyLogic.clampHits(hits: number, flightTime: number, maxPerSecond: number): number
    return math.clamp(math.floor(hits), 0, math.ceil(math.max(flightTime, 0) * maxPerSecond))
end

-- Цена следующего места при ownedSlots открытых.
function EconomyLogic.slotPrice(
    ownedSlots: number,
    startSlots: number,
    basePrice: number,
    growth: number
): number
    return math.floor(basePrice * growth ^ math.max(ownedSlots - startSlots, 0) + 0.5)
end

-- Цена продажи машины: база редкости × мутация × (1 + levelBonus × (уровень − 1)).
function EconomyLogic.sellPrice(
    rarityPrice: number,
    mutationMult: number,
    level: number,
    levelBonus: number
): number
    return math.floor(rarityPrice * mutationMult * (1 + levelBonus * math.max(level - 1, 0)) + 0.5)
end

return EconomyLogic
