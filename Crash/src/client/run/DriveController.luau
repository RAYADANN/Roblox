--!strict
-- Разгон (GDD 4.1) и окно тайминга (4.2) на клиенте: машина под управлением клиента едет по прямой
-- по таймлайну DriveProfile, игрок приварен к RiderPoint (иначе провалится в корзину тележки).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local CameraController = require(script.Parent.Parent.camera.CameraController)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local DriveProfile = require(ReplicatedStorage.shared.logic.DriveProfile)
local CollectionService = game:GetService("CollectionService")
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local Net = require(script.Parent.Parent.net.NetClient)
local RunTypes = require(script.Parent.RunTypes)

type RunCtx = RunTypes.RunCtx

local DriveController = {}

local RIDER_WELD = "CrashRiderWeld"

-- Переходный период: строитель удаляет барьеры (contracts §12). Пока они на карте — у себя
-- выключаем им коллизию, чтобы машина съезжала с обрыва.
local function disableOldBarriers()
    for _, b in CollectionService:GetTagged("LaunchBarrier") do
        if b:IsA("BasePart") then
            b.CanCollide = false
        end
    end
end

function DriveController.seat(ctx: RunCtx): boolean
    disableOldBarriers()
    local hrp = ctx.character:FindFirstChild("HumanoidRootPart")
    local rider = ctx.vehicle:FindFirstChild("RiderPoint", true)
    if not hrp or not hrp:IsA("BasePart") or not rider or not rider:IsA("BasePart") then
        Logger.warn("Drive", "нет HumanoidRootPart или RiderPoint")
        return false
    end
    local hum = ctx.humanoid
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    hum.JumpHeight = 0
    hum.JumpPower = 0
    -- Верх RiderPoint = где сидит игрок (contracts 3). Смещение таза над сиденьем — по росту ног.
    local seatLift = if hum.RigType == Enum.HumanoidRigType.R15
        then hrp.Size.Y / 2 + hum.HipHeight * 0.5
        else 2
    local top = rider.CFrame * CFrame.new(0, rider.Size.Y / 2, 0)
    hrp.CFrame = top * CFrame.new(0, seatLift, 0)
    local weld = Instance.new("WeldConstraint")
    weld.Name = RIDER_WELD
    weld.Part0 = rider
    weld.Part1 = hrp
    weld.Parent = hrp
    hum.Sit = true
    return true
end

function DriveController.unseat(ctx: RunCtx)
    local hrp = ctx.character:FindFirstChild("HumanoidRootPart")
    local weld = hrp and hrp:FindFirstChild(RIDER_WELD)
    if weld then
        weld:Destroy()
    end
    ctx.humanoid.Sit = false
end

-- Блокирует до удара о барьер (true) или отмены (false).
function DriveController.drive(ctx: RunCtx): boolean
    local laneCf = ctx.lane.vehicleSpawn.CFrame
    local forward = Vector3.new(laneCf.LookVector.X, 0, laneCf.LookVector.Z).Unit
    local model, body = ctx.vehicle, ctx.body
    local startPivot = model:GetPivot()
    local half = model:GetExtentsSize().Z / 2
    local carFront = startPivot.Position:Dot(forward) + half
    -- Ядро 2а: барьера нет — машина едет до края обрыва (CliffEdge) и съезжает с него.
    local edge = MapRefs.cliffEdge()
    local edgeAt = if edge
        then edge.Position:Dot(forward)
        else ctx.lane.launchPoint.Position:Dot(forward)
    local length = edgeAt - carFront
    if length < 10 then
        Logger.warn("Drive", `слишком короткая полоса ({length}), беру 10`)
        length = 10
    end
    local total = ctx.driveTime
    local T = Balance.Timing
    local tau = 0
    local delayLeft = Balance.Drive.StartDelay
    local began = false
    local finished = false
    local maxSpeed = DriveProfile.speedAt(total, total, Balance.Drive.AccelPower, length)

    CameraController.ride(body, forward)
    local conn = RunService.PreSimulation:Connect(function(dt)
        if ctx.cancelled or not model.Parent then
            finished = true
            return
        end
        if delayLeft > 0 then
            delayLeft -= dt
            model:PivotTo(startPivot)
            body.AssemblyLinearVelocity = Vector3.zero
            return
        end
        if not began then
            began = true
            Net.DriveBegin.Fire(ctx.runId)
        end
        tau = DriveProfile.advance(tau, dt, total, T)
        local s = length * DriveProfile.pathFraction(tau, total, Balance.Drive.AccelPower)
        local v = DriveProfile.speedAt(tau, total, Balance.Drive.AccelPower, length)
        local pos = DriveProfile.timingPos(tau, total, T)
        if pos then
            v *= T.SlowScale -- в окне тайминга время замедлено
        end
        model:PivotTo(startPivot + forward * s)
        body.AssemblyLinearVelocity = forward * v
        body.AssemblyAngularVelocity = Vector3.zero
        CameraController.setRideSpeed(v / math.max(maxSpeed, 1))

        if pos then
            ctx.timingPos = pos
            local st = ClientStore.get()
            ClientStore.set({
                phase = if st.phase == "Riding" then "Timing" else st.phase,
                timing = {
                    visible = true,
                    pos = pos,
                    greenFrom = T.GreenFrom,
                    greenTo = T.GreenTo,
                    yellowFrom = T.YellowFrom,
                    yellowTo = T.YellowTo,
                },
            })
        end
        if tau >= total then
            ctx.impactCarSpeed =
                DriveProfile.speedAt(total, total, Balance.Drive.AccelPower, length)
            finished = true
        end
    end)
    while not finished do
        RunService.Heartbeat:Wait()
    end
    conn:Disconnect()
    return not ctx.cancelled and model.Parent ~= nil
end

return DriveController
