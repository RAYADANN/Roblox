--!strict

local BrainrotConfig = {
    PerZoneCount = 2,

    -- Deeper zones get higher (more popular) groups. Groups 1–2 unused for now.
    ZoneGroup = {
        [1] = 3,
        [2] = 4,
        [3] = 5,
        [4] = 6,
        [5] = 7,
    },

    -- −20% vs prior 8 / 22
    WalkSpeed = 6.4,
    RunSpeed = 17.6,
    TurnSpeed = 10,

    IdleMin = 1.2,
    IdleMax = 3.5,
    WanderRadiusPad = 6, -- keep away from zone edges
    ArriveDistance = 2.5,

    -- After egg steal: face egg, show "!", then flee.
    AlertPause = 0.85,
    AlertFaceSpeed = 12,

    FleeArriveDistance = 8,
    GroundRayHeight = 30,
    GroundRayDepth = 120,
    MaxStepUp = 3,
    FallDestroyAfter = 8,

    -- Ground rays while moving / standing (throttled). Without this, Wander
    -- keeps using cached floorY after collapse deletes tiles under the agent.
    GroundCheckWhileFleeing = true,
    GroundCheckWhileWandering = true,
    GroundCheckInterval = 0.15,

    ExclaimHeight = 6,
    ExclaimText = "!",

    -- Puzzle drop-in after arena restore.
    DropInHeight = 18,
    DropInDuration = 0.35,
    DropInStagger = 0.11,
}

return BrainrotConfig
