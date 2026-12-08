--!strict
-- Катсцена открытия кейса «Crash-test» (contracts §25, docs/case-opening-variants.md §2 + §3 B).
-- Запуск: новый state.lastOpened (CaseOpened). Очередь: следующее открытие ждёт конца текущего.
-- Наружу (контракт для UI, docs/reports/coder-cutscene.md):
--   state.cutscene = { id, active, phase, revealReady, skippable, full, fast, long, upgraded, step,
--                      stepRarity, payload, flash } | nil   (flash — Kit.Flash, точная вспышка бита)
--   ClientActions.cutsceneClose() / cutsceneHoldCard() / cutsceneSkip() / cutsceneSetFastOpen(on)
-- Пропуск (§2.5): тап/SKIP с 0,6 с → сразу к раскрытию; первое открытие каждого кейса и первая машина
-- Legendary+ — всегда полностью (флаги «видел» в сохранении, см. Seen). Fast Open — Common/Uncommon
-- без смены камеры после N открытых кейсов.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local ClientActions = require(script.Parent.Parent.state.ClientActions)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local Config = require(script.Parent.Config)
local Director = require(script.Parent.Director)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Kit = require(script.Parent.Kit)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Reveal = require(script.Parent.Reveal)
local Seen = require(script.Parent.Seen)
local Shot = require(script.Parent.Shot)
local Stage = require(script.Parent.Stage)
local WorldOpen = require(script.Parent.WorldOpen)

local CaseCutscene = {}

local Mutations: any = nil
do
    local m = script.Parent.Parent:FindFirstChild("vfx")
    local mod = m and m:FindFirstChild("Mutations")
    if mod and mod:IsA("ModuleScript") then
        local ok, res = pcall(require, mod)
        if ok then
            Mutations = res
        end
    end
end

local queue: { any } = {}
local current: Director.Run? = nil
local fastRun: { id: number, dead: boolean }? = nil
local nextId = 0
local lastUid: string? = nil
local fastOpenOn = true -- источник: сохранённая настройка Settings.FastOpen (+ cutsceneSetFastOpen)
local lastFastSetting: boolean? = nil
local flashN = 0
local cardHeld = false
local cardClosed = false

local IN_RUN = { Riding = true, Timing = true, Flying = true }
-- Катсцена стартует только в хабе/гараже: кейс, открывшийся во время захода (Stopped/Results тоже),
-- ждёт в очереди, пока игрок не вернётся в Hub.
local function canStart(phase: string?): boolean
    return phase == "Hub"
end

-- ===== состояние для UI =====
local snapshot: { [string]: any } = {}
local function publish(patch: { [string]: any }?)
    if patch then
        for k, v in patch do
            snapshot[k] = v
        end
    end
    ClientStore.set({ cutscene = table.freeze(table.clone(snapshot)) })
    if RunService:IsStudio() then
        Players.LocalPlayer:SetAttribute("CsPhase", snapshot.phase) -- для тестера (execute_luau)
    end
end

-- Вспышка бита → state.cutscene.flash (n растёт в пределах сессии, UI сравнивает n).
local function publishFlash(f: Kit.Flash)
    flashN += 1
    local copy = table.clone(f)
    copy.n = flashN
    publish({ flash = table.freeze(copy) })
    if RunService:IsStudio() then
        Players.LocalPlayer:SetAttribute("CsFlash", `{copy.kind}#{flashN}`) -- для тестера
    end
end

local function clearState()
    snapshot = {}
    ClientStore.set({ cutscene = ClientStore.NONE })
    if RunService:IsStudio() then
        Players.LocalPlayer:SetAttribute("CsPhase", nil)
    end
end

local function caseRarity(caseId: string): string
    local def = (Balance.Cases :: any)[caseId]
    return if def then def.rarity else "Common"
end

-- ===== правила §2.5 =====
local function mustPlayFull(info: any): (boolean, { string })
    local keys = { Seen.caseKey(info.caseTier) }
    local full = not Seen.has(keys[1])
    if Config.FirstFull[info.rarity] then
        local rk = Seen.rarityKey(info.rarity)
        table.insert(keys, rk)
        if not Seen.has(rk) then
            full = true
        end
    end
    return full, keys
end

local function wantsFast(info: any, full: boolean): boolean
    local F = Config.FastOpen
    local bought = ClientStore.get().casesBought or 0
    return fastOpenOn
        and not full
        and F.rarities[info.rarity] == true
        and bought > F.enabledAfterCases
end

-- ===== карточка и выход =====
local function waitCard(isDead: () -> boolean, extra: number)
    cardHeld = false
    cardClosed = false
    local elapsed = 0
    while not isDead() and not cardClosed do
        local limit = if cardHeld then Config.CardSafetyClose else Config.CardAutoClose + extra
        if elapsed >= limit then
            break
        end
        local dt = task.wait()
        if not Kit.paused then
            elapsed += dt
        end
    end
end

local playNext: () -> ()

local function finishRun(run: Director.Run, conn: RBXScriptConnection?)
    if conn then
        conn:Disconnect()
    end
    run.dead = true
    if run.vehicle and Mutations then
        pcall(Mutations.clear, run.vehicle)
    end
    Stage.flush(run.c)
    if current == run then
        current = nil
    end
end

-- ===== короткая версия в мире (Fast Open / нет бокса) =====
local function playFast(info: any)
    nextId += 1
    local id = nextId
    local fr = { id = id, dead = false }
    fastRun = fr
    publish({
        id = id,
        active = true,
        phase = "Fast",
        revealReady = false,
        skippable = false,
        full = false,
        fast = true,
        long = false,
        upgraded = info.upgraded == true,
        step = Config.Step[info.rarity] or 1,
        stepRarity = info.rarity,
        payload = info,
    })
    Feedback.play(
        "cs_fast",
        { strength = 0.6, rarity = info.rarity, mutation = info.mutation } :: any
    )
    task.wait(Config.FastOpen.duration)
    if not fr.dead then
        publish({ phase = "Card", revealReady = true })
        Feedback.play("cs_reveal", { strength = 0.6, rarity = info.rarity, fast = true } :: any)
        waitCard(function()
            return fr.dead
        end, 0)
    end
    if fastRun == fr then
        fastRun = nil
    end
    if not fr.dead then
        clearState()
    end
    playNext()
end

-- ===== полная версия =====
local function playFull(info: any, refs: Stage.Refs, full: boolean, seenKeys: { string })
    nextId += 1
    local rarity = info.rarity
    local beats = Config.Beats[rarity] or Config.Beats.Rare
    local run: Director.Run = {
        id = nextId,
        info = info,
        r = refs,
        c = Stage.newCleanup(),
        beats = beats,
        long = Config.Long[rarity] == true,
        caseStep = math.min(Config.Step[caseRarity(info.caseTier)] or 1, Config.Step[rarity] or 1),
        resultStep = Config.Step[rarity] or 1,
        sim = 0,
        timeScale = 1,
        skip = false,
        dead = false,
        tick = nil,
        setPhase = function() end,
        speed = 0,
        setFlash = function() end,
    }
    run.setPhase = function(phase: string, extra: { [string]: any }?)
        if run.dead then
            return
        end
        local patch: { [string]: any } = { phase = phase }
        if extra and extra.step then
            patch.step = extra.step
            patch.stepRarity = Config.StepRarity[extra.step]
        end
        publish(patch)
    end
    run.setFlash = function(f: Kit.Flash)
        if not run.dead then
            publishFlash(f)
        end
    end
    current = run
    local startedAt = os.clock()
    publish({
        id = run.id,
        active = true,
        phase = "Prep",
        revealReady = false,
        skippable = false,
        full = full,
        fast = false,
        long = run.long,
        upgraded = info.upgraded == true,
        step = run.caseStep,
        stepRarity = Config.StepRarity[run.caseStep],
        payload = info,
    })
    Shot.begin()
    local conn = Kit.clock(run)
    -- пропуск доступен с 0,6 с, если это не обязательный полный показ
    if not full then
        task.delay(Config.SkipAfter, function()
            if not run.dead and current == run and not run.skip then
                publish({ skippable = true })
                Shot.setSkip(true, function()
                    CaseCutscene.skip()
                end)
            end
        end)
    end
    local ok = Director.build(run)
    Shot.setSkip(false, nil)
    publish({ skippable = false })
    if run.dead then
        return
    end
    if not ok then
        Reveal.fastForward(run)
    end
    Reveal.reveal(run)
    if run.dead then
        return
    end
    Seen.mark(seenKeys)
    Reveal.hero(run)
    publish({ phase = "Card", revealReady = true, step = run.resultStep, stepRarity = info.rarity })
    Logger.debug(
        "Cutscene",
        `{info.vehicleId} {rarity}: раскрытие через {string.format(
            "%.2f",
            os.clock() - startedAt
        )} с`
    )
    local mutated = info.mutation ~= nil and info.mutation ~= "None"
    if mutated then
        if not Kit.waitFor(run, Config.MutationPause) then
            return
        end
        Reveal.mutation(run, Mutations)
        if not Kit.waitFor(run, Config.MutationBeat) then
            return
        end
        publish({ phase = "Card" })
    end
    waitCard(function()
        return run.dead
    end, beats.hero)
    if run.dead then
        return
    end
    publish({ phase = "Exit", revealReady = false })
    Kit.whiteOut(run, "exit_in", Config.FlashIn)
    task.wait(Config.FlashIn)
    if run.dead then
        return
    end
    finishRun(run, conn)
    Shot.finish()
    Shot.flash(Config.FlashIn * 1.5)
    publishFlash({
        kind = "exit_out",
        n = 0,
        t = os.clock(),
        duration = Config.FlashIn * 1.5,
        color = Color3.new(1, 1, 1),
        alpha = 1,
        mode = "out",
    })
    clearState()
    playNext()
end

local function play(info: any)
    local full, keys = mustPlayFull(info)
    local refs = Stage.refs()
    if not refs then
        Logger.warn(
            "Cutscene",
            "нет CrashTestBox/CutsceneProps — короткая версия"
        )
    end
    if not refs or wantsFast(info, full) then
        if full then
            Seen.mark(keys)
        end
        task.spawn(playFast, info)
    else
        task.spawn(function()
            local ok, err = pcall(function()
                playFull(info, refs :: Stage.Refs, full, keys)
            end)
            if not ok then
                Logger.error("Cutscene", `катсцена упала: {tostring(err)}`)
                CaseCutscene.abort()
            end
        end)
    end
end

playNext = function()
    if current or fastRun or #queue == 0 then
        return
    end
    if not canStart(ClientStore.get().phase) then
        return
    end
    play(table.remove(queue, 1))
end

local function enqueue(info: any)
    local d = table.clone(info)
    d.casesOpened = d.casesOpened or ClientStore.get().casesBought or 0
    table.insert(queue, d)
    playNext()
end

-- ===== API =====
-- Пропуск к раскрытию (тап, SKIP, UI). Работает, только если сейчас можно пропускать.
function CaseCutscene.skip()
    local run = current
    if run and not run.dead and snapshot.skippable == true then
        run.skip = true
        Shot.setSkip(false, nil)
        publish({ skippable = false })
    end
end

-- UI взял карточку: камера держит Cam_Hero, пока UI не вызовет close() (страховка — CardSafetyClose).
function CaseCutscene.holdCard()
    cardHeld = true
end

local abortCurrent: (boolean?) -> ()

-- UI закрыл карточку: вспышка-переход обратно в гараж. До карточки (revealReady ещё нет — только
-- dev-хук) — чистое прерывание текущей катсцены; очередь продолжается.
function CaseCutscene.close()
    if (current or fastRun) and snapshot.revealReady ~= true then
        Logger.info("Cutscene", "close до карточки — прерывание")
        abortCurrent()
        task.defer(playNext)
        return
    end
    cardClosed = true
end

function CaseCutscene.setFastOpen(on: boolean)
    fastOpenOn = on
end

-- Убрать текущую катсцену (очередь не трогает). keepCamera — камера уже у контроллера захода.
abortCurrent = function(keepCamera: boolean?)
    local run = current
    if run then
        finishRun(run, nil)
    end
    if fastRun then
        fastRun.dead = true
        fastRun = nil
    end
    current = nil
    Shot.finish(keepCamera)
    Shot.flash(0.2)
    clearState()
end

-- Немедленно убрать всё (заход начался, ошибка). Очередь сбрасывается.
function CaseCutscene.abort(keepCamera: boolean?)
    table.clear(queue)
    abortCurrent(keepCamera)
end

function CaseCutscene.isPlaying(): boolean
    return current ~= nil or fastRun ~= nil
end

-- Только Studio/тест: проиграть произвольный выпад (без сервера).
function CaseCutscene.debugPlay(info: { [string]: any })
    local d = {
        uid = "dbg" .. tostring(os.clock()),
        slot = 1,
        vehicleId = info.vehicleId or "ShoppingCart",
        rarity = info.rarity or "Common",
        caseTier = info.caseTier or "JunkCrate",
        mutation = info.mutation or "None",
        isNew = info.isNew ~= false,
        ownedCount = 1,
        chanceOneIn = info.chanceOneIn or 10,
        upgraded = info.upgraded == true,
        luckyTriggered = false,
        luckyProgress = 0,
        luckyN = 8,
    }
    if info.forceFull == false then
        local _, keys = mustPlayFull(d)
        Seen.mark(keys)
    end
    enqueue(d)
end

-- Только тест: стоп-кадр для скриншотов (время катсцены, камера и физика реквизита стоят).
local frozenParts: { [BasePart]: { Vector3 } } = {}
function CaseCutscene.debugFreeze(on: boolean)
    Kit.paused = on
    Shot.freeze(on)
    if on then
        for _, p in Stage.folder():GetDescendants() do
            if p:IsA("BasePart") and not p.Anchored then
                frozenParts[p] = { p.AssemblyLinearVelocity, p.AssemblyAngularVelocity }
                p.Anchored = true
            end
        end
    else
        for p, v in frozenParts do
            if p.Parent then
                p.Anchored = false
                p.AssemblyLinearVelocity = v[1]
                p.AssemblyAngularVelocity = v[2]
            end
        end
        table.clear(frozenParts)
    end
end

function CaseCutscene.start()
    Seen.start()
    WorldOpen.start()
    local st = ClientStore.get()
    lastUid = if st.lastOpened then st.lastOpened.uid else nil
    local fo0 = st.settings and (st.settings :: any).FastOpen
    if typeof(fo0) == "boolean" then
        lastFastSetting = fo0
        fastOpenOn = fo0
    end
    ClientStore.subscribe(function(s)
        local o = s.lastOpened
        if o and o.uid ~= lastUid then
            lastUid = o.uid
            enqueue(o)
        end
        if IN_RUN[s.phase] and (current or fastRun) then
            Logger.info(
                "Cutscene",
                "заход начался — катсцена прервана"
            )
            CaseCutscene.abort(true)
        elseif canStart(s.phase) and not current and not fastRun and #queue > 0 then
            task.defer(playNext)
        end
        -- сохранённая настройка Fast Open (Monetization.Settings "FastOpen", приходит с ShopSync)
        local fo = s.settings and (s.settings :: any).FastOpen
        if typeof(fo) == "boolean" and fo ~= lastFastSetting then
            lastFastSetting = fo
            fastOpenOn = fo
        end
    end)
    -- действия для UI (ClientActions — общий объект, который UI получает в start(store, actions))
    local A = ClientActions :: any
    A.cutsceneClose = CaseCutscene.close
    A.cutsceneHoldCard = CaseCutscene.holdCard
    A.cutsceneSkip = CaseCutscene.skip
    A.cutsceneSetFastOpen = CaseCutscene.setFastOpen
    -- Studio: BindableEvent для тестера/агентов (execute_luau на клиенте видит свою копию модулей)
    if RunService:IsStudio() then
        local be = Instance.new("BindableEvent")
        be.Name = Config.DevHookName
        be.Event:Connect(function(info)
            if typeof(info) == "table" then
                CaseCutscene.debugPlay(info)
            elseif info == "skip" then
                CaseCutscene.skip()
            elseif info == "close" then
                CaseCutscene.close()
            elseif info == "abort" then
                CaseCutscene.abort()
            elseif info == "freeze" or info == "unfreeze" then
                CaseCutscene.debugFreeze(info == "freeze")
            end
        end)
        be.Parent = Players.LocalPlayer
    end
end

return CaseCutscene
