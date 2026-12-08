--!strict
-- Отбойник (Bumper, contracts §12) с учётом «брони» тела (калибровка 02.11, tester-balance-calibration fix 1).
-- Раньше лобовой удар оставлял телу ≈ BumperForce при любой скорости (Mythic 303 → 45), и все Epic+
-- вставали в начале Old Mine. Теперь тело возвращает долю armor потерянной на ударе скорости:
-- exit = after + (before − after) × armor. Тяжёлые/редкие тела проходят поле отбойников, лёгкие — как раньше.
-- Ранги ворот это не обходит: ворота проверяют ранг отдельно (ObstacleReactor/RunManager).

local BumperLogic = {}

-- Скорость тела после отбойника. before — до касания, after — после «чистого» отскока (tangent + n × force).
function BumperLogic.exitSpeed(before: number, after: number, armor: number): number
    local a = math.clamp(armor, 0, 1)
    if before <= after then
        return after -- отбойник разогнал (скользящий удар) — броня ничего не добавляет
    end
    return after + (before - after) * a
end

-- Сила толчка по нормали (решение lead, «пинбол» 02.11): медленное тело получает мягкий толчок
-- и успокаивается, а не жонглируется между двумя отбойниками до таймаута.
-- incoming — скорость тела до касания (≥ 0; ObstacleReactor передаёт полную скорость, см. калибровку v2);
-- push = min(force, max(minPush, incoming × gain)). Быстрые тела (incoming × gain ≥ force) — полный force, как в §34.
function BumperLogic.pushSpeed(
    force: number,
    incoming: number,
    minPush: number,
    gain: number
): number
    local soft = math.max(minPush, math.max(0, incoming) * gain)
    return math.min(force, soft)
end

-- Бустер (Booster, contracts §12) с «полом скорости» (полосы скорости balance-v3, 02.11 speed bands).
-- along — скорость тела вдоль бустера (v · LookVector), launch — скорость вылета машины захода
-- (уровень × мутация × тайминг), frac — атрибут BoostLaunchFrac (0 — пола нет), pass — пол для тела, которому
-- ранг открывает следующие ворота (BoostPassSpeed, 0 — нет), boost — BoostSpeed (прибавка).
-- Возвращает, сколько добавить вдоль бустера: поднять до max(launch × frac, pass) (не выше maxSpeed), потом + boost.
-- Ряды у ворот больше не складываются в 300 у всех: тело «своей» зоны едет со скоростью своей машины
-- (глубина остановки зависит от уровня, тайминга и мутации), а тело с рангом выше доезжает до ворот.
function BumperLogic.boostDelta(
    along: number,
    launch: number,
    frac: number,
    pass: number,
    boost: number,
    maxSpeed: number
): number
    local floor = math.max(math.max(0, launch) * math.max(0, frac), math.max(0, pass))
    floor = math.min(maxSpeed, floor)
    local lift = if floor > 0 then math.max(0, floor - along) else 0 -- без пола тело не трогаем
    return lift + math.max(0, boost)
end

-- Касание бустера «сработало», только если оно реально прибавило скорость (§34b, 02.11): иначе (pass-only ряд
-- для тела своей зоны, тело уже быстрее пола) — ни эффекта, ни звука, ни очков комбо. minDelta — BoostSilentBelow.
function BumperLogic.boostFires(delta: number, minDelta: number): boolean
    return delta >= math.max(minDelta, 1e-6)
end

return BumperLogic
