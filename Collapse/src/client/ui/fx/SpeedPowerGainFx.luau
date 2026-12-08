--!strict
-- Speed Power step popup: sneaker + +gain from feet, bursts sideways, fades.
-- Money FX untouched.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local FxOverlay = require(script.Parent.FxOverlay)
local HudSpeedAnchor = require(script.Parent.HudSpeedAnchor)
local SpeedLogic = require(ReplicatedStorage.shared.util.SpeedLogic)
local ViewportLayout = require(script.Parent.Parent.util.ViewportLayout)
local hudAssets = require(script.Parent.Parent.hud.assets)
local theme = require(script.Parent.Parent.theme)

export type Options = {
    amount: number?,
    --- Absolute screen px. Default: under LocalPlayer feet.
    position: Vector2?,
    onLanded: (() -> ())?,
}

local SIZE_SCALE = 0.75 -- −25% vs prior ScorePop sizes

local SpeedPowerGainFx = {}

local function toScale(abs: Vector2): UDim2
    local vp = ViewportLayout.getSize()
    return UDim2.fromScale(abs.X / math.max(1, vp.X), abs.Y / math.max(1, vp.Y))
end

local function isReduceMotion(): boolean
    local root = script.Parent.Parent.Parent
    local core = root:FindFirstChild("core")
    if core == nil then
        return false
    end
    local mod = core:FindFirstChild("SettingsManager")
    if mod == nil then
        return false
    end
    local ok, settings = pcall(require, mod)
    if ok and settings ~= nil and typeof(settings.isReduceMotion) == "function" then
        return settings.isReduceMotion() == true
    end
    return false
end

local function applySpeedGradient(label: TextLabel)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 160, 210)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 70, 150)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 40, 110)),
    })
    gradient.Rotation = 90
    gradient.Parent = label
end

--- World → AbsolutePosition-space px for IgnoreGuiInset overlays.
function SpeedPowerGainFx.screenFromWorld(world: Vector3): Vector2?
    local cam = workspace.CurrentCamera
    if cam == nil then
        return nil
    end
    local viewport = cam:WorldToViewportPoint(world)
    if viewport.Z <= 0 then
        return nil
    end
    local inset = GuiService:GetGuiInset()
    return Vector2.new(viewport.X + inset.X, viewport.Y + inset.Y)
end

function SpeedPowerGainFx.screenFromFeet(character: Model?): Vector2?
    local char = character
    if char == nil then
        local player = Players.LocalPlayer
        char = player and player.Character
    end
    if char == nil then
        return nil
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart")) then
        return nil
    end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local hip = if humanoid then humanoid.HipHeight else 2
    local feet = root.Position - Vector3.new(0, hip * 0.9, 0)
    return SpeedPowerGainFx.screenFromWorld(feet)
end

local function defaultStart(vp: Vector2): Vector2
    local fromFeet = SpeedPowerGainFx.screenFromFeet(nil)
    if fromFeet then
        return fromFeet
    end
    return Vector2.new(vp.X * 0.5, vp.Y * 0.72)
end

--- Burst from start: mostly up, random left/right (screen +Y is down).
local function burstPath(start: Vector2, px: (number) -> number): (Vector2, Vector2)
    local side = if math.random() < 0.5 then -1 else 1
    local angle = math.rad(-90 + side * (25 + math.random() * 55))
    local dist = px(72) + math.random() * px(88)
    local peak = start + Vector2.new(math.cos(angle) * dist, math.sin(angle) * dist)
    local fall = peak
        + Vector2.new(side * (px(18) + math.random() * px(36)), px(36) + math.random() * px(48))
    return peak, fall
end

function SpeedPowerGainFx.play(opts: Options)
    local amount = opts.amount or 0
    if amount <= 0 then
        if opts.onLanded then
            opts.onLanded()
        end
        return
    end

    local layer = FxOverlay.getLayer()
    local vp = ViewportLayout.getSize()
    local px = ViewportLayout.px
    local reduce = isReduceMotion()

    local designSize = 63 * SIZE_SCALE
    local textSize = ViewportLayout.text(designSize)
    if reduce then
        textSize = math.min(textSize, ViewportLayout.text(40))
    end

    local start = opts.position or defaultStart(vp)
    local peak, fall = burstPath(start, px)

    local rowH = px(designSize + 18)
    local iconPx = math.floor(rowH * 1.1)
    local gapPx = px(6)
    local text = `+` .. SpeedLogic.formatGainAmount(amount)

    -- Tight cluster centered on spawn (wide fixed textW was pulling visuals left).
    local root = Instance.new("Frame")
    root.Name = "SpeedPowerGain"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = toScale(start)
    root.AutomaticSize = Enum.AutomaticSize.XY
    root.ZIndex = 22
    root.Parent = layer

    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Horizontal
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, gapPx)
    list.Parent = root

    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.BorderSizePixel = 0
    icon.LayoutOrder = 1
    icon.Size = UDim2.fromOffset(iconPx, iconPx)
    icon.Image = hudAssets.speedIcon
    icon.ScaleType = Enum.ScaleType.Fit
    icon.ZIndex = 22
    icon.Parent = root

    local label = Instance.new("TextLabel")
    label.Name = "Amount"
    label.BackgroundTransparency = 1
    label.LayoutOrder = 2
    label.AutomaticSize = Enum.AutomaticSize.X
    label.Size = UDim2.fromOffset(0, rowH)
    label.Text = text
    label.TextColor3 = theme.Colors.white
    label.Font = Enum.Font.FredokaOne
    label.TextSize = textSize
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextStrokeColor3 = Color3.fromRGB(70, 12, 38)
    label.TextStrokeTransparency = 0
    label.ZIndex = 23
    label.Parent = root

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(70, 12, 38)
    stroke.Thickness = px(4.5)
    stroke.StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Parent = label

    applySpeedGradient(label)

    if reduce then
        Debris:AddItem(root, 0.45)
        HudSpeedAnchor.pulse()
        if opts.onLanded then
            opts.onLanded()
        end
        return
    end

    local upInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local downInfo = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

    local up = TweenService:Create(root, upInfo, { Position = toScale(peak) })
    up:Play()
    up.Completed:Once(function()
        if root.Parent == nil then
            return
        end
        TweenService:Create(root, downInfo, {
            Position = toScale(fall),
        }):Play()
        TweenService:Create(label, downInfo, {
            TextTransparency = 1,
            TextStrokeTransparency = 1,
        }):Play()
        TweenService:Create(stroke, downInfo, { Transparency = 1 }):Play()
        TweenService:Create(icon, downInfo, { ImageTransparency = 1 }):Play()
    end)

    Debris:AddItem(root, 0.95)
    task.delay(0.35, function()
        HudSpeedAnchor.pulse()
        if opts.onLanded then
            opts.onLanded()
        end
    end)
end

return SpeedPowerGainFx
