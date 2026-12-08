--!strict
-- Rocket Couch — Couch Rocket (AUTO, GDD-core-v3 §6): в SeparationZone игрок НЕ отделяется — duration с
-- летит на диване с ракетной тягой вдоль желоба (Accel до цели = скорость вылета × TargetMult; низко над полом
-- ракета гасит часть гравитации — Lift, выше подъёма нет; боковая скорость гасится — SideDamp; без пола
-- под диваном — катапульта сразу), затем катапультируется (EjectUp/EjectForward сверх обычного разделения).
-- Ворота по рангу: пускающие диван пробивает сам (gate_break, выстрел §31), перед запертыми (ближе GateLookahead с
-- или касание) — катапульта сразу, и ворота встречает тело (ObstacleReactor отбивает). Ломаемое по пути ломается
-- локально (как у тела) и возвращается после итогов. Feedback: _start (зажигание), _hit (катапульта),
-- _end (тяга выключена). Пламя/дым ракеты — VFX (source = модель дивана).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.Parent.flight.BodyControl)
local Chute = require(script.Parent.Chute)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local GateLogic = require(ReplicatedStorage.shared.logic.GateLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)

local CouchRocket = {}

local STALL_SPEED = 6 -- studs/s: диван упёрся — катапульта раньше
local STALL_TIME = 0.5

local function tagOf(hit: BasePart): (Instance?, string?)
    local inst: Instance? = hit
    for _ = 1, 4 do
        if not inst or inst == workspace then
            break
        end
        if inst.Name == "RarityGate" or inst:HasTag("RarityGate") then
            return inst, "RarityGate"
        end
        for _, tag in { "Breakable", "StopCatch" } do
            if inst:HasTag(tag) then
                return inst, tag
            end
        end
        inst = inst.Parent
    end
    return nil, nil
end

-- Ломаемое на пути дивана: локально, с возвратом после итогов (r:addRestore).
local function breakLocal(r: any, obstacle: Instance)
    local parts: { BasePart } = {}
    if obstacle:IsA("BasePart") then
        table.insert(parts, obstacle)
    end
    for _, d in obstacle:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(parts, d)
        end
    end
    for _, p in parts do
        local t, cc, ct = p.Transparency, p.CanCollide, p.CanTouch
        p.Transparency = 1
        p.CanCollide = false
        p.CanTouch = false
        r:addRestore(function()
            if p.Parent then
                p.Transparency, p.CanCollide, p.CanTouch = t, cc, ct
            end
        end)
    end
end

local function publish(r: any, cliffY: number, zones: any, y: number)
    local ctx = r.ctx
    local depth = DepthLogic.depth(cliffY, y)
    ClientStore.set({
        flight = {
            depth = DepthLogic.toMeters(depth, Balance.Depth.MetersPerStud),
            combo = 0,
            comboMult = 1,
            zoneIndex = math.min(math.max(DepthLogic.zoneAt(depth, zones), 1), ctx.reachZone),
            firstRun = ctx.firstRun,
            reachZone = ctx.reachZone,
            gateRank = ctx.gateRank,
            ability = r:ui(os.clock()),
        },
    })
end

-- Блокирует на время полёта на диване. Возвращает добавку скорости для катапульты (или nil — способность
-- не сработала, обычное разделение).
function CouchRocket.ride(r: any): Vector3?
    local ctx = r.ctx
    r:arm()
    if not r:tryUse("auto") then
        return nil
    end
    local body: BasePart = ctx.body
    local p = r.def.params
    local target = AbilityLogic.rocketTarget(r.def, ctx.launchSpeed, Balance.Body.MaxSpeed)
    local gates = Chute.gates()
    local cliffY = MapRefs.cliffY() or body.Position.Y
    local zones = MapRefs.zones()
    local torso = BodyControl.torso(ctx.character)
    r:fx("start", {
        position = body.Position,
        velocity = body.AssemblyLinearVelocity,
        speed = body.AssemblyLinearVelocity.Magnitude,
        source = ctx.vehicle,
        target = torso,
        duration = r.def.duration,
    })

    local stopWhy: string? = nil
    local conns: { RBXScriptConnection } = {}
    for _, d in ctx.vehicle:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(
                conns,
                d.Touched:Connect(function(hit: BasePart)
                    if
                        stopWhy
                        or hit:IsDescendantOf(ctx.vehicle)
                        or hit:IsDescendantOf(ctx.character)
                    then
                        return
                    end
                    local obstacle, tag = tagOf(hit)
                    if not obstacle then
                        return
                    end
                    if tag == "Breakable" then
                        breakLocal(r, obstacle)
                        Feedback.play(
                            "break",
                            {
                                position = hit.Position,
                                obstacle = obstacle.Name,
                                tag = tag,
                                speed = body.AssemblyLinearVelocity.Magnitude,
                                strength = 1,
                            } :: Feedback.Data
                        )
                    elseif
                        tag == "RarityGate"
                        and (tonumber(obstacle:GetAttribute("GateRank")) or 99) <= ctx.reachZone
                    then
                        return -- пропускающие ворота ломает проверка впереди (gateAhead)
                    else
                        stopWhy = tag -- запертые ворота / ловушка: дальше — телом
                    end
                end)
            )
        end
    end

    local t0 = os.clock()
    local slowFor = 0
    local dir = ctx.launchDir
    local down = Vector3.new(0, -p.FloorRay, 0)
    local conn = RunService.PreSimulation:Connect(function(dt)
        if stopWhy or ctx.cancelled or not body.Parent then
            stopWhy = stopWhy or "cancel"
            return
        end
        local v = body.AssemblyLinearVelocity
        -- желоб открыт сверху: подъём только низко над полом (HoverHeight), выше — обычное падение.
        -- Нет пола под диваном (вылетел из желоба) — катапульта сразу.
        local hit = workspace:Raycast(body.Position, down, r.params)
        if not hit then
            stopWhy = "no_floor"
            return
        end
        local height = body.Position.Y - hit.Position.Y
        if hit.Normal.Y > 0.3 then
            local t = Vector3.new(0, -1, 0) - hit.Normal * -hit.Normal.Y
            if t.Magnitude > 0.05 then
                dir = t.Unit -- вниз по склону; на плоском — прежнее направление
            end
        end
        local nv = v
        if v:Dot(dir) < target then
            nv += dir * p.Accel * dt
        end
        if height < p.HoverHeight then
            nv += Vector3.yAxis * workspace.Gravity * p.Lift * dt -- «летит» низко над полом, выше не поднимается
        end
        -- ракета рулит вдоль желоба: гасим боковую скорость (иначе диван уходит к стене/за стену)
        local side = dir:Cross(Vector3.yAxis)
        if side.Magnitude > 1e-3 then
            side = side.Unit
            nv -= side * nv:Dot(side) * math.min(1, p.SideDamp * dt)
        end
        if nv.Magnitude > r.def.maxSpeed then
            nv = nv.Unit * r.def.maxSpeed
        end
        body.AssemblyLinearVelocity = nv
        local g = Chute.gateAhead(gates, body.Position, nv, p.GateLookahead)
        if g then
            if g.rank <= ctx.reachZone then
                -- ранг пускает: диван пробивает ворота (как тело — ObstacleReactor), выстрел §31
                table.remove(gates, table.find(gates, g) :: number)
                breakLocal(r, g.inst)
                local speed = GateLogic.launchSpeed(
                    nv.Magnitude,
                    g.launch,
                    ctx.launchSpeed,
                    Balance.Gates.LaunchSpeedK,
                    r.def.maxSpeed
                )
                if nv.Magnitude > 1 then
                    body.AssemblyLinearVelocity = nv.Unit * speed
                end
                Feedback.play(
                    "gate_break",
                    {
                        position = g.cf.Position,
                        center = g.cf.Position,
                        obstacle = g.inst.Name,
                        tag = "RarityGate",
                        speed = speed,
                        velocity = nv,
                        strength = 1.2,
                    } :: Feedback.Data
                )
            else
                stopWhy = "gate_ahead" -- запертые ворота встречает тело и отскакивает
            end
        end
        slowFor = if nv.Magnitude < STALL_SPEED then slowFor + dt else 0
        if slowFor > STALL_TIME then
            stopWhy = "stall"
        end
        if os.clock() - t0 >= r.def.duration then
            stopWhy = "time"
        end
        publish(r, cliffY, zones :: any, body.Position.Y)
    end)
    while not stopWhy do
        RunService.Heartbeat:Wait()
    end
    conn:Disconnect()
    for _, c in conns do
        c:Disconnect()
    end
    Logger.info(
        "Ability",
        `CouchRocket: {string.format("%.1f", os.clock() - t0)} с, конец: {stopWhy}`
    )
    r:fx("end", { position = body.Position, source = ctx.vehicle, target = torso })
    return dir * p.EjectForward + Vector3.yAxis * p.EjectUp
end

-- Активная фаза — только полёт на диване (ride блокирует поток); после катапульты остановку не держим.
function CouchRocket.blocksStop(_r: any, _now: number): boolean
    return false
end

return CouchRocket
