--!strict
-- Параметры ощущения (камера, тряска, вспышки). Не баланс, но тоже данные — меняются без кода.

local Feel = {}

Feel.Camera = {
    BaseFov = 70,
    RideMaxFovBoost = 14, -- поле зрения растёт со скоростью машины (GDD 4.1)
    RideBack = 13,
    RideUp = 5.5,
    RideLookAhead = 12,
    -- Б5: тело — главный объект кадра. Дистанция 9 → 12 studs (с подъёмом 4 — итого ~10–13) с ростом скорости.
    FlightDistMin = 9,
    FlightDistMax = 12,
    FlightDistSpeed = 200, -- при этой скорости дистанция максимальна
    FlightUp = 4,
    MinDistance = 4.5, -- камера никогда не ближе к телу (иначе поднимается над ним)
    FlightFovBoost = 12,
    FlightFovSpeed = 160, -- при этой скорости буст FOV максимален
    FollowSharpness = 12, -- экспоненциальное сглаживание следования (больше = жёстче)
    MaxLagFactor = 1.3, -- камера не отстаёт дальше, чем дистанция × это (на резких разгонах)
    DirSharpness = 2.5, -- как быстро камера поворачивается за направлением полёта
    WallPadding = 1.2, -- отступ камеры от стены
    OrbitRadius = 10,
    OrbitHeight = 5,
    OrbitSpeed = 0.9, -- рад/с
    -- 3а: лёгкий крен камеры на кувырках — по угловой скорости торса вокруг оси взгляда
    TumbleRollGain = 1.2, -- градусов крена на 1 рад/с вращения
    TumbleRollMax = 7, -- градусы
    TumbleRollSharpness = 4, -- сглаживание крена
}

-- 3а: замедление времени на сильных ударах (для своего тела и машины, гравитация только у себя)
-- [Предложение]. Срабатывает на CRIT или ударе с Δv ≥ MinImpact, не чаще Cooldown.
Feel.SlowMo = {
    MinImpact = 140, -- studs/s
    Scale = 0.35, -- скорость времени
    Duration = 0.45, -- с (реального времени)
    Cooldown = 4, -- с между замедлениями
    CamDistMult = 0.6, -- камера подлетает: дистанция × это
    CamLead = 4, -- studs: взгляд чуть впереди тела по скорости
    CamBlend = 8, -- как быстро камера подлетает/отлетает
}

-- 3а: как часто слать скорость тела звуковому агенту (Feedback id speed_loop), Гц
Feel.SpeedLoopRate = 10

-- 3а: свет по зоне, где находится тело (значения — builder-lighting-shop.md). Хаб — свет карты
-- на момент старта клиента. Поле не задано — берётся хабовое значение. Переход TweenTime с.
export type LightPreset = {
    ClockTime: number?,
    Brightness: number?,
    Ambient: Color3?,
    OutdoorAmbient: Color3?,
    ColorShiftTop: Color3?,
    AtmosphereDensity: number?,
    AtmosphereColor: Color3?,
    AtmosphereHaze: number?,
    CCTint: Color3?,
    CCSaturation: number?,
    CCContrast: number?,
    BloomIntensity: number?,
}
Feel.Lighting = {
    TweenTime = 1,
    CCName = "GoldenHourCC", -- ColorCorrection строителя в Lighting
    Zones = {
        [1] = { -- Junkyard
            ClockTime = 16.0,
            AtmosphereDensity = 0.32,
            AtmosphereColor = Color3.fromRGB(255, 210, 160),
            AtmosphereHaze = 1.6,
            ColorShiftTop = Color3.fromRGB(255, 200, 140),
            CCTint = Color3.fromRGB(255, 236, 215),
            CCSaturation = 0.15,
            CCContrast = 0.10,
        },
        [2] = { -- Forest
            ClockTime = 15.5,
            AtmosphereDensity = 0.25,
            AtmosphereColor = Color3.fromRGB(230, 240, 200),
            AtmosphereHaze = 0.8,
            ColorShiftTop = Color3.fromRGB(255, 236, 190),
            CCTint = Color3.fromRGB(245, 255, 235),
            CCSaturation = 0.18,
            CCContrast = 0.06,
        },
        [3] = { -- Old Mine
            Brightness = 1,
            Ambient = Color3.fromRGB(40, 32, 26),
            OutdoorAmbient = Color3.fromRGB(60, 50, 40),
            AtmosphereDensity = 0.45,
            AtmosphereColor = Color3.fromRGB(90, 70, 50),
            AtmosphereHaze = 2.5,
            ColorShiftTop = Color3.fromRGB(255, 190, 120),
            CCTint = Color3.fromRGB(255, 225, 190),
            CCSaturation = -0.05,
            CCContrast = 0.15,
        },
        -- 01.11: порядок зон §26 (4 Crystal, 5 Lost City, 6 Ice); 7–8 — значения строителя (builder-zones-4-8.md)
        [4] = { -- Crystal Caves
            Ambient = Color3.fromRGB(60, 40, 90),
            AtmosphereDensity = 0.40,
            AtmosphereColor = Color3.fromRGB(120, 80, 170),
            AtmosphereHaze = 2.0,
            ColorShiftTop = Color3.fromRGB(180, 120, 255),
            CCTint = Color3.fromRGB(235, 220, 255),
            CCSaturation = 0.25,
            CCContrast = 0.12,
        },
        [5] = { -- Lost City
            ClockTime = 17.5,
            AtmosphereDensity = 0.35,
            AtmosphereColor = Color3.fromRGB(255, 210, 140),
            AtmosphereHaze = 2.0,
            ColorShiftTop = Color3.fromRGB(255, 200, 120),
            CCTint = Color3.fromRGB(255, 238, 210),
            CCSaturation = 0.10,
            CCContrast = 0.10,
        },
        [6] = { -- Ice Caves
            ClockTime = 13,
            AtmosphereDensity = 0.35,
            AtmosphereColor = Color3.fromRGB(200, 230, 255),
            AtmosphereHaze = 1.2,
            ColorShiftTop = Color3.fromRGB(200, 230, 255),
            CCTint = Color3.fromRGB(230, 245, 255),
            CCSaturation = -0.05,
            CCContrast = 0.08,
        },
        [7] = { -- Magma
            Brightness = 1,
            Ambient = Color3.fromRGB(70, 30, 20),
            OutdoorAmbient = Color3.fromRGB(90, 40, 25),
            AtmosphereDensity = 0.45,
            AtmosphereColor = Color3.fromRGB(120, 40, 20),
            AtmosphereHaze = 2.5,
            ColorShiftTop = Color3.fromRGB(255, 120, 50),
            CCTint = Color3.fromRGB(255, 220, 200),
            CCSaturation = 0.15,
            CCContrast = 0.15,
        },
        [8] = { -- Core: тёмное небо (ClockTime 22 — твин идёт через закат, не через полдень) [Предложение кодера]
            ClockTime = 22,
            Brightness = 1.5,
            Ambient = Color3.fromRGB(50, 40, 90),
            OutdoorAmbient = Color3.fromRGB(70, 60, 120),
            AtmosphereDensity = 0.20,
            AtmosphereColor = Color3.fromRGB(40, 30, 80),
            AtmosphereHaze = 1.0,
            ColorShiftTop = Color3.fromRGB(255, 200, 255),
            CCTint = Color3.fromRGB(240, 230, 255),
            CCSaturation = 0.30,
            CCContrast = 0.10,
        },
    } :: { [number]: LightPreset },
}

-- 01.11: амбиентная анимация ориентиров карты (клиент, fx/AmbientAnim). Теги и атрибуты — contracts
-- (coder-zones-4-8.md). Атрибут на объекте важнее этих значений по умолчанию.
Feel.Ambient = {
    Range = 900, -- studs: дальше этого от камеры (+ радиус объекта) объект не анимируется
    CheckInterval = 0.5, -- с: как часто пересчитывать, какие объекты рядом
    SwingAmplitude = 15, -- градусы
    SwingPeriod = 3.5, -- с
    SpinSpeed = 12, -- градусов/с
    BobAmplitude = 1.5, -- studs
    BobPeriod = 4, -- с
    PulseScale = 0.06, -- доля размера (1 … 1.06)
    PulsePeriod = 1.6, -- с
    PulseLight = 0.5, -- доля яркости источников света внутри (±50 %)
}

Feel.Shake = {
    Decay = 1.6, -- травма в секунду
    MaxOffset = 1.2, -- studs
    MaxRoll = 4, -- градусы
    Frequency = 18,
}

Feel.Flash = {
    ImpactBrightness = 0.35,
    ImpactTime = 0.25,
    PerfectTint = Color3.fromRGB(190, 255, 190),
}

-- Травма тряски по событиям (studio-game-feel A: сила по важности события)
Feel.Trauma = {
    launch_impact = 0.6, -- умножается на силу редкости
    timing_perfect = 0.25,
    timing_good = 0.12,
    body_hit_light = 0.12,
    body_hit_heavy = 0.35,
    bone_break = 0.2,
    bounce = 0.2,
    boost = 0.15,
    brake = 0.1,
    ["break"] = 0.18,
    stop_catch = 0.2,
    case_pickup = 0.15,
    separation = 0.5, -- умножается на силу редкости
    bumper = 0.15,
    car_part = 0.12,
    car_hit = 0.08,
    zone_unlock = 0.2,
    slowmo_start = 0.3,
    crit = 0.35,
    combo_step = 0.12,
    -- способности (studio-game-feel A: старт — среднее, удар/катапульта — крупное)
    ability_ready = 0,
    ability_couch_rocket_start = 0.45,
    ability_couch_rocket_hit = 0.5, -- катапульта с дивана
    ability_couch_rocket_end = 0,
    ability_second_chance_start = 0.3, -- щупальце схватило
    ability_second_chance_hit = 0.55, -- бросок
    ability_second_chance_end = 0,
    ability_water_cannon_start = 0.25,
    ability_water_cannon_hit = 0.15, -- струя достала тело
    ability_water_cannon_end = 0,
}

return Feel
