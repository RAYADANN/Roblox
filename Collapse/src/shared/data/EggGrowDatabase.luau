--!strict
-- Planted egg grow times (seconds) by zone × rarity — SAE Forest→Abyss mapped to zones 1–5.
-- Common path stays short; high rarities can take minutes–hours like SAE.

export type RarityGrowMap = { [string]: number }

--[[
  Sources: community SAE zone pet cards (SecretBlox / wiki, Oct 2026).
  Collapse zones: 1 Meadow≈Forest, 2 Frost≈Lake, 3 Canyon≈Desert,
  4 Inferno≈Snow, 5 Void≈Abyss Ocean.
]]
local BY_ZONE: { [number]: RarityGrowMap } = {
    [1] = {
        Common = 12,
        Uncommon = 25,
        Rare = 45,
        Epic = 105, -- ~1m45
        Legendary = 300, -- 5m
        Mythic = 300,
        Celestial = 300,
        Secret = 300,
        Prismatic = 300,
    },
    [2] = {
        Common = 17,
        Uncommon = 30,
        Rare = 50,
        Epic = 105,
        Legendary = 300,
        Mythic = 300,
        Celestial = 1_500, -- 25m (Cosmic-tier lake)
        Secret = 1_500,
        Prismatic = 1_500,
    },
    [3] = {
        Common = 20,
        Uncommon = 30,
        Rare = 45,
        Epic = 75,
        Legendary = 150, -- 2m30
        Mythic = 270, -- ~4m30 avg mythical
        Celestial = 1_800, -- 30m
        Secret = 1_800,
        Prismatic = 1_800,
    },
    [4] = {
        Common = 45,
        Uncommon = 45,
        Rare = 45,
        Epic = 60,
        Legendary = 120,
        Mythic = 270, -- ~4m30
        Celestial = 900, -- 15m cosmic
        Secret = 6_300, -- 1h45
        Prismatic = 14_400, -- 4h eternal-ish
    },
    [5] = {
        Common = 75,
        Uncommon = 75,
        Rare = 75, -- ~1m15
        Epic = 120,
        Legendary = 240,
        Mythic = 360, -- 6m
        Celestial = 600, -- 10m cosmic-ish
        Secret = 8_100, -- 2h15
        Prismatic = 19_800, -- 5h30 eternal
    },
}

local FALLBACK_SEC = 45

local EggGrowDatabase = {
    FallbackSec = FALLBACK_SEC,
}

function EggGrowDatabase.zones(): { [number]: RarityGrowMap }
    return BY_ZONE
end

function EggGrowDatabase.durationSec(zoneIndex: number, rarity: string): number
    local zone = math.clamp(math.floor(zoneIndex), 1, 5)
    local map = BY_ZONE[zone]
    if not map then
        return FALLBACK_SEC
    end
    local sec = map[rarity]
    if typeof(sec) == "number" and sec > 0 then
        return sec
    end
    return FALLBACK_SEC
end

return EggGrowDatabase
