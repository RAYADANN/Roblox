--!strict
local PenRosterLogic = require("../src/shared/util/PenRosterLogic")

local function earner(uid: string, income: number): PenRosterLogic.Earner
    return { uid = uid, incomePerSec = income }
end

return {
    ["sort: higher $/s first"] = function(expect)
        local ranked = PenRosterLogic.sortByIncomeDesc({
            earner("a", 10),
            earner("b", 50),
            earner("c", 20),
        })
        expect(ranked[1].uid).toEqual("b")
        expect(ranked[2].uid).toEqual("c")
        expect(ranked[3].uid).toEqual("a")
    end,

    ["sort: equal $/s breaks ties by uid"] = function(expect)
        local ranked = PenRosterLogic.sortByIncomeDesc({
            earner("zeta", 5),
            earner("alpha", 5),
        })
        expect(ranked[1].uid).toEqual("alpha")
        expect(ranked[2].uid).toEqual("zeta")
    end,

    ["equip best: empty bag does nothing"] = function(expect)
        local plan = PenRosterLogic.planEquipBest({ earner("pen1", 10) }, {}, 3)
        expect(#plan.toEquip).toEqual(0)
        expect(#plan.toUnequip).toEqual(0)
    end,

    ["equip best: bag fills empty pen slot"] = function(expect)
        local plan = PenRosterLogic.planEquipBest({ earner("pen1", 10) }, { earner("bag1", 8) }, 2)
        expect(#plan.toEquip).toEqual(1)
        expect(plan.toEquip[1]).toEqual("bag1")
        expect(#plan.toUnequip).toEqual(0)
    end,

    ["equip best: bag winner replaces worst pen"] = function(expect)
        local plan = PenRosterLogic.planEquipBest(
            { earner("weak", 5), earner("strong", 100) },
            { earner("better", 50) },
            2
        )
        expect(#plan.toEquip).toEqual(1)
        expect(plan.toEquip[1]).toEqual("better")
        expect(#plan.toUnequip).toEqual(1)
        expect(plan.toUnequip[1]).toEqual("weak")
    end,

    ["equip best: worse bag stays packed"] = function(expect)
        local plan = PenRosterLogic.planEquipBest(
            { earner("a", 80), earner("b", 70) },
            { earner("c", 10) },
            2
        )
        expect(#plan.toEquip).toEqual(0)
        expect(#plan.toUnequip).toEqual(0)
    end,
}
