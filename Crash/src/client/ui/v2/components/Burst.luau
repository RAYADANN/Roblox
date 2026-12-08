--!strict
-- One-shot reward burst (claim, purchase, reveal): flash glow -> ray burst that grows and
-- fades -> 8 sparkles flying out on an ease-out with a quick fade. Layered like the VFX
-- spec (flash, main shape, secondary particles), 0.7 s total. Mount with a new key to replay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Img = require(script.Parent.Img)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    size: number,
    color: Color3?,
    Position: UDim2,
    ZIndex: number?,
    count: number?,
}

return function(p: Props)
    local t, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.to(1, T.Motion.dur.burst, "outCubic")
    end, {})
    local col = p.color or Color3.fromRGB(255, 236, 140)
    local s = p.size
    local z = p.ZIndex or 30
    local kids: { [string]: any } = {
        Flash = e(Img, {
            image = "fx_glow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = t:map(function(v: number)
                local k = 0.6 + 0.9 * math.min(1, v * 4)
                return UDim2.fromOffset(s * k, s * k)
            end),
            ImageColor3 = Color3.new(1, 1, 1),
            ImageTransparency = t:map(function(v: number)
                return math.clamp(v * 2.5, 0, 1)
            end),
            ZIndex = z + 2,
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = t:map(function(v: number)
                local k = 0.4 + 1.6 * v
                return UDim2.fromOffset(s * k, s * k)
            end),
            Rotation = t:map(function(v: number)
                return v * 60
            end),
            ImageColor3 = col,
            ImageTransparency = t:map(function(v: number)
                return 0.1 + 0.9 * math.clamp((v - 0.35) / 0.65, 0, 1)
            end),
            ZIndex = z,
        }),
    }
    local n = p.count or 8
    for i = 1, n do
        local a = (i / n) * math.pi * 2 + 0.3
        local dist = s * (0.75 + 0.25 * ((i * 7) % 3) / 2)
        local sz = s * (0.16 + 0.08 * (i % 2))
        kids["Sp" .. i] = e(Img, {
            image = "fx_sparkle",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = t:map(function(v: number)
                local d = dist * v
                return UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d)
            end),
            Size = t:map(function(v: number)
                local k = math.sin(math.min(1, v * 1.3) * math.pi)
                return UDim2.fromOffset(sz * k, sz * k)
            end),
            Rotation = t:map(function(v: number)
                return v * 180 + i * 20
            end),
            ImageColor3 = col:Lerp(Color3.new(1, 1, 1), 0.5),
            ZIndex = z + 1,
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(s, s),
        ZIndex = z,
    }, kids)
end
