--!strict
-- Secondary action button: the dark glossy stud plate of the HUD menu (same gradient, rim,
-- gloss), with an outlined label. Pairs with the painted green main action so the main
-- action always wins the blur test. Motion.usePress: hover lift + gold rim, press squash, jelly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    text: string,
    width: number,
    height: number,
    role: string?,
    Position: any?,
    AnchorPoint: Vector2?,
    ZIndex: number?,
    onClick: (() -> ())?,
    -- "green": the main-action plate (code-drawn twin of btn_green, renders without uploaded
    -- art: cutscene card EQUIP, ability button). Default: the dark secondary plate.
    tone: string?,
    pulse: any?, -- optional binding multiplied into the scale (main-action heartbeat)
    shine: boolean?, -- main action: periodic shine sweep (needs the AppV2 clock)
}

local TONES = {
    green = {
        top = Color3.fromRGB(120, 236, 84),
        bottom = Color3.fromRGB(34, 158, 40),
        rim = Color3.fromRGB(206, 255, 160),
    },
    -- can't afford (same meaning as btn_red)
    red = {
        top = Color3.fromRGB(255, 104, 96),
        bottom = Color3.fromRGB(176, 24, 40),
        rim = Color3.fromRGB(255, 196, 180),
    },
    -- premium / VIP (same meaning as btn_yellow)
    gold = {
        top = Color3.fromRGB(255, 226, 90),
        bottom = Color3.fromRGB(226, 136, 10),
        rim = Color3.fromRGB(255, 246, 190),
    },
}

return function(p: Props)
    local press = Motion.usePress({ onClick = p.onClick })
    local hover = press.hover
    local clock = Clock.use()
    local tone = p.tone and TONES[p.tone] or nil
    local top = if tone then tone.top else T.Color.plateTop
    local bottom = if tone then tone.bottom else T.Color.plateBottom
    local rim = if tone then tone.rim else T.Color.plateRim
    local scale = if p.pulse
        then React.joinBindings({ press.scale, p.pulse }):map(function(v: { number })
            return v[1] * v[2]
        end)
        else press.scale
    local radius = math.floor(p.height * 0.32)
    local base = p.Position or UDim2.new()
    return e(
        "TextButton",
        Util.merge(press.events, {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = T.Color.white,
            AnchorPoint = p.AnchorPoint,
            Position = press.lift:map(function(y: number)
                return base + UDim2.fromOffset(0, y)
            end),
            Size = UDim2.fromOffset(p.width, p.height),
            ZIndex = p.ZIndex,
        }),
        {
            S = e("UIScale", { Scale = scale }),
            C = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
            Ink = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 }),
            Rim = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(3, 3),
                Size = UDim2.new(1, -6, 1, -6),
                ZIndex = 2,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, radius - 3) }),
                S = e("UIStroke", {
                    Thickness = 2,
                    Color = if hover then T.Color.plateRimHover else rim,
                    Transparency = if hover then 0 else 0.35,
                }),
            }),
            Gloss = e("Frame", {
                BackgroundColor3 = T.Color.white,
                BackgroundTransparency = 0.86,
                Position = UDim2.fromOffset(6, 4),
                Size = UDim2.new(1, -12, 0.42, 0),
                ZIndex = 2,
            }, { C = e("UICorner", { CornerRadius = UDim.new(0, radius - 5) }) }),
            Shine = (p.shine and clock) and e("Frame", {
                BackgroundColor3 = T.Color.white,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 2,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
                G = e("UIGradient", {
                    Rotation = 20,
                    Transparency = T.Motion.shineSeq,
                    Offset = Motion.shine(clock),
                }),
            }) or nil,
            L = e(
                StrokeText,
                { text = p.text, role = p.role or "price", optical = true, ZIndex = 3 }
            ),
        }
    )
end
