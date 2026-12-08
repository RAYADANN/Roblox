--!strict
-- Монетизация в ClientStore: типы, начальные значения и статичный каталог магазина (из Monetization).
-- UI читает поля через ClientStore.get()/subscribe(); описание полей — docs/reports/coder-monetization.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monetization = require(ReplicatedStorage.shared.config.Monetization)

local M = Monetization :: any

-- Товар каталога (статично). kind: "pass" | "product" | "cosmetic".
export type CatalogItem = {
    key: string,
    kind: string,
    name: string,
    description: string,
    robux: number,
    tab: string, -- Featured | Passes | Cash | Boosts | Cosmetics | Hidden (Open Now — из карточки кейса)
    enabled: boolean, -- false — не показывать (товар выключен в конфиге)
    configured: boolean, -- false — id ещё не вставлен (покупка ответит notice.product_not_configured)
    order: number,
    badge: string?, -- "BEST VALUE", "GUARANTEED RAINBOW", "-16%"
    once: boolean, -- раз в жизни (паки, бандлы)
    category: string?, -- косметика: Trail | CrashFx | Skin | GateFx
    source: string?, -- косметика-награда: Default | Daily | Group | StarterPack | ProPack
    contents: { string }?, -- бандлы/паки: косметика внутри
}
-- Награда для показа (Daily, подарки, группа, «выдано»).
export type RewardView = {
    kind: string, -- Cash | X2Cash | OwnCase | OpenNow | GoldenTrophy | Cosmetic | ServerX2Cash
    amount: number, -- Cash: деньги; GoldenTrophy: штук
    minutes: number, -- X2Cash / OpenNow / ServerX2Cash
    id: string?, -- Cosmetic: id; OwnCase: CaseId
}
export type ShopState = {
    loaded: boolean, -- false до первого ShopSync
    passes: { [string]: boolean },
    cosmetics: { [string]: boolean },
    equipped: { [string]: string }, -- категория → id ("" — ничего)
    x2EndsAt: number, -- личный x2: время сервера (workspace:GetServerTimeNow()), 0 — нет
    serverX2EndsAt: number,
    serverX2By: string,
    permanentMult: number, -- пасс 2x × VIP (1, 1.15, 2, 2.3)
    boostMult: number, -- сейчас: пасс × VIP × личный x2 × серверный x2 (до 9.2)
    nextGateCase: string, -- CaseId следующих ворот
    nextGateCash: number, -- N
    cashPacks: { [string]: number }, -- CashPackS…XL → сумма денег для этого игрока
    packs: { [string]: number }, -- StarterPack / ProPack → конец окна (0 — недоступен)
    openNowCredits: { [string]: number }, -- "5" | "15" | "45" | "90" → сколько
    vipFreeOpenNow: boolean, -- VIP: бесплатный Open Now сегодня ещё есть
}
export type DailyState = {
    day: number, -- 1..7
    streak: number,
    claimable: boolean,
    firstCycle: boolean,
    nextResetAt: number,
    days: { { RewardView } }, -- 7 дней
}
export type GiftsState = {
    seconds: number, -- сыграно сегодня на момент at; живое = seconds + (GetServerTimeNow() − at)
    at: number,
    resetAt: number,
    claimed: { boolean }, -- 8
    list: { { minutes: number, reward: RewardView } },
}
export type GroupState = { groupId: number, claimed: boolean, rewards: { RewardView } }

local MonetState = {}

local function buildCatalog(): { CatalogItem }
    local items: { CatalogItem } = {}
    for key, p in M.Passes do
        table.insert(items, {
            key = key,
            kind = "pass",
            name = p.name,
            description = p.description,
            robux = p.robux,
            tab = "Passes",
            enabled = p.enabled,
            configured = p.id > 0,
            order = p.order,
            once = true,
        })
    end
    for key, p in M.Products do
        table.insert(items, {
            key = key,
            kind = "product",
            name = p.name,
            description = p.description,
            robux = p.robux,
            tab = p.tab,
            enabled = p.enabled,
            configured = p.id > 0,
            order = p.order,
            badge = p.badge,
            once = p.once == true,
            contents = if p.grant.cosmetics then table.clone(p.grant.cosmetics) else nil,
        })
    end
    for key, c in M.Cosmetics do
        table.insert(items, {
            key = key,
            kind = "cosmetic",
            name = c.name,
            description = "",
            robux = c.robux,
            tab = "Cosmetics",
            enabled = c.enabled and c.robux > 0,
            configured = c.id > 0,
            order = c.order,
            once = true,
            category = c.category,
            source = c.source,
        })
    end
    table.sort(items, function(a, b)
        if a.tab ~= b.tab then
            return a.tab < b.tab
        end
        if a.order ~= b.order then
            return a.order < b.order
        end
        return a.key < b.key
    end)
    for _, i in items do
        table.freeze(i)
    end
    return table.freeze(items)
end

MonetState.catalog = buildCatalog()

function MonetState.initial(): { [string]: any }
    return {
        shopCatalog = MonetState.catalog,
        shop = {
            loaded = false,
            passes = {},
            cosmetics = { CrashTestDummy = true },
            equipped = table.clone(M.DefaultEquipped),
            x2EndsAt = 0,
            serverX2EndsAt = 0,
            serverX2By = "",
            permanentMult = 1,
            boostMult = 1,
            nextGateCase = "Toolbox",
            nextGateCash = 0,
            cashPacks = {},
            packs = {},
            openNowCredits = {},
            vipFreeOpenNow = false,
        } :: ShopState,
        daily = nil :: DailyState?,
        gifts = nil :: GiftsState?,
        group = nil :: GroupState?,
        settings = MonetState.defaultSettings(),
        lastGrant = nil,
        serverBoost = nil,
    }
end

function MonetState.defaultSettings(): { [string]: any }
    local out = {}
    for _, def in M.Settings do
        out[def.key] = def.default
    end
    return out
end

return MonetState
