--!strict
-- Звук и музыка «Crash» (зона звукового агента, contracts §16): src/client/audio/** + SoundService.Game.
--
-- API:
--   Audio.play(id, data)            — событие отклика. Вызывается из Feedback.play кодера (id и data —
--                                     docs/reports/coder-stage3a.md), UI-агент зовёт напрямую ui_* id.
--   Audio.setGroupVolume(g, v)      — громкость группы "Music" | "SFX" | "Voice" | "UI" (0..1), для настроек.
--   Audio.getGroupVolume(g)
-- Музыка, ветер, мотор, тики тайминга, «дзынь» денег и касса в итогах идут сами по ClientStore
-- (Director) — им не нужны вызовы.
-- Таблица id → звуки — docs/reports/audio-stage1.md.

local Catalog = require(script.Catalog)
local Director = require(script.Director)
local Mixer = require(script.Mixer)
local StateSounds = require(script.StateSounds)

export type Data = { [string]: any }

local Audio = {}

local rng = Random.new()
local lastVoiceAt = -math.huge
local comboSteps = 0

-- Материал (Enum.Material.Name или атрибут Material) → слой звука.
local MATERIAL: { [string]: string } = {
    Metal = "mat_metal",
    CorrodedMetal = "mat_metal",
    DiamondPlate = "mat_metal",
    Foil = "mat_metal",
    Wood = "mat_wood",
    WoodPlanks = "mat_wood",
    Cardboard = "mat_wood",
    Rubber = "mat_rubber",
    Plastic = "mat_rubber",
    SmoothPlastic = "mat_rubber",
    Fabric = "mat_rubber",
    Leather = "mat_rubber",
    Rock = "mat_stone",
    Slate = "mat_stone",
    Granite = "mat_stone",
    Basalt = "mat_stone",
    Concrete = "mat_stone",
    Cobblestone = "mat_stone",
    Brick = "mat_stone",
    Pavement = "mat_stone",
    Marble = "mat_stone",
    Limestone = "mat_stone",
    Sandstone = "mat_stone",
    Asphalt = "mat_stone",
    Ice = "mat_stone",
    Glacier = "mat_stone",
    Grass = "mat_ground",
    LeafyGrass = "mat_ground",
    Ground = "mat_ground",
    Mud = "mat_ground",
    Sand = "mat_ground",
    Snow = "mat_ground",
    Pebble = "mat_ground",
    Salt = "mat_ground",
    Glass = "mat_glass",
    Neon = "mat_glass",
}

-- Редкость → ступень 0..6 (высота и сила фанфар).
local RARITY_RANK: { [string]: number } = {
    Common = 0,
    Uncommon = 1,
    Rare = 2,
    Epic = 3,
    Legendary = 4,
    Mythic = 5,
    Exclusive = 5,
    Secret = 6,
}

local function rankOf(d: Data): number
    local r = d.rarity
    return (type(r) == "string" and RARITY_RANK[r]) or 0
end

local function semis(n: number): number
    return 2 ^ (n / 12)
end

-- Колокольчик combo_step нужной высоты (полутоны от основного тона) — основа «музыкальных» стингов.
local function bell(semitones: number, volume: number?)
    Mixer.play("combo_step", { force = true, pitch = semis(semitones), volume = volume or 0.6 })
end

-- Арпеджио колокольчиков: ноты в полутонах, шаг по времени.
local function arpeggio(notes: { number }, gap: number, volume: number?)
    for i, n in notes do
        if i == 1 then
            bell(n, volume)
        else
            task.delay(gap * (i - 1), function()
                bell(n, volume)
            end)
        end
    end
end

local function later(t: number, fn: () -> ())
    task.delay(t, fn)
end

local function strength(d: Data): number
    local s = d.strength
    return if type(s) == "number" then s else 1
end

local function materialKey(d: Data): string?
    local m = d.material
    if type(m) ~= "string" then
        return nil
    end
    return MATERIAL[m]
end

-- Вскрик: не на каждый удар, с паузой, разные вариации подряд (Catalog не повторяет).
local function voice(kind: "ow" | "yell", s: number)
    local now = os.clock()
    local gap = if kind == "yell" then 0.9 else 1.6
    if now - lastVoiceAt < gap then
        return
    end
    if kind == "ow" then
        local chance = math.clamp((s - 0.6) * 0.8, 0.12, 0.6)
        if rng:NextNumber() > chance then
            return
        end
    end
    if Mixer.play(if kind == "yell" then "voice_yell" else "voice_ow") then
        lastVoiceAt = now
    end
end

local function impactLayers(d: Data, bodyKey: string, s: number, defaultMat: string?)
    Mixer.play(bodyKey, { volume = math.clamp(0.55 + 0.4 * s, 0.4, 1.2) })
    local mat = materialKey(d) or defaultMat
    if mat then
        Mixer.play(mat, { volume = math.clamp(0.5 + 0.4 * s, 0.4, 1.1) })
    end
end

local handlers: { [string]: (Data) -> () } = {}

handlers.bone_break = function(d)
    local s = strength(d)
    local k = math.clamp(s - 0.5, 0, 1) -- 0 слабый .. 1 сильный
    if d.bone == "Skull" then
        Mixer.play("skull_bonk", { volume = 0.8 + 0.3 * k })
        Mixer.play("skull_thud", { volume = 0.7 + 0.3 * k, pitchMul = 1.05 - 0.1 * k })
    else
        -- сильнее — громче и ниже
        Mixer.play("bone_crack", { volume = 0.7 + 0.4 * k, pitchMul = 1.08 - 0.2 * k })
        if k > 0.45 then
            Mixer.play("bone_squish", { volume = 0.5 + 0.4 * k, pitchMul = 1 - 0.1 * k })
        end
    end
    if not d.crit then
        voice("ow", s)
    end
end

handlers.crit = function(d)
    local s = strength(d)
    Mixer.play("crit_boom", { force = true })
    Mixer.play("crit_whomp", { force = true })
    Mixer.play("crit_punch", { force = true, volume = 1 })
    Mixer.play("bone_squish", { force = true, volume = 1, pitchMul = 0.85 })
    Mixer.duck(0.35, 0.5)
    voice("yell", s)
end

handlers.body_hit_light = function(d)
    impactLayers(d, "body_light", strength(d), nil)
end

handlers.body_hit_heavy = function(d)
    local s = strength(d)
    impactLayers(d, "body_heavy", s, "mat_ground")
    voice("ow", s)
end

handlers.bumper = function(d)
    impactLayers(d, "body_light", strength(d), "mat_rubber")
end

handlers.bounce = function(d)
    local s = strength(d)
    Mixer.play("bounce_spring", { volume = 0.8 + 0.2 * math.min(s, 1) })
    Mixer.play("bounce_whistle")
end

handlers.boost = function(_d)
    Mixer.play("boost_zoom")
    Mixer.play("boost_whoosh")
end

handlers.brake = function(d)
    impactLayers(d, "body_light", strength(d), nil)
end

handlers["break"] = function(d)
    local mat = materialKey(d)
    if mat == "mat_stone" then
        Mixer.play("break_stone")
    elseif mat == "mat_glass" then
        Mixer.play("mat_glass", { volume = 1.2 })
    elseif mat == "mat_metal" then
        Mixer.play("mat_metal", { volume = 1.1 })
        Mixer.play("car_ring")
    else
        Mixer.play("break_wood")
    end
    Mixer.play("body_light", { volume = 0.6 })
end

handlers.stop_catch = function(_d)
    Mixer.play("stop_thud")
    Mixer.play("body_heavy")
end

handlers.stop = function(_d)
    Mixer.play("stop_thud", { volume = 0.7 })
end

local function separation(d: Data)
    local s = strength(d)
    Mixer.play("sep_whoosh", { force = true })
    Mixer.play("sep_crash", { force = true, volume = 0.7 + 0.3 * math.min(s, 1) })
    Director.onSeparation()
end
handlers.separation = separation
handlers.launch_impact = separation

handlers.car_part = function(d)
    local s = strength(d)
    Mixer.play("car_part", { volume = 0.7 + 0.3 * math.min(s, 1.2) })
    Mixer.play("car_ring")
end

handlers.car_hit = function(d)
    Mixer.play("car_hit", { volume = 0.6 + 0.4 * math.min(strength(d), 1.2) })
end

-- Каждая ступень серии выше предыдущей (+4 полутона: 1 → 1.26 → 1.59 → 2.0 …).
handlers.combo_step = function(d)
    comboSteps += 1
    local MULT_STEP: { [number]: number } = { [2] = 1, [3] = 2, [5] = 3 }
    local step = (type(d.mult) == "number" and MULT_STEP[d.mult]) or comboSteps
    local pitch = 2 ^ ((math.max(step, 1) - 1) * 4 / 12)
    Mixer.play("combo_step", { force = true, pitch = math.min(pitch, 2.6) })
end

handlers.slowmo_start = function(d)
    local duration = if type(d.duration) == "number" then d.duration else 0.4
    Mixer.play("slowmo_down", { force = true })
    Mixer.slowDown(duration, 0.8)
    if duration > 0.45 then
        task.delay(duration - 0.4, function()
            Mixer.play("slowmo_swell", { force = true })
        end)
    end
end

handlers.speed_loop = function(d)
    Director.setFlightSpeed(if type(d.speed) == "number" then d.speed else 0)
end

handlers.timing_perfect = function(_d)
    Mixer.play("timing_perfect", { force = true })
    Director.onTimingPressed()
end

handlers.timing_good = function(_d)
    Mixer.play("timing_good", { force = true })
    Director.onTimingPressed()
end

handlers.timing_miss = function(_d)
    Mixer.play("timing_miss", { force = true })
    Director.onTimingPressed()
end

handlers.case_open = function(_d)
    Mixer.play("case_open", { force = true })
    task.delay(0.35, function()
        Mixer.play("case_pop", { force = true })
    end)
end

-- Фанфара показа выпавшей машины: тон и размах растут с редкостью.
local function reveal(d: Data)
    local r = rankOf(d)
    Mixer.play("reveal_sting", { force = true, pitch = semis(r * 2) })
    if r <= 1 then
        Mixer.play("case_pop", { force = true, volume = 0.8 })
    elseif r <= 3 then
        arpeggio({ 0, 4, 7 }, 0.09, 0.5)
    else
        Mixer.play("party_sting", { force = true })
        arpeggio({ 0, 4, 7, 12 }, 0.1, 0.55)
        if r >= 5 then
            Mixer.play("zone_unlock", { force = true, volume = 0.9 })
        end
        Mixer.duck(if r >= 5 then 0.3 else 0.4, if r >= 5 then 3 else 1.5)
    end
end
handlers.case_reveal = reveal
handlers.cs_reveal = reveal

handlers.zone_unlock = function(_d)
    Mixer.play("zone_unlock", { force = true })
    Mixer.duck(0.3, 2.5)
end

handlers.case_pickup = function(_d)
    Mixer.play("coin_ding", { force = true, pitch = 1.2 })
end
handlers.cash_collect = function(_d)
    Mixer.play("cash_register", { force = true })
end

-- UI-агент: итоги сам считает деньги — может управлять тиками кассы явно.
handlers.results_count_start = function(_d)
    Director.countStart(true)
end
handlers.results_count_end = function(_d)
    Director.countEnd()
end

-- ===== Ворота (coder-core-v3-stage1.md): разлёт силового поля и отскок от запертых =====
handlers.gate_break = function(d)
    local s = math.clamp(strength(d), 0.7, 1.3)
    Mixer.play("gate_shatter", { force = true, volume = 0.9 * s })
    Mixer.play("boost_whoosh", { force = true, volume = 0.9 })
    Mixer.play("crit_whomp", { force = true, volume = 0.55, pitchMul = 0.9 })
    arpeggio({ 7, 12 }, 0.07, 0.45) -- «прошёл!» — короткий восходящий звон
    Mixer.duck(0.6, 0.5)
end

handlers.gate_block = function(d)
    local s = math.clamp(strength(d), 0.7, 1.2)
    Mixer.play("timing_miss", { force = true, volume = 0.9, pitch = 0.8 })
    Mixer.play("stop_thud", { force = true, volume = 0.8 * s })
    Mixer.play("bounce_spring", { force = true, volume = 0.55, pitch = 0.75 })
end

-- Объявление на весь сервер (Legendary+): тихий колокол, чем реже редкость — тем выше и дольше.
handlers.rare_pull = function(d)
    local r = rankOf(d)
    local base = 0.3 + 0.06 * r
    arpeggio({ 0, 4, 7 }, 0.18, base)
    Mixer.play("reveal_sting", { force = true, pitch = semis(r * 2), volume = 0.4 })
    if d.mutation == "Rainbow" then
        arpeggio({ 12, 16, 19, 24 }, 0.1, base)
    end
    Mixer.duck(0.7, 1.5)
end

-- Серверный буст x2 и награды/покупки
handlers.server_boost = function(_d)
    Mixer.play("boost_zoom", { force = true, volume = 0.5 })
    arpeggio({ 0, 7, 12, 16 }, 0.09, 0.5)
    Mixer.play("party_sting", { force = true, volume = 0.8 })
end

handlers.purchase_success = function(_d)
    Mixer.play("ui_buy", { force = true })
    Mixer.play("case_pop", { force = true, volume = 0.7 })
    arpeggio({ 0, 4, 7, 12 }, 0.08, 0.45)
    Mixer.duck(0.6, 1.2)
end

handlers.claim_reward = function(_d)
    Mixer.play("case_pop", { force = true })
    arpeggio({ 4, 7, 12 }, 0.08, 0.45)
    Mixer.play("coin_ding", { force = true, pitch = 1.3 })
end

handlers.notice_success = function(_d)
    Mixer.play("timing_good", { force = true, volume = 0.7 })
end

-- ===== Способности (coder-abilities.md): ability_<fx>_<start|hit|end> =====
handlers.ability_ready = function(_d)
    Mixer.play("case_pop", { force = true, volume = 0.6 })
    bell(12, 0.5)
end

-- Couch Rocket: тяга идёт петлёй мотора (Director.setRocket) всё время поездки
handlers.ability_couch_rocket_start = function(_d)
    Mixer.play("boost_zoom", { force = true, volume = 1, pitchMul = 0.75 })
    Mixer.play("sep_whoosh", { force = true, volume = 0.8 })
    Mixer.play("crit_whomp", { force = true, volume = 0.7, pitchMul = 0.8 })
    Director.setRocket(true)
end
handlers.ability_couch_rocket_hit = function(_d)
    Director.setRocket(false)
    Mixer.play("bounce_spring", { force = true, volume = 1, pitch = 0.85 })
    Mixer.play("sep_whoosh", { force = true })
    Mixer.play("boost_zoom", { force = true })
    Mixer.play("sep_crash", { force = true, volume = 0.6 })
    Mixer.duck(0.5, 0.7)
end
handlers.ability_couch_rocket_end = function(_d)
    Director.setRocket(false)
    Mixer.play("slowmo_down", { force = true, volume = 0.5, pitch = 1.1 })
end

-- Second Chance (Kraken): щупальце хватает (влажный хлюп) и забрасывает
handlers.ability_second_chance_start = function(_d)
    Mixer.play("bone_squish", { force = true, volume = 1, pitchMul = 0.8 })
    Mixer.play("mat_rubber", { force = true, volume = 1, pitchMul = 0.7 })
    Mixer.play("slowmo_swell", { force = true, volume = 0.5 })
end
handlers.ability_second_chance_hit = function(_d)
    Mixer.play("bounce_spring", { force = true, volume = 1 })
    Mixer.play("bounce_whistle", { force = true })
    Mixer.play("sep_whoosh", { force = true, volume = 0.9 })
    Mixer.duck(0.6, 0.5)
end
-- Намеренная тишина: хвост эффекта даёт ветер полёта, а отдельный звук окончания был бы лишним шумом
handlers.ability_second_chance_end = function(_d) end
handlers.ability_water_cannon_end = function(_d) end

-- Water Cannon (Fire Truck): струя на старте, толчок на hit
handlers.ability_water_cannon_start = function(_d)
    Mixer.play("water_jet", { force = true, volume = 1 })
    Mixer.play("boost_whoosh", { force = true, volume = 0.7, pitchMul = 0.85 })
end
handlers.ability_water_cannon_hit = function(_d)
    Mixer.play("boost_zoom", { force = true, volume = 0.9 })
    Mixer.play("water_jet", { force = true, volume = 0.7, pitchMul = 1.2 })
end

-- ===== Катсцена открытия кейса (case-opening-variants.md §2.7) =====
-- Музыка гаража на время катсцены приглушена: cs_prep ставит duck на 8 с, cs_reveal / cs_skip возвращают.
handlers.cs_prep = function(_d)
    Mixer.play("slowmo_swell", { force = true, volume = 0.9, pitchMul = 0.8 })
    Mixer.play("crit_whomp", { force = true, volume = 0.4, pitchMul = 0.6 })
    Mixer.duck(0.35, 8)
end

-- Сирена тревоги «ту-у-ту»: четыре писка двух тонов, мультяшно (колокольчик combo_step)
handlers.cs_siren = function(_d)
    for i = 0, 3 do
        later(i * 0.24, function()
            bell(if i % 2 == 0 then 5 else -2, 0.75)
        end)
    end
    Mixer.play("timing_miss", { force = true, volume = 0.35, pitch = 1.4 })
end

handlers.cs_tarp_pull = function(_d)
    Mixer.play("boost_whoosh", { force = true, volume = 0.6, pitchMul = 1.3 })
    Mixer.play("mat_rubber", { force = true, volume = 0.7, pitchMul = 0.8 })
end

-- Ступенька лесенки цвета: «стук» + нота мажорной гаммы (Common → Mythic по шагам)
local MAJOR = { 0, 2, 4, 5, 7, 9, 11, 12 }
handlers.cs_ladder_step = function(d)
    local step = if type(d.step) == "number" then math.clamp(d.step, 1, #MAJOR) else 1
    Mixer.play("mat_metal", { force = true, volume = 0.7, pitchMul = 0.9 + 0.04 * step })
    bell(MAJOR[step], 0.8)
end

handlers.cs_upgrade = function(d)
    local step = if type(d.step) == "number" then d.step else 1
    Mixer.play("reveal_sting", { force = true, pitch = semis(step * 2), volume = 1 })
    Mixer.play("boost_zoom", { force = true, volume = 0.6, pitchMul = 1.2 })
    Mixer.play("crit_whomp", { force = true, volume = 0.5 })
end

handlers.cs_launch = function(_d)
    Mixer.play("boost_zoom", { force = true, volume = 1 })
    Mixer.play("sep_whoosh", { force = true })
    Mixer.play("boost_whoosh", { force = true, volume = 0.8 })
end

handlers.cs_impact = function(d)
    local s = math.clamp(strength(d), 0.6, 1.2)
    Mixer.play("crit_boom", { force = true })
    Mixer.play("sep_crash", { force = true, volume = 0.9 * s })
    Mixer.play("crit_punch", { force = true, volume = 0.9 })
    Mixer.duck(0.3, 4)
end

handlers.cs_wall_break = function(_d)
    Mixer.play("break_stone", { force = true, volume = 1 })
    Mixer.play("mat_stone", { force = true, volume = 1, pitchMul = 0.8 })
    Mixer.play("crit_whomp", { force = true, volume = 0.8, pitchMul = 0.8 })
    later(0.12, function()
        Mixer.play("break_stone", { force = true, volume = 0.8, pitchMul = 0.9 })
    end)
end

handlers.cs_pillar = function(d)
    Mixer.play("case_open", { force = true, volume = 0.9, pitchMul = 1.1 })
    Mixer.play("slowmo_swell", { force = true, volume = 0.6, pitchMul = 1.3 })
    Mixer.play("reveal_sting", { force = true, pitch = semis(rankOf(d) * 2), volume = 0.7 })
end

-- Мутация: у каждой свой звук. Gold — монетный звон, Neon — электро-гул, Rainbow — арфа
handlers.cs_mutation = function(d)
    local m = d.mutation
    if m == "Gold" then
        for i = 0, 5 do
            later(i * 0.07, function()
                Mixer.play("coin_ding", { force = true, pitch = semis(i * 2 + 4), volume = 1.4 })
            end)
        end
        Mixer.play("cash_register", { force = true, volume = 0.5 })
    elseif m == "Neon" then
        Mixer.play("car_ring", { force = true, volume = 1.6, pitch = 1.8 })
        Mixer.play("slowmo_swell", { force = true, volume = 0.8, pitchMul = 1.5 })
        Mixer.play("boost_zoom", { force = true, volume = 0.6, pitchMul = 1.5 })
    elseif m == "Rainbow" then
        arpeggio({ 0, 2, 4, 7, 9, 12, 14, 16, 19, 24 }, 0.07, 0.7)
        Mixer.play("party_sting", { force = true })
        Mixer.play("reveal_sting", { force = true, pitch = 2, volume = 0.8 })
    else
        Mixer.play("reveal_sting", { force = true, volume = 0.6 })
    end
end

handlers.cs_drive_out = function(_d)
    Mixer.play("boost_zoom", { force = true, volume = 0.6, pitchMul = 0.7 })
    Mixer.play("mat_rubber", { force = true, volume = 0.5 })
end

handlers.cs_confetti = function(_d)
    Mixer.play("party_sting", { force = true, volume = 0.9 })
    for i = 0, 2 do
        later(i * 0.1, function()
            Mixer.play("case_pop", { force = true, volume = 0.8 })
        end)
    end
end

handlers.cs_skip = function(_d)
    Mixer.play("sep_whoosh", { force = true, volume = 0.5, pitchMul = 1.5 })
    Mixer.duck(1, 0.01) -- вернуть музыку гаража
end

-- Fast Open (Common/Uncommon): короткая версия без драмы
handlers.cs_fast = function(d)
    Mixer.play("case_open", { force = true, volume = 0.7 })
    later(0.2, function()
        Mixer.play("case_pop", { force = true })
    end)
    Mixer.play("boost_whoosh", { force = true, volume = 0.4, pitchMul = 1.2 })
    if rankOf(d) >= 1 then
        bell(7, 0.5)
    end
end

-- Открытие кейса другим игроком в мире: тихо и только если он близко (3D нет — громкость по расстоянию).
handlers.case_open_world = function(d)
    if d.own == true then
        return -- свою катсцену озвучивает cs_*
    end
    local pos = d.position
    local cam = workspace.CurrentCamera
    local dist = if typeof(pos) == "Vector3" and cam
        then (cam.CFrame.Position - pos).Magnitude
        else 60
    local vol = math.clamp(1 - dist / 140, 0, 1) * 0.6
    if vol < 0.05 then
        return
    end
    local r = rankOf(d)
    Mixer.play("case_pop", { force = true, volume = vol })
    Mixer.play("reveal_sting", { force = true, pitch = semis(r * 2), volume = vol * 0.7 })
    if r >= 4 then
        arpeggio({ 0, 7, 12 }, 0.12, vol)
    end
end

local warned: { [string]: boolean } = {}

function Audio.play(id: string, data: Data?)
    local d: Data = data or {}
    local h = handlers[id]
    if h then
        h(d)
    elseif Catalog.Sounds[id] then
        -- прямые ключи каталога: ui_click, ui_hover, ui_open, ui_close, ui_buy, ui_error, coin_ding …
        Mixer.play(id)
    elseif not warned[id] then
        warned[id] = true
        warn(`[Audio] нет звука для id "{id}"`)
    end
end

function Audio.setGroupVolume(group: string, volume: number)
    Mixer.setGroupVolume(group, volume)
end

function Audio.getGroupVolume(group: string): number
    local g = Mixer.group(group)
    return if g then g.Volume else 0
end

-- Новый заход: ступени комбо снова с нижнего тона.
Director.onRunStart(function()
    comboSteps = 0
end)

-- Модуль подключает Feedback кодера при загрузке клиента — тогда же стартуют микшер и режиссёр
-- (музыка хаба, петли). Повторный require ничего не делает.
Mixer.start()
task.defer(Director.start)
task.defer(function()
    StateSounds.start(Audio.play)
end)

return Audio
