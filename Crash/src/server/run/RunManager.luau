--!strict
-- Серверная сторона захода (GDD 2, 4, 12): старт с ProximityPrompt, спавн машины, проверка тайминга
-- по часам сервера, вылет, проверка итога, возврат в гараж. Физика тела и машины — на клиенте;
-- сервер выдаёт результат только сам (клиент не может сказать «дай мне глубину»).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityGuard = require(script.Parent.AbilityGuard)
local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local Balance = require(ReplicatedStorage.shared.config.Balance)
local BoneLogic = require(ReplicatedStorage.shared.logic.BoneLogic)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local DriveProfile = require(ReplicatedStorage.shared.logic.DriveProfile)
local FlightTracker = require(script.Parent.FlightTracker)
local FlightValidator = require(ReplicatedStorage.shared.logic.FlightValidator)
local GateLogic = require(ReplicatedStorage.shared.logic.GateLogic)
local LaunchMath = require(ReplicatedStorage.shared.logic.LaunchMath)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local Net = require(ServerScriptService.server.net.NetServer)
local ProgressLogic = require(ReplicatedStorage.shared.logic.ProgressLogic)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)
local RewardService = require(ServerScriptService.server.economy.RewardService)
local SessionStore = require(ServerScriptService.server.player.SessionStore)
local TimingLogic = require(ReplicatedStorage.shared.logic.TimingLogic)
local VehicleSpawner = require(script.Parent.VehicleSpawner)

type Phase = "Riding" | "Flying" | "Finished"
type Run = {
    id: number,
    phase: Phase,
    lane: MapRefs.Lane,
    vehicle: Model?,
    carSpeed: number,
    driveTime: number,
    createdAt: number,
    driveBeginAt: number?,
    timing: TimingLogic.Result,
    timingPressed: boolean,
    launchAt: number?,
    launchSpeed: number,
    rarity: string,
    tracker: FlightTracker.Tracker,
    separated: boolean,
    boneCounts: { [string]: number },
    boneCoins: number,
    boneTimes: { number },
    boneLast: { [string]: number },
    chain: number, -- серия костей (3а): длина, время последней, лучшая, число CRIT
    chainAt: number,
    bestChain: number,
    crits: number,
    carCoins: number,
    carParts: number,
    lastPartAt: number,
    -- v3: ворота и деньги
    vehicleId: string,
    gateRank: number,
    reachZone: number, -- зоны глубже заперты (решает сервер)
    moneyMult: number, -- перерождение × Index, на все деньги захода
    partLimit: number, -- PARTS: сколько деталей платят
    -- способность машины (AbilityGuard): правила, потолок глубины после ложной заявки, принятые заявки
    ability: AbilityLogic.State?,
    abilityCap: number?,
    abilityUses: number,
}

local RunManager = {}

local runs: { [Player]: Run } = {}
local laneBusy: { [number]: Player } = {}
local prompts: { [number]: ProximityPrompt } = {}
local nextRunId = 0

local function setLaneBusy(index: number, player: Player?)
    laneBusy[index] = player :: any
    local p = prompts[index]
    if p then
        p.Enabled = player == nil
    end
end

local function cleanupVehicle(run: Run, delay: number)
    local v = run.vehicle
    run.vehicle = nil
    if v then
        task.delay(delay, function()
            v:Destroy()
        end)
    end
end

local function releaseLane(run: Run, player: Player)
    if laneBusy[run.lane.index] == player then
        setLaneBusy(run.lane.index, nil)
    end
end

local function rootPart(player: Player): BasePart?
    local c = player.Character
    local p = c
        and (
            c:FindFirstChild("UpperTorso")
            or c:FindFirstChild("Torso")
            or c:FindFirstChild("HumanoidRootPart")
        )
    return if p and p:IsA("BasePart") then p else nil
end

-- Нижняя граница разрешённой зоны по карте (студы глубины); nil — зона дальше карты (ворот нет).
local function reachBottom(reach: number): (number?, boolean)
    local zones = MapRefs.zones()
    local deepest = 0
    local bottom: number? = nil
    for _, z in zones do
        deepest = math.max(deepest, z.index)
        if z.index == reach then
            bottom = z.bottom
        end
    end
    -- есть ли на карте зона за воротами (иначе ворот физически нет и запирать нечего)
    return bottom, reach < deepest
end

-- Зона для денег: где тело по серверу, но не глубже разрешённой (клиентской зоне не верим).
local function payZone(run: Run, depth: number): number
    local z = math.max(1, DepthLogic.zoneAt(depth, MapRefs.zones() :: any))
    return math.min(z, run.reachZone)
end

local function abort(player: Player, reason: string)
    local run = runs[player]
    if not run then
        return
    end
    Logger.warn("Run", `{player.Name}: заход {run.id} отменён ({reason})`)
    runs[player] = nil
    releaseLane(run, player)
    cleanupVehicle(run, 0)
    Net.RunAborted.Fire(player, { runId = run.id, reason = reason })
    if player.Parent then
        task.spawn(player.LoadCharacterAsync, player)
    end
end

local separate: (Player, Run) -> ()

local function finalize(
    player: Player,
    clientDepth: number?,
    info: { bones: number, bestCombo: number, hits: number }?
)
    local run = runs[player]
    local session = SessionStore.get(player)
    if not run or run.phase ~= "Flying" or not session then
        return
    end
    run.phase = "Finished"
    cleanupVehicle(run, Balance.Impact.VehicleDespawnDelay)
    -- клиент мог отменить заход (респавн) и никогда не закрыть итоги — не держим игрока «в заходе» вечно
    task.delay(Balance.Validation.ResultsCloseTimeout, function()
        if runs[player] == run and run.phase == "Finished" then
            runs[player] = nil
        end
    end)
    local now = os.clock()
    local cliffY = MapRefs.cliffY()
    local root = rootPart(player)
    -- тело уничтожено (упало ниже FallenPartsDestroyHeight) → последний сэмпл сервера, не 0
    local hasSamples = #run.tracker.samples > 0
    local serverDepth = if cliffY and root
        then DepthLogic.depth(cliffY, root.Position.Y)
        elseif hasSamples then run.tracker.depth
        else nil
    local flightTime = now - (run.launchAt or now)
    local mapBottom = MapRefs.maxDepth()
    local depth, flags = FlightValidator.validate({
        clientDepth = clientDepth or serverDepth or 0,
        serverDepth = serverDepth,
        flightTime = flightTime,
        maxDepth = mapBottom,
    }, Balance.Validation)
    if #flags > 0 then
        Logger.warn(
            "Run",
            `{player.Name}: итог поправлен сервером ({table.concat(flags, ",")})`
        )
    end
    -- §34b: вылет из карты → по наибольшей глубине внутри тоннеля (тот же путь для итога клиента,
    -- таймаута полёта и смерти тела). Нет тела → «вне», если последний сэмпл был вне тоннеля.
    local endedOutside = if root
        then not FlightTracker.insideTunnel(root.Position)
        else hasSamples and not run.tracker.inside
    local outDepth = FlightValidator.outOfMap(
        depth,
        flags,
        run.tracker.maxInsideDepth,
        endedOutside,
        FlightValidator.depthCap(flightTime, mapBottom, Balance.Validation)
    )
    if outDepth ~= depth or table.find(flags, "out_of_map") then
        Logger.warn(
            "Run",
            `{player.Name}: вылет из карты — глубина {math.floor(depth)} → {math.floor(
                outDepth
            )} (наибольшая в тоннеле)`
        )
        depth = outDepth
    end
    -- способность: после ложной заявки глубина не дальше, чем тело было в тот момент
    if run.abilityCap and depth > run.abilityCap then
        Logger.warn(
            "Run",
            `{player.Name}: глубина {math.floor(depth)} → {math.floor(run.abilityCap)} (ложная способность)`
        )
        depth = run.abilityCap
    end
    -- v3: ворота. Глубже разрешённой зоны тело засчитываться не может (решает сервер, не физика).
    local bottom, gateAhead = reachBottom(run.reachZone)
    local blockedGate: number? = nil
    if bottom and gateAhead then
        if depth > bottom + Balance.Gates.DepthSlack then
            Logger.warn(
                "Run",
                `{player.Name}: глубина {math.floor(depth)} за воротами зоны {run.reachZone + 1} — обрезана`
            )
        end
        depth = math.min(depth, bottom - 0.5)
        if depth >= bottom - Balance.Gates.NearGateDistance then
            blockedGate = run.reachZone + 1
        end
    end
    local stopZone = payZone(run, depth)
    -- Need-a-ride (contracts §28): во весь экран только в первый раз у этих ворот
    local firstBlockAtGate = false
    if blockedGate then
        local key = tostring(blockedGate)
        firstBlockAtGate = session.seenGateBlock[key] ~= true
        session.seenGateBlock[key] = true
    end

    local reward = RewardService.finishRun(
        player,
        session,
        depth,
        now - (run.launchAt or now),
        if info then info.hits else 0,
        run.bestChain, -- лучшая серия костей — по серверу (3а), клиентской не верим
        run.boneCoins + run.carCoins,
        run.moneyMult,
        stopZone,
        run.launchSpeed
    )
    local boneList = {}
    for bone, count in run.boneCounts do
        table.insert(boneList, { bone = bone, count = math.min(count, 255) })
    end
    table.sort(boneList, function(a, b)
        return a.bone < b.bone
    end)
    Net.RunResult.Fire(player, {
        runId = run.id,
        depth = depth,
        isRecord = reward.isRecord,
        bestCombo = reward.bestCombo,
        bones = if info then info.bones else 0,
        coins = reward.coins,
        timing = run.timing,
        launchSpeed = run.launchSpeed,
        luckPotion = reward.luckPotion,
        boneCoins = run.boneCoins,
        carCoins = run.carCoins,
        boneList = boneList,
        carParts = math.min(run.carParts, 255),
        crits = math.min(run.crits, 65535),
        zoneIndex = stopZone,
        reachZone = run.reachZone,
        blockedGate = blockedGate,
        needRarity = if blockedGate
            then GateLogic.rarityForZone(Balance :: any, blockedGate) :: any
            else nil,
        firstBlockAtGate = firstBlockAtGate,
        moneyMult = run.moneyMult,
    })
    Logger.info(
        "Run",
        `{player.Name}: глубина {math.floor(depth)} (рекорд: {reward.isRecord}), тайминг {run.timing}, кости +{run.boneCoins} ({#boneList} типов), машина +{run.carCoins} ({run.carParts} дет.)`
    )
    if game:GetService("RunService"):IsStudio() then
        -- для серий заходов (DevHooks): последний итог
        player:SetAttribute(
            "DbgLastResult",
            `{run.id};{math.floor(depth)};{run.timing};{math.floor(run.launchSpeed)};{run.boneCoins};{run.carCoins};{run.carParts};{run.bestChain};{run.crits}`
        )
    end
end

local function start(player: Player, lane: MapRefs.Lane)
    local session = SessionStore.get(player)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not session or runs[player] or not character or not humanoid or humanoid.Health <= 0 then
        return
    end
    if laneBusy[lane.index] then
        return
    end
    if not character:FindFirstChild(RagdollRig.FOLDER) then
        Logger.warn(
            "Run",
            `{player.Name}: риг ещё не построен, старт отклонён`
        )
        return
    end
    local owned = SessionStore.vehicle(session, session.selectedUid)
    if not owned then
        Logger.warn("Run", `{player.Name}: нет выбранной машины`)
        return
    end

    nextRunId += 1
    local runId = nextRunId
    local speed = SessionStore.speedOf(owned)
    local rarity = SessionStore.rarityOf(owned)
    local gateRank = SessionStore.gateRankOf(session, owned)
    local reachZone = GateLogic.reachZone(Balance.Zones, gateRank)
    -- перерождение × Index × бусты (пасс 2x, VIP, личный и серверный x2 — на момент старта захода)
    local moneyMult = SessionStore.runMult(session)
    local vehicle = VehicleSpawner.spawn(
        owned.vehicleId,
        owned.level,
        owned.mutation,
        lane,
        `Run_{player.UserId}_{runId}`,
        player
    )
    if not vehicle then
        return
    end
    local driveTime = DriveProfile.duration(speed, Balance.Drive)
    local run: Run = {
        id = runId,
        phase = "Riding",
        lane = lane,
        vehicle = vehicle,
        carSpeed = speed,
        driveTime = driveTime,
        createdAt = os.clock(),
        driveBeginAt = nil,
        timing = "Miss",
        timingPressed = false,
        launchAt = nil,
        launchSpeed = speed,
        rarity = rarity,
        tracker = FlightTracker.new(),
        separated = false,
        boneCounts = {},
        boneCoins = 0,
        boneTimes = {},
        boneLast = {},
        chain = 0,
        chainAt = -math.huge,
        bestChain = 0,
        crits = 0,
        carCoins = 0,
        carParts = 0,
        lastPartAt = -math.huge,
        vehicleId = owned.vehicleId,
        gateRank = gateRank,
        reachZone = reachZone,
        moneyMult = moneyMult,
        partLimit = ProgressLogic.partCount(Balance :: any, owned.vehicleId),
        ability = AbilityGuard.stateFor(owned.vehicleId),
        abilityCap = nil,
        abilityUses = 0,
    }
    runs[player] = run
    setLaneBusy(lane.index, player)

    Net.RunStart.Fire(player, {
        runId = runId,
        laneIndex = lane.index,
        vehicleName = vehicle.Name,
        rarity = rarity :: any,
        carSpeed = speed,
        driveTime = driveTime,
        firstRun = session.runsCompleted == 0,
        gateRank = gateRank,
        reachZone = reachZone,
        moneyMult = moneyMult,
        vehicleId = owned.vehicleId,
    })
    Logger.info(
        "Run",
        `{player.Name}: старт {runId} на полосе {lane.index}, {owned.vehicleId} v={math.floor(
            speed
        )}`
    )

    -- Клиент не довёл машину до барьера — отмена, полоса освобождается.
    local limit = Balance.Drive.StartDelay
        + DriveProfile.totalRealTime(driveTime, Balance.Timing)
        + Balance.Validation.RideTimeoutSlack
    task.delay(limit, function()
        local r = runs[player]
        if r and r.id == runId and r.phase == "Riding" then
            abort(player, "ride_timeout")
        end
    end)
end

local function onTimingPress(player: Player, data: { runId: number, pos: number })
    local run = runs[player]
    if
        not run
        or run.id ~= data.runId
        or run.phase ~= "Riding"
        or run.timingPressed
        or not run.driveBeginAt
    then
        return
    end
    run.timingPressed = true
    local tau =
        DriveProfile.tauAtRealTime(os.clock() - run.driveBeginAt, run.driveTime, Balance.Timing)
    local serverPos = DriveProfile.timingPos(tau, run.driveTime, Balance.Timing)
    local pos = TimingLogic.reconcile(data.pos, serverPos, Balance.Timing.ServerTolerance)
    run.timing = TimingLogic.evaluate(pos, Balance.Timing)
    if pos ~= data.pos then
        Logger.debug(
            "Run",
            `{player.Name}: тайминг клиента {data.pos} → сервер {tostring(pos)}`
        )
    end
end

local function onLaunch(player: Player, runId: number)
    local run = runs[player]
    if not run or run.id ~= runId or run.phase ~= "Riding" then
        return
    end
    local now = os.clock()
    local expected = DriveProfile.totalRealTime(run.driveTime, Balance.Timing)
    local elapsed = now - (run.driveBeginAt or run.createdAt)
    if elapsed < expected - Balance.Validation.LaunchEarlySlack then
        Logger.warn(
            "Run",
            `{player.Name}: удар раньше расчётного ({elapsed} < {expected}), тайминг сброшен`
        )
        run.timing = "Miss"
    end
    run.phase = "Flying"
    run.launchAt = now
    run.launchSpeed =
        LaunchMath.launchSpeed(run.carSpeed, TimingLogic.bonus(run.timing, Balance.Timing))

    releaseLane(run, player)

    -- Клиент не прислал разделение (нет зоны, обрыв связи) — разделяем сами.
    task.delay(
        Balance.Separation.FallbackTime + 3 + AbilityGuard.separationDelay(run :: any),
        function()
            local r = runs[player]
            if r and r.id == runId and r.phase == "Flying" and not r.separated then
                separate(player, r)
            end
        end
    )

    local limit = Balance.Stop.MaxFlightTime + Balance.Validation.FlightTimeoutSlack
    task.delay(limit, function()
        local r = runs[player]
        if r and r.id == runId and r.phase == "Flying" then
            Logger.warn(
                "Run",
                `{player.Name}: клиент не прислал итог, считаю по серверу`
            )
            finalize(player, nil, nil)
        end
    end)
end

-- Разделение игрока и машины (contracts §12): тело становится рэгдоллом, физика тела — у клиента.
separate = function(player: Player, run: Run)
    run.separated = true
    local character = player.Character
    if character then
        RagdollRig.setEnabled(character, true)
        -- После выключения суставов тело — много сборок; закрепляем владение за игроком.
        for _, p in RagdollRig.bodyParts(character) do
            if not p.Anchored then
                p:SetNetworkOwner(player)
            end
        end
    end
end

local function onSeparate(player: Player, runId: number)
    local run = runs[player]
    if run and run.id == runId and run.phase == "Flying" and not run.separated then
        separate(player, run)
    end
end

-- Сломанная кость: только после разделения, не чаще MaxPerSecond, цена по лимиту за заход
-- и по зоне, где тело сейчас по данным сервера (клиентской зоне не верим).
local function onBoneBroken(player: Player, msg: { runId: number, bone: string, impact: number })
    local run = runs[player]
    local B = Balance.Bones
    if not run or run.id ~= msg.runId or run.phase ~= "Flying" or not run.separated then
        return
    end
    if not B.Types[msg.bone] then
        return
    end
    local now = os.clock()
    local times = run.boneTimes
    while #times > 0 and now - times[1] > 1 do
        table.remove(times, 1)
    end
    local last = run.boneLast[msg.bone]
    if #times >= B.MaxPerSecond or (last and now - last < B.Cooldown * 0.5) then
        Logger.warn(
            "Run",
            `{player.Name}: кость {msg.bone} отклонена — слишком часто`
        )
        return
    end
    table.insert(times, now)
    run.boneLast[msg.bone] = now
    local count = run.boneCounts[msg.bone] or 0
    local zoneIndex = payZone(run, run.tracker.depth)
    -- сила удара: не больше, чем позволяет скорость тела по данным сервера (решение Даниила, 2в)
    local maxImpact = FlightTracker.maxSpeed(run.tracker, player, 1) * B.ImpactServerSlack + 30
    local impact = math.clamp(if msg.impact == msg.impact then msg.impact else 0, 0, maxImpact)
    local amount = BoneLogic.price(
        msg.bone,
        count,
        B.Types,
        BoneLogic.zoneMult(zoneIndex, B.ZoneMult),
        BoneLogic.impactMult(impact, B.Impact) * BoneLogic.impactMult(run.launchSpeed, B.Launch)
    )
    -- серия и CRIT (3а): считает сервер по времени прихода, окно с запасом на сеть
    local C = Balance.BoneCombo
    run.chain = BoneLogic.chainNext(run.chain, run.chainAt, now, C.Window + C.ServerSlack)
    run.chainAt = now
    run.bestChain = math.max(run.bestChain, run.chain)
    local crit = BoneLogic.isCrit(impact, C.CritImpact)
    if crit then
        run.crits += 1
    end
    amount = math.floor(
        amount
                * BoneLogic.comboMult(run.chain, C.Steps)
                * (if crit then C.CritMult else 1)
                * run.moneyMult
            + 0.5
    )
    run.boneCounts[msg.bone] = count + 1
    run.boneCoins += amount
    local data = SessionStore.get(player)
    if data then
        data.bonesTotal += 1 -- в StateSync уйдёт с итогом захода
    end
end

-- Оторванная деталь машины: деталь Debris_* этой машины и ещё приварена.
local function onCarPartBroken(player: Player, msg: { runId: number, part: string })
    local run = runs[player]
    local vehicle = run and run.vehicle
    if not run or not vehicle or run.id ~= msg.runId or run.phase ~= "Flying" then
        return
    end
    if run.carParts >= run.partLimit then
        return -- PARTS: больше деталей этой машины за заход не платят
    end
    if string.sub(msg.part, 1, 7) ~= "Debris_" then
        return
    end
    local now = os.clock()
    if now - run.lastPartAt < Balance.CarParts.Cooldown * 0.5 then
        return
    end
    local part = vehicle:FindFirstChild(msg.part, true)
    if not part or not part:IsA("BasePart") then
        return
    end
    local found = false
    for _, d in vehicle:GetDescendants() do
        if d:IsA("WeldConstraint") and (d.Part0 == part or d.Part1 == part) then
            d:Destroy()
            found = true
        end
    end
    if not found then
        return
    end
    run.lastPartAt = now
    run.carParts += 1
    -- v3: деталь × редкость × зона, где сейчас машина (не глубже разрешённой) × множитель денег
    local cliffY = MapRefs.cliffY()
    local body = vehicle.PrimaryPart
    local carDepth = if cliffY and body then DepthLogic.depth(cliffY, body.Position.Y) else 0
    run.carCoins += math.floor(
        BoneLogic.carPartPrice(
            run.rarity,
            Balance.CarParts.CoinsPerPart,
            Balance.CarParts.RarityMult
        )
                * BoneLogic.zoneMult(payZone(run, carDepth), Balance.Bones.ZoneMult)
                * run.moneyMult
            + 0.5
    )
end

local function onFinish(player: Player, data: any)
    local run = runs[player]
    if not run or run.id ~= data.runId then
        return
    end
    finalize(
        player,
        data.depth,
        { bones = data.bones, bestCombo = data.bestCombo, hits = data.hits }
    )
end

local function onClose(player: Player, runId: number)
    local run = runs[player]
    if not run or run.id ~= runId or run.phase ~= "Finished" then
        return
    end
    runs[player] = nil
    task.spawn(player.LoadCharacterAsync, player) -- новый персонаж: моторы и гуманоид в исходном состоянии, спавн у гаража
end

-- Сервер следит за телом в полёте: история позиций и ворота зон.
local function trackFlights()
    local acc = 0
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.1 then
            return
        end
        acc = 0
        local cliffY = MapRefs.cliffY()
        for player, run in runs do
            if run.phase == "Flying" then
                local depth = FlightTracker.sample(run.tracker, player, cliffY)
                local data = SessionStore.get(player)
                if depth and data then
                    -- зоны за запертыми воротами не открываются, даже если тело туда провалилось
                    local bottom = reachBottom(run.reachZone)
                    -- вне тоннеля (вылет из карты) зоны открываются только по наибольшей глубине внутри
                    local counted = if run.tracker.inside
                        then depth
                        else math.min(depth, run.tracker.maxInsideDepth or 0)
                    RewardService.checkZones(
                        player,
                        data,
                        if bottom then math.min(counted, bottom - 0.5) else counted
                    )
                end
            end
        end
    end)
end

local function makePrompt(lane: MapRefs.Lane)
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "StartPrompt"
    prompt.ActionText = "Start"
    prompt.ObjectText = "Launch"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonA
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = lane.startPad
    prompt.Triggered:Connect(function(player)
        start(player, lane)
    end)
    prompts[lane.index] = prompt
end

function RunManager.start()
    local lanes = MapRefs.lanes()
    for _, lane in lanes do
        makePrompt(lane)
    end
    Logger.info("Run", `полос найдено: {#lanes}`)

    Net.DriveBegin.SetCallback(function(player, runId)
        local run = runs[player]
        if run and run.id == runId and run.phase == "Riding" and not run.driveBeginAt then
            run.driveBeginAt = os.clock()
        end
    end)
    Net.TimingPress.SetCallback(onTimingPress)
    Net.Launch.SetCallback(onLaunch)
    Net.RunFinish.SetCallback(onFinish)
    Net.CloseResults.SetCallback(onClose)
    Net.Separate.SetCallback(onSeparate)
    Net.BoneBroken.SetCallback(onBoneBroken)
    Net.CarPartBroken.SetCallback(onCarPartBroken)
    Net.AbilityUse.SetCallback(function(player, msg)
        local run = runs[player]
        if run and run.id == msg.runId then
            AbilityGuard.onUse(player, run :: any, msg.ability)
        end
    end)
    trackFlights()

    Players.PlayerRemoving:Connect(function(player)
        local run = runs[player]
        if run then
            runs[player] = nil
            releaseLane(run, player)
            cleanupVehicle(run, 0)
        end
    end)
end

-- Смерть посреди захода: в полёте — итог по серверу, на разгоне — отмена.
function RunManager.onCharacterDied(player: Player)
    local run = runs[player]
    if not run then
        return
    end
    if run.phase == "Flying" then
        finalize(player, nil, nil)
    elseif run.phase == "Riding" then
        abort(player, "died")
    end
end

-- Только Studio (DevHooks): старт захода без ProximityPrompt — для серий заходов при подборе баланса.
function RunManager.debugStart(player: Player, laneIndex: number): boolean
    local lane = MapRefs.lane(laneIndex)
    if not lane or runs[player] then
        return false
    end
    start(player, lane)
    return runs[player] ~= nil
end

function RunManager.isInRun(player: Player): boolean
    return runs[player] ~= nil
end

return RunManager
