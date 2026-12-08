--!strict
-- Магазины (contracts §13): еженедельный набор машин и правила продажи. Чистые функции без game API:
-- одинаковый результат на сервере, клиенте и в тестах.

export type WeeklyOffer = {
    index: number, -- 1..Count, совпадает с Pedestal_W<index>
    vehicleId: string,
    rarity: string,
    mutation: string,
    robuxPrice: number,
}

local ShopLogic = {}

local WEEK = 7 * 86400
local FIRST_MONDAY = 4 * 86400 -- 1970-01-01 — четверг; первая неделя с понедельника 00:00 UTC

-- Номер недели UTC (смена в понедельник 00:00 UTC).
function ShopLogic.weekIndex(unixTime: number): number
    return math.floor((unixTime - FIRST_MONDAY) / WEEK)
end

-- Когда закончится неделя (unix-время начала следующей).
function ShopLogic.weekEndsAt(week: number): number
    return FIRST_MONDAY + (week + 1) * WEEK
end

-- Детерминированный генератор (LCG), чтобы набор не зависел от Random движка и совпадал везде.
local function lcg(seed: number): () -> number
    local state = seed % 2147483647
    if state <= 0 then
        state += 2147483646
    end
    return function(): number
        state = (state * 48271) % 2147483647
        return (state - 1) / 2147483646
    end
end

-- Набор недели: count машин из pool (vehicleId → rarity, только rarities), каждая с мутацией.
-- Машины не повторяются, пока в пуле хватает разных; одинаковые машины получают разные мутации.
function ShopLogic.weeklyOffers(
    week: number,
    seed: number,
    count: number,
    pool: { [string]: string },
    rarities: { string },
    mutations: { string },
    robuxPrice: { [string]: number }
): { WeeklyOffer }
    local allowed: { [string]: boolean } = {}
    for _, r in rarities do
        allowed[r] = true
    end
    local ids: { string } = {}
    for id, rarity in pool do
        if allowed[rarity] then
            table.insert(ids, id)
        end
    end
    table.sort(ids)
    local offers: { WeeklyOffer } = {}
    if #ids == 0 or #mutations == 0 then
        return offers
    end
    local rnd = lcg(week * 1000003 + seed)
    local left = table.clone(ids)
    local used: { [string]: boolean } = {}
    for i = 1, count do
        if #left == 0 then
            left = table.clone(ids)
        end
        local id = table.remove(left, 1 + math.floor(rnd() * #left)) :: string
        local mutation = mutations[1 + math.floor(rnd() * #mutations)]
        -- одинаковая пара «машина + мутация» в одной неделе — берём следующую мутацию
        for _ = 1, #mutations do
            if not used[id .. mutation] then
                break
            end
            local k = (table.find(mutations, mutation) :: number) % #mutations + 1
            mutation = mutations[k]
        end
        used[id .. mutation] = true
        local rarity = pool[id]
        table.insert(offers, {
            index = i,
            vehicleId = id,
            rarity = rarity,
            mutation = mutation,
            robuxPrice = robuxPrice[rarity] or 0,
        })
    end
    return offers
end

-- Можно ли продать машину: она есть, не последняя и не выбрана для захода. Возвращает ключ ошибки или nil.
function ShopLogic.sellError(vehicleCount: number, owned: boolean, isSelected: boolean): string?
    if not owned then
        return "notice.no_vehicle"
    end
    if vehicleCount <= 1 then
        return "notice.cant_sell_last"
    end
    if isSelected then
        return "notice.cant_sell_selected"
    end
    return nil
end

return ShopLogic
