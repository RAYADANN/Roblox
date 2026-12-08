--!strict
local BaseClaimLogic = require("../src/shared/util/BaseClaimLogic")

return {
    ["picks first free plot"] = function(expect)
        local plots = {
            { name = "Base1", ownerUserId = 10 },
            { name = "Base2", ownerUserId = nil },
            { name = "Base3", ownerUserId = nil },
        }
        expect(BaseClaimLogic.pickPlot(plots, 99)).toEqual("Base2")
    end,

    ["returns already-owned plot"] = function(expect)
        local plots = {
            { name = "Base1", ownerUserId = 5 },
            { name = "Base2", ownerUserId = nil },
        }
        expect(BaseClaimLogic.pickPlot(plots, 5)).toEqual("Base1")
    end,

    ["nil when full"] = function(expect)
        local plots = {
            { name = "Base1", ownerUserId = 1 },
            { name = "Base2", ownerUserId = 2 },
        }
        expect(BaseClaimLogic.pickPlot(plots, 3)).toEqual(nil)
    end,

    ["release finds owner plot"] = function(expect)
        local plots = {
            { name = "Base1", ownerUserId = 7 },
            { name = "Base2", ownerUserId = 8 },
        }
        expect(BaseClaimLogic.releasePlot(plots, 8)).toEqual("Base2")
        expect(BaseClaimLogic.releasePlot(plots, 9)).toEqual(nil)
    end,
}
