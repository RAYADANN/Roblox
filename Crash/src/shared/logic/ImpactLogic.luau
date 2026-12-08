--!strict
-- Классификация ударов тела и «сломанные кости» (GDD 4.4).

export type Strength = "None" | "Light" | "Heavy"
export type Cfg = {
    ImpactMinDeltaV: number,
    HeavyImpactDeltaV: number,
    BoneStep: number,
    MaxBonesPerImpact: number,
}

local ImpactLogic = {}

function ImpactLogic.classify(deltaV: number, cfg: Cfg): Strength
    if deltaV >= cfg.HeavyImpactDeltaV then
        return "Heavy"
    elseif deltaV >= cfg.ImpactMinDeltaV then
        return "Light"
    end
    return "None"
end

function ImpactLogic.bones(deltaV: number, cfg: Cfg): number
    if deltaV < cfg.HeavyImpactDeltaV then
        return 0
    end
    local extra = math.floor((deltaV - cfg.HeavyImpactDeltaV) / cfg.BoneStep)
    return math.min(1 + extra, cfg.MaxBonesPerImpact)
end

return ImpactLogic
