--!strict
-- Pure: which pen heroes earn + total $/s (money ×2 applied outside or via mult).

local PenUpgradeLogic
if script and script.Parent then
    PenUpgradeLogic = require(script.Parent.PenUpgradeLogic)
else
    PenUpgradeLogic = require("./PenUpgradeLogic")
end

export type Earner = {
    incomePerSec: number,
}

local PenIncomeLogic = {}

--- Highest rates first; ties keep input order.
function PenIncomeLogic.sortByIncome(earners: { Earner }): { Earner }
    local copy = table.clone(earners)
    table.sort(copy, function(a, b)
        return a.incomePerSec > b.incomePerSec
    end)
    return copy
end

--- Sum of the best `activeSlots(penLevel)` earners.
function PenIncomeLogic.totalIncomePerSec(earners: { Earner }, penLevel: number): number
    local cap = PenUpgradeLogic.activeSlots(penLevel)
    local sorted = PenIncomeLogic.sortByIncome(earners)
    local sum = 0
    for i = 1, math.min(cap, #sorted) do
        sum += math.max(0, sorted[i].incomePerSec)
    end
    return sum
end

function PenIncomeLogic.coinsForElapsed(
    incomePerSec: number,
    elapsedSec: number,
    cashMult: number
): number
    local rate = math.max(0, incomePerSec) * math.max(0, cashMult)
    local elapsed = math.max(0, elapsedSec)
    if rate <= 0 or elapsed <= 0 then
        return 0
    end
    return math.max(0, math.floor(rate * elapsed + 0.5))
end

return PenIncomeLogic
