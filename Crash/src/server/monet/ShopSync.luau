--!strict
-- Состояние магазина и наград для клиента (событие ShopSync): пассы, косметика, бусты, N и суммы
-- Cash Pack, паки с таймером, кредиты Open Now, Daily, подарки за время, группа, настройки.
-- Как SessionStore.sync: несколько изменений за кадр → один ShopSync.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BoostState = require(script.Parent.BoostState)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local RewardsLogic = require(ReplicatedStorage.shared.logic.RewardsLogic)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

local M = Monetization :: any
local B = Balance :: any
local ShopSync = {}

local dirty: { [Player]: boolean } = {}

function ShopSync.nextGateCash(data: Data): number
    return MonetLogic.nextGateCash(M, B, MonetLogic.deepestZone(data.zonesUnlocked))
end

-- Награда для показа: деньги уже × N, «свой» кейс — уже выбран.
function ShopSync.rewardView(data: Data, item: any): any
    local amount = 0
    local id = item.id
    if item.kind == "Cash" then
        amount = MonetLogic.cashAmount(item.n or 0, ShopSync.nextGateCash(data))
    elseif item.kind == "GoldenTrophy" then
        amount = item.count or 1
    elseif item.kind == "OwnCase" then
        local rarities = {}
        for _, v in data.vehicles do
            table.insert(rarities, SessionStore.rarityOf(v))
        end
        id = MonetLogic.ownRarityCase(B, rarities, data.rebirths)
    end
    return { kind = item.kind, amount = amount, minutes = item.minutes or 0, id = id }
end

local function views(data: Data, items: { any }): { any }
    local out = {}
    for _, item in items do
        table.insert(out, ShopSync.rewardView(data, item))
    end
    return out
end

local function sortedTrue(t: { [string]: boolean }): { string }
    local out = {}
    for k, on in t do
        if on then
            table.insert(out, k)
        end
    end
    table.sort(out)
    return out
end

local function dailyPayload(data: Data, now: number): any
    local v = RewardsLogic.dailyView(data.shop.daily, now)
    local days = {}
    for day = 1, #M.Daily.Days do
        table.insert(
            days,
            { rewards = views(data, RewardsLogic.dayRewards(M.Daily.Days, day, v.firstCycle)) }
        )
    end
    return {
        day = v.day,
        streak = v.streak,
        claimable = v.claimable,
        firstCycle = v.firstCycle,
        nextResetAt = v.nextResetAt,
        days = days,
    }
end

local function giftsPayload(data: Data, now: number): any
    local p = data.shop.playtime
    RewardsLogic.playtimeTick(p, now)
    local claimed, list = {}, {}
    for i, g in M.PlaytimeGifts.Gifts do
        table.insert(claimed, p.claimed[tostring(i)] == true)
        table.insert(list, { minutes = g.minutes, reward = ShopSync.rewardView(data, g.reward) })
    end
    return {
        seconds = p.seconds,
        at = if p.at > 0 then p.at else now,
        resetAt = (RewardsLogic.dayIndex(now) + 1) * 86400,
        claimed = claimed,
        list = list,
    }
end

local function settingsPayload(data: Data): any
    local out = {}
    for _, def in M.Settings do
        local v = RewardsLogic.settingValue(M.Settings, data.shop.settings, def.key)
        table.insert(out, {
            key = def.key,
            num = if typeof(v) == "number" then v else nil,
            text = if typeof(v) == "string" then v else nil,
            flag = if typeof(v) == "boolean" then v else nil,
        })
    end
    return out
end

local function flush(player: Player)
    local data = SessionStore.get(player)
    if not data then
        return
    end
    local now = os.time()
    local shop = data.shop
    local N = ShopSync.nextGateCash(data)
    local cashPacks, packs = {}, {}
    for key, p in M.Products do
        if p.grant.cashN and p.tab == "Cash" then
            table.insert(cashPacks, { key = key, amount = MonetLogic.cashAmount(p.grant.cashN, N) })
        end
        if p.once and p.windowFrom then
            local ends = MonetLogic.packEndsAt(p, shop, now)
            table.insert(packs, { key = key, endsAt = if ends == math.huge then 0 else ends })
        end
    end
    table.sort(cashPacks, function(a, b)
        return a.amount < b.amount
    end)
    local credits = {}
    for k, n in shop.openNowCredits do
        local m = tonumber(k)
        if m and n > 0 then
            table.insert(credits, { minutes = m, count = math.min(n, 65535) })
        end
    end
    local equipped = {}
    for _, cat in M.CosmeticCategories do
        table.insert(equipped, { category = cat, id = shop.equipped[cat] or "" })
    end
    local cosmetics = sortedTrue(shop.cosmetics)
    if not table.find(cosmetics, "CrashTestDummy") then
        table.insert(cosmetics, "CrashTestDummy") -- скин по умолчанию есть у всех
    end
    Net.ShopSync.Fire(player, {
        passes = sortedTrue(shop.passes),
        cosmetics = cosmetics,
        equipped = equipped,
        x2EndsAt = if shop.x2EndsAt > now then shop.x2EndsAt else 0,
        serverX2EndsAt = if BoostState.serverX2EndsAt > now then BoostState.serverX2EndsAt else 0,
        serverX2By = BoostState.serverX2By,
        permanentMult = SessionStore.permanentMult(data),
        boostMult = SessionStore.boostMult(data, now),
        nextGateCase = MonetLogic.nextGateCase(M, MonetLogic.deepestZone(data.zonesUnlocked)) :: any,
        nextGateCash = N,
        cashPacks = cashPacks,
        packs = packs,
        openNowCredits = credits,
        vipFreeOpenNow = shop.passes.PassVIP == true
            and shop.vipFreeDay ~= RewardsLogic.dayIndex(now),
        daily = dailyPayload(data, now),
        gifts = giftsPayload(data, now),
        group = {
            groupId = M.Group.GroupId,
            claimed = shop.groupClaimed,
            rewards = views(data, M.Group.Rewards),
        },
        settings = settingsPayload(data),
    })
end

function ShopSync.mark(player: Player)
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

return ShopSync
