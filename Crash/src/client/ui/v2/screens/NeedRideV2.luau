--!strict
-- "Need a <RARITY> ride" (GDD-core-v3 §9.2): shown instead of the results after a run that
-- bounced off a rarity gate (result.blockedGate / needRarity).
-- One main action: GET <RARITY> -> Case Shop focused on the case that sells that rarity.
-- Secondary: AGAIN (close results). Left: the locked gate (rarity-coloured padlock on a
-- sunburst) with the zone name and its cash multiplier; right: headline + run summary.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Icon = require(script.Parent.Parent.components.Icon)
local Img = require(script.Parent.Parent.components.Img)
local Lock = require(script.Parent.Parent.components.Lock)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    needRarity: string,
    zoneIndex: number,
    zoneName: string,
    moneyMult: number?,
    depth: number,
    coins: number,
    unitsWidth: number,
    unitsHeight: number,
    compact: boolean?, -- not the first block at this gate: compact strip, no window
    onGet: () -> (),
    onAgain: () -> (),
}

local WELL = WindowFrame.WELL

local function fmtMult(m: number): string
    local s = if m == math.floor(m) then tostring(m) else string.format("%.1f", m)
    return "x" .. s
end

-- Compact strip (contracts §28: full screen only the FIRST time per gate). Bottom-centre
-- plate, no dim: padlock badge in the rarity colour, "NEED AN UNCOMMON RIDE", the run's
-- depth and cash, GET (main, shines) and AGAIN. Slides up with a small overshoot, leaves
-- with an ease-in slide down (window presence).
local function Strip(p: Props)
    local M = T.Motion
    local clock = Clock.use()
    local closing = Motion.useClosing()
    local r = T.Rarity[p.needRarity] or T.Rarity.Uncommon
    local y, yAnim = Motion.useValue(160)
    local lockPop = Motion.useAppear(0.12, M.seq.reveal)
    React.useEffect(function()
        if closing then
            yAnim.to(160, M.dur.close, "inCubic")
        else
            yAnim.to(0, M.dur.open, "outBackSoft")
        end
    end, { closing })
    local w, h = 760, 92
    local head = "NEED " .. Data.article(r.label) .. " " .. r.label .. " RIDE!"
    local stats = Util.commas(p.depth) .. "m   +$" .. Util.commas(p.coins)
    local btnW = 196
    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = y:map(function(v: number)
            return UDim2.new(0.5, 0, 1, -T.Space.l + v)
        end),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = T.Color.white,
        ZIndex = 20,
    }, {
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
        Edge = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 1, -8),
            ZIndex = 21,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
            S = e("UIStroke", { Thickness = 2.5, Color = r.main, Transparency = 0.1 }),
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(52, h / 2 - 8),
            Size = UDim2.fromOffset(150, 150),
            ImageColor3 = r.light,
            ImageTransparency = 0.3,
            Rotation = Motion.spin(clock, 14),
            ZIndex = 21,
        }),
        Lock = e(Lock, {
            size = 64,
            color = r.light,
            dark = r.dark,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(52, h / 2 - 8),
            Rotation = Motion.wiggle(clock, M.wigglePeriod),
            ZIndex = 22,
        }, { Sc = e("UIScale", { Scale = lockPop }) }),
        Head = e(StrokeText, {
            text = head,
            role = "cardName",
            gradient = r.grad,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(104, 12),
            Size = UDim2.fromOffset(w - 104 - btnW - 150 - 24, T.Text.h2 + 6),
            ZIndex = 22,
        }),
        Stats = e(StrokeText, {
            text = stats,
            role = "subtitle",
            gradient = T.Grad.cash,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(104, 16 + T.Text.h2 + 4),
            Size = UDim2.fromOffset(300, T.Text.body + 6),
            ZIndex = 22,
        }),
        Get = e(BuyButton.Component, {
            art = "btn_green",
            text = "GET " .. r.label,
            width = btnW,
            faceCenter = Vector2.new(w - 150 - T.Space.s - btnW / 2, h / 2),
            shine = true,
            ZIndex = 23,
            onClick = p.onGet,
        }),
        Again = e(PlateButton, {
            text = "AGAIN",
            width = 132,
            height = 52,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -T.Space.s, 0.5, 0),
            ZIndex = 23,
            onClick = p.onAgain,
        }),
    })
end

local function Full(p: Props)
    local clock = Clock.use()
    local M = T.Motion
    -- the padlock slams onto the gate after the window lands, then rattles every few seconds
    local slam, slamAnim = Motion.useValue(0)
    React.useEffect(function()
        slamAnim.set(1.9)
        slamAnim.play(
            { { 1, 0.16, "inQuad" }, { 1.06, 0.06, "outQuad" }, { 1, 0.08, "inOutSine" } },
            0.22
        )
    end, {})
    local r = T.Rarity[p.needRarity] or T.Rarity.Uncommon
    local zc = T.ZoneColor[p.zoneIndex] or T.Color.white
    local rarityWord = r.label

    -- columns inside the well
    local pad = T.Space.l
    local leftW = math.floor(WELL.w * 0.38)
    local lx = WELL.l + pad
    local lcx = lx + (leftW - pad) / 2
    local rx = WELL.l + leftW + T.Space.s
    local rw = WELL.r - pad - rx
    local rcx = rx + rw / 2

    -- left: gate badge
    local badge = 168
    local badgeCY = WELL.t + pad + badge / 2 + T.Space.xs
    local zoneY = badgeCY + badge / 2 + T.Space.s
    local multY = zoneY + T.TextRole.windowTitle.size * 0.8 + T.Space.s

    -- right: headline block
    local hero = T.TextRole.windowTitle
    local h1 = T.Text.h1
    local line1Y = WELL.t + pad + T.Space.xs
    local heroSize = Util.fitSize(rarityWord, { 54, 44, 34 }, T.FontEnum.title, rw)
    local line2Y = line1Y + h1 + T.Space.xs
    local line3Y = line2Y + heroSize + T.Space.xs
    local subY = line3Y + h1 + T.Space.s
    local statsY = subY + T.Text.body + T.Space.m

    local btnW = 300
    local faceY = WELL.b - T.Space.xl
    local mainText = "GET " .. rarityWord
    btnW = math.max(
        btnW,
        math.ceil((Util.textWidth(mainText, T.TextRole.price.size, T.FontEnum.title) + 16) / 0.74)
    )
    local mainRole = "price"

    local depthText = Util.commas(p.depth) .. "m"
    local cashText = "+$" .. Util.commas(p.coins)
    local multText = fmtMult(p.moneyMult or 1) .. " CASH"

    return e(WindowFrame.Component, {
        icon = "icon_depth",
        title = "BLOCKED!",
        subtitle = "YOUR RIDE BOUNCED OFF THE GATE",
        titleGradient = T.Grad.red,
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onAgain,
    }, {
        -- left column: the locked gate
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, badgeCY),
            Size = UDim2.fromOffset(badge * 1.7, badge * 1.7),
            ImageColor3 = r.light,
            ImageTransparency = 0.25,
            Rotation = Motion.spin(clock, 14),
            ZIndex = 2,
        }),
        Glow = e(Img, {
            image = "fx_glow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, badgeCY),
            Size = UDim2.fromOffset(badge * 1.25, badge * 1.25),
            ImageColor3 = r.main,
            ImageTransparency = 0.05,
            ZIndex = 3,
        }),
        Ring = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, badgeCY),
            Size = UDim2.fromOffset(badge, badge),
            BackgroundColor3 = r.dark,
            ZIndex = 4,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.card,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e("UIGradient", { Color = ColorSequence.new(r.main, r.dark), Rotation = 90 }),
            Rim = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(6, 6),
                Size = UDim2.new(1, -12, 1, -12),
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", { Thickness = 3, Color = r.light, Transparency = 0.2 }),
            }),
        }),
        Lock = e(Lock, {
            size = math.floor(badge * 0.56),
            color = r.light,
            dark = r.dark,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, badgeCY - 2),
            Rotation = Motion.wiggle(clock, M.wigglePeriod, 1.5),
            ZIndex = 6,
        }, { Sc = e("UIScale", { Scale = slam }) }),
        Zone = e(StrokeText, {
            text = string.upper(p.zoneName),
            role = "windowTitle",
            size = Util.fitSize(
                string.upper(p.zoneName),
                { 44, 34, 24 },
                T.FontEnum.title,
                leftW - pad
            ),
            gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.5), zc },
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(lcx, zoneY),
            Size = UDim2.fromOffset(leftW, 44),
            ZIndex = 6,
        }),
        Mult = e(Pill.Component, {
            text = multText,
            role = "price",
            colors = { T.Color.green, T.Color.greenDark },
            height = 36,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(lcx, multY),
            ZIndex = 6,
        }),
        -- right column: headline
        L1 = e(StrokeText, {
            text = "NEED " .. Data.article(rarityWord),
            role = "featureName",
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(rcx, line1Y),
            Size = UDim2.fromOffset(rw, h1),
            ZIndex = 6,
        }),
        L2 = e(StrokeText, {
            text = rarityWord,
            size = heroSize,
            stroke = hero.stroke,
            depth = hero.depth,
            gradient = r.grad,
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(rcx, line2Y),
            Size = UDim2.fromOffset(rw, heroSize),
            Rotation = -2,
            ZIndex = 6,
        }),
        L3 = e(StrokeText, {
            text = "RIDE!",
            role = "featureName",
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(rcx, line3Y),
            Size = UDim2.fromOffset(rw, h1),
            ZIndex = 6,
        }),
        Sub = e(StrokeText, {
            text = "to smash the " .. p.zoneName .. " gate and dig deeper",
            role = "subtitle",
            font = T.Font.body,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(rcx, subY),
            Size = UDim2.fromOffset(rw, T.Text.body + T.Space.xxs),
            ZIndex = 6,
        }),
        -- run summary chips (depth, cash earned), centred as one group
        Stats = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(rcx, statsY),
            Size = UDim2.fromOffset(rw, 40),
            ZIndex = 6,
        }, {
            L = e("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, T.Space.m + T.Space.xs),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
            Depth = e("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(Pill.width(depthText, "price", T.Space.s) + 20, 40),
                LayoutOrder = 1,
            }, {
                P = e(Pill.Component, {
                    text = depthText,
                    role = "price",
                    colors = { Color3.fromRGB(60, 140, 255), Color3.fromRGB(20, 60, 170) },
                    textGradient = T.Grad.depth,
                    height = 34,
                    padX = T.Space.s,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.fromScale(1, 0.5),
                }),
                I = e(Icon, {
                    image = "icon_depth",
                    size = 44,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, -6, 0.5, 0),
                    ZIndex = 3,
                }),
            }),
            Cash = e("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(Pill.width(cashText, "price", T.Space.s) + 20, 40),
                LayoutOrder = 2,
            }, {
                P = e(Pill.Component, {
                    text = cashText,
                    role = "price",
                    colors = { T.Color.pill, T.Color.pill },
                    textGradient = T.Grad.cash,
                    height = 34,
                    padX = T.Space.s,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.fromScale(1, 0.5),
                }),
                I = e(Icon, {
                    image = "icon_cash",
                    size = 44,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, -6, 0.5, 0),
                    ZIndex = 3,
                }),
            }),
        }),
        -- actions: main (green, pulsing) + AGAIN (plate)
        Get = e(BuyButton.Component, {
            art = "btn_green",
            text = mainText,
            role = mainRole,
            width = btnW,
            faceCenter = Vector2.new(rcx - 80, faceY),
            pulse = Motion.heartbeat(clock),
            shine = true,
            ZIndex = 8,
            onClick = p.onGet,
        }),
        Again = e(PlateButton, {
            text = "AGAIN",
            width = 150,
            height = 56,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(rcx + btnW / 2 + 10, faceY),
            ZIndex = 8,
            onClick = p.onAgain,
        }),
    })
end

return function(p: Props)
    if p.compact then
        return e(Strip, p)
    end
    return e(Full, p)
end
