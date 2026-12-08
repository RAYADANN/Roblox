--!strict
-- Экранные эффекты VFX: радиальная волна + виньетка (slowmo, CRIT) и скоростные линии у камеры.
-- Свой ScreenGui «VfxScreen» (DisplayOrder ниже HUD), камеру и Lighting не трогаем.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local Emitters = require(script.Parent.Emitters)
local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

local Screen = {}

local gui: ScreenGui? = nil
local edges: { Frame } = {}

local function ensureGui(): ScreenGui?
    if gui and gui.Parent then
        return gui
    end
    local player = Players.LocalPlayer
    local pg = player and player:FindFirstChildOfClass("PlayerGui")
    if not pg then
        return nil
    end
    local g = Instance.new("ScreenGui")
    g.Name = "VfxScreen"
    g.IgnoreGuiInset = true
    g.ResetOnSpawn = false
    g.DisplayOrder = -10 -- под HUD UI-агента
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.Parent = pg

    -- виньетка из 4 краёв с линейными градиентами (радиальной UIGradient нет)
    local v = Instance.new("Frame")
    v.Name = "Vignette"
    v.BackgroundTransparency = 1
    v.Size = UDim2.fromScale(1, 1)
    v.Parent = g
    table.clear(edges)
    local specs = {
        { size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 0), rot = 90 },
        { size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 0.68), rot = -90 },
        { size = UDim2.fromScale(0.26, 1), pos = UDim2.fromScale(0, 0), rot = 0 },
        { size = UDim2.fromScale(0.26, 1), pos = UDim2.fromScale(0.74, 0), rot = 180 },
    }
    for _, s in specs do
        local e = Instance.new("Frame")
        e.BorderSizePixel = 0
        e.BackgroundColor3 = Color3.new(0, 0, 0)
        e.BackgroundTransparency = 1
        e.Size = s.size
        e.Position = s.pos
        local grad = Instance.new("UIGradient")
        grad.Rotation = s.rot
        grad.Transparency = Emitters.seq({ { 0, 0 }, { 1, 1 } })
        grad.Parent = e
        e.Parent = v
        table.insert(edges, e)
    end
    gui = g
    return g
end

-- Виньетка: быстро темнеет до strength (0..1), держится hold с, плавно уходит.
function Screen.vignette(strength: number, hold: number, color: Color3?)
    if not ensureGui() then
        return
    end
    for _, e in edges do
        e.BackgroundColor3 = color or Color3.new(0, 0, 0)
        e.BackgroundTransparency = 1 - strength
        TweenService
            :Create(
                e,
                TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold),
                { BackgroundTransparency = 1 }
            )
            :Play()
    end
end

-- Радиальная волна из центра экрана (кольцо UIStroke растёт и тает).
function Screen.wave(color: Color3, thickness: number, duration: number)
    local g = ensureGui()
    if not g then
        return
    end
    local ring = Instance.new("Frame")
    ring.Name = "Wave"
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.Size = UDim2.fromScale(0.08, 0.08)
    ring.BackgroundTransparency = 1
    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.Parent = ring
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.5, 0)
    corner.Parent = ring
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness
    stroke.Transparency = 0.15
    stroke.Parent = ring
    ring.Parent = g
    local info = TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TweenService:Create(ring, info, { Size = UDim2.fromScale(1.6, 1.6) }):Play()
    TweenService:Create(stroke, info, { Transparency = 1, Thickness = thickness * 0.25 }):Play()
    task.delay(duration + 0.05, function()
        ring:Destroy()
    end)
end

-- Скоростные линии: деталь в 22 studs перед камерой, эмиттер по поверхности цилиндра вокруг оси взгляда,
-- частицы летят радиально наружу. Центр экрана (тело) остаётся чистым.
local linesPart: Part? = nil
local linesEm: ParticleEmitter? = nil
local linesConn: RBXScriptConnection? = nil
local lineSpeed = 0
local lastSpeedAt = 0

local function ensureLines(): ParticleEmitter
    if linesEm and linesPart and linesPart.Parent then
        return linesEm
    end
    local p = Host.part("VfxSpeedLines")
    p.Size = Vector3.new(30, 1, 30) -- форма эмиттера = Size детали: цилиндр вокруг её оси Y
    local em = Instance.new("ParticleEmitter")
    em.Name = "SpeedLines"
    em.Texture = Config.texture("speedline")
    em.Shape = Enum.ParticleEmitterShape.Cylinder
    em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
    em.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
    em.EmissionDirection = Enum.NormalId.Top
    em.Rate = 0
    em.Lifetime = NumberRange.new(0.18, 0.28)
    em.Speed = NumberRange.new(40, 70)
    em.Size = Emitters.seq({ { 0, 0.14 }, { 1, 0.08 } })
    em.Squash = Emitters.seq({ { 0, 4 }, { 1, 6 } })
    em.Transparency = Emitters.seq({ { 0, 1 }, { 0.2, 0.55 }, { 0.8, 0.6 }, { 1, 1 } })
    em.Color = ColorSequence.new(Color3.new(1, 1, 1))
    em.LightEmission = 0.6
    em.LightInfluence = 0
    em.Orientation = Enum.ParticleOrientation.VelocityParallel
    em.LockedToPart = true
    em.Parent = p
    p.Parent = Host.folder()
    linesPart = p
    linesEm = em
    return em
end

local function linesStep()
    local cam = workspace.CurrentCamera
    local p = linesPart
    local em = linesEm
    if not (cam and p and em) then
        return
    end
    -- сигнал скорости пропал (конец полёта без speed=0) — гасим
    if os.clock() - lastSpeedAt > 0.6 then
        lineSpeed = 0
    end
    local S = Config.SpeedLines
    local k = math.clamp((lineSpeed - S.MinSpeed) / (S.FullSpeed - S.MinSpeed), 0, 1)
    if not Quality.budget().speedLines then
        k = 0
    end
    em.Rate = S.MaxRate * k
    -- ось цилиндра (Y детали) — вдоль взгляда; частицы рождаются на кольце вокруг центра и летят
    -- радиально наружу («варп»-линии), центр кадра с телом чистый
    p.CFrame = cam.CFrame * CFrame.new(0, 0, -22) * CFrame.Angles(math.rad(90), 0, 0)
    if k <= 0 and lineSpeed <= 0 and linesConn then
        linesConn:Disconnect()
        linesConn = nil
    end
end

function Screen.speed(speed: number)
    lineSpeed = speed
    lastSpeedAt = os.clock()
    if speed > 0 and not linesConn then
        ensureLines()
        linesConn = RunService.RenderStepped:Connect(linesStep)
    end
end

return Screen
