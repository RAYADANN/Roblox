--!strict
-- Монетизация и награды: точка входа. Действия UI (ShopAction), Open Now, экипировка косметики,
-- настройки, жизненный цикл (вход/выход: личный x2 не тикает офлайн, время подарков), циклы:
-- конец бустов (касса точная), автосбор кассы (пасс Auto Collect), смена UTC-суток (Daily).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local BoostState = require(script.Parent.BoostState)
local GarageService = require(ServerScriptService.server.economy.GarageService)
local Grants = require(script.Parent.Grants)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MarketService = require(script.Parent.MarketService)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local ProgressService = require(ServerScriptService.server.economy.ProgressService)
local RewardsLogic = require(ReplicatedStorage.shared.logic.RewardsLogic)
local RewardsService = require(script.Parent.RewardsService)
local SessionStore = require(ServerScriptService.server.player.SessionStore)
local ShopSync = require(script.Parent.ShopSync)

type Data = SessionStore.Data

local M = Monetization :: any
local MonetService = {}
local notice = GarageService.notice

-- ─── Open Now ───────────────────────────────────────────────────────────────────────────────────
-- Порядок: бесплатный VIP (раз в UTC-сутки, ≤ 15 мин) → кредит Open Now → покупка по остатку таймера.
function MonetService.openNow(player: Player, data: Data, slot: number)
    local s = GarageService.caseSlot(data, slot)
    if not s then
        notice(player, "notice.no_case_to_open", "error")
        return
    end
    local now = os.time()
    local remaining = (s.readyAt or now) - now
    if remaining <= 0 then
        return -- уже готов: UI открывает обычным openCase
    end
    local shop = data.shop
    local today = RewardsLogic.dayIndex(now)
    if
        shop.passes.PassVIP
        and shop.vipFreeDay ~= today
        and remaining <= M.PassEffects.VipFreeOpenNowMinutes * 60
    then
        shop.vipFreeDay = today
        s.readyAt = now
        notice(player, "notice.open_now_vip", "success")
        Grants.changed(player, data)
        return
    end
    local credit = MonetLogic.pickCredit(shop.openNowCredits, remaining)
    if credit then
        shop.openNowCredits[credit] -= 1
        s.readyAt = now
        notice(player, "notice.open_now_used", "success", tonumber(credit))
        Grants.changed(player, data)
        return
    end
    local key = MonetLogic.openNowProduct(M, remaining)
    if key then
        MarketService.prompt(player, key, slot)
    end
end

-- ─── Косметика ──────────────────────────────────────────────────────────────────────────────────
local function owned(data: Data, id: string): boolean
    return data.shop.cosmetics[id] == true or M.Cosmetics[id].source == "Default"
end

function MonetService.equip(player: Player, data: Data, id: string)
    local def = M.Cosmetics[id]
    if not def or not owned(data, id) then
        notice(player, "notice.cosmetic_not_owned", "error")
        return
    end
    data.shop.equipped[def.category] = id
    player:SetAttribute(`Equipped{def.category}`, id)
    ShopSync.mark(player)
end

function MonetService.unequip(player: Player, data: Data, category: string)
    if not table.find(M.CosmeticCategories, category) then
        return
    end
    local default = M.DefaultEquipped[category] or ""
    data.shop.equipped[category] = default
    player:SetAttribute(`Equipped{category}`, default)
    ShopSync.mark(player)
end

-- ─── Настройки (сервер только хранит; значение проверено по Monetization.Settings) ─────────────────
function MonetService.setSetting(
    player: Player,
    data: Data,
    key: string,
    n: number?,
    text: string?,
    flag: boolean?
)
    local v = RewardsLogic.validateSetting(M.Settings, key, n, text, flag)
    if v == nil then
        Logger.debug("Settings", `{player.Name}: отклонено {key}`)
        return
    end
    data.shop.settings[key] = v
    ShopSync.mark(player)
end

-- ─── Действия UI ────────────────────────────────────────────────────────────────────────────────
local function studioAction(player: Player, data: Data, msg: any)
    if msg.action == "devGrant" and msg.id then
        if M.Passes[msg.id] then
            Grants.pass(player, data, msg.id)
        else
            local purchaseId = msg.text or `studio-{HttpService:GenerateGUID(false)}`
            task.spawn(MarketService.grantReceipt, player, msg.id, purchaseId)
        end
    elseif msg.action == "devResetShop" then
        SessionStore.settleRegister(data, player)
        data.shop = MonetLogic.defaultShop(M)
        data.shop.firstJoinAt = os.time()
        data.shop.playtime.at = os.time()
        data.bonusSlots = 0
        Grants.applyAttributes(player, data)
        Grants.changed(player, data)
    end
end

function MonetService.handle(player: Player, msg: any)
    local data = SessionStore.get(player)
    if not data then
        return
    end
    local a = msg.action
    if a == "buy" and msg.id then
        MarketService.prompt(player, msg.id)
    elseif a == "openNow" and msg.num then
        MonetService.openNow(player, data, math.floor(msg.num))
    elseif a == "claimDaily" then
        RewardsService.claimDaily(player, data)
    elseif a == "claimGift" and msg.num then
        RewardsService.claimGift(player, data, math.floor(msg.num))
    elseif a == "claimGroup" then
        RewardsService.claimGroup(player, data)
    elseif a == "equip" and msg.id then
        MonetService.equip(player, data, msg.id)
    elseif a == "unequip" and msg.text then
        MonetService.unequip(player, data, msg.text)
    elseif a == "setting" and msg.id then
        MonetService.setSetting(player, data, msg.id, msg.num, msg.text, msg.flag)
    elseif a == "restorePurchases" then
        local found = MarketService.checkPasses(player, true)
        notice(player, "notice.purchases_restored", "success", found)
        ShopSync.mark(player)
    elseif RunService:IsStudio() and (a == "devGrant" or a == "devResetShop") then
        studioAction(player, data, msg)
    end
end

-- ─── Жизненный цикл ─────────────────────────────────────────────────────────────────────────────
-- Вход: личный x2 продолжает с остатка, время подарков пошло, окна паков, пассы у Roblox.
function MonetService.onLoaded(player: Player, data: Data)
    local now = os.time()
    local shop = data.shop
    MonetLogic.x2Resume(shop, now)
    if shop.firstJoinAt <= 0 then
        shop.firstJoinAt = now
    end
    if shop.rebirth1At <= 0 and data.rebirths >= 1 then
        shop.rebirth1At = now
    end
    RewardsLogic.playtimeStart(shop.playtime, now, M.PlaytimeGifts.ResetPerSession)
    Grants.applyAttributes(player, data)
    ShopSync.mark(player)
    task.spawn(function()
        if MarketService.checkPasses(player) > 0 then
            ShopSync.mark(player)
        end
    end)
end

-- Выход: личный x2 замирает (остаток), время подарков останавливается. Касса уже досчитана.
function MonetService.onReleasing(_player: Player, data: Data)
    local now = os.time()
    local shop = data.shop
    MonetLogic.x2Pause(shop, now)
    RewardsLogic.playtimeStop(shop.playtime, now)
end

-- ─── Циклы ──────────────────────────────────────────────────────────────────────────────────────
local function step(now: number, dayChanged: boolean)
    local serverEnded = BoostState.serverX2EndsAt > 0 and now >= BoostState.serverX2EndsAt
    for _, player in Players:GetPlayers() do
        local data = SessionStore.get(player)
        if data then
            local shop = data.shop
            local personalEnded = shop.x2EndsAt > 0 and now >= shop.x2EndsAt
            if personalEnded or serverEnded then
                SessionStore.settleRegister(data, player, now) -- интеграл учтёт точный момент конца
                if personalEnded then
                    shop.x2EndsAt = 0
                end
                SessionStore.sync(player)
                ShopSync.mark(player)
            elseif dayChanged then
                ShopSync.mark(player)
            end
        end
    end
    if serverEnded then
        BoostState.serverX2EndsAt = 0
        BoostState.serverX2By = ""
        workspace:SetAttribute("ServerX2EndsAt", 0)
    end
end

local function autoCollect()
    for _, player in Players:GetPlayers() do
        local data = SessionStore.get(player)
        if data and data.shop.passes.PassAutoCollect then
            ProgressService.collect(player, data, true)
        end
    end
end

function MonetService.start()
    MarketService.start()
    Net.ShopAction.SetCallback(MonetService.handle)
    task.spawn(function()
        local lastDay = RewardsLogic.dayIndex(os.time())
        local sinceCollect = 0
        while true do
            task.wait(1)
            local now = os.time()
            local day = RewardsLogic.dayIndex(now)
            local changed = day ~= lastDay
            local ok, err: any = pcall(function()
                step(now, changed)
            end)
            if not ok then
                Logger.error("Shop", `tick: {tostring(err)}`)
            end
            lastDay = day
            sinceCollect += 1
            if sinceCollect >= M.PassEffects.AutoCollectSeconds then
                sinceCollect = 0
                pcall(autoCollect)
            end
        end
    end)
end

return MonetService
