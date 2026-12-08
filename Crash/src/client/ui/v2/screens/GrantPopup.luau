--!strict
-- "YOU GOT!" popup (state.lastGrant: purchases, Daily, gifts, group) and the server boost
-- announcement (state.serverBoost: "<NAME> GAVE EVERYONE x2 CASH!").
-- Grant: a plate drops in under the top bar (0.62 -> 1.035 -> 1), reward tiles pop in one by
-- one (35 ms) with a Burst behind the first, holds 2.6 s, leaves with an ease-in shrink.
-- Entries that already exist when the UI mounts are not replayed (ids only grow).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Burst = require(script.Parent.Parent.components.Burst)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Parent.components.Icon)
local Img = require(script.Parent.Parent.components.Img)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

local HOLD = 2.6
local ICON = {
    Cash = "icon_cash",
    X2Cash = "icon_x2cash",
    ServerX2Cash = "icon_x2cash",
    OwnCase = "icon_cases",
    OpenNow = "icon_daily",
    GoldenTrophy = "icon_cases",
    Cosmetic = "icon_depth",
}

local function Tile(p: { r: any, x: number, delay: number, byKey: { [string]: any } })
    local pop = Motion.useAppear(p.delay, T.Motion.seq.reveal)
    local text = Catalog.rewardText(p.r, p.byKey)
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(p.x, 52),
        Size = UDim2.fromOffset(150, 96),
        ZIndex = 4,
    }, {
        Sc = e("UIScale", { Scale = pop }),
        I = e(Icon, {
            image = ICON[p.r.kind] or "icon_rewards",
            size = 64,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(75, 0),
            ZIndex = 5,
        }),
        L = e(StrokeText, {
            text = text,
            role = "tag",
            gradient = if p.r.kind == "Cash" then T.Grad.cash else T.Grad.gold,
            wrapped = true,
            Position = UDim2.fromOffset(0, 64),
            Size = UDim2.fromOffset(150, 34),
            ZIndex = 5,
        }),
    })
end

local function Grant(p: { grant: any, byKey: { [string]: any }, onDone: () -> () })
    local M = T.Motion
    local clock = Clock.use()
    local scale, anim = Motion.useValue(M.openFrom)
    React.useEffect(function()
        anim.play(M.seq.open)
        local th = task.delay(HOLD, function()
            anim.play(M.seq.close, 0, p.onDone)
        end)
        return function()
            task.cancel(th)
        end
    end, {})
    local rewards = p.grant.rewards or {}
    local n = math.max(1, #rewards)
    local w = math.max(300, n * 150 + 32)
    local kids: { [string]: any } = {
        Sc = e("UIScale", { Scale = scale }),
        C = e("UICorner", { CornerRadius = UDim.new(0, 22) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.card,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e(
            "UIGradient",
            { Color = ColorSequence.new(T.Color.plateTop, T.Color.plateBottom), Rotation = 90 }
        ),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(w / 2, 24),
            Size = UDim2.fromOffset(200, 200),
            ImageColor3 = Color3.fromRGB(255, 230, 120),
            ImageTransparency = 0.45,
            Rotation = Motion.spin(clock, 20),
            ZIndex = 1,
        }),
        Title = e(StrokeText, {
            text = "YOU GOT!",
            role = "featureName",
            gradient = T.Grad.gold,
            Position = UDim2.fromOffset(0, 8),
            Size = UDim2.new(1, 0, 0, T.Text.h1 + 6),
            ZIndex = 4,
        }),
        Burst = e(Burst, { size = 160, Position = UDim2.fromOffset(w / 2, 90), ZIndex = 3 }),
    }
    for i, r in rewards do
        kids["T" .. i] = e(Tile, {
            r = r,
            x = 16 + (i - 1) * 150 + (w - 32 - n * 150) / 2,
            delay = 0.12 + (i - 1) * M.stagger,
            byKey = p.byKey,
        })
    end
    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, T.Banner.y + 4),
        Size = UDim2.fromOffset(w, 156),
        BackgroundColor3 = T.Color.white,
        ZIndex = 65,
    }, kids)
end

local function Announce(p: { boost: any, onDone: () -> () })
    local M = T.Motion
    local clock = Clock.use()
    local y, anim = Motion.useValue(-120)
    React.useEffect(function()
        anim.to(0, M.dur.toastIn, "outBackSoft")
        local th = task.delay(4, function()
            anim.play({ { -120, M.dur.toastOut, "inCubic" } }, 0, p.onDone)
        end)
        return function()
            task.cancel(th)
        end
    end, {})
    local text = string.upper(p.boost.playerName or "SOMEONE") .. " GAVE EVERYONE x2 CASH!"
    local w = Util.textWidth(text, T.Text.h2, T.FontEnum.title) + 140
    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = y:map(function(v: number)
            return UDim2.new(0.5, 0, 0, T.Banner.y + v)
        end),
        Size = UDim2.fromOffset(w, 60),
        BackgroundColor3 = T.Color.white,
        ZIndex = 64,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.card,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e(
            "UIGradient",
            { Color = ColorSequence.new(T.Color.chipTop, T.Color.chipBottom), Rotation = 90 }
        ),
        Shine = e(
            "Frame",
            { BackgroundColor3 = T.Color.white, Size = UDim2.fromScale(1, 1), ZIndex = 2 },
            {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                G = e("UIGradient", {
                    Rotation = 20,
                    Transparency = T.Motion.shineSeq,
                    Offset = Motion.shine(clock, 1.6),
                }),
            }
        ),
        I = e(Icon, {
            image = "icon_x2cash",
            size = 84,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(40, 26),
            Rotation = -10,
            ZIndex = 4,
        }),
        L = e(StrokeText, {
            text = text,
            role = "cardName",
            optical = true,
            Position = UDim2.fromOffset(84, 0),
            Size = UDim2.new(1, -100, 1, 0),
            ZIndex = 4,
        }),
    })
end

return function(p: { grant: any?, boost: any?, catalog: { any }? })
    local seenGrant = React.useRef(if p.grant then p.grant.id else 0)
    local seenBoost = React.useRef(if p.boost then p.boost.id else 0)
    local shownGrant, setShownGrant = React.useState(nil :: any)
    local shownBoost, setShownBoost = React.useState(nil :: any)
    React.useEffect(function()
        if p.grant and p.grant.id > (seenGrant.current :: number) then
            seenGrant.current = p.grant.id
            setShownGrant(p.grant)
        end
    end, { p.grant and p.grant.id or 0 })
    React.useEffect(function()
        if p.boost and p.boost.id > (seenBoost.current :: number) then
            seenBoost.current = p.boost.id
            setShownBoost(p.boost)
        end
    end, { p.boost and p.boost.id or 0 })
    local byKey = Catalog.index(p.catalog)
    return e(React.Fragment, nil, {
        Grant = shownGrant and e(Grant, {
            key = shownGrant.id,
            grant = shownGrant,
            byKey = byKey,
            onDone = function()
                setShownGrant(nil)
            end,
        }) or nil,
        Boost = shownBoost and e(Announce, {
            key = shownBoost.id,
            boost = shownBoost,
            onDone = function()
                setShownBoost(nil)
            end,
        }) or nil,
    })
end
