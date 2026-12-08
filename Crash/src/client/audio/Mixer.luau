--!strict
-- Микшер: группы (Music/SFX/Voice/UI), пул разовых звуков с лимитом голосов и вариациями,
-- петли (ветер, мотор) и музыка с плавными переходами. Всё играет 2D (звуки своего захода).

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Catalog = require(script.Parent.Catalog)

local SOUNDS: { [string]: Catalog.SoundDef } = Catalog.Sounds
local MUSIC: { [string]: Catalog.MusicDef } = Catalog.Music

local Mixer = {}

type Voice = { sound: Sound, startedAt: number }

local root: Folder
local runtime: Folder
local groups: { [string]: SoundGroup } = {}
local pools: { [string]: { Voice } } = {}
local lastVariant: { [string]: number } = {}
local lastPlayed: { [string]: number } = {}
local templateVolume: { [string]: number } = {}
local loops: { [string]: Sound } = {}
local rng = Random.new()
local started = false
local WARM_MUSIC = { "hub", "zone1", "results" }
local prefetched: { [string]: boolean } = {}
local userGain = { Music = 1, SFX = 1 } -- множители из настроек (Music, SoundEffects)

-- Музыка: два канала для кроссфейда.
local musicChannels: { Sound } = {}
local musicActive = 0
local musicName: string? = nil
local musicIntensity = 1
local duckFactor = 1
local duckToken = 0

local function assetUrl(id: number): string
    return "rbxassetid://" .. tostring(id)
end

local function ensureFolder(parent: Instance, name: string): Folder
    local f = parent:FindFirstChild(name)
    if f and f:IsA("Folder") then
        return f
    end
    local nf = Instance.new("Folder")
    nf.Name = name
    nf.Parent = parent
    return nf
end

-- Громкость шаблона из Studio (SoundService.Game.Library.<key>.<n>) — приоритетнее каталога.
local function readTemplates()
    local lib = root:FindFirstChild("Library")
    if not lib then
        return
    end
    for key in SOUNDS do
        local holder = lib:FindFirstChild(key)
        if holder then
            local first = holder:FindFirstChildWhichIsA("Sound")
            if first then
                templateVolume[key] = first.Volume
            end
        end
    end
end

function Mixer.start()
    if started then
        return
    end
    started = true
    local existing = SoundService:FindFirstChild("Game")
    root = if existing and existing:IsA("Folder")
        then existing
        else ensureFolder(SoundService, "Game")
    for name, vol in Catalog.GroupVolume do
        local g = root:FindFirstChild(name)
        if not (g and g:IsA("SoundGroup")) then
            local ng = Instance.new("SoundGroup")
            ng.Name = name
            ng.Volume = vol
            ng.Parent = root
            g = ng
        end
        groups[name] = g :: SoundGroup
    end
    runtime = ensureFolder(root, "Runtime")
    readTemplates()
    -- телефон: меньше одновременных голосов (дешевле по CPU и не каша из звуков)
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        Catalog.MaxVoices = 16
    end
    for i = 1, 2 do
        local s = Instance.new("Sound")
        s.Name = "Music" .. i
        s.Looped = true
        s.Volume = 0
        s.SoundGroup = groups.Music
        s.Parent = runtime
        musicChannels[i] = s
    end
    -- Прогрев: короткие звуки грузятся заранее, чтобы первый удар не был беззвучным.
    task.spawn(function()
        local list: { Instance } = {}
        for key, def in SOUNDS do
            for _, id in def.ids do
                local s = Instance.new("Sound")
                s.SoundId = assetUrl(id)
                s.Name = key
                table.insert(list, s)
            end
        end
        -- длинную музыку греем только нужную с порога; остальные зоны — по мере приближения (prefetchMusic)
        for _, name in WARM_MUSIC do
            local m = MUSIC[name]
            if m then
                local s = Instance.new("Sound")
                s.SoundId = assetUrl(m.id)
                table.insert(list, s)
            end
        end
        pcall(function()
            ContentProvider:PreloadAsync(list)
        end)
        for _, s in list do
            s:Destroy()
        end
    end)
end

function Mixer.group(name: string): SoundGroup?
    return groups[name]
end

function Mixer.setGroupVolume(name: string, volume: number)
    local g = groups[name]
    if g then
        g.Volume = math.clamp(volume, 0, 1.5)
    end
end

-- Настройки игрока (Settings Music / SoundEffects, 0–100; по умолчанию 60 / 80 дают громкости каталога).
-- Music → группа Music; SoundEffects → SFX, Voice и UI.
local SETTING_DEFAULT = { Music = 60, SFX = 80 }
function Mixer.setUserVolume(kind: "Music" | "SFX", value: number)
    local gain = math.clamp(value, 0, 100) / SETTING_DEFAULT[kind]
    userGain[kind] = gain
    if kind == "Music" then
        Mixer.setGroupVolume("Music", Catalog.GroupVolume.Music * gain)
    else
        for _, g in { "SFX", "Voice", "UI" } do
            Mixer.setGroupVolume(g, Catalog.GroupVolume[g] * gain)
        end
    end
end

-- Заранее скачать трек (следующая зона), чтобы кроссфейд не начался с тишины.
function Mixer.prefetchMusic(name: string)
    local m = MUSIC[name]
    if not m or prefetched[name] then
        return
    end
    prefetched[name] = true
    task.spawn(function()
        local s = Instance.new("Sound")
        s.SoundId = assetUrl(m.id)
        pcall(function()
            ContentProvider:PreloadAsync({ s })
        end)
        s:Destroy()
    end)
end

local function baseVolume(key: string, def: Catalog.SoundDef): number
    return templateVolume[key] or def.volume
end

local function countPlaying(): number
    local n = 0
    for _, pool in pools do
        for _, v in pool do
            if v.sound.IsPlaying then
                n += 1
            end
        end
    end
    return n
end

local function pickVariant(key: string, def: Catalog.SoundDef): number
    local n = #def.ids
    if n == 1 then
        return def.ids[1]
    end
    local i = rng:NextInteger(1, n)
    if i == lastVariant[key] then
        i = i % n + 1
    end
    lastVariant[key] = i
    return def.ids[i]
end

export type PlayOpts = {
    volume: number?, -- множитель громкости каталога
    pitch: number?, -- точный PlaybackSpeed (без случайности)
    pitchMul: number?, -- множитель к случайной высоте
    force: boolean?, -- игнорировать cooldown
}

-- Разовый звук по ключу каталога. Возвращает Sound или nil (кулдаун/лимит/нет ключа).
function Mixer.play(key: string, opts: PlayOpts?): Sound?
    if not started then
        Mixer.start()
    end
    local def = SOUNDS[key]
    if not def then
        return nil
    end
    local now = os.clock()
    local o: PlayOpts = opts or {}
    if not o.force and def.cooldown and now - (lastPlayed[key] or -math.huge) < def.cooldown then
        return nil
    end
    local pool = pools[key]
    if not pool then
        pool = {}
        pools[key] = pool
    end
    -- свободный голос этого ключа, или новый, или самый старый (крадём)
    local voice: Voice? = nil :: Voice?
    for _, v in pool do
        if not v.sound.IsPlaying then
            voice = v
            break
        end
    end
    local maxVoices = def.maxVoices or 3
    if not voice then
        if #pool < maxVoices then
            if countPlaying() >= Catalog.MaxVoices then
                return nil
            end
            local s = Instance.new("Sound")
            s.Name = key
            s.SoundGroup = groups[def.group]
            s.Parent = runtime
            voice = { sound = s, startedAt = 0 }
            table.insert(pool, voice :: any)
        else
            local oldest = pool[1]
            for _, v in pool do
                if v.startedAt < oldest.startedAt then
                    oldest = v
                end
            end
            voice = oldest
        end
    end
    local v = voice :: Voice
    local s = v.sound
    s:Stop()
    s.SoundId = assetUrl(pickVariant(key, def))
    s.Volume = baseVolume(key, def) * (o.volume or 1)
    local range = def.pitch or { 0.93, 1.07 }
    s.PlaybackSpeed = o.pitch or (rng:NextNumber(range[1], range[2]) * (o.pitchMul or 1))
    s.TimePosition = 0
    s:Play()
    v.startedAt = now
    lastPlayed[key] = now
    return s
end

-- Петля (ветер, мотор): создаётся один раз, громкость/высоту ставит вызывающий.
function Mixer.loop(key: string): Sound?
    if not started then
        Mixer.start()
    end
    local s = loops[key]
    if s then
        return s
    end
    local def = SOUNDS[key]
    if not def then
        return nil
    end
    local ns = Instance.new("Sound")
    ns.Name = key
    ns.SoundId = assetUrl(def.ids[1])
    ns.Looped = true
    ns.Volume = 0
    ns.SoundGroup = groups[def.group]
    ns.Parent = runtime
    loops[key] = ns
    return ns
end

-- Плавно к громкости/высоте (вызывать каждый кадр); dt-сглаживание без твинов.
function Mixer.driveLoop(key: string, volume: number, pitch: number, dt: number, sharpness: number?)
    local s = Mixer.loop(key)
    if not s then
        return
    end
    local k = 1 - math.exp(-(sharpness or 6) * dt)
    local v = s.Volume + (volume - s.Volume) * k
    s.Volume = if v < 0.003 then 0 else v
    s.PlaybackSpeed += (pitch - s.PlaybackSpeed) * k
    if s.Volume > 0 and not s.IsPlaying then
        s.TimePosition = rng:NextNumber(0, math.max(0, s.TimeLength - 1))
        s:Play()
    elseif s.Volume == 0 and s.IsPlaying then
        s:Pause()
    end
end

-- ===== Музыка =====
local function musicTarget(name: string?): number
    if not name then
        return 0
    end
    local m = MUSIC[name]
    return if m then m.volume * musicIntensity * duckFactor else 0
end

local function fadeTo(s: Sound, volume: number, time: number)
    TweenService
        :Create(s, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            Volume = volume,
        })
        :Play()
end

-- Переключить музыку с кроссфейдом. nil — тишина. looped=false — один раз (джингл).
export type MusicOpts = { fade: number?, looped: boolean?, restart: boolean? }

function Mixer.music(name: string?, opts: MusicOpts?)
    if not started then
        Mixer.start()
    end
    local o: MusicOpts = opts or {}
    local fade = o.fade or Catalog.MusicFade
    if name == musicName and not o.restart then
        return
    end
    musicName = name
    musicIntensity = 1
    local old = musicChannels[musicActive]
    if old then
        fadeTo(old, 0, fade)
        local oldRef = old
        task.delay(fade + 0.05, function()
            if oldRef ~= musicChannels[musicActive] then
                oldRef:Stop()
            end
        end)
    end
    if not name then
        musicActive = 0
        return
    end
    local m = MUSIC[name]
    if not m then
        return
    end
    musicActive = if musicActive == 1 then 2 else 1
    local s = musicChannels[musicActive]
    s:Stop()
    s.SoundId = assetUrl(m.id)
    s.Looped = if o.looped == nil then true else o.looped
    s.PlaybackSpeed = 1
    s.TimePosition = 0
    s.Volume = 0
    s:Play()
    fadeTo(s, musicTarget(name), fade)
end

function Mixer.currentMusic(): string?
    return musicName
end

-- Интенсивность текущей музыки 0..1+ (падение «нарастает»).
function Mixer.setMusicIntensity(x: number, time: number?)
    musicIntensity = x
    local s = musicChannels[musicActive]
    if s then
        fadeTo(s, musicTarget(musicName), time or 0.4)
    end
end

-- Приглушить музыку на важном событии (ducking).
function Mixer.duck(factor: number, hold: number)
    duckToken += 1
    local t = duckToken
    duckFactor = factor
    local s = musicChannels[musicActive]
    if s then
        fadeTo(s, musicTarget(musicName), 0.08)
    end
    task.delay(hold, function()
        if t ~= duckToken then
            return
        end
        duckFactor = 1
        local cur = musicChannels[musicActive]
        if cur then
            fadeTo(cur, musicTarget(musicName), 0.5)
        end
    end)
end

-- «Замедление»: музыка и петли ниже на время слоумо, потом обратно.
function Mixer.slowDown(duration: number, factor: number)
    local s = musicChannels[musicActive]
    local targets: { Sound } = {}
    if s then
        table.insert(targets, s)
    end
    for _, s2 in targets do
        TweenService
            :Create(s2, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                PlaybackSpeed = factor,
            })
            :Play()
        task.delay(math.max(0.05, duration - 0.2), function()
            TweenService
                :Create(s2, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    PlaybackSpeed = 1,
                })
                :Play()
        end)
    end
end

return Mixer
