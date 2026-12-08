--!strict
-- Fullscreen boot gate while ContentProvider warms UI / SFX.

local TweenService = game:GetService("TweenService")

local UiScreen = require(script.Parent.util.UiScreen)
local ViewportLayout = require(script.Parent.util.ViewportLayout)
local theme = require(script.Parent.theme)

export type Handle = {
    setProgress: (progress: number) -> (),
    setStatus: (text: string) -> (),
    close: () -> (),
}

local LoadingScreen = {}

function LoadingScreen.show(playerGui: PlayerGui): Handle
    local gui = UiScreen.ensure(playerGui, "LoadingUI", "loading")
    gui:ClearAllChildren()

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundColor3 = theme.Colors.bg1
    root.BorderSizePixel = 0
    root.Parent = gui

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.Colors.bg1),
        ColorSequenceKeypoint.new(0.55, theme.Colors.bg2),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 28, 48)),
    })
    grad.Rotation = 110
    grad.Parent = root

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.AnchorPoint = Vector2.new(0.5, 0.5)
    title.Position = UDim2.fromScale(0.5, 0.42)
    title.Size = UDim2.fromScale(0.8, 0)
    title.AutomaticSize = Enum.AutomaticSize.Y
    title.BackgroundTransparency = 1
    title.Font = theme.Font.heavy
    title.Text = "COLLAPSE"
    title.TextColor3 = theme.Colors.white
    title.TextSize = ViewportLayout.fxText(48, 28)
    title.Parent = root

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.AnchorPoint = Vector2.new(0.5, 0)
    status.Position = UDim2.fromScale(0.5, 0.52)
    status.Size = UDim2.fromScale(0.7, 0)
    status.AutomaticSize = Enum.AutomaticSize.Y
    status.BackgroundTransparency = 1
    status.Font = theme.Font.body
    status.Text = "Loading…"
    status.TextColor3 = theme.Colors.textSub
    status.TextSize = ViewportLayout.fxText(18, 14)
    status.Parent = root

    local trackW = ViewportLayout.fxPx(320)
    local trackH = ViewportLayout.fxPx(14)
    local track = Instance.new("Frame")
    track.Name = "Track"
    track.AnchorPoint = Vector2.new(0.5, 0)
    track.Position = UDim2.fromScale(0.5, 0.6)
    track.Size = UDim2.fromOffset(trackW, trackH)
    track.BackgroundColor3 = theme.Colors.bg4
    track.BorderSizePixel = 0
    track.Parent = root

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.fromScale(0.02, 1)
    fill.BackgroundColor3 = theme.Colors.primary
    fill.BorderSizePixel = 0
    fill.Parent = track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local fillGrad = Instance.new("UIGradient")
    fillGrad.Color = ColorSequence.new(theme.Colors.primary, theme.Colors.primaryHi)
    fillGrad.Parent = fill

    local pct = Instance.new("TextLabel")
    pct.Name = "Percent"
    pct.AnchorPoint = Vector2.new(0.5, 0)
    pct.Position = UDim2.new(0.5, 0, 0.6, trackH + ViewportLayout.fxPx(10))
    pct.Size = UDim2.fromScale(0.4, 0)
    pct.AutomaticSize = Enum.AutomaticSize.Y
    pct.BackgroundTransparency = 1
    pct.Font = theme.Font.body
    pct.Text = "0%"
    pct.TextColor3 = theme.Colors.textMuted
    pct.TextSize = ViewportLayout.fxText(16, 12)
    pct.Parent = root

    local closed = false

    local function setProgress(progress: number)
        if closed then
            return
        end
        local p = math.clamp(progress, 0, 1)
        fill.Size = UDim2.fromScale(math.max(0.02, p), 1)
        pct.Text = `{math.floor(p * 100 + 0.5)}%`
    end

    local function setStatus(text: string)
        if closed then
            return
        end
        status.Text = text
    end

    local function close()
        if closed then
            return
        end
        closed = true
        local tween = TweenService:Create(
            root,
            TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { BackgroundTransparency = 1 }
        )
        for _, child in root:GetDescendants() do
            if child:IsA("TextLabel") then
                TweenService:Create(child, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
            elseif child:IsA("GuiObject") and child ~= root then
                TweenService:Create(child, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
                    :Play()
            end
        end
        tween:Play()
        tween.Completed:Wait()
        if gui.Parent then
            gui:Destroy()
        end
    end

    return {
        setProgress = setProgress,
        setStatus = setStatus,
        close = close,
    }
end

return LoadingScreen
