--!strict
local TutorialLogic = require("../src/shared/util/TutorialLogic")

local ALL = {
    starterPicked = true,
    firstFloorEntered = true,
    firstUltimate = true,
    firstRecruit = true,
    firstPlaced = true,
    firstTraining = true,
}

return {
    ["resolveStep: starts on the first flag"] = function(expect)
        expect(TutorialLogic.resolveStep({})).toEqual(1)
    end,
    ["resolveStep: first flag advances to the second step"] = function(expect)
        expect(TutorialLogic.resolveStep({ starterPicked = true })).toEqual(2)
    end,
    ["resolveStep: all flags finish"] = function(expect)
        expect(TutorialLogic.resolveStep(ALL)).toEqual(0)
    end,
    ["advance: does not move backwards"] = function(expect)
        expect(TutorialLogic.advance(2, {})).toEqual(2)
    end,
    ["advanceOne: one satisfied step"] = function(expect)
        expect(TutorialLogic.advanceOne(1, { starterPicked = true })).toEqual(2)
        expect(TutorialLogic.advanceOne(6, ALL)).toEqual(0)
    end,
    ["getStep: GDD 7 has six steps"] = function(expect)
        expect(TutorialLogic.stepCount()).toEqual(6)
        local first = TutorialLogic.getStep(1)
        expect(if first then first.flag else "").toEqual("starterPicked")
    end,
    ["hints stay within six words"] = function(expect)
        for _, step in TutorialLogic.STEPS do
            local words = #string.split(step.hint, " ")
            expect(words <= 6).toBe(true)
        end
    end,
}
