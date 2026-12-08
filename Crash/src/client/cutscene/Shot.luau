--!strict
-- Камера, леттербокс, вспышка-переход, блокировка ввода и тап-пропуск катсцены «Crash-test».
-- Камера: только CFrame/FOV (§2.8), тряска — из Feedback.sample (trauma², шум). Игрок остаётся в гараже.
-- Минимальный слой UI (полосы, вспышка, SKIP) — плейсхолдер; UI-агент может спрятать его
-- (Shot.setChromeVisible(false)) и рисовать свой поверх по state.cutscene.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local Feedback = require(script.Parent.Parent.fx.Feedback)

local Shot = {}

local BIND = "CrashCaseCutsceneCam"
local STUDIO = RunService:IsStudio()
local active = false
local saved: { cameraType: Enum.CameraType, fov: number, subject: Instance? }? = nil

-- текущий план: от from к to за time (ease), или follow() каждый кадр
type Plan = {
    from: CFrame,
    to: CFrame,
    fovFrom: number,
    fovTo: number,
    t0: number,
    time: number,
    style: Enum.EasingStyle,
    follow: (() -> (CFrame, number))?,
}
local plan: Plan? = nil
local frozen: { cf: CFrame, fov: number }? = nil -- тест: стоп-кадр

local gui: ScreenGui? = nil
local top: Frame? = nil
local bottom: Frame? = nil
local flashFrame: Frame? = nil
local skipButton: TextButton? = nil
local chromeVisible = true
local onSkip: (() -> ())? = nil
local skipEnabled = false
local inputConn: RBXScriptConnection? = nil
local charConn: RBXScriptConnection? = nil

-- ===== камера =====
local function step(dt: number)
    local cam = workspace.CurrentCamera
    local p = plan
    if not cam or not p then
        return
    end
    if frozen then
        cam.CFrame = frozen.cf
        cam.FieldOfView = frozen.fov
        return
    end
    local cf: CFrame
    local fov: number
    if p.follow then
        cf, fov = p.follow()
    else
        local a = if p.time <= 0 then 1 else math.clamp((os.clock() - p.t0) / p.time, 0, 1)
        local e = TweenService:GetValue(a, p.style, Enum.EasingDirection.Out)
        cf = p.from:Lerp(p.to, e)
        fov = p.fovFrom + (p.fovTo - p.fovFrom) * e
    end
    local shake, roll, kick = Feedback.sample(dt)
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = (cf + shake) * CFrame.Angles(0, 0, math.rad(roll))
    cam.FieldOfView = fov + kick
    if STUDIO then
        Players.LocalPlayer:SetAttribute("CsCam", cam.CFrame.Position) -- для тестера
    end
end

local function current(): (CFrame, number)
    local cam = workspace.CurrentCamera
    return cam.CFrame, cam.FieldOfView
end

-- Кадр из детали строителя Cam_*: позиция детали, взгляд на атрибут LookAt, FOV из атрибута.
function Shot.fromPart(part: BasePart, offset: Vector3?): (CFrame, number)
    local look = part:GetAttribute("LookAt")
    local pos = part.Position + (offset or Vector3.zero)
    local cf = if typeof(look) == "Vector3"
        then CFrame.lookAt(pos, look + (offset or Vector3.zero))
        else part.CFrame + (offset or Vector3.zero)
    local fov = part:GetAttribute("FOV")
    return cf, if typeof(fov) == "number" then fov else 60
end

function Shot.cut(cf: CFrame, fov: number)
    plan = {
        from = cf,
        to = cf,
        fovFrom = fov,
        fovTo = fov,
        t0 = os.clock(),
        time = 0,
        style = Enum.EasingStyle.Linear,
    }
end

-- Плавный переход от текущего кадра (или from) к cf.
function Shot.move(
    cf: CFrame,
    fov: number,
    time: number,
    style: Enum.EasingStyle?,
    from: CFrame?,
    fovFrom: number?
)
    local cur, curFov = current()
    plan = {
        from = from or cur,
        to = cf,
        fovFrom = fovFrom or curFov,
        fovTo = fov,
        t0 = os.clock(),
        time = time,
        style = style or Enum.EasingStyle.Sine,
    }
end

function Shot.follow(fn: () -> (CFrame, number))
    plan = {
        from = CFrame.identity,
        to = CFrame.identity,
        fovFrom = 70,
        fovTo = 70,
        t0 = os.clock(),
        time = 0,
        style = Enum.EasingStyle.Linear,
        follow = fn,
    }
end

-- ===== леттербокс, вспышка, SKIP =====
local function makeGui(): ScreenGui
    local player = Players.LocalPlayer
    local g = Instance.new("ScreenGui")
    g.Name = "CaseCutsceneChrome"
    g.IgnoreGuiInset = true
    g.ResetOnSpawn = false
    g.DisplayOrder = 50
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local function bar(name: string, anchorY: number): Frame
        local f = Instance.new("Frame")
        f.Name = name
        f.BackgroundColor3 = Color3.new(0, 0, 0)
        f.BorderSizePixel = 0
        f.AnchorPoint = Vector2.new(0, anchorY)
        f.Position = UDim2.fromScale(0, anchorY)
        f.Size = UDim2.fromScale(1, 0)
        f.Parent = g
        return f
    end
    top = bar("Top", 0)
    bottom = bar("Bottom", 1)
    local fl = Instance.new("Frame")
    fl.Name = "Flash"
    fl.BackgroundColor3 = Color3.new(1, 1, 1)
    fl.BackgroundTransparency = 1
    fl.BorderSizePixel = 0
    fl.Size = UDim2.fromScale(1, 1)
    fl.ZIndex = 5
    fl.Parent = g
    flashFrame = fl
    local b = Instance.new("TextButton")
    b.Name = "Skip"
    b.AnchorPoint = Vector2.new(1, 1)
    b.Position = UDim2.new(1, -24, 1, -18)
    b.Size = UDim2.fromOffset(120, 44)
    b.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
    b.BackgroundTransparency = 0.25
    b.Text = "SKIP ▸"
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextScaled = true
    b.Font = Enum.Font.LuckiestGuy
    b.Visible = false
    b.ZIndex = 4
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.3, 0)
    corner.Parent = b
    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0.18, 0)
    pad.PaddingBottom = UDim.new(0.18, 0)
    pad.Parent = b
    b.Activated:Connect(function()
        if skipEnabled and onSkip then
            onSkip()
        end
    end)
    skipButton = b
    g.Parent = player:WaitForChild("PlayerGui")
    return g
end

function Shot.setChromeVisible(visible: boolean)
    chromeVisible = visible
    if gui then
        gui.Enabled = visible
    end
end

function Shot.letterbox(on: boolean, time: number?)
    local h = if on then Config.LetterboxFrac else 0
    local info = TweenInfo.new(time or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    for _, f in { top, bottom } do
        if f then
            TweenService:Create(f, info, { Size = UDim2.fromScale(1, h) }):Play()
        end
    end
end

-- Белая (или цветная) вспышка: мгновенно до alpha, затем гаснет за time.
function Shot.flash(time: number, color: Color3?, alpha: number?)
    local f = flashFrame
    if not f then
        return
    end
    f.BackgroundColor3 = color or Color3.new(1, 1, 1)
    f.BackgroundTransparency = 1 - (alpha or 1)
    TweenService:Create(f, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        BackgroundTransparency = 1,
    }):Play()
end

-- Затемнить до белого (для «вжух»-перехода): к концу time экран белый.
function Shot.whiteOut(time: number)
    local f = flashFrame
    if not f then
        return
    end
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    TweenService:Create(f, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        BackgroundTransparency = 0,
    }):Play()
end

function Shot.setSkip(enabled: boolean, fn: (() -> ())?)
    skipEnabled = enabled
    onSkip = fn
    if skipButton then
        skipButton.Visible = enabled
    end
end

-- ===== ввод =====
local function controls(): any?
    local ps = Players.LocalPlayer:FindFirstChild("PlayerScripts")
    local pm = ps and ps:FindFirstChild("PlayerModule")
    if not pm then
        return nil
    end
    local ok, mod = pcall(require, pm :: ModuleScript)
    if not ok then
        return nil
    end
    local ok2, c = pcall(function()
        return (mod :: any):GetControls()
    end)
    return if ok2 then c else nil
end

local function lockInput(lock: boolean)
    local c = controls()
    if c then
        pcall(function()
            if lock then
                c:Disable()
            else
                c:Enable()
            end
        end)
    end
end

-- ===== жизненный цикл =====
function Shot.begin()
    if active then
        return
    end
    active = true
    local cam = workspace.CurrentCamera
    saved = { cameraType = cam.CameraType, fov = cam.FieldOfView, subject = cam.CameraSubject }
    local cf, fov = current()
    Shot.cut(cf, fov)
    RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 5, step)
    gui = gui or makeGui()
    if gui then
        gui.Enabled = chromeVisible
    end
    lockInput(true)
    -- респавн во время катсцены: новое управление снова выключаем
    charConn = Players.LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.2)
        if active then
            lockInput(true)
        end
    end)
    -- тап/клик в любом месте экрана = пропуск (кнопка SKIP — то же)
    inputConn = UserInputService.InputBegan:Connect(function(input, processed)
        if processed or not skipEnabled or not onSkip then
            return
        end
        local t = input.UserInputType
        if
            t == Enum.UserInputType.MouseButton1
            or t == Enum.UserInputType.Touch
            or input.KeyCode == Enum.KeyCode.Space
            or input.KeyCode == Enum.KeyCode.ButtonA
        then
            onSkip()
        end
    end)
end

-- keepCamera — камеру уже забрал другой контроллер (начался заход): тип/субъект не трогаем.
function Shot.finish(keepCamera: boolean?)
    if not active then
        return
    end
    active = false
    plan = nil
    frozen = nil
    pcall(function()
        RunService:UnbindFromRenderStep(BIND)
    end)
    if inputConn then
        inputConn:Disconnect()
        inputConn = nil
    end
    if charConn then
        charConn:Disconnect()
        charConn = nil
    end
    Shot.setSkip(false, nil)
    Shot.letterbox(false, 0.2)
    local cam = workspace.CurrentCamera
    local s = saved
    local char = Players.LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if cam and not keepCamera then
        cam.CameraType = Enum.CameraType.Custom
        cam.FieldOfView = if s then s.fov else 70
        cam.CameraSubject = hum or (if s then s.subject else nil)
    end
    saved = nil
    lockInput(false)
end

-- Только тест: заморозить кадр камеры (и снять заморозку).
function Shot.freeze(on: boolean)
    local cam = workspace.CurrentCamera
    frozen = if on and cam then { cf = cam.CFrame, fov = cam.FieldOfView } else nil
end

function Shot.isActive(): boolean
    return active
end

return Shot
