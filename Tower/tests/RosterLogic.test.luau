--!strict
local RosterLogic = require("../src/shared/util/RosterLogic")
local buildHudPayload = require("../src/shared/util/buildHudPayload")

local function newData(): any
    return {
        version = 1,
        coins = 0,
        trainingLevel = 0,
        highestFloor = 0,
        fighters = {},
        nextUid = 1,
        bestTeam = true,
        team = {},
        pedestalCount = 6,
        pedestals = {},
        onboarding = {},
    }
end

return {
    ["add fighter assigns increasing uids"] = function(expect)
        local d = newData()
        expect(RosterLogic.addFighter(d, "kenta", 1, "normal", true)).toEqual(1)
        expect(RosterLogic.addFighter(d, "momo", 1, "normal")).toEqual(2)
        expect(#d.fighters).toEqual(2)
        expect(d.fighters[1].starter).toBe(true)
    end,
    ["inventory is capped"] = function(expect)
        local d = newData()
        for _ = 1, 60 do
            RosterLogic.addFighter(d, "kenta", 1, "normal")
        end
        expect(RosterLogic.addFighter(d, "kenta", 1, "normal")).toBe(nil)
    end,
    ["place best fills a slot with the strongest unplaced fighter"] = function(expect)
        local d = newData()
        RosterLogic.addFighter(d, "kenta", 1, "normal")
        RosterLogic.addFighter(d, "kenta", 3, "normal")
        expect(RosterLogic.placeBest(d, 2)).toEqual(2)
        expect(RosterLogic.placeBest(d, 1)).toEqual(1)
        expect(RosterLogic.placeBest(d, 3)).toBe(nil) -- nobody left
        expect(RosterLogic.slotOf(d, 2)).toEqual(2)
        expect(RosterLogic.incomePerSec(d)).toBeCloseTo((18 + 18 * 1.69) * 0.02)
    end,
    ["occupied or locked slot rejects placement"] = function(expect)
        local d = newData()
        RosterLogic.addFighter(d, "kenta", 1, "normal")
        RosterLogic.addFighter(d, "kenta", 1, "normal")
        RosterLogic.placeBest(d, 1)
        expect(RosterLogic.placeBest(d, 1)).toBe(nil)
        expect(RosterLogic.placeBest(d, 7)).toBe(nil)
        expect(RosterLogic.clearSlot(d, 1)).toBe(true)
        expect(RosterLogic.clearSlot(d, 1)).toBe(false)
    end,
    ["hud payload projects team and pedestals"] = function(expect)
        local d = newData()
        d.coins = 12
        RosterLogic.addFighter(d, "momo", 1, "normal", true)
        RosterLogic.placeBest(d, 1)
        d.onboarding.starterPicked = true
        local hud = buildHudPayload.fromPlayerData(d)
        expect(hud.coins).toEqual(12)
        expect(hud.teamPower).toEqual(35)
        expect(hud.teamSlots).toEqual(3)
        expect(hud.trainCost).toEqual(30)
        expect(hud.pedestalCost).toEqual(150)
        expect(hud.onboardingStep).toEqual(2)
        expect(hud.fighters[1].pedestal).toEqual(1)
        expect(hud.fighters[1].inTeam).toBe(true)
        expect(hud.incomePerSec).toBeCloseTo(0.7)
    end,
}
