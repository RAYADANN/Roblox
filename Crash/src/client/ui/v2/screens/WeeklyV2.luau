--!strict
-- Weekly shop (contracts §13, GDD-core-v3 §10.4): 3 Exclusive rides with a guaranteed mutation,
-- the set changes every week (state.weeklyShop {week, endsAt, offers}). V2 window: three tall
-- rarity cards (rays, live spinning 3D ride, EXCLUSIVE tag, mutation stamp, name, gate rank
-- "REACHES <ZONE>"), the Robux buy button overlapping each card's bottom edge
-- (buyWeekly(index); in the prototype the server answers "not available"). Subtitle = time
-- until the next set. Empty state: "NEW RIDES SOON".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local Img = require(script.Parent.Parent.components.Img)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local Stamp = require(script.Parent.Parent.components.Stamp)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local VehicleView = require(script.Parent.Parent.components.VehicleView)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local useServerNow = require(script.Parent.Parent.Parent.hooks.useServerNow)
local e = React.createElement

export type Props = {
    weekly: any?,
    zones: { any }?,
    unitsWidth: number,
    unitsHeight: number,
    onBuy: (index: number) -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL

local function fmtLeft(sec: number): string
    sec = math.max(0, math.floor(sec))
    local d = sec // 86400
    local h = (sec % 86400) // 3600
    local m = (sec % 3600) // 60
    if d > 0 then
        return string.format("%dD %dH", d, h)
    elseif h > 0 then
        return string.format("%dH %dM", h, m)
    end
    return string.format("%dM", math.max(1, m))
end

local function Card(p: {
    offer: any,
    x: number,
    w: number,
    h: number,
    y: number,
    delay: number,
    reachName: string?,
    onBuy: () -> (),
})
    local clock = Clock.use()
    local o = p.offer
    local r = T.Rarity[o.rarity] or T.Rarity.Exclusive
    local mut = o.mutation and T.Mutation[o.mutation]
    local pop = Motion.useAppear(p.delay, T.Motion.seq.popIn)
    local tilt, tiltAnim = Motion.useValue(-6)
    React.useEffect(function()
        tiltAnim.to(0, 0.3, "outBack", p.delay)
    end, {})
    local name = string.upper(o.displayNameEn or o.displayName or "")
    local accent = r.accent or r.light
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(p.x + p.w / 2, p.y + p.h / 2),
        Size = UDim2.fromOffset(p.w, p.h),
        Rotation = tilt,
        ZIndex = 4,
    }, {
        S = e("UIScale", { Scale = pop }),
        Body = e(InkPanel, {
            Size = UDim2.fromScale(1, 1),
            radius = T.Card.radius,
            colors = { r.main, r.dark },
            rim = accent,
            ZIndex = 4,
        }, {
            Art = e(Img, {
                image = r.card,
                ScaleType = Enum.ScaleType.Crop,
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.15,
                ZIndex = 4,
            }, { C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }) }),
            Rays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.36),
                Size = UDim2.fromOffset(p.w * 1.1, p.w * 1.1),
                ImageColor3 = accent,
                ImageTransparency = 0.45,
                Rotation = Motion.spin(clock, 10, p.delay * 30),
                ZIndex = 5,
            }),
            Shade = e("Frame", {
                BackgroundColor3 = T.Ink,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.fromScale(0, 1),
                Size = UDim2.new(1, 0, 0.42, 0),
                ZIndex = 5,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }),
                G = e("UIGradient", {
                    Rotation = 90,
                    Transparency = NumberSequence.new(1, 0.25),
                }),
            }),
            Model = e(VehicleView, {
                vehicleId = o.vehicleId,
                caseId = "GoldenTrophy",
                spin = true,
                aspect = p.w / 150,
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 30),
                Size = UDim2.fromOffset(p.w - 16, 150),
                ZIndex = 6,
            }),
            Name = e(StrokeText, {
                text = name,
                size = Util.fitSize(name, { 24, 20, 16 }, T.FontEnum.title, p.w - 24),
                stroke = 3,
                depth = 2,
                optical = true,
                gradient = r.grad,
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, -78),
                Size = UDim2.new(1, -12, 0, 30),
                ZIndex = 7,
            }),
            Reach = p.reachName and e(Pill.Component, {
                text = "REACHES " .. string.upper(p.reachName),
                colors = { T.Color.plateTop, T.Color.plateBottom },
                height = 24,
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, -46),
                ZIndex = 7,
            }) or nil,
        }),
        Tag = e(Pill.Component, {
            text = r.label,
            colors = { r.main, r.dark },
            textGradient = r.grad,
            height = T.Card.tagH,
            Position = UDim2.fromOffset(T.Card.tagInsetX, T.Card.tagInsetY),
            ZIndex = 8,
        }),
        Mut = mut and e(Stamp, {
            text = mut.label .. "!",
            size = 24,
            gradient = mut.grad,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 4, 0, 4),
            Rotation = 8,
            delay = p.delay + 0.25,
            ZIndex = 9,
        }) or nil,
        Buy = e(BuyButton.Component, {
            art = "btn_yellow",
            icon = "icon_robux",
            text = Util.commas(o.robuxPrice or 0),
            width = T.Card.buttonWidth,
            faceCenter = Vector2.new(p.w / 2, p.h - T.Card.buttonDrop),
            shine = true,
            shinePhase = p.delay,
            ZIndex = 9,
            onClick = p.onBuy,
        }),
    })
end

return function(p: Props)
    local now = useServerNow()
    local wk = p.weekly or {}
    local offers = wk.offers or {}
    local valid = {}
    for _, o in offers do
        if o.vehicleId then
            table.insert(valid, o)
        end
    end
    local left = (wk.endsAt or 0) - now
    local sub = if (wk.endsAt or 0) > 0
        then "EXCLUSIVE RIDES   NEW SET IN " .. fmtLeft(left)
        else "EXCLUSIVE RIDES WITH A MUTATION"
    local kids: { [string]: any } = {}
    local n = math.max(1, #valid)
    local gap = T.Space.m
    local cw = math.floor((WELL.w - 2 * T.Space.l - (3 - 1) * gap) / 3)
    local ch = WELL.h - T.Space.l - T.Space.xl
    local total = n * cw + (n - 1) * gap
    local x0 = WELL.l + (WELL.w - total) / 2
    local y0 = WELL.t + T.Space.m
    for i, o in valid do
        local reach = nil
        if p.zones then
            local rank = 5 -- Exclusive = gate rank 5 (GDD-core-v3 Q1), mutation does not raise it
            local z = p.zones[rank]
            reach = z and z.name
        end
        local idx = o.index or i
        kids["W" .. i] = e(Card, {
            offer = o,
            x = x0 + (i - 1) * (cw + gap),
            y = y0,
            w = cw,
            h = ch,
            delay = T.Motion.childDelay + i * 0.06,
            reachName = reach,
            onBuy = function()
                p.onBuy(idx)
            end,
        })
    end
    if #valid == 0 then
        kids.Empty = e(StrokeText, {
            text = "NEW RIDES SOON!",
            role = "windowTitle",
            optical = true,
            gradient = T.Grad.gold,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(WELL.l + WELL.w / 2, WELL.t + WELL.h / 2),
            Size = UDim2.fromOffset(WELL.w, 60),
            ZIndex = 5,
        })
    end
    return e(WindowFrame.Component, {
        icon = "icon_weekly",
        title = "WEEKLY",
        subtitle = sub,
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
