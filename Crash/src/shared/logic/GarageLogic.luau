--!strict
-- Места гаража (GDD 7.1, 8): общие для машин и кейсов; очередь кейсов при полном гараже.
-- Работает с данными игрока напрямую (таблицы), без game API.

export type Slot = {
    kind: string, -- "Empty" | "Vehicle" | "Case"
    uid: string?,
    tier: string?, -- уровень кейса (contracts §13): Common…Mythic, Robux
    readyAt: number?,
}
export type QueuedCase = { tier: string }
export type Garage = {
    slots: { Slot },
    ownedSlots: number,
    bonusSlots: number?, -- пасс +2 Garage Slots: открыты ПОСЛЕДНИЕ bonusSlots мест массива slots (13, 14)
    caseQueue: { QueuedCase },
    caseInventory: { QueuedCase }, -- решение Даниила: гараж и очередь полны → кейс в инвентарь, не теряется
}

local GarageLogic = {}

-- Место открыто: куплено (1..ownedSlots) или место VIP-пристройки (последние bonusSlots).
function GarageLogic.isOpen(g: Garage, i: number): boolean
    if i < 1 or i > #g.slots then
        return false
    end
    if i <= g.ownedSlots then
        return true
    end
    local bonus = g.bonusSlots or 0
    return bonus > 0 and i > #g.slots - bonus
end

-- Номер самого дальнего открытого места (длина списка мест для клиента).
function GarageLogic.lastOpen(g: Garage): number
    for i = #g.slots, 1, -1 do
        if GarageLogic.isOpen(g, i) then
            return i
        end
    end
    return 0
end

function GarageLogic.firstEmpty(g: Garage): number?
    for i = 1, #g.slots do
        local s = g.slots[i]
        if GarageLogic.isOpen(g, i) and (s == nil or s.kind == "Empty") then
            return i
        end
    end
    return nil
end

-- Кейс встаёт на свободное место (таймер стартует сейчас), в очередь или в инвентарь кейсов.
-- Возвращает "slot" | "queue" | "inventory".
function GarageLogic.addCase(
    g: Garage,
    tier: string,
    now: number,
    unpackSeconds: number,
    queueMax: number
): string
    local i = GarageLogic.firstEmpty(g)
    if i then
        g.slots[i] = { kind = "Case", tier = tier, readyAt = now + unpackSeconds }
        return "slot"
    end
    if #g.caseQueue < queueMax then
        table.insert(g.caseQueue, { tier = tier })
        return "queue"
    end
    table.insert(g.caseInventory, { tier = tier })
    return "inventory"
end

-- Кейсы из очереди занимают освободившиеся места (по порядку). unpackFor(tier) → секунды.
function GarageLogic.drainQueue(g: Garage, now: number, unpackFor: (tier: string) -> number): number
    local moved = 0
    while #g.caseQueue > 0 do
        local i = GarageLogic.firstEmpty(g)
        if not i then
            break
        end
        local c = table.remove(g.caseQueue, 1) :: QueuedCase
        g.slots[i] = {
            kind = "Case",
            tier = c.tier,
            readyAt = now + unpackFor(c.tier),
        }
        moved += 1
    end
    return moved
end

-- Кейс из инвентаря → на свободное место (игрок сам решает, когда). Возвращает номер места или nil.
function GarageLogic.placeFromInventory(
    g: Garage,
    index: number,
    now: number,
    unpackFor: (tier: string) -> number
): number?
    local c = g.caseInventory[index]
    local i = GarageLogic.firstEmpty(g)
    if not c or not i then
        return nil
    end
    table.remove(g.caseInventory, index)
    g.slots[i] = {
        kind = "Case",
        tier = c.tier,
        readyAt = now + unpackFor(c.tier),
    }
    return i
end

function GarageLogic.slotOfVehicle(g: Garage, uid: string): number?
    for i = 1, #g.slots do
        local s = g.slots[i]
        if s and s.kind == "Vehicle" and s.uid == uid and GarageLogic.isOpen(g, i) then
            return i
        end
    end
    return nil
end

return GarageLogic
