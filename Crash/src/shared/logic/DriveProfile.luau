--!strict
-- Таймлайн разгона (GDD 4.1–4.2), общий для клиента (движение машины) и сервера (проверка тайминга).
-- tau — «время разгона» 0..T. В окне тайминга оно течёт медленнее реального (SlowScale).
-- Путь машины: s = L * (tau/T)^p — машина набирает скорость к барьеру.

export type DriveCfg = {
    MaxTime: number,
    MinTime: number,
    SpeedAtMaxTime: number,
    SpeedAtMinTime: number,
    AccelPower: number,
}
export type TimingCfg = {
    WindowDriveTime: number,
    SlowScale: number,
}

local DriveProfile = {}

-- Длительность разгона по скорости машины: медленная — MaxTime, быстрая — MinTime.
function DriveProfile.duration(speed: number, cfg: DriveCfg): number
    local span = cfg.SpeedAtMinTime - cfg.SpeedAtMaxTime
    local t = if span > 0 then math.clamp((speed - cfg.SpeedAtMaxTime) / span, 0, 1) else 0
    return cfg.MaxTime + (cfg.MinTime - cfg.MaxTime) * t
end

function DriveProfile.windowStart(total: number, tcfg: TimingCfg): number
    return math.max(0, total - tcfg.WindowDriveTime)
end

-- Сколько реальных секунд длится весь разгон (с замедлением в окне).
function DriveProfile.totalRealTime(total: number, tcfg: TimingCfg): number
    local ws = DriveProfile.windowStart(total, tcfg)
    return ws + (total - ws) / tcfg.SlowScale
end

-- Шаг таймлайна: реальное dt → новое tau.
function DriveProfile.advance(tau: number, dt: number, total: number, tcfg: TimingCfg): number
    local ws = DriveProfile.windowStart(total, tcfg)
    if tau < ws then
        local untilWindow = ws - tau
        if dt <= untilWindow then
            return tau + dt
        end
        tau = ws
        dt -= untilWindow
    end
    return math.min(total, tau + dt * tcfg.SlowScale)
end

-- Реальное время с начала разгона → tau (сервер считает по своим часам).
function DriveProfile.tauAtRealTime(real: number, total: number, tcfg: TimingCfg): number
    return DriveProfile.advance(0, math.max(real, 0), total, tcfg)
end

-- Доля пути 0..1.
function DriveProfile.pathFraction(tau: number, total: number, power: number): number
    if total <= 0 then
        return 1
    end
    return math.clamp(tau / total, 0, 1) ^ power
end

-- Скорость машины (studs/s «времени разгона») при длине пути length.
function DriveProfile.speedAt(tau: number, total: number, power: number, length: number): number
    if total <= 0 then
        return 0
    end
    local u = math.clamp(tau / total, 0, 1)
    return length * power * u ^ (power - 1) / total
end

-- Позиция бегунка 0..1 в окне тайминга, nil — окно ещё не началось.
function DriveProfile.timingPos(tau: number, total: number, tcfg: TimingCfg): number?
    local ws = DriveProfile.windowStart(total, tcfg)
    if tau < ws then
        return nil
    end
    local w = total - ws
    if w <= 0 then
        return 1
    end
    return math.clamp((tau - ws) / w, 0, 1)
end

return DriveProfile
