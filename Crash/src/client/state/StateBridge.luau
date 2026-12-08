--!strict
-- Сеть → ClientStore: состояние экономики, открытие кейса, «Открыта зона», сообщения, недельный магазин;
-- v3: касса/доход, перерождение, Index, LUCKY, объявления RarePull и рекорд сервера RarestPull.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local ClientStore = require(script.Parent.ClientStore)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Net = require(script.Parent.Parent.net.NetClient)
local ShopLogic = require(ReplicatedStorage.shared.logic.ShopLogic)

local StateBridge = {}

local noticeId = 0
local zoneQueue: { any } = {}
local MAX_PULLS = 5
local pullId = 0

local function pullInfo(msg: any): any
    pullId += 1
    return {
        id = pullId,
        userId = msg.userId,
        playerName = msg.playerName,
        vehicleId = msg.vehicleId,
        displayName = msg.displayName,
        rarity = msg.rarity,
        mutation = msg.mutation,
        caseTier = msg.caseTier,
        chanceOneIn = msg.chanceOneIn,
        at = msg.at,
    }
end

-- UI показал окно «Открыта зона» → следующее из очереди (или ничего).
function StateBridge.ackZoneUnlocked()
    if #zoneQueue > 0 then
        table.remove(zoneQueue, 1)
    end
    ClientStore.set({ zoneUnlocked = if zoneQueue[1] then zoneQueue[1] else ClientStore.NONE })
end

-- Набор недели считается так же, как на сервере (ShopLogic, время сервера) — одинаков везде.
local function refreshWeekly()
    local now = workspace:GetServerTimeNow()
    local week = ShopLogic.weekIndex(now)
    if ClientStore.get().weeklyShop.week == week then
        return
    end
    local W = Balance.WeeklyShop
    local pool: { [string]: string } = {}
    for id, def in Balance.Vehicles do
        pool[id] = def.rarity
    end
    local offers = {}
    for _, o in
        ShopLogic.weeklyOffers(
            week,
            W.Seed,
            W.Count,
            pool,
            W.Rarities :: any,
            W.Mutations :: any,
            W.RobuxPrice :: any
        )
    do
        local def = Balance.Vehicles[o.vehicleId]
        table.insert(offers, {
            index = o.index,
            vehicleId = o.vehicleId,
            displayName = if def then def.displayName else o.vehicleId,
            displayNameEn = if def then def.displayNameEn else o.vehicleId,
            rarity = o.rarity,
            mutation = o.mutation,
            robuxPrice = o.robuxPrice,
        })
    end
    ClientStore.set({
        weeklyShop = { week = week, endsAt = ShopLogic.weekEndsAt(week), offers = offers },
    })
end

function StateBridge.start()
    refreshWeekly()
    task.spawn(function()
        while true do
            task.wait(30)
            refreshWeekly()
        end
    end)
    Net.StateSync.On(function(s)
        local lucky: { [string]: number } = {}
        for _, l in s.luckyCounters do
            lucky[l.caseId] = l.count
        end
        local slots: { any } = {}
        for _, slot in s.slots do
            if slot.kind == "Case" then
                local tier = slot.tier or "JunkCrate"
                table.insert(slots, {
                    kind = "Case",
                    caseId = slot.caseId or `Case_{tier}`,
                    tier = tier,
                    readyAt = slot.readyAt or 0,
                    speedUpCost = slot.speedUpCost or 0,
                })
            elseif slot.kind == "Vehicle" then
                table.insert(slots, { kind = "Vehicle", uid = slot.uid or "" })
            else
                table.insert(slots, { kind = "Empty", locked = slot.locked == true })
            end
        end
        ClientStore.set({
            coins = s.coins,
            slots = slots,
            slotPrice = s.slotPrice,
            caseQueue = s.caseQueue,
            vehicles = s.vehicles,
            selectedUid = if s.selectedUid then s.selectedUid else ClientStore.NONE,
            bestDepth = DepthLogic.toMeters(s.bestDepth, Balance.Depth.MetersPerStud),
            maxSlots = s.maxSlots,
            luckUntil = s.luckUntil,
            unlockedZones = s.unlockedZones,
            runsCompleted = s.runsCompleted,
            caseInventory = s.caseInventory,
            cashRegister = s.cashRegister,
            registerAt = s.registerAt,
            incomePerSec = s.incomePerSec,
            rebirths = s.rebirths,
            rebirthCost = if s.rebirthCost then s.rebirthCost else ClientStore.NONE,
            rebirthZoneReached = s.rebirthZoneReached,
            drill = s.drill,
            rebirthMult = s.rebirthMult,
            indexMult = s.indexMult,
            moneyMult = s.moneyMult,
            indexCount = s.indexCount,
            indexSets = s.indexSets,
            discovered = s.discovered,
            luckyCounters = lucky,
            casesBought = s.casesBought,
            bonesTotal = s.bonesTotal,
            seenGateBlock = s.seenGateBlock,
            bonusSlots = s.bonusSlots,
        })
    end)
    Net.CaseOpened.On(function(msg)
        Feedback.play(
            "case_open",
            {
                strength = 1,
                rarity = msg.rarity,
                mutation = msg.mutation,
                upgraded = msg.upgraded,
                lucky = msg.luckyTriggered,
            } :: any
        )
        ClientStore.set({ lastOpened = msg })
    end)
    -- v3 (contracts §25): объявление на сервер и рекорд «rarest pull»
    Net.RarePull.On(function(msg)
        local list = table.clone(ClientStore.get().rarePulls)
        table.insert(list, pullInfo(msg))
        while #list > MAX_PULLS do
            table.remove(list, 1)
        end
        Feedback.play(
            "rare_pull",
            {
                strength = 1,
                rarity = msg.rarity,
                mutation = msg.mutation,
                userId = (msg :: any).userId,
            } :: any
        )
        ClientStore.set({ rarePulls = list })
    end)
    Net.RarestPull.On(function(msg)
        ClientStore.set({ rarestPull = pullInfo(msg) })
    end)
    -- Б1: «Открыта зона» держится, пока UI не подтвердит показ (ClientActions.ackZoneUnlocked);
    -- несколько подряд — по очереди.
    Net.ZoneUnlocked.On(function(msg)
        Feedback.play("zone_unlock")
        table.insert(zoneQueue, {
            zoneIndex = msg.zoneIndex,
            zoneName = msg.zoneName,
            zoneNameEn = msg.zoneNameEn,
            reward = { coins = msg.reward, caseZone = nil },
        })
        if ClientStore.get().zoneUnlocked == nil then
            ClientStore.set({ zoneUnlocked = zoneQueue[1] })
        end
    end)
    Net.Notice.On(function(msg)
        if msg.key == "notice.cash_collected" then
            Feedback.play("cash_collect", { strength = 1, amount = msg.value } :: any)
        end
        noticeId += 1
        -- Б6: ключ локализации (+ число value), текст подставляет UI
        ClientStore.set({
            notice = { id = noticeId, kind = msg.kind, key = msg.key, value = msg.value },
        })
    end)
end

return StateBridge
