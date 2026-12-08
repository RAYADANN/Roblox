--!strict
-- Единое состояние клиента для UI (contracts 5). UI читает только get()/subscribe().
-- Пишут сюда только контроллеры кодера через ClientStore.set(patch).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local CaseLogic = require(ReplicatedStorage.shared.logic.CaseLogic)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local GateLogic = require(ReplicatedStorage.shared.logic.GateLogic)
local MonetState = require(script.Parent.MonetState)
local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)

export type Rarity = Balance.Rarity -- v3: + Uncommon, Exclusive
export type Mutation = "None" | "Gold" | "Neon" | "Rainbow"
export type Phase = "Hub" | "Riding" | "Timing" | "Flying" | "Stopped" | "Results"
export type OwnedVehicle = {
    uid: string,
    vehicleId: string,
    displayName: string,
    displayNameEn: string,
    rarity: Rarity,
    mutation: Mutation,
    level: number,
    maxLevel: number,
    speed: number,
    sellPrice: number, -- 2б: цена продажи за монеты (0 и sellable = false — не продаётся)
    upgradeCost: number?,
    -- v3 (GDD-core-v3 §5): кейс, профиль, статы, доход, ворота, способность
    caseId: CaseTier,
    profile: string, -- Allrounder | Speedster | Tank | Bouncer | Pinata | Star
    weight: number, -- 1..5
    bounce: number, -- 1..5
    parts: number, -- 1..5 (PARTS)
    partCount: number, -- сколько деталей платят за заход
    incomePerSec: number, -- $/с на слоте (со всеми множителями)
    gateRank: number, -- ранг ворот 1..8
    reachZone: number, -- самая глубокая зона, куда пускает («Reaches: Old Mine»)
    sellable: boolean,
    abilityId: string?, -- Epic+; реализация — этап 2
}
-- v3: значения CaseTier — это CaseId (7 кейсов, contracts §21/§26). Имя типа оставлено для старого UI.
export type CaseTier = Balance.CaseId
-- Витрина магазина кейсов (v3): из Balance.Cases, порядок = Balance.CASE_ORDER (Golden Trophy последним).
export type CaseShopItem = {
    tier: CaseTier, -- = caseId (старое имя поля)
    caseId: CaseTier,
    tierIndex: number, -- 1..7
    displayName: string, -- "Junk Crate"
    rarity: Rarity, -- редкость кейса
    price: number, -- монеты; у Golden Trophy 0
    robuxPrice: number?, -- только Golden Trophy (заглушка)
    unpackSeconds: number,
    firstUnpackSeconds: number?, -- первый кейс в жизни
    odds: { [string]: number }, -- редкость → доля (своя/+1/+2)
    guaranteedMutation: boolean,
    mutationOdds: { [string]: number }, -- мутация → доля
    luckyN: number, -- LUCKY bar: гарантия на N-м открытии
    luckyGuarantee: string, -- "RarityUp" | "MutationGold" | "Rainbow"
    rebirthRequired: number, -- замок по перерождению (сравнить с state.rebirths)
    unlocksZone: number, -- «Unlocks: <Zone>» (зона своей редкости)
    unlocksZoneName: string,
    vehicles: { string }, -- 6 машин кейса (vehicleId, порядок профилей)
}
-- v3: зона для полосы глубины и экрана «Need a <RARITY> ride»
export type ZoneInfo = {
    index: number,
    name: string,
    gateRank: number,
    moneyMult: number,
    needRarity: string?, -- минимальная редкость без мутаций
    topDepth: number, -- 01.11: полоса глубины зоны, метры (как flight.depth / result.depth)
    bottomDepth: number,
}
-- 01.11: каталог машин (статично из Balance, только чтение) — Index, превью, карточки без своей машины
export type VehicleInfo = {
    id: string,
    displayName: string,
    caseId: CaseTier,
    rarity: Rarity,
    profile: string, -- Allrounder | Speedster | Tank | Bouncer | Pinata | Star
    speed: number, -- SPEED Lv1 без мутации
    weight: number, -- 1..5
    bounce: number, -- 1..5
    parts: number, -- 1..5
    partCount: number,
    income: number, -- $/с базовый (без мутации и множителей игрока)
    sellPrice: number?, -- nil — не продаётся (Exclusive)
    abilityId: string?, -- Epic+
    chanceOneIn: number, -- «1 in N» в своём кейсе (любая мутация)
    order: number, -- порядок в Index: кейс по CASE_ORDER, внутри — порядок кейса
}
-- v3 (contracts §25): последний выпад из кейса — для катсцены «Crash-test»
export type CaseOpenedInfo = {
    uid: string,
    slot: number,
    vehicleId: string,
    rarity: Rarity,
    caseTier: CaseTier,
    mutation: Mutation,
    isNew: boolean,
    ownedCount: number,
    chanceOneIn: number,
    upgraded: boolean, -- выпало выше кейса («UPGRADE!»)
    luckyTriggered: boolean,
    luckyProgress: number,
    luckyN: number,
}
export type PullInfo = {
    userId: number,
    playerName: string,
    vehicleId: string,
    displayName: string,
    rarity: Rarity,
    mutation: Mutation,
    caseTier: CaseTier,
    chanceOneIn: number,
    at: number?,
    id: number, -- 01.11: уникален в сессии клиента, растёт (новое объявление = id больше прежних)
}
export type WeeklyOffer = {
    index: number, -- 1..3 = Pedestal_W<index>
    vehicleId: string,
    displayName: string,
    displayNameEn: string,
    rarity: Rarity,
    mutation: Mutation,
    robuxPrice: number,
}
-- locked = true — место не куплено (виден только между купленными и VIP-местами 13–14, пасс +2 Garage Slots)
export type SlotContent = { kind: "Empty", locked: boolean? } | { kind: "Vehicle", uid: string } | {
    kind: "Case",
    caseId: string, -- "Case_<Tier>"
    tier: CaseTier,
    readyAt: number,
    speedUpCost: number,
}
export type Timing = {
    visible: boolean,
    pos: number,
    greenFrom: number,
    greenTo: number,
    yellowFrom: number,
    yellowTo: number,
}
export type Flight = {
    depth: number,
    combo: number, -- 3а: длина серии костей (0 — серии нет)
    comboMult: number, -- 3а: множитель денег за серию (1, 2, 3, 5)
    zoneIndex: number,
    firstRun: boolean,
    reachZone: number, -- v3: зоны глубже заперты для этого захода
    gateRank: number,
    ability: AbilityUi?, -- способность машины (Epic+); nil — у машины нет (coder-abilities.md)
}
-- Способность в полёте: кнопка ABILITY видна, если trigger == "Tap"; активна (можно жать), если ready.
export type AbilityUi = {
    id: string, -- CouchRocket | SecondChance | WaterCannon (дальше — остальные из GDD-core-v3 §6)
    name: string, -- английское название (Couch Rocket …)
    trigger: string, -- "Auto" | "Tap" | "Passive"
    ready: boolean,
    active: boolean, -- эффект идёт сейчас
    usedAt: number?, -- os.clock() клиента; nil — ещё не использована
    usesLeft: number,
}
export type Result = {
    depth: number,
    isRecord: boolean,
    bestCombo: number,
    bones: number,
    coins: number,
    luckPotion: boolean,
    -- ядро 2а (contracts §12): деньги за кости и детали машины (уже включены в coins)
    boneCoins: number,
    carCoins: number,
    boneList: { { bone: string, count: number } },
    carParts: number,
    crits: number, -- 3а: число CRIT за заход (по серверу); bestCombo — лучшая серия костей (по серверу)
    zoneIndex: number, -- v3: зона остановки
    reachZone: number,
    blockedGate: number?, -- v3: тело отскочило от ворот этой зоны → экран «Need a <needRarity> ride»
    needRarity: string?,
    firstBlockAtGate: boolean, -- 01.11: первый упор в эти ворота → экран во весь рост, иначе компактная полоса
}
export type State = {
    phase: Phase,
    coins: number,
    slots: { SlotContent },
    slotPrice: number,
    caseQueue: number,
    vehicles: { OwnedVehicle },
    selectedUid: string?,
    bestDepth: number,
    ragdollMode: RagdollProfiles.Mode,
    timing: Timing?,
    flight: Flight?,
    result: Result?,
    lastOpened: CaseOpenedInfo?, -- v3: полный payload CaseOpened (uid, slot — как раньше)
    zoneUnlocked: {
        zoneIndex: number,
        zoneName: string,
        reward: { coins: number?, caseZone: number? }?,
    }?,
    -- Дополнения к контракту §5 (этап 1б, на утверждение лиду):
    maxSlots: number, -- мест в здании (12); slots содержит только открытые
    luckUntil: number, -- время конца зелья удачи (сравнивать с workspace:GetServerTimeNow())
    unlockedZones: { number },
    notice: { id: number, kind: string, key: string, value: number? }?, -- ключ локализации (notice.*)
    -- contracts §8:
    runsCompleted: number,
    timingResult: ("Perfect" | "Good" | "Miss")?,
    -- этап 1в:
    caseInventory: { { tier: CaseTier } }, -- кейсы сверх гаража и очереди
    -- ядро 2а: что сломалось в заходе — для всплывающих сумм у тела (последние 20, новые по id)
    breakEvents: {
        {
            id: number,
            kind: string,
            name: string,
            amount: number,
            position: Vector3,
            crit: boolean, -- 3а: CRIT (кость ×CritMult)
            mult: number, -- 3а: множитель серии костей на момент события
        }
    },
    -- этап 2б (contracts §13): магазины
    caseShop: { CaseShopItem },
    weeklyShop: { week: number, endsAt: number, offers: { WeeklyOffer } }, -- endsAt — unix UTC
    -- решение Даниила: игрок нажал prompt у своей машины в гараже → UI показывает «Улучшить» / «Продать»
    nearVehicle: string?, -- uid машины; nil — меню закрыто (отошёл, заход, машины нет)
    -- v3 (ядро, contracts §24–§26):
    cashRegister: number, -- касса на момент registerAt
    registerAt: number, -- os.time сервера; живая касса = cashRegister + incomePerSec × (GetServerTimeNow − registerAt)
    incomePerSec: number,
    rebirths: number,
    rebirthCost: number?, -- nil — перерождения кончились
    rebirthZoneReached: boolean, -- условие R: хоть раз долетел до зоны Balance.Rebirth.RequireZone
    drill: number, -- +ранг ворот всем машинам
    rebirthMult: number,
    indexMult: number,
    moneyMult: number, -- rebirthMult × indexMult
    indexCount: number,
    indexTotal: number, -- 42
    indexSets: number,
    discovered: { string }, -- vehicleId, которые игрок получал
    luckyCounters: { [string]: number }, -- CaseId → открытий без улучшения
    casesBought: number,
    zones: { ZoneInfo }, -- 8 зон (статично из Balance)
    rarePulls: { PullInfo }, -- объявления сервера (последние 5, новые в конце)
    rarestPull: PullInfo?, -- рекорд сервера
    -- 01.11 (ui-core-v3, запросы к кодеру):
    bonesTotal: number, -- кости за всю жизнь
    seenGateBlock: { number }, -- ранги ворот, в которые игрок уже упирался
    vehicleCatalog: { [string]: VehicleInfo }, -- статично, vehicleId → информация
    vehicleOrder: { string }, -- 42 id в порядке Index
    -- 01.11 монетизация (coder-monetization.md §4): каталог, покупки, бусты, Daily, подарки, группа, настройки
    bonusSlots: number, -- 0 или 2 (пасс +2 Garage Slots → места 13–14)
    shopCatalog: { MonetState.CatalogItem }, -- статично
    shop: MonetState.ShopState,
    daily: MonetState.DailyState?, -- nil до первого ShopSync
    gifts: MonetState.GiftsState?,
    group: MonetState.GroupState?,
    settings: { [string]: any }, -- ключ → значение (Music 60, CameraShake "Auto", DamageNumbers true…)
    lastGrant: { id: number, key: string, source: string, rewards: { MonetState.RewardView } }?,
    serverBoost: {
        id: number,
        userId: number,
        playerName: string,
        minutes: number,
        endsAt: number,
    }?,
}

local ClientStore = {}

ClientStore.CASE_ORDER = Balance.CASE_ORDER

local function buildCaseShop(): { CaseShopItem }
    local items: { CaseShopItem } = {}
    for i, id in Balance.CASE_ORDER do
        local def = (Balance.Cases :: any)[id]
        local muts: { [string]: number } = {}
        for _, m in { "None", "Gold", "Neon", "Rainbow" } do
            muts[m] = CaseLogic.mutationChance(m, def, Balance.Mutations.Chance :: any)
        end
        table.insert(
            items,
            {
                tier = id,
                caseId = id,
                tierIndex = i,
                displayName = def.displayName,
                rarity = def.rarity,
                price = def.price,
                robuxPrice = def.robuxPrice,
                unpackSeconds = def.unpackSeconds,
                firstUnpackSeconds = def.firstUnpackSeconds,
                odds = CaseLogic.rarityOdds(def, Balance.RARITY_LADDER :: any, false),
                guaranteedMutation = def.mutationOdds ~= nil,
                mutationOdds = muts,
                luckyN = def.lucky.n,
                luckyGuarantee = def.lucky.guarantee,
                rebirthRequired = def.rebirthRequired,
                unlocksZone = def.unlocksZone,
                unlocksZoneName = Balance.Zones[def.unlocksZone].name,
                vehicles = table.clone((Balance.CaseVehicles :: any)[id]),
            } :: any
        )
    end
    return items
end
local caseShop = buildCaseShop()

local function buildZones(): { ZoneInfo }
    local out: { ZoneInfo } = {}
    for _, z in Balance.Zones do
        table.insert(out, {
            index = z.index,
            name = z.name,
            gateRank = z.gateRank,
            moneyMult = z.moneyMult,
            needRarity = GateLogic.rarityForZone(Balance :: any, z.index),
            topDepth = DepthLogic.toMeters(z.topDepth, Balance.Depth.MetersPerStud),
            bottomDepth = DepthLogic.toMeters(z.bottomDepth, Balance.Depth.MetersPerStud),
        })
    end
    return out
end
local function buildCatalog(): ({ [string]: VehicleInfo }, { string })
    local catalog: { [string]: VehicleInfo } = {}
    local order: { string } = {}
    for _, caseId in Balance.CASE_ORDER do
        for _, id in (Balance.CaseVehicles :: any)[caseId] do
            local def = Balance.Vehicles[id]
            table.insert(order, id)
            local info: VehicleInfo = {
                id = id,
                displayName = def.displayName,
                caseId = def.case,
                rarity = def.rarity,
                profile = def.profile,
                speed = def.speed,
                weight = def.weight,
                bounce = def.bounce,
                parts = def.parts,
                partCount = def.partCount,
                income = def.income,
                sellPrice = def.sell,
                abilityId = def.ability,
                chanceOneIn = CaseLogic.vehicleChanceOneIn(Balance, id),
                order = #order,
            }
            catalog[id] = table.freeze(info)
        end
    end
    return table.freeze(catalog), table.freeze(order)
end
local vehicleCatalog, vehicleOrder = buildCatalog()
local indexTotal = #vehicleOrder

local state: State = {
    phase = "Hub",
    coins = 0,
    slots = {},
    slotPrice = 0,
    caseQueue = 0,
    vehicles = {},
    selectedUid = nil,
    bestDepth = 0,
    ragdollMode = RagdollProfiles.DefaultMode :: RagdollProfiles.Mode,
    timing = nil,
    flight = nil,
    result = nil,
    lastOpened = nil,
    zoneUnlocked = nil,
    maxSlots = 12,
    luckUntil = 0,
    unlockedZones = { 1 },
    notice = nil,
    runsCompleted = 0,
    timingResult = nil,
    caseInventory = {},
    breakEvents = {},
    caseShop = caseShop,
    weeklyShop = { week = 0, endsAt = 0, offers = {} },
    nearVehicle = nil,
    cashRegister = 0,
    registerAt = 0,
    incomePerSec = 0,
    rebirths = 0,
    rebirthCost = nil,
    rebirthZoneReached = false,
    drill = 0,
    rebirthMult = 1,
    indexMult = 1,
    moneyMult = 1,
    indexCount = 0,
    indexTotal = indexTotal,
    indexSets = 0,
    discovered = {},
    luckyCounters = {},
    casesBought = 0,
    zones = buildZones(),
    rarePulls = {},
    rarestPull = nil,
    bonesTotal = 0,
    seenGateBlock = {},
    vehicleCatalog = vehicleCatalog,
    vehicleOrder = vehicleOrder,
    bonusSlots = 0,
} :: any
for k, v in MonetState.initial() do
    (state :: any)[k] = v
end

local listeners: { [number]: (State) -> () } = {}
local nextId = 0

function ClientStore.get(): State
    return state
end

function ClientStore.subscribe(fn: (State) -> ()): () -> ()
    nextId += 1
    local id = nextId
    listeners[id] = fn
    return function()
        listeners[id] = nil
    end
end

-- Только для контроллеров кодера. Каждое изменение — новая таблица состояния (удобно для React).
-- Поле со значением ClientStore.NONE сбрасывается в nil.
ClientStore.NONE = table.freeze({})

function ClientStore.set(patch: { [string]: any })
    local nextState = table.clone(state) :: any
    for k, v in patch do
        if v == ClientStore.NONE then
            nextState[k] = nil
        else
            nextState[k] = v
        end
    end
    state = nextState
    for _, fn in listeners do
        task.spawn(fn, state)
    end
end

return ClientStore
