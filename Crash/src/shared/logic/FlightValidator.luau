--!strict
-- Проверка правдоподобия итога полёта на сервере (GDD 12). Клиенту не доверяем:
-- глубина ограничивается позицией тела на сервере, временем полёта по часам сервера и дном карты.

export type Cfg = { MaxVerticalSpeed: number, DepthTolerance: number, DepthMargin: number }
export type Input = {
    clientDepth: number,
    serverDepth: number?, -- глубина тела, как его видит сервер
    flightTime: number, -- по часам сервера
    maxDepth: number?, -- дно карты
}

local FlightValidator = {}

function FlightValidator.validate(input: Input, cfg: Cfg): (number, { string })
    local flags = {}
    local d = input.clientDepth
    if d ~= d then
        d = input.serverDepth or 0
        table.insert(flags, "nan")
    end

    if input.serverDepth and math.abs(d - input.serverDepth) > cfg.DepthTolerance then
        d = input.serverDepth
        table.insert(flags, "mismatch")
    end

    local byTime = math.max(input.flightTime, 0) * cfg.MaxVerticalSpeed + cfg.DepthMargin
    if d > byTime then
        d = byTime
        table.insert(flags, "too_fast")
    end

    if input.maxDepth and d > input.maxDepth + cfg.DepthMargin then
        d = input.maxDepth + cfg.DepthMargin
        table.insert(flags, "below_map")
    end

    return math.max(d, 0), flags
end

-- Предел честной глубины по времени полёта и дну карты (тот же, что в validate).
function FlightValidator.depthCap(flightTime: number, maxDepth: number?, cfg: Cfg): number
    local cap = math.max(flightTime, 0) * cfg.MaxVerticalSpeed + cfg.DepthMargin
    if maxDepth then
        cap = math.min(cap, maxDepth + cfg.DepthMargin)
    end
    return cap
end

-- contracts §34b (решение лида, заменяет §32 «последняя глубина»): тело вылетело из карты (ниже дна —
-- флаг below_map — или итог вне тоннеля) → платим по НАИБОЛЬШЕЙ глубине, которую тело набрало, пока
-- было внутри тоннеля (монотонный максимум сэмплов сервера). Глубина — по вертикали, поэтому «последняя»
-- глубина ломалась: трамплин подбрасывает тело над тоннелем (глубина падает до 230–315), и оттуда оно
-- уходит за стену. maxInside = nil (нет сэмплов) → глубина не меняется. cap — предел по времени/дну.
function FlightValidator.outOfMap(
    depth: number,
    flags: { string },
    maxInside: number?,
    endedOutside: boolean,
    cap: number?
): number
    local out = endedOutside or table.find(flags, "below_map") ~= nil
    if not out or maxInside == nil then
        return depth
    end
    table.insert(flags, "out_of_map")
    return math.max(0, math.min(maxInside, cap or math.huge))
end

-- Обновить «наибольшую глубину внутри тоннеля» по новому сэмплу (чистая логика для FlightTracker).
function FlightValidator.trackMaxInside(maxInside: number?, depth: number, inside: boolean): number?
    if not inside then
        return maxInside
    end
    return math.max(maxInside or 0, depth)
end

return FlightValidator
