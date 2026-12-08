--!strict
-- MarketplaceService: ProcessReceipt с журналом покупок в сохранении (двойной выдачи нет), геймпассы
-- (UserOwnsGamePassAsync + кэш в сохранении, PromptGamePassPurchaseFinished), показ окон покупки
-- с проверками на сервере. ID товаров — Monetization (0 — не создан: покупка отвечает notice).
--
-- ProcessReceipt (порядок важен):
--   1) игрок на сервере и профиль загружен, иначе NotProcessedYet (Roblox повторит при следующем входе);
--   2) PurchaseId уже в журнале → ничего не выдаём;
--   3) иначе выдаём (без yield) и пишем PurchaseId в журнал — это одно атомарное изменение профиля;
--   4) PurchaseGranted только когда сохранение с этим PurchaseId записано в DataStore (OnAfterSave).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.server.data.DataService)
local GarageService = require(ServerScriptService.server.economy.GarageService)
local Grants = require(script.Parent.Grants)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

local M = Monetization :: any
local MarketService = {}
local notice = GarageService.notice

local SAVE_WAIT = 60 -- с: сколько ждать подтверждения сохранения, потом NotProcessedYet (Roblox повторит)
local productById: { [number]: string } = {}
local passById: { [number]: string } = {}
local pendingSlot: { [Player]: number? } = {} -- место, для которого игрок нажал Open Now

local function buildIndex()
    for key, p in M.Products do
        if p.id > 0 then
            productById[p.id] = key
        end
    end
    for key, c in M.Cosmetics do
        if c.id > 0 then
            productById[c.id] = key
        end
    end
    for key, p in M.Passes do
        if p.id > 0 then
            passById[p.id] = key
        end
    end
end

-- Ждать, пока PurchaseId окажется в сохранённых данных (DataStore). true — сохранено.
local function waitSaved(profile: any, purchaseId: string): boolean
    local function saved(): boolean
        local last = profile.LastSavedData
        return last ~= nil
            and last.shop ~= nil
            and MonetLogic.ledgerHas(last.shop.ledger, purchaseId)
    end
    if saved() then
        return true
    end
    local done = false
    local conn = profile.OnAfterSave:Connect(function()
        if saved() then
            done = true
        end
    end)
    profile:Save()
    local t0 = os.clock()
    while not done and profile:IsActive() and os.clock() - t0 < SAVE_WAIT do
        task.wait(0.1)
    end
    conn:Disconnect()
    return done or saved()
end

-- Выдать товар key по покупке purchaseId (общий путь для Roblox и Studio-эмуляции). Возвращает решение.
function MarketService.grantReceipt(
    player: Player,
    key: string,
    purchaseId: string
): Enum.ProductPurchaseDecision
    local profile = DataService.profile(player)
    if not profile then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local data = profile.Data :: Data
    if MonetLogic.ledgerHas(data.shop.ledger, purchaseId) then
        Logger.info(
            "Shop",
            `{player.Name}: покупка {purchaseId} ({key}) уже выдана — повтор пропущен`
        )
    else
        local ok, result =
            pcall(Grants.product, player, data, key, { preferredSlot = pendingSlot[player] })
        if not ok then
            Logger.error(
                "Shop",
                `{player.Name}: ошибка выдачи {key}: {tostring(result)}`
            )
            return Enum.ProductPurchaseDecision.NotProcessedYet
        end
        MonetLogic.ledgerAdd(data.shop.ledger, purchaseId, M.LedgerMax)
        pendingSlot[player] = nil
        Net.PurchaseGranted.Fire(player, { key = key, source = "Purchase", rewards = result })
        Logger.info("Shop", `{player.Name}: выдан {key} (покупка {purchaseId})`)
    end
    if waitSaved(profile, purchaseId) then
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end
    Logger.warn(
        "Shop",
        `{player.Name}: {purchaseId} не подтверждён сохранением — Roblox повторит`
    )
    return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
    local player = Players:GetPlayerByUserId(info.PlayerId)
    if not player then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local key = productById[info.ProductId]
    if not key then
        Logger.error(
            "Shop",
            `неизвестный ProductId {info.ProductId} — добавьте его в Monetization`
        )
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    -- профиль ещё грузится — немного подождать
    local t0 = os.clock()
    while not DataService.profile(player) and player.Parent == Players and os.clock() - t0 < 15 do
        task.wait(0.5)
    end
    return MarketService.grantReceipt(player, key, tostring(info.PurchaseId))
end

-- ─── Геймпассы ──────────────────────────────────────────────────────────────────────────────────
local function owns(player: Player, passId: number): boolean?
    for attempt = 1, 3 do
        local ok, result = pcall(
            MarketplaceService.UserOwnsGamePassAsync,
            MarketplaceService,
            player.UserId,
            passId
        )
        if ok then
            return result
        end
        Logger.warn(
            "Shop",
            `UserOwnsGamePassAsync({passId}) ошибка {attempt}/3: {tostring(result)}`
        )
        task.wait(attempt)
    end
    return nil -- неизвестно: остаётся кэш из сохранения
end

-- Проверить пассы у Roblox (кэш в сохранении никогда не снимается по ошибке API).
-- force — «Restore Purchases»: перепроверить и уже известные.
function MarketService.checkPasses(player: Player, force: boolean?): number
    local found = 0
    for key, p in M.Passes do
        local data = SessionStore.get(player)
        if not data then
            return found
        end
        if p.id > 0 and (force or not data.shop.passes[key]) then
            local result = owns(player, p.id)
            data = SessionStore.get(player)
            if result and data and not data.shop.passes[key] then
                Grants.pass(player, data, key)
                found += 1
            end
        end
    end
    return found
end

-- ─── Окна покупки ───────────────────────────────────────────────────────────────────────────────
-- Почему нельзя купить key (ключ notice.*) или nil.
function MarketService.buyError(data: Data, key: string): string?
    local shop = data.shop
    local pass = M.Passes[key]
    if pass then
        if not pass.enabled then
            return "notice.product_disabled"
        elseif shop.passes[key] then
            return "notice.already_owned"
        elseif pass.id <= 0 then
            return "notice.product_not_configured"
        end
        return nil
    end
    local def = M.Products[key] or M.Cosmetics[key]
    if not def then
        return "notice.product_unknown"
    end
    if not def.enabled or (M.Cosmetics[key] and def.robux <= 0) then
        return "notice.product_disabled"
    end
    if M.Cosmetics[key] and shop.cosmetics[key] then
        return "notice.already_owned"
    end
    if def.once and shop.packs[key] then
        return "notice.already_owned"
    end
    if def.once and def.windowFrom and MonetLogic.packEndsAt(def, shop, os.time()) == 0 then
        return "notice.pack_unavailable"
    end
    if def.id <= 0 then
        return "notice.product_not_configured"
    end
    return nil
end

-- Показать окно покупки Roblox. slot — для Open Now (на какой кейс применить).
function MarketService.prompt(player: Player, key: string, slot: number?)
    local data = SessionStore.get(player)
    if not data then
        return
    end
    local err = MarketService.buyError(data, key)
    if err then
        notice(player, err, "error")
        if err == "notice.product_not_configured" then
            Logger.warn(
                "Shop",
                `{key}: id = 0 — создайте товар на create.roblox.com (Monetization.luau)`
            )
        end
        return
    end
    if M.Passes[key] then
        MarketplaceService:PromptGamePassPurchase(player, M.Passes[key].id)
        return
    end
    pendingSlot[player] = slot
    local def = M.Products[key] or M.Cosmetics[key]
    MarketplaceService:PromptProductPurchase(player, def.id)
end

function MarketService.start()
    buildIndex()
    MarketplaceService.ProcessReceipt = processReceipt
    MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
        local key = passById[passId]
        local data = SessionStore.get(player)
        if purchased and key and data then
            Grants.pass(player, data, key)
            Net.PurchaseGranted.Fire(player, { key = key, source = "Purchase", rewards = {} })
        end
    end)
    Players.PlayerRemoving:Connect(function(player)
        pendingSlot[player] = nil
    end)
    if RunService:IsStudio() then
        local missing = 0
        for _, p in M.Products do
            missing += if p.id <= 0 and p.enabled then 1 else 0
        end
        for _, p in M.Passes do
            missing += if p.id <= 0 and p.enabled then 1 else 0
        end
        Logger.info(
            "Shop",
            `товаров без id (создать на create.roblox.com): {missing}`
        )
    end
end

return MarketService
