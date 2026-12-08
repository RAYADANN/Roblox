--!strict
-- Toast stack: adaptive banner + zone name centered on art, speed row below.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Formatters = require(script.Parent.Parent.ui.util.Formatters)
local UiScreen = require(script.Parent.Parent.ui.util.UiScreen)
local ViewportLayout = require(script.Parent.Parent.ui.util.ViewportLayout)
local hudAssets = require(script.Parent.Parent.ui.hud.assets)
local hudTokens = require(script.Parent.Parent.ui.hud.tokens)
local theme = require(script.Parent.Parent.ui.theme)

export type ToastOptions = {
    text: string?,
    --- Zone name (top line). Used with speedPower for HUD-style rec. speed.
    title: string?,
    --- Recommended / display Speed Power with sneaker + pink HUD label.
    speedPower: number?,
    color: Color3?,
    --- Vertical zone-color wash (floor → wall) on the title.
    gradientFrom: Color3?,
    gradientTo: Color3?,
    duration: number?,
    --- Same group → dismiss previous members before showing (zone names replace, not stack).
    replaceGroup: string?,
}

local MAX_STACK = 3
-- Banner art aspect (design space).
local BG_DESIGN_W = 1000
local BG_DESIGN_H = 200
local DESIGN_TEXT = 56
local DESIGN_SPEED_TEXT = 40
local DESIGN_ICON = 44
local BG_IMAGE = "rbxassetid://124189080578296"
local BG_VISIBLE_TRANSPARENCY = 0.5

local Notification = {}

local _container: Frame? = nil
local _stackLayout: UIListLayout? = nil
local _unsub: (() -> ())? = nil
type ActiveToast = {
    frame: Frame,
    group: string?,
}
local _active: { ActiveToast } = {}

local function toastPixelSize(): (number, number)
    local vp = ViewportLayout.getSize()
    local maxW = vp.X * (if ViewportLayout.tier() == "phone" then 0.94 else 0.72)
    local width = math.min(ViewportLayout.fxPx(BG_DESIGN_W), maxW) * 1.15
    local height = math.floor(width * (BG_DESIGN_H / BG_DESIGN_W) + 0.5)
    height = math.clamp(height, ViewportLayout.fxPx(72) * 1.15, vp.Y * 0.22)
    return math.floor(width + 0.5), height
end

local function refreshStackChrome()
    local stack = _container
    local layout = _stackLayout
    if not (stack and stack.Parent and layout) then
        return
    end
    layout.Padding = UDim.new(0, ViewportLayout.gap(8))
    local top = ViewportLayout.getMetrics().safeTop + ViewportLayout.fxPx(8)
    stack.Position = UDim2.new(0.5, 0, 0, top)
end

local function ensureGui(): Frame
    if _container and _container.Parent then
        refreshStackChrome()
        return _container
    end
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local gui = UiScreen.ensure(playerGui, "Toasts", "toast")
    local stack = gui:FindFirstChild("Stack")
    local layout: UIListLayout? = nil
    if not (stack and stack:IsA("Frame")) then
        local frame = Instance.new("Frame")
        frame.Name = "Stack"
        frame.Size = UDim2.new(1, 0, 0.5, 0)
        frame.Position = UDim2.new(0.5, 0, 0, 10)
        frame.AnchorPoint = Vector2.new(0.5, 0)
        frame.BackgroundTransparency = 1
        frame.Active = false
        frame.Parent = gui
        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, ViewportLayout.gap(8))
        list.HorizontalAlignment = Enum.HorizontalAlignment.Center
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = frame
        stack = frame
        layout = list
    else
        local existing = stack:FindFirstChildOfClass("UIListLayout")
        if existing then
            layout = existing
        end
    end
    _container = stack :: Frame
    _stackLayout = layout
    if _unsub == nil then
        _unsub = ViewportLayout.subscribe(refreshStackChrome)
    end
    refreshStackChrome()
    return _container
end

local function fadeGroup(root: Instance, transparency: number, info: TweenInfo): Tween?
    if root:IsA("CanvasGroup") then
        return TweenService:Create(root, info, { GroupTransparency = transparency })
    end
    return nil
end

local function dismissFrame(frame: Frame, immediate: boolean?)
    local idx: number? = nil
    for i, row in _active do
        if row.frame == frame then
            idx = i
            break
        end
    end
    if idx then
        table.remove(_active, idx)
    end
    if frame.Parent == nil then
        return
    end
    if immediate then
        frame:Destroy()
        return
    end
    local content = frame:FindFirstChild("Content")
    local bg = frame:FindFirstChild("Background")
    local fadeOut = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    if bg and bg:IsA("ImageLabel") then
        TweenService:Create(bg, fadeOut, { ImageTransparency = 1 }):Play()
    end
    if content and content:IsA("CanvasGroup") then
        local t = fadeGroup(content, 1, fadeOut)
        if t then
            t:Play()
            t.Completed:Connect(function()
                if frame.Parent then
                    frame:Destroy()
                end
            end)
            return
        end
    end
    local label = frame:FindFirstChild("Label", true)
    if label and label:IsA("TextLabel") then
        local t = TweenService:Create(label, fadeOut, { TextTransparency = 1 })
        t:Play()
        t.Completed:Connect(function()
            if frame.Parent then
                frame:Destroy()
            end
        end)
    else
        frame:Destroy()
    end
end

local function dismissGroup(group: string)
    local doomed: { Frame } = {}
    for _, row in _active do
        if row.group == group then
            table.insert(doomed, row.frame)
        end
    end
    for _, frame in doomed do
        dismissFrame(frame, true)
    end
end

local function pruneStack()
    while #_active > MAX_STACK do
        local oldest = table.remove(_active, 1)
        if oldest then
            oldest.frame:Destroy()
        end
    end
end

local function buildZoneSpeedContent(
    parent: Frame,
    title: string,
    speedPower: number,
    gradientFrom: Color3?,
    gradientTo: Color3?
): CanvasGroup
    local content = Instance.new("CanvasGroup")
    content.Name = "Content"
    content.Size = UDim2.fromScale(1, 1)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.Active = false
    content.ZIndex = 2
    content.GroupTransparency = 0
    content.Parent = parent

    local padX = ViewportLayout.fxPx(40)
    -- Zone name centered on the banner image.
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Size = UDim2.new(1, -padX * 2, 0.42, 0)
    titleLabel.Position = UDim2.fromScale(0.5, 0.51)
    titleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = title
    titleLabel.TextColor3 = Color3.new(1, 1, 1)
    titleLabel.TextStrokeColor3 = theme.Colors.black
    titleLabel.TextStrokeTransparency = 0.35
    titleLabel.Font = theme.Font.heavy
    titleLabel.TextSize = ViewportLayout.fxText(DESIGN_TEXT, 16)
    titleLabel.TextWrapped = true
    titleLabel.TextXAlignment = Enum.TextXAlignment.Center
    titleLabel.TextYAlignment = Enum.TextYAlignment.Center
    titleLabel.Active = false
    titleLabel.ZIndex = 4
    titleLabel.Parent = content

    if gradientFrom and gradientTo then
        local wash = Instance.new("UIGradient")
        wash.Name = "ZoneWash"
        wash.Rotation = 90
        wash.Color = ColorSequence.new(gradientFrom, gradientTo)
        wash.Parent = titleLabel
    end

    -- Recommended speed sits lower under the title, still horizontally centered.
    local row = Instance.new("Frame")
    row.Name = "SpeedRow"
    row.AutomaticSize = Enum.AutomaticSize.XY
    row.Size = UDim2.fromOffset(0, 0)
    row.Position = UDim2.fromScale(0.5, 0.87)
    row.AnchorPoint = Vector2.new(0.5, 0.5)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Active = false
    row.ZIndex = 4
    row.Parent = content

    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Horizontal
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.Padding = UDim.new(0, ViewportLayout.fxPx(6))
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = row

    local iconSize = ViewportLayout.fxPx(DESIGN_ICON)
    local icon = Instance.new("ImageLabel")
    icon.Name = "SpeedIcon"
    icon.Size = UDim2.fromOffset(iconSize, iconSize)
    icon.BackgroundTransparency = 1
    icon.BorderSizePixel = 0
    icon.Image = hudAssets.speedIcon
    icon.ScaleType = Enum.ScaleType.Fit
    icon.LayoutOrder = 1
    icon.Active = false
    icon.ZIndex = 5
    icon.Parent = row

    local amount = Instance.new("TextLabel")
    amount.Name = "SpeedAmount"
    amount.AutomaticSize = Enum.AutomaticSize.X
    amount.Size = UDim2.fromOffset(0, iconSize)
    amount.BackgroundTransparency = 1
    amount.BorderSizePixel = 0
    amount.Text = Formatters.shortNumber(math.max(0, speedPower))
    amount.TextColor3 = Color3.new(1, 1, 1)
    amount.Font = hudTokens.font
    amount.TextSize = ViewportLayout.fxText(DESIGN_SPEED_TEXT, 14)
    amount.TextXAlignment = Enum.TextXAlignment.Left
    amount.TextYAlignment = Enum.TextYAlignment.Center
    amount.LayoutOrder = 2
    amount.Active = false
    amount.ZIndex = 5
    amount.Parent = row

    local stroke = Instance.new("UIStroke")
    stroke.Color = hudTokens.speedStroke
    stroke.Thickness = math.max(2, ViewportLayout.fxPx(2.5))
    stroke.LineJoinMode = Enum.LineJoinMode.Bevel
    stroke.Parent = amount

    local grad = Instance.new("UIGradient")
    grad.Color = hudTokens.speedGradient
    grad.Rotation = 90
    grad.Parent = amount

    return content
end

function Notification.show(opts: ToastOptions)
    local stack = ensureGui()
    if opts.replaceGroup then
        dismissGroup(opts.replaceGroup)
    end

    local hasSpeed = typeof(opts.speedPower) == "number"
    local title = opts.title
    local plainText = opts.text or ""
    if hasSpeed and (title == nil or title == "") then
        title = plainText
    end

    local hasGradient = opts.gradientFrom ~= nil and opts.gradientTo ~= nil
    local color = if hasGradient then Color3.new(1, 1, 1) else (opts.color or theme.Colors.padGreen)
    local duration = opts.duration or 2.5

    local toastW, toastH = toastPixelSize()
    local frame = Instance.new("Frame")
    frame.Name = "Toast"
    frame.Size = UDim2.fromOffset(toastW, toastH)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Active = false
    frame.LayoutOrder = math.floor(os.clock() * 1000)
    frame.Parent = stack

    -- Banner fills the toast so title/speed center on the image.
    local bg = Instance.new("ImageLabel")
    bg.Name = "Background"
    bg.Size = UDim2.fromScale(1, 1)
    bg.Position = UDim2.fromScale(0.5, 0.5)
    bg.AnchorPoint = Vector2.new(0.5, 0.5)
    bg.BackgroundTransparency = 1
    bg.BorderSizePixel = 0
    bg.Image = BG_IMAGE
    bg.ScaleType = Enum.ScaleType.Stretch
    bg.Active = false
    bg.Parent = frame

    local content: GuiObject
    if hasSpeed and title then
        content = buildZoneSpeedContent(
            frame,
            title,
            opts.speedPower :: number,
            opts.gradientFrom,
            opts.gradientTo
        )
    else
        local wrap = Instance.new("CanvasGroup")
        wrap.Name = "Content"
        wrap.Size = UDim2.fromScale(1, 1)
        wrap.BackgroundTransparency = 1
        wrap.BorderSizePixel = 0
        wrap.Active = false
        wrap.ZIndex = 2
        wrap.GroupTransparency = 0
        wrap.Parent = frame

        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.Size = UDim2.new(1, -ViewportLayout.fxPx(40), 0.7, 0)
        label.Position = UDim2.fromScale(0.5, 0.5)
        label.AnchorPoint = Vector2.new(0.5, 0.5)
        label.BackgroundTransparency = 1
        label.Text = plainText
        label.TextColor3 = color
        label.TextStrokeColor3 = theme.Colors.black
        label.TextStrokeTransparency = 0.35
        label.Font = theme.Font.heavy
        label.TextSize = ViewportLayout.fxText(DESIGN_TEXT, 16)
        label.TextWrapped = true
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.Active = false
        label.ZIndex = 3
        label.Parent = wrap

        if hasGradient then
            local wash = Instance.new("UIGradient")
            wash.Name = "ZoneWash"
            wash.Rotation = 90
            wash.Color = ColorSequence.new(opts.gradientFrom :: Color3, opts.gradientTo :: Color3)
            wash.Parent = label
        end
        content = wrap
    end

    bg.ImageTransparency = 1
    content.GroupTransparency = 1
    local fadeIn = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(bg, fadeIn, { ImageTransparency = BG_VISIBLE_TRANSPARENCY }):Play()
    TweenService:Create(content, fadeIn, { GroupTransparency = 0 }):Play()

    table.insert(_active, { frame = frame, group = opts.replaceGroup })
    pruneStack()

    task.delay(duration, function()
        if frame.Parent == nil then
            return
        end
        dismissFrame(frame, false)
    end)
end

return Notification
