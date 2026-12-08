--!strict
-- Свет по зоне, где находится тело (3а, contracts §16): пресеты Feel.Lighting.Zones (значения строителя,
-- builder-lighting-shop.md), плавный переход Feel.Lighting.TweenTime с. Хаб и всё, что не задано в пресете, —
-- свет карты на момент старта клиента. Меняется только у этого клиента.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientStore = require(script.Parent.Parent.state.ClientStore)
local Feel = require(ReplicatedStorage.shared.config.Feel)

local ZoneLighting = {}

type Snapshot = {
    lighting: { [string]: any },
    atmosphere: { [string]: any }?,
    cc: { [string]: any }?,
    bloom: { [string]: any }?,
}

local hub: Snapshot? = nil
local current = -1

local function atmosphere(): Atmosphere?
    return Lighting:FindFirstChildOfClass("Atmosphere")
end

local function colorCorrection(): ColorCorrectionEffect?
    local cc = Lighting:FindFirstChild(Feel.Lighting.CCName)
    return if cc and cc:IsA("ColorCorrectionEffect") then cc else nil
end

local function bloom(): BloomEffect?
    return Lighting:FindFirstChildOfClass("BloomEffect")
end

local function snapshot(): Snapshot
    local a, cc, b = atmosphere(), colorCorrection(), bloom()
    return {
        lighting = {
            ClockTime = Lighting.ClockTime,
            Brightness = Lighting.Brightness,
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            ColorShift_Top = Lighting.ColorShift_Top,
        },
        atmosphere = if a then { Density = a.Density, Color = a.Color, Haze = a.Haze } else nil,
        cc = if cc
            then { TintColor = cc.TintColor, Saturation = cc.Saturation, Contrast = cc.Contrast }
            else nil,
        bloom = if b then { Intensity = b.Intensity } else nil,
    }
end

local function tween(inst: Instance, goal: { [string]: any })
    TweenService
        :Create(
            inst,
            TweenInfo.new(
                Feel.Lighting.TweenTime,
                Enum.EasingStyle.Sine,
                Enum.EasingDirection.InOut
            ),
            goal
        )
        :Play()
end

local function pick(value: any, fallback: any): any
    return if value ~= nil then value else fallback
end

local function apply(zone: number)
    local base = hub
    if not base or zone == current then
        return
    end
    current = zone
    local p: Feel.LightPreset = Feel.Lighting.Zones[zone] or ({} :: Feel.LightPreset)
    local L = base.lighting
    local lightGoal: { [string]: any } = {
        Brightness = pick(p.Brightness, L.Brightness),
        Ambient = pick(p.Ambient, L.Ambient),
        OutdoorAmbient = pick(p.OutdoorAmbient, L.OutdoorAmbient),
        ColorShift_Top = pick(p.ColorShiftTop, L.ColorShift_Top),
    }
    -- ClockTime не твиним через полночь — пресеты в пределах дня
    lightGoal.ClockTime = pick(p.ClockTime, L.ClockTime)
    tween(Lighting, lightGoal)
    local a, A = atmosphere(), base.atmosphere
    if a and A then
        tween(a, {
            Density = pick(p.AtmosphereDensity, A.Density),
            Color = pick(p.AtmosphereColor, A.Color),
            Haze = pick(p.AtmosphereHaze, A.Haze),
        })
    end
    local cc, C = colorCorrection(), base.cc
    if cc and C then
        tween(cc, {
            TintColor = pick(p.CCTint, C.TintColor),
            Saturation = pick(p.CCSaturation, C.Saturation),
            Contrast = pick(p.CCContrast, C.Contrast),
        })
    end
    local b, B = bloom(), base.bloom
    if b and B then
        tween(b, { Intensity = pick(p.BloomIntensity, B.Intensity) })
    end
end

-- Зона для света: в полёте/после остановки — зона тела, в хабе — 0 (хабовый свет).
local function zoneOf(s: ClientStore.State): number
    if s.phase == "Hub" or s.phase == "Riding" or s.phase == "Timing" then
        return 0
    end
    return if s.flight then math.max(s.flight.zoneIndex, 0) else current
end

function ZoneLighting.start()
    hub = snapshot()
    current = 0
    ClientStore.subscribe(function(s)
        apply(zoneOf(s))
    end)
end

-- Текущая зона света (для проверки в Studio).
function ZoneLighting.current(): number
    return current
end

return ZoneLighting
