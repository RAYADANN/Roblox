--!strict
-- Pen (EggPlace) active slots. SAE-style: start 7, sell upgrades toward 18.

export type PenTier = {
    --- Active earners after buying this tier (tier 0 = start).
    level: number,
    activeSlots: number,
    --- Coins to buy this level from the previous. 0 = owned at start.
    coinCost: number,
}

--[[
  Soft launch sells through level 8 (15 slots). Levels 9–11 (16–18) stay for later.
]]
local TIERS: { PenTier } = {
    { level = 0, activeSlots = 7, coinCost = 0 },
    { level = 1, activeSlots = 8, coinCost = 1_000 },
    { level = 2, activeSlots = 9, coinCost = 1_000_000 },
    { level = 3, activeSlots = 10, coinCost = 75_000_000 },
    { level = 4, activeSlots = 11, coinCost = 500_000_000 },
    { level = 5, activeSlots = 12, coinCost = 1_000_000_000 },
    { level = 6, activeSlots = 13, coinCost = 50_000_000_000 },
    { level = 7, activeSlots = 14, coinCost = 500_000_000_000 },
    { level = 8, activeSlots = 15, coinCost = 1_000_000_000_000 },
    { level = 9, activeSlots = 16, coinCost = 25_000_000_000_000 },
    { level = 10, activeSlots = 17, coinCost = 100_000_000_000_000 },
    { level = 11, activeSlots = 18, coinCost = 500_000_000_000_000 },
}

local byLevel: { [number]: PenTier } = {}
for _, tier in TIERS do
    byLevel[tier.level] = tier
end

local PenUpgradeDatabase = {
    --- Highest tier sold in soft launch (15 active).
    SoftLaunchMaxLevel = 8,
}

function PenUpgradeDatabase.tiers(): { PenTier }
    return TIERS
end

function PenUpgradeDatabase.get(level: number): PenTier?
    return byLevel[level]
end

function PenUpgradeDatabase.maxLevel(): number
    return TIERS[#TIERS].level
end

function PenUpgradeDatabase.baseActiveSlots(): number
    return TIERS[1].activeSlots
end

return PenUpgradeDatabase
