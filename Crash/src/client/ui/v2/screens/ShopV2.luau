--!strict
-- Robux Shop (monetization-v1 §3.1 + contracts §29): WindowFrame "SHOP", ONE vertical page
-- with stacked sections Featured / Passes / Cash / Boosts / Style (ui-fixes 01.11, Daniil).
-- The tab row is a row of jump links: a tap smooth-scrolls to the section (outQuart 0.45 s)
-- and the tab of the section in view lights up while scrolling. Scroll affordance: a thick
-- styled scrollbar on a dark track, a soft fade over the bottom fold (the next section's
-- header peeks under it at rest) and a top fade once scrolled, so nothing is ever cut flat.
-- At rest Featured (hero + one card row) is fully visible; every button is whole.
-- Coin cases are sold in the Case Shop, never here.
--   Featured : Golden Trophy hero banner (live 3D case, mutation odds, LUCKY bar, x1/x3/x10
--              = 99/249/799 R$), then Starter Pack (wide, while available), 2x Cash pass,
--              x2 Cash 15 min (3 R$).
--   Passes   : 6 game passes, owned ones show OWNED.
--   Cash     : S/M/L/XL with the amount for THIS player (multiple of the next-gate case).
--   Boosts   : x2 Cash 15/60 min (time left when active), Server x2 Cash, 3 server events.
--   Style    : one section with every enabled cosmetic; while all are disabled (no VFX yet)
--              a single tidy "coming soon" card.
-- Data: everything sold comes from state.shopCatalog (enabled items only; name, text,
-- price, badge, configured) and state.shop (passes, cosmetics, equipped, x2EndsAt,
-- cashPacks, packs); v2/Catalog only adds icons / colours. Purchases: onBuy(key) ->
-- actions.buy(key). Items whose product id is not set yet (configured = false) show a
-- disabled SOON button (the server answers notice.product_not_configured).
-- Motion: window per WindowFrame; cards stagger in once (35 ms, capped); active tab lifts and
-- grows (outBackSoft); hero buttons shine in turn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local CaseModelView = require(script.Parent.Parent.components.CaseModelView)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Icon = require(script.Parent.Parent.components.Icon)
local Img = require(script.Parent.Parent.components.Img)
local LuckyBar = require(script.Parent.Parent.components.LuckyBar)
local Motion = require(script.Parent.Parent.Motion)
local PanelPieces = require(script.Parent.Parent.PanelPieces)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local ShopCard = require(script.Parent.Parent.components.ShopCard)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Tabs = require(script.Parent.Parent.components.Tabs)
local Util = require(script.Parent.Parent.Util)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    tab: string?,
    unitsWidth: number,
    unitsHeight: number,
    catalog: { any }, -- state.shopCatalog
    shop: any, -- state.shop (ShopState)
    goldenOdds: { [string]: number }?, -- mutation odds of Golden Trophy
    goldenLucky: number?,
    goldenLuckyN: number?,
    onBuy: (key: string) -> (),
    onEquip: (key: string) -> (),
    onClose: () -> (),
}

local S = T.Shop
local WELL = WindowFrame.WELL
local EDGE = T.Space.xs -- room left of the cards (ribbons / hover growth poke out by 8)
-- content width: the well minus padding and the scrollbar lane
local CW = WELL.w - S.pad * 2 - S.scrollBar - T.Space.xxs
local CARD_W = math.floor((CW - S.gap * (S.cols - 1)) / S.cols)
local TAB_Y = WELL.t + T.Space.xxs
local VIEW_TOP = TAB_Y + S.tabH + T.Space.xxs
local VIEW_H = WELL.b - T.Space.xxs - VIEW_TOP
local VIEW_X = WELL.l + S.pad - EDGE
local VIEW_W = EDGE + CW + EDGE + S.scrollBar
local PAD_TOP = S.padTop -- room for the trophy / icons that break out of the first row
local MAX_DELAY = 0.45 -- stagger cap: cards far below the fold do not wait seconds

-- Section order on the page (tab ids = Catalog.Tabs ids).
local SECTIONS = { "Featured", "Passes", "Cash", "Boosts", "Cosmetics" }

local function fmtTime(sec: number): string
    sec = math.max(0, math.floor(sec))
    local h = sec // 3600
    local m = (sec % 3600) // 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, sec % 60)
    end
    return string.format("%d:%02d", m, sec % 60)
end

local function priceOf(item: any): number
    return item.robux or 0
end

-- Grid of ShopCards starting at y (content units). Returns the bottom y.
local function grid(
    p: Props,
    items: { any },
    y: number,
    kids: { [string]: any },
    delay0: number
): number
    local now = workspace:GetServerTimeNow()
    local shop = p.shop or {}
    for i, item in items do
        local col = (i - 1) % S.cols
        local row = (i - 1) // S.cols
        local owned = if item.kind == "pass"
            then (shop.passes or {})[item.key] == true
            elseif item.kind == "cosmetic" then (shop.cosmetics or {})[item.key] == true
            else false
        local equipped = item.category ~= nil and (shop.equipped or {})[item.category] == item.key
        local cash = (shop.cashPacks or {})[item.key]
        local note = nil
        if item.key == "Boost2xCash15" and (shop.x2EndsAt or 0) > now then
            note = "ACTIVE " .. fmtTime(shop.x2EndsAt - now)
        elseif item.key == "ServerCash15" and (shop.serverX2EndsAt or 0) > now then
            note = "ACTIVE " .. fmtTime(shop.serverX2EndsAt - now)
        end
        kids[item.key] = e(ShopCard, {
            item = item,
            width = CARD_W,
            height = S.cardH,
            price = priceOf(item),
            owned = owned,
            equipped = equipped,
            amount = if cash then "$" .. Data.short(cash) else nil,
            note = note,
            index = i,
            appearDelay = math.min(MAX_DELAY, delay0 + (i - 1) * T.Motion.stagger),
            Position = UDim2.fromOffset(col * (CARD_W + S.gap), y + row * (S.cardH + S.rowGap)),
            ZIndex = 5,
            onBuy = function()
                p.onBuy(item.key)
            end,
            onEquip = if item.kind == "cosmetic"
                then function()
                    p.onEquip(item.key)
                end
                else nil,
        })
    end
    local rows = math.ceil(#items / S.cols)
    return y + rows * S.cardH + (rows - 1) * S.rowGap + S.rowGap
end

-- Golden Trophy hero banner (Featured).
local function Hero(p: Props & { y: number, delay: number })
    local clock = Clock.use()
    local appear = Motion.useAppear(p.delay)
    local r = T.Rarity.Exclusive
    local h = S.heroH
    local modelW = 172
    local buyW = S.heroBuyW -- 40 tall painted, T.Hit tall tap area
    local buyGap = T.Space.xs
    local buysW = buyW * 3 + buyGap * 2
    local textX = modelW + T.Space.s
    local textW = CW - textX - buysW - T.Space.s * 2
    local titleY = T.Space.s - T.Space.xxs
    local titleSize =
        Util.fitSize("GOLDEN TROPHY", { T.Text.h1, T.Text.h2 }, T.FontEnum.title, textW)
    local odds = p.goldenOdds or { Gold = 0.6, Neon = 0.3, Rainbow = 0.1 }
    local kids: { [string]: any } = {
        Sc = e("UIScale", { Scale = appear }),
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
            ZIndex = 1,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }),
            Shade = e("Frame", {
                BackgroundColor3 = r.dark,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(1, -modelW, 1, 0),
                ZIndex = 2,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }),
                G = e("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.2, 0.25),
                        NumberSequenceKeypoint.new(1, 0.1),
                    }),
                }),
            }),
        }),
        Bevel = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            ZIndex = 3,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 5) }),
            S = e("UIStroke", { Thickness = 2.5, Color = r.accent, Transparency = 0.2 }),
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(modelW / 2, h / 2),
            Size = UDim2.fromOffset(h, h), -- spinning box stays inside the canvas top (B12)
            ImageColor3 = Color3.fromRGB(255, 240, 160),
            ImageTransparency = 0.3,
            Rotation = Motion.spin(clock, 14),
            ZIndex = 4,
        }),
        Glow = e(Img, {
            image = "fx_glow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(modelW / 2, h / 2),
            Size = UDim2.fromOffset(h, h),
            ImageColor3 = r.accent,
            ImageTransparency = 0.1,
            ZIndex = 5,
        }),
        Model = e(CaseModelView, {
            caseId = "GoldenTrophy",
            phase = 0.4,
            aspect = modelW / (h + 10),
            AnchorPoint = Vector2.new(0.5, 0),
            Size = UDim2.fromOffset(modelW, h + 10),
            Position = UDim2.fromOffset(modelW / 2, -16),
            ZIndex = 6,
        }),
        Tag = e(Pill.Component, {
            text = "EXCLUSIVE",
            colors = { r.main, r.dark },
            Position = UDim2.fromOffset(-T.Space.xs, -T.Space.xs),
            ZIndex = 9,
        }),
        Title = e(StrokeText, {
            text = "GOLDEN TROPHY",
            role = "featureName",
            size = titleSize,
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(textX, titleY),
            Size = UDim2.fromOffset(textW, T.Text.h1 + T.Space.xs),
            ZIndex = 8,
        }),
        Lucky = e(LuckyBar, {
            progress = p.goldenLucky or 0,
            n = p.goldenLuckyN or 10,
            width = math.min(textW, 168),
            height = T.Card.tagH,
            Position = UDim2.fromOffset(textX, h - T.Space.xs - 2 - T.Card.tagH),
            ZIndex = 8,
        }),
    }
    -- mutation odds chips (always visible: paid random item)
    local cx = textX
    local oy = h - T.Space.xs - 2 - T.Card.tagH * 2 - T.Space.xs + 2
    for _, m in { "Gold", "Neon", "Rainbow" } do
        local mc = T.Mutation[m]
        local text = mc.label .. " " .. Data.pct(odds[m] or 0)
        local w = Pill.width(text, "tag", T.Space.xs)
        kids["Odd" .. m] = e(Pill.Component, {
            text = text,
            colors = mc.grad,
            rainbow = m == "Rainbow",
            padX = T.Space.xs,
            Position = UDim2.fromOffset(cx, oy),
            ZIndex = 8,
        })
        cx += w + T.Space.xs -- chips never touch (>= 5 even at 4:3)
    end
    -- x1 / x3 / x10 buy columns
    local bx0 = CW - T.Space.s - buysW
    local byKey = Catalog.index(p.catalog)
    local gts = {}
    for _, k in { "GoldenTrophy1", "GoldenTrophy3", "GoldenTrophy10" } do
        local it = byKey[k]
        if it and it.enabled then
            table.insert(gts, it)
        end
    end
    for i, item in gts do
        local look = Catalog.look(item)
        local soon = item.configured == false
        local x = bx0 + (i - 1) * (buyW + buyGap)
        local faceY = h - T.Space.m + 2
        kids["Count" .. i] = e(StrokeText, {
            text = look.big or "x1",
            role = "featureName",
            gradient = if i == 3 then T.Grad.gold else T.Grad.white,
            optical = true,
            Position = UDim2.fromOffset(x, titleY),
            Size = UDim2.fromOffset(buyW, T.Text.h1 + 4),
            Rotation = -4,
            ZIndex = 8,
        })
        kids["Sub" .. i] = e(StrokeText, {
            text = if item.key == "GoldenTrophy10"
                then "RAINBOW!"
                else (if item.key == "GoldenTrophy1" then "CASE" else "CASES"),
            role = "tag",
            gradient = if i == 3 then nil else { r.light, r.light },
            Position = UDim2.fromOffset(x, titleY + T.Text.h1 + 6),
            Size = UDim2.fromOffset(buyW, T.Text.small + 4),
            ZIndex = 8,
        })
        if item.badge and item.key ~= "GoldenTrophy10" then -- x10 says RAINBOW! under the count
            kids["Rib" .. i] = e(Pill.Component, {
                text = string.upper(item.badge),
                colors = { Color3.fromRGB(255, 92, 92), Color3.fromRGB(196, 20, 44) },
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromOffset(x + buyW + 4, -T.Space.xs),
                Rotation = 6,
                ZIndex = 9,
            })
        end
        kids["Buy" .. i] = e(BuyButton.Component, {
            art = "btn_yellow",
            icon = if soon then nil else "icon_robux",
            text = if soon then "SOON" else tostring(priceOf(item)),
            disabled = soon,
            width = buyW,
            faceCenter = Vector2.new(x + buyW / 2, faceY),
            shine = true,
            shinePhase = (i - 1) * 0.35, -- the three shine in turn
            ZIndex = 10,
            onClick = function()
                p.onBuy(item.key)
            end,
        })
    end
    return e("Frame", {
        BackgroundColor3 = r.dark,
        AnchorPoint = Vector2.new(0.5, 0.5), -- pop from the centre
        Position = UDim2.fromOffset(CW / 2, p.y + h / 2),
        Size = UDim2.fromOffset(CW, h),
        ZIndex = 5,
    }, kids)
end

-- Starter Pack: wide card (2 columns) with the 48 h timer.
local function StarterCard(p: Props & { y: number, delay: number, item: any, endsAt: number })
    local clock = Clock.use()
    local appear = Motion.useAppear(p.delay)
    local item = p.item
    local soon = item.configured == false
    local r = T.Rarity[T.ShopColor[Catalog.look(item).color] or "Uncommon"]
    local w = CARD_W * 2 + S.gap
    local h = S.cardH
    local iconW = 150
    local tx = iconW + T.Space.xs
    local tw = w - tx - T.Space.s
    local faceY = h - T.Card.buttonDrop
    return e("Frame", {
        BackgroundColor3 = r.dark,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(w / 2, p.y + h / 2),
        Size = UDim2.fromOffset(w, h),
        ZIndex = 5,
    }, {
        Sc = e("UIScale", { Scale = appear }),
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
            ZIndex = 1,
        }, { C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }) }),
        Bevel = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            ZIndex = 3,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 5) }),
            S = e("UIStroke", { Thickness = 2.5, Color = r.light, Transparency = 0.25 }),
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(iconW / 2 + 8, h / 2 - 6),
            Size = UDim2.fromOffset(150, 150),
            ImageColor3 = T.Color.white,
            ImageTransparency = 0.35,
            Rotation = Motion.spin(clock, 14),
            ZIndex = 4,
        }),
        Icon = e(Icon, {
            image = "icon_cases",
            size = 124,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(iconW / 2 + 8, h / 2 - 10),
            Rotation = -8,
            ZIndex = 5,
        }),
        Cash = e(Icon, {
            image = "icon_x2cash",
            size = 64,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(iconW - 4, h - 52),
            Rotation = 10,
            ZIndex = 6,
        }),
        Ribbon = e(Pill.Component, {
            text = string.upper(item.badge or "ONLY ONCE"),
            colors = { Color3.fromRGB(255, 92, 92), Color3.fromRGB(196, 20, 44) },
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromOffset(w + T.Space.xs, -T.Space.xs),
            Rotation = 6,
            ZIndex = 9,
        }),
        Title = e(StrokeText, {
            text = string.upper(item.name),
            role = "featureName",
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(tx, T.Space.s),
            Size = UDim2.fromOffset(tw, T.Text.h1 + T.Space.xs),
            ZIndex = 8,
        }),
        Desc = e(StrokeText, {
            text = item.description,
            role = "blurb",
            font = T.Font.body,
            wrapped = true,
            gradient = { r.light, r.light },
            alignX = Enum.TextXAlignment.Left,
            alignY = Enum.TextYAlignment.Top,
            Position = UDim2.fromOffset(tx, T.Space.s + T.Text.h1 + T.Space.xs),
            Size = UDim2.fromOffset(tw, T.Text.small * 2 + 6),
            ZIndex = 8,
        }),
        Timer = e(StrokeText, {
            text = clock:map(function()
                return "ENDS IN " .. fmtTime(p.endsAt - workspace:GetServerTimeNow())
            end),
            role = "tag",
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(
                tx,
                T.Space.s + T.Text.h1 + T.Space.xs + T.Text.small * 2 + 10
            ),
            Size = UDim2.fromOffset(tw, T.Text.small + 4),
            ZIndex = 8,
        }),
        Buy = e(BuyButton.Component, {
            art = "btn_yellow",
            icon = if soon then nil else "icon_robux",
            text = if soon then "SOON" else tostring(priceOf(item)),
            disabled = soon,
            width = S.buttonW,
            faceCenter = Vector2.new(tx + tw / 2, faceY),
            shine = true,
            ZIndex = 10,
            onClick = function()
                p.onBuy(item.key)
            end,
        }),
    })
end

-- Style section while every cosmetic is disabled (their VFX are not made yet): one tidy
-- full-width card instead of empty sub-tabs (B13).
local function ComingSoon(p: { y: number, delay: number })
    local clock = Clock.use()
    local appear = Motion.useAppear(p.delay)
    local r = T.Rarity.Epic
    local h = S.soonH
    return e("Frame", {
        BackgroundColor3 = r.dark,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(CW / 2, p.y + h / 2),
        Size = UDim2.fromOffset(CW, h),
        ZIndex = 5,
    }, {
        Sc = e("UIScale", { Scale = appear }),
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
            ImageTransparency = 0.35,
            ZIndex = 1,
        }, { C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }) }),
        Bevel = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            ZIndex = 3,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 5) }),
            S = e("UIStroke", { Thickness = 2.5, Color = r.light, Transparency = 0.25 }),
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(h * 0.75, h / 2),
            Size = UDim2.fromOffset(h, h),
            ImageTransparency = 0.45,
            Rotation = Motion.spin(clock, 12),
            ZIndex = 4,
        }),
        Icon = e(Icon, {
            image = "icon_weekly",
            size = h - T.Space.s,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(h * 0.75, h / 2),
            Rotation = Motion.wiggle(clock, T.Motion.wigglePeriod),
            ZIndex = 6,
        }),
        Text = e(StrokeText, {
            text = "NEW STYLES COMING SOON!",
            role = "featureName",
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(h * 1.5, T.Space.s + 2),
            Size = UDim2.fromOffset(CW - h * 1.5 - T.Space.s, T.Text.h1 + T.Space.xs),
            ZIndex = 6,
        }),
        Sub = e(StrokeText, {
            text = "Trails, crash FX, skins and gate FX for your rides",
            role = "blurb",
            font = T.Font.body,
            gradient = { r.light, r.light },
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(h * 1.5, T.Space.s + T.Text.h1 + T.Space.xs + 4),
            Size = UDim2.fromOffset(CW - h * 1.5 - T.Space.s, T.Text.small + 6),
            ZIndex = 6,
        }),
    })
end

-- Section header: tab icon + outlined title + a thin rule to the right edge.
local function SectionHeader(p: { y: number, label: string, icon: string, delay: number })
    local appear = Motion.useAppear(p.delay)
    local h = S.sectionH
    local role = T.TextRole.featureName
    local tw = Util.textWidth(p.label, role.size, T.FontEnum.title) + role.stroke * 2
    local iconBox = h + T.Space.xs
    local tx = iconBox + T.Space.xxs
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, p.y),
        Size = UDim2.fromOffset(CW, h),
        ZIndex = 5,
    }, {
        Sc = e("UIScale", { Scale = appear }),
        Icon = e(Icon, {
            image = p.icon,
            size = iconBox,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(0, h / 2),
            Rotation = -8,
            ZIndex = 2,
        }),
        Title = e(StrokeText, {
            text = p.label,
            role = "featureName",
            optical = true,
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(tx, 0),
            Size = UDim2.fromOffset(tw, h),
            ZIndex = 2,
        }),
        Rule = e("Frame", {
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(tx + tw + T.Space.s, h / 2 + 2),
            Size = UDim2.fromOffset(math.max(0, CW - tx - tw - T.Space.s), 4),
            BackgroundColor3 = T.Color.plateRim,
            BackgroundTransparency = 0.45,
            ZIndex = 1,
        }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
    })
end

-- Builds the whole page. Returns the children, the canvas height and each section's top y.
local function buildPage(p: Props): ({ [string]: any }, number, { { id: string, y: number } })
    local kids: { [string]: any } = {}
    local sections: { { id: string, y: number } } = {}
    local d0 = T.Motion.childDelay
    local M = T.Motion
    local byKey = Catalog.index(p.catalog)
    local now = workspace:GetServerTimeNow()
    local tabInfo: { [string]: any } = {}
    for _, t in Catalog.Tabs do
        tabInfo[t.id] = t
    end
    local y = PAD_TOP
    local n = 0 -- running stagger index
    for _, id in SECTIONS do
        local info = tabInfo[id]
        if id == "Featured" then
            -- the hero banner is Featured's header; the page starts with it
            table.insert(sections, { id = id, y = 0 })
            kids.Hero = e(Hero, Util.merge(p, { y = y, delay = d0 }) :: any)
            y += S.heroH + S.featuredGap
            -- live pack (Starter first, then Pro) as a wide card, then the best sellers
            local pack: any, packEnds = nil, 0
            for _, k in { "StarterPack", "ProPack" } do
                local ends = ((p.shop or {}).packs or {})[k] or 0
                local it = byKey[k]
                if pack == nil and it and it.enabled and ends > now then
                    pack, packEnds = it, ends
                end
            end
            local x0 = 0
            if pack then
                kids.Starter = e(
                    StarterCard,
                    Util.merge(p, {
                        y = y,
                        delay = d0 + M.stagger,
                        item = pack,
                        endsAt = packEnds,
                    }) :: any
                )
                x0 = 2
            end
            local items: { any } = {}
            for _, k in { "Pass2xCash", "Boost2xCash15", "PassVIP", "CashPackXL" } do
                local it = byKey[k]
                if it and it.enabled and #items < S.cols - x0 then
                    table.insert(items, it)
                end
            end
            local sub: { [string]: any } = {}
            local bottom = grid(p, items, 0, sub, d0 + M.stagger * 2)
            kids.Row = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(x0 * (CARD_W + S.gap), y),
                Size = UDim2.fromOffset(CW, bottom),
                ZIndex = 4,
            }, sub)
            y += bottom - S.rowGap -- grid() adds a trailing rowGap
            n += 4
        else
            local list = Catalog.tab(p.catalog, id)
            if #list > 0 or id == "Cosmetics" then
                y += S.sectionSpace
                table.insert(sections, { id = id, y = y })
                local delay = math.min(MAX_DELAY, d0 + n * M.stagger)
                kids["Head" .. id] = e(SectionHeader, {
                    y = y,
                    label = if info then info.label else string.upper(id),
                    icon = if info and info.icon then info.icon else "icon_shop",
                    delay = delay,
                })
                y += S.sectionH + S.sectionGap
                if #list == 0 then
                    kids.Soon = e(ComingSoon, { y = y, delay = delay + M.stagger })
                    y += S.soonH
                else
                    local g: { [string]: any } = {}
                    local bottom = grid(p, list, 0, g, delay + M.stagger)
                    kids["Grid" .. id] = e("Frame", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(0, y),
                        Size = UDim2.fromOffset(CW, bottom),
                        ZIndex = 4,
                    }, g)
                    y += bottom - S.rowGap
                    n += #list
                end
            end
        end
    end
    -- last row's button overhang + air (at the very bottom the last section's tab lights up)
    y += S.sectionSpace
    return kids, y, sections
end

local function ShopV2(p: Props)
    local kids, canvasH, sections = buildPage(p)
    local maxScroll = math.max(0, canvasH - VIEW_H)
    local canvasRef = React.useRef(canvasH)
    canvasRef.current = canvasH
    local active, setActive = React.useState(sections[1] and sections[1].id or "Featured")
    local activeRef = React.useRef(active)
    local lockRef = React.useRef(nil :: string?) -- jump in progress: keep the clicked tab lit
    local tweenRef = React.useRef(nil :: Tween?)
    local sfRef = React.useRef(nil :: ScrollingFrame?)
    local pos, setPos = React.useBinding(0)

    local function sectionAt(y: number): string
        if y >= maxScroll - 2 and #sections > 0 then
            -- bottom reached: the last section whose header is in view
            for i = #sections, 1, -1 do
                if sections[i].y <= y + VIEW_H * 0.6 then
                    return sections[i].id
                end
            end
        end
        local id = sections[1] and sections[1].id or "Featured"
        for _, sec in sections do
            if sec.y <= y + VIEW_H * 0.3 then
                id = sec.id
            end
        end
        return id
    end
    local function targetOf(id: string): number
        for _, sec in sections do
            if sec.id == id then
                return math.clamp(sec.y - T.Space.xxs, 0, maxScroll)
            end
        end
        return 0
    end
    local function pxPerUnit(sf: ScrollingFrame): number
        return math.max(1e-3, sf.AbsoluteCanvasSize.Y / canvasRef.current)
    end
    local function jump(id: string, instant: boolean?)
        local sf = sfRef.current
        if not sf then
            return
        end
        if tweenRef.current then
            tweenRef.current:Cancel()
        end
        -- CanvasPosition is in screen pixels (the window sits under UIScales): convert units
        local to = Vector2.new(0, targetOf(id) * pxPerUnit(sf))
        lockRef.current = id
        activeRef.current = id
        setActive(id)
        if instant then
            sf.CanvasPosition = to
            lockRef.current = nil
            return
        end
        local tw = TweenService:Create(
            sf,
            TweenInfo.new(S.scrollTime, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
            { CanvasPosition = to }
        )
        tweenRef.current = tw
        tw.Completed:Connect(function()
            if tweenRef.current == tw then
                tweenRef.current = nil
                lockRef.current = nil
            end
        end)
        tw:Play()
    end

    React.useEffect(function()
        local sf = sfRef.current
        if not sf then
            return
        end
        local c = sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            local y = sf.CanvasPosition.Y / pxPerUnit(sf) -- units
            setPos(y)
            if lockRef.current == nil then
                local id = sectionAt(y)
                if id ~= activeRef.current then
                    activeRef.current = id
                    setActive(id)
                end
            end
        end)
        -- the player starts dragging / wheeling: a running jump gives way
        local c2 = sf.InputBegan:Connect(function(io: InputObject)
            if
                io.UserInputType == Enum.UserInputType.MouseWheel
                or io.UserInputType == Enum.UserInputType.Touch
            then
                if tweenRef.current then
                    tweenRef.current:Cancel()
                    tweenRef.current = nil
                end
                lockRef.current = nil
            end
        end)
        local opener: thread? = nil
        if p.tab and p.tab ~= "Featured" then
            -- opened on a section (cash "+" -> Cash): glide there once the window has landed
            -- (the open pop changes the pixel scale of the canvas)
            local id = p.tab
            opener = task.delay(T.Motion.dur.open, function()
                opener = nil
                jump(id)
            end)
        end
        return function()
            c:Disconnect()
            c2:Disconnect()
            if opener then
                task.cancel(opener)
            end
            if tweenRef.current then
                tweenRef.current:Cancel()
            end
        end
    end, {})

    local tabs = {}
    local present: { [string]: boolean } = {}
    for _, sec in sections do
        present[sec.id] = true
    end
    for _, t in Catalog.Tabs do
        if present[t.id] then
            table.insert(tabs, { id = t.id, label = t.label, icon = t.icon })
        end
    end
    local fadeColTop, fadeColBottom = PanelPieces.wellTop, PanelPieces.wellBottom
    local trackX = VIEW_X + VIEW_W - S.scrollBar
    return e(WindowFrame.Component, {
        icon = "icon_shop",
        title = "SHOP",
        subtitle = "BOOST YOUR CRASH!",
        decor = { "icon_cash", "icon_x2cash" },
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, {
        Tabs = e(Tabs, {
            tabs = tabs,
            active = active,
            width = CW,
            Position = UDim2.fromOffset(WELL.l + S.pad, TAB_Y),
            ZIndex = 6,
            onSelect = function(id: string)
                jump(id)
            end,
        }),
        -- scrollbar lane: dark rounded track under the gold thumb
        Track = e("Frame", {
            BackgroundColor3 = T.Color.pill,
            Position = UDim2.fromOffset(trackX, VIEW_TOP + T.Space.xxs),
            Size = UDim2.fromOffset(S.scrollBar, VIEW_H - T.Space.xs),
            ZIndex = 3,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.hairline,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
        }),
        Content = e("ScrollingFrame", {
            ref = sfRef,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(VIEW_X, VIEW_TOP),
            Size = UDim2.fromOffset(VIEW_W, VIEW_H),
            CanvasSize = UDim2.fromOffset(0, canvasH),
            ScrollBarThickness = S.scrollBar,
            ScrollBarImageColor3 = Color3.fromRGB(255, 206, 60),
            ScrollBarImageTransparency = 0,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Right,
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            ZIndex = 4,
        }, {
            Pad = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(EDGE, 0),
                Size = UDim2.new(0, CW, 1, 0),
            }, kids),
        }),
        -- soft folds: content slides under a fade in the well colour, never a flat cut (B12)
        FadeTop = e("Frame", {
            BorderSizePixel = 0,
            BackgroundColor3 = fadeColTop,
            Position = UDim2.fromOffset(VIEW_X, VIEW_TOP),
            Size = UDim2.fromOffset(VIEW_W - S.scrollBar - T.Space.xxs, S.fadeH),
            BackgroundTransparency = pos:map(function(y: number)
                return 1 - math.clamp(y / 24, 0, 1) -- only once scrolled
            end),
            ZIndex = 5,
        }, {
            G = e("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new(0, 1),
            }),
        }),
        FadeBottom = e("Frame", {
            BorderSizePixel = 0,
            BackgroundColor3 = fadeColBottom,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromOffset(VIEW_X, VIEW_TOP + VIEW_H),
            Size = UDim2.fromOffset(VIEW_W - S.scrollBar - T.Space.xxs, S.fadeH),
            BackgroundTransparency = pos:map(function(y: number)
                return 1 - math.clamp((maxScroll - y) / 24, 0, 1) -- gone at the very bottom
            end),
            ZIndex = 5,
        }, {
            G = e("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.55, 0.35),
                    NumberSequenceKeypoint.new(1, 0),
                }),
            }),
        }),
    })
end

return ShopV2
