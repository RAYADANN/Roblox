--!strict
-- Timed Rewards track: 12 slots, cumulative minutes from track start.

export type RewardType = "money" | "speedPower" | "hero"

export type SlotDef = {
    id: string,
    --- Minutes from trackStartedAt.
    offsetMin: number,
    rewardType: RewardType,
    --- Soft currency when rewardType == money.
    coins: number?,
    --- Speed Power grant when rewardType == speedPower.
    speedPower: number?,
    --- Brainrot name (HeroModel / roster id) when rewardType == hero.
    heroId: string?,
    heroRarity: string?,
    --- Card chrome: money | speedPower | hero.
    kind: string,
}

--[[
  Tuned to SAE-scale 2h economy (~minutes of then-current income / Speed slice).
  Offsets: 0 / 5 / 10 / 15 / 25 / 35 / 45 / 60 / 75 / 90 / 105 / 120.
]]
local SLOTS: { SlotDef } = {
    {
        id = "r1",
        offsetMin = 0,
        rewardType = "money",
        coins = 2_500,
        kind = "money",
    },
    {
        id = "r2",
        offsetMin = 5,
        rewardType = "money",
        coins = 15_000,
        kind = "money",
    },
    {
        id = "r3",
        offsetMin = 10,
        rewardType = "speedPower",
        speedPower = 250,
        kind = "speedPower",
    },
    {
        id = "r4",
        offsetMin = 15,
        rewardType = "money",
        coins = 80_000,
        kind = "money",
    },
    {
        id = "r5",
        offsetMin = 25,
        rewardType = "money",
        coins = 400_000,
        kind = "money",
    },
    {
        id = "r6",
        offsetMin = 35,
        rewardType = "speedPower",
        speedPower = 2_000,
        kind = "speedPower",
    },
    {
        id = "r7",
        offsetMin = 45,
        rewardType = "money",
        coins = 5_000_000,
        kind = "money",
    },
    {
        id = "r8",
        offsetMin = 60,
        rewardType = "money",
        coins = 25_000_000,
        kind = "money",
    },
    {
        id = "r9",
        offsetMin = 75,
        rewardType = "money",
        coins = 120_000_000,
        kind = "money",
    },
    {
        id = "r10",
        offsetMin = 90,
        rewardType = "speedPower",
        speedPower = 15_000,
        kind = "speedPower",
    },
    {
        id = "r11",
        offsetMin = 105,
        rewardType = "speedPower",
        speedPower = 40_000,
        kind = "speedPower",
    },
    {
        id = "r12",
        offsetMin = 120,
        rewardType = "hero",
        heroId = "Girafa Celeste",
        heroRarity = "Mythic",
        kind = "hero",
    },
}

local RewardTrackDatabase = {}

function RewardTrackDatabase.slots(): { SlotDef }
    return SLOTS
end

function RewardTrackDatabase.skipRobuxPrice(): number
    local ProductIds = if script and script.Parent
        then require(script.Parent.ProductIds)
        else require("./ProductIds")
    local price = (ProductIds :: any).SkipAllRewardsRobuxPrice
    return if typeof(price) == "number" then price else 119
end

--- Max timer offset (minutes) — used by Skip All to unlock the full track.
function RewardTrackDatabase.maxOffsetMin(): number
    local maxMin = 0
    for _, slot in SLOTS do
        if slot.offsetMin > maxMin then
            maxMin = slot.offsetMin
        end
    end
    return maxMin
end

return RewardTrackDatabase
