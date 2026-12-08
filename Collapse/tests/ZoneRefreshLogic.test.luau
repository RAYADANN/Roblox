--!strict
local ZoneRefreshLogic = require("../src/shared/util/ZoneRefreshLogic")

return {
    ["endsAt adds refresh window"] = function(expect)
        expect(ZoneRefreshLogic.endsAt(1000, 300)).toEqual(1300)
        expect(ZoneRefreshLogic.endsAt(0, 300)).toEqual(0)
    end,

    ["remainingSec clamps at zero"] = function(expect)
        expect(ZoneRefreshLogic.remainingSec(1300, 1000)).toEqual(300)
        expect(ZoneRefreshLogic.remainingSec(1300, 1400)).toEqual(0)
    end,

    ["formatCountdown MM:SS under one hour"] = function(expect)
        expect(ZoneRefreshLogic.formatCountdown(300)).toEqual("05:00")
        expect(ZoneRefreshLogic.formatCountdown(65)).toEqual("01:05")
        expect(ZoneRefreshLogic.formatCountdown(0)).toEqual("00:00")
    end,

    ["formatCountdown HH:MM:SS over one hour"] = function(expect)
        expect(ZoneRefreshLogic.formatCountdown(3661)).toEqual("01:01:01")
    end,

    ["isExpired"] = function(expect)
        expect(ZoneRefreshLogic.isExpired(100, 100)).toEqual(true)
        expect(ZoneRefreshLogic.isExpired(100, 99)).toEqual(false)
        expect(ZoneRefreshLogic.isExpired(0, 99)).toEqual(false)
    end,
}
