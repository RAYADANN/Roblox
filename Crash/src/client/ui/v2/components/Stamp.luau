--!strict
-- Big outlined "stamp" word (PERFECT!, CRIT!, NEW RECORD!, NEW ZONE!): slams in from 1.8x
-- (0.14 s inQuad) with a tiny rebound, optionally holds and leaves (wind-up + ease-in shrink).
-- ui-motion-spec "stamp". Mount with a new key to replay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    text: string,
    size: number,
    gradient: { Color3 }?,
    Position: any,
    AnchorPoint: Vector2?,
    Rotation: number?,
    delay: number?,
    hold: number?, -- leave after this many seconds; nil = stays
    from: number?, -- start scale (default 1.8)
    ZIndex: number?,
}

local function Stamp(p: Props)
    local s, anim = Motion.useValue(0)
    React.useEffect(function()
        local function k(to: number, dur: number, ease: string): any
            return { to, dur, ease }
        end
        local keys: { any } = {
            k(p.from or 1.8, 0, "linear"),
            k(1, 0.14, "inQuad"),
            k(1.06, 0.05, "outQuad"),
            k(1, 0.08, "inOutSine"),
        }
        if p.hold then
            table.insert(keys, k(1, p.hold, "linear"))
            table.insert(keys, k(1.08, 0.06, "outQuad"))
            table.insert(keys, k(0, 0.16, "inCubic"))
        end
        anim.play(keys, p.delay or 0)
    end, {})
    local w = Util.textWidth(p.text, p.size, T.FontEnum.title) + p.size
    return e(StrokeText, {
        scale = s,
        text = p.text,
        size = p.size,
        stroke = math.max(3, math.floor(p.size / 8)),
        depth = math.max(2, math.floor(p.size / 10)),
        optical = true,
        gradient = p.gradient,
        AnchorPoint = p.AnchorPoint or Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(w, p.size + 12),
        Rotation = p.Rotation,
        ZIndex = p.ZIndex,
    })
end

return Stamp
