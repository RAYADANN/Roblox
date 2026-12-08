--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Монетизация: журнал покупок (идемпотентность), бусты (складывание, перемножение, интеграл кассы),
-- N, Open Now, кейс своей редкости, паки, санация сохранения.
local Balance = require("../src/shared/config/Balance")
local GarageLogic = require("../src/shared/logic/GarageLogic")
local M = require("../src/shared/config/Monetization")
local MonetLogic = require("../src/shared/logic/MonetLogic")

local B = Balance :: any
local MM = M :: any

return {
    ["ledger: same PurchaseId is granted only once"] = function(expect)
        local ledger = {}
        local grants = 0
        for _ = 1, 5 do
            if MonetLogic.ledgerAdd(ledger, "p-1", 100) then
                grants += 1
            end
        end
        expect(grants).toEqual(1)
        expect(MonetLogic.ledgerAdd(ledger, "p-2", 100)).toBeTruthy()
        expect(#ledger).toEqual(2)
        expect(MonetLogic.ledgerHas(ledger, "p-1")).toBeTruthy()
    end,
    ["ledger: FIFO cap keeps the newest ids"] = function(expect)
        local ledger = {}
        for i = 1, 105 do
            MonetLogic.ledgerAdd(ledger, `id{i}`, 100)
        end
        expect(#ledger).toEqual(100)
        expect(MonetLogic.ledgerHas(ledger, "id1")).toBeFalsy()
        expect(MonetLogic.ledgerHas(ledger, "id105")).toBeTruthy()
        expect(MonetLogic.ledgerAdd(ledger, "id105", 100)).toBeFalsy()
    end,
    ["boost timers stack (time adds up)"] = function(expect)
        local now = 1000
        local e = MonetLogic.extend(0, now, 900)
        expect(e).toEqual(1900)
        e = MonetLogic.extend(e, now + 100, 900) -- куплен ещё раз до конца
        expect(e).toEqual(2800)
        e = MonetLogic.extend(e, 5000, 900) -- после конца — с текущего момента
        expect(e).toEqual(5900)
    end,
    ["personal x2 persists offline: pauses on leave, resumes on join"] = function(expect)
        local shop = MonetLogic.defaultShop(MM)
        shop.x2EndsAt = MonetLogic.extend(0, 1000, 900) -- куплен в 1000 → до 1900
        shop.x2EndsAt = MonetLogic.extend(shop.x2EndsAt, 1100, 900) -- ещё раз → до 2800
        MonetLogic.x2Pause(shop, 1300) -- вышел: осталось 1500
        expect(shop.x2EndsAt).toEqual(0)
        expect(shop.x2Remaining).toEqual(1500)
        MonetLogic.x2Resume(shop, 90000) -- вернулся через сутки: офлайн не тикал
        expect(shop.x2EndsAt).toEqual(91500)
        expect(shop.x2Remaining).toEqual(0)
        MonetLogic.x2Pause(shop, 92000) -- кончился в игре
        expect(shop.x2Remaining).toEqual(0)
        MonetLogic.x2Resume(shop, 95000)
        expect(shop.x2EndsAt).toEqual(0)
    end,
    ["garage: +2 slots pass opens slots 13 and 14 only"] = function(expect)
        local slots = {}
        for _ = 1, 14 do
            table.insert(slots, { kind = "Empty" })
        end
        local g =
            { slots = slots, ownedSlots = 6, bonusSlots = 0, caseQueue = {}, caseInventory = {} }
        expect(GarageLogic.isOpen(g, 6)).toBeTruthy()
        expect(GarageLogic.isOpen(g, 7)).toBeFalsy()
        expect(GarageLogic.isOpen(g, 13)).toBeFalsy()
        expect(GarageLogic.lastOpen(g)).toEqual(6)
        g.bonusSlots = 2
        expect(GarageLogic.isOpen(g, 12)).toBeFalsy()
        expect(GarageLogic.isOpen(g, 13)).toBeTruthy()
        expect(GarageLogic.isOpen(g, 14)).toBeTruthy()
        expect(GarageLogic.lastOpen(g)).toEqual(14)
        for i = 1, 6 do
            slots[i] = { kind = "Vehicle", uid = `v{i}` }
        end
        expect(GarageLogic.firstEmpty(g)).toEqual(13) -- 7–12 не куплены
        g.ownedSlots = 12
        expect(GarageLogic.firstEmpty(g)).toEqual(7)
    end,
    ["all multipliers multiply (§29): pass x VIP x personal x server"] = function(expect)
        expect(MonetLogic.permanentMult(MM, {})).toEqual(1)
        expect(MonetLogic.permanentMult(MM, { Pass2xCash = true })).toEqual(2)
        expect(MonetLogic.permanentMult(MM, { Pass2xCash = true, PassVIP = true })).toBeCloseTo(2.3)
        expect(MonetLogic.tempMult(MM, 10, 20, 0)).toEqual(2)
        expect(MonetLogic.tempMult(MM, 10, 20, 30)).toEqual(4)
        expect(MonetLogic.tempMult(MM, 25, 20, 30)).toEqual(2)
        expect(MonetLogic.tempMult(MM, 40, 20, 30)).toEqual(1)
        local total = MonetLogic.permanentMult(MM, { Pass2xCash = true, PassVIP = true })
            * MonetLogic.tempMult(MM, 10, 20, 30)
        expect(total).toBeCloseTo(9.2)
    end,
    ["register integral is exact across boost expiry"] = function(expect)
        -- 0..100 с: личный до 40, серверный до 70 → 40×4 + 30×2 + 30×1 = 250
        expect(MonetLogic.integrateTemp(MM, 0, 100, 40, 70)).toBeCloseTo(250)
        expect(MonetLogic.integrateTemp(MM, 50, 60, 40, 70)).toBeCloseTo(20)
        expect(MonetLogic.integrateTemp(MM, 80, 90, 40, 70)).toBeCloseTo(10)
        expect(MonetLogic.integrateTemp(MM, 10, 10, 40, 70)).toEqual(0)
        -- разбиение интервала даёт ту же сумму
        local split = MonetLogic.integrateTemp(MM, 0, 55, 40, 70)
            + MonetLogic.integrateTemp(MM, 55, 100, 40, 70)
        expect(split).toBeCloseTo(250)
    end,
    ["N = next gate case price by deepest zone"] = function(expect)
        expect(MonetLogic.deepestZone({ ["1"] = true })).toEqual(1)
        expect(MonetLogic.deepestZone({ ["1"] = true, ["3"] = true, ["2"] = true })).toEqual(3)
        expect(MonetLogic.nextGateCash(MM, B, 1)).toEqual(1200)
        expect(MonetLogic.nextGateCash(MM, B, 2)).toEqual(6000)
        expect(MonetLogic.nextGateCash(MM, B, 3)).toEqual(35000)
        expect(MonetLogic.nextGateCash(MM, B, 4)).toEqual(200000)
        expect(MonetLogic.nextGateCash(MM, B, 5)).toEqual(1500000)
        expect(MonetLogic.nextGateCash(MM, B, 8)).toEqual(1500000)
        expect(MonetLogic.cashAmount(0.3, 1200)).toEqual(360)
        expect(MonetLogic.cashAmount(4.8, 6000)).toEqual(28800)
    end,
    ["cash pack XL never covers the case two gates ahead"] = function(expect)
        local xl = MM.Products.CashPackXL.grant.cashN
        for zone = 1, 3 do
            local N = MonetLogic.nextGateCash(MM, B, zone)
            local twoAhead = MonetLogic.nextGateCash(MM, B, zone + 1)
            expect(MonetLogic.cashAmount(xl, N) < twoAhead).toBeTruthy()
        end
    end,
    ["open now product by remaining time"] = function(expect)
        expect(MonetLogic.openNowProduct(MM, 60)).toEqual("OpenNow5")
        expect(MonetLogic.openNowProduct(MM, 300)).toEqual("OpenNow5")
        expect(MonetLogic.openNowProduct(MM, 301)).toEqual("OpenNow15")
        expect(MonetLogic.openNowProduct(MM, 40 * 60)).toEqual("OpenNow45")
        expect(MonetLogic.openNowProduct(MM, 90 * 60)).toEqual("OpenNow90")
        expect(MonetLogic.openNowProduct(MM, 200 * 60)).toEqual("OpenNow90")
    end,
    ["open now credits: smallest sufficient, case pick"] = function(expect)
        expect(MonetLogic.pickCredit({ ["15"] = 1, ["45"] = 1 }, 200)).toEqual("15")
        expect(MonetLogic.pickCredit({ ["15"] = 0, ["45"] = 1 }, 200)).toEqual("45")
        expect(MonetLogic.pickCredit({ ["5"] = 2 }, 1000)).toEqual(nil)
        local cases = { [1] = 100, [2] = 800, [3] = 5000 }
        expect(MonetLogic.pickCaseForCredit(cases, 15, nil)).toEqual(2)
        expect(MonetLogic.pickCaseForCredit(cases, 15, 1)).toEqual(1)
        expect(MonetLogic.pickCaseForCredit(cases, 15, 3)).toEqual(2) -- выбранному не хватает минут
        expect(MonetLogic.pickCaseForCredit({}, 90, nil)).toEqual(nil)
    end,
    ["own rarity case respects rebirth lock and skips Golden Trophy"] = function(expect)
        expect(MonetLogic.ownRarityCase(B, { "Common" }, 0)).toEqual("JunkCrate")
        expect(MonetLogic.ownRarityCase(B, { "Common", "Rare" }, 0)).toEqual("GarageVault")
        expect(MonetLogic.ownRarityCase(B, { "Legendary" }, 0)).toEqual("NitroEngine") -- Crystal Core = R1
        expect(MonetLogic.ownRarityCase(B, { "Legendary" }, 1)).toEqual("CrystalCore")
        expect(MonetLogic.ownRarityCase(B, { "Exclusive" }, 5)).toEqual("CrystalCore")
        expect(MonetLogic.ownRarityCase(B, { "Mythic" }, 3)).toEqual("DragonEgg")
    end,
    ["packs: once and window"] = function(expect)
        local shop = MonetLogic.defaultShop(MM)
        local starter = MM.Products.StarterPack
        local pro = MM.Products.ProPack
        expect(MonetLogic.packEndsAt(starter, shop, 100)).toEqual(0) -- окно ещё не началось
        shop.firstJoinAt = 100
        expect(MonetLogic.packEndsAt(starter, shop, 200)).toEqual(100 + 48 * 3600)
        expect(MonetLogic.packEndsAt(starter, shop, 100 + 48 * 3600)).toEqual(0)
        shop.packs.StarterPack = true
        expect(MonetLogic.packEndsAt(starter, shop, 200)).toEqual(0)
        expect(MonetLogic.packEndsAt(pro, shop, 200)).toEqual(0) -- нет Rebirth 1
        shop.rebirth1At = 150
        expect(MonetLogic.packEndsAt(pro, shop, 200)).toEqual(150 + 72 * 3600)
    end,
    ["sanitize: broken save becomes a valid shop"] = function(expect)
        local s = MonetLogic.sanitizeShop(MM, nil)
        expect(s.equipped.Skin).toEqual("CrashTestDummy")
        local s2 = MonetLogic.sanitizeShop(MM, {
            ledger = { "a", 5, "b" },
            equipped = { Trail = "Banana", Skin = "Skeleton" },
            x2Remaining = "oops",
            daily = { lastDay = 10, streak = 99 },
            openNowCredits = { ["15"] = 2.7 },
        })
        expect(#s2.ledger).toEqual(2)
        expect(s2.equipped.Trail).toEqual("") -- Banana — не трейл
        expect(s2.equipped.Skin).toEqual("Skeleton")
        expect(s2.x2Remaining).toEqual(0)
        expect(s2.daily.streak).toEqual(7)
        expect(s2.openNowCredits["15"]).toEqual(2)
    end,
    ["catalogue: every product and pass has price, name and grant"] = function(expect)
        for key, p in MM.Products do
            expect(p.key).toEqual(key)
            expect(p.robux > 0).toBeTruthy()
            expect(#p.name > 0).toBeTruthy()
        end
        for key, p in MM.Passes do
            expect(p.key).toEqual(key)
            expect(p.robux > 0).toBeTruthy()
        end
        for key, c in MM.Cosmetics do
            expect(c.key).toEqual(key)
            expect(table.find(MM.CosmeticCategories, c.category) ~= nil).toBeTruthy()
        end
        for _, p in MM.Products do
            for _, id in p.grant.cosmetics or {} do
                expect(MM.Cosmetics[id] ~= nil).toBeTruthy()
            end
        end
        expect(MM.Products.GoldenTrophy1.robux).toEqual(99)
        expect(MM.Products.GoldenTrophy3.robux).toEqual(249)
        expect(MM.Products.GoldenTrophy10.robux).toEqual(799)
        expect(MM.Products.Boost2xCash15.robux).toEqual(3)
        expect(MM.Passes.Pass2xCash.robux).toEqual(299)
    end,
}
