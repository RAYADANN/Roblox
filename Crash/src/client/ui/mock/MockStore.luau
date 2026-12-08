--!strict
-- Мок ClientStore/ClientActions с тем же интерфейсом (contracts §5, §8–§14).
-- Используется в stories и в отладочном режиме UI в Studio (dev/DevPanel).
-- Действия меняют мок-состояние так, как это (предположительно) будет делать сервер.

local Types = require(script.Parent.Parent.Types)

-- Базовые шансы — из Balance кодера (как state.caseOdds); если его нет (story без shared) — пусто.
-- Витрина магазина кейсов как у кодера (coder-stage2b §3) — только для мока.
local function mockShop(): { Types.CaseShopItem }
    local function item(
        tier: Types.CaseTier,
        idx: number,
        price: number,
        unpack: number,
        odds: { [string]: number },
        robux: number?
    ): Types.CaseShopItem
        return {
            tier = tier,
            tierIndex = idx,
            price = price,
            robuxPrice = robux,
            unpackSeconds = unpack,
            odds = odds,
            guaranteedMutation = tier == "Robux",
        }
    end
    return {
        item("Common", 1, 500, 60, { Common = 0.75, Rare = 0.22, Epic = 0.03 }),
        item("Rare", 2, 2500, 180, { Common = 0.35, Rare = 0.5, Epic = 0.13, Legendary = 0.02 }),
        item(
            "Epic",
            3,
            10000,
            600,
            { Common = 0.1, Rare = 0.3, Epic = 0.48, Legendary = 0.1, Mythic = 0.02 }
        ),
        item(
            "Legendary",
            4,
            40000,
            1200,
            { Rare = 0.15, Epic = 0.35, Legendary = 0.4, Mythic = 0.09, Secret = 0.01 }
        ),
        item(
            "Mythic",
            5,
            150000,
            2700,
            { Epic = 0.2, Legendary = 0.4, Mythic = 0.35, Secret = 0.05 }
        ),
        item("Robux", 6, 0, 60, { Mythic = 0.85, Secret = 0.15 }, 199),
    }
end

local BONES = { "Ribs", "Arm", "Leg", "Skull", "Spine", "Pelvis" }

type State = Types.State

export type Mock = {
    store: Types.Store,
    actions: Types.Actions,
    set: (patch: { [string]: any }) -> (),
    preset: (name: string) -> (),
    runDemo: () -> (),
    stopDemo: () -> (),
}

local NONE = table.freeze({})

local MockStore = {}
MockStore.NONE = NONE
MockStore.Presets = {
    "Hub",
    "HubFirstRun",
    "Riding",
    "Timing",
    "Flying",
    "FlyingFirstRun",
    "Stopped",
    "Results",
    "ResultsRecord",
    "CaseOpened",
    "ZoneUnlocked",
    "Breaks",
    "NearVehicle",
    "Notice",
    "TimingPerfect",
}

local function now(): number
    local ok, t = pcall(function()
        return workspace:GetServerTimeNow()
    end)
    return if ok then t else os.time()
end

local function baseVehicles(): { Types.OwnedVehicle }
    return {
        {
            uid = "v1",
            vehicleId = "ShoppingCart",
            displayName = "Shopping Cart",
            displayNameEn = "Shopping cart",
            rarity = "Common",
            mutation = "None",
            level = 3,
            maxLevel = 10,
            speed = 78,
            sellPrice = 150,
            upgradeCost = 256,
        },
        {
            uid = "v2",
            vehicleId = "Scooter",
            displayName = "Scooter",
            displayNameEn = "Scooter",
            rarity = "Rare",
            mutation = "Gold",
            level = 1,
            maxLevel = 10,
            speed = 95,
            sellPrice = 900,
            upgradeCost = 300,
        },
        {
            uid = "v3",
            vehicleId = "Buggy",
            displayName = "Buggy",
            displayNameEn = "Buggy",
            rarity = "Epic",
            mutation = "None",
            level = 10,
            maxLevel = 10,
            speed = 200,
            sellPrice = 1200,
            upgradeCost = nil,
        },
        {
            uid = "v4",
            vehicleId = "RaceCar",
            displayName = "Race Car",
            displayNameEn = "Race car",
            rarity = "Legendary",
            mutation = "Neon",
            level = 2,
            maxLevel = 10,
            speed = 170,
            sellPrice = 11250,
            upgradeCost = 4000,
        },
        {
            uid = "v5",
            vehicleId = "JetCouch",
            displayName = "Jet Couch",
            displayNameEn = "Jet couch",
            rarity = "Mythic",
            mutation = "Rainbow",
            level = 1,
            maxLevel = 10,
            speed = 264,
            sellPrice = 60000,
            upgradeCost = 8000,
        },
        {
            uid = "v6",
            vehicleId = "SecretProto",
            displayName = "???",
            displayNameEn = "???",
            rarity = "Secret",
            mutation = "None",
            level = 1,
            maxLevel = 10,
            speed = 220,
            sellPrice = 37500,
            upgradeCost = 25000,
        },
    }
end

local function baseState(): State
    local t = now()
    return {
        phase = "Hub",
        coins = 1250,
        slots = {
            { kind = "Vehicle", uid = "v1" },
            { kind = "Vehicle", uid = "v2" },
            {
                kind = "Case",
                caseId = "Case_Common",
                tier = "Common",
                readyAt = t + 45,
                speedUpCost = 120,
            },
            {
                kind = "Case",
                caseId = "Case_Epic",
                tier = "Epic",
                readyAt = t + 175,
                speedUpCost = 900,
            },
            {
                kind = "Case",
                caseId = "Case_Rare",
                tier = "Rare",
                readyAt = t - 5,
                speedUpCost = 0,
            },
            { kind = "Empty" },
        },
        slotPrice = 500,
        caseQueue = 2,
        vehicles = baseVehicles(),
        selectedUid = "v1",
        bestDepth = 312,
        ragdollMode = "Soft",
        timing = nil,
        flight = nil,
        result = nil,
        lastOpened = nil,
        runsCompleted = 5,
        caseInventory = {
            { tier = "Rare" :: Types.CaseTier },
            { tier = "Legendary" :: Types.CaseTier },
        },
        breakEvents = {},
        caseShop = mockShop(),
        weeklyShop = {
            week = 2964,
            endsAt = t + 3 * 86400 + 4 * 3600 + 125,
            offers = {
                {
                    index = 1,
                    vehicleId = "JetCouch",
                    displayName = "Jet Couch",
                    displayNameEn = "Jet couch",
                    rarity = "Mythic",
                    mutation = "Gold",
                    robuxPrice = 399,
                },
                {
                    index = 2,
                    vehicleId = "SecretProto",
                    displayName = "???",
                    displayNameEn = "???",
                    rarity = "Secret",
                    mutation = "Rainbow",
                    robuxPrice = 799,
                },
                {
                    index = 3,
                    vehicleId = "JetCouch",
                    displayName = "Jet Couch",
                    displayNameEn = "Jet couch",
                    rarity = "Mythic",
                    mutation = "Neon",
                    robuxPrice = 399,
                },
            },
        },
        luckUntil = 0,
        zoneUnlocked = nil,
    }
end

function MockStore.new(): Mock
    local state: State = baseState()
    local listeners: { [number]: (State) -> () } = {}
    local nextId = 0
    local demoToken = 0
    local caseCounter = 0
    local noticeId = 0
    local zoneQueue: { Types.ZoneUnlocked } = {}

    local function set(patch: { [string]: any })
        local nextState = table.clone(state) :: any
        for k, v in patch do
            if v == NONE then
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

    local store: Types.Store = {
        get = function()
            return state
        end,
        subscribe = function(fn)
            nextId += 1
            local id = nextId
            listeners[id] = fn
            return function()
                listeners[id] = nil
            end
        end,
    }

    local function patchVehicle(uid: string, fn: (Types.OwnedVehicle) -> Types.OwnedVehicle)
        local list = table.clone(state.vehicles)
        for i, v in list do
            if v.uid == uid then
                list[i] = fn(table.clone(v))
            end
        end
        set({ vehicles = list })
    end

    local actions: Types.Actions = {
        pressTiming = function()
            print("[MockUI] pressTiming")
        end,
        skipCamera = function()
            if state.phase == "Stopped" then
                set({ phase = "Results" })
            end
        end,
        closeResults = function()
            demoToken += 1
            local patch: { [string]: any } =
                { phase = "Hub", result = NONE, flight = NONE, timing = NONE }
            if state.result then
                patch.coins = state.coins + state.result.coins
                patch.bestDepth = math.max(state.bestDepth, state.result.depth)
                patch.runsCompleted = (state.runsCompleted or 0) + 1
            end
            set(patch)
        end,
        selectVehicle = function(uid)
            set({ selectedUid = uid })
        end,
        upgradeVehicle = function(uid)
            for _, v in state.vehicles do
                if v.uid == uid and v.upgradeCost and state.coins >= v.upgradeCost then
                    local cost = v.upgradeCost
                    set({ coins = state.coins - cost })
                    patchVehicle(uid, function(x)
                        x.level += 1
                        x.speed = math.floor(x.speed * 1.08)
                        x.upgradeCost = if x.level >= x.maxLevel
                            then nil
                            else math.floor(cost * 1.6)
                        return x
                    end)
                    return
                end
            end
        end,
        buyCase = function(tier)
            noticeId += 1
            if tier == "Robux" then
                set({ notice = { id = noticeId, kind = "info", key = "notice.robux_unavailable" } })
                return
            end
            local price = 0
            local shop: { Types.CaseShopItem } = state.caseShop or {}
            for _, it in shop do
                if it.tier == tier then
                    price = it.price
                end
            end
            if state.coins < price then
                set({ notice = { id = noticeId, kind = "error", key = "notice.not_enough_coins" } })
                return
            end
            local inv = table.clone(state.caseInventory or {})
            table.insert(inv, { tier = tier :: any })
            set({
                coins = state.coins - price,
                caseInventory = inv,
                notice = { id = noticeId, kind = "success", key = "notice.case_bought" },
            })
        end,
        sellVehicle = function(uid)
            noticeId += 1
            if #state.vehicles <= 1 then
                set({ notice = { id = noticeId, kind = "error", key = "notice.cant_sell_last" } })
                return
            end
            if state.selectedUid == uid then
                set({
                    notice = { id = noticeId, kind = "error", key = "notice.cant_sell_selected" },
                })
                return
            end
            local list = {}
            local price = 0
            for _, v in state.vehicles do
                if v.uid == uid then
                    price = v.sellPrice or 0
                else
                    table.insert(list, v)
                end
            end
            local slots = table.clone(state.slots)
            for i, sl in slots do
                if sl.kind == "Vehicle" and sl.uid == uid then
                    slots[i] = { kind = "Empty" }
                end
            end
            set({
                vehicles = list,
                slots = slots,
                coins = state.coins + price,
                notice = {
                    id = noticeId,
                    kind = "success",
                    key = "notice.vehicle_sold",
                    value = price,
                },
            })
        end,
        closeVehicleMenu = function()
            set({ nearVehicle = NONE })
        end,
        buyWeekly = function(_index)
            noticeId += 1
            set({ notice = { id = noticeId, kind = "info", key = "notice.robux_unavailable" } })
        end,
        openCase = function(slotIndex)
            local slot = state.slots[slotIndex]
            if not slot or slot.kind ~= "Case" then
                return
            end
            caseCounter += 1
            local uid = "new" .. caseCounter
            local vehicles = table.clone(state.vehicles)
            table.insert(vehicles, {
                uid = uid,
                vehicleId = "Scooter",
                displayName = "Scooter",
                displayNameEn = "Scooter",
                rarity = "Rare",
                mutation = if caseCounter % 2 == 0 then "Neon" else "None",
                level = 1,
                maxLevel = 10,
                speed = 90,
                sellPrice = 450,
                upgradeCost = 300,
            })
            local slots = table.clone(state.slots)
            slots[slotIndex] = { kind = "Vehicle", uid = uid }
            set({ vehicles = vehicles, slots = slots, lastOpened = { uid = uid } })
        end,
        speedUpCase = function(slotIndex)
            local slot = state.slots[slotIndex]
            if slot and slot.kind == "Case" and state.coins >= slot.speedUpCost then
                local slots = table.clone(state.slots)
                local c = table.clone(slot)
                c.readyAt = now() - 1
                slots[slotIndex] = c
                set({ slots = slots, coins = state.coins - slot.speedUpCost })
            end
        end,
        skipCaseRobux = function(_slotIndex)
            noticeId += 1
            set({ notice = { id = noticeId, kind = "info", key = "notice.robux_unavailable" } })
        end,
        placeCase = function(index)
            local inv = state.caseInventory or {}
            local item = inv[index]
            if not item then
                return
            end
            local slots = table.clone(state.slots)
            for i, slot in slots do
                if slot.kind == "Empty" then
                    slots[i] = {
                        kind = "Case",
                        caseId = "inv" .. index,
                        tier = item.tier,
                        readyAt = now() + 60,
                        speedUpCost = 150,
                    }
                    local newInv = table.clone(inv)
                    table.remove(newInv, index)
                    set({ slots = slots, caseInventory = newInv })
                    return
                end
            end
            noticeId += 1
            set({ notice = { id = noticeId, kind = "error", key = "notice.no_free_slot" } })
        end,
        ackZoneUnlocked = function()
            if #zoneQueue > 0 then
                table.remove(zoneQueue, 1)
            end
            set({ zoneUnlocked = if zoneQueue[1] then zoneQueue[1] else NONE })
        end,
        buySlot = function()
            if state.coins >= state.slotPrice then
                local slots = table.clone(state.slots)
                table.insert(slots, { kind = "Empty" })
                set({
                    slots = slots,
                    coins = state.coins - state.slotPrice,
                    slotPrice = state.slotPrice * 2,
                })
            else
                noticeId += 1
                set({ notice = { id = noticeId, kind = "error", key = "notice.not_enough_coins" } })
            end
        end,
        setRagdollMode = function(mode)
            set({ ragdollMode = mode })
        end,
    }

    local function timingFields(pos: number): Types.Timing
        return {
            visible = true,
            pos = pos,
            greenFrom = 0.70,
            greenTo = 0.80,
            yellowFrom = 0.58,
            yellowTo = 0.90,
        }
    end

    local breakId = 0
    local runTotal, runBones, runParts, runCrits = 0, 0, 0, 0
    -- Поток ударов около персонажа (как BreakFeed кодера): частые серии и одиночные удары.
    local function startBreaks(seconds: number)
        local token = demoToken
        task.spawn(function()
            local t0 = os.clock()
            while token == demoToken and os.clock() - t0 < seconds do
                local char = game:GetService("Players").LocalPlayer
                    and game:GetService("Players").LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local base = if root and root:IsA("BasePart")
                    then root.Position
                    else Vector3.new(0, 10, 0)
                local burst = if math.random() < 0.3 then math.random(3, 5) else 1
                for _ = 1, burst do
                    breakId += 1
                    local isCar = math.random() < 0.3
                    local isCrit = not isCar and math.random() < 0.15
                    local amount = if isCar then 40 else math.random(12, 40)
                    if isCrit then
                        amount *= 3
                        runCrits += 1
                    end
                    runTotal += amount
                    if isCar then
                        runParts += 1
                    else
                        runBones += amount
                    end
                    local list = table.clone(state.breakEvents or {})
                    table.insert(list, {
                        id = breakId,
                        kind = if isCar then "car" else "bone",
                        name = if isCar then "Debris_Wheel" else BONES[math.random(1, #BONES)],
                        amount = amount,
                        crit = isCrit,
                        position = base
                            + Vector3.new(math.random(-3, 3), math.random(0, 3), math.random(-3, 3)),
                    })
                    while #list > 20 do
                        table.remove(list, 1)
                    end
                    local patch: { [string]: any } = { breakEvents = list }
                    if state.flight then
                        -- комбо растёт с каждым ударом; иногда серия обрывается (как у кодера)
                        local fl = table.clone(state.flight)
                        fl.combo = if math.random() < 0.08 then 0 else fl.combo + 1
                        fl.comboMult = 1 + fl.combo * 0.1
                        patch.flight = fl
                    end
                    set(patch)
                    task.wait(0.06)
                end
                task.wait(0.25 + math.random() * 0.6)
            end
        end)
    end

    local function preset(name: string)
        demoToken += 1
        set(baseState() :: any)
        local clear =
            { timing = NONE, flight = NONE, result = NONE, lastOpened = NONE, zoneUnlocked = NONE }
        set(clear)
        if name == "Hub" then
            set({ phase = "Hub" })
        elseif name == "HubFirstRun" then
            set({ phase = "Hub", bestDepth = 0, runsCompleted = 0 })
        elseif name == "Riding" then
            set({ phase = "Riding", bestDepth = 0, runsCompleted = 0 })
        elseif name == "NearVehicle" then
            set({ phase = "Hub", nearVehicle = "v2" })
        elseif name == "Breaks" then
            set({
                phase = "Flying",
                breakEvents = {},
                flight = {
                    depth = 120,
                    combo = 3,
                    comboMult = 1.3,
                    zoneIndex = 1,
                    firstRun = false,
                },
            })
            startBreaks(4)
        elseif name == "Notice" then
            noticeId += 1
            set({
                phase = "Hub",
                notice = {
                    id = noticeId,
                    kind = "info",
                    key = "notice.offline_income",
                    value = 1520,
                },
            })
        elseif name == "TimingPerfect" then
            set({ phase = "Timing", timing = timingFields(0.75), timingResult = "Perfect" })
        elseif name == "Timing" then
            set({ phase = "Timing", timing = timingFields(0.74) })
        elseif name == "Flying" or name == "FlyingFirstRun" then
            set({
                phase = "Flying",
                flight = {
                    depth = 187,
                    combo = 4,
                    comboMult = 1.4,
                    zoneIndex = 1,
                    firstRun = name == "FlyingFirstRun",
                },
            })
        elseif name == "Stopped" then
            set({
                phase = "Stopped",
                flight = { depth = 403, combo = 0, comboMult = 1, zoneIndex = 2, firstRun = false },
            })
        elseif name == "Results" or name == "ResultsRecord" then
            local rec = name == "ResultsRecord"
            set({
                phase = "Results",
                result = {
                    depth = if rec then 486 else 254,
                    isRecord = rec,
                    bestCombo = 7,
                    bones = 5,
                    coins = 1384,
                    luckPotion = rec,
                    boneCoins = 344,
                    carCoins = 1040,
                    boneList = {
                        { bone = "Ribs", count = 6 },
                        { bone = "Arm", count = 3 },
                        { bone = "Leg", count = 2 },
                        { bone = "Skull", count = 1 },
                    },
                    carParts = 7,
                    crits = 2,
                },
            })
        elseif name == "CaseOpened" then
            set({ phase = "Hub", lastOpened = { uid = "v5" } })
        elseif name == "ZoneUnlocked" then
            -- две зоны подряд: вторая покажется после ackZoneUnlocked()
            zoneQueue = {
                {
                    zoneIndex = 2,
                    zoneName = "Old Mine",
                    zoneNameEn = "Old Mine",
                    reward = { coins = 500 },
                },
                {
                    zoneIndex = 3,
                    zoneName = "Ice Caves",
                    zoneNameEn = "Zone 3",
                    reward = { coins = 900, caseZone = 3 },
                },
            }
            set({ phase = "Hub", zoneUnlocked = zoneQueue[1] })
        end
    end

    -- Полный заход для проверки анимаций: Hub → Riding → Timing → Flying → Stopped → Results.
    local function runDemo()
        demoToken += 1
        local token = demoToken
        task.spawn(function()
            local function alive()
                return token == demoToken
            end
            set({
                phase = "Riding",
                result = NONE,
                flight = NONE,
                timing = NONE,
                timingResult = NONE,
            })
            task.wait(1.5)
            if not alive() then
                return
            end
            set({ phase = "Timing", timing = timingFields(0) })
            local t0 = os.clock()
            while alive() and os.clock() - t0 < 1.25 do
                set({ timing = timingFields((os.clock() - t0) / 1.25) })
                task.wait()
            end
            if not alive() then
                return
            end
            set({ timing = NONE, phase = "Flying", timingResult = "Perfect", breakEvents = {} })
            runTotal, runBones, runParts, runCrits = 0, 0, 0, 0
            startBreaks(8)
            local depth, combo = 0, 0
            local f0 = os.clock()
            while alive() and os.clock() - f0 < 8 do
                depth += 1.2
                if math.random() < 0.03 then
                    combo += 1
                end
                set({
                    flight = {
                        depth = math.floor(depth),
                        combo = combo,
                        comboMult = 1 + combo * 0.1,
                        zoneIndex = if depth > 250 then 2 else 1,
                        firstRun = true,
                    },
                })
                task.wait()
            end
            if not alive() then
                return
            end
            set({ phase = "Stopped" })
            task.wait(2.5)
            if not alive() or state.phase ~= "Stopped" then
                return
            end
            set({
                phase = "Results",
                result = {
                    depth = math.floor(depth),
                    isRecord = depth > state.bestDepth,
                    bestCombo = combo,
                    bones = 3,
                    coins = runTotal,
                    luckPotion = false,
                    boneCoins = runBones,
                    carCoins = runTotal - runBones,
                    boneList = { { bone = "Ribs", count = 4 }, { bone = "Leg", count = 2 } },
                    carParts = runParts,
                    crits = runCrits,
                },
            })
        end)
    end

    return {
        store = store,
        actions = actions,
        set = set,
        preset = preset,
        runDemo = runDemo,
        stopDemo = function()
            demoToken += 1
        end,
    }
end

return MockStore
