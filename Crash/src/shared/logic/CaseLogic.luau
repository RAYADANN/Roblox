--!strict
-- Кейсы ядра v3 (GDD-core-v3 §8, contracts §25–§26): смешанные шансы «своя / +1 / +2» (ниже своей
-- никогда), машина по весам профиля, мутация, LUCKY bar (гарантия на N-м открытии), шанс «1 in N».
-- Чистые функции: конфиг (Balance) и случайные числа передаются снаружи — проверяется тестами.

export type Odds = { [string]: number }
export type OpenResult = {
    caseId: string,
    rarity: string,
    vehicleId: string,
    mutation: string,
    better: boolean, -- лучше кейса (сбрасывает LUCKY)
    upgraded: boolean, -- редкость выше кейса («UPGRADE!», §25)
    luckyTriggered: boolean, -- сработала гарантия LUCKY
    luckyCount: number, -- новый счётчик LUCKY этого кейса
    chanceOneIn: number, -- 1 / P(эта машина с этой мутацией) по базовым шансам кейса
}

local CaseLogic = {}

-- Шансы редкостей кейса. luck (зелье удачи) умножает +1/+2 на luckMult, разница берётся из «своей».
function CaseLogic.rarityOdds(
    caseDef: any,
    ladder: { string },
    luck: boolean?,
    luckMult: number?
): Odds
    local own = caseDef.rarity :: string
    local i = table.find(ladder, own)
    if not i then
        return { [own] = 1 } -- Exclusive / Secret: только своя редкость
    end
    local m = if luck then (luckMult or 1) else 1
    local p1 = if ladder[i + 1] then caseDef.odds.plus1 * m else 0
    local p2 = if ladder[i + 2] then caseDef.odds.plus2 * m else 0
    local up = math.min(p1 + p2, 1)
    local scale = if p1 + p2 > 0 then up / (p1 + p2) else 0
    local out: Odds = { [own] = 1 - up }
    if ladder[i + 1] then
        out[ladder[i + 1]] = p1 * scale
    end
    if ladder[i + 2] then
        out[ladder[i + 2]] = p2 * scale
    end
    return out
end

-- Выбор по весам в заданном порядке; r ∈ [0, 1). Возвращает ключ и его долю.
function CaseLogic.pick(
    r: number,
    weights: { [string]: number },
    order: { string }
): (string, number)
    local total = 0
    for _, k in order do
        total += math.max(weights[k] or 0, 0)
    end
    local last, lastP = order[1], 0
    if total <= 0 then
        return last, 0
    end
    local acc = 0
    for _, k in order do
        local p = math.max(weights[k] or 0, 0) / total
        if p > 0 then
            last, lastP = k, p
            acc += p
            if r < acc then
                return k, p
            end
        end
    end
    return last, lastP -- r вышел за сумму из-за округлений
end

-- Мутация обычного кейса: проверяем от самой редкой. chances = { Gold = 0.05, Neon = 0.02, Rainbow = 0.005 }.
function CaseLogic.rollMutation(r: number, chances: { [string]: number }): string
    local acc = 0
    for _, m in { "Rainbow", "Neon", "Gold" } do
        acc += chances[m] or 0
        if r < acc then
            return m
        end
    end
    return "None"
end

-- Гарантированная мутация (Golden Trophy, еженедельный магазин, LUCKY Dragon Egg): веса без «None».
function CaseLogic.rollGuaranteedMutation(r: number, weights: { [string]: number }): string
    local m = CaseLogic.pick(
        r,
        { Gold = weights.Gold or 0, Neon = weights.Neon or 0, Rainbow = weights.Rainbow or 0 },
        { "Gold", "Neon", "Rainbow" }
    )
    return m
end

-- Доля мутации в кейсе (для «1 in N»).
function CaseLogic.mutationChance(
    mutation: string,
    caseDef: any,
    chances: { [string]: number }
): number
    if caseDef.mutationOdds then
        local total = 0
        for _, m in { "Gold", "Neon", "Rainbow" } do
            total += caseDef.mutationOdds[m] or 0
        end
        return if total > 0 then (caseDef.mutationOdds[mutation] or 0) / total else 0
    end
    if mutation == "None" then
        return 1 - (chances.Gold or 0) - (chances.Neon or 0) - (chances.Rainbow or 0)
    end
    return chances[mutation] or 0
end

-- Веса профилей кейса, из которого берётся машина (свои веса кейса или общие Profiles).
local function profileWeights(B: any, caseDef: any): { [string]: number }
    if caseDef.profileWeights then
        return caseDef.profileWeights
    end
    local w = {}
    for name, p in B.Profiles do
        w[name] = p.caseWeight
    end
    return w
end

-- Машина редкости: из кейса этой редкости, по весам профиля. Возвращает id и долю.
function CaseLogic.pickVehicle(B: any, rarity: string, r: number): (string?, number)
    local caseId = B.CaseOfRarity[rarity]
    local ids = caseId and B.CaseVehicles[caseId]
    if not ids or #ids == 0 then
        return nil, 0
    end
    local w = profileWeights(B, B.Cases[caseId])
    local byId: { [string]: number } = {}
    for _, id in ids do
        byId[id] = w[B.Vehicles[id].profile] or 0
    end
    local id, p = CaseLogic.pick(r, byId, ids)
    return id, p
end

-- «1 in N» машины в СВОЁМ кейсе (Index, GDD-core-v3 §10.3): доля своей редкости × вес профиля,
-- мутация не учитывается (любая). 0 — машины нет или кейс её не даёт.
function CaseLogic.vehicleChanceOneIn(B: any, vehicleId: string): number
    local v = B.Vehicles[vehicleId]
    local def = v and B.Cases[v.case]
    local ids = def and B.CaseVehicles[v.case]
    if not ids then
        return 0
    end
    local w = profileWeights(B, def)
    local total = 0
    for _, id in ids do
        total += w[B.Vehicles[id].profile] or 0
    end
    local pRarity = CaseLogic.rarityOdds(def, B.RARITY_LADDER, false)[v.rarity] or 0
    local p = if total > 0 then pRarity * (w[v.profile] or 0) / total else 0
    return if p > 0 then math.max(1, math.floor(1 / p + 0.5)) else 0
end

-- Результат лучше кейса? resetOn = "Better": редкость выше или любая мутация; "Rainbow": только Rainbow.
function CaseLogic.isBetter(
    caseDef: any,
    rarity: string,
    mutation: string,
    ladder: { string }
): boolean
    if caseDef.lucky.resetOn == "Rainbow" then
        return mutation == "Rainbow"
    end
    local a, b = table.find(ladder, rarity), table.find(ladder, caseDef.rarity)
    return (a ~= nil and b ~= nil and a > b) or mutation ~= "None"
end

-- Открыть кейс. rand() → [0, 1). luckyCount — счётчик LUCKY этого кейса до открытия.
function CaseLogic.open(
    B: any,
    caseId: string,
    luckyCount: number,
    luck: boolean,
    rand: () -> number
): OpenResult
    local def = B.Cases[caseId]
    local ladder = B.RARITY_LADDER
    local baseOdds = CaseLogic.rarityOdds(def, ladder, false)
    local odds = CaseLogic.rarityOdds(def, ladder, luck, B.LuckPotionHighMult)
    local rarity = CaseLogic.pick(rand(), odds, B.RARITIES)
    local mutation = if def.mutationOdds
        then CaseLogic.rollGuaranteedMutation(rand(), def.mutationOdds)
        else CaseLogic.rollMutation(rand(), B.Mutations.Chance)
    local vr = rand()

    local count = math.max(math.floor(luckyCount), 0) + 1
    local triggered = false
    if not CaseLogic.isBetter(def, rarity, mutation, ladder) and count >= def.lucky.n then
        triggered = true
        local g = def.lucky.guarantee
        if g == "RarityUp" then
            local i = table.find(ladder, def.rarity)
            rarity = if i and ladder[i + 1] then ladder[i + 1] else rarity
        elseif g == "MutationGold" then
            mutation = CaseLogic.rollGuaranteedMutation(rand(), B.Mutations.Chance)
        elseif g == "Rainbow" then
            mutation = "Rainbow"
        end
    end
    local vehicleId, pVehicle = CaseLogic.pickVehicle(B, rarity, vr)
    local better = CaseLogic.isBetter(def, rarity, mutation, ladder)
    local p = (baseOdds[rarity] or 0)
        * pVehicle
        * CaseLogic.mutationChance(mutation, def, B.Mutations.Chance)
    local own = table.find(ladder, def.rarity)
    local got = table.find(ladder, rarity)
    return {
        caseId = caseId,
        rarity = rarity,
        vehicleId = vehicleId or "",
        mutation = mutation,
        better = better,
        upgraded = own ~= nil and got ~= nil and got > own,
        luckyTriggered = triggered,
        luckyCount = if better then 0 else count,
        chanceOneIn = if p > 0 then math.max(1, math.floor(1 / p + 0.5)) else 0,
    }
end

-- Цена ускорения: за каждую начатую оставшуюся минуту.
function CaseLogic.speedUpCost(remainingSeconds: number, perMinute: number): number
    if remainingSeconds <= 0 then
        return 0
    end
    return math.ceil(remainingSeconds / 60) * perMinute
end

-- Перевод кейсов зон (сохранения до 2б) в уровни магазина 2б: зона 1 → Common, 2 → Rare, …,
-- золотой — на уровень выше. Нужен только миграции v1→v2.
function CaseLogic.tierFromZone(zoneIndex: number, golden: boolean, tiers: { string }): string
    local i = math.clamp(math.floor(zoneIndex) + (if golden then 1 else 0), 1, #tiers)
    return tiers[i]
end

return CaseLogic
