--!strict

local TreadmillConfig = {
    -- Ignore move-input exit for a short time after mount (walk-on momentum).
    MountGraceSec = 0.35,
    -- Re-enter cooldown after leaving (avoid instant remount).
    ExitCooldownSec = 2,
    -- Humanoid.MoveDirection magnitude to count as "wants to leave".
    ExitMoveThreshold = 0.2,
    -- Clear the deck (run anim lowers feet vs idle measure).
    StandYBias = 0.35,
    -- Scale pivot height above the deck (1 = full feet offset).
    StandHeightScale = 0.9,
    -- Horizontal pad around treadmill BB for enter volume (studs).
    EnterPad = 0.6,
    -- Run facing is opposite belt LookVector.
    FaceYawOffset = math.pi,
}

return TreadmillConfig
