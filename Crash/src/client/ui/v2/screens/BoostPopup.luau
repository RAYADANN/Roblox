--!strict
-- x2 Cash popup (monetization-v1 §3.2 + contracts §29), opened by the HUD x2 CASH button.
-- A compact panel on the right (where the button was), not the full shop:
--   header : painted x2 icon breaking out, "x2 CASH", status (live countdown when active,
--            "x4 WITH YOUR PASS" when the 2x Cash pass is owned)
--   rows   : 15 MIN = 3 R$ (main action, shines) / 60 MIN = 149 R$ ("time stacks")
--   footer : FOREVER: 2x Cash pass 299 R$ (or OWNED)
-- Motion: grows out of the button's corner (anchor right-centre): 0.62 -> 1.035 -> 1 with
-- the window dim (no blur: it is a popup), rows stagger in, close = ease-in shrink.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Parent.components.Icon)
local Images = require(script.Parent.Parent.Images)
local Img = require(script.Parent.Parent.components.Img)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    endsAt: number?, -- state.shop.x2EndsAt
    passOwned: boolean?,
    mult: number?, -- state.shop.boostMult (shown as "x4 NOW" etc. when > 2)
    catalog: { any }, -- state.shopCatalog (rows only for enabled items)
    onBuy: (key: string) -> (),
    onClose: () -> (),
}

local function fmtTime(sec: number): string
    sec = math.max(0, math.floor(sec))
    local h = sec // 3600
    local m = (sec % 3600) // 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, sec % 60)
    end
    return string.format("%d:%02d", m, sec % 60)
end

local function Row(p: {
    y: number,
    w: number,
    big: string,
    sub: string,
    price: number,
    main: boolean,
    delay: number,
    owned: boolean?,
    soon: boolean?,
    onBuy: () -> (),
})
    local P = T.Popup
    local appear = Motion.useAppear(p.delay)
    local h = P.rowH - T.Space.xs
    local btnW = 128
    return e("Frame", {
        BackgroundColor3 = T.Color.pill,
        BackgroundTransparency = 0.15,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(P.pad + p.w / 2, p.y + h / 2),
        Size = UDim2.fromOffset(p.w, h),
        ZIndex = 4,
    }, {
        Sc = e("UIScale", { Scale = appear }),
        C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        Big = e(StrokeText, {
            text = p.big,
            role = "featureName",
            gradient = if p.main then T.Grad.cash else T.Grad.white,
            optical = true,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, T.Space.xs),
            Size = UDim2.fromOffset(p.w - btnW - T.Space.l, T.Text.h1),
            ZIndex = 5,
        }),
        Sub = e(StrokeText, {
            text = p.sub,
            role = "blurb",
            font = T.Font.body,
            gradient = { Color3.fromRGB(200, 210, 255), Color3.fromRGB(170, 180, 230) },
            alignX = Enum.TextXAlignment.Left,
            -- below the big label's depth copy (B11: no overlap with "FOREVER" / "15 MIN")
            Position = UDim2.fromOffset(
                T.Space.s,
                T.Space.xs + T.Text.h1 + T.TextRole.featureName.depth + T.Space.xxs
            ),
            Size = UDim2.fromOffset(p.w - btnW - T.Space.l, T.Text.small + 4),
            ZIndex = 5,
        }),
        Buy = if p.owned
            then e(Pill.Component, {
                text = "OWNED",
                role = "price",
                colors = { Color3.fromRGB(150, 255, 90), T.Color.greenDark },
                width = btnW - T.Space.s,
                height = 36,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(p.w - T.Space.s - btnW / 2, h / 2),
                ZIndex = 6,
            })
            else e(BuyButton.Component, {
                art = "btn_yellow",
                icon = if p.soon then nil else "icon_robux",
                text = if p.soon then "SOON" else tostring(p.price),
                disabled = p.soon,
                width = btnW,
                faceCenter = Vector2.new(p.w - T.Space.s - btnW / 2, h / 2),
                shine = p.main and not p.soon,
                ZIndex = 6,
                onClick = p.onBuy,
            }),
    })
end

return function(p: Props)
    local P = T.Popup
    local M = T.Motion
    local clock = Clock.use()
    local closing = Motion.useClosing()
    local scale, scaleAnim = Motion.useValue(M.openFrom)
    local dim, dimAnim = Motion.useValue(0)
    local iconPop = Motion.useAppear(0.06, M.seq.reveal)
    local closePress = Motion.usePress({ onClick = p.onClose, hoverScale = 1.12 })
    React.useEffect(function()
        if closing then
            scaleAnim.play(M.seq.close)
            dimAnim.to(0, M.dur.close, "inQuad")
        else
            scaleAnim.play(M.seq.open)
            dimAnim.to(1, M.dur.dim, "outQuad")
        end
    end, { closing })

    local now = workspace:GetServerTimeNow()
    local active = p.endsAt ~= nil and p.endsAt > now
    local byKey = Catalog.index(p.catalog)
    local rowDefs = {}
    for _, d in
        {
            { "Boost2xCash15", "15 MIN", "Time stacks, ticks in game" },
            { "Boost2xCash60", "60 MIN", "Best for long sessions" },
            { "Pass2xCash", "FOREVER", "2x Cash game pass" },
        }
    do
        local it = byKey[d[1]]
        if it and it.enabled then
            table.insert(rowDefs, { item = it, big = d[2], sub = d[3] })
        end
    end
    local w = P.w
    local rowW = w - P.pad * 2
    local statusY = P.headerH + T.Space.xs
    local rowsTop = statusY + T.Text.body + T.Space.s
    local h = rowsTop + P.rowH * math.max(1, #rowDefs) + T.Space.xs
    local status: any = if active
        then clock:map(function()
            return "ACTIVE " .. fmtTime((p.endsAt :: number) - workspace:GetServerTimeNow())
        end)
        elseif p.passOwned then "x4 WITH YOUR PASS!"
        else "DOUBLE ALL CASH!"

    local rows: { [string]: any } = {}
    for i, d in rowDefs do
        local it = d.item
        rows[it.key] = e(Row, {
            y = rowsTop + P.rowH * (i - 1),
            w = rowW,
            big = d.big,
            sub = d.sub,
            price = it.robux,
            main = i == 1,
            soon = it.configured == false,
            owned = it.key == "Pass2xCash" and p.passOwned == true,
            delay = M.childDelay + (i - 1) * M.stagger,
            onBuy = function()
                p.onBuy(it.key)
            end,
        })
    end

    return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, {
        Dim = e("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = T.Color.dim,
            BackgroundTransparency = dim:map(function(v: number)
                return 1 - 0.35 * v
            end),
            Position = UDim2.fromOffset(-T.Window.bleed, -T.Window.bleed),
            Size = UDim2.new(1, T.Window.bleed * 2, 1, T.Window.bleed * 2),
            Active = not closing,
            ZIndex = 1,
            [React.Event.Activated] = function()
                if not closing then
                    p.onClose()
                end
            end,
        }),
        Panel = e("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -T.Hud.margin, 0.5, T.Hud.centerOffsetY),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = T.Color.white,
            ZIndex = 2,
        }, {
            Sc = e("UIScale", { Scale = scale }),
            C = e("UICorner", { CornerRadius = UDim.new(0, P.radius) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.card,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e(
                "UIGradient",
                { Color = ColorSequence.new(T.Color.plateTop, T.Color.plateBottom), Rotation = 90 }
            ),
            Rim = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(4, 4),
                Size = UDim2.new(1, -8, 1, -8),
                ZIndex = 2,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, P.radius - 4) }),
                S = e("UIStroke", { Thickness = 2, Color = T.Color.plateRim, Transparency = 0.3 }),
            }),
            Header = e("Frame", {
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, 0, 0, P.headerH),
                BackgroundColor3 = T.Color.white,
                ZIndex = 3,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, P.radius) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.card,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", {
                    Color = ColorSequence.new(Color3.fromRGB(150, 255, 90), T.Color.greenDark),
                    Rotation = 90,
                }),
                Shine = e("Frame", {
                    BackgroundColor3 = T.Color.white,
                    BackgroundTransparency = 0,
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 2,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, P.radius) }),
                    G = e("UIGradient", {
                        Rotation = 20,
                        Transparency = T.Motion.shineSeq,
                        Offset = Motion.shine(clock, nil, 0.6),
                    }),
                }),
                Title = e(StrokeText, {
                    text = "x2 CASH",
                    role = "featureName",
                    optical = true,
                    alignX = Enum.TextXAlignment.Left,
                    Position = UDim2.fromOffset(96, 0),
                    Size = UDim2.new(0, 140, 1, 0),
                    ZIndex = 4,
                }),
            }),
            Rays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(48, P.headerH / 2 - 6),
                Size = UDim2.fromOffset(150, 150),
                ImageColor3 = Color3.fromRGB(200, 255, 120),
                ImageTransparency = 0.35,
                Rotation = Motion.spin(clock, 20),
                ZIndex = 2,
            }, { S = e("UIScale", { Scale = iconPop }) }),
            Icon = e(Icon, {
                image = "icon_x2cash",
                size = 96,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(48, P.headerH / 2 - 10),
                Rotation = -10,
                ZIndex = 6,
            }),
            Close = e(
                "ImageButton",
                Util.merge(Images.props("icon_close"), closePress.events, {
                    BackgroundTransparency = 1,
                    ImageTransparency = 1,
                    -- on the panel's top-right corner, inside the screen gutter (B15)
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(1, -T.Space.s, 0, T.Space.xxs),
                    Size = UDim2.fromOffset(T.Hit, T.Hit),
                    ZIndex = 8,
                }),
                {
                    S = e("UIScale", { Scale = closePress.scale }),
                    X = e(Icon, { image = "icon_close", size = T.Hit, fill = true, ZIndex = 9 }),
                }
            ),
            Status = e(StrokeText, {
                text = status,
                role = "subtitle",
                gradient = T.Grad.gold,
                optical = true,
                Position = UDim2.fromOffset(0, statusY),
                Size = UDim2.new(1, 0, 0, T.Text.body + 6),
                ZIndex = 4,
            }),
            Rows = e(React.Fragment, nil, rows),
        }),
    })
end
