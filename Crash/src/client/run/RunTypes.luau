--!strict
-- Контекст одного захода на клиенте (общий для контроллеров).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)

export type TimingResult = "Perfect" | "Good" | "Miss"
export type StopReason = "Slow" | "Stuck" | "Timeout" | "Catch" | "Gate"

export type RunCtx = {
    runId: number,
    lane: MapRefs.Lane,
    vehicle: Model,
    body: BasePart,
    rarity: string,
    carSpeed: number,
    driveTime: number,
    firstRun: boolean,
    character: Model,
    humanoid: Humanoid,
    cancelled: boolean,
    timingPos: number?,
    timingResult: TimingResult,
    pressed: boolean,
    impactCarSpeed: number,
    launchSpeed: number,
    launchDir: Vector3,
    launchAt: number,
    -- v3: машина, ворота, множитель денег (для показа)
    vehicleId: string,
    gateRank: number,
    reachZone: number, -- зоны с номером больше заперты
    moneyMult: number,
    gateBlocked: number?, -- номер ворот, от которых отскочило тело
    ability: any?, -- AbilityRunner.Runner (способность машины, Epic+) или nil
}

return {}
