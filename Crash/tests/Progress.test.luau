--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Ворота, доход, Index, перерождение, потолок прокачки (GDD-core-v3 §4, §5.3, §7, §10).
local Balance = require("../src/shared/config/Balance")
local GateLogic = require("../src/shared/logic/GateLogic")
local ProgressLogic = require("../src/shared/logic/ProgressLogic")

local B = Balance :: any

return {
    ["gate rank: rarity + mutation + drill, Exclusive fixed 5, cap 8"] = function(expect)
        expect(GateLogic.vehicleRank(B, "Common", "None", 0)).toEqual(1)
        expect(GateLogic.vehicleRank(B, "Common", "Gold", 0)).toEqual(2) -- Gold Shopping Cart → Forest
        expect(GateLogic.vehicleRank(B, "Legendary", "Neon", 0)).toEqual(6)
        expect(GateLogic.vehicleRank(B, "Mythic", "None", 6)).toEqual(7) -- Magma
        expect(GateLogic.vehicleRank(B, "Mythic", "Gold", 6)).toEqual(8) -- Core
        expect(GateLogic.vehicleRank(B, "Mythic", "Rainbow", 0)).toEqual(8) -- Core без перерождений
        expect(GateLogic.vehicleRank(B, "Mythic", "None", 12)).toEqual(8)
        expect(GateLogic.vehicleRank(B, "Mythic", "Rainbow", 12)).toEqual(8) -- потолок
        expect(GateLogic.vehicleRank(B, "Exclusive", "Rainbow", 0)).toEqual(5) -- Q1
        expect(GateLogic.vehicleRank(B, "Exclusive", "None", 6)).toEqual(6) -- Drill действует на всех
    end,
    ["reach zone and blocked flags"] = function(expect)
        expect(GateLogic.reachZone(Balance.Zones, 1)).toEqual(1)
        expect(GateLogic.reachZone(Balance.Zones, 3)).toEqual(3)
        expect(GateLogic.reachZone(Balance.Zones, 8)).toEqual(8)
        expect(GateLogic.isBlocked(2, 1)).toBeTruthy()
        expect(GateLogic.isBlocked(3, 3)).toBeFalsy()
        expect(GateLogic.rarityForZone(B, 3)).toEqual("Rare")
        expect(Balance.Zones[4].name).toEqual("Crystal Caves") -- §26
        expect(Balance.Zones[6].name).toEqual("Ice Caves")
    end,
    ["upgrade cap: Lv10 (any profile, no mutation) slower than next rarity base"] = function(
        expect
    )
        local L = Balance.RARITY_LADDER
        for i = 1, #L - 1 do
            local caseId = Balance.CaseOfRarity[L[i]]
            for _, id in Balance.CaseVehicles[caseId] do
                expect(ProgressLogic.speed(B, id, 10, "None") < Balance.Rarity[L[i + 1]].baseSpeed).toBeTruthy()
            end
        end
        expect(ProgressLogic.upgradeCost(B, "Common", 1)).toEqual(8)
        expect(ProgressLogic.upgradeCost(B, "Mythic", 3)).toEqual(
            math.floor(16000 * 1.45 ^ 2 + 0.5)
        )
        expect(ProgressLogic.upgradeCost(B, "Common", 10)).toEqual(nil)
    end,
    ["income: base x Star x mutation x money mult x VIP"] = function(expect)
        expect(ProgressLogic.vehicleIncome(B, "ShoppingCart", "None", 1, false)).toEqual(2)
        expect(ProgressLogic.vehicleIncome(B, "TrashBinKart", "None", 1, false)).toEqual(3) -- Star ×1.5
        -- VIP теперь в Monetization (+15 % на все деньги, через moneyMult); флаг vip здесь ×1
        expect(ProgressLogic.vehicleIncome(B, "ShoppingCart", "Rainbow", 2, true)).toEqual(
            2 * 5 * 2
        )
        expect(ProgressLogic.vehicleIncome(B, "GhostHearse", "Gold", 1, false)).toEqual(80) -- Q1: 40 × мутация
    end,
    ["offline: 25 %, capped at 8 h, ignored under a minute"] = function(expect)
        expect(ProgressLogic.offlineEarnings(B, 10, 30)).toEqual(0)
        expect(ProgressLogic.offlineEarnings(B, 10, 3600)).toEqual(9000)
        expect(ProgressLogic.offlineEarnings(B, 10, 24 * 3600)).toEqual(72000)
        -- пасс 2x Offline Earnings: 50 %, до 12 ч
        expect(ProgressLogic.offlineEarnings(B, 10, 24 * 3600, 0.5, 12 * 3600)).toEqual(216000)
    end,
    ["index: +2 % per unique, +10 % per full set"] = function(expect)
        local d: { [string]: boolean } = {}
        local m0 = ProgressLogic.indexInfo(B, d)
        expect(m0).toBeCloseTo(1)
        for _, id in Balance.CaseVehicles.JunkCrate do
            d[id] = true
        end
        d.GolfCart = true
        local m, unique, sets = ProgressLogic.indexInfo(B, d)
        expect(unique).toEqual(7)
        expect(sets).toEqual(1)
        expect(m).toBeCloseTo(1 + 7 * 0.02 + 0.10)
    end,
    ["rebirth: costs, requirement, money mult"] = function(expect)
        expect(ProgressLogic.rebirthCost(B, 0)).toEqual(150000)
        expect(ProgressLogic.rebirthCost(B, 12)).toEqual(nil)
        expect(ProgressLogic.rebirthError(B, 0, 200000, false)).toEqual("notice.rebirth_need_zone")
        expect(ProgressLogic.rebirthError(B, 0, 100, true)).toEqual("notice.not_enough_coins")
        expect(ProgressLogic.rebirthError(B, 0, 150000, true)).toEqual(nil)
        expect(ProgressLogic.rebirthError(B, 12, 1e15, true)).toEqual("notice.rebirth_max")
        expect(ProgressLogic.rebirthMult(B, 4)).toEqual(3)
        expect(GateLogic.drill(5, Balance.Rebirth.Drill)).toEqual(0)
        expect(GateLogic.drill(6, Balance.Rebirth.Drill)).toEqual(1)
        expect(GateLogic.drill(12, Balance.Rebirth.Drill)).toEqual(2)
    end,
    ["slots and sell prices"] = function(expect)
        expect(ProgressLogic.slotPrice(B, 6)).toEqual(3000)
        expect(ProgressLogic.slotPrice(B, 11)).toEqual(2500000)
        expect(ProgressLogic.slotPrice(B, 12)).toEqual(nil)
        expect(ProgressLogic.sellPrice(B, "Epic", "None", 1)).toEqual(7000)
        expect(ProgressLogic.sellPrice(B, "Epic", "Neon", 5)).toEqual(28000)
        expect(ProgressLogic.sellPrice(B, "Exclusive", "None", 1)).toEqual(nil)
        expect(Balance.Vehicles.TrashBinKart.partCount).toEqual(5) -- Star P4: 3 + round(2×3/4)
        expect(Balance.Vehicles.WheelbarrowRacer.partCount).toEqual(4) -- Speedster P2
    end,
}
