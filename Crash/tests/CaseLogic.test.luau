--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Кейсы v3: смешанные шансы (своя/+1/+2, ниже никогда), распределение, LUCKY, «1 in N».
local Balance = require("../src/shared/config/Balance")
local CaseLogic = require("../src/shared/logic/CaseLogic")

local B = Balance :: any

-- Детерминированный ГСЧ для тестов распределения (PCG Luau с сидом).
local function lcg(seed: number): () -> number
    math.randomseed(seed)
    return function(): number
        return math.random()
    end
end

local function sum(o): number
    local s = 0
    for _, v in o do
        s += v
    end
    return s
end

return {
    ["7 cases, 6 vehicles each, 42 total, prices per §26 Q5"] = function(expect)
        expect(#Balance.CASE_ORDER).toEqual(7)
        local n = 0
        for _ in Balance.Vehicles do
            n += 1
        end
        expect(n).toEqual(42)
        local prices = { 500, 1200, 6000, 35000, 200000, 1500000, 0 }
        for i, id in Balance.CASE_ORDER do
            expect(#Balance.CaseVehicles[id]).toEqual(6)
            expect(Balance.Cases[id].price).toEqual(prices[i])
        end
        expect(Balance.Cases.CrystalCore.rebirthRequired).toEqual(1)
        expect(Balance.Cases.DragonEgg.rebirthRequired).toEqual(3)
    end,
    ["odds sum to 1, never below own rarity, also with luck potion"] = function(expect)
        for _, id in Balance.CASE_ORDER do
            local def = Balance.Cases[id]
            for _, luck in { false, true } do
                local odds = CaseLogic.rarityOdds(def, Balance.RARITY_LADDER, luck, 2)
                expect(sum(odds)).toBeCloseTo(1, 1e-9)
                local own = table.find(Balance.RARITY_LADDER, def.rarity)
                for r, p in odds do
                    local i = table.find(Balance.RARITY_LADDER, r)
                    if own and i and p > 0 then
                        expect(i >= own).toBeTruthy()
                    end
                end
            end
        end
        local jc = CaseLogic.rarityOdds(Balance.Cases.JunkCrate, Balance.RARITY_LADDER, false)
        expect(jc.Common).toBeCloseTo(0.78)
        expect(jc.Uncommon).toBeCloseTo(0.17)
        expect(jc.Rare).toBeCloseTo(0.05)
        local gt = CaseLogic.rarityOdds(Balance.Cases.GoldenTrophy, Balance.RARITY_LADDER, false)
        expect(gt.Exclusive).toEqual(1)
    end,
    ["distribution over 200k opens matches odds (Junk Crate, Garage Vault)"] = function(expect)
        for _, id in { "JunkCrate", "GarageVault" } do
            local rand = lcg(id == "JunkCrate" and 12345 or 777)
            local counts: { [string]: number } = {}
            local muts: { [string]: number } = {}
            local N = 200000
            for _ = 1, N do
                -- счётчик LUCKY не копим (0), чтобы видеть чистые шансы
                local r = CaseLogic.open(B, id, 0, false, rand)
                counts[r.rarity] = (counts[r.rarity] or 0) + 1
                muts[r.mutation] = (muts[r.mutation] or 0) + 1
                expect(Balance.Vehicles[r.vehicleId].rarity).toEqual(r.rarity)
            end
            local odds = CaseLogic.rarityOdds(Balance.Cases[id], Balance.RARITY_LADDER, false)
            for r, p in odds do
                expect((counts[r] or 0) / N).toBeCloseTo(p, 0.005)
            end
            expect((muts.Gold or 0) / N).toBeCloseTo(0.05, 0.003)
            expect((muts.Neon or 0) / N).toBeCloseTo(0.02, 0.002)
            expect((muts.Rainbow or 0) / N).toBeCloseTo(0.005, 0.001)
        end
    end,
    ["profile weights inside rarity: Star ~4%, Allrounder ~30%"] = function(expect)
        local rand = lcg(42)
        local star, all, N = 0, 0, 100000
        for _ = 1, N do
            local id = CaseLogic.pickVehicle(B, "Common", rand())
            local prof = Balance.Vehicles[id :: string].profile
            if prof == "Star" then
                star += 1
            elseif prof == "Allrounder" then
                all += 1
            end
        end
        expect(star / N).toBeCloseTo(0.04, 0.004)
        expect(all / N).toBeCloseTo(0.30, 0.01)
    end,
    ["LUCKY: guarantee on N-th open without improvement, resets on better"] = function(expect)
        local always0 = function()
            return 0.999 -- own rarity, no mutation (r ≥ сумма шансов вверх)
        end
        -- для своей редкости нужен r < own; для «нет мутации» — r ≥ 0.075: подаём 0.5
        local mid = function()
            return 0.5
        end
        local def = Balance.Cases.JunkCrate
        local count = 0
        for i = 1, def.lucky.n - 1 do
            local r = CaseLogic.open(B, "JunkCrate", count, false, mid)
            expect(r.rarity).toEqual("Common")
            expect(r.luckyTriggered).toBeFalsy()
            count = r.luckyCount
            expect(count).toEqual(i)
        end
        local r = CaseLogic.open(B, "JunkCrate", count, false, mid)
        expect(r.luckyTriggered).toBeTruthy()
        expect(r.rarity).toEqual("Uncommon")
        expect(r.upgraded).toBeTruthy()
        expect(r.luckyCount).toEqual(0)
        -- мутация тоже «лучше кейса» → сброс без гарантии
        local gold = CaseLogic.open(B, "JunkCrate", 5, false, function()
            return 0.01 -- Rainbow/… по самой редкой ступени: 0.01 < 0.005+0.02 → Neon
        end)
        expect(gold.mutation ~= "None").toBeTruthy()
        expect(gold.luckyCount).toEqual(0)
        expect(gold.luckyTriggered).toBeFalsy()
        local _ = always0
    end,
    ["LUCKY: Dragon Egg guarantees Gold+ mutation, Golden Trophy guarantees Rainbow"] = function(
        expect
    )
        local mid = function()
            return 0.5
        end
        local de = CaseLogic.open(B, "DragonEgg", Balance.Cases.DragonEgg.lucky.n - 1, false, mid)
        expect(de.luckyTriggered).toBeTruthy()
        expect(de.mutation ~= "None").toBeTruthy()
        expect(de.rarity).toEqual("Mythic")
        -- Golden Trophy: мутация всегда есть, но сброс только на Rainbow
        local gt = CaseLogic.open(B, "GoldenTrophy", 3, false, function()
            return 0.1 -- Gold
        end)
        expect(gt.mutation).toEqual("Gold")
        expect(gt.luckyCount).toEqual(4)
        local gt2 = CaseLogic.open(
            B,
            "GoldenTrophy",
            Balance.Cases.GoldenTrophy.lucky.n - 1,
            false,
            function()
                return 0.1
            end
        )
        expect(gt2.luckyTriggered).toBeTruthy()
        expect(gt2.mutation).toEqual("Rainbow")
        expect(gt2.rarity).toEqual("Exclusive")
    end,
    ["chanceOneIn: own-rarity Allrounder without mutation in Junk Crate"] = function(expect)
        local r = CaseLogic.open(B, "JunkCrate", 0, false, function()
            return 0.1 -- Common, мутация: 0.1 ≥ 0.075 → None, Allrounder (первые 30 %)
        end)
        expect(r.vehicleId).toEqual("ShoppingCart")
        expect(r.mutation).toEqual("None")
        -- p = 0.78 × 0.30 × 0.925
        expect(r.chanceOneIn).toEqual(math.floor(1 / (0.78 * 0.30 * 0.925) + 0.5))
    end,
    ["vehicleChanceOneIn: own case, any mutation, every vehicle > 0"] = function(expect)
        -- Shopping Cart: Common 78 % × Allrounder 30 %
        expect(CaseLogic.vehicleChanceOneIn(B, "ShoppingCart")).toEqual(
            math.floor(1 / (0.78 * 0.30) + 0.5)
        )
        for id in Balance.Vehicles do
            expect(CaseLogic.vehicleChanceOneIn(B, id) > 0).toBeTruthy()
        end
        expect(CaseLogic.vehicleChanceOneIn(B, "NoSuchCar")).toEqual(0)
    end,
    ["speed up cost per started minute"] = function(expect)
        expect(CaseLogic.speedUpCost(61, 20)).toEqual(40)
        expect(CaseLogic.speedUpCost(0, 20)).toEqual(0)
    end,
}
