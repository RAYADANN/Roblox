--!strict
-- Единый конфиг баланса Crash. Все числа меняются здесь, без правки кода.
-- Ядро v3 (contracts §24–§26, УТВЕРЖДЕНО Даниилом 01.11): docs/GDD-core-v3.md + docs/balance/balance-v3.md.
-- Числа зон привязаны к НОМЕРУ зоны (§26): 1 Junkyard, 2 Forest, 3 Old Mine, 4 Crystal Caves, 5 Lost City,
-- 6 Ice Caves, 7 Magma, 8 Core. [Предложение кодера] — только там, где документ числа не дал.
-- Единицы: расстояния и скорости — studs и studs/s; время — секунды.
-- Модуль чистый (без require и game API): его читают и сервер, и клиент, и Lune-тесты.

export type Rarity =
    "Common"
    | "Uncommon"
    | "Rare"
    | "Epic"
    | "Legendary"
    | "Mythic"
    | "Exclusive"
    | "Secret"
export type Mutation = "None" | "Gold" | "Neon" | "Rainbow"
export type Profile = "Allrounder" | "Speedster" | "Tank" | "Bouncer" | "Pinata" | "Star"
export type CaseId =
    "JunkCrate"
    | "Toolbox"
    | "GarageVault"
    | "NitroEngine"
    | "CrystalCore"
    | "DragonEgg"
    | "GoldenTrophy"

local Balance = {}

-- ─── Редкости (balance-v3 §1.1) ──────────────────────────────────────────────────────────────────
Balance.RARITIES = (
    { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Exclusive", "Secret" } :: any
) :: { Rarity }
-- Лестница кейсов за монеты: «своя / +1 / +2» считаются по ней (Exclusive и Secret вне лестницы).
Balance.RARITY_LADDER = (
    { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" } :: any
) :: { Rarity }

export type RarityDef = {
    rank: number, -- ранг ворот (GDD-core-v3 §4.1)
    baseSpeed: number, -- SPEED Lv1, studs/s
    armor: number, -- «броня» тела
    partsMult: number, -- CarParts.RarityMult
    partsMin: number,
    partsMax: number,
    income: number, -- $/s на слоте гаража
    upgradeBase: number, -- цена Lv1→2
    sell: number?, -- nil — не продаётся
}
Balance.Rarity = {
    Common = {
        rank = 1,
        baseSpeed = 55,
        armor = 0,
        partsMult = 1,
        partsMin = 3,
        partsMax = 5,
        income = 2,
        upgradeBase = 8,
        sell = 100,
    },
    Uncommon = {
        rank = 2,
        baseSpeed = 72,
        armor = 0.08,
        partsMult = 1.25,
        partsMin = 4,
        partsMax = 6,
        income = 3,
        upgradeBase = 20,
        sell = 240,
    },
    Rare = {
        rank = 3,
        baseSpeed = 93,
        armor = 0.15,
        partsMult = 1.5,
        partsMin = 5,
        partsMax = 8,
        income = 6,
        upgradeBase = 80,
        sell = 1200,
    },
    Epic = {
        rank = 4,
        baseSpeed = 121,
        armor = 0.30,
        partsMult = 2,
        partsMin = 6,
        partsMax = 9,
        income = 12,
        upgradeBase = 400,
        sell = 7000,
    },
    Legendary = {
        rank = 5,
        baseSpeed = 157,
        armor = 0.42,
        partsMult = 3,
        partsMin = 8,
        partsMax = 11,
        income = 32,
        upgradeBase = 2400,
        sell = 40000,
    },
    Mythic = {
        rank = 6,
        baseSpeed = 204,
        armor = 0.52,
        partsMult = 4,
        partsMin = 10,
        partsMax = 13,
        income = 100,
        upgradeBase = 16000,
        sell = 300000,
    },
    -- Q1 (§26): Exclusive = ранг 5 навсегда, мутация ранг не поднимает; не продаётся.
    Exclusive = {
        rank = 5,
        baseSpeed = 175,
        armor = 0.52,
        partsMult = 4,
        partsMin = 12,
        partsMax = 15,
        income = 40,
        upgradeBase = 2400,
        sell = nil,
    },
    Secret = {
        rank = 7,
        baseSpeed = 230,
        armor = 0.60,
        partsMult = 6,
        partsMin = 12,
        partsMax = 16,
        income = 300,
        upgradeBase = 40000,
        sell = 600000,
    },
} :: { [Rarity]: RarityDef }

-- ─── Профили (balance-v3 §1.2) ──────────────────────────────────────────────────────────────────
export type ProfileDef = {
    speedMult: number,
    weight: number, -- 1..5
    bounce: number, -- 1..5
    parts: number, -- 1..5 (PARTS / «прочность»)
    runMoneyMult: number, -- цель калибровки физики, не множитель в коде
    incomeMult: number,
    caseWeight: number, -- вес выпадения внутри редкости
}
Balance.PROFILE_ORDER = (
    { "Allrounder", "Speedster", "Tank", "Bouncer", "Pinata", "Star" } :: any
) :: { Profile }
Balance.Profiles = {
    Allrounder = {
        speedMult = 1.00,
        weight = 3,
        bounce = 3,
        parts = 3,
        runMoneyMult = 1.00,
        incomeMult = 1,
        caseWeight = 30,
    },
    Speedster = {
        speedMult = 1.04,
        weight = 2,
        bounce = 2,
        parts = 2,
        runMoneyMult = 0.97,
        incomeMult = 1,
        caseWeight = 25,
    },
    Tank = {
        speedMult = 0.96,
        weight = 5,
        bounce = 1,
        parts = 3,
        runMoneyMult = 1.05,
        incomeMult = 1,
        caseWeight = 20,
    },
    Bouncer = {
        speedMult = 1.00,
        weight = 1,
        bounce = 5,
        parts = 2,
        runMoneyMult = 1.08,
        incomeMult = 1,
        caseWeight = 13,
    },
    Pinata = {
        speedMult = 1.00,
        weight = 2,
        bounce = 2,
        parts = 5,
        runMoneyMult = 1.08,
        incomeMult = 1,
        caseWeight = 8,
    },
    Star = {
        speedMult = 1.04,
        weight = 4,
        bounce = 4,
        parts = 4,
        runMoneyMult = 1.20,
        incomeMult = 1.5,
        caseWeight = 4,
    },
} :: { [Profile]: ProfileDef }

-- Физика статов (GDD-core-v3 §5.2): плотность машины × (DensityBase + DensityPerWeight × W);
-- броня тела + ArmorPerWeight × (W − 3); сила отбойников/батутов × (BounceBase + BouncePerPoint × B).
Balance.StatPhysics = {
    DensityBase = 0.6,
    DensityPerWeight = 0.2,
    ArmorPerWeight = 0.03,
    BounceBase = 0.8,
    BouncePerPoint = 0.1,
}

-- ─── 42 машины (contracts §21–§22, профили — GDD-core-v3 §5.4, способности — §6, Stage 2) ────
-- Порядок в каждом кейсе: Allrounder, Speedster, Tank, Bouncer, Pinata, Star.
-- displayName — английский (contracts §16). ability — id способности (реализация — этап 2).
export type VehicleDef = {
    id: string,
    displayName: string,
    displayNameEn: string, -- то же, что displayName (оставлено для старого UI)
    case: CaseId,
    rarity: Rarity,
    profile: Profile,
    ability: string?,
    -- вычисляется ниже из редкости и профиля:
    speed: number, -- SPEED Lv1 без мутации и тайминга
    weight: number,
    bounce: number,
    parts: number, -- PARTS 1..5
    partCount: number, -- сколько деталей платят за заход (durability)
    income: number, -- $/s без мутации и множителей
    sell: number?,
}
local ROSTER: { [CaseId]: { { any } } } = {
    JunkCrate = {
        { "ShoppingCart", "Shopping Cart" },
        { "WheelbarrowRacer", "Wheelbarrow Racer" },
        { "BathtubOnWheels", "Bathtub on Wheels" },
        { "OfficeChairRacer", "Office Chair Racer" },
        { "LawnMower", "Lawn Mower" },
        { "TrashBinKart", "Trash Bin Kart" },
    },
    Toolbox = {
        { "GolfCart", "Golf Cart" },
        { "GoKart", "Go-Kart" },
        { "Forklift", "Forklift" },
        { "PizzaScooter", "Pizza Scooter" },
        { "MiniTractor", "Mini Tractor" },
        { "QuadBike", "Quad Bike" },
    },
    GarageVault = {
        { "SchoolMinibus", "School Minibus" },
        { "OldTaxi", "Old Taxi" },
        { "TowTruck", "Tow Truck" },
        { "IceCreamTruck", "Ice Cream Truck" },
        { "GarbageTruck", "Garbage Truck" },
        { "PoliceCruiser", "Police Cruiser" },
    },
    NitroEngine = {
        { "HotRod", "Hot Rod", "FlameStart" },
        { "RallyCar", "Rally Car", "PaceNotes" },
        { "FireTruck", "Fire Truck", "WaterCannon" },
        { "DuneBuggy", "Dune Buggy", "SandHop" },
        { "MuscleCar", "Muscle Car", "Burnout" },
        { "DragRacer", "Drag Racer", "ChuteSnap" },
    },
    CrystalCore = {
        { "BigRed07", "Big Red 07", "PitCrew" },
        { "SharkCar", "Shark Car", "SharkBite" },
        { "MiniTank", "Mini Tank", "CannonLaunch" },
        { "OrangeCrusher", "Orange Crusher", "MonsterBounce" },
        { "Bulldozer", "Bulldozer", "Plow" },
        { "JetCar", "Jet Car", "Afterburner" },
    },
    DragonEgg = {
        { "PhoenixBike", "Phoenix Bike", "PhoenixDive" },
        { "RocketCouch", "Rocket Couch", "CouchRocket" },
        { "LavaGolem", "Lava Golem", "MagmaSkin" },
        { "UFOHover", "UFO Hover", "TractorBeam" },
        { "KrakenCar", "Kraken Car", "SecondChance" },
        { "DragonTruck", "Dragon Truck", "DragonBreath" },
    },
    GoldenTrophy = {
        { "GhostHearse", "Ghost Hearse", "GhostMode" },
        { "GoldenHypercar", "Golden Hypercar", "GoldRush" },
        { "MechWalker", "Mech Walker", "RocketPunch" },
        { "RoyalChariot", "Royal Chariot", "GoldenCoach" },
        { "DiamondLimo", "Diamond Limo", "DiscoTime" },
        { "NeonJetBike", "Neon Jet Bike", "NeonDash" },
    },
}

-- ─── Кейсы (balance-v3 §1.5, §26 Q5/Q6) ─────────────────────────────────────────────────────────
-- odds: доли «своя / +1 / +2» редкости по RARITY_LADDER (ниже своей — никогда).
-- lucky: n — на n-м открытии без улучшения гарантия; guarantee: "RarityUp" (+1 ранг) | "MutationGold"
-- (мутация Gold или лучше) | "Rainbow"; resetOn: "Better" (редкость выше кейса или любая мутация) | "Rainbow".
-- mutationOdds задано → мутация гарантирована (веса); иначе Balance.Mutations.Chance.
-- profileWeights задано → свои веса профилей (Golden Trophy щедрее к Star).
export type LuckyDef = { n: number, guarantee: string, resetOn: string }
export type CaseDef = {
    id: CaseId,
    order: number,
    displayName: string,
    rarity: Rarity,
    price: number, -- монеты; 0 — только за Robux
    robuxPrice: number?, -- [заглушка] реальной покупки нет
    unpackSeconds: number,
    firstUnpackSeconds: number?, -- самый первый кейс в жизни игрока
    speedUpPerMinute: number, -- [Предложение кодера]
    odds: { own: number, plus1: number, plus2: number },
    lucky: LuckyDef,
    rebirthRequired: number,
    unlocksZone: number, -- зона, которую открывает своя редкость (ранг)
    mutationOdds: { [Mutation]: number }?,
    profileWeights: { [Profile]: number }?,
}
Balance.CASE_ORDER = (
    {
        "JunkCrate",
        "Toolbox",
        "GarageVault",
        "NitroEngine",
        "CrystalCore",
        "DragonEgg",
        "GoldenTrophy",
    } :: any
) :: { CaseId }
Balance.Cases = {
    JunkCrate = {
        id = "JunkCrate",
        order = 1,
        displayName = "Junk Crate",
        rarity = "Common",
        price = 500,
        unpackSeconds = 30,
        firstUnpackSeconds = 10,
        speedUpPerMinute = 20,
        odds = { own = 0.78, plus1 = 0.17, plus2 = 0.05 },
        lucky = { n = 8, guarantee = "RarityUp", resetOn = "Better" },
        rebirthRequired = 0,
        unlocksZone = 1,
    },
    Toolbox = {
        id = "Toolbox",
        order = 2,
        displayName = "Toolbox",
        rarity = "Uncommon",
        price = 1200,
        unpackSeconds = 60,
        speedUpPerMinute = 30,
        odds = { own = 0.91, plus1 = 0.07, plus2 = 0.02 },
        lucky = { n = 12, guarantee = "RarityUp", resetOn = "Better" },
        rebirthRequired = 0,
        unlocksZone = 2,
    },
    GarageVault = {
        id = "GarageVault",
        order = 3,
        displayName = "Garage Vault",
        rarity = "Rare",
        price = 6000,
        unpackSeconds = 300,
        speedUpPerMinute = 60,
        odds = { own = 0.94, plus1 = 0.05, plus2 = 0.01 },
        lucky = { n = 15, guarantee = "RarityUp", resetOn = "Better" },
        rebirthRequired = 0,
        unlocksZone = 3,
    },
    NitroEngine = {
        id = "NitroEngine",
        order = 4,
        displayName = "Nitro Engine",
        rarity = "Epic",
        price = 35000,
        unpackSeconds = 900,
        speedUpPerMinute = 150,
        odds = { own = 0.96, plus1 = 0.03, plus2 = 0.01 },
        lucky = { n = 20, guarantee = "RarityUp", resetOn = "Better" },
        rebirthRequired = 0,
        unlocksZone = 4,
    },
    CrystalCore = {
        id = "CrystalCore",
        order = 5,
        displayName = "Crystal Core",
        rarity = "Legendary",
        price = 200000,
        unpackSeconds = 2700,
        speedUpPerMinute = 250,
        odds = { own = 0.97, plus1 = 0.03, plus2 = 0 },
        lucky = { n = 25, guarantee = "RarityUp", resetOn = "Better" },
        rebirthRequired = 1,
        unlocksZone = 5,
    },
    DragonEgg = {
        id = "DragonEgg",
        order = 6,
        displayName = "Dragon Egg",
        rarity = "Mythic",
        price = 1500000,
        unpackSeconds = 5400,
        speedUpPerMinute = 1000,
        odds = { own = 1, plus1 = 0, plus2 = 0 },
        lucky = { n = 20, guarantee = "MutationGold", resetOn = "Better" },
        rebirthRequired = 3,
        unlocksZone = 6,
    },
    GoldenTrophy = {
        id = "GoldenTrophy",
        order = 7,
        displayName = "Golden Trophy",
        rarity = "Exclusive",
        price = 0,
        robuxPrice = 99, -- contracts §29 (товар GoldenTrophy1 в Monetization)
        unpackSeconds = 60,
        speedUpPerMinute = 20,
        odds = { own = 1, plus1 = 0, plus2 = 0 },
        lucky = { n = 10, guarantee = "Rainbow", resetOn = "Rainbow" },
        rebirthRequired = 0,
        unlocksZone = 5,
        mutationOdds = { None = 0, Gold = 0.6, Neon = 0.3, Rainbow = 0.1 },
        profileWeights = {
            Allrounder = 25,
            Speedster = 20,
            Tank = 20,
            Bouncer = 15,
            Pinata = 12,
            Star = 8,
        },
    },
} :: { [CaseId]: CaseDef }
-- Старые уровни кейсов (сохранения до v3, contracts §13) → кейсы v3.
Balance.LegacyCaseTier = {
    Common = "JunkCrate",
    Rare = "GarageVault",
    Epic = "NitroEngine",
    Legendary = "CrystalCore",
    Mythic = "DragonEgg",
    Robux = "GoldenTrophy",
} :: { [string]: CaseId }
-- Машины прототипа (сохранения до v3) → машины ростера той же редкости (Allrounder/Star).
Balance.LegacyVehicles = {
    Scooter = "SchoolMinibus",
    Buggy = "HotRod",
    RaceCar = "BigRed07",
    JetCouch = "PhoenixBike",
    SecretProto = "DragonTruck",
} :: { [string]: string }

-- Решение Даниила: новый игрок получает только тележку.
Balance.StarterVehicles = { "ShoppingCart" }

-- ─── Мутации (balance-v3 §1.3, §1.5; GDD-core-v3 §7) ────────────────────────────────────────────
Balance.Mutations = {
    Chance = { Gold = 0.05, Neon = 0.02, Rainbow = 0.005 } :: { [Mutation]: number },
    SpeedMult = { None = 1, Gold = 1.05, Neon = 1.10, Rainbow = 1.20 } :: { [Mutation]: number },
    IncomeMult = { None = 1, Gold = 2, Neon = 3, Rainbow = 5 } :: { [Mutation]: number },
    GateBonus = { None = 0, Gold = 1, Neon = 1, Rainbow = 2 } :: { [Mutation]: number },
    Rank = { None = 0, Gold = 1, Neon = 2, Rainbow = 3 } :: { [Mutation]: number }, -- «лучше» для LUCKY
}

-- ─── Зоны и ворота (balance-v3 §1.3, порядок имён — contracts §26) ──────────────────────────────
export type ZoneDef = {
    index: number,
    name: string,
    topDepth: number, -- = атрибуты Zone_N.TopDepth/BottomDepth карты (01.11 синхронизировано), studs (= м)
    bottomDepth: number,
    gateRank: number, -- ранг, нужный для входа (зона 1 — 1, без ворот)
    moneyMult: number, -- = Bones.ZoneMult
    speedLo: number,
    speedHi: number,
    gateLaunchSpeed: number?, -- скорость, которую ворота дают телу при проходе
    cycleSeconds: number,
}
Balance.Zones = {
    {
        index = 1,
        name = "Junkyard",
        topDepth = 0,
        bottomDepth = 239.7,
        gateRank = 1,
        moneyMult = 1,
        speedLo = 53,
        speedHi = 75,
        gateLaunchSpeed = nil,
        cycleSeconds = 30,
    },
    {
        index = 2,
        name = "Forest",
        topDepth = 239.7,
        bottomDepth = 405.2,
        gateRank = 2,
        moneyMult = 2.2,
        speedLo = 69,
        speedHi = 99,
        gateLaunchSpeed = 70,
        cycleSeconds = 35,
    },
    {
        index = 3,
        name = "Old Mine",
        topDepth = 405.2,
        bottomDepth = 506.9, -- карта (Old Mine короче плана 650, решение лида: принять карту)
        gateRank = 3,
        moneyMult = 5,
        speedLo = 89,
        speedHi = 127,
        gateLaunchSpeed = 90,
        cycleSeconds = 40,
    },
    {
        index = 4,
        name = "Crystal Caves",
        topDepth = 506.9,
        bottomDepth = 899.8,
        gateRank = 4,
        moneyMult = 11,
        speedLo = 116,
        speedHi = 166,
        gateLaunchSpeed = 115,
        cycleSeconds = 45,
    },
    {
        index = 5,
        name = "Lost City",
        topDepth = 899.8,
        bottomDepth = 1200,
        gateRank = 5,
        moneyMult = 25,
        speedLo = 151,
        speedHi = 215,
        gateLaunchSpeed = 150,
        cycleSeconds = 50,
    },
    {
        index = 6,
        name = "Ice Caves",
        topDepth = 1200,
        bottomDepth = 1550,
        gateRank = 6,
        moneyMult = 55,
        speedLo = 196,
        speedHi = 280,
        gateLaunchSpeed = 190,
        cycleSeconds = 55,
    },
    {
        index = 7,
        name = "Magma",
        topDepth = 1550,
        bottomDepth = 1949.9,
        gateRank = 7,
        moneyMult = 120,
        speedLo = 196,
        speedHi = 280,
        gateLaunchSpeed = 200,
        cycleSeconds = 60,
    },
    {
        index = 8,
        name = "Core",
        topDepth = 1949.9,
        bottomDepth = 2400.2,
        gateRank = 8,
        moneyMult = 260,
        speedLo = 196,
        speedHi = 280,
        gateLaunchSpeed = 200,
        cycleSeconds = 65,
    },
} :: { ZoneDef }
Balance.Gates = {
    MaxRank = 8,
    ExclusiveRank = 5, -- Q1: фиксированный ранг Exclusive, мутация не поднимает
    -- Ворота на карте (строитель): Zone_N.RarityGate (тег RarityGate), атрибуты GateRank, GateLaunchSpeed.
    Tag = "RarityGate",
    BounceSpeed = 45, -- [Предложение кодера] отскок тела от запертых ворот, studs/s по нормали
    DepthSlack = 8, -- сервер: запас глубины за нижней границей разрешённой зоны (studs)
    BlockEndDelay = 1.5, -- с после отскока от запертых ворот — заход завершается (причина Gate)
    NearGateDistance = 60, -- тело остановилось ближе этого к воротам запертой зоны → «Need a <RARITY> ride»
    -- §31 (решение lead): ворота выстреливают тело со скоростью max(GateLaunchSpeed, entrySpeed × k),
    -- entrySpeed = скорость вылета машины захода (SPEED × уровень × мутация × тайминг), скорость тела
    -- при этом никогда не уменьшается и не выше Body.MaxSpeed. k = 0.95: базовая машина редкости ворот
    -- (Lv1, Miss) получает ≈ GateLaunchSpeed (Epic 121×0.95 = 115 = ворота 4, Legendary 157×0.95 = 149 ≈ 150,
    -- Mythic 204×0.95 = 194 ≈ 190–200), а прокачка, Perfect и мутации — заметно сильнее
    -- (Mythic Lv10 Perfect 280×0.95 = 266). Калибрует тестер.
    LaunchSpeedK = 0.95,
}

-- ─── Способности машин (GDD-core-v3 §6, contracts §26: первые три — Rocket Couch, Kraken Car, Fire Truck) ─
-- Ранг и ворота способность НЕ меняет: ворота по-прежнему отбивают тело (ObstacleReactor), сервер режет итог по
-- reachZone. Все скорости способностей ≤ Body.MaxSpeed (тест), поэтому проверка глубины по времени не меняется.
-- trigger: "Auto" — сама по условию; "Tap" — кнопка (телефон — большая кнопка, ПК — Space/E, геймпад — Y);
-- "Passive" — всегда действует (для будущих: Pace Notes, Gold Rush …).
-- uses — раз за заход; cooldown — пауза между использованиями (для uses > 1); readyDelay — с после «взвода»
-- (разделение; Couch Rocket — вход в SeparationZone) до готовности; minFlight — сервер: не раньше столько с
-- после вылета. fx — часть Feedback-id: ability_<fx>_start / _hit / _end. [Предложение кодера] — все числа.
export type AbilityTrigger = "Auto" | "Tap" | "Passive"
export type AbilityDef = {
    id: string,
    displayName: string,
    trigger: AbilityTrigger,
    fx: string,
    uses: number,
    cooldown: number,
    readyDelay: number,
    minFlight: number,
    duration: number, -- активная фаза, с
    maxSpeed: number, -- верхняя граница скорости, которую способность может дать телу (≤ Body.MaxSpeed)
    params: { [string]: number },
}
Balance.Abilities = {
    -- Rocket Couch (Mythic, Speedster): в SeparationZone игрок НЕ отделяется — 3 с летит на диване с ракетной
    -- тягой вдоль желоба, затем катапультируется. Самое длинное и смешное падение, +≈15 % (глубже в зоне).
    CouchRocket = {
        id = "CouchRocket",
        displayName = "Couch Rocket",
        trigger = "Auto",
        fx = "couch_rocket",
        uses = 1,
        cooldown = 0,
        readyDelay = 0,
        minFlight = 0,
        duration = 3,
        maxSpeed = 280,
        params = {
            Accel = 140, -- studs/s² тяги вдоль желоба, пока скорость ниже цели
            TargetMult = 1.25, -- цель = скорость вылета × это (не выше maxSpeed)
            Lift = 0.45, -- доля гравитации, которую гасит ракета ниже HoverHeight над полом (диван «летит»)
            HoverHeight = 14, -- studs над полом желоба: выше подъёма нет (желоб открыт сверху)
            FloorRay = 400, -- studs: луч вниз ищет пол желоба; не нашёл — диван вне желоба → катапульта
            SideDamp = 3, -- 1/с: гашение боковой скорости (ракета «рулит» вдоль желоба)
            GateLookahead = 0.35, -- с: ворота впереди ближе этого → катапульта сразу (ворота встречает тело)
            EjectUp = 38, -- катапульта: studs/s вверх …
            EjectForward = 22, -- … и вперёд вдоль желоба (сверх обычного разделения)
        },
    },
    -- Kraken Car (Mythic, Pinata): один раз, когда тело почти остановилось, щупальце хватает его и швыряет
    -- вперёд вдоль желоба. Против ранней остановки, +≈15 %. Визуал щупальца — VFX (ability_second_chance_*).
    SecondChance = {
        id = "SecondChance",
        displayName = "Second Chance",
        trigger = "Auto",
        fx = "second_chance",
        uses = 1,
        cooldown = 0,
        readyDelay = 1.5, -- не в первые 1.5 с после разделения (тело ещё не разогналось)
        minFlight = 1.5,
        duration = 0.9, -- захват (WindUp) + бросок + хвост
        maxSpeed = 150,
        params = {
            TriggerSpeed = 14, -- studs/s: «почти остановилось» (порог остановки — Stop.SpeedThreshold 4)
            TriggerTime = 0.35, -- с подряд ниже TriggerSpeed (остановка — 1.5 с ниже 4, срабатываем раньше)
            WindUp = 0.3, -- с: щупальце схватило — тело держится, затем бросок
            FlingSpeed = 135, -- studs/s вдоль желоба
            FlingUp = 0.35, -- доля подъёма в направлении броска (дуга над препятствием)
            ServerSpeedSlack = 2.5, -- сервер: тело в последние 0.6 с не быстрее TriggerSpeed × это + 10
        },
    },
    -- Fire Truck (Epic, Tank): кнопка после разделения, 1 раз за заход — струя из машины толкает тело вперёд
    -- по желобу: +40 studs/s (GDD), брызги. Первая способность игрока (учит кнопке), +≈12 %.
    WaterCannon = {
        id = "WaterCannon",
        displayName = "Water Cannon",
        trigger = "Tap",
        fx = "water_cannon",
        uses = 1,
        cooldown = 0,
        readyDelay = 0.6,
        minFlight = 0.5,
        duration = 0.8,
        maxSpeed = 300,
        params = {
            PushSpeed = 40, -- studs/s суммарно за duration вдоль желоба (GDD: +40)
            MinSpeedAfter = 60, -- если тело почти стоит — струя разгоняет минимум до этого (не «пшик»)
        },
    },
} :: { [string]: AbilityDef }

-- GDD 4.1: разгон. Время разгона 4–6 с: медленные машины едут дольше, быстрые — короче.
Balance.Drive = {
    MaxTime = 6, -- время разгона у самой медленной машины (скорость SpeedAtMaxTime и ниже)
    MinTime = 4, -- время разгона у самой быстрой (SpeedAtMinTime и выше)
    SpeedAtMaxTime = 70,
    SpeedAtMinTime = 220,
    AccelPower = 1.8, -- форма кривой пути s(u) = u^p: >1 — машина набирает скорость к барьеру
    StartDelay = 0.6, -- пауза после посадки перед стартом (игрок успевает понять, что едет)
}

-- GDD 4.2: тайминг. Позиции 0..1 — доля пути бегунка по полоске.
Balance.Timing = {
    WindowDriveTime = 0.75, -- сколько «времени разгона» занимает окно тайминга перед барьером
    SlowScale = 0.6, -- замедление времени разгона в окне (реально окно длится 0.75/0.6 = 1.25 с)
    GreenFrom = 0.70,
    GreenTo = 0.80,
    YellowFrom = 0.58, -- жёлтая зона = [YellowFrom, GreenFrom) и (GreenTo, YellowTo]
    YellowTo = 0.90,
    PerfectBonus = 0.15, -- +15% к скорости вылета
    GoodBonus = 0.05, -- +5%
    ServerTolerance = 0.12, -- допустимое расхождение позиции бегунка клиент/сервер (доля полоски)
}

-- GDD 4.3: удар о барьер.
Balance.Impact = {
    FreezeTime = 0.08, -- «стоп-кадр» в момент удара
    SlowMoTime = 0.4, -- GDD: 0.3–0.5 с
    SlowMoScale = 0.35, -- скорость времени в слоумо (для своего тела и обломков)
    VehicleDespawnDelay = 5,
    DebrisSpeedFactor = 0.55, -- доля скорости машины, с которой летят обломки
    DebrisSpread = 18, -- случайный разброс скорости обломков, studs/s
    -- Сила эффекта удара растёт с редкостью (GDD 4.3)
    RarityShake = {
        Common = 0.45,
        Uncommon = 0.47,
        Rare = 0.5,
        Epic = 0.6,
        Legendary = 0.7,
        Mythic = 0.8,
        Exclusive = 0.8,
        Secret = 0.9,
    } :: { [Rarity]: number },
    FollowDebrisName = "Debris_Engine", -- деталь Epic, летящая вслед за игроком (GDD 6.1) [временно: по имени]
}

-- ПЕРЕСМОТР ЯДРА (contracts §12, референс «Break Your Bones»): барьера нет, машина с игроком
-- съезжает с обрыва и в SeparationZone они разделяются; желоб скользкий; деньги — за кости и детали машины.
-- Всё [Предложение кодера], подбирается на тестах.
Balance.Separation = {
    PlayerUp = 10, -- при разделении игрок чуть подлетает вверх…
    PlayerForward = 6, -- …и вперёд, studs/s
    CarDown = 6, -- машина чуть вниз, studs/s (лёгкий разлёт)
    FallbackDrop = 12, -- нет SeparationZone на карте → разделение, когда машина ниже края обрыва на столько studs
    FallbackTime = 2, -- …или через столько секунд после края
}

-- Скользкость (contracts §12): трение задаётся кодом деталям Geometry тоннеля при старте сервера.
-- Roblox смешивает трение двух деталей по весам FrictionWeight — большой вес у пола делает его главным.
Balance.Slide = {
    TunnelFriction = 0.03, -- если у зоны нет своего числа в ZoneFriction
    -- Решение Даниила (2в): каждая следующая зона чуть менее скользкая — медленные застревают раньше,
    -- быстрые уезжают глубже. Индекс = атрибут ZoneIndex модели Zone_N; дальше конца списка — последнее [Предложение].
    -- §31 (решение lead): Ice Caves (зона 6) — самый скользкий пол из всех (0.02 < 0.03 Junkyard).
    -- калибровка 02.11 (lead): [3] 0.22 → 0.12, [4] 0.30 → 0.20 (быстрые проходят короткую Old Mine),
    -- [6] 0.02 → 0.06 (на 0.02 тело катилось до таймаута 90 с). Лёд всё ещё скользче соседних зон 5 и 7.
    -- speed bands 02.11 (coder-speedbands.md): [4] 0.20 → 0.30. На 0.20 (ниже уклона выката 6–8° для катящегося
    -- рэгдолла) тело на выкате к воротам 5 не тормозило, а разгонялось — остановка решалась карманами, не скоростью.
    -- 0.30 даёт ровное торможение ≈ 35–45 studs/s², путь ∝ v² → полосы скорости (пол рядов — BoostLaunchFrac).
    ZoneFriction = { 0.03, 0.10, 0.12, 0.30, 0.38, 0.06, 0.50, 0.55 }, -- 7–8 [Предложение], калибрует тестер
    -- speed bands 02.11: борта и скосы (WallL_/WallR_/FunnelWall/*Fillet*) — не выше этого (тело у борта сползает
    -- на пол, а не встаёт; как препятствия строителя ≤ 0.10). Пол — ZoneFriction.
    WallFrictionMax = 0.12,
    TunnelElasticity = 0.15,
    TunnelFrictionWeight = 20,
    CarFriction = 0.05,
    CarElasticity = 0.25,
}

-- Кости: удар тела выше порога ломает кость по месту удара. Цена за кость и лимит за заход
-- (дальше кость этого типа денег не даёт — чтобы не фармить одним ударом).
export type BoneDef = { coins: number, limit: number }
type BoneLogicImpact = { RefSpeed: number, Power: number, Min: number, Max: number }
Balance.Bones = {
    MinImpactDv = 55, -- Δv торса/конечности, studs/s, с которого ломается кость
    SpineDv = 120, -- удар в торс сильнее — ломается позвоночник, а не рёбра
    -- v3 (balance-v3 §1.4): зона — главный множитель денег. Индекс = номер зоны (§26).
    ZoneMult = { 1, 2.2, 5, 11, 25, 55, 120, 260 },
    -- сила отдельного удара — небольшой добавочный множитель (и CRIT)
    Impact = { RefSpeed = 80, Power = 0.6, Min = 0.8, Max = 1.6 } :: BoneLogicImpact,
    -- v3: скорость вылета — (speed / 55)^0.5 (было ^1.5, макс. 12 — зона теперь главный множитель)
    Launch = { RefSpeed = 55, Power = 0.5, Min = 0.8, Max = 3 } :: BoneLogicImpact,
    ImpactServerSlack = 1.5, -- сервер: сила удара не больше (макс. скорость тела за 1 с) × это + 30
    Cooldown = 0.25, -- одна и та же кость не чаще, с
    MaxPerSecond = 8, -- проверка сервера
    Types = {
        -- v3 калибровка (×0.25 к 3а): тележка в Junkyard ≈ $114–172 за заход (balance-v3 §1.4), 3 захода
        Skull = { coins = 10, limit = 1 },
        Spine = { coins = 8, limit = 2 },
        -- калибровка 02.11: Arm/Leg/Ribs ×1.5 (Uncommon/Rare ниже цели в 1.5–2.3 раза)
        Ribs = { coins = 4.5, limit = 10 },
        Pelvis = { coins = 5, limit = 2 },
        Arm = { coins = 6, limit = 4 },
        Leg = { coins = 7.5, limit = 4 },
    } :: { [string]: BoneDef },
}

-- «Броня» машины: доля скорости тела, потерянной на ударе, которая возвращается (из Rarity.armor).
Balance.Armor = {} :: { [Rarity]: number }

-- Детали машины: удар машины о препятствие в тоннеле отрывает Debris_* — деньги × редкость × зона.
Balance.CarParts = {
    MinImpactDv = 35, -- Δv корпуса машины, с которого отрывается деталь
    Cooldown = 0.2,
    CoinsPerPart = 8, -- калибровка 02.11: 4 → 8 (v3 было 10 → 4)
    RarityMult = {} :: { [Rarity]: number }, -- из Rarity.partsMult
}

-- Тело в полёте
Balance.Body = {
    MaxSpeed = 300, -- v3: 260 → 300 (заход до Core)
    ImpactMinDeltaV = 22, -- изменение скорости торса за кадр, считающееся ударом
    HeavyImpactDeltaV = 60, -- сильный удар (обмякание, кость)
    BoneStep = 35, -- ещё одна кость за каждые BoneStep сверх HeavyImpactDeltaV
    MaxBonesPerImpact = 3,
}

-- GDD 4.6: остановка.
Balance.Stop = {
    SpeedThreshold = 4, -- studs/s
    SlowTime = 1.5,
    StuckTime = 3, -- анти-застревание
    StuckRadius = 4, -- если за StuckTime торс не ушёл дальше — застрял/крутится на месте
    MaxFlightTime = 90, -- v3: 60 → 90
    OrbitTime = 2.5, -- облёт камеры 2–3 с
    ResultWaitMax = 3, -- сколько ждём ответ сервера после облёта
}

-- Серия костей и CRIT (3а): кости подряд с паузой не больше Window наращивают множитель денег за кости.
-- v3 (balance-v3 §1.4): ступени ×1.5/×2/×3 (было ×2/×3/×5) — сузить разброс заходов.
Balance.BoneCombo = {
    Window = 1.0,
    ServerSlack = 0.35, -- запас окна на сервере (сеть)
    Steps = { { hits = 3, mult = 1.5 }, { hits = 5, mult = 2 }, { hits = 8, mult = 3 } },
    CritImpact = 120, -- studs/s, сила удара (как в Bones.Impact)
    CritMult = 2,
}

-- Очки ударов для монет за заход (GDD 9.3) — старое «комбо очков», теперь только внутри награды.
Balance.Combo = {
    Window = 1.2,
    WallPoints = 1,
    HelperPoints = 2, -- батут/бустер
    BumperPoints = 2,
    MultPerPoint = 0.1, -- множитель = 1 + очки × 0.1
}

-- Значения атрибутов препятствий по умолчанию (contracts 2)
Balance.Obstacles = {
    BounceForce = 90,
    BoostSpeed = 40,
    -- speed bands (02.11, coder-speedbands.md): атрибут бустера BoostLaunchFrac > 0 — «пол скорости»: вдоль бустера
    -- тело получает не меньше (скорость вылета машины × frac), потом + BoostSpeed. BoostPassSpeed — пол для тела,
    -- которому ранг открывает ворота за зоной бустера (зона = ZoneIndex предка). По умолчанию полов нет.
    BoostLaunchFrac = 0,
    BoostPassSpeed = 0,
    -- 02.11 (§34b): касание бустера, которое прибавило меньше этого (studs/s, напр. Epic на pass-only рядах
    -- или тело уже быстрее пола), — немое: без Feedback «boost» и без очков комбо.
    BoostSilentBelow = 0.5,
    BumperForce = 70, -- мягкий купол/отбойник: отталкивает по нормали (studs/s); калибровка 02.11: 45 → 70
    -- + броня тела возвращает долю потерянной скорости (BumperLogic). Касательная полёта меньше этого →
    -- добавку ведём вниз по склону купола (лобовой удар)
    BumperSlideMin = 5,
    -- «пинбол» (02.11, lead a): толчок = min(BumperForce, max(BumperMinPush, скорость тела × BumperPushGain)).
    -- Медленное тело между двумя CrashPad больше не жонглируется до таймаута; быстрое получает полный BumperForce.
    BumperMinPush = 20,
    BumperPushGain = 1.2,
    ComboPoints = 3,
    EnergyLoss = 0.08,
    Cooldown = 0.35, -- одно препятствие срабатывает не чаще, чем раз в Cooldown
}

Balance.Depth = {
    MetersPerStud = 1,
}

-- GDD 12: проверка правдоподобия на сервере.
Balance.Validation = {
    MaxVerticalSpeed = 320,
    DepthTolerance = 25,
    DepthMargin = 15,
    LaunchEarlySlack = 0.6,
    RideTimeoutSlack = 6,
    FlightTimeoutSlack = 10,
    ResultsCloseTimeout = 30, -- с: итоги не закрыты клиентом → заход снят на сервере
    TunnelRayDown = 600, -- studs: луч вниз от тела; нет коллизии Map.Tunnel → тело вне тоннеля (§32)
}

-- Награды за заход. Всё × множитель денег (перерождение × Index).
Balance.Rewards = {
    -- калибровка v2 (02.11, docs/reports/coder-calibration-v2.md): вместо CoinsPerStud (0.25 за метр везде)
    -- деньги за глубину по зонам. Метр в зоне i стоит DepthPayPerZone[i]; остановка в зоне i даёт StopZoneBonus[i].
    -- Зона остановки — по серверу и не глубже разрешённой (RunManager.payZone). Всё × множитель денег.
    -- Подобрано так, чтобы заход, остановившийся в «своей» зоне, давал цель balance-v3 §1.4 (Lv1, Good):
    -- Junkyard ≈ 114, Forest ≈ 286, Old Mine ≈ 740, Crystal Caves ≈ 1856, Lost City ≈ 4805, Ice Caves ≈ 12051.
    -- [1] 0.05: тележка была +45 % к цели после CoinsPerPart 8; [7]–[8] — экстраполяция, заходов туда ещё не было.
    DepthPayPerZone = { 0.05, 0.5, 1, 1, 3, 6, 12, 25 },
    -- speed bands 02.11: [6] 5100 → 4000 — Mythic теперь доезжает до низа Ice Caves (1544 м вместо 1514): 3 захода
    -- в зоне 6 давали в среднем 1.31 цели §1.4 (Star DragonTruck и Allrounder PhoenixBike), −1100 ≈ −0.09.
    StopZoneBonus = { 0, 0, 240, 350, 2600, 4000, 11000, 24000 },
    -- speed bands 02.11 (coder-speedbands.md): деньги за зону (DepthPayPerZone + StopZoneBonus) × множитель полосы
    -- скорости EconomyLogic.bandPayMult: f = (скорость вылета / BaseSpeed ранга зоны − Lo) / (Hi − Lo), 0..1
    -- (Lo/Hi — полоса balance-v3 §1.3: ×0.96 … ×1.04 × 1.198 Lv10 × 1.10 Neon); множитель = (Base + Slope f),
    -- нормирован на Lv1 Good = 1. Lv1 Good ×1.00, Lv10 Good ×1.70, Lv1 Miss ×0.69, Lv10 Perfect / мутация до ×2.08.
    BandPay = { Lo = 0.96, Hi = 1.37, Base = 0.5, Slope = 1 },
    CoinsPerHit = 0.5, -- монеты за удар; × множитель лучшего комбо (v3 калибровка, было 2)
    MaxHitsPerSecond = 6,
    LuckPotionChance = 0, -- (01.11 Daniil: luck potion DISABLED) зелье удачи за заход: ×LuckPotionHighMult к шансам +1/+2 в кейсах
    LuckPotionMinutes = 10,
    ZoneUnlockReward = {
        [2] = 300,
        [3] = 1000,
        [4] = 3000,
        [5] = 8000,
        [6] = 20000,
        [7] = 50000,
        [8] = 150000,
    } :: { [number]: number }, -- [Предложение кодера]
}
Balance.LuckPotionHighMult = 2

-- ─── Прокачка (balance-v3 §1.6) ─────────────────────────────────────────────────────────────────
-- Цена Lv→Lv+1 = Rarity.upgradeBase × CostGrowth^(Lv−1). Lv10 всегда медленнее базы следующей редкости.
Balance.Upgrade = {
    MaxLevel = 10,
    SpeedPerLevel = 0.022,
    CostGrowth = 1.45,
    MaxScale = 1.5,
}

-- ─── Гараж, доход, офлайн (balance-v3 §1.6; GDD-core-v3 §7) ─────────────────────────────────────
Balance.Garage = {
    MaxSlots = 12, -- места за монеты (6 стартовых + 6 покупаемых)
    TotalSlots = 14, -- всего мест в здании: 12 + 2 места VIP-пристройки (пасс +2 Garage Slots, contracts §29)
    StartSlots = 6,
    SlotPrices = { 3000, 10000, 40000, 150000, 600000, 2500000 }, -- 7-е … 12-е место
    CaseQueueMax = 10, -- дальше — в инвентарь кейсов
    -- с: после открытия кейс ещё стоит на подъёмнике, пока соседи видят его разлёт (case_open_world),
    -- потом на месте появляется машина. Только картинка: машина принадлежит игроку и капает сразу.
    CaseBurstSwapDelay = 1.2,
}
Balance.Income = {
    VipMult = 1, -- не используется: VIP-множитель — Monetization.PassEffects.VipCashMult (на все деньги)
    OfflineRate = 0.25, -- офлайн — 25 % дохода
    OfflineMaxSeconds = 8 * 3600, -- не больше 8 часов
    OfflineMinSeconds = 60, -- меньше минуты — не считаем (перезаход)
}

-- ─── Перерождение (balance-v3 §1.6) ─────────────────────────────────────────────────────────────
Balance.Rebirth = {
    RequireZone = 4, -- хоть раз долететь до зоны 4 (Crystal Caves, §26)
    Costs = { 150e3, 600e3, 3e6, 20e6, 120e6, 600e6, 2.5e9, 8e9, 25e9, 80e9, 250e9, 800e9 },
    MoneyPerRebirth = 0.5, -- множитель денег = 1 + 0.5 × R
    Drill = { [6] = 1, [12] = 2 } :: { [number]: number }, -- +ранг ворот всем машинам с R6 / R12
}

-- ─── Index (коллекция) ──────────────────────────────────────────────────────────────────────────
Balance.Index = {
    PerVehicle = 0.02, -- +2 % денег за каждую уникальную машину
    PerSet = 0.10, -- +10 % за полный набор кейса
}

-- ─── Продажа: Rarity.sell × мутация × (1 + LevelBonus × (Lv − 1)); Exclusive не продаётся ─────
Balance.Sell = {
    MutationMult = { None = 1, Gold = 1.5, Neon = 2, Rainbow = 3 } :: { [Mutation]: number },
    LevelBonus = 0.25,
}

-- Еженедельный магазин: 3 машины с мутацией за Robux (заглушка). v3 (GDD 10.4): только Exclusive.
Balance.WeeklyShop = {
    Count = 3,
    Rarities = { "Exclusive" } :: { Rarity },
    Mutations = { "Gold", "Neon", "Rainbow" } :: { Mutation },
    RobuxPrice = { Exclusive = 399 } :: { [Rarity]: number }, -- [заглушка]
    Seed = 7919,
}

-- Объявления (contracts §25): RarePull — Legendary и выше (ранг ≥ 5, Exclusive тоже) или Rainbow.
Balance.Announce = {
    MinRarityRank = 5,
    RainbowAlways = true,
}

-- ─── Производные таблицы (не править руками) ───────────────────────────────────────────────────
Balance.RarityBaseSpeed = {} :: { [Rarity]: number }
for r: any, def: any in Balance.Rarity :: any do
    Balance.RarityBaseSpeed[r] = def.baseSpeed
    Balance.Armor[r] = def.armor
    Balance.CarParts.RarityMult[r] = def.partsMult
end

Balance.Vehicles = {} :: { [string]: VehicleDef }
Balance.CaseVehicles = {} :: { [CaseId]: { string } } -- id машин кейса по PROFILE_ORDER
for caseId: any, list in ROSTER do
    local case = (Balance.Cases :: any)[caseId]
    local rd = Balance.Rarity[case.rarity]
    local ids = {}
    for i, row in list do
        local profile = Balance.PROFILE_ORDER[i]
        local p = (Balance.Profiles :: any)[profile]
        local id = row[1] :: string
        Balance.Vehicles[id] = {
            id = id,
            displayName = row[2],
            displayNameEn = row[2],
            case = caseId,
            rarity = case.rarity,
            profile = profile,
            ability = row[3],
            speed = rd.baseSpeed * p.speedMult,
            weight = p.weight,
            bounce = p.bounce,
            parts = p.parts,
            partCount = rd.partsMin
                + math.floor((rd.partsMax - rd.partsMin) * (p.parts - 1) / 4 + 0.5),
            income = rd.income * p.incomeMult,
            sell = rd.sell,
        } :: any
        table.insert(ids, id)
    end
    Balance.CaseVehicles[caseId] = ids
end
-- Кейс своей редкости (для выпадения +1/+2 — машина берётся из кейса той редкости).
Balance.CaseOfRarity = {} :: { [Rarity]: CaseId }
for caseId: any, def in Balance.Cases do
    Balance.CaseOfRarity[def.rarity] = caseId
end

return table.freeze(Balance)
