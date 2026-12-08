--!strict
-- Steal-an-Egg style Speed Power (progression) → WalkSpeed (movement).

local SpeedConfig = {
    -- Server grant cadence (Steal an Egg: ~0.1s / step).
    TickIntervalSec = 0.1,
    -- Client +N popups; same cadence as grant (one popup ≈ one tick).
    VisualTickIntervalSec = 0.1,
    -- Power gained per server tick at training factor ×1 (= +factor/step when factor=N).
    BasePowerPerTick = 1,
    -- Billboard / attribute training factor clamp (SAE ladder up to +20K/step).
    MinTrainingFactor = 1,
    MaxTrainingFactor = 20_000,
    -- Movement curve bounds (studs/s).
    MinWalkSpeed = 16,
    MaxWalkSpeed = 96,
    -- walkSpeedFromPower: 1 - exp(-power / halfLife) approaches MaxWalkSpeed.
    -- At power ≈ halfLife → ~63% of the (max-min) band.
    PowerHalfLife = 50_000,
    -- Server rate-limit: slightly under client grant tick for network jitter.
    MinSecondsBetweenTicks = 0.08,
}

return SpeedConfig
