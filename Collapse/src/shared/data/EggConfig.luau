--!strict

local EggConfig = {
    -- Max studs from player root to the place hit for PlaceEgg.
    PlaceMaxDistance = 28,
    -- Extra slack when checking the hit lies on EggPlace (studs).
    PlaceBoundsSlack = 1.5,

    -- Fallback if zone/rarity missing — real times live in EggGrowDatabase (SAE).
    GrowDuration = 45,
    --- First egg the player ever plants (FTUE), ignores zone table.
    FirstEggGrowDuration = 5,
    GrowStartScale = 1,
    GrowEndScale = 1.75,

    OpenPromptAction = "Open",
    OpenPromptObject = "Egg",
    OpenPromptHold = 0.35,
    OpenPromptMaxDistance = 12,

    -- Instant finish grow + hatch (DevProduct SkipEggGrow).
    SkipGrowPromptAction = "Skip",
    SkipGrowPromptHold = 0,
    SkipGrowPromptMaxDistance = 12,

    BillboardName = "EggBillboard",
    -- Extra studs above the egg AABB top (Adornee is PrimaryPart, not Model).
    BillboardStudsOffsetY = 1.25,

    -- Tunnel nests refill on a shared server cycle (HUD countdown).
    TunnelRefreshSec = 300,
    -- After timer hits 0: lock zone entrances this long, then rebuild nests.
    ZoneLockDurationSec = 3,

    -- Client-only nest idle: random hop/wobble (not all eggs at once).
    IdleHopMinInterval = 2.2,
    IdleHopMaxInterval = 6.5,
    IdleHopDuration = 0.42,
    IdleHopHeight = 0.32,
    IdleHopTiltDeg = 7,
    -- Skip twitch when farther than this from LocalPlayer (studs).
    IdleHopMaxDistance = 120,

    -- Front carry (chest): egg farther in front so it clears the body/camera.
    CarryRootOffset = Vector3.new(0, 1.15, -3.1),
    CarryArmLiftSec = 0.28,
    -- R15 shoulder Transform (degrees) — arms forward holding the egg.
    CarryRightShoulderDeg = { -95, 15, 40 },
    CarryLeftShoulderDeg = { -95, -15, -40 },
}

return EggConfig
