--!strict
-- Данные VFX «Crash»: палитра, текстуры, бюджет по качеству, силы. Только числа и цвета — код в соседних модулях.
-- Прототип: текстуры — встроенные Roblox (rbxasset://textures/particles/*). Свои ч/б текстуры лежат в
-- assets/vfx/*.png (gen_textures.py); после загрузки в Roblox вписать id в Custom — модули подхватят сами.

local Config = {}

-- Встроенные текстуры движка (есть в любом клиенте, проверены ContentProvider в Studio).
local BUILTIN = {
    Sparkle = "rbxasset://textures/particles/sparkles_main.dds", -- 4-лучевая звёздочка
    Spark = "rbxasset://textures/particles/fire_sparks_main.dds", -- россыпь искорок
    Smoke = "rbxasset://textures/particles/smoke_main.dds",
    SmokeBig = "rbxasset://textures/particles/explosion01_smoke_main.dds",
    Fire = "rbxasset://textures/particles/fire_main.dds",
    Core = "rbxasset://textures/particles/explosion01_core_main.dds", -- ядро вспышки
    Implosion = "rbxasset://textures/particles/explosion01_implosion_main.dds",
    Shock = "rbxasset://textures/particles/explosion01_shockwave_main.dds", -- кольцо
    Glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
}

-- Свои текстуры (assets/vfx/*.png). Пусто = берётся встроенная замена из Fallback.
Config.Custom = {
    glow = "",
    star = "",
    spark = "",
    ring = "",
    burst = "",
    puff = "",
    speedline = "",
    flame = "",
} :: { [string]: string }

-- Подобрано по галерее встроенных текстур в Studio (галерея снята в Studio, см. vfx-stage1.md):
-- Implosion — мягкий белый шар (ядро вспышки), Sparkle — чёткая звезда, Shock — мягкое кольцо,
-- Smoke — мягкий клуб. Своих черт-искр среди встроенных нет: искры — звезда, вытянутая по скорости.
local FALLBACK: { [string]: string } = {
    glow = BUILTIN.Implosion,
    star = BUILTIN.Sparkle,
    spark = BUILTIN.Sparkle,
    ring = BUILTIN.Shock,
    burst = BUILTIN.Sparkle,
    puff = BUILTIN.Smoke,
    speedline = BUILTIN.Sparkle,
    flame = BUILTIN.Fire,
}

Config.Builtin = BUILTIN

function Config.texture(key: string): string
    local custom = Config.Custom[key]
    if custom and custom ~= "" then
        return custom
    end
    return FALLBACK[key] or (BUILTIN :: any)[key] or BUILTIN.Sparkle
end

-- Палитра (тёплая «Свалка»/лес/шахта; ядро всегда почти белое → насыщенный → тёмный край).
Config.Color = {
    White = Color3.fromRGB(255, 255, 255),
    HotCore = Color3.fromRGB(255, 250, 230),
    SparkHot = Color3.fromRGB(255, 236, 160),
    SparkMid = Color3.fromRGB(255, 160, 60),
    SparkEnd = Color3.fromRGB(200, 60, 20),
    Bone = Color3.fromRGB(255, 252, 240),
    BoneShade = Color3.fromRGB(230, 220, 200),
    Crit = Color3.fromRGB(255, 214, 70),
    CritHot = Color3.fromRGB(255, 255, 210),
    Sand = Color3.fromRGB(226, 196, 140),
    SandDark = Color3.fromRGB(170, 140, 95),
    Dirt = Color3.fromRGB(140, 110, 80),
    Leaf = Color3.fromRGB(96, 170, 70),
    LeafDark = Color3.fromRGB(60, 120, 50),
    LeafYellow = Color3.fromRGB(190, 190, 70),
    Stone = Color3.fromRGB(140, 128, 115),
    StoneDark = Color3.fromRGB(90, 82, 74),
    Wood = Color3.fromRGB(196, 150, 96),
    WoodDark = Color3.fromRGB(130, 90, 55),
    Rubber = Color3.fromRGB(40, 40, 44),
    Cardboard = Color3.fromRGB(190, 150, 100),
    Honey = Color3.fromRGB(255, 190, 40),
    Bee = Color3.fromRGB(250, 200, 30),
    Glass = Color3.fromRGB(200, 240, 255),
    Plastic = Color3.fromRGB(255, 120, 40),
    Metal = Color3.fromRGB(150, 150, 160),
    Water = Color3.fromRGB(150, 210, 255),
    Bounce = Color3.fromRGB(120, 230, 255),
    Boost = Color3.fromRGB(120, 255, 200),
    Smoke = Color3.fromRGB(70, 66, 62),
    SmokeLight = Color3.fromRGB(160, 155, 150),
    Fire = Color3.fromRGB(255, 140, 30),
    FireHot = Color3.fromRGB(255, 230, 120),
}

-- Множитель силы эффектов машины по редкости (contracts §3) + оттенок искр у редких.
Config.Rarity = {
    Common = { scale = 1.0, tint = nil :: Color3? },
    Rare = { scale = 1.15, tint = nil :: Color3? },
    Epic = { scale = 1.3, tint = Color3.fromRGB(190, 120, 255) },
    Legendary = { scale = 1.5, tint = Color3.fromRGB(255, 200, 60) },
    Mythic = { scale = 1.75, tint = Color3.fromRGB(255, 80, 200) },
    Secret = { scale = 2.0, tint = Color3.fromRGB(80, 255, 230) },
}

-- Цвет комбо-шага по множителю серии (×2/×3/×5).
Config.ComboColor = {
    [2] = Color3.fromRGB(255, 230, 90),
    [3] = Color3.fromRGB(255, 150, 40),
    [5] = Color3.fromRGB(255, 70, 160),
} :: { [number]: Color3 }

-- Бюджет по качеству. High — ПК, Low — телефон/слабое железо (меньше частиц, без света, без следов).
export type Tier = "High" | "Low"
Config.Budget = {
    High = {
        particleMult = 1.0,
        particlesPerSec = 900, -- мягкий лимит: выше — частицы режутся пропорционально
        debrisMax = 60, -- одновременных кинематических осколков
        lights = 4,
        trails = 8, -- следы у оторванных деталей
        shockwaves = true,
        speedLines = true,
        engineFire = true,
    },
    Low = {
        particleMult = 0.4,
        particlesPerSec = 250,
        debrisMax = 14,
        lights = 0,
        trails = 2,
        shockwaves = true,
        speedLines = false,
        engineFire = true,
    },
}

-- Порог FPS, ниже которого авто-режим переходит на Low (скользящее среднее).
Config.AutoLowFps = 42

-- Сила удара → масштаб эффекта (strength от кодера 0.5..1.5; impact — studs/s).
Config.Strength = {
    Min = 0.4,
    Max = 1.8,
    ImpactRef = 120, -- impact этой величины = масштаб 1
}

-- Машина: сколько оторванных деталей до дыма и до огня из моторного отсека (до конца захода).
Config.Car = {
    SmokeAfterParts = 2,
    FireAfterParts = 4,
    WreckFadeAfterStop = 6, -- с: огонь/дым гаснут после конца захода, если машина ещё есть
}

-- Скоростные линии (speed_loop): от какой скорости тела и до какой — полная плотность.
Config.SpeedLines = {
    MinSpeed = 110,
    FullSpeed = 200,
    MaxRate = 60,
}

return Config
