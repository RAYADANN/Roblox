--!strict
-- Чистая логика монетизации (без game API): журнал покупок, множители и бусты денег, N (цена кейса
-- следующих ворот), Open Now, «кейс своей редкости», схема данных магазина в сохранении.
-- Конфиги передаются снаружи (M = Monetization, B = Balance) — так модуль тестируется в Lune.

local MonetLogic = {}

export type Shop = {
    ledger: { string }, -- последние PurchaseId (ProcessReceipt): двойной выдачи нет
    passes: { [string]: boolean }, -- геймпассы (кэш UserOwnsGamePassAsync + покупки в сессии)
    cosmetics: { [string]: boolean },
    equipped: { [string]: string }, -- категория → id ("" — ничего)
    x2Remaining: number, -- личный x2 Cash: секунд осталось (пока игрок офлайн)
    x2EndsAt: number, -- личный x2 Cash: os.time конца (пока игрок онлайн; 0 — нет)
    openNowCredits: { [string]: number }, -- минуты ("5","15","45","90") → сколько
    packs: { [string]: boolean }, -- купленные «раз в жизни»
    purchases: { [string]: number }, -- статистика: ключ товара → раз
    robuxSpent: number,
    firstJoinAt: number,
    rebirth1At: number,
    vipFreeDay: number, -- UTC-день последнего бесплатного Open Now (VIP)
    daily: { lastDay: number, streak: number, cycles: number },
    playtime: { day: number, seconds: number, at: number, claimed: { [string]: boolean } },
    groupClaimed: boolean,
    settings: { [string]: any }, -- только изменённые игроком; остальное — по умолчанию
}

function MonetLogic.defaultShop(M: any): Shop
    return {
        ledger = {},
        passes = {},
        cosmetics = {},
        equipped = table.clone(M.DefaultEquipped),
        x2Remaining = 0,
        x2EndsAt = 0,
        openNowCredits = {},
        packs = {},
        purchases = {},
        robuxSpent = 0,
        firstJoinAt = 0,
        rebirth1At = 0,
        vipFreeDay = -1,
        daily = { lastDay = -1, streak = 0, cycles = 0 },
        playtime = { day = -1, seconds = 0, at = 0, claimed = {} },
        groupClaimed = false,
        settings = {},
    }
end

local function num(v: any, default: number): number
    local n = tonumber(v)
    return if n and n == n then n else default
end

-- Привести (старые/битые) данные магазина к схеме. Никогда не падает.
function MonetLogic.sanitizeShop(M: any, raw: any): Shop
    local d = MonetLogic.defaultShop(M)
    if typeof(raw) ~= "table" then
        return d
    end
    for _, k in { "passes", "cosmetics", "packs", "settings" } do
        if typeof(raw[k]) == "table" then
            (d :: any)[k] = raw[k]
        end
    end
    if typeof(raw.ledger) == "table" then
        for _, id in raw.ledger do
            if typeof(id) == "string" then
                table.insert(d.ledger, id)
            end
        end
    end
    if typeof(raw.equipped) == "table" then
        for _, cat in M.CosmeticCategories do
            local v = raw.equipped[cat]
            local def = M.Cosmetics[v]
            if typeof(v) == "string" and (v == "" or (def and def.category == cat)) then
                d.equipped[cat] = v
            end
        end
    end
    if typeof(raw.openNowCredits) == "table" then
        for k, v in raw.openNowCredits do
            d.openNowCredits[tostring(k)] = math.max(math.floor(num(v, 0)), 0)
        end
    end
    if typeof(raw.purchases) == "table" then
        d.purchases = raw.purchases
    end
    d.x2Remaining = math.max(num(raw.x2Remaining, 0), 0)
    d.x2EndsAt = math.max(num(raw.x2EndsAt, 0), 0)
    d.robuxSpent = math.max(num(raw.robuxSpent, 0), 0)
    d.firstJoinAt = num(raw.firstJoinAt, 0)
    d.rebirth1At = num(raw.rebirth1At, 0)
    d.vipFreeDay = num(raw.vipFreeDay, -1)
    if typeof(raw.daily) == "table" then
        d.daily = {
            lastDay = num(raw.daily.lastDay, -1),
            streak = math.clamp(math.floor(num(raw.daily.streak, 0)), 0, 7),
            cycles = math.max(math.floor(num(raw.daily.cycles, 0)), 0),
        }
    end
    if typeof(raw.playtime) == "table" then
        d.playtime = {
            day = num(raw.playtime.day, -1),
            seconds = math.max(num(raw.playtime.seconds, 0), 0),
            at = 0, -- отсчёт начинается при входе
            claimed = if typeof(raw.playtime.claimed) == "table" then raw.playtime.claimed else {},
        }
    end
    d.groupClaimed = raw.groupClaimed == true
    return d
end

-- ─── Журнал покупок ─────────────────────────────────────────────────────────────────────────────
function MonetLogic.ledgerHas(ledger: { string }, purchaseId: string): boolean
    return table.find(ledger, purchaseId) ~= nil
end

-- Записать PurchaseId. false — уже был (выдавать НЕЛЬЗЯ). Старые записи вытесняются (FIFO).
function MonetLogic.ledgerAdd(ledger: { string }, purchaseId: string, max: number): boolean
    if table.find(ledger, purchaseId) then
        return false
    end
    table.insert(ledger, purchaseId)
    while #ledger > max do
        table.remove(ledger, 1)
    end
    return true
end

-- ─── Множители денег (contracts §29: всё перемножается) ──────────────────────────────────────────
-- Постоянный: пасс 2x Cash × VIP.
function MonetLogic.permanentMult(M: any, passes: { [string]: boolean }): number
    local E = M.PassEffects
    return (if passes.Pass2xCash then E.CashMult else 1)
        * (if passes.PassVIP then E.VipCashMult else 1)
end

-- Временный в момент t: личный x2 × серверный x2.
function MonetLogic.tempMult(
    M: any,
    t: number,
    personalEndsAt: number,
    serverEndsAt: number
): number
    return (if t < personalEndsAt then M.Boosts.PersonalX2 else 1)
        * (if t < serverEndsAt then M.Boosts.ServerX2 else 1)
end

-- ∫ tempMult dt на [t0, t1] — касса гаража точна, даже если буст кончился между пересчётами.
function MonetLogic.integrateTemp(
    M: any,
    t0: number,
    t1: number,
    personalEndsAt: number,
    serverEndsAt: number
): number
    if t1 <= t0 then
        return 0
    end
    local cuts = { t0, t1 }
    for _, e in { personalEndsAt, serverEndsAt } do
        if e > t0 and e < t1 then
            table.insert(cuts, e)
        end
    end
    table.sort(cuts)
    local total = 0
    for i = 1, #cuts - 1 do
        local a, b = cuts[i], cuts[i + 1]
        total += (b - a) * MonetLogic.tempMult(M, (a + b) / 2, personalEndsAt, serverEndsAt)
    end
    return total
end

-- Продлить таймер буста: время складывается.
function MonetLogic.extend(endsAt: number, now: number, seconds: number): number
    return math.max(endsAt, now) + seconds
end

-- Личный x2 тикает только в игре: выход — таймер замирает (остаток), вход — продолжается с остатка.
-- Если сервер упал без выхода, остаток считается от сохранённого x2EndsAt (теряется только время падения).
function MonetLogic.x2Pause(shop: Shop, now: number)
    shop.x2Remaining = math.max(shop.x2EndsAt - now, 0) + shop.x2Remaining
    shop.x2EndsAt = 0
end

function MonetLogic.x2Resume(shop: Shop, now: number)
    local remaining = shop.x2Remaining + math.max(shop.x2EndsAt - now, 0)
    shop.x2Remaining = 0
    shop.x2EndsAt = if remaining > 0 then now + remaining else 0
end

-- Офлайн-доход: ставка и лимит с учётом пасса 2x Offline.
function MonetLogic.offlineParams(M: any, B: any, passes: { [string]: boolean }): (number, number)
    if passes.PassDoubleOffline then
        return M.PassEffects.OfflineRate, M.PassEffects.OfflineMaxSeconds
    end
    return B.Income.OfflineRate, B.Income.OfflineMaxSeconds
end

-- ─── N: цена кейса следующих ворот ──────────────────────────────────────────────────────────────
function MonetLogic.deepestZone(zonesUnlocked: { [string]: boolean }): number
    local deepest = 1
    for k, on in zonesUnlocked do
        local n = tonumber(k)
        if on and n and n > deepest then
            deepest = n
        end
    end
    return deepest
end

function MonetLogic.nextGateCase(M: any, deepestZone: number): string
    return M.NextGateCase[deepestZone] or M.NextGateCaseDefault
end

function MonetLogic.nextGateCash(M: any, B: any, deepestZone: number): number
    local def = B.Cases[MonetLogic.nextGateCase(M, deepestZone)]
    return if def then def.price else 0
end

function MonetLogic.cashAmount(fraction: number, N: number): number
    return math.max(math.floor(fraction * N + 0.5), 0)
end

-- ─── Open Now ───────────────────────────────────────────────────────────────────────────────────
-- Товар Open Now по остатку таймера: самый дешёвый, чьих минут хватает (дольше 90 мин — самый большой).
function MonetLogic.openNowProduct(M: any, remainingSeconds: number): (string?, number)
    local best: any = nil
    local largest: any = nil
    for key, p in M.Products do
        local m = p.grant.openNowMinutes
        if m then
            if largest == nil or m > largest.m then
                largest = { key = key, m = m }
            end
            if remainingSeconds <= m * 60 and (best == nil or m < best.m) then
                best = { key = key, m = m }
            end
        end
    end
    local pick = best or largest
    if not pick then
        return nil, 0
    end
    return pick.key, pick.m
end

-- Кредит Open Now, которого хватает на остаток (самый маленький из подходящих). nil — нет.
function MonetLogic.pickCredit(credits: { [string]: number }, remainingSeconds: number): string?
    local best: number? = nil
    for k, count in credits do
        local m = tonumber(k)
        if m and count > 0 and remainingSeconds <= m * 60 and (best == nil or m < best) then
            best = m
        end
    end
    return if best then tostring(best) else nil
end

-- Какой кейс открыть кредитом из минут m: номер слота с наибольшим остатком, который ≤ m мин;
-- preferred — слот, который игрок выбрал сам. cases = { [slot] = remainingSeconds }.
function MonetLogic.pickCaseForCredit(
    cases: { [number]: number },
    minutes: number,
    preferred: number?
): number?
    if
        preferred
        and cases[preferred]
        and cases[preferred] > 0
        and cases[preferred] <= minutes * 60
    then
        return preferred
    end
    local best, bestRemaining = nil, -1
    for slot, remaining in cases do
        if remaining > 0 and remaining <= minutes * 60 and remaining > bestRemaining then
            best, bestRemaining = slot, remaining
        end
    end
    return best
end

-- ─── «Кейс своей редкости» (Daily день 4, подарок 60 мин) ─────────────────────────────────────────
-- Кейс самой высокой редкости, что есть у игрока, но не Golden Trophy и не закрытый перерождением.
function MonetLogic.ownRarityCase(B: any, rarities: { string }, rebirths: number): string
    local bestRank = 1
    for _, r in rarities do
        local rd = B.Rarity[r]
        if rd and r ~= "Exclusive" and r ~= "Secret" and rd.rank > bestRank then
            bestRank = rd.rank
        elseif r == "Exclusive" and bestRank < B.Rarity.Legendary.rank then
            bestRank = B.Rarity.Legendary.rank -- Exclusive = ранг 5 → кейс Legendary
        end
    end
    local pick = B.CASE_ORDER[1]
    for _, caseId in B.CASE_ORDER do
        local def = B.Cases[caseId]
        if
            def.price > 0
            and def.rebirthRequired <= rebirths
            and B.Rarity[def.rarity].rank <= bestRank
        then
            pick = caseId
        end
    end
    return pick
end

-- ─── Паки «раз в жизни» ──────────────────────────────────────────────────────────────────────────
-- Конец окна показа (0 — пак недоступен: куплен, окно не началось или прошло).
function MonetLogic.packEndsAt(def: any, shop: Shop, now: number): number
    if not def.once or shop.packs[def.key] then
        return if def.once then 0 else math.huge
    end
    if not def.windowFrom then
        return math.huge
    end
    local from = if def.windowFrom == "firstJoin" then shop.firstJoinAt else shop.rebirth1At
    if from <= 0 then
        return 0
    end
    local ends = from + (def.windowSeconds or 0)
    return if now < ends then ends else 0
end

return MonetLogic
