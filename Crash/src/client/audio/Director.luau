--!strict
-- Режиссёр звука по ClientStore: музыка по фазе, мотор на разгоне, ветер по скорости тела,
-- тики полоски тайминга, «дзынь» на всплывающие суммы, касса при подсчёте итогов.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Catalog = require(script.Parent.Catalog)
local Mixer = require(script.Parent.Mixer)

local Director = {}

local started = false
local phase = "Hub"
local runStartListeners: { () -> () } = {}

-- скорость тела из Feedback.speed (speed_loop) — точнее, чем своя оценка
local flightSpeed = 0
local flightSpeedAt = -math.huge
local separated = false
local rocketUntil = 0 -- ракетная тяга кушетки (Couch Rocket): до этого os.clock() мотор ревёт громче и выше
local zoneNow = 1

-- тайминг
local lastTickStep = -1
local timingPressed = false
local lastTimingResult: string? = nil

-- деньги
local lastBreakId = 0
local dingQueue: { number } = {}
local lastDingAt = -math.huge

-- итоги
local counting = false
local countByUi = false
local countToken = 0
local lastResult: any = nil
local lastIntensity = 0

local Tune = {
    EngineRefSpeed = 140, -- studs/s, при ней мотор на максимуме
    WindMinSpeed = 12,
    WindRefSpeed = 200,
    WindMaxVolume = 0.85,
    DingGap = 0.075, -- не чаще
    DingQueueMax = 4, -- остальные «дзынь» отбрасываются (лимит частоты)
    CountTickGap = 0.075,
    CountAutoTime = 1.1, -- если UI не управляет подсчётом сам
}

function Director.onRunStart(fn: () -> ())
    table.insert(runStartListeners, fn)
end

function Director.setFlightSpeed(speed: number)
    flightSpeed = speed
    flightSpeedAt = os.clock()
end

function Director.onSeparation()
    separated = true
end

-- Couch Rocket: тяга пока идёт поездка (страховка 6 с, если _end не придёт). on=false — выключить.
function Director.setRocket(on: boolean)
    rocketUntil = if on then os.clock() + 6 else 0
end

-- Музыка полёта по зоне: свой трек на каждую из 8, кроссфейд при смене, следующий докачивается заранее.
local function zoneTrack(index: number): string
    return "zone" .. tostring(math.clamp(math.floor(index), 1, Catalog.ZoneCount))
end

local function setZoneMusic(index: number, fade: number?)
    zoneNow = index
    Mixer.music(zoneTrack(index), { fade = fade })
    if index < Catalog.ZoneCount then
        Mixer.prefetchMusic(zoneTrack(index + 1))
    end
end

function Director.onTimingPressed()
    timingPressed = true
end

local function rootPart(): BasePart?
    local ch = Players.LocalPlayer and Players.LocalPlayer.Character
    if not ch then
        return nil
    end
    local p = ch:FindFirstChild("UpperTorso")
        or ch:FindFirstChild("Torso")
        or ch:FindFirstChild("HumanoidRootPart")
    return if p and p:IsA("BasePart") then p else nil
end

local function playCountTicks(token: number, duration: number?)
    task.spawn(function()
        local t0 = os.clock()
        local i = 0
        while counting and countToken == token do
            if duration and os.clock() - t0 >= duration then
                break
            end
            i += 1
            Mixer.play("count_tick", { force = true, pitch = 1 + math.min(i * 0.02, 0.5) })
            task.wait(Tune.CountTickGap)
        end
        if countToken == token and counting then
            counting = false
            Mixer.play("cash_register", { force = true })
        end
    end)
end

function Director.countStart(byUi: boolean)
    if byUi then
        countByUi = true
    end
    countToken += 1
    counting = true
    playCountTicks(countToken, if byUi then 6 else Tune.CountAutoTime)
end

function Director.countEnd()
    if counting then
        counting = false
        countToken += 1
        Mixer.play("cash_register", { force = true })
    end
end

local function onPhase(newPhase: string, state: any)
    local old = phase
    phase = newPhase
    if newPhase == old then
        return
    end
    if newPhase == "Riding" then
        separated = false
        timingPressed = false
        lastTickStep = -1
        lastTimingResult = state.timingResult
        for _, fn in runStartListeners do
            task.spawn(fn)
        end
        setZoneMusic(1)
        Mixer.setMusicIntensity(0.6, 0.6)
    elseif newPhase == "Flying" then
        local f = state.flight
        local z = if f and f.zoneIndex then f.zoneIndex else 1
        if Mixer.currentMusic() ~= zoneTrack(z) then
            setZoneMusic(z)
        end
        Mixer.setMusicIntensity(1, 0.8)
    elseif newPhase == "Stopped" then
        Mixer.setMusicIntensity(0.45, 1.5)
    elseif newPhase == "Results" then
        Mixer.music("results", { looped = false, fade = 0.3, restart = true })
        -- после джингла — снова лёгкая музыка хаба, пока открыты итоги
        task.delay(4.5, function()
            if phase == "Results" then
                Mixer.music("hub", { fade = 2 })
                Mixer.setMusicIntensity(0.6, 2)
            end
        end)
        if not countByUi then
            task.delay(0.6, function()
                if phase == "Results" then
                    Director.countStart(false)
                end
            end)
        end
    elseif newPhase == "Hub" then
        counting = false
        Mixer.music("hub")
        Mixer.setMusicIntensity(1, 1.5)
    end
end

-- Смена зоны в полёте (по state.flight.zoneIndex): кроссфейд на трек новой зоны.
local function onZone(state: any)
    local f = state.flight
    if not f or not f.zoneIndex then
        return
    end
    if (phase == "Flying" or phase == "Riding") and f.zoneIndex ~= zoneNow then
        setZoneMusic(f.zoneIndex, 1.8)
    end
end

local function onTiming(state: any)
    local t = state.timing
    if t and t.visible and not timingPressed then
        -- тик каждые 1/10 полоски; ближе к зелёной зоне — выше
        local step = math.floor((t.pos or 0) * 10)
        if step ~= lastTickStep then
            lastTickStep = step
            local inGreen = t.pos >= t.greenFrom and t.pos <= t.greenTo
            Mixer.play("timing_tick", {
                force = true,
                pitch = (if inGreen then 1.5 else 1) + (t.pos or 0) * 0.35,
                volume = if inGreen then 1.3 else 1,
            })
        end
    end
    local r = state.timingResult
    if r ~= lastTimingResult then
        lastTimingResult = r
        if r == "Miss" and phase ~= "Hub" then
            Mixer.play("timing_miss", { force = true })
        end
    end
end

local function onBreakEvents(state: any)
    local list = state.breakEvents
    if not list then
        return
    end
    if #list == 0 then
        lastBreakId = 0
        return
    end
    for _, e in list do
        if e.id > lastBreakId then
            lastBreakId = e.id
            if #dingQueue < Tune.DingQueueMax then
                local p = 1
                    + math.clamp((e.amount or 0) / 600, 0, 0.35)
                    + (if e.crit then 0.25 else 0)
                table.insert(dingQueue, p)
            end
        end
    end
end

-- новый итог (переигровка без выхода в хаб) — снова подсчёт
local function onResult(state: any)
    if state.result ~= lastResult then
        lastResult = state.result
        if state.result == nil then
            countByUi = false
        end
    end
end

local function step(dt: number)
    local now = os.clock()
    -- деньги: очередь «дзынь» с лимитом частоты
    if #dingQueue > 0 and now - lastDingAt >= Tune.DingGap then
        local p = table.remove(dingQueue, 1) :: number
        Mixer.play("coin_ding", { force = true, pitch = p })
        lastDingAt = now
    end

    local riding = phase == "Riding" or phase == "Timing"
    local flying = phase == "Flying"
    local part = if riding or flying then rootPart() else nil
    local measured = if part then part.AssemblyLinearVelocity.Magnitude else 0

    -- мотор: только на разгоне, до разделения
    if now < rocketUntil then
        -- Couch Rocket: тяга ревёт всё время поездки, поэтому петля мотора выше и громче обычного
        Mixer.driveLoop("engine_loop", 0.9, 1.7, dt, 6)
    elseif riding and not separated then
        local k = math.clamp(measured / Tune.EngineRefSpeed, 0, 1)
        Mixer.driveLoop("engine_loop", 0.35 + 0.45 * k, 0.8 + 0.8 * k, dt, 8)
    else
        Mixer.driveLoop("engine_loop", 0, 0.6, dt, 5)
    end

    -- ветер: в полёте по speed_loop (или своей оценке), на разгоне — тихо
    local speed = 0
    if flying then
        speed = if now - flightSpeedAt < 0.6 then flightSpeed else measured
    elseif riding then
        speed = measured * 0.6
    end
    local wk =
        math.clamp((speed - Tune.WindMinSpeed) / (Tune.WindRefSpeed - Tune.WindMinSpeed), 0, 1)
    Mixer.driveLoop("wind_loop", Tune.WindMaxVolume * wk ^ 0.8, 0.75 + 0.6 * wk, dt, 5)

    -- «нарастающая» музыка падения: громче на скорости
    local cur = Mixer.currentMusic()
    if flying and cur and string.sub(cur, 1, 4) == "zone" then
        -- лёгкая модуляция без твинов каждый кадр: только при заметном изменении
        local target = 0.8 + 0.3 * wk
        if math.abs(target - lastIntensity) > 0.08 then
            lastIntensity = target
            Mixer.setMusicIntensity(target, 0.5)
        end
    end
end

function Director.start()
    if started then
        return
    end
    started = true
    local client = script.Parent.Parent
    local stateFolder = client and client:FindFirstChild("state")
    local storeModule = stateFolder and stateFolder:FindFirstChild("ClientStore")
    if storeModule and storeModule:IsA("ModuleScript") then
        local store = (require :: any)(storeModule)
        local function onState(state: any)
            onPhase(state.phase, state)
            onZone(state)
            onTiming(state)
            onBreakEvents(state)
            onResult(state)
        end
        store.subscribe(onState)
        local s = store.get()
        phase = "" -- форсировать первый переход
        onState(s)
    else
        -- без стора (тест в отрыве от игры): просто музыка хаба
        Mixer.music("hub")
    end
    RunService.Heartbeat:Connect(step)
end

return Director
