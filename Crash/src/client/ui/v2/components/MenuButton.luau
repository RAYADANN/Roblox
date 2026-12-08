--!strict
-- HUD menu button: dark stud plate, optically sized icon breaking out of the plate, outlined
-- label on one baseline (centred on the plate's bottom edge), badge on the plate's
-- top-right corner. All positions come from Tokens.Hud, so every cell is identical.
-- Motion (ui-motion-spec): hover = lift 3 + scale 1.06 + icon tilt + gold rim + deeper
-- shadow; press = squash 0.9 + drop, jelly release; idle = static, a badged button wiggles
-- every 4.2 s and its badge hops.
-- `compact` = plate + icon only (corner buttons such as Settings).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Badge = require(script.Parent.Badge)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Icon)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    icon: string,
    label: string?,
    badge: string?,
    badgeColor: Color3?,
    phase: number,
    compact: boolean?,
    LayoutOrder: number?,
    Position: UDim2?,
    AnchorPoint: Vector2?,
    onClick: (() -> ())?,
}

return function(p: Props)
    local H = T.Hud
    local M = T.Motion
    local clock = Clock.use()
    local press = Motion.usePress({ onClick = p.onClick })
    local tilt, tiltAnim = Motion.useValue(0)
    local hover = press.hover
    React.useEffect(function()
        -- icon tilts and grows a touch on hover (PC), settles back without wobble
        tiltAnim.to(if hover then -8 else 0, M.dur.hover, "outBackSoft")
    end, { hover })
    local plate = if p.compact then H.cornerPlate else H.plate
    local iconBox = if p.compact then H.cornerIcon else H.iconBox
    local cellW = if p.compact then plate else H.cellW
    local cellH = if p.compact then plate else H.cellH
    local plateTop = if p.compact then 0 else H.plateTop
    local cx = cellW / 2
    local cy = plateTop + plate / 2
    local radius = math.floor(plate * 0.28)
    -- idle: static icons (no floaty bob); a badged button wiggles every few seconds
    local wiggle = if p.badge then Motion.wiggle(clock, M.wigglePeriod, p.phase) else nil
    local iconRot = if wiggle
        then React.joinBindings({ tilt, wiggle }):map(function(v: { number })
            return v[1] + v[2]
        end)
        else tilt
    return e(
        "TextButton",
        Util.merge(press.events, {
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(cellW, cellH),
            Position = p.Position,
            AnchorPoint = p.AnchorPoint,
            LayoutOrder = p.LayoutOrder,
        }),
        {
            Body = e("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Position = press.lift:map(function(y: number)
                    return UDim2.fromOffset(0, y)
                end),
            }, {
                S = e("UIScale", { Scale = press.scale }),
                -- contact shadow: grows and softens as the button lifts
                Shadow = e("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = press.lift:map(function(y: number)
                        return UDim2.fromOffset(cx, cy + 4 - y * 1.5)
                    end),
                    Size = UDim2.fromOffset(plate, plate),
                    BackgroundColor3 = T.Ink,
                    BackgroundTransparency = press.lift:map(function(y: number)
                        return 0.45 + math.clamp(-y / M.hoverLift, 0, 1) * 0.2
                    end),
                    ZIndex = 0,
                }, { C = e("UICorner", { CornerRadius = UDim.new(0, radius) }) }),
                Plate = e("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromOffset(cx, cy),
                    Size = UDim2.fromOffset(plate, plate),
                    BackgroundColor3 = T.Color.white,
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
                    S = e("UIStroke", {
                        Thickness = T.Stroke.ui,
                        Color = T.Ink,
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    }),
                    G = e("UIGradient", {
                        Color = ColorSequence.new(T.Color.plateTop, T.Color.plateBottom),
                        Rotation = 90,
                    }),
                    Rim = e("Frame", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(3, 3),
                        Size = UDim2.new(1, -6, 1, -6),
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, radius - 3) }),
                        S = e("UIStroke", {
                            Thickness = 2,
                            Color = if hover then T.Color.plateRimHover else T.Color.plateRim,
                            Transparency = if hover then 0 else 0.35,
                        }),
                    }),
                    Gloss = e("Frame", {
                        BackgroundColor3 = T.Color.white,
                        BackgroundTransparency = 0.86,
                        Position = UDim2.fromOffset(5, 4),
                        Size = UDim2.new(1, -10, 0.42, 0),
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, radius - 5) }),
                    }),
                }),
                Icon = e(Icon, {
                    image = p.icon,
                    size = iconBox,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = press.lift:map(function(y: number)
                        return UDim2.fromOffset(cx, cy + y * 0.6) -- icon lifts a bit more than the plate
                    end),
                    Rotation = iconRot,
                    ZIndex = 3,
                }),
                Label = (p.label and not p.compact) and e(StrokeText, {
                    text = p.label,
                    role = "menuLabel",
                    Size = UDim2.fromOffset(cellW + T.Space.s, H.labelH),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromOffset(cx, plateTop + plate),
                    ZIndex = 4,
                }) or nil,
                Badge = p.badge
                        and e(Badge, {
                            key = p.badge, -- new value -> pops in again
                            text = p.badge,
                            color = p.badgeColor,
                            hop = true,
                            phase = p.phase,
                            Position = UDim2.fromOffset(
                                cx + plate / 2 - H.badgeInset,
                                plateTop + H.badgeInset
                            ),
                            ZIndex = 6,
                        })
                    or nil,
            }),
        }
    )
end
