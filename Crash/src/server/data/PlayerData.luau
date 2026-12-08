--!strict
-- Схема сохранения игрока (GDD 8–10, contracts §13). VERSION растёт при любом несовместимом изменении схемы;
-- migrate() приводит старые данные к текущей версии. Отсутствующие поля заполняет Reconcile
-- ProfileStore из TEMPLATE, поэтому новое поле = добавить его в TEMPLATE.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local CaseLogic = require(ReplicatedStorage.shared.logic.CaseLogic)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)

export type VehicleData = { uid: string, vehicleId: string, mutation: string, level: number }
export type SlotData = {
    kind: string,
    uid: string?,
    tier: string?, -- v3: CaseId кейса (JunkCrate…GoldenTrophy); имя поля осталось с 2б
    readyAt: number?,
}
export type QueuedCase = { tier: string }
export type Data = {
    version: number,
    coins: number,
    ownedSlots: number, -- куплено мест (6..Balance.Garage.MaxSlots)
    bonusSlots: number, -- места VIP-пристройки (пасс +2 Garage Slots): 0 или 2, это последние места slots
    slots: { SlotData }, -- всегда Balance.Garage.TotalSlots (14) записей; закрытые места пустые
    caseQueue: { QueuedCase },
    caseInventory: { QueuedCase }, -- гараж и очередь полны → сюда (решение Даниила)
    vehicles: { VehicleData },
    selectedUid: string?,
    nextUid: number,
    bestDepth: number, -- studs
    runsCompleted: number,
    zonesUnlocked: { [string]: boolean }, -- ключи "1", "2"… (строки — DataStore не любит разреженные массивы)
    luckUntil: number, -- os.time() конца действия зелья удачи
    rebirths: number,
    -- v3 (GDD-core-v3, contracts §24–§26):
    luckyCounters: { [string]: number }, -- LUCKY bar: открытий без улучшения, по CaseId; перерождение не сбрасывает
    discovered: { [string]: boolean }, -- Index: машины, которые игрок когда-либо получал
    cashRegister: number, -- касса гаража на момент registerAt
    registerAt: number, -- os.time() последнего пересчёта кассы (доход копится между пересчётами)
    lastSeen: number, -- os.time() выхода (офлайн-доход)
    casesBought: number, -- первый кейс в жизни распаковывается быстрее
    -- 01.11 (ui-core-v3, contracts §28):
    bonesTotal: number, -- кости за всю жизнь (засчитанные сервером), пилюля Bones в верхней панели
    seenGateBlock: { [string]: boolean }, -- ранг ворот ("2".."8") → игрок уже упирался в них (экран Need a ride)
    -- 01.11 монетизация (docs/monetization-v1.md, contracts §29): покупки, бусты, Daily, подарки, настройки
    shop: MonetLogic.Shop,
}

local PlayerData = {}

PlayerData.VERSION = 3

local function emptySlots(): { SlotData }
    local slots = {}
    for _ = 1, Balance.Garage.TotalSlots do
        table.insert(slots, { kind = "Empty" })
    end
    return slots
end

-- Шаблон нового игрока. Решение Даниила: на старте только тележка, она стоит на месте 1.
function PlayerData.template(): Data
    local slots = emptySlots()
    local vehicles = {}
    for i, id in Balance.StarterVehicles do
        local uid = "v" .. i
        table.insert(vehicles, { uid = uid, vehicleId = id, mutation = "None", level = 1 })
        if i <= Balance.Garage.StartSlots then
            slots[i] = { kind = "Vehicle", uid = uid }
        end
    end
    return {
        version = PlayerData.VERSION,
        coins = 0,
        ownedSlots = Balance.Garage.StartSlots,
        bonusSlots = 0,
        slots = slots,
        caseQueue = {},
        caseInventory = {},
        vehicles = vehicles,
        selectedUid = if vehicles[1] then vehicles[1].uid else nil,
        nextUid = #vehicles + 1,
        bestDepth = 0,
        runsCompleted = 0,
        zonesUnlocked = { ["1"] = true },
        luckUntil = 0,
        rebirths = 0,
        luckyCounters = {},
        discovered = { ShoppingCart = true },
        cashRegister = 0,
        registerAt = 0,
        lastSeen = 0,
        casesBought = 0,
        bonesTotal = 0,
        seenGateBlock = {},
        shop = MonetLogic.defaultShop(Monetization),
    }
end

-- Приведение старых/битых данных к текущей версии. Никогда не падает.
function PlayerData.migrate(data: Data)
    if typeof(data.version) ~= "number" then
        data.version = 0
    end
    -- v0 → v1: схема появилась в версии 1; поля дополнит Reconcile.
    if data.version < 1 then
        data.version = 1
    end
    -- v1 → v2 (contracts §13): касса и пассивный доход убраны — монеты кассы переходят на баланс;
    -- кейсы зон → уровни магазина (зона 1 → Common, 2 → Rare…, золотой — уровнем выше).
    if data.version < 2 then
        local old = data :: any
        local register = tonumber(old.cashRegister) or 0
        data.coins += math.max(0, math.floor(register))
        old.cashRegister = nil
        old.lastSeen = nil
        old.autoCollect = nil
        old.runsWithoutCase = nil
        local function convert(c: any)
            if c and c.tier == nil and (c.kind == nil or c.kind == "Case") then
                c.tier = CaseLogic.tierFromZone(
                    tonumber(c.zoneIndex) or 1,
                    c.golden == true,
                    { "Common", "Rare", "Epic", "Legendary", "Mythic" }
                )
            end
            if c then
                c.zoneIndex = nil
                c.golden = nil
            end
        end
        for _, s in data.slots do
            if s.kind == "Case" then
                convert(s)
            end
        end
        for _, c in data.caseQueue do
            convert(c)
        end
        for _, c in data.caseInventory do
            convert(c)
        end
        data.version = 2
    end
    -- v2 → v3 (ядро v3): машины прототипа → машины ростера той же редкости; уровни кейсов → CaseId;
    -- Index заполняется из коллекции; касса стартует с нуля.
    if data.version < 3 then
        for _, v in data.vehicles do
            v.vehicleId = Balance.LegacyVehicles[v.vehicleId] or v.vehicleId
        end
        local function convert(c: any)
            if c and c.tier then
                c.tier = Balance.LegacyCaseTier[c.tier] or c.tier
            end
        end
        for _, s in data.slots do
            if s.kind == "Case" then
                convert(s)
            end
        end
        for _, c in data.caseQueue do
            convert(c)
        end
        for _, c in data.caseInventory do
            convert(c)
        end
        data.version = 3
    end
    -- Санация (любая версия): неизвестные машины → тележка, уровень 1..Max, неизвестные кейсы → Junk Crate.
    for _, v in data.vehicles do
        if not Balance.Vehicles[v.vehicleId] then
            v.vehicleId = Balance.LegacyVehicles[v.vehicleId] or "ShoppingCart"
        end
        v.level = math.clamp(math.floor(tonumber(v.level) or 1), 1, Balance.Upgrade.MaxLevel)
        if Balance.Mutations.SpeedMult[v.mutation :: any] == nil then
            v.mutation = "None"
        end
    end
    local function fixCase(c: any)
        if c and (c.tier == nil or (Balance.Cases :: any)[c.tier] == nil) then
            c.tier = Balance.LegacyCaseTier[c.tier or ""] or "JunkCrate"
        end
    end
    for _, s in data.slots do
        if s.kind == "Case" then
            fixCase(s)
        end
    end
    for _, c in data.caseQueue do
        fixCase(c)
    end
    for _, c in data.caseInventory do
        fixCase(c)
    end
    if typeof(data.luckyCounters) ~= "table" then
        data.luckyCounters = {}
    end
    if typeof(data.discovered) ~= "table" then
        data.discovered = {}
    end
    for _, v in data.vehicles do
        data.discovered[v.vehicleId] = true
    end
    data.cashRegister = math.max(tonumber(data.cashRegister) or 0, 0)
    data.registerAt = tonumber(data.registerAt) or 0
    data.lastSeen = tonumber(data.lastSeen) or 0
    data.casesBought = tonumber(data.casesBought) or 0
    -- новые поля 01.11 (без смены версии: старые сохранения получают 0 / пусто)
    data.bonesTotal = math.max(math.floor(tonumber(data.bonesTotal) or 0), 0)
    if typeof(data.seenGateBlock) ~= "table" then
        data.seenGateBlock = {}
    end
    data.rebirths = math.clamp(math.floor(tonumber(data.rebirths) or 0), 0, #Balance.Rebirth.Costs)
    -- Санация: мест всегда TotalSlots (12 + 2 VIP), куплено не больше MaxSlots.
    while #data.slots < Balance.Garage.TotalSlots do
        table.insert(data.slots, { kind = "Empty" })
    end
    while #data.slots > Balance.Garage.TotalSlots do
        table.remove(data.slots)
    end
    data.ownedSlots = math.clamp(data.ownedSlots, 1, Balance.Garage.MaxSlots)
    -- монетизация (01.11, без смены версии): схема магазина, места VIP-пристройки — по пассу
    data.shop = MonetLogic.sanitizeShop(Monetization, data.shop)
    data.bonusSlots = if data.shop.passes.PassGarageWing
        then Monetization.PassEffects.BonusSlots
        else 0
    -- Ссылки мест на несуществующие машины → пусто (не ломаем игру старыми данными).
    local known: { [string]: boolean } = {}
    for _, v in data.vehicles do
        known[v.uid] = true
    end
    for i, s in data.slots do
        if s.kind == "Vehicle" and (s.uid == nil or not known[s.uid]) then
            data.slots[i] = { kind = "Empty" }
        end
    end
    if data.selectedUid and not known[data.selectedUid] then
        data.selectedUid = if data.vehicles[1] then data.vehicles[1].uid else nil
    end
end

return PlayerData
