--!strict
-- Чистая математика амбиентной анимации ориентиров (AnimSwing / AnimSpin / AnimBob / AnimPulse).
-- Время — серверное (workspace:GetServerTimeNow()), поэтому у всех клиентов поза одинаковая:
-- движущиеся коллайдеры (маятники, гонги) стоят в одном месте у каждого клиента-владельца тела.

local TAU = 2 * math.pi

local AmbientMath = {}

-- Фаза по позиции: соседние одинаковые объекты качаются не в такт, но у всех клиентов одинаково.
function AmbientMath.phaseFromPosition(x: number, y: number, z: number): number
    return (x * 0.37 + y * 0.11 + z * 0.23) % TAU
end

-- sin(2π t / period + phase); period ≤ 0 → 0 (выключено, без деления на ноль).
function AmbientMath.wave(t: number, period: number, phase: number): number
    if period <= 0 then
        return 0
    end
    return math.sin(TAU * ((t / period) % 1) + phase)
end

-- Угол маятника, рад: смещение покоя (offsetDeg) + качание ±ampDeg.
function AmbientMath.swingAngle(
    t: number,
    ampDeg: number,
    period: number,
    phase: number,
    offsetDeg: number
): number
    return math.rad(offsetDeg + ampDeg * AmbientMath.wave(t, period, phase))
end

-- Угол вращения, рад, в [0, 2π) — без роста точности ошибок на больших t.
function AmbientMath.spinAngle(t: number, speedDeg: number): number
    return math.rad((t * speedDeg) % 360)
end

function AmbientMath.bobOffset(t: number, amp: number, period: number, phase: number): number
    return amp * AmbientMath.wave(t, period, phase)
end

-- Масштаб пульса: 1 … 1 + scale (никогда не меньше исходного размера — коллайдеры не «проваливаются»).
function AmbientMath.pulseFactor(t: number, scale: number, period: number, phase: number): number
    return 1 + math.max(scale, 0) * (0.5 + 0.5 * AmbientMath.wave(t, period, phase))
end

return AmbientMath
