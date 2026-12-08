--!strict
-- Клиентский поток захода (GDD 2): Hub → Riding → Timing → Flying → Stopped → Results → Hub.
-- Связывает сеть, разгон, вылет, полёт, камеру и ClientStore. Сам ничего не рисует (UI — у UI-агента).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AbilityRunner = require(script.Parent.Parent.ability.AbilityRunner)
local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.Parent.flight.BodyControl)
local BreakFeed = require(script.Parent.Parent.flight.BreakFeed)
local CameraController = require(script.Parent.Parent.camera.CameraController)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local CouchRocket = require(script.Parent.Parent.ability.CouchRocket)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local DriveController = require(script.Parent.DriveController)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local FlightController = require(script.Parent.Parent.flight.FlightController)
local LaunchSequence = require(script.Parent.LaunchSequence)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local Net = require(script.Parent.Parent.net.NetClient)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)
local RunTypes = require(script.Parent.RunTypes)
local TimingLogic = require(ReplicatedStorage.shared.logic.TimingLogic)

type RunCtx = RunTypes.RunCtx

local RunController = {}

local NONE = ClientStore.NONE
local TAP_ACTION = "CrashTap"

local current: RunCtx? = nil
local pendingResult: any = nil
local skipOrbit = false
local restoreObstacles: (() -> ())? = nil
local lastAbility: AbilityRunner.Runner? = nil -- вернуть сломанное способностью после итогов

local function onTap(_: string, state: Enum.UserInputState): Enum.ContextActionResult
    if state ~= Enum.UserInputState.Begin then
        return Enum.ContextActionResult.Sink
    end
    local phase = ClientStore.get().phase
    if phase == "Timing" then
        RunController.pressTiming()
    elseif phase == "Stopped" then
        RunController.skipCamera()
    end
    return Enum.ContextActionResult.Sink
end

-- Тап: телефон — тап в любом месте, ПК — пробел/ЛКМ, геймпад — A (GDD 3).
-- Не держим привязку в полёте, иначе съедим касания джойстика.
local function bindTap(on: boolean)
    if on then
        ContextActionService:BindActionAtPriority(
            TAP_ACTION,
            onTap,
            false,
            Enum.ContextActionPriority.High.Value,
            Enum.KeyCode.Space,
            Enum.UserInputType.MouseButton1,
            Enum.KeyCode.ButtonA,
            Enum.UserInputType.Touch
        )
    else
        ContextActionService:UnbindAction(TAP_ACTION)
    end
end

local function restoreWorld()
    if restoreObstacles then
        restoreObstacles()
        restoreObstacles = nil
    end
    if lastAbility then
        lastAbility:destroy()
        lastAbility:restore()
        lastAbility = nil
    end
end

local function toHub()
    bindTap(false)
    current = nil
    pendingResult = nil
    CameraController.reset()
    ClientStore.set({ phase = "Hub", timing = NONE, flight = NONE, result = NONE })
end

local function buildCtx(data: any): RunCtx?
    local character = Players.LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local lane = MapRefs.lane(data.laneIndex)
    local runs = workspace:WaitForChild("Runs", 5)
    local vehicle = runs and runs:WaitForChild(data.vehicleName, 5)
    if not character or not humanoid or not lane or not vehicle or not vehicle:IsA("Model") then
        Logger.warn(
            "Run",
            "не удалось начать заход: нет персонажа/полосы/машины"
        )
        return nil
    end
    local body = vehicle.PrimaryPart or vehicle:WaitForChild("Body", 3)
    if not body or not body:IsA("BasePart") then
        return nil
    end
    return {
        runId = data.runId,
        lane = lane,
        vehicle = vehicle,
        body = body,
        rarity = data.rarity,
        carSpeed = data.carSpeed,
        driveTime = data.driveTime,
        firstRun = data.firstRun,
        character = character,
        humanoid = humanoid,
        cancelled = false,
        timingPos = nil,
        timingResult = "Miss",
        pressed = false,
        impactCarSpeed = 0,
        launchSpeed = data.carSpeed,
        launchDir = lane.launchPoint.CFrame.LookVector,
        launchAt = os.clock(),
        vehicleId = data.vehicleId or vehicle:GetAttribute("VehicleId") or "",
        gateRank = data.gateRank or 1,
        reachZone = data.reachZone or 1,
        moneyMult = data.moneyMult or 1,
        gateBlocked = nil,
        ability = nil,
    }
end

local function logResult(ctx: RunCtx, r: any, stats: FlightController.FlightStats)
    Logger.info(
        "Run",
        `ИТОГ #{ctx.runId}: глубина {DepthLogic.toMeters(
            r.depth,
            Balance.Depth.MetersPerStud
        )} м`
            .. ` (рекорд: {r.isRecord}), тайминг {r.timing}, вылет {math.floor(
                r.launchSpeed
            )} studs/s,`
            .. ` кости {r.bones}, лучшее комбо {r.bestCombo}, CRIT {r.crits}, ударов {stats.hits}, остановка: {stats.reason},`
            .. ` время {string.format("%.1f", stats.flightTime)} с, режим {ClientStore.get().ragdollMode}`
    )
end

local function runFlow(data: any)
    if current then
        Logger.warn("Run", "RunStart во время захода — игнор")
        return
    end
    local ctx = buildCtx(data)
    if not ctx then
        return
    end
    current = ctx
    pendingResult = nil
    skipOrbit = false
    restoreWorld() -- прошлый заход мог не закрыть итоги
    local ability = AbilityRunner.new(ctx)
    ctx.ability = ability
    lastAbility = ability
    ClientStore.set({
        phase = "Riding",
        timing = NONE,
        flight = NONE,
        result = NONE,
        timingResult = NONE,
    })
    BreakFeed.clear()
    bindTap(true)

    if not DriveController.seat(ctx) or not DriveController.drive(ctx) then
        if current == ctx then
            toHub()
        end
        return
    end

    -- Край обрыва (барьера нет, contracts §12): машина с игроком на крыше съезжает в тоннель
    bindTap(false)
    ClientStore.set({
        phase = "Flying",
        timing = NONE,
        timingResult = if ctx.pressed then ctx.timingResult else "Miss",
    })
    LaunchSequence.release(ctx)
    CameraController.flight(ctx.body, ctx.launchDir) -- пока игрок на крыше — следим за машиной
    Logger.info(
        "Run",
        `съезд с обрыва: тайминг {ctx.timingResult}, скорость {math.floor(
            ctx.launchSpeed
        )}`
    )
    LaunchSequence.waitSeparation(ctx)
    if ctx.cancelled then
        return
    end
    -- Couch Rocket (AUTO): игрок не отделяется — полёт на диване, затем катапульта
    local eject: Vector3? = nil
    if ability and ability.def.id == "CouchRocket" then
        eject = CouchRocket.ride(ability)
        if ctx.cancelled then
            return
        end
    end
    LaunchSequence.separate(ctx, eject)
    if ability then
        ability:arm() -- TAP: кнопка с этого момента; AUTO: условия с этого момента
        if eject then
            ability:fx(
                "hit",
                {
                    position = ctx.body.Position,
                    direction = if eject.Magnitude > 0 then eject.Unit else nil,
                    source = ctx.vehicle :: Instance,
                    target = BodyControl.torso(ctx.character) :: Instance?,
                } :: any
            )
        end
    end
    local torso = BodyControl.torso(ctx.character)
    if not torso then
        return
    end
    CameraController.flight(torso, ctx.launchDir)

    local stats = FlightController.run(ctx)
    restoreObstacles = stats.restore
    if ability then
        ability:destroy() -- кнопка больше не слушается; сломанное вернёт restoreWorld()
    end
    if ctx.cancelled then
        return
    end

    -- Остановка: облёт камеры (пропуск тапом), параллельно сервер проверяет итог.
    task.delay(0.25, function()
        if not ctx.cancelled and ctx.character.Parent then
            FlightController.freeze(ctx.character)
        end
    end)
    Net.RunFinish.Fire({
        runId = ctx.runId,
        depth = stats.depth,
        flightTime = stats.flightTime,
        reason = stats.reason,
        bones = math.min(stats.bones, 65535),
        bestCombo = math.min(stats.bestCombo, 65535),
        hits = math.min(stats.hits, 65535),
    })
    ClientStore.set({ phase = "Stopped" })
    CameraController.orbit(torso)
    Feedback.play("stop")
    bindTap(true)

    local t0 = os.clock()
    while not skipOrbit and os.clock() - t0 < Balance.Stop.OrbitTime and not ctx.cancelled do
        RunService.Heartbeat:Wait()
    end
    t0 = os.clock()
    while
        not pendingResult
        and os.clock() - t0 < Balance.Stop.ResultWaitMax
        and not ctx.cancelled
    do
        RunService.Heartbeat:Wait()
    end
    if ctx.cancelled then
        return
    end

    local r = pendingResult
    if not r then
        Logger.warn(
            "Run",
            "сервер не ответил итогом — показываю локальный (без наград)"
        )
        r = {
            depth = stats.depth,
            isRecord = false,
            bestCombo = stats.bestCombo,
            bones = stats.bones,
            coins = 0,
            timing = ctx.timingResult,
            launchSpeed = ctx.launchSpeed,
            luckPotion = false,
            boneCoins = 0,
            carCoins = 0,
            boneList = {},
            carParts = 0,
            crits = stats.crits,
            zoneIndex = 1,
            reachZone = ctx.reachZone,
            blockedGate = ctx.gateBlocked,
            needRarity = nil,
            firstBlockAtGate = false,
            moneyMult = ctx.moneyMult,
        }
    end
    logResult(ctx, r, stats)
    ClientStore.set({
        phase = "Results",
        result = {
            depth = DepthLogic.toMeters(r.depth, Balance.Depth.MetersPerStud),
            isRecord = r.isRecord,
            bestCombo = r.bestCombo,
            bones = r.bones,
            coins = r.coins,
            luckPotion = r.luckPotion,
            boneCoins = r.boneCoins or 0,
            carCoins = r.carCoins or 0,
            boneList = r.boneList or {},
            carParts = r.carParts or 0,
            crits = r.crits or 0,
            -- v3: где остановился, куда пускала машина, ворота и «Need a <RARITY> ride»
            zoneIndex = r.zoneIndex or 1,
            reachZone = r.reachZone or ctx.reachZone,
            blockedGate = r.blockedGate,
            needRarity = r.needRarity,
            firstBlockAtGate = r.firstBlockAtGate == true,
        },
    })
end

local function cancel(reason: string)
    local ctx = current
    if not ctx then
        return
    end
    ctx.cancelled = true
    Logger.warn("Run", `заход {ctx.runId} прерван: {reason}`)
    restoreWorld()
    toHub()
end

function RunController.pressTiming()
    local ctx = current
    if not ctx or ctx.pressed or ClientStore.get().phase ~= "Timing" then
        return
    end
    ctx.pressed = true
    local pos = ctx.timingPos or 0
    ctx.timingResult = TimingLogic.evaluate(pos, Balance.Timing)
    Net.TimingPress.Fire({ runId = ctx.runId, pos = pos })
    ClientStore.set({ timingResult = ctx.timingResult })
    if ctx.timingResult == "Perfect" then
        Feedback.play("timing_perfect")
    elseif ctx.timingResult == "Good" then
        Feedback.play("timing_good")
    end
    Logger.info("Run", `тайминг: {ctx.timingResult} (pos {string.format("%.2f", pos)})`)
end

-- Кнопка способности (телефон — большая кнопка UI; ПК/геймпад слушает сам AbilityRunner).
function RunController.useAbility()
    local ctx = current
    if ctx and ctx.ability and ClientStore.get().phase == "Flying" then
        ctx.ability:tryUse("tap")
    end
end

function RunController.skipCamera()
    if ClientStore.get().phase == "Stopped" then
        skipOrbit = true
    end
end

function RunController.closeResults()
    local ctx = current
    if not ctx or ClientStore.get().phase ~= "Results" then
        return
    end
    Net.CloseResults.Fire(ctx.runId)
    restoreWorld()
    toHub() -- сервер пересоздаст персонажа у гаража
end

-- Режим рэгдолла меняется и посреди полёта (для сравнения «на лету»).
function RunController.applyRagdollMode()
    local ctx = current
    if ctx and ClientStore.get().phase == "Flying" and ctx.character.Parent then
        RagdollRig.applyProfile(ctx.character, BodyControl.profile())
    end
end

-- Только Studio: отладочные атрибуты игрока для агентов-тестеров (фаза; авто-нажатие тайминга
-- при позиции бегунка ≥ DbgAutoTiming). В живой игре не работает.
local function startDebugMirror()
    if not RunService:IsStudio() then
        return
    end
    local plr = Players.LocalPlayer
    ClientStore.subscribe(function(s)
        plr:SetAttribute("DbgPhase", s.phase)
        plr:SetAttribute("DbgCombo", if s.flight then s.flight.combo else nil)
        plr:SetAttribute("DbgNearVehicle", s.nearVehicle)
        local auto = plr:GetAttribute("DbgAutoTiming")
        if
            s.phase == "Timing"
            and s.timing
            and typeof(auto) == "number"
            and s.timing.pos >= auto
        then
            RunController.pressTiming()
        end
        if s.flight then
            plr:SetAttribute("DbgDepth", s.flight.depth)
        end
        -- серии заходов: DbgRagdollMode = "Soft" | "Real" — режим рэгдолла (только Studio)
        local dm = plr:GetAttribute("DbgRagdollMode")
        if (dm == "Soft" or dm == "Real") and s.ragdollMode ~= dm then
            task.defer(ClientStore.set, { ragdollMode = dm })
        end
        -- серии заходов: DbgAutoClose = true → итоги закрываются сами через 1 с
        if s.phase == "Results" and plr:GetAttribute("DbgAutoClose") == true then
            task.delay(1, function()
                if ClientStore.get().phase == "Results" then
                    RunController.closeResults()
                end
            end)
        end
    end)
end

function RunController.start()
    CameraController.start()
    startDebugMirror()
    Net.RunStart.On(function(data)
        task.spawn(runFlow, data)
    end)
    Net.RunResult.On(function(r)
        if current and r.runId == current.runId then
            pendingResult = r
        end
    end)
    Net.RunAborted.On(function(a)
        if current and a.runId == current.runId then
            cancel(a.reason)
        end
    end)
    Players.LocalPlayer.CharacterAdded:Connect(function()
        -- Персонаж пересоздан посреди захода (смерть/отмена) — поток захода больше не валиден.
        local phase = ClientStore.get().phase
        if current and phase ~= "Results" then
            cancel("character_respawn")
        end
    end)
end

return RunController
