--!strict
-- Амбиентная анимация ориентиров карты — только на клиенте, по тегам CollectionService строителя:
--   AnimSwing — маятник/качание вокруг точки (SwingPivot, SwingAxis, SwingAmplitude°, SwingPeriod, SwingOffset°);
--   AnimSpin  — вращение (SpinSpeed °/с, SpinAxis, SpinCenter);
--   AnimBob   — парение вверх-вниз (BobAmplitude, BobPeriod, BobAxis);
--   AnimPulse — пульс размера и света (PulseScale, PulsePeriod, PulseLight).
-- Общие: AnimPhase (рад, иначе по позиции), AnimRange (studs); у детали внутри модели AnimStatic=true — не двигать.
-- Время серверное → поза одинакова у всех клиентов. Тела игроков считает их клиент (сетевой владелец),
-- поэтому движущийся коллайдер (маятник, гонг) у каждого стоит там же, где его видно. Сервер тела не
-- симулирует и позиции препятствий не проверяет — расхождения сервер/клиент нет.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AmbientMath = require(ReplicatedStorage.shared.logic.AmbientMath)
local Feel = require(ReplicatedStorage.shared.config.Feel)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local MOVE_TAGS = { "AnimSwing", "AnimSpin", "AnimBob" }
local PULSE_TAG = "AnimPulse"

type Swing = {
    amp: number,
    period: number,
    phase: number,
    offset: number,
    pivot: Vector3,
    axis: Vector3,
}
type Spin = { speed: number, center: Vector3, axis: Vector3 }
type Bob = { amp: number, period: number, phase: number, axis: Vector3 }
type Entry = {
    inst: Instance,
    parts: { BasePart },
    baseCf: { CFrame },
    baseSize: { Vector3 },
    center: Vector3,
    radius: number,
    range: number,
    active: boolean,
    moves: boolean,
    swing: Swing?,
    spin: Spin?,
    bob: Bob?,
    pulse: { scale: number, period: number, phase: number, light: number }?,
    lights: { Light },
    lightBase: { number },
}

local A = Feel.Ambient
local entries: { [Instance]: Entry } = {}
local moveParts: { BasePart } = {}
local moveCfs: { CFrame } = {}

local AmbientAnim = {}

local function num(inst: Instance, name: string, default: number): number
    local v = inst:GetAttribute(name)
    return if typeof(v) == "number" then v else default
end

local function vec(inst: Instance, name: string, default: Vector3): Vector3
    local v = inst:GetAttribute(name)
    return if typeof(v) == "Vector3" then v else default
end

local function unit(v: Vector3): Vector3
    return if v.Magnitude > 1e-4 then v.Unit else Vector3.yAxis
end

local function pivotOf(inst: Instance): Vector3
    if inst:IsA("BasePart") then
        return inst.Position
    elseif inst:IsA("Model") then
        return inst:GetPivot().Position
    end
    return Vector3.zero
end

local function collectParts(inst: Instance): { BasePart }
    local parts: { BasePart } = {}
    if inst:IsA("BasePart") then
        table.insert(parts, inst)
    end
    for _, d in inst:GetDescendants() do
        if d:IsA("BasePart") and d:GetAttribute("AnimStatic") ~= true then
            table.insert(parts, d)
        end
    end
    return parts
end

local function rotateAround(point: Vector3, axis: Vector3, angle: number): CFrame
    return CFrame.new(point) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-point)
end

local function restore(e: Entry)
    for i, p in e.parts do
        if p.Parent then
            if e.pulse then
                p.Size = e.baseSize[i]
            end
            p.CFrame = e.baseCf[i]
        end
    end
    for i, l in e.lights do
        l.Brightness = e.lightBase[i]
    end
end

local function build(inst: Instance): Entry?
    if not (inst:IsA("BasePart") or inst:IsA("Model")) then
        return nil
    end
    local parts = collectParts(inst)
    if #parts == 0 then
        return nil
    end
    local pivot = pivotOf(inst)
    local phase = num(inst, "AnimPhase", AmbientMath.phaseFromPosition(pivot.X, pivot.Y, pivot.Z))
    local e: Entry = {
        inst = inst,
        parts = parts,
        baseCf = {},
        baseSize = {},
        center = pivot,
        radius = 0,
        range = num(inst, "AnimRange", A.Range),
        active = false,
        moves = false,
        lights = {},
        lightBase = {},
    }
    for i, p in parts do
        e.baseCf[i] = p.CFrame
        e.baseSize[i] = p.Size
        e.radius = math.max(e.radius, (p.Position - pivot).Magnitude + p.Size.Magnitude * 0.5)
    end
    if inst:HasTag("AnimSwing") then
        e.swing = {
            amp = num(inst, "SwingAmplitude", A.SwingAmplitude),
            period = num(inst, "SwingPeriod", A.SwingPeriod),
            phase = phase,
            offset = num(inst, "SwingOffset", 0),
            pivot = vec(inst, "SwingPivot", pivot),
            axis = unit(vec(inst, "SwingAxis", Vector3.zAxis)),
        }
    end
    if inst:HasTag("AnimSpin") then
        e.spin = {
            speed = num(inst, "SpinSpeed", A.SpinSpeed),
            center = vec(inst, "SpinCenter", pivot),
            axis = unit(vec(inst, "SpinAxis", Vector3.yAxis)),
        }
    end
    if inst:HasTag("AnimBob") then
        e.bob = {
            amp = num(inst, "BobAmplitude", A.BobAmplitude),
            period = num(inst, "BobPeriod", A.BobPeriod),
            phase = phase,
            axis = unit(vec(inst, "BobAxis", Vector3.yAxis)),
        }
    end
    e.moves = e.swing ~= nil or e.spin ~= nil or e.bob ~= nil
    if inst:HasTag(PULSE_TAG) then
        e.pulse = {
            scale = num(inst, "PulseScale", A.PulseScale),
            period = num(inst, "PulsePeriod", A.PulsePeriod),
            phase = phase,
            light = num(inst, "PulseLight", A.PulseLight),
        }
        for _, d in inst:GetDescendants() do
            if d:IsA("Light") then
                table.insert(e.lights, d)
                table.insert(e.lightBase, d.Brightness)
            end
        end
    end
    return e
end

local function register(inst: Instance)
    local old = entries[inst]
    if old then
        restore(old)
        entries[inst] = nil
    end
    local e = build(inst)
    if e then
        entries[inst] = e
    end
end

local function unregister(inst: Instance)
    -- Другой Anim*-тег ещё висит → пересобрать без снятого; иначе вернуть исходную позу.
    for _, tag in MOVE_TAGS do
        if inst:HasTag(tag) then
            register(inst)
            return
        end
    end
    if inst:HasTag(PULSE_TAG) then
        register(inst)
        return
    end
    local e = entries[inst]
    if e then
        restore(e)
        entries[inst] = nil
    end
end

-- Сдвиг всей группы: Bob ∘ Swing ∘ Spin.
local function transformOf(e: Entry, t: number): CFrame
    local cf = CFrame.identity
    local spin, swing, bob = e.spin, e.swing, e.bob
    if spin then
        cf = rotateAround(spin.center, spin.axis, AmbientMath.spinAngle(t, spin.speed)) * cf
    end
    if swing then
        local a = AmbientMath.swingAngle(t, swing.amp, swing.period, swing.phase, swing.offset)
        cf = rotateAround(swing.pivot, swing.axis, a) * cf
    end
    if bob then
        cf = CFrame.new(bob.axis * AmbientMath.bobOffset(t, bob.amp, bob.period, bob.phase)) * cf
    end
    return cf
end

local function step()
    local t = workspace:GetServerTimeNow()
    table.clear(moveParts)
    table.clear(moveCfs)
    for _, e in entries do
        if not e.active then
            continue
        end
        local cf = if e.moves then transformOf(e, t) else CFrame.identity
        local pulse = e.pulse
        local f = if pulse
            then AmbientMath.pulseFactor(t, pulse.scale, pulse.period, pulse.phase)
            else 1
        for i, p in e.parts do
            local base = e.baseCf[i]
            if pulse then
                p.Size = e.baseSize[i] * f
                if not e.moves then
                    -- пульс вокруг центра объекта: детали расходятся вместе с ростом
                    local pos = e.center + (base.Position - e.center) * f
                    base = base.Rotation + pos
                end
            end
            table.insert(moveParts, p)
            table.insert(moveCfs, cf * base)
        end
        if pulse and #e.lights > 0 then
            local k = 1 + pulse.light * AmbientMath.wave(t, pulse.period, pulse.phase)
            for i, l in e.lights do
                l.Brightness = e.lightBase[i] * k
            end
        end
    end
    if #moveParts > 0 then
        workspace:BulkMoveTo(moveParts, moveCfs, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

local function refreshActive()
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end
    local camPos = cam.CFrame.Position
    for inst, e in entries do
        if not inst.Parent then
            entries[inst] = nil
            continue
        end
        local near = (e.center - camPos).Magnitude <= e.range + e.radius
        if e.active and not near then
            restore(e) -- далеко: оставить в исходной позе, чтобы коллайдер не «замер» посреди качания
        end
        e.active = near
    end
end

function AmbientAnim.start()
    local tags = table.clone(MOVE_TAGS)
    table.insert(tags, PULSE_TAG)
    for _, tag in tags do
        for _, inst in CollectionService:GetTagged(tag) do
            register(inst)
        end
        CollectionService:GetInstanceAddedSignal(tag):Connect(register)
        CollectionService:GetInstanceRemovedSignal(tag):Connect(unregister)
    end
    local acc = math.huge
    RunService.PreSimulation:Connect(function(dt)
        acc += dt
        if acc >= A.CheckInterval then
            acc = 0
            refreshActive()
        end
        step()
    end)
    local n = 0
    for _ in entries do
        n += 1
    end
    Logger.info("Ambient", `анимируемых объектов: {n}`)
end

-- Для проверки в Studio.
function AmbientAnim.count(): (number, number)
    local total, active = 0, 0
    for _, e in entries do
        total += 1
        if e.active then
            active += 1
        end
    end
    return total, active
end

return AmbientAnim
