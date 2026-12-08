--!strict
-- Player profile schema (GDD 13.4). The single source of truth for saved data.
-- Fighter power is not stored: it is derived from fighterId, floor and mutation.

local BalanceConfig = if script and script.Parent
    then require(script.Parent.Parent.data.BalanceConfig)
    else require("../data/BalanceConfig")

export type MutationId = BalanceConfig.MutationId

export type FighterRecord = {
    uid: number,
    fighterId: string,
    floor: number,
    mutation: MutationId,
    starter: boolean?,
}

export type PlayerData = {
    version: number,
    coins: number,
    trainingLevel: number,
    highestFloor: number,
    fighters: { FighterRecord },
    nextUid: number,
    bestTeam: boolean,
    team: { number },
    pedestalCount: number,
    -- pedestals[slot] = fighter uid, 0 = empty
    pedestals: { number },
    onboarding: { [string]: boolean },
}

local VERSION = 1

local TEMPLATE: PlayerData = {
    version = VERSION,
    coins = 0,
    trainingLevel = 0,
    highestFloor = 0,
    fighters = {},
    nextUid = 1,
    bestTeam = true,
    team = {},
    pedestalCount = BalanceConfig.PEDESTALS_START,
    pedestals = {},
    onboarding = {},
}

return {
    VERSION = VERSION,
    TEMPLATE = TEMPLATE,
}
