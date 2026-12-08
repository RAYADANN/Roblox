--!strict
-- Замедление времени (GDD 4.3, 3а): для своего тела и машины скорости ×k, гравитация у этого клиента
-- ×k² — траектория та же, только медленнее. Не чаще Feel.SlowMo.Cooldown; гравитация всегда
-- возвращается к исходной (запомненной при загрузке), даже если замедления наложились.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Feedback = require(script.Parent.Feedback)
local Feel = require(ReplicatedStorage.shared.config.Feel)

local SlowMo = {}

local BASE_GRAVITY = workspace.Gravity
local active = false
local lastAt = -math.huge
local token = 0
local scaled: { BasePart } = {}
local k = 1
local listeners: { () -> () } = {}

local function scale(parts: { BasePart }, f: number)
    for _, p in parts do
        if p.Parent and not p.Anchored then
            p.AssemblyLinearVelocity *= f
            p.AssemblyAngularVelocity *= f
        end
    end
end

local function changed()
    for _, fn in listeners do
        task.spawn(fn)
    end
end

-- Подписка: вызывается при начале и конце замедления (скорости меняет скрипт — не считать ударом).
-- Возвращает функцию отписки.
function SlowMo.onChanged(fn: () -> ()): () -> ()
    table.insert(listeners, fn)
    return function()
        local i = table.find(listeners, fn)
        if i then
            table.remove(listeners, i)
        end
    end
end

function SlowMo.isActive(): boolean
    return active
end

local function stop(t: number)
    if not active or t ~= token then
        return
    end
    active = false
    workspace.Gravity = BASE_GRAVITY
    scale(scaled, 1 / k)
    scaled = {}
    changed()
end

-- Замедлить. force — без проверки перезарядки (разделение с машиной). Возвращает true, если сработало.
function SlowMo.trigger(
    parts: { BasePart },
    data: Feedback.Data?,
    opts: { force: boolean?, scale: number?, duration: number? }?
): boolean
    local F = Feel.SlowMo
    local now = os.clock()
    local force = opts and opts.force == true
    if active or (not force and now - lastAt < F.Cooldown) then
        return false
    end
    active = true
    lastAt = now
    token += 1
    local t = token
    k = (opts and opts.scale) or F.Scale
    local duration = (opts and opts.duration) or F.Duration
    scaled = table.clone(parts)
    scale(scaled, k)
    workspace.Gravity = BASE_GRAVITY * k * k
    local d: Feedback.Data = if data then table.clone(data) else {}
    d.duration = duration
    Feedback.play("slowmo_start", d)
    changed()
    task.delay(duration, stop, t)
    return true
end

-- Конец захода/отмена: вернуть время и гравитацию сразу.
function SlowMo.cancel()
    stop(token)
    workspace.Gravity = BASE_GRAVITY
end

return SlowMo
