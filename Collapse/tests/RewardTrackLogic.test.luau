--!strict
local RewardTrackDatabase = require("../src/shared/data/RewardTrackDatabase")
local RewardTrackLogic = require("../src/shared/util/RewardTrackLogic")

return {
    ["12 slots, last is Mythic Girafa Celeste"] = function(expect)
        local slots = RewardTrackDatabase.slots()
        expect(#slots).toEqual(12)
        local last = slots[12]
        expect(last.rewardType).toEqual("hero")
        expect(last.heroId).toEqual("Girafa Celeste")
        expect(last.heroRarity).toEqual("Mythic")
        expect(last.offsetMin).toEqual(120)
    end,

    ["non-money slots are speedPower except the jackpot hero"] = function(expect)
        local speedCount = 0
        for i, slot in RewardTrackDatabase.slots() do
            if slot.rewardType == "money" then
                expect((slot.coins or 0) > 0).toEqual(true)
            elseif slot.rewardType == "speedPower" then
                speedCount += 1
                expect((slot.speedPower or 0) > 0).toEqual(true)
                expect(i ~= 12).toEqual(true)
            else
                expect(slot.rewardType).toEqual("hero")
                expect(i).toEqual(12)
            end
        end
        expect(speedCount).toEqual(4)
    end,

    ["buildItems copies speed and hero fields"] = function(expect)
        local items = RewardTrackLogic.buildItems(1000)
        expect(items[3].rewardType).toEqual("speedPower")
        expect(items[3].speedPower).toEqual(250)
        expect(items[12].heroId).toEqual("Girafa Celeste")
        expect(items[12].unlockAt).toEqual(1000 + 120 * 60)
    end,
}
