--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local ShopLogic = require("../src/shared/logic/ShopLogic")

local W = Balance.WeeklyShop

local function pool()
    local p = {}
    for id, def in Balance.Vehicles do
        p[id] = def.rarity
    end
    return p
end

local function offers(week: number)
    return ShopLogic.weeklyOffers(
        week,
        W.Seed,
        W.Count,
        pool(),
        W.Rarities,
        W.Mutations,
        W.RobuxPrice
    )
end

return {
    ["week index changes on Monday 00:00 UTC"] = function(expect)
        -- 2026-10-26 (понедельник) 00:00 UTC = 1792972800
        local monday = 1792972800
        expect(ShopLogic.weekIndex(monday) - ShopLogic.weekIndex(monday - 1)).toEqual(1)
        expect(ShopLogic.weekIndex(monday + 6 * 86400 + 86399)).toEqual(ShopLogic.weekIndex(monday))
        expect(ShopLogic.weekEndsAt(ShopLogic.weekIndex(monday))).toEqual(monday + 7 * 86400)
    end,
    ["weekly offers: deterministic, max rarity, mutated, no duplicate pairs"] = function(expect)
        for week = 2900, 2960 do
            local a, b = offers(week), offers(week)
            expect(#a).toEqual(W.Count)
            local seen = {}
            for i, o in a do
                expect(o.vehicleId).toEqual(b[i].vehicleId)
                expect(o.mutation).toEqual(b[i].mutation)
                expect(o.rarity == "Exclusive").toBeTruthy() -- v3 (GDD 10.4): только Exclusive
                expect(o.mutation ~= "None").toBeTruthy()
                expect(o.robuxPrice > 0).toBeTruthy()
                expect(seen[o.vehicleId .. o.mutation]).toEqual(nil)
                seen[o.vehicleId .. o.mutation] = true
            end
        end
    end,
    ["weekly offers change between weeks"] = function(expect)
        local diff = 0
        for week = 2900, 2920 do
            local a, b = offers(week), offers(week + 1)
            for i = 1, #a do
                if a[i].vehicleId ~= b[i].vehicleId or a[i].mutation ~= b[i].mutation then
                    diff += 1
                    break
                end
            end
        end
        expect(diff > 10).toBeTruthy()
    end,
    ["sell rules: not last, not selected"] = function(expect)
        expect(ShopLogic.sellError(1, true, false)).toEqual("notice.cant_sell_last")
        expect(ShopLogic.sellError(3, true, true)).toEqual("notice.cant_sell_selected")
        expect(ShopLogic.sellError(3, false, false)).toEqual("notice.no_vehicle")
        expect(ShopLogic.sellError(3, true, false)).toEqual(nil)
    end,
}
