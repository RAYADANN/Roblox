--!strict
-- Короткие вспышки света (PointLight на Attachment якоря), пул. На Low выключены.

local TweenService = game:GetService("TweenService")

local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

local Lights = {}

type Slot = { att: Attachment, light: PointLight, busyUntil: number }
local slots: { Slot } = {}

local function free(): Slot?
    local now = os.clock()
    local max = Quality.budget().lights
    for i, s in slots do
        if i > max then
            break
        end
        if s.busyUntil <= now then
            return s
        end
    end
    if #slots < max then
        local att = Instance.new("Attachment")
        att.Name = "VfxLight"
        local l = Instance.new("PointLight")
        l.Brightness = 0
        l.Shadows = false
        l.Parent = att
        att.Parent = Host.anchor()
        local s = { att = att, light = l, busyUntil = 0 }
        table.insert(slots, s)
        return s
    end
    return nil
end

function Lights.flash(
    pos: Vector3,
    color: Color3,
    brightness: number,
    range: number,
    duration: number
)
    local s = free()
    if not s then
        return
    end
    s.busyUntil = os.clock() + duration
    s.att.WorldPosition = pos
    s.light.Color = color
    s.light.Range = range
    s.light.Brightness = brightness
    TweenService:Create(
        s.light,
        TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Brightness = 0 }
    ):Play()
end

return Lights
