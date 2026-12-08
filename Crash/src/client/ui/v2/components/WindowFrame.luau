--!strict
-- Shared V2 window (extracted from the approved Case Shop, geometry unchanged):
-- dim backdrop, painted steel stud frame (panel_window) at its native aspect, title badge on
-- the header plate (icon + sunburst + glow, tilted title, subtitle), close X on the
-- top-right bevel, decor mirrored at the bottom corners, sparkles on the edges.
-- Motion (ui-motion-spec): open = backdrop dim + camera blur fade in (0.22 s) while the
-- window rises 28 units and scales 0.62 -> 1.035 -> 0.995 -> 1 (0.34 s); the title icon
-- pops (0 -> 1.3 -> 1) with a spin-in, the title stamps in (1.35 -> 1), then children
-- stagger in (screens pass `T.Motion.childDelay + i * stagger`). Close (AppV2 presence,
-- Motion.ClosingContext) = wind-up 1.03 then 0.78 ease-in with the dim/blur out (0.16 s).
-- Children are laid out in window units; the dark
-- content well is `WindowFrame.WELL` (l, t, r, b, w, h).
--
-- Every distance comes from Tokens.Window / Tokens.Art.panel.
--
-- Frame art (ui-fixes 01.11): native-resolution 9-slice. The border is 6 pieces cut from
-- panel_window.png at full size (PanelPieces.luau, each <= 1024 px so Roblox never downsizes
-- them); the flat middle of the well is a Frame in the measured well colour, so it is sharp at
-- any size. The close X is a copy of icon_close resampled to the frame's pixel density, so the
-- X and the frame always have the same sharpness.
-- Safe area: the ScreenGui uses CoreUISafeInsets; the dim backdrop bleeds Tokens.Window.bleed
-- past it so the Roblox top-bar strip is dimmed too.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Icon)
local Images = require(script.Parent.Parent.Images)
local Img = require(script.Parent.Img)
local Motion = require(script.Parent.Parent.Motion)
local PanelPieces = require(script.Parent.Parent.PanelPieces)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    icon: string,
    title: string,
    subtitle: string?,
    titleGradient: { Color3 }?,
    decor: { string }?, -- {left, right} decor icons (default cash + bone)
    unitsWidth: number,
    unitsHeight: number,
    userScale: number?, -- Settings UI Scale / 100 (windows follow it while the screen has room)
    onClose: (() -> ())?, -- nil: no close X and the dim does not close (forced choice screens)
    children: any?,
}

local W = T.Window
local P = T.Art.panel
local K = W.artScale
local WIN_W, WIN_H = math.floor(P.w * K + 0.5), math.floor(P.h * K + 0.5)
local WELL = {
    l = P.well.l * K,
    t = P.well.t * K,
    r = P.well.r * K,
    b = P.well.b * K,
    w = (P.well.r - P.well.l) * K,
    h = (P.well.b - P.well.t) * K,
}

local function sparkle(clock: any, x: number, y: number, s: number, ph: number)
    return e(Img, {
        image = "fx_sparkle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x, y),
        Size = Motion.twinkle(clock, 2.6, ph):map(function(k: number)
            return UDim2.fromOffset(s * k, s * k)
        end),
        Rotation = Motion.spin(clock, 90, ph * 40),
        ImageColor3 = Color3.fromRGB(255, 244, 190),
        ZIndex = 30,
    })
end

-- Half extent of the tilted decor box (it is drawn rotated by W.decorTilt).
local TILT = math.rad(W.decorTilt)
local DECOR_HALF = W.decorSize / 2 * (math.cos(TILT) + math.sin(TILT))
local DECOR_OUT_X = DECOR_HALF + W.decorInsetX -- past the frame's side edge
local DECOR_OUT_Y = math.max(0, DECOR_HALF - W.decorInsetY) -- past the frame's bottom edge

-- Window top (units). With UI Scale > 100 % the top bar grows; the window keeps its 100 % top
-- line (in screen pixels) as long as it stays below the top bar.
local function windowTop(userScale: number?): number
    local u = userScale or 1
    if u <= 1 then
        return W.top
    end
    return math.max(W.top / u, T.TopBar.y + T.TopBar.pillH + T.Space.xs)
end

-- Scale that fits window + (rotated) decor inside the safe area, below the top bar. At UI Scale
-- 80/90 % windows shrink with everything else; above 100 % they never get smaller than at 100 %
-- and grow while the screen has room (on 16:9 the 100 % window already fills the height).
-- The decor is NOT part of the fit (on 4:3 that cost 15 % of the window and pushed buttons
-- under 44 pt): it spills out as far as the screen allows and otherwise tucks behind the
-- frame (decorOut below), so it can never leave the screen (B14).
local function fitScale(unitsWidth: number, unitsHeight: number, userScale: number?): number
    return math.min(
        1,
        (unitsWidth - 2 * W.sideMargin) / WIN_W,
        (unitsHeight - windowTop(userScale) - W.bottomMargin - DECOR_OUT_Y) / WIN_H
    )
end

-- How far (window units) the decor may reach past the frame's side edge on this screen.
local function decorOut(unitsWidth: number, fit: number): number
    local room = ((unitsWidth - WIN_W * fit) / 2 - W.sideMargin) / math.max(fit, 0.01)
    return math.clamp(room, 0, DECOR_OUT_X)
end

-- Native-resolution 9-slice frame: flat well Frame + 6 border pieces.
local function PanelArt()
    local kids: { [string]: any } = {}
    local c = PanelPieces.center
    kids.Well = e("Frame", {
        BorderSizePixel = 0,
        BackgroundColor3 = T.Color.white,
        BackgroundTransparency = 0.01, -- the art's own alpha (253/255)
        Position = UDim2.fromOffset(c.x0 * K, c.y0 * K),
        Size = UDim2.fromOffset((c.x1 - c.x0) * K, (c.y1 - c.y0) * K),
        ZIndex = 1,
    }, {
        G = e("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new(PanelPieces.wellTop, PanelPieces.wellBottom),
        }),
    })
    for _, pc in PanelPieces.pieces do
        kids[pc.name] = e(Img, {
            image = pc.name,
            ScaleType = Enum.ScaleType.Stretch, -- drawn at its own aspect: no distortion
            Position = UDim2.fromOffset(pc.x0 * K, pc.y0 * K),
            Size = UDim2.fromOffset((pc.x1 - pc.x0) * K, (pc.y1 - pc.y0) * K),
            ZIndex = 2,
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 2,
    }, kids)
end

local function WindowFrame(p: Props)
    local clock = Clock.use()
    local M = T.Motion
    local closing = Motion.useClosing()
    local scale, scaleAnim = Motion.useValue(M.openFrom)
    local rise, riseAnim = Motion.useValue(M.windowRise)
    local dim, dimAnim = Motion.useValue(0)
    local iconPop = Motion.useAppear(0.08, M.seq.reveal)
    local iconSpin, spinAnim = Motion.useValue(-40)
    local stamp, stampAnim = Motion.useValue(0)
    local closePress = Motion.usePress({ onClick = p.onClose, hoverScale = 1.12 })
    Motion.useBlur(not closing)

    React.useEffect(function()
        if closing then
            scaleAnim.play(M.seq.close)
            riseAnim.to(M.windowRise * 0.5, M.dur.close, "inCubic")
            dimAnim.to(0, M.dur.close, "inQuad")
        else
            scaleAnim.set(M.openFrom)
            scaleAnim.play(M.seq.open)
            riseAnim.set(M.windowRise)
            riseAnim.to(0, M.dur.open, "outQuint")
            dimAnim.to(1, M.dur.dim, "outQuad")
            spinAnim.to(-8, M.dur.pop + 0.1, "outBack", 0.08)
            stampAnim.play({
                { 1.4, 0, "linear" },
                { 1, 0.14, "inQuad" },
                { 1.04, 0.05, "outQuad" },
                { 1, 0.08, "inOutSine" },
            }, 0.1)
        end
    end, { closing })

    local ctxScale = Clock.useUserScale()
    local userScale = p.userScale or ctxScale
    local fit = fitScale(p.unitsWidth, p.unitsHeight, userScale)
    local top = windowTop(userScale)
    local decorX = DECOR_HALF - decorOut(p.unitsWidth, fit) -- decor centre inside the side edge

    -- header: badge icon, title and subtitle all seated on the header plate's centre line
    local hdrY = P.header.cy * K
    local iconBox = W.titleIconBox
    local iconC = Vector2.new(P.header.boltL * K, hdrY)
    local titleX = iconC.X + iconBox / 2 + W.titleGap
    local titleRole = T.TextRole.windowTitle
    local titleW = Util.textWidth(p.title, titleRole.size, T.FontEnum.title) + titleRole.stroke * 2
    local subX = titleX + titleW + W.titleGap * 2
    local subMax = P.header.boltR * K - T.Space.m - subX -- stop before the right header bolt
    local subText = p.subtitle or ""
    -- measured: one line at 20 or 16, else 16 on two lines (never over the header bolt)
    local subSize, subLines =
        Util.fitLines(subText, { T.Text.body, T.Text.small }, T.FontEnum.body, subMax, 2)
    local subH = subSize * subLines + T.Space.xs
    local closeC = Vector2.new(P.close.x * K, P.close.y * K) -- on the frame's top-right corner
    local decor = p.decor or { "icon_cash", "icon_bone" }

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 20,
    }, {
        Dim = e("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = T.Color.dim,
            BackgroundTransparency = dim:map(function(v: number)
                return 1 - (1 - M.dimTransparency) * v
            end),
            Active = not closing,
            Position = UDim2.fromOffset(-W.bleed, -W.bleed),
            Size = UDim2.new(1, W.bleed * 2, 1, W.bleed * 2),
            ZIndex = 1,
            [React.Event.Activated] = function()
                if p.onClose and not closing then
                    p.onClose()
                end
            end,
        }, {
            V = e("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.5, 0.35),
                    NumberSequenceKeypoint.new(1, 0),
                }),
            }),
        }),
        Window = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = rise:map(function(y: number)
                return UDim2.new(0.5, 0, 0, top + y)
            end),
            Size = UDim2.fromOffset(WIN_W, WIN_H),
            ZIndex = 2,
        }, {
            Scale = e("UIScale", {
                Scale = scale:map(function(v: number)
                    return v * fit
                end),
            }),
            DecorL = e(Icon, {
                image = decor[1],
                size = W.decorSize,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(decorX, WIN_H - W.decorInsetY),
                Rotation = -W.decorTilt,
                ZIndex = 1,
            }),
            DecorR = e(Icon, {
                image = decor[2],
                size = W.decorSize,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(WIN_W - decorX, WIN_H - W.decorInsetY),
                Rotation = W.decorTilt,
                ZIndex = 1,
            }),
            Frame = e(PanelArt),
            TitleRays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(iconC.X, iconC.Y),
                Size = UDim2.fromOffset(iconBox * 1.6, iconBox * 1.6),
                ImageColor3 = Color3.fromRGB(255, 220, 90),
                ImageTransparency = 0.3,
                Rotation = Motion.spin(clock, 12),
                ZIndex = 3,
            }, {
                S = e("UIScale", { Scale = iconPop }),
            }),
            TitleGlow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(iconC.X, iconC.Y),
                Size = UDim2.fromOffset(iconBox * 1.2, iconBox * 1.2),
                ImageColor3 = Color3.fromRGB(255, 236, 150),
                ImageTransparency = 0.15,
                ZIndex = 4,
            }),
            TitleIcon = e("Frame", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(iconC.X, iconC.Y),
                Size = UDim2.fromOffset(iconBox, iconBox),
                Rotation = iconSpin,
                ZIndex = 5,
            }, {
                S = e("UIScale", { Scale = iconPop }),
                I = e(Icon, {
                    image = p.icon,
                    size = iconBox,
                    fill = true,
                    ZIndex = 5,
                }),
            }),
            Title = e(StrokeText, {
                text = p.title,
                role = "windowTitle",
                optical = true,
                gradient = p.titleGradient or T.Grad.gold,
                alignX = Enum.TextXAlignment.Left,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromOffset(titleX, hdrY),
                Size = UDim2.fromOffset(titleW, titleRole.size + T.Space.xs),
                Rotation = -2,
                ZIndex = 6,
                scale = stamp,
            }),
            Subtitle = subText ~= "" and e(StrokeText, {
                text = subText,
                role = "subtitle",
                size = subSize,
                stroke = if subSize < T.Text.body then T.TextRole.blurb.stroke else nil,
                font = T.Font.body,
                wrapped = subLines > 1,
                lineHeight = if subLines > 1 then 0.95 else nil,
                alignX = Enum.TextXAlignment.Left,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromOffset(subX, hdrY + T.Space.xxs),
                Size = UDim2.fromOffset(subMax, subH),
                ZIndex = 6,
            }) or nil,
            Close = p.onClose and e(
                "ImageButton",
                Util.merge(Images.props("icon_close"), closePress.events, {
                    BackgroundTransparency = 1,
                    ImageTransparency = 1,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = closePress.lift:map(function(y: number)
                        return UDim2.fromOffset(closeC.X, closeC.Y + y)
                    end),
                    Size = UDim2.fromOffset(W.closeSize, W.closeSize),
                    Rotation = if closePress.hover then 8 else 0,
                    ZIndex = 40,
                }),
                {
                    S = e("UIScale", { Scale = closePress.scale }),
                    X = e(Icon, {
                        image = "icon_close",
                        size = W.closeSize,
                        fill = true,
                        ZIndex = 2,
                    }),
                }
            ) or nil,
            Content = e("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 10,
            }, p.children),
            Sp1 = sparkle(clock, WIN_W * 0.5, -T.Space.xxs, 26, 0),
            Sp2 = sparkle(clock, -T.Space.xxs, WIN_H * 0.45, 22, 1.7),
            Sp3 = sparkle(clock, WIN_W + T.Space.xxs, WIN_H * 0.45, 22, 3.1),
        }),
    })
end

return {
    Component = WindowFrame,
    WELL = WELL,
    WIN_W = WIN_W,
    WIN_H = WIN_H,
    fitScale = fitScale,
    windowTop = windowTop,
}
