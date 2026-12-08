--!strict
-- Состояние игрока поверх сохранения (DataService): представление машин для клиента, множители
-- денег (перерождение × Index), доход гаража и касса, выдача машин, синхронизация StateSync.
-- Источник правды — profile.Data на сервере.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BoostState = require(ServerScriptService.server.monet.BoostState)
local CaseLogic = require(ReplicatedStorage.shared.logic.CaseLogic)
local DataService = require(ServerScriptService.server.data.DataService)
local GarageLogic = require(ReplicatedStorage.shared.logic.GarageLogic)
local GateLogic = require(ReplicatedStorage.shared.logic.GateLogic)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local PlayerData = require(ServerScriptService.server.data.PlayerData)
local ProgressLogic = require(ReplicatedStorage.shared.logic.ProgressLogic)

export type Data = PlayerData.Data
export type VehicleData = PlayerData.VehicleData
export type OwnedVehicle = Net.OwnedVehicle

local B = Balance :: any

local SessionStore = {}

-- Чтобы синхронизация не уходила по 10 раз за кадр: помечаем «грязным» и шлём раз в кадр.
local dirty: { [Player]: boolean } = {}

function SessionStore.get(player: Player): Data?
    return DataService.get(player)
end

function SessionStore.vehicle(data: Data, uid: string?): VehicleData?
    if not uid then
        return nil
    end
    for _, v in data.vehicles do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

local function rarityOf(v: VehicleData): Balance.Rarity
    local def = Balance.Vehicles[v.vehicleId]
    return if def then def.rarity else "Common"
end
SessionStore.rarityOf = rarityOf

-- ─── Множители денег ─────────────────────────────────────────────────────────────────────────
function SessionStore.rebirthMult(data: Data): number
    return ProgressLogic.rebirthMult(B, data.rebirths)
end

function SessionStore.indexMult(data: Data): number
    local m = ProgressLogic.indexInfo(B, data.discovered)
    return m
end

-- Множитель всех денег (заходы и гараж): перерождение × Index (GDD-core-v3 §10.2–10.3).
function SessionStore.moneyMult(data: Data): number
    return SessionStore.rebirthMult(data) * SessionStore.indexMult(data)
end

-- Монетизация (contracts §29 — всё перемножается):
-- постоянный = пасс 2x Cash × VIP; временный = личный x2 × серверный x2.
function SessionStore.permanentMult(data: Data): number
    return MonetLogic.permanentMult(Monetization, data.shop.passes)
end

function SessionStore.tempMult(data: Data, now: number?): number
    return MonetLogic.tempMult(
        Monetization,
        now or os.time(),
        data.shop.x2EndsAt,
        BoostState.serverX2EndsAt
    )
end

-- Множитель бустов сейчас (без перерождения и Index) — для UI («x4»).
function SessionStore.boostMult(data: Data, now: number?): number
    return SessionStore.permanentMult(data) * SessionStore.tempMult(data, now)
end

-- Всё вместе — на деньги захода (фиксируется на старте захода).
function SessionStore.runMult(data: Data): number
    return SessionStore.moneyMult(data) * SessionStore.boostMult(data)
end

function SessionStore.hasVip(data: Data?): boolean
    return data ~= nil and data.shop.passes.PassVIP == true
end

-- ─── Машина ──────────────────────────────────────────────────────────────────────────────────
function SessionStore.speedOf(v: VehicleData): number
    return ProgressLogic.speed(B, v.vehicleId, v.level, v.mutation)
end

-- Только Studio: ранг ворот вместо расчётного — тестер проверяет ворота любой зоны без нужной машины.
-- Живёт в памяти сессии (слабые ключи), в сохранение не попадает. В живой игре не ставится.
local devRank: { [Data]: number } = setmetatable({} :: any, { __mode = "k" })

function SessionStore.setDevRank(player: Player, data: Data, rank: number?)
    if not RunService:IsStudio() then
        return
    end
    local r = if typeof(rank) == "number" and rank >= 1
        then math.clamp(math.floor(rank), 1, Balance.Gates.MaxRank)
        else nil
    devRank[data] = r :: any
    player:SetAttribute("DevGateRank", r)
end

function SessionStore.gateRankOf(data: Data, v: VehicleData): number
    local override = devRank[data]
    if override then
        return override
    end
    return GateLogic.vehicleRank(B, rarityOf(v), v.mutation, data.rebirths)
end

function SessionStore.reachZoneOf(data: Data, v: VehicleData): number
    return GateLogic.reachZone(Balance.Zones, SessionStore.gateRankOf(data, v))
end

function SessionStore.sellPriceOf(v: VehicleData): number?
    return ProgressLogic.sellPrice(B, rarityOf(v), v.mutation, v.level)
end

function SessionStore.upgradeCostOf(v: VehicleData): number?
    return ProgressLogic.upgradeCost(B, rarityOf(v), v.level)
end

-- Доход машины без временных бустов (перерождение × Index × пасс 2x × VIP).
function SessionStore.baseIncomeOf(data: Data, v: VehicleData): number
    return ProgressLogic.vehicleIncome(
        B,
        v.vehicleId,
        v.mutation,
        SessionStore.moneyMult(data) * SessionStore.permanentMult(data),
        false
    )
end

-- Доход машины сейчас (со всеми бустами) — для UI.
function SessionStore.incomeOf(data: Data, v: VehicleData, _player: Player?): number
    return SessionStore.baseIncomeOf(data, v) * SessionStore.tempMult(data)
end

function SessionStore.view(data: Data, v: VehicleData, player: Player?): OwnedVehicle
    local def = Balance.Vehicles[v.vehicleId]
    local sell = SessionStore.sellPriceOf(v)
    local rank = SessionStore.gateRankOf(data, v)
    return {
        uid = v.uid,
        vehicleId = v.vehicleId,
        displayName = if def then def.displayName else v.vehicleId,
        displayNameEn = if def then def.displayNameEn else v.vehicleId,
        rarity = rarityOf(v) :: any,
        mutation = v.mutation :: any,
        level = v.level,
        maxLevel = Balance.Upgrade.MaxLevel,
        speed = SessionStore.speedOf(v),
        sellPrice = sell or 0,
        upgradeCost = SessionStore.upgradeCostOf(v),
        caseId = (if def then def.case else "JunkCrate") :: any,
        profile = if def then def.profile else "Allrounder",
        weight = if def then def.weight else 3,
        bounce = if def then def.bounce else 3,
        parts = if def then def.parts else 3,
        partCount = if def then def.partCount else 3,
        incomePerSec = SessionStore.incomeOf(data, v, player),
        gateRank = rank,
        reachZone = GateLogic.reachZone(Balance.Zones, rank),
        sellable = sell ~= nil,
        abilityId = if def then def.ability else nil,
    }
end

function SessionStore.addVehicle(data: Data, vehicleId: string, mutation: string): VehicleData
    local v: VehicleData =
        { uid = "v" .. data.nextUid, vehicleId = vehicleId, mutation = mutation, level = 1 }
    data.nextUid += 1
    table.insert(data.vehicles, v)
    data.discovered[vehicleId] = true
    return v
end

function SessionStore.ownedCount(data: Data, vehicleId: string): number
    local n = 0
    for _, v in data.vehicles do
        if v.vehicleId == vehicleId then
            n += 1
        end
    end
    return n
end

-- Только Studio: выдать недостающие машины ростера.
function SessionStore.grantAllVehicles(data: Data): number
    local added = 0
    for _, caseId in Balance.CASE_ORDER do
        for _, id in (Balance.CaseVehicles :: any)[caseId] do
            if SessionStore.ownedCount(data, id) == 0 then
                SessionStore.addVehicle(data, id, "None")
                added += 1
            end
        end
    end
    return added
end

-- ─── Кейсы ───────────────────────────────────────────────────────────────────────────────────
-- CaseId из сохранения; неизвестный — Junk Crate (не ломаемся на старых/битых данных).
function SessionStore.caseTier(tier: string?): Balance.CaseId
    if tier and (Balance.Cases :: any)[tier] then
        return tier :: any
    end
    return "JunkCrate"
end

function SessionStore.caseDef(tier: string?): Balance.CaseDef
    return Balance.Cases[SessionStore.caseTier(tier)]
end

-- ─── Доход гаража и касса (GDD-core-v3 §7) ──────────────────────────────────────────────────
-- Доход без временных бустов, $/с: сумма машин на открытых слотах (основа офлайна и кассы).
function SessionStore.baseIncomePerSec(data: Data): number
    local total = 0
    for i = 1, #data.slots do
        local s = data.slots[i]
        if s and s.kind == "Vehicle" and GarageLogic.isOpen(data :: any, i) then
            local v = SessionStore.vehicle(data, s.uid)
            if v then
                total += SessionStore.baseIncomeOf(data, v)
            end
        end
    end
    return total
end

-- Доход сейчас, $/с (с личным и серверным x2). Дубликаты — обычные машины.
function SessionStore.incomePerSec(data: Data, _player: Player?): number
    return SessionStore.baseIncomePerSec(data) * SessionStore.tempMult(data)
end

-- Пересчитать кассу на момент now. Звать ДО любого изменения дохода (слоты, мутации, множители,
-- покупка пасса/буста), иначе новый доход задним числом применится к прошедшему времени.
-- Временные бусты интегрируются точно: если x2 кончился между пересчётами, касса это учтёт.
function SessionStore.settleRegister(data: Data, _player: Player?, now: number?)
    local t = now or os.time()
    if data.registerAt > 0 and t > data.registerAt then
        data.cashRegister += SessionStore.baseIncomePerSec(data) * MonetLogic.integrateTemp(
            Monetization,
            data.registerAt,
            t,
            data.shop.x2EndsAt,
            BoostState.serverX2EndsAt
        )
    end
    data.registerAt = t
end

-- ─── Синхронизация ───────────────────────────────────────────────────────────────────────────
local function slotView(s: PlayerData.SlotData, now: number): any
    if s.kind == "Vehicle" then
        return { kind = "Vehicle", uid = s.uid }
    elseif s.kind == "Case" then
        local tier = SessionStore.caseTier(s.tier)
        local remaining = math.max((s.readyAt or now) - now, 0)
        return {
            kind = "Case",
            caseId = tier,
            tier = tier,
            readyAt = s.readyAt or now,
            speedUpCost = CaseLogic.speedUpCost(
                remaining,
                SessionStore.caseDef(tier).speedUpPerMinute
            ),
        }
    end
    return { kind = "Empty" }
end

local function flush(player: Player)
    local data = DataService.get(player)
    if not data then
        return
    end
    local now = os.time()
    -- Места 1..последнего открытого; купленные по порядку, VIP-места 13–14 — в конце.
    -- Закрытые места между ними (не куплены) приходят как Empty с locked = true.
    local slots = {}
    for i = 1, GarageLogic.lastOpen(data :: any) do
        local view = slotView(data.slots[i], now)
        if not GarageLogic.isOpen(data :: any, i) then
            view = { kind = "Empty", locked = true }
        end
        table.insert(slots, view)
    end
    local vehicles = {}
    for _, v in data.vehicles do
        table.insert(vehicles, SessionStore.view(data, v, player))
    end
    local zones = {}
    for k, on in data.zonesUnlocked do
        local n = tonumber(k)
        if on and n then
            table.insert(zones, n)
        end
    end
    table.sort(zones)
    local caseInventory = {}
    for _, c in data.caseInventory do
        table.insert(caseInventory, { tier = SessionStore.caseTier(c.tier) })
    end
    local discovered = {}
    for id, on in data.discovered do
        if on and Balance.Vehicles[id] then
            table.insert(discovered, id)
        end
    end
    table.sort(discovered)
    local lucky = {}
    for _, caseId in Balance.CASE_ORDER do
        table.insert(
            lucky,
            { caseId = caseId :: any, count = math.min(data.luckyCounters[caseId] or 0, 65535) }
        )
    end
    local seenGates = {}
    for k, on in data.seenGateBlock do
        local n = tonumber(k)
        if on and n then
            table.insert(seenGates, n)
        end
    end
    table.sort(seenGates)
    local indexMult, indexCount, indexSets = ProgressLogic.indexInfo(B, data.discovered)
    Net.StateSync.Fire(player, {
        coins = data.coins,
        slots = slots,
        slotPrice = ProgressLogic.slotPrice(B, data.ownedSlots) or 0,
        caseQueue = #data.caseQueue,
        vehicles = vehicles,
        selectedUid = data.selectedUid,
        bestDepth = data.bestDepth,
        maxSlots = Balance.Garage.MaxSlots + data.bonusSlots,
        bonusSlots = data.bonusSlots,
        luckUntil = data.luckUntil,
        unlockedZones = zones,
        runsCompleted = data.runsCompleted,
        caseInventory = caseInventory,
        cashRegister = data.cashRegister,
        registerAt = if data.registerAt > 0 then data.registerAt else now,
        incomePerSec = SessionStore.incomePerSec(data, player),
        rebirths = data.rebirths,
        rebirthCost = ProgressLogic.rebirthCost(B, data.rebirths),
        rebirthZoneReached = data.zonesUnlocked[tostring(Balance.Rebirth.RequireZone)] == true,
        drill = GateLogic.drill(data.rebirths, Balance.Rebirth.Drill),
        rebirthMult = SessionStore.rebirthMult(data),
        indexMult = indexMult,
        moneyMult = SessionStore.rebirthMult(data) * indexMult,
        indexCount = indexCount,
        indexSets = indexSets,
        discovered = discovered,
        luckyCounters = lucky,
        casesBought = data.casesBought,
        bonesTotal = math.min(data.bonesTotal, 4294967295),
        seenGateBlock = seenGates,
    })
end

-- Отложенная синхронизация: несколько изменений за кадр → один StateSync.
function SessionStore.sync(player: Player)
    if dirty[player] then
        return
    end
    dirty[player] = true
    task.defer(function()
        dirty[player] = nil
        if player.Parent == Players then
            flush(player)
        end
    end)
end

return SessionStore
