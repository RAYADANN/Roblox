--!strict
-- Case Shop card: rarity sunburst art, rotating light rays + glow behind a live 3D case that
-- breaks out of the top edge, rarity tag on the top-left corner and LUCKY pill (measured
-- width) on the top-right corner, outlined name, "UNLOCKS <ZONE>" line, painted buy button
-- overlapping the bottom edge. Nothing covers the case: the odds (own / +1 / +2) open as a
-- panel on hover (PC) or a tap on the card (touch); the wide Golden Trophy card keeps its
-- mutation odds visible (paid random item).
-- Motion: staggered pop-in (0 -> 1.08 -> 1) with a -6 deg counter-rotation landing, hover
-- = scale 1.05 + tilt + brighter rays + faster spin (outBackSoft 0.16 s).
-- States: affordable (green), can't afford (red), Robux (yellow), rebirth-locked
-- (dimmed case + rarity-coloured lock + "REBIRTH N" red button -> opens Rebirth),
-- focused (pulsing gold ring + hover pose) when opened from "Need a <RARITY> ride".
--
-- Fixed geometry (Tokens.Card / Tokens.CardInfo), identical for every card, bottom-up:
--   button    : face centre at (centre, h - buttonDrop)
--   odds row  : oddsH tall, bottom = button stud tops - nameGap
--   unlock    : unlockH tall, above the odds row
--   name      : nameH tall, above the unlock line
--   model box : top = -modelBreakOut, bottom = unlock line top (the case foot sits behind the name)
-- Wide (featured) card: model box in the left half, text column in the right half
-- (title auto-fits, blurb, unlock line, mutation odds, button centred on the column).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.BuyButton)
local CaseModelView = require(script.Parent.CaseModelView)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Img = require(script.Parent.Img)
local Lock = require(script.Parent.Lock)
local LuckyBar = require(script.Parent.LuckyBar)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Chip = { text: string, colors: { Color3 }?, rainbow: boolean? }

export type CaseData = {
    id: string,
    name: string,
    rarity: string,
    price: number,
    robux: boolean?,
    model: string,
    blurb: string?,
    light: string?, -- Tokens.Light3D preset (dark models: "bright")
    unlockZone: number?,
    unlockName: string?,
    chips: { Chip }?, -- odds row
    chipLabels: { string }?, -- rarity label per chip (odds panel)
    luckyN: number?,
    luckyProgress: number?,
    rebirthRequired: number?,
}

export type Props = {
    data: CaseData,
    index: number,
    width: number,
    height: number,
    wide: boolean?,
    affordable: boolean,
    locked: boolean?,
    focused: boolean?,
    forceHover: boolean?,
    appearDelay: number,
    LayoutOrder: number?,
    onBuy: (() -> ())?,
    onLocked: (() -> ())?,
}

local function sparkle(clock: any, x: number, y: number, s: number, ph: number, z: number)
    return e(Img, {
        image = "fx_sparkle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x, y),
        Size = Motion.twinkle(clock, 2.4, ph):map(function(k: number)
            return UDim2.fromOffset(s * k, s * k)
        end),
        Rotation = Motion.spin(clock, 60, ph * 30),
        ZIndex = z,
    })
end

-- "UNLOCKS" + zone name (zone colour) as one centred, measured group.
local function unlockLine(p: {
    zone: number,
    name: string,
    x: number,
    y: number,
    w: number,
    h: number,
    z: number,
})
    local role = T.TextRole.tag
    local verb = if p.zone <= 1 then "REACHES" else "UNLOCKS"
    local gap = T.Space.xs -- explicit gap: TextService drops trailing spaces
    local zoneText = string.upper(p.name)
    local f = T.FontEnum.title
    local w1 = Util.textWidth(verb, role.size, f)
    local w2 = Util.textWidth(zoneText, role.size, f) + role.stroke * 2
    local x0 = p.x + (p.w - w1 - gap - w2) / 2
    local zc = T.ZoneColor[p.zone] or T.Color.white
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = p.z,
    }, {
        Verb = e(StrokeText, {
            text = verb,
            role = "tag",
            optical = true,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(x0, p.y),
            Size = UDim2.fromOffset(w1 + role.stroke * 2, p.h),
            ZIndex = p.z,
        }),
        Zone = e(StrokeText, {
            text = zoneText,
            role = "tag",
            optical = true,
            gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.45), zc },
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(x0 + w1 + gap, p.y),
            Size = UDim2.fromOffset(w2, p.h),
            ZIndex = p.z,
        }),
    })
end

-- Row of equal-width chips centred in [x, x + w].
local function chipRow(
    chips: { Chip },
    x: number,
    y: number,
    w: number,
    h: number,
    z: number,
    maxChipW: number?
)
    local CI = T.CardInfo
    local n = #chips
    if n == 0 then
        return nil
    end
    local cw = math.floor((w - CI.chipGap * (n - 1)) / n)
    if maxChipW then
        cw = math.min(cw, maxChipW)
    end
    local total = cw * n + CI.chipGap * (n - 1)
    local x0 = x + (w - total) / 2
    local kids = {}
    for i, c in chips do
        kids["C" .. i] = e(Pill.Component, {
            text = c.text,
            colors = c.colors or { T.Color.white, T.Color.white },
            rainbow = c.rainbow,
            width = cw,
            height = h,
            Position = UDim2.fromOffset(x0 + (i - 1) * (cw + CI.chipGap), y),
            ZIndex = z,
        })
    end
    return e(
        "Frame",
        { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z },
        kids
    )
end

-- Odds panel (hover / tap): dark plate over the card face between the corner tags and the
-- buy button, one row per rarity (label in the rarity colour, % right-aligned), centred.
-- Pops in with the standard pop.
local function OddsPanel(p: {
    chips: { Chip },
    labels: { string },
    width: number,
    x: number,
    top: number,
    bottom: number,
    z: number,
})
    local rowH = T.Text.small + T.Space.xxs
    local h = p.bottom - p.top
    local rowsH = #p.chips * rowH
    local y0 = (h - rowsH) / 2
    local pop = Motion.useAppear(0, T.Motion.seq.popIn)
    local rows = {}
    for i, c in p.chips do
        local cols = c.colors or { T.Color.white, T.Color.white }
        rows["R" .. i] = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(T.Space.s, y0 + (i - 1) * rowH),
            Size = UDim2.new(1, -T.Space.m - T.Space.xs, 0, rowH),
            ZIndex = p.z + 1,
        }, {
            L = e(StrokeText, {
                text = p.labels[i] or "",
                role = "tag",
                optical = true,
                gradient = { cols[1]:Lerp(Color3.new(1, 1, 1), 0.35), cols[1] },
                alignX = Enum.TextXAlignment.Left,
                ZIndex = p.z + 1,
            }),
            V = e(StrokeText, {
                text = c.text,
                role = "tag",
                optical = true,
                alignX = Enum.TextXAlignment.Right,
                ZIndex = p.z + 1,
            }),
        })
    end
    return e(
        "Frame",
        {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(p.x + p.width / 2, p.top),
            Size = UDim2.fromOffset(p.width, h),
            BackgroundColor3 = T.Color.pill,
            BackgroundTransparency = 0, -- fully opaque: nothing ghosts through (B10)
            ZIndex = p.z,
        },
        Util.merge(rows, {
            Sc = e("UIScale", { Scale = pop }),
            C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
        })
    )
end

return function(p: Props)
    local C = T.Card
    local CI = T.CardInfo
    local clock = Clock.use()
    local r = T.Rarity[p.data.rarity] or T.Rarity.Common
    local w, h = p.width, p.height
    local wide = p.wide == true
    local locked = p.locked == true
    local M = T.Motion
    local appear = Motion.useAppear(p.appearDelay)
    local tilt, tiltAnim = Motion.useValue(-6) -- cards land with a small counter-rotation
    local hoverS, hoverAnim = Motion.useValue(0)
    local hover, setHover = React.useState(false)
    local tapOdds, setTapOdds = React.useState(false)
    local isHover = hover or p.forceHover == true or p.focused == true
    -- odds for cash cases: on hover (PC) or tap on the card (touch); Golden Trophy shows them
    local showOdds = (hover or tapOdds or p.forceHover == true) and not wide and not locked

    React.useEffect(function()
        tiltAnim.to(0, M.dur.pop + 0.06, "outBack", p.appearDelay)
    end, {})
    React.useEffect(function()
        if isHover then
            hoverAnim.to(1, M.dur.hover, "outBackSoft")
        else
            hoverAnim.to(0, M.dur.hoverOut, "outCubic")
        end
    end, { isHover })

    -- shared geometry (bottom-up)
    local faceY = h - C.buttonDrop
    local above = BuyButton.extents(C.buttonWidth)
    local studTop = faceY - above
    -- wide card: odds row above the button, unlock above it; normal card: unlock line right
    -- above the button and the odds as a chip column on the right edge (under LUCKY)
    local oddsTop = studTop - C.nameGap - CI.oddsH
    local unlockTop = if wide
        then oddsTop - CI.rowGap - CI.unlockH
        else studTop - C.nameGap - CI.unlockH
    local nameTop = unlockTop - C.nameH
    local boxTop = -C.modelBreakOut
    local modelSize, modelW, modelX, textX, textW
    if wide then
        local colW = w / 2
        modelSize = h - C.pad + C.modelBreakOut -- left half: down to the inner padding
        modelW = colW - C.pad
        modelX = colW / 2 + C.pad / 2
        textX = colW + C.pad / 2
        textW = colW - C.pad * 1.5
    else
        modelSize = math.floor(nameTop + C.nameH * 0.7) - boxTop -- the case stands on the name line
        modelW = w - C.pad * 2 -- full width: nothing sits on the model any more
        modelX = w / 2
        textX = 0
        textW = w
    end
    local modelCY = boxTop + modelSize / 2
    local btnX = if wide then textX + textW / 2 else w / 2

    local priceText = if p.data.robux
        then Util.commas(p.data.price)
        else "$" .. Data.short(p.data.price)
    local art = if p.data.robux
        then "btn_yellow"
        elseif locked then "btn_red"
        elseif p.affordable then "btn_green"
        else "btn_red"
    local btnText = if locked
        then "REBIRTH " .. tostring(p.data.rebirthRequired or 1)
        else priceText
    local tagW = Util.textWidth(r.label, T.TextRole.tag.size, T.FontEnum.title) + T.Space.s - 4
    local luckyN0 = p.data.luckyN or 0
    local luckyText = "LUCKY "
        .. tostring(math.floor(math.clamp(p.data.luckyProgress or 0, 0, math.max(1, luckyN0))))
        .. "/"
        .. tostring(luckyN0)
    local luckyW = Util.textWidth(luckyText, T.TextRole.tag.size, T.FontEnum.title) + T.Space.s - 4

    -- featured text column
    local title = string.upper(p.data.name)
    local titleSize, titleLines = 0, 1
    if wide then
        -- one line (h2 or smaller): leaves room for the blurb + unlock + odds rows
        titleSize =
            Util.fitSize(title, { T.Text.h2, T.Text.body, T.Text.small }, T.FontEnum.title, textW)
    end
    local titleLine = 0.9
    local titleH = titleLines * math.ceil(titleSize * titleLine) + T.Space.xxs
    local titleTop = C.tagInsetY + C.tagH + T.Space.xxs -- just below the LUCKY pill on the corner
    local blurbTop = titleTop + titleH + T.Space.xxs

    local luckyN = p.data.luckyN or 0

    return e("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(w, h),
        LayoutOrder = p.LayoutOrder,
        ZIndex = if isHover then 2 else 1, -- the hovered card draws over its neighbours' tags
        [React.Event.MouseEnter] = function()
            setHover(true)
        end,
        [React.Event.MouseLeave] = function()
            setHover(false)
        end,
        [React.Event.Activated] = function()
            setTapOdds(not tapOdds)
        end,
    }, {
        Pop = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(1, 1),
            Rotation = React.joinBindings({ hoverS, tilt }):map(function(v: { number })
                return -1.5 * v[1] + v[2]
            end),
        }, {
            S = e("UIScale", {
                Scale = React.joinBindings({ appear, hoverS }):map(function(v: { number })
                    return math.max(0, v[1]) * (1 + 0.05 * v[2])
                end),
            }),
            -- focus ring (opened from "Need a <RARITY> ride")
            Focus = p.focused
                    and e("Frame", {
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Size = UDim2.new(1, 12, 1, 12),
                        ZIndex = 0,
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, C.radius + 6) }),
                        S = e("UIStroke", {
                            Thickness = 6,
                            Color = Color3.fromRGB(255, 226, 80),
                            Transparency = Motion.heartbeat(clock, 1.4):map(function(k: number)
                                return 0.5 - (k - 1) * 8
                            end),
                        }),
                    })
                or nil,
            -- outer ink frame + rarity art
            Card = e("Frame", {
                BackgroundColor3 = r.dark,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 1,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, C.radius) }),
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
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 4) }),
                    -- backing: darker band behind the name, info rows and the text column
                    Shade = e("Frame", {
                        BackgroundColor3 = r.dark,
                        BorderSizePixel = 0,
                        AnchorPoint = Vector2.new(1, 1),
                        Position = UDim2.fromScale(1, 1),
                        Size = if wide
                            then UDim2.fromScale(0.55, 1)
                            else UDim2.new(1, 0, 1, -(unlockTop - T.Space.xxs)),
                        ZIndex = 2,
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 4) }),
                        G = e("UIGradient", {
                            Rotation = if wide then 0 else 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.35, 0.2),
                                NumberSequenceKeypoint.new(1, 0.05),
                            }),
                        }),
                    }),
                }),
                -- inner bevel highlight in the rarity light colour
                Bevel = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(5, 5),
                    Size = UDim2.new(1, -10, 1, -10),
                    ZIndex = 3,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 5) }),
                    S = e("UIStroke", { Thickness = 2.5, Color = r.light, Transparency = 0.25 }),
                }),
            }),
            Rays = not locked and e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(modelX, modelCY),
                Size = UDim2.fromOffset(modelSize * 1.3, modelSize * 1.3),
                ImageColor3 = T.Color.white,
                ImageTransparency = hoverS:map(function(v: number)
                    return 0.3 - 0.25 * v
                end),
                Rotation = Motion.spin(clock, 14, p.index * 20),
                ZIndex = 4,
            }) or nil,
            Glow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(modelX, modelCY),
                Size = UDim2.fromOffset(modelSize, modelSize),
                ImageColor3 = r.light,
                ImageTransparency = if locked then 0.6 else 0.1,
                ZIndex = 5,
            }),
            Model = e(CaseModelView, {
                caseId = p.data.id,
                phase = p.index * 0.9,
                fast = isHover and not locked,
                light = p.data.light,
                aspect = modelW / modelSize,
                dim = locked,
                AnchorPoint = Vector2.new(0.5, 0),
                Size = UDim2.fromOffset(modelW, modelSize),
                Position = UDim2.fromOffset(modelX, boxTop), -- spins in place (no float)
                ZIndex = 6,
            }),
            Sp1 = if p.index >= 4 and not locked
                then sparkle(clock, modelX - modelSize * 0.5, modelCY, 20, p.index, 7)
                else nil,
            Sp2 = if p.index >= 4 and not locked
                then sparkle(
                    clock,
                    modelX + modelSize * 0.5,
                    modelCY - modelSize * 0.25,
                    16,
                    p.index + 2.1,
                    7
                )
                else nil,
            Sp3 = if p.index >= 5 and not locked
                then sparkle(
                    clock,
                    modelX + modelSize * 0.42,
                    modelCY + modelSize * 0.22,
                    12,
                    p.index + 4.2,
                    7
                )
                else nil,
            -- rebirth lock: rarity-coloured padlock on the case (the button says "REBIRTH N")
            Lock = locked and e(Lock, {
                size = 56,
                color = r.main,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(modelX, modelCY + 6),
                Rotation = Motion.wiggle(clock, M.wigglePeriod, p.index),
                ZIndex = 8,
            }) or nil,
            -- rarity tag on the top-left corner
            Tag = e("Frame", {
                Position = UDim2.fromOffset(C.tagInsetX, C.tagInsetY),
                Size = UDim2.fromOffset(tagW, C.tagH),
                BackgroundColor3 = T.Color.white,
                ZIndex = 9,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", { Color = ColorSequence.new(r.main, r.dark), Rotation = 90 }),
                L = e(
                    StrokeText,
                    { text = r.label, role = "tag", Position = UDim2.fromOffset(0, 1) }
                ),
            }),
            -- LUCKY bar on the top-right corner (mirror of the tag)
            Lucky = (luckyN > 0 and not locked) and e(LuckyBar, {
                progress = p.data.luckyProgress or 0,
                n = luckyN,
                width = luckyW,
                height = C.tagH,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -C.tagInsetX, 0, C.tagInsetY),
                ZIndex = 9,
            }) or nil,
            Name = if wide
                then e(StrokeText, {
                    text = title,
                    size = titleSize,
                    stroke = T.TextRole.featureName.stroke,
                    depth = T.TextRole.featureName.depth,
                    wrapped = titleLines > 1,
                    lineHeight = titleLine,
                    gradient = T.Grad.gold,
                    alignX = Enum.TextXAlignment.Center,
                    Position = UDim2.fromOffset(textX, titleTop),
                    Size = UDim2.fromOffset(textW, titleH),
                    ZIndex = 9,
                })
                else e(StrokeText, {
                    text = title,
                    role = "cardName",
                    Visible = not showOdds,
                    Position = UDim2.fromOffset(textX + C.pad / 2, nameTop),
                    Size = UDim2.fromOffset(textW - C.pad, C.nameH),
                    ZIndex = 9,
                }),
            Blurb = (wide and p.data.blurb) and e(StrokeText, {
                text = p.data.blurb,
                role = "blurb",
                font = T.Font.body,
                wrapped = true,
                gradient = { r.light, r.light },
                alignY = Enum.TextYAlignment.Top,
                Position = UDim2.fromOffset(textX + textW * 0.08, blurbTop),
                Size = UDim2.fromOffset(textW * 0.84, unlockTop - blurbTop),
                ZIndex = 9,
            }) or nil,
            Unlock = (p.data.unlockZone and not (showOdds and not wide)) and unlockLine({
                zone = p.data.unlockZone,
                name = p.data.unlockName or "",
                x = textX,
                y = unlockTop,
                w = textW,
                h = CI.unlockH,
                z = 9,
            }) or nil,
            Odds = p.data.chips
                    and (
                        if wide
                            then chipRow(
                                p.data.chips,
                                textX + C.pad,
                                oddsTop,
                                textW - C.pad * 2,
                                CI.oddsH,
                                9,
                                64
                            )
                            else (
                                showOdds
                                    and e(OddsPanel, {
                                        chips = p.data.chips,
                                        labels = p.data.chipLabels or {},
                                        width = w - C.pad * 2,
                                        x = C.pad,
                                        -- opaque plate over the name / unlock lines only (they hide meanwhile),
                                        -- so the case model stays visible above it (B10)
                                        top = math.max(
                                            C.tagInsetY + C.tagH + T.Space.xxs,
                                            studTop
                                                - T.Space.xxs
                                                - (
                                                    #p.data.chips * (T.Text.small + T.Space.xxs)
                                                    + T.Space.s
                                                )
                                        ),
                                        bottom = studTop - T.Space.xxs,
                                        z = 11,
                                    })
                                or nil
                            )
                    )
                or nil,
            Buy = e(BuyButton.Component, {
                art = art,
                icon = if p.data.robux then "icon_robux" else nil, -- cash prices: text only
                text = btnText,
                width = C.buttonWidth,
                faceCenter = Vector2.new(btnX, faceY),
                shine = p.focused == true or (p.data.robux == true),
                shinePhase = p.index * 0.4,
                ZIndex = 10,
                onClick = function()
                    if locked then
                        if p.onLocked then
                            p.onLocked()
                        end
                    elseif p.onBuy then
                        p.onBuy()
                    end
                end,
            }),
        }),
    })
end
