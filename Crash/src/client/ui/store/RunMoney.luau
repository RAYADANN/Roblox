--!strict
-- Сумма денег за текущий заход по потоку breakEvents (кости + детали машины, прогноз клиента).
-- breakEvents хранит только последние 20, поэтому копим сами: новые события — по id.
-- Сброс — при входе в фазу Riding (старт захода). update() идемпотентна: можно звать из нескольких
-- селекторов на одном и том же состоянии.

local Types = require(script.Parent.Parent.Types)

local RunMoney = {}

local total = 0
local lastId = 0
local lastPhase = ""

local function maxId(list: { Types.BreakEvent }?): number
    local m = 0
    local l: { Types.BreakEvent } = list or {}
    for _, ev in l do
        m = math.max(m, ev.id)
    end
    return m
end

function RunMoney.update(s: Types.State): number
    if s.phase == "Riding" and lastPhase ~= "Riding" then
        total = 0
        lastId = maxId(s.breakEvents)
    end
    lastPhase = s.phase
    local events: { Types.BreakEvent } = s.breakEvents or {}
    for _, ev in events do
        if ev.id > lastId then
            total += ev.amount
            lastId = ev.id
        end
    end
    return total
end

-- Для мока/смены источника состояния: начать заново.
function RunMoney.reset()
    total = 0
    lastId = 0
    lastPhase = ""
end

return RunMoney
