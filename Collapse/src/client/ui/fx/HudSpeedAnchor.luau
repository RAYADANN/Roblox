--!strict
-- Absolute center of HUD Speed Power chip (for FlyBurst).

local HudSpeedAnchor = {}

local _gui: GuiObject? = nil
local _onPulse: (() -> ())? = nil

function HudSpeedAnchor.bind(gui: GuiObject?)
    _gui = gui
end

function HudSpeedAnchor.getBound(): GuiObject?
    local gui = _gui
    if gui == nil or gui.Parent == nil then
        return nil
    end
    return gui
end

function HudSpeedAnchor.setPulseHandler(handler: (() -> ())?)
    _onPulse = handler
end

function HudSpeedAnchor.getCenter(): Vector2?
    local gui = HudSpeedAnchor.getBound()
    if gui == nil then
        return nil
    end
    local pos = gui.AbsolutePosition
    local size = gui.AbsoluteSize
    return Vector2.new(pos.X + size.X * 0.35, pos.Y + size.Y * 0.5)
end

function HudSpeedAnchor.pulse()
    local fn = _onPulse
    if fn then
        fn()
    end
end

return HudSpeedAnchor
