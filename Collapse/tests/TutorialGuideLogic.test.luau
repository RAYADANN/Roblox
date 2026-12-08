--!strict
local TutorialGuideLogic = require("../src/shared/util/TutorialGuideLogic")

return {
    ["nearestIndex picks closest"] = function(expect)
        local idx = TutorialGuideLogic.nearestIndex(0, 0, 0, {
            { id = "a", x = 10, y = 0, z = 0 },
            { id = "b", x = 3, y = 0, z = 0 },
            { id = "c", x = 8, y = 0, z = 0 },
        })
        expect(idx).toEqual(2)
    end,

    ["nearestIndex empty"] = function(expect)
        expect(TutorialGuideLogic.nearestIndex(0, 0, 0, {})).toEqual(nil)
    end,

    ["isNear respects radius"] = function(expect)
        expect(TutorialGuideLogic.isNear(0, 0, 0, 5, 0, 0, 14)).toEqual(true)
        expect(TutorialGuideLogic.isNear(0, 0, 0, 20, 0, 0, 14)).toEqual(false)
    end,
}
