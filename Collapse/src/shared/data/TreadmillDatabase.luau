--!strict
-- Treadmill upgrade ladder — one tier per Workspace model (15).
-- Factors = SAE +N/step display when BasePowerPerTick = 1.

export type TreadmillTier = {
    level: number,
    id: string,
    --- Exact Workspace model name (TreadmillTheme_Variant).
    modelName: string,
    --- +N Speed Power per step (billboard / grant).
    factor: number,
    displayName: string,
    --- Coins to buy this tier (0 = starter owned).
    coinCost: number,
    --- Robux DevProduct price to skip this upgrade from previous tier.
    robuxSkip: number,
}

--[[
	Order: Example → Diamond → Shadow → Candy → Admin.
	Costs / +N match Steal an Egg ladder (extended to 15 skins).
]]
local Tiers: { TreadmillTier } = {
    {
        level = 1,
        id = "example_cherry",
        modelName = "TreadmillExample_Cherry",
        factor = 2,
        displayName = "Treadmill",
        coinCost = 0,
        robuxSkip = 0,
    },
    {
        level = 2,
        id = "example_ebony",
        modelName = "TreadmillExample_Ebony",
        factor = 5,
        displayName = "Treadmill Ebony",
        coinCost = 15_000,
        robuxSkip = 9,
    },
    {
        level = 3,
        id = "example_oak",
        modelName = "TreadmillExample_Oak",
        factor = 12,
        displayName = "Sci-Fi Treadmill",
        coinCost = 250_000,
        robuxSkip = 19,
    },
    {
        level = 4,
        id = "diamond_amethyst",
        modelName = "TreadmillDiamond_Amethyst",
        factor = 30,
        displayName = "Amethyst Treadmill",
        coinCost = 5_000_000,
        robuxSkip = 39,
    },
    {
        level = 5,
        id = "diamond_ice",
        modelName = "TreadmillDiamond_Ice",
        factor = 80,
        displayName = "Flame Treadmill",
        coinCost = 120_000_000,
        robuxSkip = 79,
    },
    {
        level = 6,
        id = "diamond_prism",
        modelName = "TreadmillDiamond_Prism",
        factor = 100,
        displayName = "Prism Treadmill",
        coinCost = 3_000_000_000,
        robuxSkip = 149,
    },
    {
        level = 7,
        id = "shadow_cyan",
        modelName = "TreadmillShadow_Cyan",
        factor = 200,
        displayName = "Celebrity Treadmill",
        coinCost = 75_000_000_000,
        robuxSkip = 249,
    },
    {
        level = 8,
        id = "shadow_lime",
        modelName = "TreadmillShadow_Lime",
        factor = 500,
        displayName = "Lime Treadmill",
        coinCost = 3_000_000_000_000,
        robuxSkip = 399,
    },
    {
        level = 9,
        id = "shadow_red",
        modelName = "TreadmillShadow_Red",
        factor = 1_000,
        displayName = "Golden Treadmill",
        coinCost = 50_000_000_000_000,
        robuxSkip = 799,
    },
    {
        level = 10,
        id = "candy_bubblegum",
        modelName = "TreadmillCandy_Bubblegum",
        factor = 2_000,
        displayName = "Freeze Treadmill",
        coinCost = 1e15,
        robuxSkip = 1_299,
    },
    {
        level = 11,
        id = "candy_grape",
        modelName = "TreadmillCandy_Grape",
        factor = 3_000,
        displayName = "Grape Treadmill",
        coinCost = 15e15,
        robuxSkip = 1_999,
    },
    {
        level = 12,
        id = "candy_mint",
        modelName = "TreadmillCandy_Mint",
        factor = 5_000,
        displayName = "Lucky Block Treadmill",
        coinCost = 50e15,
        robuxSkip = 1_999,
    },
    {
        level = 13,
        id = "admin_cobalt",
        modelName = "TreadmillAdmin_Cobalt",
        factor = 8_000,
        displayName = "Hacker Treadmill",
        coinCost = 200e15,
        robuxSkip = 1_999,
    },
    {
        level = 14,
        id = "admin_emerald",
        modelName = "TreadmillAdmin_Emerald",
        factor = 12_000,
        displayName = "Demonic Treadmill",
        coinCost = 800e15,
        robuxSkip = 1_999,
    },
    {
        level = 15,
        id = "admin_magenta",
        modelName = "TreadmillAdmin_Magenta",
        factor = 20_000,
        displayName = "Angelic Treadmill",
        coinCost = 3e18,
        robuxSkip = 1_999,
    },
}

local TreadmillDatabase = {
    Tiers = Tiers,
}

local byLevel: { [number]: TreadmillTier } = {}
local byModelName: { [string]: TreadmillTier } = {}
for _, tier in Tiers do
    byLevel[tier.level] = tier
    byModelName[tier.modelName] = tier
end

function TreadmillDatabase.tierCount(): number
    return #Tiers
end

function TreadmillDatabase.getByLevel(level: number): TreadmillTier?
    return byLevel[level]
end

function TreadmillDatabase.getByModelName(modelName: string): TreadmillTier?
    return byModelName[modelName]
end

function TreadmillDatabase.resolveForModelName(name: string): TreadmillTier?
    return byModelName[name]
end

--- Cost to buy `level` (must own level-1). Nil if starter or missing.
function TreadmillDatabase.coinCostForLevel(level: number): number?
    local tier = byLevel[level]
    if not tier or tier.coinCost <= 0 then
        return nil
    end
    return tier.coinCost
end

function TreadmillDatabase.robuxSkipForLevel(level: number): number?
    local tier = byLevel[level]
    if not tier or tier.robuxSkip <= 0 then
        return nil
    end
    return tier.robuxSkip
end

return TreadmillDatabase
