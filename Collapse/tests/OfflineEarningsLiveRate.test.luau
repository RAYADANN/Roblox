--!strict
local OfflineEarningsLogic = require("@shared/util/OfflineEarningsLogic")

return {
    ["computeFromLiveRate applies 0.15 and 2h cap"] = function(expect)
        -- under min (60s) → 0
        expect(OfflineEarningsLogic.computeFromLiveRate(1000, 30)).toEqual(0)
        -- 1000/s live → 150/s offline; 120s → 18_000
        expect(OfflineEarningsLogic.computeFromLiveRate(1000, 120)).toEqual(18_000)
        -- 3h capped at 2h: 150/s * 7200 = 1_080_000
        expect(OfflineEarningsLogic.computeFromLiveRate(1000, 3 * 3600)).toEqual(1_080_000)
    end,
}
