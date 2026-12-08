--!strict
-- Per-zone balance: biome identity + recommended Speed Power (soft hint).
-- CollapseSpeed is derived from that power — see ZoneLogic.collapseSpeedFromPower.
-- Steal is never blocked — low power just makes the chase harder.
-- Floor/wall RGB is applied in Studio (and can be re-synced from these triples).

export type ZoneBalance = {
    Name: string,
    RecommendedSpeedPower: number,
    -- 0–255 triples (Color3 breaks Lune tests).
    FloorRgb: { number },
    WallRgb: { number },
}

local ZoneConfig = {
    -- 2h F2P: Inferno comfortable, Void first tries hard (not SAE 170K/2.5M gates).
    Zones = {
        [1] = {
            Name = "Meadow",
            RecommendedSpeedPower = 300,
            FloorRgb = { 70, 175, 95 },
            WallRgb = { 52, 138, 74 },
        },
        [2] = {
            Name = "Frost",
            RecommendedSpeedPower = 800, -- SAE Lake ~900
            FloorRgb = { 175, 220, 245 },
            WallRgb = { 130, 185, 225 },
        },
        [3] = {
            Name = "Canyon",
            RecommendedSpeedPower = 5_200, -- Desert lite (SAE 10K)
            FloorRgb = { 210, 140, 85 },
            WallRgb = { 165, 100, 58 },
        },
        [4] = {
            Name = "Inferno",
            RecommendedSpeedPower = 28_000, -- Snow lite (SAE 170K)
            FloorRgb = { 145, 42, 42 },
            WallRgb = { 95, 28, 28 },
        },
        [5] = {
            Name = "Void",
            RecommendedSpeedPower = 160_000, -- post-Snow / early Abyss
            FloorRgb = { 88, 42, 145 },
            WallRgb = { 48, 22, 88 },
        },
    } :: { [number]: ZoneBalance },

    DefaultRecommendedSpeedPower = 0,
    DefaultName = "Zone",

    ApproachRgb = { 180, 180, 190 },

    -- Front studs/s = walkSpeed(RecommendedSpeedPower) * this ratio.
    FrontToRecommendedWalkRatio = 1.1,
}

return ZoneConfig
