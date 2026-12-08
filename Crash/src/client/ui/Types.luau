--!strict
-- Типы состояния для UI — копия contracts §5, §8–§14 (ClientStore/ClientActions).
-- UI живёт в ReplicatedStorage.UI и не требует модулей кодера напрямую: store и actions
-- приходят в start(store, actions). Если контракт меняется — обновить и здесь.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
export type Mutation = "None" | "Gold" | "Neon" | "Rainbow"
export type Phase = "Hub" | "Riding" | "Timing" | "Flying" | "Stopped" | "Results"
export type RagdollMode = "Soft" | "Real"

export type OwnedVehicle = {
    uid: string,
    vehicleId: string,
    displayName: string,
    displayNameEn: string?, -- этап 1в (Б6)
    rarity: Rarity,
    mutation: Mutation,
    level: number,
    maxLevel: number,
    speed: number,
    sellPrice: number?, -- §13: цена продажи (дохода больше нет)
    upgradeCost: number?,
}

export type CaseTier = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Robux"

export type CaseShopItem = {
    tier: CaseTier,
    tierIndex: number,
    price: number,
    robuxPrice: number?,
    unpackSeconds: number,
    odds: { [string]: number },
    guaranteedMutation: boolean,
}

export type WeeklyOffer = {
    index: number,
    vehicleId: string,
    displayName: string,
    displayNameEn: string?,
    rarity: Rarity,
    mutation: Mutation,
    robuxPrice: number,
}

export type WeeklyShop = { week: number, endsAt: number, offers: { WeeklyOffer } }

-- crit (§16, кодер): удар-крит — сумма уже увеличена; UI показывает крупное «CRIT!»
export type BreakEvent = {
    id: number,
    kind: string,
    name: string,
    amount: number,
    position: Vector3,
    crit: boolean?,
}

export type SlotContent = { kind: "Empty" } | { kind: "Vehicle", uid: string } | {
    kind: "Case",
    caseId: string,
    tier: CaseTier?,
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
    combo: number,
    comboMult: number,
    zoneIndex: number,
    firstRun: boolean,
}

export type Result = {
    depth: number,
    isRecord: boolean,
    bestCombo: number,
    bones: number,
    coins: number, -- общая сумма (кости + машина + прочее)
    luckPotion: boolean,
    boneCoins: number?,
    carCoins: number?,
    boneList: { { bone: string, count: number } }?,
    carParts: number?,
    crits: number?, -- §16: число критов за заход
}

-- contracts §8, §10: reward, zoneNameEn. Держится, пока UI не вызовет ackZoneUnlocked().
export type ZoneUnlocked = {
    zoneIndex: number,
    zoneName: string,
    zoneNameEn: string?,
    reward: { coins: number?, caseZone: number? }?,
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
    ragdollMode: RagdollMode,
    timing: Timing?,
    flight: Flight?,
    result: Result?,
    lastOpened: { uid: string, slot: number? }?,
    zoneUnlocked: ZoneUnlocked?,
    -- contracts §8–10:
    maxSlots: number?,
    luckUntil: number?, -- os.time() сервера
    unlockedZones: { number }?,
    notice: Notice?,
    runsCompleted: number?,
    timingResult: ("Perfect" | "Good" | "Miss")?,
    caseOdds: { [number]: { [string]: number } }?, -- доли 0..1 по редкостям, индекс = tierIndex
    caseInventory: { CaseItem }?,
    -- §14
    breakEvents: { BreakEvent }?,
    caseShop: { CaseShopItem }?,
    weeklyShop: WeeklyShop?,
    -- §15: uid машины, у которой открыто меню «Улучшить/Продать» (ProximityPrompt «Машина»)
    nearVehicle: string?,
}

export type Notice = { id: number, kind: string, key: string, value: number? }
export type CaseItem = { tier: CaseTier? }

export type Store = {
    get: () -> State,
    subscribe: (fn: (State) -> ()) -> () -> (),
}

export type Actions = {
    pressTiming: () -> (),
    skipCamera: () -> (),
    closeResults: () -> (),
    selectVehicle: (uid: string) -> (),
    upgradeVehicle: (uid: string) -> (),
    openCase: (slotIndex: number) -> (),
    speedUpCase: (slotIndex: number) -> (),
    buySlot: () -> (),
    placeCase: (index: number) -> (),
    buyCase: (tier: string) -> (),
    sellVehicle: (uid: string) -> (),
    buyWeekly: (index: number) -> (),
    closeVehicleMenu: () -> (),
    skipCaseRobux: (slotIndex: number) -> (),
    ackZoneUnlocked: () -> (),
    setRagdollMode: (mode: RagdollMode) -> (),
}

return nil
