--!strict
-- Чистая логика наград: Daily (серия 7 дней по UTC), Playtime Gifts (минуты игры за UTC-сутки),
-- проверка настроек. Без game API — тестируется в Lune.

local RewardsLogic = {}

local DAY = 86400

function RewardsLogic.dayIndex(t: number): number
    return math.floor(t / DAY)
end

export type Daily = { lastDay: number, streak: number, cycles: number }
export type DailyView = {
    day: number, -- 1..7: если claimable — день, который заберут; иначе — забранный сегодня
    streak: number, -- забрано дней подряд в текущем цикле (0..7)
    claimable: boolean,
    firstCycle: boolean, -- текущий (или забираемый) день — в первом цикле
    nextResetAt: number, -- начало следующих UTC-суток
}

-- Какой день серии сейчас. Пропуск суток → серия с дня 1; после дня 7 — новый цикл с дня 1.
function RewardsLogic.dailyView(d: Daily, now: number): DailyView
    local today = RewardsLogic.dayIndex(now)
    local resetAt = (today + 1) * DAY
    if d.lastDay == today then
        return {
            day = math.max(d.streak, 1),
            streak = d.streak,
            claimable = false,
            firstCycle = d.cycles == 0 or (d.streak == 7 and d.cycles == 1),
            nextResetAt = resetAt,
        }
    end
    local continues = d.lastDay == today - 1 and d.streak < 7
    local streak = if continues then d.streak else 0
    return {
        day = streak + 1,
        streak = streak,
        claimable = true,
        firstCycle = d.cycles == 0,
        nextResetAt = resetAt,
    }
end

-- Забрать день. Возвращает (номер дня, первый цикл?) или nil — сегодня уже забрано.
function RewardsLogic.dailyClaim(d: Daily, now: number): (number?, boolean)
    local v = RewardsLogic.dailyView(d, now)
    if not v.claimable then
        return nil, false
    end
    local firstCycle = d.cycles == 0
    d.lastDay = RewardsLogic.dayIndex(now)
    d.streak = v.day
    if v.day == 7 then
        d.cycles += 1
    end
    return v.day, firstCycle
end

-- Награды дня с учётом цикла (firstCycle / laterCycles).
function RewardsLogic.dayRewards(days: { { any } }, day: number, firstCycle: boolean): { any }
    local out = {}
    local list: { any } = days[day] or {}
    for _, item in list do
        if item.firstCycle and not firstCycle then
            continue
        end
        if item.laterCycles and firstCycle then
            continue
        end
        table.insert(out, item)
    end
    return out
end

-- ─── Playtime Gifts ──────────────────────────────────────────────────────────────────────────────
export type Playtime = { day: number, seconds: number, at: number, claimed: { [string]: boolean } }

-- Досчитать время игры до now. at = 0 — игрок офлайн (время не идёт). Новые сутки → сброс.
function RewardsLogic.playtimeTick(p: Playtime, now: number)
    local today = RewardsLogic.dayIndex(now)
    if p.day ~= today then
        local dayStart = today * DAY
        p.day = today
        p.claimed = {}
        p.seconds = if p.at > 0 then math.max(now - math.max(p.at, dayStart), 0) else 0
    elseif p.at > 0 and now > p.at then
        p.seconds += now - p.at
    end
    if p.at > 0 then
        p.at = now
    end
end

-- Игрок вошёл: время пошло. resetPerSession — считать каждую сессию с нуля.
function RewardsLogic.playtimeStart(p: Playtime, now: number, resetPerSession: boolean)
    p.at = 0
    RewardsLogic.playtimeTick(p, now)
    if resetPerSession then
        p.seconds = 0
        p.claimed = {}
    end
    p.at = now
end

-- Игрок вышел: досчитать и остановить.
function RewardsLogic.playtimeStop(p: Playtime, now: number)
    RewardsLogic.playtimeTick(p, now)
    p.at = 0
end

-- Забрать подарок index. Возвращает nil (успех) или ключ ошибки notice.*.
function RewardsLogic.claimGift(
    p: Playtime,
    gifts: { { minutes: number, reward: any } },
    index: number,
    now: number
): string?
    local g = gifts[index]
    if not g then
        return "notice.gift_unknown"
    end
    RewardsLogic.playtimeTick(p, now)
    local key = tostring(index)
    if p.claimed[key] then
        return "notice.gift_already"
    end
    if p.seconds < g.minutes * 60 then
        return "notice.gift_not_ready"
    end
    p.claimed[key] = true
    return nil
end

-- ─── Settings ───────────────────────────────────────────────────────────────────────────────────
-- Проверить значение настройки. Возвращает значение для сохранения или nil (отклонено).
function RewardsLogic.validateSetting(
    defs: { any },
    key: string,
    numValue: number?,
    text: string?,
    flag: boolean?
): any
    for _, def in defs do
        if def.key == key then
            if def.type == "slider" then
                if numValue == nil or numValue ~= numValue then
                    return nil
                end
                local step = def.step or 1
                local v = math.floor(numValue / step + 0.5) * step
                return math.clamp(v, def.min, def.max)
            elseif def.type == "enum" then
                return if text and table.find(def.values, text) then text else nil
            elseif def.type == "bool" then
                return if flag == nil then nil else flag
            end
            return nil
        end
    end
    return nil
end

-- Значение настройки: сохранённое или по умолчанию.
function RewardsLogic.settingValue(defs: { any }, saved: { [string]: any }, key: string): any
    for _, def in defs do
        if def.key == key then
            local v = saved[key]
            if v ~= nil then
                return v
            end
            return def.default
        end
    end
    return nil
end

return RewardsLogic
