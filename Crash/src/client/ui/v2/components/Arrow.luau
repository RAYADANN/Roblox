--!strict
-- Code-drawn pointer arrow (onboarding, timing pointer): a thick rounded stem and a chevron
-- head of capsule bars, ink outlined, with a gradient fill. Points DOWN at Rotation 0; the tip
-- is at the bottom-centre of the box, so AnchorPoint (0.5, 1) puts the tip on the target.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    size: number, -- box height (width = 0.8 * size)
    colors: { Color3 }?,
    Position: any?,
    AnchorPoint: Vector2?,
    Rotation: any?,
    ZIndex: number?,
    children: any?,
}

local function bar(
    w: number,
    h: number,
    pos: UDim2,
    rot: number,
    cols: { Color3 },
    z: number,
    anchor: Vector2
)
    return e("Frame", {
        BackgroundColor3 = T.Color.white,
        AnchorPoint = anchor,
        Position = pos,
        Size = UDim2.fromOffset(w, h),
        Rotation = rot,
        ZIndex = z,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
        S = e("UIStroke", {
            Thickness = math.max(3, w * 0.16),
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", { Color = ColorSequence.new(cols[1], cols[2]), Rotation = 90 }),
    })
end

return function(p: Props)
    local s = p.size
    local w = s * 0.8
    local th = math.floor(s * 0.22)
    local cols = p.colors or { Color3.fromRGB(255, 246, 140), Color3.fromRGB(255, 170, 20) }
    local z = p.ZIndex or 1
    local head = s * 0.5
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = p.AnchorPoint,
        Position = p.Position,
        Size = UDim2.fromOffset(w, s),
        Rotation = p.Rotation,
        ZIndex = z,
    }, {
        Kids = p.children and e(React.Fragment, nil, p.children) or nil,
        Stem = bar(th, s * 0.78, UDim2.new(0.5, 0, 0, 0), 0, cols, z, Vector2.new(0.5, 0)),
        -- chevron: two bars meeting at the tip (bottom centre)
        L = bar(
            th,
            head,
            UDim2.new(0.5, -head * 0.33, 1, -head * 0.42),
            -45,
            cols,
            z + 1,
            Vector2.new(0.5, 0.5)
        ),
        R = bar(
            th,
            head,
            UDim2.new(0.5, head * 0.33, 1, -head * 0.42),
            45,
            cols,
            z + 1,
            Vector2.new(0.5, 0.5)
        ),
    })
end
