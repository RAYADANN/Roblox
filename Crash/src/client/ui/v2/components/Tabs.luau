--!strict
-- Tab row (Shop, Rewards): equal-width stud plates with a painted icon breaking out of the
-- left end and an outlined label. Active tab = gold gradient plate, lifted 4 and scaled
-- 1.04 (outBackSoft 0.22 s); inactive tabs are the dark HUD plate with hover lift and press
-- squash (Motion.usePress). `soon` tabs are greyed with a small SOON chip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Icon = require(script.Parent.Icon)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Tab = { id: string, label: string, icon: string?, soon: boolean?, badge: string? }

local function TabButton(p: {
    tab: Tab,
    active: boolean,
    width: number,
    height: number,
    x: number,
    index: number,
    onSelect: (id: string) -> (),
})
    local M = T.Motion
    local S = T.Shop
    local press = Motion.usePress({
        onClick = function()
            p.onSelect(p.tab.id)
        end,
    })
    local act, actAnim = Motion.useValue(if p.active then 1 else 0)
    local appear = Motion.useAppear(M.childDelay * 0.6 + p.index * M.stagger)
    React.useEffect(function()
        actAnim.to(
            if p.active then 1 else 0,
            M.dur.tab,
            if p.active then "outBackSoft" else "outCubic"
        )
    end, { p.active })
    local h = p.height
    local radius = math.floor(h * 0.32)
    local hasIcon = p.tab.icon ~= nil
    local textL = if hasIcon then S.tabIcon * 0.62 else T.Space.s
    local top = if p.active
        then T.Grad.gold
        else { Color3.fromRGB(64, 72, 140), Color3.fromRGB(30, 32, 74) }
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = React.joinBindings({ press.lift, act }):map(function(v: { number })
            return UDim2.fromOffset(p.x + p.width / 2, h / 2 + v[1] - 4 * v[2])
        end),
        Size = UDim2.fromOffset(p.width, h),
    }, {
        -- tap area: the whole tab, at least Tokens.Hit tall (the plate is 44)
        Hit = e(
            "TextButton",
            Util.merge(press.events, {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(p.width, math.max(h, T.Hit)),
                ZIndex = 0, -- under the plate / label (they take no input: taps fall through)
            })
        ),
        Sc = e("UIScale", {
            Scale = React.joinBindings({ press.scale, act, appear }):map(function(v: { number })
                return v[1] * (1 + 0.04 * v[2]) * v[3]
            end),
        }),
        Plate = e("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = T.Color.white,
            ZIndex = 1,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e("UIGradient", { Color = ColorSequence.new(top[1], top[2]), Rotation = 90 }),
            Gloss = e("Frame", {
                BackgroundColor3 = T.Color.white,
                BackgroundTransparency = 0.82,
                Position = UDim2.fromOffset(6, 4),
                Size = UDim2.new(1, -12, 0.4, 0),
            }, { C = e("UICorner", { CornerRadius = UDim.new(0, radius - 4) }) }),
            Rim = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(3, 3),
                Size = UDim2.new(1, -6, 1, -6),
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, radius - 3) }),
                S = e("UIStroke", {
                    Thickness = 2,
                    Color = if p.active or press.hover
                        then T.Color.plateRimHover
                        else T.Color.plateRim,
                    Transparency = if p.active then 0.2 else 0.35,
                }),
            }),
        }),
        Icon = hasIcon and e(Icon, {
            image = p.tab.icon :: string,
            size = S.tabIcon,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(T.Space.s + 2, h / 2 - 2),
            Rotation = act:map(function(v: number)
                return -12 * v
            end),
            ImageTransparency = if p.tab.soon then 0.45 else 0,
            ZIndex = 3,
        }) or nil,
        Label = e(StrokeText, {
            text = p.tab.label,
            role = "price",
            optical = true,
            gradient = if p.tab.soon
                then { Color3.fromRGB(170, 170, 190), Color3.fromRGB(120, 120, 140) }
                else nil,
            Position = UDim2.fromOffset(textL, 0),
            Size = UDim2.new(1, -textL - T.Space.xs, 1, 0),
            ZIndex = 3,
        }),
        Soon = p.tab.soon and e(Pill.Component, {
            text = "SOON",
            colors = { T.Color.chipTop, T.Color.chipBottom },
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, T.Space.xs, 0, 0),
            Rotation = 8,
            ZIndex = 4,
        }) or nil,
    })
end

return function(p: {
    tabs: { Tab },
    active: string,
    width: number,
    height: number?,
    Position: UDim2?,
    ZIndex: number?,
    onSelect: (id: string) -> (),
})
    local S = T.Shop
    local h = p.height or S.tabH
    local n = #p.tabs
    local tw = math.floor((p.width - S.tabGap * (n - 1)) / n)
    local kids = {}
    for i, tab in p.tabs do
        kids[tab.id] = e(TabButton, {
            tab = tab,
            active = tab.id == p.active,
            width = tw,
            height = h,
            x = (i - 1) * (tw + S.tabGap),
            index = i,
            onSelect = p.onSelect,
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = p.Position,
        Size = UDim2.fromOffset(p.width, h),
        ZIndex = p.ZIndex,
    }, kids)
end
