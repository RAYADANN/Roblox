--!strict
-- Действия игрока для UI (contracts 5). UI вызывает только их и не трогает сеть напрямую.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientStore = require(script.Parent.ClientStore)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Net = require(script.Parent.Parent.net.NetClient)
local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)
local RunController = require(script.Parent.Parent.run.RunController)
local StateBridge = require(script.Parent.StateBridge)
local VehiclePrompts = require(script.Parent.VehiclePrompts)

local ClientActions = {}

function ClientActions.pressTiming()
    RunController.pressTiming()
end

-- Способность машины в полёте (TAP; contracts / coder-abilities.md). Телефон — большая кнопка UI;
-- ПК Space/E и геймпад Y слушаются сами. Не готова / нет способности — ничего не происходит.
function ClientActions.useAbility()
    RunController.useAbility()
end

function ClientActions.skipCamera()
    RunController.skipCamera()
end

function ClientActions.closeResults()
    RunController.closeResults()
end

function ClientActions.selectVehicle(uid: string)
    Net.SelectVehicle.Fire(uid)
end

-- Экономика: всё проверяет и решает сервер (GarageService), ответ приходит через StateSync/Notice.
function ClientActions.upgradeVehicle(uid: string)
    Net.EconomyAction.Fire({ action = "upgrade", uid = uid, slot = nil })
end

-- Магазин кейсов (v3): купить кейс caseId (JunkCrate…DragonEgg) за монеты; GoldenTrophy — ответ «недоступно».
-- Закрыт перерождением — ответ notice.case_locked_rebirth (value = нужное число перерождений).
function ClientActions.buyCase(caseId: string)
    if table.find(ClientStore.CASE_ORDER, caseId :: any) == nil then
        Logger.warn("Economy", `неизвестный кейс {caseId}`)
        return
    end
    Net.BuyCase.Fire(caseId :: any)
end

-- v3: забрать деньги из кассы гаража (то же делает ProximityPrompt у кассы). Ответ — notice.cash_collected.
function ClientActions.collectCash()
    Net.EconomyAction.Fire({ action = "collectCash", uid = nil, slot = nil })
end

-- v3: перерождение (условия и цена — state.rebirthCost/rebirthZoneReached; отказ — Notice).
function ClientActions.rebirth()
    Net.EconomyAction.Fire({ action = "rebirth", uid = nil, slot = nil })
end

-- Продать машину за монеты (сервер не даст продать последнюю и выбранную; ответ — Notice).
function ClientActions.sellVehicle(uid: string)
    Net.SellVehicle.Fire(uid)
end

-- Закрыть меню машины (nearVehicle → nil), например кнопкой «×» или после действия.
function ClientActions.closeVehicleMenu()
    VehiclePrompts.close()
end

-- Еженедельный магазин: index 1..3 из weeklyShop.offers. В прототипе — ответ «недоступно».
function ClientActions.buyWeekly(index: number)
    Net.BuyWeekly.Fire(index)
end

function ClientActions.openCase(slotIndex: number)
    Net.EconomyAction.Fire({ action = "openCase", uid = nil, slot = slotIndex })
end

function ClientActions.speedUpCase(slotIndex: number)
    Net.EconomyAction.Fire({ action = "speedUp", uid = nil, slot = slotIndex })
end

-- Open Now за Robux (= ClientActions.openNow): VIP бесплатно / кредит / окно покупки по остатку таймера.
function ClientActions.skipCaseRobux(slotIndex: number)
    Net.EconomyAction.Fire({ action = "skipRobux", uid = nil, slot = slotIndex })
end

-- ─── Монетизация и награды (01.11; ответы — ShopSync / Notice / PurchaseGranted) ─────────────────
local function shop(action: string, id: string?, num: number?, text: string?, flag: boolean?)
    Net.ShopAction.Fire({ action = action, id = id, num = num, text = text, flag = flag })
end

-- Купить: ключ из state.shopCatalog (пасс, товар, косметика). Окно покупки Roblox покажет сервер.
function ClientActions.buy(key: string)
    shop("buy", key)
end

-- Open Now для кейса на месте slotIndex (цена — по остатку таймера: 9/19/39/69 R$).
function ClientActions.openNow(slotIndex: number)
    shop("openNow", nil, slotIndex)
end

function ClientActions.claimDaily()
    shop("claimDaily")
end

-- index 1..8 — подарок из state.gifts.list
function ClientActions.claimGift(index: number)
    shop("claimGift", nil, index)
end

function ClientActions.claimGroup()
    shop("claimGroup")
end

function ClientActions.equipCosmetic(id: string)
    shop("equip", id)
end

-- category: Trail | CrashFx | Skin | GateFx (Skin возвращается к Crash Test Dummy)
function ClientActions.unequipCosmetic(category: string)
    shop("unequip", nil, nil, category)
end

-- Настройка: ключ из Monetization.Settings; value — number (ползунок), string (выбор) или boolean.
-- Сразу меняет state.settings (отзывчивость), сервер сохраняет и присылает подтверждённое значение.
function ClientActions.setSetting(key: string, value: any)
    local settings = table.clone(ClientStore.get().settings)
    settings[key] = value
    ClientStore.set({ settings = settings })
    if typeof(value) == "number" then
        shop("setting", key, value)
    elseif typeof(value) == "string" then
        shop("setting", key, nil, value)
    elseif typeof(value) == "boolean" then
        shop("setting", key, nil, nil, value)
    end
end

function ClientActions.restorePurchases()
    shop("restorePurchases")
end

-- Машина с места → в инвентарь (место освобождается для кейса). contracts §9.
function ClientActions.storeVehicle(uid: string)
    Net.EconomyAction.Fire({ action = "storeVehicle", uid = uid, slot = nil })
end

-- Машина из инвентаря → на место slotIndex (или первое свободное, если оно занято/не задано). contracts §9.
function ClientActions.placeVehicle(uid: string, slotIndex: number?)
    Net.EconomyAction.Fire({ action = "placeVehicle", uid = uid, slot = slotIndex })
end

-- Кейс из инвентаря кейсов → на свободное место (таймер стартует сейчас). index — номер в caseInventory.
function ClientActions.placeCase(index: number)
    Net.EconomyAction.Fire({ action = "placeCase", uid = nil, slot = index })
end

-- UI показал окно «Открыта зона» (Б1): убрать его / показать следующее.
function ClientActions.ackZoneUnlocked()
    StateBridge.ackZoneUnlocked()
end

function ClientActions.buySlot()
    Net.EconomyAction.Fire({ action = "buySlot", uid = nil, slot = nil })
end

function ClientActions.setRagdollMode(mode: RagdollProfiles.Mode)
    if RagdollProfiles.Profiles[mode] == nil then
        Logger.warn("Ragdoll", `неизвестный режим {tostring(mode)}`)
        return
    end
    ClientStore.set({ ragdollMode = mode })
    RunController.applyRagdollMode()
    Logger.info("Ragdoll", `режим рэгдолла: {mode}`)
end

return ClientActions
