--!strict
-- Правила способностей машин (GDD-core-v3 §6): одна способность на машину, AUTO / TAP / PASSIVE,
-- uses раз за заход, пауза cooldown между использованиями, готовность через readyDelay после «взвода».
-- Модуль чистый (без game API): им пользуются клиент (симуляция), сервер (проверка) и Lune-тесты.
-- Время — любые монотонные секунды (os.clock на клиенте/сервере), передаётся снаружи.

export type Def = {
    id: string,
    displayName: string,
    trigger: string,
    fx: string,
    uses: number,
    cooldown: number,
    readyDelay: number,
    minFlight: number,
    duration: number,
    maxSpeed: number,
    params: { [string]: number },
}

export type State = {
    def: Def,
    armedAt: number?, -- момент «взвода» (разделение); nil — ещё не взведена
    used: number,
    usedAt: number?, -- момент последнего использования
}

-- Для UI (ClientStore.flight.ability) и для серверного лога.
export type Ui = {
    id: string,
    name: string, -- английское название (кнопка/подпись)
    trigger: string, -- "Auto" | "Tap" | "Passive"
    ready: boolean, -- можно нажать сейчас (для Auto — сработает при условии)
    active: boolean, -- идёт активная фаза (эффект)
    usedAt: number?, -- os.clock клиента последнего использования
    usesLeft: number,
}

-- Причина отказа: no_ability | wrong_ability | not_armed | not_ready | no_uses | cooldown | too_early | condition
export type Reject = string

local AbilityLogic = {}

-- Способность машины по конфигу; nil — у машины нет способности или она ещё не реализована.
function AbilityLogic.forVehicle(B: any, vehicleId: string): Def?
    local v = B.Vehicles[vehicleId]
    local id = v and v.ability
    if not id then
        return nil
    end
    return B.Abilities[id]
end

function AbilityLogic.new(def: Def): State
    return { def = def, armedAt = nil, used = 0, usedAt = nil }
end

function AbilityLogic.arm(s: State, now: number)
    if not s.armedAt then
        s.armedAt = now
    end
end

function AbilityLogic.usesLeft(s: State): number
    return math.max(0, s.def.uses - s.used)
end

function AbilityLogic.isActive(s: State, now: number): boolean
    return s.usedAt ~= nil and now - s.usedAt < s.def.duration
end

-- Можно ли использовать сейчас; вторым значением — причина отказа.
function AbilityLogic.check(s: State, now: number): (boolean, Reject?)
    local d = s.def
    if d.trigger == "Passive" then
        return false, "not_ready"
    end
    if not s.armedAt then
        return false, "not_armed"
    end
    if AbilityLogic.usesLeft(s) <= 0 then
        return false, "no_uses"
    end
    if now - s.armedAt < d.readyDelay then
        return false, "not_ready"
    end
    if s.usedAt and now - s.usedAt < math.max(d.cooldown, d.duration) then
        return false, "cooldown" -- пока идёт эффект, второй раз нельзя
    end
    return true, nil
end

-- Использовать (если можно). Возвращает успех и причину отказа.
function AbilityLogic.use(s: State, now: number): (boolean, Reject?)
    local ok, why = AbilityLogic.check(s, now)
    if not ok then
        return false, why
    end
    s.used += 1
    s.usedAt = now
    return true, nil
end

function AbilityLogic.ui(s: State, now: number): Ui
    local d = s.def
    return {
        id = d.id,
        name = d.displayName,
        trigger = d.trigger,
        ready = (AbilityLogic.check(s, now)),
        active = AbilityLogic.isActive(s, now),
        usedAt = s.usedAt,
        usesLeft = AbilityLogic.usesLeft(s),
    }
end

-- Сервер: проверка заявки клиента «я использовал способность».
-- claimId — id из сообщения; flightTime — с после вылета по часам сервера; separated — разделение было;
-- recentMaxSpeed — максимальная скорость тела за последние 0.6 с по сэмплам сервера.
export type ServerCtx = {
    claimId: string,
    flightTime: number,
    separated: boolean,
    recentMaxSpeed: number,
}
function AbilityLogic.serverValidate(s: State?, ctx: ServerCtx, now: number): (boolean, Reject?)
    if not s then
        return false, "no_ability"
    end
    local d = s.def
    if ctx.claimId ~= d.id then
        return false, "wrong_ability"
    end
    if ctx.flightTime < d.minFlight then
        return false, "too_early"
    end
    -- Couch Rocket взводится до разделения (игрок ещё на диване); остальные — только после разделения
    if d.id == "CouchRocket" then
        if ctx.separated then
            return false, "condition"
        end
    elseif not ctx.separated then
        return false, "not_armed"
    end
    if d.id == "SecondChance" then
        local p = d.params
        if ctx.recentMaxSpeed > p.TriggerSpeed * p.ServerSpeedSlack + 10 then
            return false, "condition" -- тело не «почти остановилось» по данным сервера
        end
    end
    -- на сервере взвод = момент проверки (сетевую задержку не штрафуем — readyDelay проверяет клиент)
    AbilityLogic.arm(s, now - d.readyDelay - 1)
    return AbilityLogic.use(s, now)
end

-- Сервер: на сколько отложить запасное разделение (Couch Rocket держит игрока на диване).
function AbilityLogic.separationDelay(def: Def?): number
    if def and def.id == "CouchRocket" then
        return def.duration + 1
    end
    return 0
end

-- Импульс Second Chance: направление броска = желоб вперёд + подъём (единичный вектор как 3 числа,
-- чтобы тестировать без Vector3). fx,fy,fz — направление желоба (вниз по склону), up — доля подъёма.
function AbilityLogic.flingDir(
    fx: number,
    fy: number,
    fz: number,
    up: number
): (number, number, number)
    local x, y, z = fx, fy + up, fz
    local m = math.sqrt(x * x + y * y + z * z)
    if m < 1e-6 then
        return 0, 1, 0
    end
    return x / m, y / m, z / m
end

-- Скорость после струи Water Cannon вдоль желоба (не меньше MinSpeedAfter, не больше maxSpeed).
function AbilityLogic.pushTarget(def: Def, alongSpeed: number): number
    local p = def.params
    return math.min(math.max(alongSpeed + p.PushSpeed, p.MinSpeedAfter), def.maxSpeed)
end

-- Цель тяги Couch Rocket.
function AbilityLogic.rocketTarget(def: Def, launchSpeed: number, bodyMax: number): number
    return math.min(launchSpeed * def.params.TargetMult, def.maxSpeed, bodyMax)
end

return AbilityLogic
