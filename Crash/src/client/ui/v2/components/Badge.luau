--!strict
-- Red count badge / "NEW" tag. Its centre is placed on a corner by the caller
-- (MenuButton: the plate's top-right corner), so every badge sits in the same spot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

local H = 26

-- Motion: pops in (0 -> 1.3 -> 1) when it appears or its text changes; `hop` = idle hop.
return function(p: {
    text: string,
    Position: UDim2,
    color: Color3?,
    ZIndex: number?,
    hop: boolean?,
    phase: number?,
})
    local clock = Clock.use()
    local pop = Motion.useAppear(0.05, T.Motion.seq.reveal)
    local hop = if p.hop and clock then Motion.hop(clock, T.Motion.hopPeriod, p.phase) else nil
    local w = math.max(H, Util.textWidth(p.text, T.TextRole.tag.size, T.FontEnum.title) + T.Space.s)
    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = if hop
            then hop:map(function(y: number)
                return p.Position + UDim2.fromOffset(0, y)
            end)
            else p.Position,
        Size = UDim2.fromOffset(w, H),
        BackgroundColor3 = p.color or T.Color.badge,
        ZIndex = p.ZIndex or 10,
    }, {
        Pop = e("UIScale", { Scale = pop }),
        C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
        S = e(
            "UIStroke",
            { Thickness = 2.5, Color = T.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        ),
        G = e("UIGradient", {
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
            Rotation = 90,
        }),
        L = e(
            StrokeText,
            { text = p.text, role = "tag", Position = UDim2.fromOffset(0, 1), ZIndex = 2 }
        ),
    })
end
