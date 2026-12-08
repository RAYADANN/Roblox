--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local EconomyLogic = require("../src/shared/logic/EconomyLogic")
local GarageLogic = require("../src/shared/logic/GarageLogic")
local LaunchMath = require("../src/shared/logic/LaunchMath")

local R, G = Balance.Rewards, Balance.Garage

local function newGarage(owned: number)
    local slots = {}
    for _ = 1, G.MaxSlots do
        table.insert(slots, { kind = "Empty" })
    end
    return { slots = slots, ownedSlots = owned, caseQueue = {}, caseInventory = {} }
end

return {
    ["run coins: depth + hits x combo, x rebirth"] = function(expect)
        local c = EconomyLogic.runCoins(200, 10, 5, 0.1, 0.5, 2, 1)
        expect(c).toEqual(100 + 30) -- 200*0.5 + 10*2*1.5
        local c2 = EconomyLogic.runCoins(200, 10, 5, 0.1, 0.5, 2, 1.5)
        expect(c2).toEqual(195)
    end,
    ["zone coins: per-meter pay by zone + stop-zone bonus (calibration v2)"] = function(expect)
        local zones = { { topDepth = 0, bottomDepth = 100 }, { topDepth = 100, bottomDepth = 300 } }
        -- 150 м: 100 × 1 + 50 × 2 = 200, + бонус зоны 2 (30)
        expect(EconomyLogic.zoneCoins(150, zones, { 1, 2 }, { 0, 30 }, 2)).toEqual(230)
        -- зона для денег обрезана сервером (stopZone 1) — бонус зоны 1
        expect(EconomyLogic.zoneCoins(150, zones, { 1, 2 }, { 5, 30 }, 1)).toEqual(205)
        expect(EconomyLogic.zoneCoins(-10, zones, { 1, 2 }, { 0, 30 }, 1)).toEqual(0)
    end,
    ["zone coins: a run stopping mid-zone pays the balance-v3 target order"] = function(expect)
        local zones = Balance.Zones :: any
        local function pay(depth: number, zone: number): number
            return EconomyLogic.zoneCoins(depth, zones, R.DepthPayPerZone, R.StopZoneBonus, zone)
        end
        -- тележка у ворот 2: глубина почти ничего не даёт (цель Common уже выбирают кости и детали)
        expect(pay(239, 1) < 20).toBeTruthy()
        -- каждая следующая зона платит больше предыдущей (зона — главный множитель)
        local prev = 0
        for z, zone in zones do
            local mid = (zone.topDepth + zone.bottomDepth) / 2
            local v = pay(mid, z)
            expect(v > prev).toBeTruthy()
            prev = v
        end
        expect(#R.DepthPayPerZone).toEqual(#zones)
        expect(#R.StopZoneBonus).toEqual(#zones)
    end,
    ["band pay: Lv1 Good = 1, Lv10 / Perfect / mutation pay more (speed bands 02.11)"] = function(
        expect
    )
        local B = Balance
        local function mult(
            rarity: string,
            level: number,
            timingBonus: number,
            zone: number
        ): number
            local base = B.Rarity[rarity].baseSpeed
            local speed = base * (1 + B.Upgrade.SpeedPerLevel * (level - 1)) * (1 + timingBonus)
            return EconomyLogic.bandPayMult(B, speed, zone)
        end
        local good, perfect = B.Timing.GoodBonus, B.Timing.PerfectBonus
        -- Lv1 Good в своей зоне = 1 для любой редкости (цели balance-v3 §1.4 не сдвигаются)
        expect(math.abs(mult("Epic", 1, good, 4) - 1) < 1e-6).toBeTruthy()
        expect(math.abs(mult("Legendary", 1, good, 5) - 1) < 1e-6).toBeTruthy()
        expect(math.abs(mult("Mythic", 1, good, 6) - 1) < 1e-6).toBeTruthy()
        -- Lv10 Good заметно больше, Perfect ещё больше, Miss меньше
        local lv10 = mult("Epic", 10, good, 4)
        expect(lv10 >= 1.5 and lv10 <= 1.8).toBeTruthy()
        expect(mult("Epic", 10, perfect, 4) > lv10).toBeTruthy()
        expect(mult("Epic", 1, 0, 4) < 1).toBeTruthy()
        -- полоса ограничена: не больше (Base + Slope) / ref и не меньше Base / ref
        local band = R.BandPay
        local ref = band.Base
            + band.Slope * math.clamp(((1 + good) - band.Lo) / (band.Hi - band.Lo), 0, 1)
        expect(
            math.abs(EconomyLogic.bandPayMult(B, 9999, 4) - (band.Base + band.Slope) / ref) < 1e-6
        ).toBeTruthy()
        expect(math.abs(EconomyLogic.bandPayMult(B, 0, 4) - band.Base / ref) < 1e-6).toBeTruthy()
        -- зоны глубже Mythic — полоса Mythic; зона 1 — Common
        expect(
            math.abs(EconomyLogic.bandPayMult(B, B.Rarity.Mythic.baseSpeed * (1 + good), 8) - 1)
                < 1e-6
        ).toBeTruthy()
        expect(
            math.abs(EconomyLogic.bandPayMult(B, B.Rarity.Common.baseSpeed * (1 + good), 1) - 1)
                < 1e-6
        ).toBeTruthy()
    end,
    ["hits clamped by flight time"] = function(expect)
        expect(EconomyLogic.clampHits(500, 2, R.MaxHitsPerSecond)).toEqual(12)
        expect(EconomyLogic.clampHits(5, 2, R.MaxHitsPerSecond)).toEqual(5)
        expect(EconomyLogic.clampHits(-3, 2, R.MaxHitsPerSecond)).toEqual(0)
    end,
    ["slot price x2 each"] = function(expect)
        expect(EconomyLogic.slotPrice(6, 6, 500, 2)).toEqual(500)
        expect(EconomyLogic.slotPrice(7, 6, 500, 2)).toEqual(1000)
        expect(EconomyLogic.slotPrice(11, 6, 500, 2)).toEqual(16000)
    end,
    ["upgrade 10 levels: x1.5 size, LaunchMath helpers"] = function(expect)
        local U = Balance.Upgrade
        expect(LaunchMath.vehicleSpeed(100, 10, U.SpeedPerLevel, 1)).toBeCloseTo(119.8)
        expect(LaunchMath.levelScale(10, U.MaxLevel, U.MaxScale)).toBeCloseTo(1.5)
    end,
    ["garage: case into first empty slot, then queue up to 10, then inventory (never lost)"] = function(
        expect
    )
        local g = newGarage(2)
        g.slots[1] = { kind = "Vehicle", uid = "a" }
        expect(GarageLogic.addCase(g, "Common", 100, 60, 10)).toEqual("slot")
        expect(g.slots[2].kind).toEqual("Case")
        expect(g.slots[2].readyAt).toEqual(160)
        for _ = 1, 10 do
            expect(GarageLogic.addCase(g, "Rare", 100, 60, 10)).toEqual("queue")
        end
        expect(GarageLogic.addCase(g, "Epic", 100, 60, 10)).toEqual("inventory")
        expect(#g.caseInventory).toEqual(1)
        expect(g.caseInventory[1].tier).toEqual("Epic")
        -- locked slots (beyond ownedSlots) are never used
        expect(g.slots[3].kind).toEqual("Empty")
    end,
    ["garage: queue drains into freed slots, timer starts at drain"] = function(expect)
        local g = newGarage(1)
        g.slots[1] = { kind = "Vehicle", uid = "a" }
        GarageLogic.addCase(g, "Rare", 0, 180, 10)
        expect(#g.caseQueue).toEqual(1)
        g.ownedSlots = 2
        local moved = GarageLogic.drainQueue(g, 500, function(tier)
            return if tier == "Rare" then 200 else 100
        end)
        expect(moved).toEqual(1)
        expect(g.slots[2].readyAt).toEqual(700)
        expect(g.slots[2].tier).toEqual("Rare")
        expect(#g.caseQueue).toEqual(0)
        expect(GarageLogic.slotOfVehicle(g, "a")).toEqual(1)
    end,
    ["garage: inventory case placed into a free slot, timer starts then"] = function(expect)
        local g = newGarage(1)
        g.slots[1] = { kind = "Vehicle", uid = "a" }
        table.insert(g.caseInventory, { tier = "Rare" })
        expect(GarageLogic.placeFromInventory(g, 1, 0, function()
            return 180
        end)).toEqual(nil)
        g.ownedSlots = 2
        expect(GarageLogic.placeFromInventory(g, 1, 1000, function()
            return 180
        end)).toEqual(2)
        expect(g.slots[2].readyAt).toEqual(1180)
        expect(#g.caseInventory).toEqual(0)
    end,
}
