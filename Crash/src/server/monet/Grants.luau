--!strict
-- Выдача всего купленного и наград: Golden Trophy, Open Now, x2 Cash (личный и серверный), деньги ×N,
-- паки, косметика, эффекты геймпассов. Вызывается ТОЛЬКО из MarketService (после журнала покупок)
-- и RewardsService (Daily / подарки / группа). Касса гаража пересчитывается ДО смены множителей.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BoostState = require(script.Parent.BoostState)
local GarageLogic = require(ReplicatedStorage.shared.logic.GarageLogic)
local GarageService = require(ServerScriptService.server.economy.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local SessionStore = require(ServerScriptService.server.player.SessionStore)
local ShopSync = require(script.Parent.ShopSync)

type Data = SessionStore.Data

local M = Monetization :: any
local Grants = {}

local function changed(player: Player, data: Data)
    GarageService.changed(player, data)
    ShopSync.mark(player)
end
Grants.changed = changed

-- ─── Бусты ──────────────────────────────────────────────────────────────────────────────────────
function Grants.addX2(player: Player, data: Data, seconds: number)
    local now = os.time()
    SessionStore.settleRegister(data, player, now)
    data.shop.x2EndsAt = MonetLogic.extend(data.shop.x2EndsAt, now, seconds)
    Logger.info("Shop", `{player.Name}: x2 Cash +{seconds} с (до {data.shop.x2EndsAt - now} с)`)
end

-- Серверный x2: всем на сервере; касса каждого досчитывается до смены множителя.
function Grants.serverX2(player: Player, seconds: number)
    local now = os.time()
    for _, p in Players:GetPlayers() do
        local d = SessionStore.get(p)
        if d then
            SessionStore.settleRegister(d, p, now)
        end
    end
    BoostState.serverX2EndsAt = MonetLogic.extend(BoostState.serverX2EndsAt, now, seconds)
    BoostState.serverX2By = player.DisplayName
    workspace:SetAttribute("ServerX2EndsAt", BoostState.serverX2EndsAt) -- небо / вывески (VFX, builder)
    Net.ServerBoost.FireAll({
        userId = player.UserId,
        playerName = player.DisplayName,
        minutes = math.floor(seconds / 60),
        endsAt = BoostState.serverX2EndsAt,
    })
    for _, p in Players:GetPlayers() do
        if SessionStore.get(p) then
            SessionStore.sync(p)
            ShopSync.mark(p)
        end
    end
    Logger.info("Shop", `{player.Name}: серверный x2 Cash +{seconds} с`)
end

-- ─── Open Now ───────────────────────────────────────────────────────────────────────────────────
local function caseRemaining(data: Data, now: number): { [number]: number }
    local out = {}
    for i, s in data.slots do
        if s.kind == "Case" and GarageLogic.isOpen(data :: any, i) then
            out[i] = math.max((s.readyAt or now) - now, 0)
        end
    end
    return out
end

-- Применить кредит Open Now (минуты) к кейсу: выбранному игроком или с наибольшим подходящим остатком.
-- true — кейс открыт мгновенно (готов к открытию); false — подходящего кейса нет.
function Grants.applyCredit(
    player: Player,
    data: Data,
    minutes: number,
    preferredSlot: number?
): boolean
    local now = os.time()
    local slot = MonetLogic.pickCaseForCredit(caseRemaining(data, now), minutes, preferredSlot)
    if not slot then
        return false
    end
    data.slots[slot].readyAt = now
    Logger.info("Shop", `{player.Name}: Open Now ({minutes} мин) → место {slot}`)
    return true
end

-- Кредит Open Now: сразу на кейс, если есть подходящий, иначе хранится (state.openNowCredits).
function Grants.openNowCredit(player: Player, data: Data, minutes: number, preferredSlot: number?)
    if Grants.applyCredit(player, data, minutes, preferredSlot) then
        GarageService.notice(player, "notice.open_now_used", "success", minutes)
        return
    end
    local k = tostring(minutes)
    data.shop.openNowCredits[k] = (data.shop.openNowCredits[k] or 0) + 1
    GarageService.notice(player, "notice.open_now_saved", "info", minutes)
end

-- ─── Награды (Daily, подарки, группа, паки) ──────────────────────────────────────────────────────
-- item — Monetization.RewardItem. Возвращает RewardView (что выдано) для PurchaseGranted.
function Grants.reward(player: Player, data: Data, item: any): any
    local view = ShopSync.rewardView(data, item)
    if item.kind == "Cash" then
        data.coins += view.amount
    elseif item.kind == "X2Cash" then
        Grants.addX2(player, data, (item.minutes or 0) * 60)
    elseif item.kind == "OwnCase" then
        GarageService.addCase(player, data, view.id, nil, true)
    elseif item.kind == "OpenNow" then
        -- награда — кредит про запас (игрок сам выбирает кейс), не тратится сразу
        local k = tostring(item.minutes or 15)
        data.shop.openNowCredits[k] = (data.shop.openNowCredits[k] or 0) + 1
    elseif item.kind == "GoldenTrophy" then
        for _ = 1, item.count or 1 do
            data.casesBought += 1
            GarageService.addCase(player, data, "GoldenTrophy", nil, true)
        end
    elseif item.kind == "Cosmetic" then
        if M.Cosmetics[item.id] then
            data.shop.cosmetics[item.id] = true
        end
    else
        Logger.warn("Shop", `неизвестная награда {tostring(item.kind)}`)
    end
    return view
end

-- ─── Товары (developer products) ─────────────────────────────────────────────────────────────────
-- Выдать товар key. ctx.preferredSlot — место, для которого игрок нажал Open Now.
function Grants.product(
    player: Player,
    data: Data,
    key: string,
    ctx: { preferredSlot: number? }?
): { any }
    local def = M.Products[key] or M.Cosmetics[key]
    if not def then
        Logger.error(
            "Shop",
            `{player.Name}: выдача неизвестного товара {key}`
        )
        return {}
    end
    local shop = data.shop
    local out: { any } = {}
    SessionStore.settleRegister(data, player)
    if M.Cosmetics[key] then
        shop.cosmetics[key] = true
        table.insert(out, { kind = "Cosmetic", amount = 0, minutes = 0, id = key })
    else
        local g = def.grant
        if def.once then
            shop.packs[key] = true
        end
        if g.goldenTrophy then
            table.insert(
                out,
                Grants.reward(player, data, { kind = "GoldenTrophy", count = g.goldenTrophy })
            )
        end
        if g.openCase then
            GarageService.addCase(player, data, g.openCase, 0, true) -- открыт сразу (readyAt = сейчас)
            table.insert(out, { kind = "OwnCase", amount = 0, minutes = 0, id = g.openCase })
        end
        if g.cashN then
            table.insert(out, Grants.reward(player, data, { kind = "Cash", n = g.cashN }))
        end
        if g.x2Minutes then
            table.insert(
                out,
                Grants.reward(player, data, { kind = "X2Cash", minutes = g.x2Minutes })
            )
        end
        if g.serverX2Minutes then
            Grants.serverX2(player, g.serverX2Minutes * 60)
            table.insert(
                out,
                { kind = "ServerX2Cash", amount = 0, minutes = g.serverX2Minutes, id = nil }
            )
        end
        if g.openNowMinutes then
            Grants.openNowCredit(player, data, g.openNowMinutes, ctx and ctx.preferredSlot)
            table.insert(
                out,
                { kind = "OpenNow", amount = 0, minutes = g.openNowMinutes, id = nil }
            )
        end
        for _, id in g.cosmetics or {} do
            table.insert(out, Grants.reward(player, data, { kind = "Cosmetic", id = id }))
        end
    end
    shop.purchases[key] = (shop.purchases[key] or 0) + 1
    shop.robuxSpent += def.robux or 0
    changed(player, data)
    return out
end

-- ─── Геймпассы ──────────────────────────────────────────────────────────────────────────────────
-- Отметить пасс и включить эффект. Повторный вызов — без последствий.
function Grants.pass(player: Player, data: Data, key: string)
    local shop = data.shop
    if shop.passes[key] or not M.Passes[key] then
        return
    end
    SessionStore.settleRegister(data, player) -- множители меняются → касса до этого момента по-старому
    shop.passes[key] = true
    local E = M.PassEffects
    if key == "PassGarageWing" then
        data.bonusSlots = E.BonusSlots
        GarageLogic.drainQueue(data :: any, os.time(), GarageService.unpackFor(data))
    elseif key == "PassFastUnpack" then
        -- уже идущие таймеры тоже ×1/3
        local now = os.time()
        for _, s in data.slots do
            if s.kind == "Case" and (s.readyAt or 0) > now then
                s.readyAt = now + math.ceil((s.readyAt :: number - now) * E.FastUnpackMult)
            end
        end
    elseif key == "PassVIP" then
        player:SetAttribute("VIP", true)
    end
    Logger.info("Shop", `{player.Name}: геймпасс {key}`)
    changed(player, data)
end

-- Атрибуты игрока для других систем: VIP (чат-тег, табличка гаража), экипированная косметика (VFX).
function Grants.applyAttributes(player: Player, data: Data)
    player:SetAttribute("VIP", data.shop.passes.PassVIP == true)
    for _, cat in M.CosmeticCategories do
        player:SetAttribute(`Equipped{cat}`, data.shop.equipped[cat] or "")
    end
end

return Grants
