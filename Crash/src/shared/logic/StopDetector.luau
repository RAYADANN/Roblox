--!strict
-- Условие остановки (GDD 4.6): скорость ниже порога дольше SlowTime, анти-застревание StuckTime,
-- страховка MaxFlightTime. Ловушка StopCatch обрабатывается снаружи (событие касания).

export type Reason = "Slow" | "Stuck" | "Timeout" | "Catch"
export type Cfg = {
    SpeedThreshold: number,
    SlowTime: number,
    StuckTime: number,
    StuckRadius: number,
    MaxFlightTime: number,
}

local StopDetector = {}
StopDetector.__index = StopDetector

export type StopDetector = typeof(setmetatable(
    {} :: {
        cfg: Cfg,
        elapsed: number,
        slowFor: number,
        stuckFor: number,
        ax: number,
        ay: number,
        az: number,
        hasAnchor: boolean,
    },
    StopDetector
))

function StopDetector.new(cfg: Cfg): StopDetector
    return setmetatable({
        cfg = cfg,
        elapsed = 0,
        slowFor = 0,
        stuckFor = 0,
        ax = 0,
        ay = 0,
        az = 0,
        hasAnchor = false,
    }, StopDetector)
end

-- x, y, z — позиция торса; speed — его скорость. Возвращает причину остановки или nil.
function StopDetector.update(
    self: StopDetector,
    dt: number,
    x: number,
    y: number,
    z: number,
    speed: number
): Reason?
    local cfg = self.cfg
    self.elapsed += dt

    if speed < cfg.SpeedThreshold then
        self.slowFor += dt
    else
        self.slowFor = 0
    end

    if not self.hasAnchor then
        self.ax, self.ay, self.az, self.hasAnchor = x, y, z, true
    end
    local dx, dy, dz = x - self.ax, y - self.ay, z - self.az
    if math.sqrt(dx * dx + dy * dy + dz * dz) > cfg.StuckRadius then
        self.ax, self.ay, self.az = x, y, z
        self.stuckFor = 0
    else
        self.stuckFor += dt
    end

    if self.slowFor >= cfg.SlowTime then
        return "Slow"
    end
    if self.stuckFor >= cfg.StuckTime then
        return "Stuck"
    end
    if self.elapsed >= cfg.MaxFlightTime then
        return "Timeout"
    end
    return nil
end

return StopDetector
