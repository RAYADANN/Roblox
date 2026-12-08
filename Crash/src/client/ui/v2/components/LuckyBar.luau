--!strict
-- LUCKY bar (contracts §25, Steal-A-Pet style pity bar): dark capsule, gold fill = progress
-- (opens without an upgrade / N), outlined "LUCKY n/N". When the next open is the
-- guaranteed one the fill turns rainbow and the bar pulses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    progress: number,
    n: number,
    width: number,
    height: number?,
    label: string?, -- default "LUCKY"
    Position: any?,
    AnchorPoint: Vector2?,
    ZIndex: number?,
}

return function(p: Props)
    local clock = Clock.use()
    local h = p.height or 24
    local n = math.max(1, p.n)
    local prog = math.clamp(p.progress, 0, n)
    local ready = prog >= n - 1 -- next open is the guaranteed one
    local frac = if ready then 1 else prog / n
    local inner = h - 6
    -- fill grows to the new value (outCubic 0.45 s) instead of jumping
    local fill, fillAnim = Motion.useValue(frac)
    React.useEffect(function()
        fillAnim.to(frac, 0.45, "outCubic")
    end, { frac })
    return e("Frame", {
        AnchorPoint = p.AnchorPoint,
        Position = p.Position,
        Size = UDim2.fromOffset(p.width, h),
        BackgroundColor3 = T.Color.pill,
        ZIndex = p.ZIndex,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        Pulse = ready and e("UIScale", {
            Scale = Motion.heartbeat(clock, 1.4),
        }) or nil,
        Fill = frac > 0 and e("Frame", {
            Position = UDim2.fromOffset(3, 3),
            Size = fill:map(function(f: number)
                return UDim2.new(0, math.max(inner, (p.width - 6) * f), 1, -6)
            end),
            BackgroundColor3 = T.Color.white,
            ZIndex = 2,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            G = e("UIGradient", {
                Color = if ready
                    then T.RainbowSeq
                    else ColorSequence.new(T.Color.chipTop, T.Color.chipBottom),
                Rotation = if ready then 0 else 90,
                Offset = if ready
                    then clock:map(function(t: number)
                        return Vector2.new(math.sin(t * 2) * 0.3, 0)
                    end)
                    else nil,
            }),
        }) or nil,
        L = e(StrokeText, {
            text = (p.label or "LUCKY") .. " " .. tostring(math.floor(prog)) .. "/" .. tostring(n),
            role = "tag",
            optical = true,
            ZIndex = 3,
        }),
    })
end
