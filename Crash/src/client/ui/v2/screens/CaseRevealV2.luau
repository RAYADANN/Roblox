--!strict
-- PLACEHOLDER case reveal (hook for the "Crash-test" cutscene, contracts §25 — a separate,
-- later task). Driven only by state.lastOpened (CaseOpened payload): vehicleId, rarity,
-- caseTier, mutation, isNew, chanceOneIn, upgraded, luckyTriggered, luckyProgress, luckyN.
-- Shows the rarity card with the spinning 3D vehicle, NEW / UPGRADE! / LUCKY! stamps,
-- mutation chip, "1 IN N" and the case's LUCKY bar after this open. One button: AWESOME!
-- The cutscene will replace `CaseRevealV2` in AppV2 and call the same `onClose`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Img = require(script.Parent.Parent.components.Img)
local LuckyBar = require(script.Parent.Parent.components.LuckyBar)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local VehicleView = require(script.Parent.Parent.components.VehicleView)
local useSpring = require(script.Parent.Parent.useSpring)
local e = React.createElement

export type Opened = {
    uid: string,
    vehicleId: string,
    rarity: string,
    caseTier: string?,
    mutation: string?,
    isNew: boolean?,
    chanceOneIn: number?,
    upgraded: boolean?,
    luckyTriggered: boolean?,
    luckyProgress: number?,
    luckyN: number?,
}

export type Props = { opened: Opened, onClose: () -> () }

local CARD_W, CARD_H = 380, 330

-- Stamp: slams in (1.8 -> 1, ease-in 0.14 s) after the card lands, staggered, then stays.
local function Stamp(p: {
    text: string,
    grad: { Color3 },
    x: number,
    y: number,
    rot: number,
    delay: number,
})
    local s, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.play({
            { 1.8, 0, "linear" },
            { 1, 0.14, "inQuad" },
            { 1.05, 0.05, "outQuad" },
            { 1, 0.07, "inOutSine" },
        }, 0.35 + p.delay * 0.12)
    end, {})
    local text, grad, x, y, rot = p.text, p.grad, p.x, p.y, p.rot
    return e(StrokeText, {
        scale = s,
        text = text,
        role = "featureName",
        optical = true,
        gradient = grad,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(240, 40),
        Rotation = rot, -- stamps land and stay (no idle sway)
        ZIndex = 12,
    })
end
local function stamp(
    text: string,
    grad: { Color3 },
    x: number,
    y: number,
    rot: number,
    delay: number,
    _clock: any
)
    return e(Stamp, { text = text, grad = grad, x = x, y = y, rot = rot, delay = delay })
end

return function(p: Props)
    local clock = Clock.use()
    local o = p.opened
    local r = T.Rarity[o.rarity] or T.Rarity.Common
    local mut = o.mutation and T.Mutation[o.mutation] or nil
    local info = Data.vehicle(o.vehicleId)
    local name = string.upper(if info then info.name else o.vehicleId)
    local caseId = (info and info.case) or o.caseTier or ""
    local pop, springPop, setPop = useSpring(0)
    React.useEffect(function()
        setPop(0.3)
        springPop(1, 3, 0.45)
    end, { o.uid })

    local nameSize =
        Util.fitSize(name, { T.Text.h1, T.Text.h2, T.Text.body }, T.FontEnum.title, CARD_W - 40)
    local stamps: { [string]: any } = {}
    if o.upgraded then
        stamps.Up = stamp("UPGRADE!", T.Grad.cash, CARD_W / 2, -50, -6, 0, clock) -- above the rarity tag
    elseif o.isNew then
        stamps.New = stamp("NEW!", T.Grad.gold, CARD_W - 40, -14, 10, 1, clock)
    end
    if o.luckyTriggered then
        stamps.Lucky = stamp("LUCKY!", T.Grad.gold, 40, -14, -10, 2, clock)
    end

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 20,
    }, {
        Dim = e("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = T.Color.dim,
            BackgroundTransparency = 0.35,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 1,
        }),
        Center = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 10),
            Size = UDim2.fromOffset(CARD_W, CARD_H),
            ZIndex = 2,
        }, {
            Scale = e("UIScale", { Scale = pop }),
            Rays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.45),
                Size = UDim2.fromOffset(CARD_W * 2, CARD_W * 2),
                ImageColor3 = r.light,
                ImageTransparency = 0.25,
                Rotation = Motion.spin(clock, 18),
                ZIndex = 1,
            }),
            Glow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.45),
                Size = UDim2.fromOffset(CARD_W * 1.5, CARD_W * 1.4),
                ImageColor3 = r.main,
                ImageTransparency = 0.05,
                ZIndex = 2,
            }),
            Card = e("Frame", {
                BackgroundColor3 = r.dark,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 3,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius + 4) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.card + 1,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                Art = e(Img, {
                    image = r.card,
                    ScaleType = Enum.ScaleType.Crop,
                    Position = UDim2.fromOffset(5, 5),
                    Size = UDim2.new(1, -10, 1, -10),
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }),
                }),
                Bevel = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(6, 6),
                    Size = UDim2.new(1, -12, 1, -12),
                    ZIndex = 2,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 1) }),
                    S = e("UIStroke", { Thickness = 3, Color = r.light, Transparency = 0.2 }),
                }),
            }),
            Model = e(VehicleView, {
                vehicleId = o.vehicleId,
                caseId = caseId,
                spin = true,
                aspect = (CARD_W - 40) / 190,
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.fromOffset(CARD_W / 2, 30),
                Size = UDim2.fromOffset(CARD_W - 40, 190),
                ZIndex = 5,
            }),
            Tag = e(Pill.Component, {
                text = r.label,
                role = "price",
                colors = { r.main, r.dark },
                height = 34,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(CARD_W / 2, 0),
                ZIndex = 8,
            }),
            Name = e(StrokeText, {
                text = name,
                size = nameSize,
                stroke = T.TextRole.featureName.stroke,
                depth = T.TextRole.featureName.depth,
                optical = true,
                gradient = if mut then mut.grad else T.Grad.white,
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.fromOffset(CARD_W / 2, 224),
                Size = UDim2.fromOffset(CARD_W - 32, 36),
                ZIndex = 8,
            }),
            Mut = mut and e(Pill.Component, {
                text = mut.label,
                colors = mut.grad,
                rainbow = o.mutation == "Rainbow",
                height = 24,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromOffset(T.Space.s, 280),
                ZIndex = 8,
            }) or nil,
            Odds = (o.chanceOneIn and o.chanceOneIn > 0) and e(Pill.Component, {
                text = "1 IN " .. Util.commas(o.chanceOneIn),
                colors = { T.Color.pill, T.Color.pill },
                textGradient = T.Grad.gold,
                height = 24,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.fromOffset(CARD_W - T.Space.s, 280),
                ZIndex = 8,
            }) or nil,
            Lucky = (o.luckyN and o.luckyN > 0) and e(LuckyBar, {
                progress = o.luckyProgress or 0,
                n = o.luckyN,
                width = 150,
                height = 24,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(CARD_W / 2, 310),
                ZIndex = 8,
            }) or nil,
            Stamps = e(React.Fragment, nil, stamps),
            Ok = e(BuyButton.Component, {
                art = "btn_green",
                text = "AWESOME!",
                width = 220,
                faceCenter = Vector2.new(CARD_W / 2, CARD_H + 44),
                pulse = Motion.heartbeat(clock),
                shine = true,
                ZIndex = 10,
                onClick = p.onClose,
            }),
        }),
    })
end
