--!strict
-- Painted stud button (btn_green / btn_yellow / btn_red) with an outlined price and an optional
-- currency icon (Robux only; cash prices are text only).
-- The art (measured, Tokens.Art.button) has studs on top and a dark "thickness" at the
-- bottom; icon + price are centred as one measured group on the coloured face only.
-- `faceCenter` helpers let callers anchor the button by its face, not by the PNG canvas.
-- Touch target: the painted art is an ImageLabel; the button is a transparent `Hit`
-- TextButton centred on it, at least Tokens.Hit (52) units in each direction, so even a
-- 108-wide price button (36 tall) is a 52-tall tap target. Press motion scales the art.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Icon)
local Images = require(script.Parent.Parent.Images)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    art: string, -- btn_green | btn_yellow | btn_red
    icon: string?,
    text: string,
    width: number,
    -- position of the FACE centre (the coloured part) in the parent
    faceCenter: Vector2,
    ZIndex: number?,
    onClick: (() -> ())?,
    role: string?, -- Tokens.TextRole for the label (default "price")
    textGradient: { Color3 }?,
    pulse: any?, -- optional binding (number) multiplied into the scale: idle pulse of a main action
    shine: boolean?, -- main action: periodic shine sweep (Motion.shine)
    shinePhase: number?,
    disabled: boolean?, -- greyed, no press motion
}

local A = T.Art.button

local function BuyButton(p: Props)
    local press = Motion.usePress({ onClick = p.onClick })
    local clock = Clock.use()
    local scale = press.scale
    local w = p.width
    local h = w / A.aspect
    local faceTop, faceH = h * A.faceTop, h * (A.faceBottom - A.faceTop)
    local faceCY = faceTop + faceH / 2
    local roleName = p.role or "price"
    local role = T.TextRole[roleName]
    local iconBox = math.floor(faceH * 1.25) -- icon breaks out of the face a little
    local gap = T.Space.xxs
    local textW = Util.textWidth(p.text, role.size, T.FontEnum.title) + role.stroke * 2
    local groupW = (if p.icon then iconBox * 0.8 + gap else 0) + textW
    local x0 = (w - groupW) / 2
    local btnProps = Util.merge(Images.props(p.art), {
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Stretch,
        AnchorPoint = Vector2.new(0.5, faceCY / h),
        Position = press.lift:map(function(y: number)
            return UDim2.fromOffset(p.faceCenter.X, p.faceCenter.Y + y)
        end),
        Size = UDim2.fromOffset(w, h),
        ZIndex = p.ZIndex,
    })
    local hitW, hitH = math.max(w, T.Hit), math.max(h, T.Hit)
    if p.disabled then
        btnProps.ImageColor3 = Color3.fromRGB(150, 150, 165)
    end
    local shineProps = if p.shine and clock then Images.props(p.art) else nil
    return e("ImageLabel", btnProps, {
        Hit = e(
            "TextButton",
            Util.merge(press.events, {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(hitW, hitH),
                ZIndex = 1, -- under the label / icon (they do not take input, taps fall through)
            })
        ),
        S = e("UIScale", {
            Scale = if p.pulse
                then React.joinBindings({ scale, p.pulse }):map(function(v: { number })
                    return v[1] * v[2]
                end)
                else scale,
        }),
        Shine = shineProps and e(
            "ImageLabel",
            Util.merge(shineProps, {
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Stretch,
                Size = UDim2.fromScale(1, 1),
                ImageColor3 = Color3.new(1, 1, 1),
                ZIndex = 2,
            }),
            {
                G = e("UIGradient", {
                    Rotation = 20,
                    Transparency = T.Motion.shineSeq,
                    Offset = Motion.shine(clock, nil, p.shinePhase),
                }),
            }
        ) or nil,
        Icon = p.icon
                and e(Icon, {
                    image = p.icon,
                    size = iconBox,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    -- icon's visible width ~0.8 of its box: centre it on its share of the group
                    Position = UDim2.fromOffset(x0 + iconBox * 0.4, faceCY),
                    ZIndex = 3,
                })
            or nil,
        Price = e(StrokeText, {
            text = p.text,
            role = roleName,
            gradient = p.textGradient,
            optical = true, -- glyphs centred on the face, not the line box
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(x0 + groupW - textW, faceCY),
            Size = UDim2.fromOffset(textW, faceH),
            ZIndex = 3,
        }),
    })
end

-- Geometry for callers: how far the art reaches above (stud tops) and below (body bottom)
-- its face centre.
local function extents(width: number): (number, number)
    local h = width / A.aspect
    local faceCY = h * (A.faceTop + (A.faceBottom - A.faceTop) / 2)
    return faceCY - h * A.studTop, h * A.bodyBottom - faceCY
end

return {
    Component = BuyButton,
    extents = extents,
}
