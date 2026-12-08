--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Daily (серия по UTC, сброс при пропуске, Golden Trophy только в первом цикле), Playtime Gifts, Settings.
local M = require("../src/shared/config/Monetization")
local RewardsLogic = require("../src/shared/logic/RewardsLogic")

local MM = M :: any
local DAY = 86400
local T0 = 20000 * DAY + 3600 -- 01:00 UTC

local function kinds(items: { any }): string
    local out = {}
    for _, i in items do
        table.insert(out, i.kind)
    end
    return table.concat(out, ",")
end

return {
    ["daily: 7 days in a row, then new cycle"] = function(expect)
        local d = { lastDay = -1, streak = 0, cycles = 0 }
        for day = 1, 7 do
            local got, first = RewardsLogic.dailyClaim(d, T0 + (day - 1) * DAY)
            expect(got).toEqual(day)
            expect(first).toBeTruthy()
        end
        expect(d.cycles).toEqual(1)
        local got, first = RewardsLogic.dailyClaim(d, T0 + 7 * DAY)
        expect(got).toEqual(1)
        expect(first).toBeFalsy()
    end,
    ["daily: once per UTC day"] = function(expect)
        local d = { lastDay = -1, streak = 0, cycles = 0 }
        expect(RewardsLogic.dailyClaim(d, T0)).toEqual(1)
        expect(RewardsLogic.dailyClaim(d, T0 + 3600)).toEqual(nil)
        expect(RewardsLogic.dailyView(d, T0 + 3600).claimable).toBeFalsy()
        -- 23:59 → 00:00 UTC: уже следующий день
        expect(RewardsLogic.dailyClaim(d, 20001 * DAY)).toEqual(2)
    end,
    ["daily: missed day resets to day 1"] = function(expect)
        local d = { lastDay = -1, streak = 0, cycles = 0 }
        RewardsLogic.dailyClaim(d, T0)
        RewardsLogic.dailyClaim(d, T0 + DAY)
        RewardsLogic.dailyClaim(d, T0 + 2 * DAY)
        local v = RewardsLogic.dailyView(d, T0 + 4 * DAY) -- пропущен день 4
        expect(v.day).toEqual(1)
        expect(v.streak).toEqual(0)
        expect(RewardsLogic.dailyClaim(d, T0 + 4 * DAY)).toEqual(1)
    end,
    ["daily: Golden Trophy only on day 7 of the first cycle"] = function(expect)
        local days = MM.Daily.Days
        expect(kinds(RewardsLogic.dayRewards(days, 7, true))).toEqual("GoldenTrophy")
        expect(kinds(RewardsLogic.dayRewards(days, 7, false))).toEqual("Cash,X2Cash")
        expect(kinds(RewardsLogic.dayRewards(days, 6, true))).toEqual("X2Cash,Cosmetic")
        expect(kinds(RewardsLogic.dayRewards(days, 6, false))).toEqual("X2Cash")
        expect(kinds(RewardsLogic.dayRewards(days, 5, false))).toEqual("Cash,OpenNow")
    end,
    ["daily: total cash per cycle < one Cash Pack XL"] = function(expect)
        local total = 0
        for day = 1, 7 do
            for _, i in RewardsLogic.dayRewards(MM.Daily.Days, day, false) do
                if i.kind == "Cash" then
                    total += i.n
                end
            end
        end
        expect(total < MM.Products.CashPackXL.grant.cashN).toBeTruthy()
    end,
    ["playtime: 8 gifts, accumulate only while online"] = function(expect)
        local gifts = MM.PlaytimeGifts.Gifts
        expect(#gifts).toEqual(8)
        expect(gifts[1].minutes).toEqual(3)
        expect(gifts[8].minutes).toEqual(60)
        local p = { day = -1, seconds = 0, at = 0, claimed = {} }
        RewardsLogic.playtimeStart(p, T0, false)
        expect(RewardsLogic.claimGift(p, gifts, 1, T0 + 100)).toEqual("notice.gift_not_ready")
        expect(RewardsLogic.claimGift(p, gifts, 1, T0 + 180)).toEqual(nil)
        expect(RewardsLogic.claimGift(p, gifts, 1, T0 + 200)).toEqual("notice.gift_already")
        RewardsLogic.playtimeStop(p, T0 + 240) -- 4 мин
        RewardsLogic.playtimeStart(p, T0 + 5000, false) -- офлайн-время не считается
        expect(RewardsLogic.claimGift(p, gifts, 2, T0 + 5000 + 100)).toEqual(
            "notice.gift_not_ready"
        )
        expect(RewardsLogic.claimGift(p, gifts, 2, T0 + 5000 + 120)).toEqual(nil) -- 4 + 2 = 6 мин
        expect(RewardsLogic.claimGift(p, gifts, 9, T0)).toEqual("notice.gift_unknown")
    end,
    ["playtime: new UTC day resets gifts; per-session mode resets on join"] = function(expect)
        local gifts = MM.PlaytimeGifts.Gifts
        local p = { day = -1, seconds = 0, at = 0, claimed = {} }
        RewardsLogic.playtimeStart(p, T0, false)
        expect(RewardsLogic.claimGift(p, gifts, 1, T0 + 200)).toEqual(nil)
        local nextDay = 20001 * DAY
        RewardsLogic.playtimeTick(p, nextDay + 200) -- онлайн через полночь: считаем с 00:00
        expect(p.seconds).toEqual(200)
        expect(RewardsLogic.claimGift(p, gifts, 1, nextDay + 200)).toEqual(nil)
        RewardsLogic.playtimeStop(p, nextDay + 300)
        RewardsLogic.playtimeStart(p, nextDay + 400, true)
        expect(p.seconds).toEqual(0)
        expect(p.claimed["1"]).toEqual(nil)
    end,
    ["settings: 13 stored keys validated, defaults (FastOpen added 02.11)"] = function(expect)
        local defs = MM.Settings
        expect(#defs).toEqual(13)
        expect(RewardsLogic.settingValue(defs, {}, "FastOpen")).toEqual(true)
        expect(RewardsLogic.validateSetting(defs, "FastOpen", nil, nil, false)).toEqual(false)
        expect(RewardsLogic.validateSetting(defs, "Music", 55.4, nil, nil)).toEqual(55)
        expect(RewardsLogic.validateSetting(defs, "Music", 500, nil, nil)).toEqual(100)
        expect(RewardsLogic.validateSetting(defs, "UIScale", 104, nil, nil)).toEqual(100)
        expect(RewardsLogic.validateSetting(defs, "UIScale", 50, nil, nil)).toEqual(80)
        expect(RewardsLogic.validateSetting(defs, "CameraShake", nil, "Low", nil)).toEqual("Low")
        expect(RewardsLogic.validateSetting(defs, "CameraShake", nil, "Max", nil)).toEqual(nil)
        expect(RewardsLogic.validateSetting(defs, "DamageNumbers", nil, nil, false)).toEqual(false)
        expect(RewardsLogic.validateSetting(defs, "Hack", 1, nil, nil)).toEqual(nil)
        expect(RewardsLogic.settingValue(defs, {}, "SlowMoOnGateSmash")).toEqual(true)
        expect(RewardsLogic.settingValue(defs, { Music = 10 }, "Music")).toEqual(10)
    end,
}
