--!strict
-- Камера захода (GDD 3: в разгоне и полёте камера автоматическая; 4.1 FOV растёт со скоростью;
-- 4.6 облёт после остановки). Плавное следование, не проходит сквозь стены, тряска из Feedback;
-- 3а: подлёт в слоумо, крен на кувырках.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Feedback = require(script.Parent.Parent.fx.Feedback)
local Feel = require(ReplicatedStorage.shared.config.Feel)
local SlowMo = require(script.Parent.Parent.fx.SlowMo)

type Mode = "Default" | "Ride" | "Flight" | "Orbit"

local C = Feel.Camera
local CameraController = {}

local mode: Mode = "Default"
local target: BasePart? = nil -- машина (Ride) или торс (Flight/Orbit)
local forward = Vector3.new(0, 0, -1) -- направление полосы / начальное направление полёта
local speedFrac = 0 -- 0..1 для FOV в разгоне
local smoothPos: Vector3? = nil
local lookDir = Vector3.new(0, 0, -1)
local orbitAngle = 0
local tumbleRoll = 0 -- 3а: крен на кувырках, градусы
local slowBlend = 0 -- 3а: 0..1 — насколько камера «подлетела» в слоумо
local ignore: { Instance } = {}
local params: RaycastParams? = nil -- пересобирается в enter(); невидимые блокеры дописываются по ходу

local BIND = "CrashCamera"
-- Невидимые стены-ограничители карты (builder-pockets-02-11): тело о них бьётся, камера — нет,
-- иначе камера прыгает к телу у каждого слота. Видимые DeflectorFillet_* камера по-прежнему учитывает.
local CAMERA_IGNORE_PREFIX = "EscapeBlocker_"
local MAX_RAY_PASSES = 4

local function rayParams(): RaycastParams
    local p = params
    if not p then
        p = RaycastParams.new()
        p.FilterType = Enum.RaycastFilterType.Exclude
        p.FilterDescendantsInstances = ignore
        p.RespectCanCollide = true
        params = p
    end
    return p
end

local function cameraIgnores(part: Instance): boolean
    return string.sub(part.Name, 1, #CAMERA_IGNORE_PREFIX) == CAMERA_IGNORE_PREFIX
end

-- Камера не заходит в стены: луч от цели к желаемой позиции.
local function clampToWalls(from: Vector3, to: Vector3): Vector3
    local p = rayParams()
    for _ = 1, MAX_RAY_PASSES do
        local hit = workspace:Raycast(from, to - from, p)
        if not hit then
            return to
        end
        if not cameraIgnores(hit.Instance) then
            return hit.Position + hit.Normal * C.WallPadding
        end
        p:AddToFilter(hit.Instance) -- блокер больше не проверяем до следующего enter()
    end
    return to
end

-- Б5: камера никогда не внутри тела. Стена прижала камеру к телу → поднимаем её над телом
-- (тоннель открыт сверху), сохраняя направление взгляда; над головой тоже проверяем препятствие.
local function keepOutOfBody(focus: Vector3, pos: Vector3): Vector3
    local offset = pos - focus
    if offset.Magnitude >= C.MinDistance then
        return pos
    end
    local flat = Vector3.new(offset.X, 0, offset.Z)
    local dir = (Vector3.yAxis * 2 + (if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zero)).Unit
    return clampToWalls(focus, focus + dir * C.MinDistance)
end

local function step(dt: number)
    local cam = workspace.CurrentCamera
    local t = target
    if mode == "Default" or not cam or not t or not t.Parent then
        return
    end
    local focus = t.Position
    local desired: Vector3
    local fov = C.BaseFov
    local lead = Vector3.zero -- 3а: взгляд чуть впереди тела (в слоумо)
    local targetRoll = 0

    if mode == "Ride" then
        desired = focus - forward * C.RideBack + Vector3.yAxis * C.RideUp
        fov += C.RideMaxFovBoost * speedFrac
        focus += forward * C.RideLookAhead
    elseif mode == "Flight" then
        local vel = t.AssemblyLinearVelocity
        if vel.Magnitude > 5 then
            local a = 1 - math.exp(-C.DirSharpness * dt)
            lookDir = lookDir:Lerp(vel.Unit, a).Unit
        end
        -- Б5: ближе к телу (10 → 14 studs по скорости), тело — главный объект кадра
        local k = math.clamp(vel.Magnitude / C.FlightDistSpeed, 0, 1)
        local dist = C.FlightDistMin + (C.FlightDistMax - C.FlightDistMin) * k
        -- 3а: в слоумо камера подлетает ближе и чуть ведёт по скорости
        local SM = Feel.SlowMo
        local want = if SlowMo.isActive() then 1 else 0
        slowBlend += (want - slowBlend) * (1 - math.exp(-SM.CamBlend * dt))
        dist *= 1 + (SM.CamDistMult - 1) * slowBlend
        if vel.Magnitude > 1 then
            lead = vel.Unit * SM.CamLead * slowBlend
        end
        -- 3а: лёгкий крен по вращению тела вокруг оси взгляда
        local w = t.AssemblyAngularVelocity:Dot(lookDir)
        targetRoll = math.clamp(w * C.TumbleRollGain, -C.TumbleRollMax, C.TumbleRollMax)
        desired = focus - lookDir * dist + Vector3.yAxis * C.FlightUp
        fov += C.FlightFovBoost * math.clamp(vel.Magnitude / C.FlightFovSpeed, 0, 1)
    else -- Orbit
        orbitAngle += C.OrbitSpeed * dt
        desired = focus
            + Vector3.new(
                math.cos(orbitAngle) * C.OrbitRadius,
                C.OrbitHeight,
                math.sin(orbitAngle) * C.OrbitRadius
            )
    end

    desired = keepOutOfBody(focus, clampToWalls(focus, desired))
    local a = 1 - math.exp(-C.FollowSharpness * dt)
    local pos = if smoothPos then smoothPos:Lerp(desired, a) else desired
    -- Б5: при резком разгоне сглаживание не даёт камере «отстать» далеко от тела
    local maxDist = (desired - focus).Magnitude * C.MaxLagFactor
    if (pos - focus).Magnitude > maxDist then
        pos = focus + (pos - focus).Unit * maxDist
    end
    pos = keepOutOfBody(focus, clampToWalls(focus, pos))
    smoothPos = pos

    tumbleRoll += (targetRoll - tumbleRoll) * (1 - math.exp(-C.TumbleRollSharpness * dt))
    local shake, roll, kick = Feedback.sample(dt)
    cam.CFrame = CFrame.lookAt(pos + shake, focus + lead)
        * CFrame.Angles(0, 0, math.rad(roll + tumbleRoll))
    cam.FieldOfView = fov + kick
end

function CameraController.start()
    RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, step)
end

local function enter(newMode: Mode, part: BasePart?)
    local cam = workspace.CurrentCamera
    mode = newMode
    target = part
    smoothPos = if cam then cam.CFrame.Position else nil
    local char = Players.LocalPlayer.Character
    ignore = {}
    params = nil
    if char then
        table.insert(ignore, char)
    end
    local runs = workspace:FindFirstChild("Runs")
    if runs then
        table.insert(ignore, runs)
    end
    if cam then
        cam.CameraType = if newMode == "Default"
            then Enum.CameraType.Custom
            else Enum.CameraType.Scriptable
    end
end

function CameraController.ride(vehicleBody: BasePart, laneForward: Vector3)
    forward = laneForward
    speedFrac = 0
    enter("Ride", vehicleBody)
end

function CameraController.setRideSpeed(frac: number)
    speedFrac = math.clamp(frac, 0, 1)
end

function CameraController.flight(torso: BasePart, launchDir: Vector3)
    lookDir = launchDir.Unit
    enter("Flight", torso)
end

function CameraController.orbit(torso: BasePart)
    local cam = workspace.CurrentCamera
    if cam then
        local d = cam.CFrame.Position - torso.Position
        orbitAngle = math.atan2(d.Z, d.X)
    end
    enter("Orbit", torso)
end

function CameraController.reset()
    enter("Default", nil)
    local cam = workspace.CurrentCamera
    local char = Players.LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if cam then
        cam.FieldOfView = C.BaseFov
        if hum then
            cam.CameraSubject = hum
        end
    end
end

return CameraController
