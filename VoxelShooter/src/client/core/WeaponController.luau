--!strict
-- Click or hold: send the camera aim. The server decides the hit and the hole.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.shared.data.Constants)
local WeaponLogic = require(ReplicatedStorage.shared.util.WeaponLogic)
local Zap = require(script.Parent.Parent.net.NetClient)

local WeaponController = {}

local holding = false
local lastShot = 0
local flash: Frame? = nil

local function cameraAim(): (Vector3?, Vector3?)
    local camera = Workspace.CurrentCamera
    if not camera then
        return nil, nil
    end
    local viewport = camera.ViewportSize
    local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5)
    return ray.Origin, ray.Direction
end

local function tracer(from: Vector3, to: Vector3)
    local delta = to - from
    local length = delta.Magnitude
    if length < 0.05 then
        return
    end
    local beam = Instance.new("Part")
    beam.Name = "Tracer"
    beam.Anchored = true
    beam.CanCollide = false
    beam.CanQuery = false
    beam.CanTouch = false
    beam.Material = Enum.Material.Neon
    beam.Color = Color3.fromRGB(255, 214, 120)
    beam.Size = Vector3.new(0.08, 0.08, length)
    beam.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length * 0.5)
    beam.Parent = Workspace
    Debris:AddItem(beam, 0.06)
end

local function tryFire()
    local now = os.clock()
    if now - lastShot < Constants.USP_FIRE_COOLDOWN_SEC then
        return
    end
    local origin, direction = cameraAim()
    if not origin or not direction or not WeaponLogic.directionMagnitudeOk(direction.Magnitude) then
        return
    end
    lastShot = now
    task.spawn(function()
        local result = Zap.FireWeapon.Call(origin, direction)
        if result.success and result.traceEnd then
            tracer(origin, result.traceEnd)
        end
    end)
end

local function ensureFlash(player: Player)
    if flash then
        return
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "DamageFlash"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 20
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = Color3.fromRGB(180, 24, 32)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Parent = gui
    gui.Parent = player:WaitForChild("PlayerGui")
    flash = frame
end

local function crosshair(player: Player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "Crosshair"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.Size = UDim2.fromOffset(4, 4)
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BorderSizePixel = 0
    dot.Parent = gui
    gui.Parent = player:WaitForChild("PlayerGui")
end

function WeaponController.start()
    local player = Players.LocalPlayer
    player.CameraMode = Enum.CameraMode.LockFirstPerson
    UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
    crosshair(player)
    ensureFlash(player)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then
            return
        end
        local fire = input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
            or input.KeyCode == Enum.KeyCode.ButtonR2
        if fire then
            holding = true
            tryFire()
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        local fire = input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
            or input.KeyCode == Enum.KeyCode.ButtonR2
        if fire then
            holding = false
        end
    end)

    game:GetService("RunService").RenderStepped:Connect(function()
        if holding then
            tryFire()
        end
    end)

    Zap.TookDamage.On(function(payload)
        local frame = flash
        if not frame then
            return
        end
        frame.BackgroundTransparency = if payload.headshot then 0.45 else 0.72
        task.delay(0.12, function()
            if flash == frame then
                frame.BackgroundTransparency = 1
            end
        end)
    end)
end

return WeaponController
