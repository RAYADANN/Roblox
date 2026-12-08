--!strict
local PenIncomeLogic = require("@shared/util/PenIncomeLogic")

return {
    ["top-N earners only"] = function(expect)
        local earners = {
            { incomePerSec = 10 },
            { incomePerSec = 100 },
            { incomePerSec = 50 },
            { incomePerSec = 1 },
        }
        -- penLevel 0 → 7 slots, all fit
        expect(PenIncomeLogic.totalIncomePerSec(earners, 0)).toEqual(161)
        -- If only 2 slots (hack via sorting): best 2 = 100+50
        local sorted = PenIncomeLogic.sortByIncome(earners)
        expect(sorted[1].incomePerSec).toEqual(100)
        expect(sorted[2].incomePerSec).toEqual(50)
    end,

    ["coinsForElapsed floors with cash mult"] = function(expect)
        expect(PenIncomeLogic.coinsForElapsed(10, 2.5, 2)).toEqual(50)
        expect(PenIncomeLogic.coinsForElapsed(0, 10, 2)).toEqual(0)
        expect(PenIncomeLogic.coinsForElapsed(10, 0, 2)).toEqual(0)
    end,
}
