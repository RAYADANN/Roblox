--!strict
-- Game title text: vertical gradient fill + thick ink outline + ink "depth" copy below.
-- Always fixed TextSize (never TextScaled). Size/stroke/depth come from a Tokens.TextRole,
-- so every label of one kind looks identical. The fill is lifted by half the depth, so the
-- text + depth block is optically centred in its box (numbers sit in the middle of pills).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)

local e = React.createElement

export type Props = {
    text: any,
    role: string?, -- key of Tokens.TextRole
    size: number?,
    gradient: { Color3 }?,
    font: Font?,
    stroke: number?,
    depth: number?,
    alignX: Enum.TextXAlignment?,
    alignY: Enum.TextYAlignment?,
    wrapped: boolean?,
    lineHeight: number?,
    Size: UDim2?,
    Position: any?,
    AnchorPoint: Vector2?,
    Rotation: any?,
    ZIndex: number?,
    LayoutOrder: number?,
    Visible: any?,
    scale: any?, -- optional UIScale value / binding (stamp-in, punch)
    optical: boolean?, -- centre the glyphs (not the line box) in the box: Tokens.FontMetrics
}

return function(p: Props)
    local role = p.role and T.TextRole[p.role] or nil
    local size = p.size or (role and role.size) or T.Text.body
    local grad = p.gradient or T.Grad.white
    local stroke = p.stroke or (role and role.stroke) or math.max(2, math.floor(size / 9 + 0.5))
    local depth = p.depth or (role and role.depth) or math.max(2, math.floor(size / 10 + 0.5))
    local lift = math.floor(depth / 2)
    if p.optical then
        -- LuckiestGuy glyphs sit high in the line box: move the fill glyphs down onto the box
        -- centre (the depth copy hangs below as a drop shadow)
        lift = -size * T.FontMetrics.title.capCenter
    end
    local z = p.ZIndex or 1
    local function label(extra: { [string]: any }, kids: any)
        local base = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = p.text,
            FontFace = p.font or T.Font.title,
            TextSize = size,
            TextXAlignment = p.alignX or Enum.TextXAlignment.Center,
            TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
            TextWrapped = p.wrapped == true,
            LineHeight = p.lineHeight or 1,
            TextColor3 = T.Color.white,
        }
        for k, v in extra do
            base[k] = v
        end
        return e("TextLabel", base, kids)
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = p.Size or UDim2.fromScale(1, 1),
        Position = p.Position,
        AnchorPoint = p.AnchorPoint,
        Rotation = p.Rotation,
        ZIndex = z,
        LayoutOrder = p.LayoutOrder,
        Visible = p.Visible,
    }, {
        Sc = p.scale and e("UIScale", { Scale = p.scale }) or nil,
        Depth = label(
            { Position = UDim2.fromOffset(0, depth - lift), TextColor3 = T.Ink, ZIndex = 1 },
            {
                S = e(
                    "UIStroke",
                    { Thickness = stroke, Color = T.Ink, LineJoinMode = Enum.LineJoinMode.Round }
                ),
            }
        ),
        Main = label({ Position = UDim2.fromOffset(0, -lift), ZIndex = 2 }, {
            S = e(
                "UIStroke",
                { Thickness = stroke, Color = T.Ink, LineJoinMode = Enum.LineJoinMode.Round }
            ),
            G = e("UIGradient", { Color = ColorSequence.new(grad[1], grad[2]), Rotation = 90 }),
        }),
    })
end
