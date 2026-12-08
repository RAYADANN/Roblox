--!strict
-- Гараж (GDD-core-v3 §7, contracts §11, §13): общие места для машин и кейсов, очередь кейсов, распаковка
-- по таймеру (тикает и офлайн — по os.time), ускорение за монеты, продажа машин, покупка мест,
-- прокачка, перенос машин между местами и инвентарём, еженедельный магазин (заглушка).
-- Кейсы — CaseService, касса и перерождение — ProgressService, разбор действий UI — EconomyRouter.
-- Все проверки — здесь, на сервере.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local CaseLogic = require(ReplicatedStorage.shared.logic.CaseLogic)
local GarageDisplay = require(ServerScriptService.server.world.GarageDisplay)
local GarageLogic = require(ReplicatedStorage.shared.logic.GarageLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local ProgressLogic = require(ReplicatedStorage.shared.logic.ProgressLogic)
local SessionStore = require(ServerScriptService.server.player.SessionStore)
local ShopLogic = require(ReplicatedStorage.shared.logic.ShopLogic)

type Data = SessionStore.Data

local GarageService = {}

-- Сообщение игроку — ключ локализации: текст подставляет UI.
-- kind: "error" — отказ сервера, "warn", "success", "info". Список ключей — docs/reports/coder-core-v3-stage1.md.
local function notice(player: Player, key: string, kind: string?, value: number?)
    Net.Notice.Fire(player, { kind = kind or "info", key = key, value = value })
end
GarageService.notice = notice

-- Время распаковки кейса для этого игрока (пасс 3x Faster Unpack — ×1/3). Возвращает функцию tier → секунды.
local function unpackFor(data: Data): (tier: string) -> number
    local mult = if data.shop and data.shop.passes.PassFastUnpack
        then Monetization.PassEffects.FastUnpackMult
        else 1
    return function(tier: string): number
        return math.max(math.floor(SessionStore.caseDef(tier).unpackSeconds * mult + 0.5), 1)
    end
end
GarageService.unpackFor = unpackFor

-- После любого изменения: перерисовать гараж и отправить состояние.
function GarageService.changed(player: Player, data: Data)
    GarageDisplay.refresh(player, data)
    SessionStore.sync(player)
end

-- Новый кейс: на свободное место, в очередь или в инвентарь кейсов. Возвращает "slot" | "queue" | "inventory".
function GarageService.addCase(
    player: Player,
    data: Data,
    tier: string,
    unpackSeconds: number?,
    quiet: boolean?
): string
    local where = GarageLogic.addCase(
        data :: any,
        tier,
        os.time(),
        unpackSeconds or unpackFor(data)(tier),
        Balance.Garage.CaseQueueMax
    )
    if quiet then
        GarageService.changed(player, data)
        return where
    end
    if where == "queue" then
        notice(player, "notice.case_to_queue", "warn")
    elseif where == "inventory" then
        notice(player, "notice.case_to_inventory", "warn")
        Logger.info("Garage", `{player.Name}: кейс {tier} → инвентарь кейсов`)
    end
    GarageService.changed(player, data)
    return where
end

function GarageService.caseSlot(data: Data, slot: number): any
    if not GarageLogic.isOpen(data :: any, slot) then
        return nil
    end
    local s = data.slots[slot]
    return if s and s.kind == "Case" then s else nil
end

function GarageService.speedUp(player: Player, data: Data, slot: number)
    local s = GarageService.caseSlot(data, slot)
    if not s then
        return
    end
    local remaining = (s.readyAt or 0) - os.time()
    local cost = CaseLogic.speedUpCost(remaining, SessionStore.caseDef(s.tier).speedUpPerMinute)
    if cost <= 0 then
        return
    end
    if data.coins < cost then
        notice(player, "notice.not_enough_coins", "error")
        return
    end
    data.coins -= cost
    s.readyAt = os.time()
    GarageService.changed(player, data)
end

function GarageService.buySlot(player: Player, data: Data)
    local price = ProgressLogic.slotPrice(Balance :: any, data.ownedSlots)
    if not price then
        notice(player, "notice.all_slots_open", "error")
        return
    end
    if data.coins < price then
        notice(player, "notice.not_enough_coins", "error")
        return
    end
    data.coins -= price
    data.ownedSlots += 1
    GarageLogic.drainQueue(data :: any, os.time(), unpackFor(data))
    GarageService.changed(player, data)
end

-- Машина с места → в инвентарь (место освобождается, кейс из очереди встаёт на него).
function GarageService.storeVehicle(player: Player, data: Data, uid: string)
    local slot = GarageLogic.slotOfVehicle(data :: any, uid)
    if not slot then
        return
    end
    data.slots[slot] = { kind = "Empty" }
    GarageLogic.drainQueue(data :: any, os.time(), unpackFor(data))
    GarageService.changed(player, data)
end

-- Машина из инвентаря → на указанное место; занято или не задано — на первое свободное.
function GarageService.placeVehicle(player: Player, data: Data, uid: string, slotIndex: number?)
    if not SessionStore.vehicle(data, uid) or GarageLogic.slotOfVehicle(data :: any, uid) then
        return
    end
    local i: number? = nil
    if slotIndex and GarageLogic.isOpen(data :: any, slotIndex) then
        local s = data.slots[slotIndex]
        if s == nil or s.kind == "Empty" then
            i = slotIndex
        end
    end
    i = i or GarageLogic.firstEmpty(data :: any)
    if not i then
        notice(player, "notice.no_free_slot", "error")
        return
    end
    data.slots[i] = { kind = "Vehicle", uid = uid }
    GarageService.changed(player, data)
end

-- Продажа машины за монеты: не последнюю, не выбранную, не Exclusive.
function GarageService.sellVehicle(player: Player, data: Data, uid: string)
    local v = SessionStore.vehicle(data, uid)
    local err = ShopLogic.sellError(#data.vehicles, v ~= nil, data.selectedUid == uid)
    if err or not v then
        notice(player, err or "notice.no_vehicle", "error")
        return
    end
    local price = SessionStore.sellPriceOf(v)
    if not price then
        notice(player, "notice.cant_sell_exclusive", "error")
        return
    end
    local slot = GarageLogic.slotOfVehicle(data :: any, uid)
    if slot then
        data.slots[slot] = { kind = "Empty" }
    end
    table.remove(data.vehicles, table.find(data.vehicles, v) :: number)
    data.coins += price
    GarageLogic.drainQueue(data :: any, os.time(), unpackFor(data))
    notice(player, "notice.vehicle_sold", "success", price)
    Logger.info(
        "Shop",
        `{player.Name}: продана {v.vehicleId} {v.mutation} ур.{v.level} за {price}`
    )
    GarageService.changed(player, data)
end

-- Еженедельный магазин: набор этой недели (одинаков на всех серверах). v3: только Exclusive.
function GarageService.weeklyOffers(): { ShopLogic.WeeklyOffer }
    local W = Balance.WeeklyShop
    local pool: { [string]: string } = {}
    for id, def in Balance.Vehicles do
        pool[id] = def.rarity
    end
    return ShopLogic.weeklyOffers(
        ShopLogic.weekIndex(os.time()),
        W.Seed,
        W.Count,
        pool,
        W.Rarities :: any,
        W.Mutations :: any,
        W.RobuxPrice :: any
    )
end

-- Покупка в еженедельном магазине — заглушка (Robux). grant = true только из Studio-хука.
function GarageService.buyWeekly(player: Player, data: Data, index: number, grant: boolean?)
    local offer = GarageService.weeklyOffers()[index]
    if not offer then
        return
    end
    if not grant then
        notice(player, "notice.robux_unavailable", "error")
        return
    end
    local v = SessionStore.addVehicle(data, offer.vehicleId, offer.mutation)
    local slot = GarageLogic.firstEmpty(data :: any)
    if slot then
        data.slots[slot] = { kind = "Vehicle", uid = v.uid }
    end
    Logger.info(
        "Shop",
        `{player.Name}: недельная {offer.vehicleId} {offer.mutation} (Studio)`
    )
    GarageService.changed(player, data)
end

-- Прокачка (GDD-core-v3 §10.1): цена = база редкости × 1.45^(Lv−1), 10 уровней.
function GarageService.upgrade(player: Player, data: Data, uid: string)
    local v = SessionStore.vehicle(data, uid)
    if not v then
        return
    end
    local cost = SessionStore.upgradeCostOf(v)
    if not cost then
        notice(player, "notice.max_level", "error")
        return
    end
    if data.coins < cost then
        notice(player, "notice.not_enough_coins", "error")
        return
    end
    data.coins -= cost
    v.level += 1
    GarageService.changed(player, data)
end

-- Разбор действий гаража (EconomyRouter). false — действие не гаража.
function GarageService.handle(
    player: Player,
    data: Data,
    action: string,
    uid: string?,
    slot: number?
): boolean
    if action == "speedUp" and slot then
        GarageService.speedUp(player, data, slot)
    elseif action == "buySlot" then
        GarageService.buySlot(player, data)
    elseif action == "storeVehicle" and uid then
        GarageService.storeVehicle(player, data, uid)
    elseif action == "placeCase" and slot then
        -- slot здесь — номер кейса в инвентаре кейсов
        if not GarageLogic.placeFromInventory(data :: any, slot, os.time(), unpackFor(data)) then
            notice(player, "notice.no_free_slot", "error")
        end
        GarageService.changed(player, data)
    elseif action == "placeVehicle" and uid then
        GarageService.placeVehicle(player, data, uid, slot)
    elseif action == "sellVehicle" and uid then
        GarageService.sellVehicle(player, data, uid)
    elseif action == "upgrade" and uid then
        GarageService.upgrade(player, data, uid)
    else
        return false
    end
    return true
end

return GarageService
