--!strict
local ZoneBannerLogic = require("../src/shared/util/ZoneBannerLogic")

return {
    ["first dwell announces"] = function(expect)
        local s = ZoneBannerLogic.initial()
        local fire: number?
        s, fire = ZoneBannerLogic.step(s, 2, 0, 0.2)
        expect(fire == nil).toEqual(true)
        s, fire = ZoneBannerLogic.step(s, 2, 0.25, 0.2)
        expect(fire).toEqual(2)
        expect(s.announced).toEqual(2)
    end,

    ["same zone does not re-fire"] = function(expect)
        local s = ZoneBannerLogic.initial()
        local fire: number?
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        expect(fire).toEqual(1)
        s, fire = ZoneBannerLogic.step(s, 1, 1, 0)
        expect(fire == nil).toEqual(true)
    end,

    ["leave then re-enter announces again"] = function(expect)
        local s = ZoneBannerLogic.initial()
        local fire: number?
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        s, fire = ZoneBannerLogic.step(s, nil, 1, 0)
        expect(s.announced == nil).toEqual(true)
        s, fire = ZoneBannerLogic.step(s, 1, 2, 0)
        s, fire = ZoneBannerLogic.step(s, 1, 2, 0)
        expect(fire).toEqual(1)
    end,

    ["zone switch after hold"] = function(expect)
        local s = ZoneBannerLogic.initial()
        local fire: number?
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        s, fire = ZoneBannerLogic.step(s, 1, 0, 0)
        s, fire = ZoneBannerLogic.step(s, 3, 1, 0.2)
        expect(fire == nil).toEqual(true)
        s, fire = ZoneBannerLogic.step(s, 3, 1.25, 0.2)
        expect(fire).toEqual(3)
    end,
}
