--!strict
-- Pure: timed reward track unlock times + display rows + claim order.

local RewardTimerLogic
local RewardTrackDatabase
if script and script.Parent then
    RewardTimerLogic = require(script.Parent.RewardTimerLogic)
    RewardTrackDatabase = require(script.Parent.Parent.data.RewardTrackDatabase)
else
    RewardTimerLogic = require("./RewardTimerLogic")
    RewardTrackDatabase = require("../data/RewardTrackDatabase")
end

export type TrackItem = {
    id: string,
    index: number,
    kind: string,
    rewardType: string,
    unlockAt: number,
    coins: number?,
    speedPower: number?,
    heroId: string?,
    heroRarity: string?,
}

local RewardTrackLogic = {}

function RewardTrackLogic.offsetSec(offsetMin: number): number
    return math.max(0, math.floor(offsetMin)) * 60
end

function RewardTrackLogic.unlockAt(trackStartedAt: number, offsetMin: number): number
    return math.floor(trackStartedAt) + RewardTrackLogic.offsetSec(offsetMin)
end

function RewardTrackLogic.buildItems(trackStartedAt: number): { TrackItem }
    local list: { TrackItem } = {}
    for i, slot in RewardTrackDatabase.slots() do
        table.insert(list, {
            id = slot.id,
            index = i,
            kind = slot.kind,
            rewardType = slot.rewardType,
            unlockAt = RewardTrackLogic.unlockAt(trackStartedAt, slot.offsetMin),
            coins = slot.coins,
            speedPower = slot.speedPower,
            heroId = slot.heroId,
            heroRarity = slot.heroRarity,
        })
    end
    return list
end

function RewardTrackLogic.getSlot(rewardId: string): RewardTrackDatabase.SlotDef?
    for _, slot in RewardTrackDatabase.slots() do
        if slot.id == rewardId then
            return slot
        end
    end
    return nil
end

--- Sequential: only first unclaimed unlocked slot may be claimed.
function RewardTrackLogic.canClaim(
    rewardId: string,
    trackStartedAt: number,
    claimedIds: { string },
    now: number
): (boolean, string?)
    local claimedSet: { [string]: boolean } = {}
    for _, id in claimedIds do
        claimedSet[id] = true
    end
    local items = RewardTrackLogic.buildItems(trackStartedAt)
    local claimRows = {}
    for _, item in items do
        table.insert(claimRows, {
            claimed = claimedSet[item.id] == true,
            unlockAt = item.unlockAt,
        })
    end
    local idx = RewardTimerLogic.firstClaimableIndex(claimRows, now)
    if idx == nil then
        return false, "nothing_claimable"
    end
    if items[idx].id ~= rewardId then
        return false, "out_of_order"
    end
    return true, nil
end

return RewardTrackLogic
