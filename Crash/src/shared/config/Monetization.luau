--!strict
-- Монетизация Crash: геймпассы, developer products, косметика, Daily, Playtime Gifts, Group, Settings.
-- Источник: docs/monetization-v1.md + решения Даниила contracts §29 (Golden Trophy 99/249/799 с первой
-- минуты; x2 Cash буст 3 R$; все множители перемножаются; +2 слота → 14; Daily с Golden Trophy на 7-й
-- день только первого цикла; Rewards = 8 подарков 3–60 мин + группа).
--
-- ID: 0 = товар ещё не создан на create.roblox.com → покупка отвечает notice.product_not_configured.
-- Даниил вставляет id в поля `id` ниже (список с ценами и описаниями — docs/reports/coder-monetization.md).
-- Модуль чистый (без require и game API): его читают сервер, клиент (каталог для UI) и Lune-тесты.
-- «N» — цена кейса, который открывает СЛЕДУЮЩИЕ ворота для игрока (NextGateCase ниже).

local M = {}

-- ─── Геймпассы (навсегда) ────────────────────────────────────────────────────────────────────────
export type PassDef = {
    key: string,
    id: number, -- GamePassId; 0 — не создан
    robux: number,
    name: string,
    description: string,
    enabled: boolean,
    order: number,
}
M.Passes = {
    Pass2xCash = {
        key = "Pass2xCash",
        id = 0,
        robux = 299,
        name = "2x Cash",
        description = "Double all cash forever: runs and garage income.",
        enabled = true,
        order = 1,
    },
    PassVIP = {
        key = "PassVIP",
        id = 0,
        robux = 199,
        name = "VIP",
        description = "+15% cash, golden [VIP] tag, golden garage sign and 1 free Open Now (up to 15 min) every day.",
        enabled = true,
        order = 2,
    },
    PassFastUnpack = {
        key = "PassFastUnpack",
        id = 0,
        robux = 299,
        name = "3x Faster Unpack",
        description = "All case unpack timers are 3 times shorter.",
        enabled = true,
        order = 3,
    },
    PassGarageWing = {
        key = "PassGarageWing",
        id = 0,
        robux = 199,
        name = "+2 Garage Slots",
        description = "Opens 2 extra garage slots (13 and 14) in the VIP wing.",
        enabled = true,
        order = 4,
    },
    PassAutoCollect = {
        key = "PassAutoCollect",
        id = 0,
        robux = 49,
        name = "Auto Collect",
        description = "Your cash register empties itself every 10 seconds.",
        enabled = true,
        order = 5,
    },
    PassDoubleOffline = {
        key = "PassDoubleOffline",
        id = 0,
        robux = 99,
        name = "2x Offline Earnings",
        description = "Offline income 50% instead of 25%, up to 12 hours instead of 8.",
        enabled = true,
        order = 6,
    },
} :: { [string]: PassDef }

-- Эффекты пассов (числа — здесь, код их только читает)
M.PassEffects = {
    CashMult = 2, -- Pass2xCash
    VipCashMult = 1.15, -- PassVIP: +15 % денег
    VipFreeOpenNowMinutes = 15, -- PassVIP: 1 бесплатный Open Now в UTC-сутки, если осталось ≤ 15 мин
    FastUnpackMult = 1 / 3, -- PassFastUnpack
    BonusSlots = 2, -- PassGarageWing: места 13 и 14
    AutoCollectSeconds = 10, -- PassAutoCollect
    OfflineRate = 0.5, -- PassDoubleOffline (без пасса — Balance.Income.OfflineRate 0.25)
    OfflineMaxSeconds = 12 * 3600, -- без пасса — 8 ч
}

-- ─── Developer products ─────────────────────────────────────────────────────────────────────────
-- grant — что выдаёт товар (поля читает Grants на сервере):
--   goldenTrophy = n          — n кейсов Golden Trophy в гараж (слот / очередь / инвентарь)
--   openNowMinutes = m        — «Open Now» для кейса с остатком ≤ m мин (кредит, если кейса нет)
--   cashN = k                 — k × N денег (на баланс, без множителей)
--   x2Minutes = m             — личный x2 Cash на m мин (время складывается, тикает только в игре)
--   serverX2Minutes = m       — x2 Cash всему серверу на m мин + объявление
--   openCase = CaseId         — кейс, открытый сразу (Starter Pack: Toolbox)
--   cosmetics = { id }        — косметика навсегда
-- once = true — покупка раз в жизни; window — окно показа (секунды от firstJoin / Rebirth 1).
export type ProductGrant = {
    goldenTrophy: number?,
    openNowMinutes: number?,
    cashN: number?,
    x2Minutes: number?,
    serverX2Minutes: number?,
    openCase: string?,
    cosmetics: { string }?,
}
export type ProductDef = {
    key: string,
    id: number, -- DeveloperProductId; 0 — не создан
    robux: number,
    name: string,
    description: string,
    tab: string, -- Featured | Cash | Boosts | Cases | Hidden (Open Now — из карточки кейса) | Cosmetics
    enabled: boolean,
    order: number,
    grant: ProductGrant,
    once: boolean?,
    windowFrom: string?, -- "firstJoin" | "rebirth1"
    windowSeconds: number?,
    badge: string?,
}
M.Products = {
    -- Golden Trophy (contracts §29: 99/249/799, с первой минуты)
    GoldenTrophy1 = {
        key = "GoldenTrophy1",
        id = 0,
        robux = 99,
        name = "Golden Trophy",
        description = "1 Golden Trophy case: Exclusive vehicle with a guaranteed Gold / Neon / Rainbow mutation.",
        tab = "Featured",
        enabled = true,
        order = 10,
        grant = { goldenTrophy = 1 },
    },
    GoldenTrophy3 = {
        key = "GoldenTrophy3",
        id = 0,
        robux = 249,
        name = "Golden Trophy x3",
        description = "3 Golden Trophy cases.",
        tab = "Featured",
        enabled = true,
        order = 11,
        grant = { goldenTrophy = 3 },
        badge = "-16%",
    },
    GoldenTrophy10 = {
        key = "GoldenTrophy10",
        id = 0,
        robux = 799,
        name = "Golden Trophy x10",
        description = "10 Golden Trophy cases. The LUCKY bar guarantees a Rainbow.",
        tab = "Featured",
        enabled = true,
        order = 12,
        grant = { goldenTrophy = 10 },
        badge = "GUARANTEED RAINBOW",
    },
    -- Open Now: цена по остатку таймера (≤ 5 / 15 / 45 / 90 мин)
    OpenNow5 = {
        key = "OpenNow5",
        id = 0,
        robux = 9,
        name = "Open Now",
        description = "Open a case right now (up to 5 min left).",
        tab = "Hidden",
        enabled = true,
        order = 20,
        grant = { openNowMinutes = 5 },
    },
    OpenNow15 = {
        key = "OpenNow15",
        id = 0,
        robux = 19,
        name = "Open Now",
        description = "Open a case right now (up to 15 min left).",
        tab = "Hidden",
        enabled = true,
        order = 21,
        grant = { openNowMinutes = 15 },
    },
    OpenNow45 = {
        key = "OpenNow45",
        id = 0,
        robux = 39,
        name = "Open Now",
        description = "Open a case right now (up to 45 min left).",
        tab = "Hidden",
        enabled = true,
        order = 22,
        grant = { openNowMinutes = 45 },
    },
    OpenNow90 = {
        key = "OpenNow90",
        id = 0,
        robux = 69,
        name = "Open Now",
        description = "Open a case right now (up to 90 min left).",
        tab = "Hidden",
        enabled = true,
        order = 23,
        grant = { openNowMinutes = 90 },
    },
    -- Деньги: доли N (на 99 R$ ≈ 1.02 / 1.0 / 1.09 / 1.19 — скидка за объём)
    CashPackS = {
        key = "CashPackS",
        id = 0,
        robux = 29,
        name = "Cash Pack S",
        description = "A pile of cash, scaled to your next gate.",
        tab = "Cash",
        enabled = true,
        order = 30,
        grant = { cashN = 0.3 },
    },
    CashPackM = {
        key = "CashPackM",
        id = 0,
        robux = 99,
        name = "Cash Pack M",
        description = "A bag of cash, scaled to your next gate.",
        tab = "Cash",
        enabled = true,
        order = 31,
        grant = { cashN = 1 },
    },
    CashPackL = {
        key = "CashPackL",
        id = 0,
        robux = 199,
        name = "Cash Pack L",
        description = "A case of cash, scaled to your next gate.",
        tab = "Cash",
        enabled = true,
        order = 32,
        grant = { cashN = 2.2 },
    },
    CashPackXL = {
        key = "CashPackXL",
        id = 0,
        robux = 399,
        name = "Cash Pack XL",
        description = "A vault of cash, scaled to your next gate.",
        tab = "Cash",
        enabled = true,
        order = 33,
        grant = { cashN = 4.8 },
        badge = "BEST VALUE",
    },
    -- Паки (раз в жизни, с окном)
    StarterPack = {
        key = "StarterPack",
        id = 0,
        robux = 49,
        name = "Starter Pack",
        description = "Toolbox case opened instantly + x2 Cash 30 min + cash + Rookie Trail.",
        tab = "Featured",
        enabled = true,
        order = 1,
        grant = { openCase = "Toolbox", x2Minutes = 30, cashN = 1, cosmetics = { "RookieTrail" } },
        once = true,
        windowFrom = "firstJoin",
        windowSeconds = 48 * 3600,
    },
    ProPack = {
        key = "ProPack",
        id = 0,
        robux = 149,
        name = "Pro Pack",
        description = "Golden Trophy + x2 Cash 60 min + cash + Pro Crash effect.",
        tab = "Featured",
        enabled = true,
        order = 2,
        grant = { goldenTrophy = 1, x2Minutes = 60, cashN = 2, cosmetics = { "ProCrash" } },
        once = true,
        windowFrom = "rebirth1",
        windowSeconds = 72 * 3600,
    },
    -- Бусты. §29: временный x2 Cash (кнопка HUD) = 3 R$.
    Boost2xCash15 = {
        key = "Boost2xCash15",
        id = 0,
        robux = 3,
        name = "x2 Cash 15 min",
        description = "Double cash for 15 minutes. Time stacks and only runs while you play.",
        tab = "Boosts",
        enabled = true,
        order = 40,
        grant = { x2Minutes = 15 },
    },
    -- Цена 60-минутного при x15 = 3 R$ не решена (было 149) → выключен до решения Даниила.
    Boost2xCash60 = {
        key = "Boost2xCash60",
        id = 0,
        robux = 149,
        name = "x2 Cash 60 min",
        description = "Double cash for 60 minutes. Time stacks and only runs while you play.",
        tab = "Boosts",
        enabled = false,
        order = 41,
        grant = { x2Minutes = 60 },
    },
    ServerCash15 = {
        key = "ServerCash15",
        id = 0,
        robux = 99,
        name = "Server x2 Cash 15 min",
        description = "Double cash for EVERYONE on the server for 15 minutes.",
        tab = "Boosts",
        enabled = true,
        order = 42,
        grant = { serverX2Minutes = 15 },
    },
    -- Бандлы косметики
    BundleStarterStyle = {
        key = "BundleStarterStyle",
        id = 0,
        robux = 199,
        name = "Starter Style",
        description = "Neon Trail + Comic POW + Banana skin.",
        tab = "Cosmetics",
        enabled = false, -- косметика продаётся, когда готовы визуалы (VFX)
        order = 90,
        grant = { cosmetics = { "NeonTrail", "ComicPow", "Banana" } },
        once = true,
    },
    BundleLegendStyle = {
        key = "BundleLegendStyle",
        id = 0,
        robux = 1499,
        name = "Legend Style",
        description = "Rainbow Trail + Black Hole + Golden Dummy + Thunder Gate.",
        tab = "Cosmetics",
        enabled = false,
        order = 91,
        grant = { cosmetics = { "RainbowTrail", "BlackHole", "GoldenDummy", "ThunderGate" } },
        once = true,
    },
} :: { [string]: ProductDef }

-- Серверные события (GoldenTrampoline 49, ZeroG 29, JunkRain 39) — геймплея ещё нет, в каталог не входят.

-- ─── Косметика ──────────────────────────────────────────────────────────────────────────────────
-- Покупка навсегда (developer product, повторно не продаётся). Сейчас только владение и экипировка
-- (атрибуты игрока Equipped<Category>); визуалы — VFX-агент. id = 0 и robux = 0 — только награда.
export type CosmeticDef = {
    key: string,
    category: string, -- Trail | CrashFx | Skin | GateFx
    id: number, -- DeveloperProductId
    robux: number, -- 0 — не продаётся (награда / по умолчанию)
    name: string,
    enabled: boolean, -- продаётся (когда готов визуал)
    order: number,
    source: string?, -- откуда берётся бесплатно: "Default" | "Daily" | "Group" | "StarterPack" | "ProPack"
}
M.CosmeticCategories = { "Trail", "CrashFx", "Skin", "GateFx" }
M.DefaultEquipped = { Trail = "", CrashFx = "", Skin = "CrashTestDummy", GateFx = "" }
local function c(
    key: string,
    category: string,
    robux: number,
    name: string,
    order: number,
    source: string?
): CosmeticDef
    return {
        key = key,
        category = category,
        id = 0,
        robux = robux,
        name = name,
        enabled = false, -- включить, когда VFX-агент сделает визуал
        order = order,
        source = source,
    }
end
M.Cosmetics = {
    SparkTrail = c("SparkTrail", "Trail", 19, "Spark Trail", 1),
    TireSmoke = c("TireSmoke", "Trail", 49, "Tire Smoke", 2),
    NeonTrail = c("NeonTrail", "Trail", 99, "Neon Trail", 3),
    FlameTrail = c("FlameTrail", "Trail", 199, "Flame Trail", 4),
    LightningTrail = c("LightningTrail", "Trail", 399, "Lightning Trail", 5),
    RainbowTrail = c("RainbowTrail", "Trail", 799, "Rainbow Trail", 6),
    GalaxyTrail = c("GalaxyTrail", "Trail", 1499, "Galaxy Trail", 7),
    RookieTrail = c("RookieTrail", "Trail", 0, "Rookie Trail", 8, "StarterPack"),
    DailySpark = c("DailySpark", "Trail", 0, "Daily Spark", 9, "Daily"),
    CrewTrail = c("CrewTrail", "Trail", 0, "Crew Trail", 10, "Group"),
    ComicPow = c("ComicPow", "CrashFx", 49, "Comic POW", 1),
    ConfettiBlast = c("ConfettiBlast", "CrashFx", 99, "Confetti Blast", 2),
    LightningStrike = c("LightningStrike", "CrashFx", 149, "Lightning Strike", 3),
    BlackHole = c("BlackHole", "CrashFx", 299, "Black Hole", 4),
    NukeCrash = c("NukeCrash", "CrashFx", 499, "Nuke Crash", 5),
    ProCrash = c("ProCrash", "CrashFx", 0, "Pro Crash", 6, "ProPack"),
    CrashTestDummy = c("CrashTestDummy", "Skin", 0, "Crash Test Dummy", 1, "Default"),
    Banana = c("Banana", "Skin", 99, "Banana", 2),
    Skeleton = c("Skeleton", "Skin", 149, "Skeleton", 3),
    KnightArmor = c("KnightArmor", "Skin", 199, "Knight Armor", 4),
    Astronaut = c("Astronaut", "Skin", 249, "Astronaut", 5),
    GoldenDummy = c("GoldenDummy", "Skin", 499, "Golden Dummy", 6),
    GlassShatter = c("GlassShatter", "GateFx", 49, "Glass Shatter", 1),
    Fireworks = c("Fireworks", "GateFx", 99, "Fireworks", 2),
    PixelBurst = c("PixelBurst", "GateFx", 149, "Pixel Burst", 3),
    ThunderGate = c("ThunderGate", "GateFx", 299, "Thunder Gate", 4),
} :: { [string]: CosmeticDef }

-- ─── Бусты денег (contracts §29: всё перемножается) ──────────────────────────────────────────────
M.Boosts = {
    PersonalX2 = 2, -- временный личный x2 Cash
    ServerX2 = 2, -- серверный x2 Cash
}

-- N = цена кейса следующих ворот: по самой глубокой открытой зоне игрока (monetization-v1 §2).
M.NextGateCase = {
    [1] = "Toolbox",
    [2] = "GarageVault",
    [3] = "NitroEngine",
    [4] = "CrystalCore",
} :: { [number]: string }
M.NextGateCaseDefault = "DragonEgg" -- зона 5 и глубже

-- ─── Награды (Daily / Playtime / Group) ─────────────────────────────────────────────────────────
-- kind: Cash (n × N) | X2Cash (minutes) | OwnCase (кейс самой высокой редкости, что есть у игрока)
--     | OpenNow (minutes — кредит Open Now) | GoldenTrophy (count) | Cosmetic (id)
-- firstCycle = true — только в первом цикле Daily; laterCycles = true — только со второго.
export type RewardItem = {
    kind: string,
    n: number?,
    minutes: number?,
    count: number?,
    id: string?,
    firstCycle: boolean?,
    laterCycles: boolean?,
}
M.Daily = {
    -- UTC-сутки; пропуск дня → серия с дня 1
    Days = {
        { { kind = "Cash", n = 0.3 } },
        { { kind = "X2Cash", minutes = 15 } },
        { { kind = "Cash", n = 0.6 } },
        { { kind = "OwnCase" } },
        { { kind = "Cash", n = 1 }, { kind = "OpenNow", minutes = 15 } },
        {
            { kind = "X2Cash", minutes = 30 },
            { kind = "Cosmetic", id = "DailySpark", firstCycle = true },
        },
        {
            { kind = "GoldenTrophy", count = 1, firstCycle = true },
            { kind = "Cash", n = 2, laterCycles = true },
            { kind = "X2Cash", minutes = 60, laterCycles = true },
        },
    } :: { { RewardItem } },
}

-- 8 подарков: минуты игры за UTC-сутки (сумма сессий за день, чтобы перезаход не фармил 3-минутный).
-- ResetPerSession = true — считать с нуля в каждой сессии (вариант «за сессию» из брифа).
-- [Предложение кодера] — награды по диапазонам monetization-v1 §4.2 A.
M.PlaytimeGifts = {
    ResetPerSession = false,
    Gifts = {
        { minutes = 3, reward = { kind = "Cash", n = 0.1 } },
        { minutes = 6, reward = { kind = "X2Cash", minutes = 5 } },
        { minutes = 10, reward = { kind = "Cash", n = 0.2 } },
        { minutes = 15, reward = { kind = "OpenNow", minutes = 5 } },
        { minutes = 20, reward = { kind = "Cash", n = 0.3 } },
        { minutes = 30, reward = { kind = "X2Cash", minutes = 10 } },
        { minutes = 45, reward = { kind = "Cash", n = 0.5 } },
        { minutes = 60, reward = { kind = "OwnCase" } },
    } :: { { minutes: number, reward: RewardItem } },
}

M.Group = {
    GroupId = 0, -- Даниил: id группы Roblox (0 — награда недоступна)
    Rewards = {
        { kind = "X2Cash", minutes = 30 },
        { kind = "Cosmetic", id = "CrewTrail" },
    } :: { RewardItem },
}

-- ─── Settings (monetization-v1 §5): 12 значений + кнопка Restore Purchases ─────────────────────
-- Сервер только хранит и проверяет. "Auto" — решает клиент по устройству.
export type SettingDef = {
    key: string,
    type: string, -- "slider" | "enum" | "bool"
    default: any,
    min: number?,
    max: number?,
    step: number?,
    values: { string }?,
    order: number,
}
M.Settings = {
    { key = "Music", type = "slider", default = 60, min = 0, max = 100, step = 1, order = 1 },
    {
        key = "SoundEffects",
        type = "slider",
        default = 80,
        min = 0,
        max = 100,
        step = 1,
        order = 2,
    },
    {
        key = "CameraShake",
        type = "enum",
        default = "Auto",
        values = { "Auto", "Off", "Low", "Full" },
        order = 3,
    },
    {
        key = "LowGraphics",
        type = "enum",
        default = "Auto",
        values = { "Auto", "On", "Off" },
        order = 4,
    },
    { key = "HideOtherBodies", type = "bool", default = false, order = 5 },
    { key = "HideOthersEffects", type = "bool", default = false, order = 6 },
    { key = "SkipCaseCutscene", type = "bool", default = false, order = 7 },
    { key = "FastOpen", type = "bool", default = true, order = 7 }, -- 01.11 lead: Fast Open for Common/Uncommon (cutscene)
    { key = "SlowMoOnGateSmash", type = "bool", default = true, order = 8 },
    { key = "DamageNumbers", type = "bool", default = true, order = 9 },
    { key = "UIScale", type = "slider", default = 100, min = 80, max = 120, step = 10, order = 10 },
    {
        key = "ServerAnnouncements",
        type = "enum",
        default = "All",
        values = { "All", "MineOnly", "Off" },
        order = 11,
    },
    {
        key = "Language",
        type = "enum",
        default = "Auto",
        values = { "Auto", "English", "Russian" },
        order = 12,
    },
} :: { SettingDef }

M.LedgerMax = 100 -- сколько последних PurchaseId хранить в сохранении (защита от двойной выдачи)

return M
