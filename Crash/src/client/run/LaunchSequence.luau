--!strict
-- Ядро 2а (contracts §12): барьера нет.
-- 1) release: на краю обрыва машина становится свободным физическим телом и съезжает в тоннель со
--    скоростью вылета (скорость машины × бонус тайминга) по LaunchPoint.LookVector; игрок на крыше.
-- 2) separate: в SeparationZone игрок и машина разделяются — игрок рэгдолл, скорости сохраняются,
--    лёгкий разлёт; короткое слоумо и отклик.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.Parent.flight.BodyControl)
local DriveController = require(script.Parent.DriveController)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local LaunchMath = require(ReplicatedStorage.shared.logic.LaunchMath)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local Net = require(script.Parent.Parent.net.NetClient)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)
local RunTypes = require(script.Parent.RunTypes)
local SlowMo = require(script.Parent.Parent.fx.SlowMo)
local TimingLogic = require(ReplicatedStorage.shared.logic.TimingLogic)

type RunCtx = RunTypes.RunCtx

local LaunchSequence = {}

local rng = Random.new()

-- v3 WEIGHT (GDD-core-v3 §5.2): плотность × (0.6 + 0.2 × W) — тяжёлая машина пробивает ломаемое.
local function setCarPhysics(ctx: RunCtx)
    local S = Balance.Slide
    local P = Balance.StatPhysics
    local def = Balance.Vehicles[ctx.vehicleId]
    local k = if def then P.DensityBase + P.DensityPerWeight * def.weight else 1
    local props = PhysicalProperties.new(0.7 * k, S.CarFriction, S.CarElasticity, 1, 1)
    for _, d in ctx.vehicle:GetDescendants() do
        if d:IsA("BasePart") then
            d.CustomPhysicalProperties = props
        end
    end
end

-- Край обрыва: машина отпущена, игрок ещё на крыше.
function LaunchSequence.release(ctx: RunCtx)
    local lp = ctx.lane.launchPoint
    ctx.timingResult = if ctx.pressed then ctx.timingResult else "Miss"
    ctx.launchSpeed =
        LaunchMath.launchSpeed(ctx.carSpeed, TimingLogic.bonus(ctx.timingResult, Balance.Timing))
    ctx.launchDir = lp.CFrame.LookVector
    setCarPhysics(ctx)
    ctx.body.AssemblyLinearVelocity = ctx.launchDir * ctx.launchSpeed
    ctx.launchAt = os.clock()
    Net.Launch.Fire(ctx.runId)
    Feedback.kickFov(6)
end

local function insideZone(zone: BasePart, pos: Vector3): boolean
    local p = zone.CFrame:PointToObjectSpace(pos)
    local h = zone.Size / 2
    return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

-- Ждём, пока машина или игрок окажутся в SeparationZone (или запасное условие, если зоны нет).
function LaunchSequence.waitSeparation(ctx: RunCtx)
    local zone = MapRefs.separationZone()
    local cliffY = MapRefs.cliffY() or ctx.body.Position.Y
    local S = Balance.Separation
    local hrp = ctx.character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local t0 = os.clock()
    while not ctx.cancelled and ctx.body.Parent do
        local pos = ctx.body.Position
        if zone then
            if insideZone(zone, pos) or (hrp and insideZone(zone, hrp.Position)) then
                return
            end
        elseif pos.Y < cliffY - S.FallbackDrop then
            return
        end
        if os.clock() - t0 > S.FallbackTime then
            return -- страховка: зону пролетели мимо или её нет
        end
        RunService.Heartbeat:Wait()
    end
end

-- Разделение: игрок — рэгдолл со скоростью машины + лёгкий разлёт. extra — добавка скорости игроку
-- (катапульта Couch Rocket), studs/s.
function LaunchSequence.separate(ctx: RunCtx, extra: Vector3?)
    local S = Balance.Separation
    local carVel = ctx.body.AssemblyLinearVelocity
    local forward = if carVel.Magnitude > 1 then carVel.Unit else ctx.launchDir
    DriveController.unseat(ctx)
    BodyControl.enableRagdoll(ctx.character, ctx.humanoid)
    local profile = BodyControl.profile()
    BodyControl.setVelocity(
        ctx.character,
        carVel + Vector3.yAxis * S.PlayerUp + forward * S.PlayerForward + (extra or Vector3.zero)
    )
    local torso = BodyControl.torso(ctx.character)
    if torso then
        local right = forward:Cross(Vector3.yAxis)
        if right.Magnitude > 1e-3 then
            torso.AssemblyAngularVelocity = right.Unit * profile.launchSpin * rng:NextNumber(0.6, 1)
        end
    end
    ctx.body.AssemblyLinearVelocity = carVel - Vector3.yAxis * S.CarDown
    Net.Separate.Fire(ctx.runId)
    Feedback.play("separation", {
        strength = Balance.Impact.RarityShake[ctx.rarity :: any] or 0.5,
        rarity = ctx.rarity,
        position = ctx.body.Position,
        speed = carVel.Magnitude,
    })
    -- короткое слоумо своего тела и машины
    local parts = RagdollRig.bodyParts(ctx.character)
    table.insert(parts, ctx.body)
    SlowMo.trigger(
        parts,
        { rarity = ctx.rarity, position = ctx.body.Position },
        { force = true, scale = Balance.Impact.SlowMoScale, duration = Balance.Impact.SlowMoTime }
    )
end

return LaunchSequence
