--!strict
local BalanceConfig = require("../src/shared/data/BalanceConfig")
local FightLogic = require("../src/shared/util/FightLogic")

local function half(): number
    return 0.5
end

return {
    ["schedule fits the fight"] = function(expect)
        for size = 1, 5 do
            local times = FightLogic.schedule(size, half)
            expect(#times).toEqual(size)
            for _, t in times do
                expect(FightLogic.autoAt(t) <= BalanceConfig.FIGHT_DURATION_SEC).toBe(true)
                expect(t >= BalanceConfig.ULT_FIRST_READY_SEC).toBe(true)
            end
        end
    end,
    ["judge windows"] = function(expect)
        local ring = BalanceConfig.ULT_RING_SEC
        expect(FightLogic.judge(10, 10 + ring * 0.1)).toBe(nil)
        expect(FightLogic.judge(10, 10 + ring * 0.6)).toEqual("good")
        expect(FightLogic.judge(10, 10 + ring * 0.95)).toEqual("perfect")
        expect(FightLogic.judge(10, 10 + ring * 1.5)).toEqual("good")
        expect(FightLogic.judge(10, 10 + BalanceConfig.ULT_AUTO_SEC + 0.1)).toBe(nil)
    end,
    ["ping tolerance widens perfect"] = function(expect)
        local ring = BalanceConfig.ULT_RING_SEC
        local t = 10 + ring * BalanceConfig.PERFECT_FROM - 0.1
        expect(FightLogic.judge(10, t)).toEqual("good")
        expect(FightLogic.judge(10, t, BalanceConfig.PING_TOLERANCE_SEC)).toEqual("perfect")
    end,
    ["timing bonus caps at 30% for any team size"] = function(expect)
        for size = 3, 5 do
            local grades = {}
            for i = 1, size do
                grades[i] = "perfect"
            end
            expect(FightLogic.finalPower(100, grades :: any, size)).toBeCloseTo(130)
        end
        expect(FightLogic.finalPower(100, { "good", "good", "good" }, 3)).toBeCloseTo(115)
        expect(FightLogic.finalPower(100, { "auto", "auto", "auto" }, 3)).toBeCloseTo(100)
    end,
    ["reward kind"] = function(expect)
        expect(FightLogic.rewardKind(0, 1)).toEqual("first_clear")
        expect(FightLogic.rewardKind(5, 3)).toEqual("farm")
        expect(FightLogic.rewardKind(5, 7)).toBe(nil)
    end,
    ["onboarding floors are forced wins"] = function(expect)
        expect(FightLogic.isForcedWin(1, 0)).toBe(true)
        expect(FightLogic.isForcedWin(3, 2)).toBe(true)
        expect(FightLogic.isForcedWin(4, 3)).toBe(false)
        expect(FightLogic.isForcedWin(2, 5)).toBe(false)
    end,
}
