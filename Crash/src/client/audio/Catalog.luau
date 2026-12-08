--!strict
-- Каталог звуков (зона звукового агента). Источник правды по asset id и громкостям.
-- Все звуки — из Creator Store, бесплатные для любых опытов: Pro Sound Effects и APM Music
-- (лицензированы Roblox для всех опытов) и звуки, загруженные аккаунтом Roblox.
-- Для прослушивания в Studio те же звуки лежат шаблонами в SoundService.Game.Library
-- (имя = ключ ниже). Громкость шаблона в Studio имеет приоритет над `volume` здесь —
-- можно подкручивать микс прямо в Studio без кода.

export type Group = "Music" | "SFX" | "Voice" | "UI"
export type SoundDef = {
    ids: { number }, -- вариации; выбирается случайная, не повторяя предыдущую
    volume: number,
    group: Group,
    pitch: { number }?, -- {min, max}: случайный PlaybackSpeed (по умолчанию 0.93..1.07)
    maxVoices: number?, -- сколько копий этого ключа звучит одновременно (по умолчанию 3)
    cooldown: number?, -- минимум секунд между запусками этого ключа
    looped: boolean?,
}

local Catalog = {}

-- Лимит одновременно звучащих разовых звуков (SFX + Voice + UI).
Catalog.MaxVoices = 24

-- Громкости групп (0..1). Музыка тише всего, чтобы удары читались.
Catalog.GroupVolume = {
    Music = 0.45,
    SFX = 0.9,
    Voice = 0.85,
    UI = 0.7,
} :: { [string]: number }

export type MusicDef = { id: number, volume: number }

Catalog.Sounds = {
    -- ===== Тело: кости =====
    bone_crack = { -- сухой хруст, основной
        ids = { 9113542694, 9113538757, 9113542363, 9113542856, 9113540932, 9113542386 },
        volume = 0.9,
        group = "SFX",
        maxVoices = 4,
        cooldown = 0.04,
    },
    bone_squish = { -- влажный хруст — слой на сильных ударах
        ids = { 9119559518, 9119559825, 9119560180, 9119558965 },
        volume = 0.7,
        group = "SFX",
        maxVoices = 2,
    },
    skull_bonk = { -- череп: звонкий «бонк» + глухой удар головой
        ids = { 9125740641, 9125740434, 9125740351 },
        volume = 0.75,
        group = "SFX",
        maxVoices = 2,
        pitch = { 0.95, 1.12 },
    },
    skull_thud = {
        ids = { 9114788613, 9114788414, 9114788269 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 2,
    },
    -- ===== CRIT: слоёный «смачный» удар =====
    crit_boom = {
        ids = { 9113551983, 9113551901 },
        volume = 1,
        group = "SFX",
        maxVoices = 2,
        pitch = { 0.85, 0.95 },
    },
    crit_whomp = {
        ids = { 9119884803, 9119886875, 9119887147 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 1,
    },
    crit_punch = {
        ids = { 9113564874, 9118167124 },
        volume = 1,
        group = "SFX",
        maxVoices = 2,
    },
    -- ===== Тело: удары =====
    body_light = {
        ids = { 9113472109, 9113474578, 9113473249, 9113513328 },
        volume = 0.55,
        group = "SFX",
        maxVoices = 3,
        cooldown = 0.06,
    },
    body_heavy = {
        ids = { 9113525643, 9113525391, 9113524447, 9113564874 },
        volume = 0.9,
        group = "SFX",
        maxVoices = 3,
        cooldown = 0.05,
    },
    -- ===== Материалы (слой поверх удара тела) =====
    mat_metal = {
        ids = { 9116673678, 9119072660, 9118269934, 9125672726 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.07,
    },
    mat_wood = {
        ids = { 9120888980, 9126267420, 9120808574, 9113225986 },
        volume = 0.65,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.07,
    },
    mat_rubber = {
        ids = { 9120068050, 9113330461, 9126138205 },
        volume = 0.65,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.07,
    },
    mat_stone = {
        ids = { 9125869504, 9118617342, 9125869138, 9118612665 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.07,
    },
    mat_ground = {
        ids = { 9114109952, 9118616114, 9118598279, 9118597462 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.07,
    },
    mat_glass = {
        ids = { 9114591567, 9114592102, 9114592867 },
        volume = 0.55,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.1,
    },
    -- ===== Препятствия =====
    bounce_spring = { -- батут: пружина…
        ids = { 12222124 },
        volume = 0.9,
        group = "SFX",
        maxVoices = 2,
        pitch = { 0.9, 1.1 },
        cooldown = 0.15,
    },
    bounce_whistle = { -- …и мультяшная свистулька
        ids = { 9119197913, 9119198140, 9119198150, 9119198132, 9119197896 },
        volume = 0.55,
        group = "SFX",
        maxVoices = 1,
        cooldown = 0.25,
    },
    boost_zoom = {
        ids = { 9125648149, 9125647922 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.15,
    },
    boost_whoosh = {
        ids = { 9126229255, 9120704978 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.15,
    },
    break_wood = {
        ids = { 9120957636, 9120828793 },
        volume = 0.75,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.08,
    },
    break_stone = {
        ids = { 9125869797, 9125869505 },
        volume = 0.7,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.08,
    },
    stop_thud = {
        ids = { 9116329927, 9116329674 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 1,
    },
    -- ===== Разделение с машиной и машина =====
    sep_whoosh = {
        ids = { 9126228631 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 1,
    },
    sep_crash = {
        ids = { 9116546593, 9116546968, 9116547037 },
        volume = 0.75,
        group = "SFX",
        maxVoices = 1,
    },
    car_hit = {
        ids = { 9116771817, 9116773463, 9116774413, 9120386657 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 2,
        cooldown = 0.12,
    },
    car_part = {
        ids = { 9118201103, 9116673944, 9118201789 },
        volume = 0.7,
        group = "SFX",
        maxVoices = 3,
        cooldown = 0.06,
    },
    car_ring = { -- «звон» отлетевшей железки
        ids = { 9125362690, 9113133597 },
        volume = 0.35,
        group = "SFX",
        maxVoices = 2,
        pitch = { 0.9, 1.25 },
    },
    -- ===== Комбо / слоумо =====
    combo_step = { -- тон ступени: высота задаётся кодом (каждая ступень выше)
        ids = { 16480570986 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 2,
        pitch = { 1, 1 },
    },
    slowmo_down = {
        ids = { 9117869243, 9117869522 },
        volume = 0.7,
        group = "SFX",
        maxVoices = 1,
        pitch = { 0.8, 0.9 },
    },
    slowmo_swell = { -- обратный «вдох» к концу замедления
        ids = { 9118158113, 9118158252 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 1,
    },
    -- ===== Голос (без мата, мультяшно) =====
    voice_ow = {
        ids = {
            79348298352567, -- Roblox «Official OOF»
            12222058, -- Roblox «Kid saying Ouch»
            12222242, -- Roblox «uuhhh»
            9120415873, -- Video Game Effects: fight vocals, getting hit
            9120416464,
            9120416665,
            9120416894,
            9120417141,
            9120417632,
        },
        volume = 0.75,
        group = "Voice",
        maxVoices = 1,
        pitch = { 1.05, 1.25 }, -- чуть выше — мультяшнее
    },
    voice_yell = { -- большой вскрик на CRIT
        ids = { 9125652949, 9125652963, 9125652432 },
        volume = 0.65,
        group = "Voice",
        maxVoices = 1,
        pitch = { 1.1, 1.3 },
    },
    -- ===== Петли =====
    wind_loop = {
        ids = { 9125742262 },
        volume = 0, -- громкость задаёт скорость
        group = "SFX",
        looped = true,
    },
    engine_loop = {
        ids = { 9112787518 },
        volume = 0,
        group = "SFX",
        looped = true,
    },
    -- ===== Тайминг =====
    timing_tick = {
        ids = { 16480551554 },
        volume = 0.45,
        group = "SFX",
        maxVoices = 2,
        pitch = { 1, 1 },
    },
    timing_perfect = {
        ids = { 15675043410 },
        volume = 0.9,
        group = "SFX",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    timing_good = {
        ids = { 17208396156 },
        volume = 0.75,
        group = "SFX",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    timing_miss = {
        ids = { 17208353912 },
        volume = 0.6,
        group = "SFX",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    -- ===== Деньги =====
    coin_ding = {
        ids = { 127645268874265, 17208319162 },
        volume = 0.3,
        group = "UI",
        maxVoices = 3,
        cooldown = 0.08,
    },
    count_tick = {
        ids = { 16480580213, 16480580064 },
        volume = 0.3,
        group = "UI",
        maxVoices = 2,
        pitch = { 1, 1 },
    },
    cash_register = {
        ids = { 9113728648 },
        volume = 0.7,
        group = "UI",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    -- ===== Ворота (gate_break / gate_block) =====
    gate_shatter = { -- «силовое поле» лопается: стеклянный разлёт (PSE «Taillight Break», «Glass Breaks»)
        ids = { 9119913393, 9114592510, 9114592567 },
        volume = 0.8,
        group = "SFX",
        maxVoices = 2,
        pitch = { 0.85, 1.0 },
    },
    -- ===== Способности и катсцена =====
    water_jet = { -- струя водомёта (PSE «Fire Hose Turned On Off», «Water Squirt Big Hose Squirts»)
        ids = { 9114438570, 9120604420 },
        volume = 0.55,
        group = "SFX",
        maxVoices = 1,
    },
    party_sting = { -- короткий праздничный стинг (APM «Funtime Festival (e)», 5 с)
        ids = { 9043429563 },
        volume = 0.6,
        group = "UI",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    -- ===== UI =====
    ui_click = {
        ids = { 15675032796, 15675059323 },
        volume = 0.6,
        group = "UI",
        maxVoices = 2,
        cooldown = 0.03,
    },
    ui_hover = {
        ids = { 17208339919, 17208343514, 17208348006 },
        volume = 0.25,
        group = "UI",
        maxVoices = 1,
        cooldown = 0.05,
    },
    ui_open = {
        ids = { 15675024286, 15675028888 },
        volume = 0.45,
        group = "UI",
        maxVoices = 1,
    },
    ui_close = {
        ids = { 15674975792, 15675012262 },
        volume = 0.4,
        group = "UI",
        maxVoices = 1,
    },
    ui_buy = {
        ids = { 17208380755 },
        volume = 0.7,
        group = "UI",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    ui_error = {
        ids = { 17208353912 },
        volume = 0.55,
        group = "UI",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    case_open = {
        ids = { 9116421639, 9116421342, 9116421640 },
        volume = 0.75,
        group = "UI",
        maxVoices = 1,
    },
    case_pop = {
        ids = { 15675055424 },
        volume = 0.7,
        group = "UI",
        maxVoices = 1,
    },
    reveal_sting = {
        ids = { 15675043410 },
        volume = 0.8,
        group = "UI",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
    zone_unlock = {
        ids = { 9042409054 }, -- APM «Day Of The Election Sting 2» — фанфара
        volume = 0.7,
        group = "Music",
        maxVoices = 1,
        pitch = { 1, 1 },
    },
} :: { [string]: SoundDef }

-- Музыка (APM Music, лицензирована Roblox). Плавные переходы — Music.FadeTime.
-- zone1..zone8 — трек полёта по зоне (кроссфейд при смене зоны), hub — лобби и гараж, results — джингл итогов.
Catalog.Music = {
    hub = { id = 80257380636383, volume = 0.55 }, -- «Game Lobby», бодрая и лёгкая
    results = { id = 9045119921, volume = 0.8 }, -- «Mascot Party - Mnemonic1», короткий джингл 4 с
    zone1 = { id = 1842855160, volume = 0.7 }, -- Junkyard: «Run For Your Life», энергичная
    zone2 = { id = 1836352521, volume = 0.7 }, -- Forest: «Sunny Sights»
    zone3 = { id = 1839908728, volume = 0.7 }, -- Old Mine: «Strange But True», игривая-загадочная
    zone4 = { id = 1839909401, volume = 0.7 }, -- Crystal Caves: «Magical Journey»
    zone5 = { id = 1843241677, volume = 0.7 }, -- Lost City: «Mysterious Traveler»
    zone6 = { id = 9043416517, volume = 0.75 }, -- Ice Caves: «Circadian (b 60)», холодные струнные
    zone7 = { id = 9043277248, volume = 0.55 }, -- Magma: «Race Machine» (рок-стомп, 60 с)
    zone8 = { id = 9039798052, volume = 0.55 }, -- Core: «Kolos (b 60)» (эпик, индастриал)
} :: { [string]: MusicDef }
Catalog.ZoneCount = 8
Catalog.MusicFade = 1.2

return Catalog
