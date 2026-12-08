--!strict
-- Прогрессия ядра v3 (GDD-core-v3 §5, §7, §10): скорость и цена прокачки, доход гаража, офлайн,
-- Index, перерождение, множитель денег. Чистые функции, конфиг передаётся снаружи.

local ProgressLogic = {}

-- SPEED = база редкости × профиль × (1 + 0.022 × (Lv − 1)) × мутация (тайминг — при вылете).
function ProgressLogic.speed(B: any, vehicleId: string, level: number, mutation: string): number
    local v = B.Vehicles[vehicleId]
    local base = if v then v.speed else B.Rarity.Common.baseSpeed
    local lv = math.clamp(math.floor(level), 1, B.Upgrade.MaxLevel)
    return base * (1 + B.Upgrade.SpeedPerLevel * (lv - 1)) * (B.Mutations.SpeedMult[mutation] or 1)
end

-- Цена перехода Lv → Lv+1; nil — максимум.
function ProgressLogic.upgradeCost(B: any, rarity: string, level: number): number?
    if level >= B.Upgrade.MaxLevel then
        return nil
    end
    local rd = B.Rarity[rarity] or B.Rarity.Common
    return math.floor(rd.upgradeBase * B.Upgrade.CostGrowth ^ (math.max(level, 1) - 1) + 0.5)
end

-- Множитель денег от перерождений: 1 + 0.5 × R.
function ProgressLogic.rebirthMult(B: any, rebirths: number): number
    return 1 + math.max(rebirths, 0) * B.Rebirth.MoneyPerRebirth
end

-- Index: +2 % за уникальную машину, +10 % за полный набор кейса. discovered[vehicleId] = true.
function ProgressLogic.indexInfo(
    B: any,
    discovered: { [string]: boolean }
): (number, number, number)
    local unique, sets = 0, 0
    for _, ids in B.CaseVehicles do
        local all = true
        for _, id in ids do
            if discovered[id] then
                unique += 1
            else
                all = false
            end
        end
        if all and #ids > 0 then
            sets += 1
        end
    end
    local mult = 1 + unique * B.Index.PerVehicle + sets * B.Index.PerSet
    return mult, unique, sets
end

-- Доход машины на слоте, $/с: база редкости × Star × мутация × перерождение × Index × VIP.
function ProgressLogic.vehicleIncome(
    B: any,
    vehicleId: string,
    mutation: string,
    moneyMult: number,
    vip: boolean
): number
    local v = B.Vehicles[vehicleId]
    if not v then
        return 0
    end
    return v.income
        * (B.Mutations.IncomeMult[mutation] or 1)
        * moneyMult
        * (if vip then B.Income.VipMult else 1)
end

-- Офлайн-доход: доля OfflineRate, не больше OfflineMaxSeconds, меньше OfflineMinSeconds — 0.
-- rate/maxSeconds — свои (пасс 2x Offline Earnings), иначе из Balance.Income.
function ProgressLogic.offlineEarnings(
    B: any,
    incomePerSec: number,
    awaySeconds: number,
    rate: number?,
    maxSeconds: number?
): number
    local I = B.Income
    if awaySeconds < I.OfflineMinSeconds or incomePerSec <= 0 then
        return 0
    end
    return math.floor(
        incomePerSec
            * (rate or I.OfflineRate)
            * math.min(awaySeconds, maxSeconds or I.OfflineMaxSeconds)
    )
end

-- Цена следующего перерождения (R = rebirths + 1); nil — больше нет.
function ProgressLogic.rebirthCost(B: any, rebirths: number): number?
    return B.Rebirth.Costs[rebirths + 1]
end

-- Причина, почему нельзя переродиться (ключ notice.*), или nil.
function ProgressLogic.rebirthError(
    B: any,
    rebirths: number,
    coins: number,
    reachedZone: boolean
): string?
    local cost = ProgressLogic.rebirthCost(B, rebirths)
    if not cost then
        return "notice.rebirth_max"
    end
    if not reachedZone then
        return "notice.rebirth_need_zone"
    end
    if coins < cost then
        return "notice.not_enough_coins"
    end
    return nil
end

-- Цена следующего места гаража; nil — все места открыты.
function ProgressLogic.slotPrice(B: any, ownedSlots: number): number?
    local G = B.Garage
    if ownedSlots >= G.MaxSlots then
        return nil
    end
    return G.SlotPrices[ownedSlots - G.StartSlots + 1] or G.SlotPrices[#G.SlotPrices]
end

-- Цена продажи; nil — не продаётся (Exclusive).
function ProgressLogic.sellPrice(B: any, rarity: string, mutation: string, level: number): number?
    local rd = B.Rarity[rarity]
    if not rd or not rd.sell then
        return nil
    end
    local S = B.Sell
    return math.floor(
        rd.sell * (S.MutationMult[mutation] or 1) * (1 + S.LevelBonus * math.max(level - 1, 0))
            + 0.5
    )
end

-- Сколько деталей машины платят за заход (PARTS → число деталей редкости).
function ProgressLogic.partCount(B: any, vehicleId: string): number
    local v = B.Vehicles[vehicleId]
    return if v then v.partCount else 3
end

return ProgressLogic
