--!strict

export type RewardKind = "money" | "speedPower" | "hero"

export type RewardItem = {
    id: string,
    kind: RewardKind,
    valueText: string,
    --- unix time (GetServerTimeNow / os.time), когда открывается
    unlockAt: number,
    icon: string?,
    claimed: boolean?,
    rewardType: "money" | "speedPower" | "hero"?,
    coins: number?,
    speedPower: number?,
    heroId: string?,
    heroRarity: string?,
}

return {}
