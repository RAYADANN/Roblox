--!strict
-- Масштаб интерфейса от размера экрана: высота/720 (база макета), не меньше Theme.MinScale
-- (палец на телефоне) и с учётом ширины (макет помещается по ширине ≥ 900 единиц).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)

local MIN_DESIGN_WIDTH = 900

local function compute(size: Vector2): number
    if size.X <= 0 or size.Y <= 0 then
        return 1
    end
    local s = size.Y / Theme.BaseHeight
    s = math.min(s, size.X / MIN_DESIGN_WIDTH)
    return math.clamp(s, Theme.MinScale, Theme.MaxScale)
end

local function viewport(): Vector2
    local cam = Workspace.CurrentCamera
    return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

local function useUiScale(): number
    local scale, setScale = React.useState(function()
        return compute(viewport())
    end)
    React.useEffect(function()
        local camConn: RBXScriptConnection? = nil
        local function hook()
            if camConn then
                camConn:Disconnect()
            end
            local cam = Workspace.CurrentCamera
            if cam then
                camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                    setScale(compute(cam.ViewportSize))
                end)
                setScale(compute(cam.ViewportSize))
            end
        end
        hook()
        local wsConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook)
        return function()
            wsConn:Disconnect()
            if camConn then
                camConn:Disconnect()
            end
        end
    end, {})
    return scale
end

return useUiScale
