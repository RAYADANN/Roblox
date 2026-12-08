--!strict
-- Reward tile shared by Daily (7-day streak) and Rewards (playtime gifts): rarity card art
-- by state, header pill ("DAY 3" / "10 MIN") breaking out of the top edge, painted reward
-- icon with rays, reward text, and a footer (timer / CLAIM button / CLAIMED stamp).
-- States: "claimed" (dimmed + green CLAIMED stamp), "ready" (gold ring heartbeat, rays,
-- lifted 1.05, CLAIM button shines), "locked" (darker, timer or nothing).
-- Motion: staggered pop-in; on ready -> claimed: Burst (flash, rays, sparkles), the icon
-- reveals (0 -> 1.3 -> 1) and the stamp slams in (1.8 -> 1, ease-in 0.14 s) with a shake.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Burst = require(script.Parent.Burst)
local BuyButton = require(script.Parent.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Icon)
local Img = require(script.Parent.Img)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    header: string,
    icon: string,
    text: string,
    amount: string?, -- cash days: "$360"
    state: string, -- "claimed" | "ready" | "locked"
    timer: any?, -- string or binding (locked gifts)
    rarity: string?, -- card art (default by state)
    width: number,
    height: number,
    iconSize: number?,
    index: number,
    appearDelay: number,
    Position: UDim2,
    showButton: boolean?, -- ready tiles get their own CLAIM button (gifts)
    onClaim: (() -> ())?,
}

return function(p: Props)
    local M = T.Motion
    local clock = Clock.use()
    local w, h = p.width, p.height
    local ready = p.state == "ready"
    local claimed = p.state == "claimed"
    local r =
        T.Rarity[p.rarity or (if ready then "Legendary" elseif claimed then "Uncommon" else "Rare")]
    local appear = Motion.useAppear(p.appearDelay)
    local lift, liftAnim = Motion.useValue(if ready then 1 else 0)
    local iconPop, iconAnim = Motion.useValue(1)
    local stamp, stampAnim = Motion.useValue(if claimed then 1 else 0)
    local shake, shakeAnim = Motion.useValue(0)
    local burst, setBurst = React.useState(0)
    local prevState = React.useRef(p.state)
    React.useEffect(function()
        liftAnim.to(if ready then 1 else 0, M.dur.hover, "outBackSoft")
        if prevState.current == "ready" and claimed then
            setBurst(function(b: number)
                return b + 1
            end)
            iconAnim.set(0)
            iconAnim.play(M.seq.reveal)
            stampAnim.set(1.8)
            stampAnim.play({ { 1, 0.14, "inQuad" } }, 0.18)
            shakeAnim.play({
                { 6, 0.04, "outQuad" },
                { -5, 0.05, "inOutSine" },
                { 3, 0.05, "inOutSine" },
                { 0, 0.06, "inOutSine" },
            }, 0.32)
        elseif claimed then
            stampAnim.set(1)
        end
        prevState.current = p.state
    end, { p.state })

    local iconSize = p.iconSize or math.min(w - 16, 84)
    local headerH = T.Card.tagH + 4
    local textH = T.Text.small * (if h >= 220 then 3 else 2) + 6
    -- fixed geometry for every state (B18): the amount and the label sit on the same lines
    -- in every tile of a row, whatever the state or the label's line count
    local footH = 40
    local amountH = T.Text.h2 + 2
    local textTop = h - footH - textH - amountH
    local iconCY = headerH + (textTop - headerH) / 2
    local dark = if claimed then 0.35 elseif p.state == "locked" then 0.25 else 0

    return e("Frame", {
        BackgroundTransparency = 1,
        Position = p.Position,
        Size = UDim2.fromOffset(w, h),
        ZIndex = 5,
    }, {
        Pop = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = React.joinBindings({ lift, shake }):map(function(v: { number })
                return UDim2.new(0.5, v[2], 0.5, -6 * v[1])
            end),
            Size = UDim2.fromScale(1, 1),
        }, {
            S = e("UIScale", {
                Scale = React.joinBindings({ appear, lift }):map(function(v: { number })
                    return math.max(0, v[1]) * (1 + 0.05 * v[2])
                end),
            }),
            Ring = ready
                    and e("Frame", {
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Size = UDim2.new(1, 12, 1, 12),
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius + 6) }),
                        S = e("UIStroke", {
                            Thickness = 6,
                            Color = Color3.fromRGB(255, 226, 80),
                            Transparency = Motion.heartbeat(clock, 1.4):map(function(k: number)
                                return 0.45 - (k - 1) * 7
                            end),
                        }),
                    })
                or nil,
            Card = e("Frame", {
                BackgroundColor3 = r.dark,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 1,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.card,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                Art = e(Img, {
                    image = r.card,
                    ScaleType = Enum.ScaleType.Crop,
                    Position = UDim2.fromOffset(4, 4),
                    Size = UDim2.new(1, -8, 1, -8),
                    ImageColor3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(40, 40, 70), dark),
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }),
                }),
                Bevel = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(5, 5),
                    Size = UDim2.new(1, -10, 1, -10),
                    ZIndex = 3,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 5) }),
                    S = e(
                        "UIStroke",
                        { Thickness = 2.5, Color = r.light, Transparency = 0.25 + dark }
                    ),
                }),
            }),
            Header = e(Pill.Component, {
                text = p.header,
                colors = if ready
                    then { T.Color.chipTop, T.Color.chipBottom }
                    else { r.main, r.dark },
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.fromOffset(w / 2, -T.Space.xs),
                height = headerH,
                ZIndex = 9,
            }),
            Rays = ready and e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Size = UDim2.fromOffset(iconSize * 1.7, iconSize * 1.7),
                ImageColor3 = Color3.fromRGB(255, 244, 190),
                ImageTransparency = 0.25,
                Rotation = Motion.spin(clock, 18, p.index * 30),
                ZIndex = 4,
            }) or nil,
            Glow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Size = UDim2.fromOffset(iconSize * 1.2, iconSize * 1.2),
                ImageColor3 = r.light,
                ImageTransparency = if ready then 0.05 else 0.5,
                ZIndex = 5,
            }),
            Icon = e("Frame", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Size = UDim2.fromOffset(iconSize, iconSize),
                ZIndex = 6,
            }, {
                S = e("UIScale", { Scale = iconPop }),
                I = e(Icon, {
                    image = p.icon,
                    size = iconSize,
                    ImageColor3 = if claimed then Color3.fromRGB(150, 150, 170) else nil,
                    ZIndex = 6,
                }),
            }),
            Amount = p.amount and e(StrokeText, {
                text = p.amount,
                role = "cardName",
                gradient = T.Grad.cash,
                optical = true,
                Position = UDim2.fromOffset(4, textTop),
                Size = UDim2.fromOffset(w - 8, T.Text.h2 + 2),
                ZIndex = 8,
            }) or nil,
            Text = e(StrokeText, {
                text = p.text,
                role = "tag",
                wrapped = true,
                lineHeight = 0.95,
                gradient = if ready then T.Grad.gold else nil,
                alignY = Enum.TextYAlignment.Top,
                Position = UDim2.fromOffset(6, textTop + amountH),
                Size = UDim2.fromOffset(w - 12, textH),
                ZIndex = 8,
            }),
            Timer = (p.timer and not claimed and not (ready and p.showButton)) and e(StrokeText, {
                text = p.timer,
                role = "tag",
                gradient = T.Grad.depth,
                optical = true,
                Position = UDim2.fromOffset(0, h - footH - 2),
                Size = UDim2.fromOffset(w, footH),
                ZIndex = 8,
            }) or nil,
            Claim = (ready and p.showButton) and e(BuyButton.Component, {
                art = "btn_green",
                text = "CLAIM",
                width = math.min(w - 8, 132),
                faceCenter = Vector2.new(w / 2, h - T.Card.buttonDrop),
                shine = true,
                shinePhase = p.index * 0.3,
                ZIndex = 10,
                onClick = p.onClaim,
            }) or nil,
            Stamp = claimed and e(Pill.Component, {
                text = "CLAIMED",
                role = if w < 140 then "tag" else "price",
                colors = { Color3.fromRGB(150, 255, 90), T.Color.greenDark },
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY + 4),
                Rotation = -12,
                ZIndex = 11,
            }, { Sc = e("UIScale", { Scale = stamp }) }) or nil,
            Burst = burst > 0 and e(Burst, {
                key = burst,
                size = iconSize * 1.6,
                Position = UDim2.fromOffset(w / 2, iconCY),
                ZIndex = 12,
            }) or nil,
        }),
    })
end
