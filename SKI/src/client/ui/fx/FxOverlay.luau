--!strict
-- Host layer for imperative UI FX.
-- confetti-port (14.11): ported from AnimeTycoon src/client/ui/fx/FxOverlay.luau. API kept (setHost / getLayer / clear);
-- the AnimeTycoon host chain (HudShell FxHost → HudMoneyAnchor ScreenGui → UiScreen) is replaced by ONE own ScreenGui
-- «SnowFx» over everything of ours: IgnoreGuiInset, ScreenInsets None (full screen under the notch), DisplayOrder 40
-- (above windows 21 / results 22 / toasts 30; below the case roulette 100 and dev panels).

local Players = game:GetService("Players")

local DISPLAY_ORDER = 40

local FxOverlay = {}

local _gui: ScreenGui? = nil
local _layer: Frame? = nil
local _preferredHost: GuiObject? = nil

--- Optional: a Frame to host FX instead of the own ScreenGui.
function FxOverlay.setHost(host: GuiObject?)
    _preferredHost = host
    if host == nil then
        _layer = nil
        _gui = nil
    end
end

local function ensureScreen(playerGui: Instance): ScreenGui
    local existing = playerGui:FindFirstChild("SnowFx")
    if existing and existing:IsA("ScreenGui") then
        return existing
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "SnowFx"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ScreenInsets = Enum.ScreenInsets.None
    gui.DisplayOrder = DISPLAY_ORDER
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = playerGui
    return gui
end

local function resolveHost(): Instance
    local preferred = _preferredHost
    if preferred ~= nil and preferred.Parent ~= nil then
        return preferred
    end
    local player = Players.LocalPlayer
    if player == nil then
        error("[FxOverlay] LocalPlayer missing")
    end
    return ensureScreen(player:WaitForChild("PlayerGui"))
end

local function makeLayer(name: string, parent: Instance): Frame
    local existing = parent:FindFirstChild(name)
    if existing and existing:IsA("Frame") then
        existing.ZIndex = 1
        existing.ClipsDescendants = false
        return existing
    end
    local layer = Instance.new("Frame")
    layer.Name = name
    layer.BackgroundTransparency = 1
    layer.Size = UDim2.fromScale(1, 1)
    layer.Position = UDim2.fromScale(0, 0)
    layer.BorderSizePixel = 0
    layer.ClipsDescendants = false
    layer.Active = false
    layer.ZIndex = 1
    layer.Parent = parent
    return layer
end

function FxOverlay.getLayer(): Frame
    local host = resolveHost()
    if _layer ~= nil and _layer.Parent ~= nil then
        local currentHost = _layer.Parent
        if currentHost == host then
            return _layer
        end
    end

    local layer = makeLayer("UiFxLayer", host)
    _layer = layer
    _gui = if host:IsA("ScreenGui") then host else nil
    return layer
end

function FxOverlay.clear()
    local layer = _layer
    if not layer then
        return
    end
    for _, child in layer:GetChildren() do
        child:Destroy()
    end
end

return FxOverlay
