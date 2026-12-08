--!strict
-- Player profile for Collapse (+ legacy AnimeTycoon fields kept for reconcile).

local ContainerTypes
local Constants
local SlotMap
if script and script.Parent then
    ContainerTypes = require(script.Parent.Container)
    Constants = require(script.Parent.Parent.data.Constants)
    SlotMap = require(script.Parent.Parent.util.SlotMap)
else
    ContainerTypes = require("./Container")
    Constants = require("../data/Constants")
    SlotMap = require("../util/SlotMap")
end

export type ContainerInstance = ContainerTypes.ContainerInstance
export type StandOffer = ContainerTypes.StandOffer
export type UpgradeLevels = { [string]: number }
--- String-keyed map ("1".."30") — DataStore-safe (no sparse numeric arrays).
export type SlotTable = { [string]: ContainerInstance }

export type ActiveSellBox = {
    coins: number,
    depositCount: number,
}

export type SellCrate = {
    uid: string,
    coins: number,
    depositCount: number,
}

export type PlayerData = {
    coins: number,
    rebirths: number,
    upgrades: UpgradeLevels,
    slots: SlotTable,
    inventory: { ContainerInstance },
    handUid: string?,
    offers: { StandOffer },
    offersGeneratedAt: number,
    firstSessionComplete: boolean,
    tutorialCompleted: boolean,
    firstContainerBought: boolean,
    --- True after the player has planted at least one egg on EggPlace.
    firstEggPlanted: boolean,
    activeSellBox: ActiveSellBox,
    sellCrates: { SellCrate },
    indexFound: { string },
    boostOfferSeenAt: number,
    --- Money ×2 GamePass.
    ownsMoneyX2: boolean,
    --- Egg Grow ×2 GamePass.
    ownsGrowX2: boolean,
    --- Permanent 2× treadmill +N/step (3 R$ GamePass).
    ownsSpeedDouble: boolean,
    lastSeenAt: number,
    pendingOfflineCoins: number,
    --- Collapse progression
    speedPower: number,
    treadmillLevel: number,
    penLevel: number,
    rewardTrackStartedAt: number,
    rewardClaimed: { string },
}

local function emptySlots(): SlotTable
    return SlotMap.empty()
end

local TEMPLATE: PlayerData = {
    coins = Constants.START_COINS,
    rebirths = 0,
    upgrades = {},
    slots = emptySlots(),
    inventory = {},
    handUid = nil,
    offers = {},
    offersGeneratedAt = 0,
    firstSessionComplete = false,
    tutorialCompleted = false,
    firstContainerBought = false,
    firstEggPlanted = false,
    activeSellBox = { coins = 0, depositCount = 0 },
    sellCrates = {},
    indexFound = {},
    boostOfferSeenAt = 0,
    ownsMoneyX2 = false,
    ownsGrowX2 = false,
    ownsSpeedDouble = false,
    lastSeenAt = 0,
    pendingOfflineCoins = 0,
    speedPower = 0,
    treadmillLevel = 1,
    penLevel = 0,
    rewardTrackStartedAt = 0,
    rewardClaimed = {},
}

return {
    TEMPLATE = TEMPLATE,
    emptySlots = emptySlots,
}
