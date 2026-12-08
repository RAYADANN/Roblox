--!strict
-- Полёт (ядро 2а, contracts §12): тело скользит и кувыркается по скользкому желобу, управления нет.
-- Мягкие препятствия, кости и деньги за них, детали машины, защита от прохода сквозь стены,
-- условие остановки, глубина для UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.BodyControl)
local BoneTracker = require(script.Parent.BoneTracker)
local CarWreck = require(script.Parent.CarWreck)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local ComboTracker = require(ReplicatedStorage.shared.logic.ComboTracker)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Feel = require(ReplicatedStorage.shared.config.Feel)
local ImpactSystem = require(script.Parent.ImpactSystem)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local ObstacleReactor = require(script.Parent.ObstacleReactor)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)
local RunTypes = require(script.Parent.Parent.run.RunTypes)
local SlowMo = require(script.Parent.Parent.fx.SlowMo)
local StopDetector = require(ReplicatedStorage.shared.logic.StopDetector)
local TumbleAssist = require(script.Parent.TumbleAssist)

type RunCtx = RunTypes.RunCtx
export type FlightStats = {
    reason: RunTypes.StopReason,
    depth: number, -- studs
    flightTime: number,
    bones: number,
    bestCombo: number, -- 3а: лучшая серия костей (прогноз клиента; в итоге — серверная)
    crits: number,
    hits: number,
    restore: () -> (), -- вернуть сломанные препятствия (вызвать при выходе из итогов)
}

local FlightController = {}

local IMPACT_GRACE = Balance.Impact.SlowMoTime + 0.15 -- в слоумо скорости меняются скриптом

local function clampSpeed(parts: { BasePart }, max: number)
    for _, p in parts do
        local v = p.AssemblyLinearVelocity
        if v.Magnitude > max then
            p.AssemblyLinearVelocity = v.Unit * max
        end
    end
end

-- Защита от прохода сквозь стены: луч от прошлой позиции торса к текущей. Срабатывает, только
-- если за кадр торс сместился больше своей толщины И двигался внутрь поверхности.
local ANTI_TUNNEL_MIN_STEP = 2
local ANTI_TUNNEL_COOLDOWN = 0.2
local lastAntiTunnel = 0

local function antiTunnel(
    character: Model,
    torso: BasePart,
    last: Vector3,
    params: RaycastParams,
    now: number
): boolean
    local delta = torso.Position - last
    if delta.Magnitude < ANTI_TUNNEL_MIN_STEP or now - lastAntiTunnel < ANTI_TUNNEL_COOLDOWN then
        return false
    end
    local hit = workspace:Raycast(last, delta, params)
    if not hit or delta:Dot(hit.Normal) >= 0 then
        return false
    end
    lastAntiTunnel = now
    character:PivotTo(character:GetPivot() + (hit.Position + hit.Normal * 1.5 - torso.Position))
    local e = BodyControl.profile().elasticity
    for _, p in RagdollRig.bodyParts(character) do
        local v = p.AssemblyLinearVelocity
        local vn = v:Dot(hit.Normal)
        if vn < 0 then
            p.AssemblyLinearVelocity = v - hit.Normal * vn * (1 + e)
        end
    end
    Logger.debug("Flight", `анти-туннель: {hit.Instance:GetFullName()}`)
    return true
end

-- Блокирует до остановки тела.
function FlightController.run(ctx: RunCtx): FlightStats
    local character = ctx.character
    local torso = BodyControl.torso(character) :: BasePart
    local parts = RagdollRig.bodyParts(character)
    local cliffY = MapRefs.cliffY() or torso.Position.Y
    local zones = MapRefs.zones()

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore: { Instance } = { character }
    local runs = workspace:FindFirstChild("Runs")
    if runs then
        table.insert(ignore, runs)
    end
    params.FilterDescendantsInstances = ignore
    params.RespectCanCollide = true

    local tumble = TumbleAssist.new()
    local combo = ComboTracker.new(Balance.Combo)
    local impacts = ImpactSystem.new(character, params)
    local bones = BoneTracker.new(ctx.runId, ctx.launchSpeed, ctx.moneyMult)
    -- v3 WEIGHT/BOUNCE (GDD-core-v3 §5.2): броня + 0.03 × (W − 3); отбойники/батуты × (0.8 + 0.1 × B)
    local vdef = Balance.Vehicles[ctx.vehicleId]
    local SP = Balance.StatPhysics
    local armor = math.clamp(
        (Balance.Armor[ctx.rarity :: any] or 0)
            + (if vdef then SP.ArmorPerWeight * (vdef.weight - 3) else 0),
        0,
        0.9
    )
    local bounceMult = if vdef then SP.BounceBase + SP.BouncePerPoint * vdef.bounce else 1
    local detector = StopDetector.new(Balance.Stop)
    local caught = false
    local lastObstacleAt = -math.huge
    local depth = 0
    -- деньги — не глубже разрешённой зоны (как на сервере; за ворота тело попасть не должно)
    local function zoneNow(): number
        return math.min(DepthLogic.zoneAt(depth, zones :: any), ctx.reachZone)
    end
    local wreck = CarWreck.new(ctx.runId, ctx.vehicle, ctx.body, ctx.rarity, {
        moneyMult = ctx.moneyMult,
        partLimit = if vdef then vdef.partCount else 99,
        zoneOf = function(y: number): number
            return math.min(
                DepthLogic.zoneAt(DepthLogic.depth(cliffY, y), zones :: any),
                ctx.reachZone
            )
        end,
    })
    -- 3а: удар о препятствие мог дать CRIT/сильный удар — слоумо решается в шаге кадра
    local pendingSlow: { impact: number, critsBefore: number, position: Vector3 }? = nil
    local reactor = ObstacleReactor.new(character, {
        armor = armor,
        bounceMult = bounceMult,
        reachZone = ctx.reachZone,
        launchSpeed = ctx.launchSpeed, -- §31: ворота выстреливают быстрее у быстрых машин
        onGate = function(gateRank: number, passed: boolean)
            if not passed and not ctx.gateBlocked then
                -- отскок от запертых ворот: заход кончается чуть позже (тело успевает отлететь)
                ctx.gateBlocked = gateRank
                task.delay(Balance.Gates.BlockEndDelay, function()
                    caught = true
                end)
            end
        end,
        onCombo = function(points)
            combo:hit(os.clock(), points)
            lastObstacleAt = os.clock()
        end,
        onCatch = function()
            caught = true
        end,
        onHelper = function()
            impacts:forgiveRecent(os.clock())
        end,
        onBone = function(bodyPart, deltaV, impactSpeed, material)
            -- отбойник/ломаемое ломает кость наверняка (сила удара — минимум для кости, шипы — сильнее)
            local critsBefore = bones.crits
            bones:hit(
                bodyPart,
                deltaV or Balance.Bones.MinImpactDv,
                os.clock(),
                zoneNow(),
                impactSpeed,
                material
            )
            pendingSlow =
                { impact = impactSpeed, critsBefore = critsBefore, position = bodyPart.Position }
        end,
        onVelocityChanged = function()
            impacts:reset()
        end,
    })

    local reason: RunTypes.StopReason? = nil
    local lastPos = torso.Position
    local start = os.clock()
    local speedAcc = 0
    -- 3а: замедление меняет скорости скриптом — эти кадры не удары
    local slowConn = SlowMo.onChanged(function()
        impacts:reset()
        wreck:reset()
    end)
    local ability = ctx.ability
    local abilityInfo = if ability
        then {
            character = character,
            torso = torso,
            blocked = false,
            onVelocityChanged = function()
                impacts:reset()
                wreck:reset()
            end,
        }
        else nil
    local slowParts = table.clone(parts)
    if ctx.body and ctx.body.Parent then
        table.insert(slowParts, ctx.body)
    end
    -- Сильный удар или CRIT → слоумо (перезарядку держит SlowMo)
    local function maybeSlowMo(impact: number, critsBefore: number, position: Vector3)
        local crit = bones.crits > critsBefore
        if crit or impact >= Feel.SlowMo.MinImpact then
            SlowMo.trigger(
                slowParts,
                {
                    strength = math.clamp(impact / 150, 0.5, 1.5),
                    impact = impact,
                    crit = crit,
                    position = position,
                } :: Feedback.Data
            )
        end
    end

    local conn = RunService.PreSimulation:Connect(function(dt)
        if reason then
            return
        end
        if ctx.cancelled or not torso.Parent then
            reason = "Timeout"
            return
        end
        local now = os.clock()
        BodyControl.ensureCollision(character)
        clampSpeed(parts, Balance.Body.MaxSpeed)
        if antiTunnel(character, torso, lastPos, params, now) then
            impacts:reset()
        end
        lastPos = torso.Position
        depth = DepthLogic.depth(cliffY, torso.Position.Y)

        if now - start > IMPACT_GRACE then
            local hit = impacts:step(dt, now)
            if hit then
                -- 3а: «броня» машины — вернуть часть скорости, потерянной на ударе
                local nowSpeed = torso.AssemblyLinearVelocity.Magnitude
                local lost = hit.speedBefore - nowSpeed
                if armor > 0 and lost > 0 and nowSpeed > 5 then
                    local k = math.min((nowSpeed + lost * armor) / nowSpeed, 3)
                    BodyControl.scaleVelocity(parts, k)
                    impacts:reset()
                end
                if not impacts:isForgiven(now) then
                    local critsBefore = bones.crits
                    bones:hit(hit.part, hit.deltaV, now, zoneNow(), nil, hit.material)
                    maybeSlowMo(hit.deltaV, critsBefore, hit.part.Position)
                end
                if now - lastObstacleAt > 0.15 then
                    combo:hit(now, Balance.Combo.WallPoints)
                end
            end
            if TumbleAssist.step(tumble, torso, parts, params, BodyControl.profile(), dt, now) then
                impacts:reset() -- отскок от стены — не удар
            end
        else
            impacts:reset()
        end
        impacts:updateSlack(now)
        local ps = pendingSlow
        if ps then
            pendingSlow = nil
            maybeSlowMo(ps.impact, ps.critsBefore, ps.position)
        end
        if ability and abilityInfo then
            abilityInfo.blocked = caught or ctx.gateBlocked ~= nil
            ability:step(dt, now, abilityInfo)
        end
        combo:update(now)
        bones:update(now)
        wreck:step(dt, now)
        speedAcc += dt
        if speedAcc >= 1 / Feel.SpeedLoopRate then
            speedAcc = 0
            Feedback.speed(torso.AssemblyLinearVelocity.Magnitude)
        end

        ClientStore.set({
            flight = {
                depth = DepthLogic.toMeters(depth, Balance.Depth.MetersPerStud),
                combo = bones.chain,
                comboMult = bones.mult,
                zoneIndex = zoneNow(),
                firstRun = ctx.firstRun,
                reachZone = ctx.reachZone, -- v3: зоны глубже заперты (полоса глубины)
                gateRank = ctx.gateRank,
                ability = if ability then ability:ui(now) else nil,
            },
        })

        if caught then
            reason = "Catch"
        elseif ability and ability:blocksStop(now) then
            -- способность держит/толкает тело — остановку не считаем (детектор сбрасывается)
            detector.slowFor = 0
            detector.stuckFor = 0
            detector.hasAnchor = false
            detector.elapsed += dt
        else
            local p = torso.Position
            reason = detector:update(dt, p.X, p.Y, p.Z, torso.AssemblyLinearVelocity.Magnitude)
        end
    end)

    while not reason do
        RunService.Heartbeat:Wait()
    end
    if ctx.gateBlocked and reason ~= "Timeout" then
        reason = "Gate" -- v3: заход кончился у запертых ворот
    end
    conn:Disconnect()
    slowConn()
    SlowMo.cancel()
    Feedback.speed(0)
    reactor:stop()
    RagdollRig.setSlack(character, false, BodyControl.profile())

    return {
        reason = reason :: RunTypes.StopReason,
        depth = depth,
        flightTime = os.clock() - ctx.launchAt,
        bones = bones.total,
        bestCombo = bones.best,
        crits = bones.crits,
        hits = combo.totalHits,
        restore = function()
            reactor:restore()
        end,
    }
end

-- После остановки тело замирает в позе (без дрожания) — красиво для облёта камеры.
function FlightController.freeze(character: Model)
    for _, p in RagdollRig.bodyParts(character) do
        p.AssemblyLinearVelocity = Vector3.zero
        p.AssemblyAngularVelocity = Vector3.zero
        p.Anchored = true
    end
end

return FlightController
