--!strict
-- Тюнинг катсцены «Crash-test» (docs/case-opening-variants.md §2–§3 B, contracts §25). Все цифры здесь,
-- а не в коде режиссёра. Длительности полной версии — §2.4 (Common ~3 с … Exclusive ~9 с, мутация +1,2 с).

local Config = {}

-- Цвета редкостей §2.1 (единые для ламп, сопла, дыма, столба).
Config.Colors = {
    Common = Color3.fromHex("B8BEC6"),
    Uncommon = Color3.fromHex("7BE04A"),
    Rare = Color3.fromHex("3FA9FF"),
    Epic = Color3.fromHex("B04BFF"),
    Legendary = Color3.fromHex("FFC21A"),
    Mythic = Color3.fromHex("FF3B3B"),
    Exclusive = Color3.fromHex("18D49A"),
    Secret = Color3.fromHex("FFFFFF"),
} :: { [string]: Color3 }
Config.ExclusiveAccent = Color3.fromHex("FFD34D")
Config.LampOff = Color3.fromRGB(104, 112, 128)

-- Ступень лесенки (лампа 1..6) по редкости. Exclusive/Secret — верхняя лампа своим цветом.
Config.Step = {
    Common = 1,
    Uncommon = 2,
    Rare = 3,
    Epic = 4,
    Legendary = 5,
    Mythic = 6,
    Exclusive = 6,
    Secret = 6,
} :: { [string]: number }
Config.StepRarity = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- Длинная версия (таран под тентом, пролом стены, столб света).
Config.Long = { Mythic = true, Exclusive = true, Secret = true } :: { [string]: boolean }
-- Полная версия обязательна один раз для первой машины этих редкостей (§2.5).
Config.FirstFull =
    { Legendary = true, Mythic = true, Exclusive = true, Secret = true } :: { [string]: boolean }

-- Сани по редкости: Common — тележка, обычные — ракетные сани, длинная версия — таран.
Config.SledFor = function(rarity: string): string
    if rarity == "Common" then
        return "RocketSled_Common"
    elseif Config.Long[rarity] then
        return "Ram_Mythic"
    end
    return "RocketSled"
end

-- Биты полной версии, секунды. runup — минимум; лесенка удлиняет его, если ступеней много.
export type Beats = {
    prep: number, -- кат в бокс, табло, свет
    hold: number, -- длинная версия: пауза-«затяжка» с сиреной и сдёргиванием тента
    runup: number, -- разгон (лесенка цвета)
    runStart: number, -- с какого расстояния (studs) до точки удара стартуют сани
    impact: number, -- удар в слоумо (реальное время кадра)
    wall: number, -- длинная версия: таран проламывает стену, за ней столб
    reveal: number, -- машина выезжает из дыма силуэтом и заливается цветом
    hero: number, -- Cam_Hero до передачи карточке (карточка поверх)
}
Config.Beats = {
    Common = {
        prep = 0.3,
        hold = 0,
        runup = 1.0,
        runStart = 16,
        impact = 0.35,
        wall = 0,
        reveal = 0.75,
        hero = 0.6,
    },
    Uncommon = {
        prep = 0.35,
        hold = 0,
        runup = 1.3,
        runStart = 49.5,
        impact = 0.4,
        wall = 0,
        reveal = 0.8,
        hero = 0.65,
    },
    Rare = {
        prep = 0.4,
        hold = 0,
        runup = 1.6,
        runStart = 49.5,
        impact = 0.45,
        wall = 0,
        reveal = 0.85,
        hero = 0.7,
    },
    Epic = {
        prep = 0.4,
        hold = 0,
        runup = 2.2,
        runStart = 49.5,
        impact = 0.5,
        wall = 0,
        reveal = 0.9,
        hero = 1.0,
    },
    Legendary = {
        prep = 0.45,
        hold = 0,
        runup = 2.9,
        runStart = 49.5,
        impact = 0.6,
        wall = 0,
        reveal = 1.0,
        hero = 1.55,
    },
    Mythic = {
        prep = 0.45,
        hold = 1.6,
        runup = 2.6,
        runStart = 49.5,
        impact = 0.55,
        wall = 1.0,
        reveal = 1.0,
        hero = 0.8,
    },
    Exclusive = {
        prep = 0.45,
        hold = 1.8,
        runup = 2.7,
        runStart = 49.5,
        impact = 0.55,
        wall = 1.0,
        reveal = 1.1,
        hero = 0.9,
    },
} :: { [string]: Beats }

Config.LadderStep = 0.6 -- с, одна ступень лесенки
Config.UpgradeBreath = 0.3 -- «задержка дыхания» перед первой ступенью выше кейса
Config.MutationPause = 0.4 -- пауза после карточки перед битом мутации
Config.MutationBeat = 1.2 -- бит мутации
Config.SkipAfter = 0.6 -- пропуск по тапу доступен с этой секунды
Config.CardAutoClose = 4.0 -- если UI не взял карточку (holdCard), камера сама возвращается через N с
Config.CardSafetyClose = 30 -- даже при holdCard — страховка от вечной катсцены
Config.SlowMoScale = 0.25 -- удар: время ×k
Config.SlowMoReal = 0.5 -- удар: сколько реальных секунд длится слоумо (физика)

-- Fast Open (§2.5): Common/Uncommon короткой версией без смены камеры, когда открыто кейсов > N.
Config.FastOpen =
    { enabledAfterCases = 10, rarities = { Common = true, Uncommon = true }, duration = 1.5 }

-- Переходы и кадр.
Config.FlashIn = 0.18 -- белая вспышка-переход в бокс / обратно
Config.LetterboxFrac = 0.11 -- высота полос (доля экрана)
Config.ShakeImpact = 0.75 -- травма на удар (Feedback.addTrauma)
Config.FovRunupBoost = 25 -- Cam_Side: FOV 60 → 85 к концу разгона

-- Cam_Hero: +FOV на каждый stud длины машины сверх 9 (не больше HeroFovMaxExtra).
Config.HeroFovPerStud = 1.2
Config.HeroFovMaxExtra = 12

-- Поворот машины относительно RevealSpot (если у моделей нос не по LookVector пивота — 180).
Config.VehicleYaw = 0

-- Мир (соседи): плейсхолдер столба света, пока VFX-агент не сделал `case_open_world`.
Config.WorldPlaceholder = false
Config.WorldPillarTime = { default = 2.5, long = 10 } -- длинная версия — столб 10 с (§2.4)

-- Только Studio: BindableEvent для принудительного проигрыша (тест редкостей/мутаций).
Config.DevHookName = "DbgCaseCutscene"

return Config
