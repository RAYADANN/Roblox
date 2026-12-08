--!strict
-- Единая точка отклика (studio-game-feel E): Feedback.play(id, data) → тряска + вспышка + FOV у кодера,
-- затем Vfx.play(id, data) (VFX-агент, src/client/vfx) и Audio.play(id, data) (звуковой агент,
-- src/client/audio). Все id и поля data — docs/reports/coder-stage3a.md. data можно передать числом
-- (= strength) — для старых вызовов.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Feel = require(ReplicatedStorage.shared.config.Feel)
local Logger = require(ReplicatedStorage.shared.util.Logger)

-- Модули агентов могут отсутствовать или упасть — отклик кодера от этого не ломается.
type Sink = { play: (string, { [string]: any }) -> () }
local function loadSink(name: string): Sink?
    local m = script.Parent.Parent:FindFirstChild(name)
    if not m or not m:IsA("ModuleScript") then
        return nil
    end
    local ok, res = pcall(require, m)
    if ok and type(res) == "table" and type((res :: any).play) == "function" then
        return res :: any
    end
    Logger.warn("Feedback", `модуль {name} не загрузился: {tostring(res)}`)
    return nil
end
local Vfx = loadSink("vfx")
local Audio = loadSink("audio")

export type Data = {
    strength: number?, -- 0..1.5, общая сила отклика (всегда задана после нормализации)
    position: Vector3?, -- где в мире
    material: string?, -- материал поверхности/препятствия (Enum.Material.Name или атрибут Material)
    obstacle: string?, -- имя препятствия
    tag: string?, -- тег препятствия (Bumper, Bouncer, Booster, Breakable, StopCatch)
    bone: string?, -- Skull, Spine, Ribs, Pelvis, Arm, Leg
    part: string?, -- часть тела или деталь машины
    rarity: string?, -- редкость машины
    speed: number?, -- скорость тела, studs/s
    impact: number?, -- сила удара, studs/s
    amount: number?, -- сумма $ (прогноз клиента)
    crit: boolean?,
    combo: number?, -- длина серии костей
    mult: number?, -- множитель серии
    zoneIndex: number?,
    duration: number?, -- длительность (слоумо)
    normal: Vector3?, -- нормаль поверхности удара (наружу от поверхности)
    velocity: Vector3?, -- скорость тела (или машины для car_*) в момент удара
    center: Vector3?, -- центр препятствия (break и другие касания препятствий)
    -- способности (ability_<fx>_start/_hit/_end, ability_ready — docs/reports/coder-abilities.md)
    ability: string?, -- id способности (CouchRocket, SecondChance, WaterCannon …)
    direction: Vector3?, -- единичный: куда толкает способность (вдоль желоба)
    source: Instance?, -- откуда эффект: диван/пожарная машина (Model) — может быть nil (машина пропала)
    target: Instance?, -- на кого действует: торс игрока (BasePart)
}

local Feedback = {}

local trauma = 0
local fovKick = 0
local noiseT = 0
local cc: ColorCorrectionEffect? = nil

local function colorCorrection(): ColorCorrectionEffect
    if cc and cc.Parent then
        return cc
    end
    local e = Instance.new("ColorCorrectionEffect")
    e.Name = "CrashFeedbackFlash"
    e.Parent = Lighting
    cc = e
    return e
end

function Feedback.addTrauma(amount: number)
    trauma = math.clamp(trauma + amount, 0, 1)
end

function Feedback.flash(brightness: number, duration: number, tint: Color3?)
    local e = colorCorrection()
    e.Brightness = brightness
    e.TintColor = tint or Color3.new(1, 1, 1)
    TweenService
        :Create(e, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Brightness = 0,
            TintColor = Color3.new(1, 1, 1),
        })
        :Play()
end

function Feedback.kickFov(amount: number)
    fovKick = math.max(fovKick, amount)
end

local function send(sink: Sink?, id: string, data: Data)
    if sink then
        local ok, err = pcall(function()
            sink.play(id, data :: any)
        end)
        if not ok then
            Logger.warn("Feedback", `{id}: {tostring(err)}`)
        end
    end
end

-- data.strength 0..1+ масштабирует отклик (например, сила удара или редкость машины).
function Feedback.play(id: string, data: (Data | number)?)
    local d: Data = if type(data) == "table"
        then table.clone(data)
        else { strength = data :: number? }
    local s = d.strength or 1
    d.strength = s
    local t = Feel.Trauma[id]
    if t then
        Feedback.addTrauma(t * s)
    end
    if id == "launch_impact" then
        Feedback.flash(Feel.Flash.ImpactBrightness * s, Feel.Flash.ImpactTime)
        Feedback.kickFov(10 * s)
    elseif id == "timing_perfect" then
        Feedback.flash(0.15, 0.3, Feel.Flash.PerfectTint)
    elseif id == "body_hit_heavy" or id == "bone_break" then
        Feedback.kickFov(4 * s)
    elseif id == "crit" then
        Feedback.flash(0.25, 0.25, Feel.Flash.PerfectTint)
        Feedback.kickFov(6)
    elseif string.sub(id, 1, 8) == "ability_" then
        -- способность: рывок камерой на старте и на ударе (бросок/катапульта/струя)
        if string.sub(id, -4) == "_hit" then
            Feedback.kickFov(9 * s)
            Feedback.flash(0.12, 0.2)
        elseif string.sub(id, -6) == "_start" then
            Feedback.kickFov(5 * s)
        end
    end
    send(Vfx, id, d)
    send(Audio, id, d)
    Logger.debug("Feedback", `{id} x{string.format("%.2f", s)}`)
end

-- Непрерывный звук скорости (ветер): только звуковому агенту, без тряски и лога. speed 0 — конец.
function Feedback.speed(speed: number)
    send(Audio, "speed_loop", { strength = math.clamp(speed / 200, 0, 1.5), speed = speed })
end

-- Камера вызывает каждый кадр: смещение и крен тряски (trauma², шум, не random) и добавка FOV.
function Feedback.sample(dt: number): (Vector3, number, number)
    trauma = math.max(0, trauma - Feel.Shake.Decay * dt)
    fovKick = math.max(0, fovKick - 30 * dt)
    noiseT += dt * Feel.Shake.Frequency
    local k = trauma * trauma
    if k <= 0 then
        return Vector3.zero, 0, fovKick
    end
    local offset = Vector3.new(
        math.noise(noiseT, 0.1, 0.7),
        math.noise(0.3, noiseT, 1.9),
        math.noise(2.7, 4.1, noiseT)
    ) * (Feel.Shake.MaxOffset * k)
    local roll = math.noise(5.3, noiseT, 3.3) * Feel.Shake.MaxRoll * k
    return offset, roll, fovKick
end

return Feedback
