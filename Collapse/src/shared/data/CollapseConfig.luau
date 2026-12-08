--!strict

local CollapseConfig = {
    -- Collapse front (studs/sec) at CollapseSpeed = 1. WalkSpeed 16 → keep zone1 readable.
    BaseFrontSpeed = 9,
    FallJitter = 0.35,
    LateralJitterScale = 0.02,
    -- Spread tiles at the same depth so a whole row doesn't drop together.
    WidthStagger = 0.85,

    TunnelFloorY = 40,
    DestroyAfter = 6,
    ResetDelay = 2.5,

    -- Puzzle-style arena rebuild (pieces rise from below, stay hidden until near land).
    RestoreRiseDepth = 28,
    RestorePieceDuration = 0.14,
    RestoreStagger = 0.018,
    -- Fraction of the rise tween before the piece becomes visible.
    RestoreRevealAt = 0.72,
    -- Keep warn-colored highlight after the piece has landed.
    RestoreHighlightHold = 0.5,
    -- Multi-lane: stagger multiplier + max concurrent piece tweens (rest wait their turn).
    RestoreStaggerPerLane = 0.35,
    -- Was 48 — mass CFrame replication melted mobile FPS on rebuild.
    RestoreMaxConcurrentTweens = 14,

    -- Pop then drop
    PopHeight = 1.35,
    PopDuration = 0.14,

    -- Neon amber telegraph — readable on Meadow/Frost/Canyon/Inferno/Void.
    WarnLead = 0.7,
    WarnColor = Color3.fromRGB(255, 220, 40),
    WarnOutlineColor = Color3.fromRGB(20, 12, 0),
    WarnFillTransparency = 0.72,
    WarnOutlineTransparency = 0.12,
    WarnBlinkPeriod = 0.14,

    -- Give the player a beat to leave the egg before floor under/near them drops.
    -- (Does NOT skip the chase — those tiles still fall, just a bit later.)
    SafeStartDelay = 1.35,
    -- Hazards (early holes ahead) only beyond this distance from the egg.
    SafeStartAlong = 24,

    -- Early floor hazards ahead of the chase front (single tiles, spaced out).
    PathHazardChance = 0.64,
    PathHazardMinAlong = 24,
    PathHazardDelayScaleMin = 0.05,
    PathHazardDelayScaleMax = 0.22,
    PathHazardMinGap = 0.12,
    -- Cap so minGap spacing can't shove far tiles into a huge queue.
    PathHazardMaxCount = 28,

    -- Steal shake
    ShakeAmplitude = 0.55,
    ShakeDuration = 0.55,
    ShakeRoughness = 28,
    ShakeFade = 0.35,

    -- Cascading rumble
    RumbleMaxDistance = 70,
    RumbleAmplitude = 0.22,
    RumbleDuration = 0.12,
    RumbleRoughness = 34,
    RumbleNearBoost = 1.8,

    -- Client FX throttle (mobile-first; Instance.new dust was hitching hard)
    DustMaxPerSecond = 7,
    DustMaxDistance = 85,
    DebrisSoundMaxPerSecond = 6,
    DropRemoteMinInterval = 0.1,
    -- Restore used the same CollapseDrop path — skip per-piece dust there.
    RestoreDropFx = false,

    -- Sounds (catalog Audio — old 91138* ids were wrong asset type)
    SoundCrack = "rbxassetid://9118583406",
    -- Debris SFX disabled (PartDrop removed)
    SoundDebris = "rbxassetid://0",
    SoundWhoosh = "rbxassetid://12222095",
    SoundCrackVolume = 0.85,
    SoundDebrisVolume = 0,
    SoundWhooshVolume = 0.4,

    EggSize = Vector3.new(3, 4, 3),
    EggHover = 3,
    EggColor = Color3.fromRGB(255, 230, 120),
    PromptAction = "Steal",
    PromptObject = "Egg",
    PromptHold = 0.35,
    PromptMaxDistance = 12,
}

return CollapseConfig
