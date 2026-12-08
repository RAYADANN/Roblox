--!strict
-- Оценка нажатия тайминга (GDD 4.2).

export type Result = "Perfect" | "Good" | "Miss"
export type Cfg = {
    GreenFrom: number,
    GreenTo: number,
    YellowFrom: number,
    YellowTo: number,
    PerfectBonus: number,
    GoodBonus: number,
}

local TimingLogic = {}

function TimingLogic.evaluate(pos: number?, cfg: Cfg): Result
    if pos == nil then
        return "Miss"
    end
    if pos >= cfg.GreenFrom and pos <= cfg.GreenTo then
        return "Perfect"
    end
    if pos >= cfg.YellowFrom and pos <= cfg.YellowTo then
        return "Good"
    end
    return "Miss"
end

function TimingLogic.bonus(result: Result, cfg: Cfg): number
    if result == "Perfect" then
        return cfg.PerfectBonus
    elseif result == "Good" then
        return cfg.GoodBonus
    end
    return 0
end

-- Сервер принимает позицию клиента, если она близка к его собственной оценке (учёт пинга).
function TimingLogic.reconcile(clientPos: number, serverPos: number?, tolerance: number): number?
    if clientPos ~= clientPos or clientPos < 0 or clientPos > 1 then
        return serverPos -- NaN или мусор
    end
    if serverPos == nil then
        return nil -- окно на сервере ещё не началось: нажатие слишком рано
    end
    if math.abs(clientPos - serverPos) <= tolerance then
        return clientPos
    end
    return serverPos
end

return TimingLogic
