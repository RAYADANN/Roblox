--!strict
-- Zone unlocked celebration (GDD 14.2, contracts §8/§10: state.zoneUnlocked {zoneIndex,
-- zoneName, zoneNameEn, reward{coins}} held until ackZoneUnlocked()). A rare, festive moment,
-- so it takes the whole screen, layered like the VFX spec:
--   flash -> giant ray burst in the zone colour (two layers, counter-rotating) + glow ->
--   "NEW ZONE!" stamp -> zone name slams in (zone gradient, 72) -> chips pop in staggered:
--   ZONE N OF 8, xN CASH, the gate rarity that was smashed (rarity colours), +$ reward ->
--   AWESOME! (green, heartbeat + shine) = ack. Sparkles twinkle around the name.
-- Code-drawn except the fx sprites (rays / glow / sparkle). Exit: ease-in shrink + fade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Burst = require(script.Parent.Parent.components.Burst)
local Clock = require(script.Parent.Parent.Clock)
local Img = require(script.Parent.Parent.components.Img)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local Stamp = require(script.Parent.Parent.components.Stamp)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    zone: any,
    zones: { any }?,
    unitsWidth: number,
    unitsHeight: number,
    onClose: () -> (),
}

local Z = T.ZoneCelebration

local function fmtMult(m: number): string
    return "x" .. (if m == math.floor(m) then tostring(m) else string.format("%.1f", m))
end

local function PopChip(p: { delay: number, children: any, w: number, LayoutOrder: number })
    local v = Motion.useAppear(p.delay, T.Motion.seq.reveal)
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(p.w, 40),
        LayoutOrder = p.LayoutOrder,
    }, {
        S = e("UIScale", { Scale = v }),
        K = e(React.Fragment, nil, p.children),
    })
end

return function(p: Props)
    local clock = Clock.use()
    local M = T.Motion
    local closing = Motion.useClosing()
    local z = p.zone or {}
    local idx = z.zoneIndex or 1
    local info = p.zones and p.zones[idx]
    local zc = T.ZoneColor[idx] or T.Color.white
    local name = string.upper(z.zoneNameEn or (info and info.name) or z.zoneName or "")
    local cx, cy = p.unitsWidth / 2, p.unitsHeight * Z.nameY
    local dim, dimAnim = Motion.useValue(0)
    local flash, flashAnim = Motion.useValue(1)
    local rays, raysAnim = Motion.useValue(0)
    local all, allAnim = Motion.useValue(1)
    React.useEffect(function()
        if closing then
            allAnim.play(M.seq.close)
            dimAnim.to(0, M.dur.close, "inQuad")
        else
            dimAnim.to(1, M.dur.dim, "outQuad")
            flashAnim.set(0.1)
            flashAnim.to(1, 0.5, "outCubic", 0.05)
            raysAnim.play({ { 1.12, 0.35, "outCubic" }, { 1, 0.25, "inOutSine" } }, 0.05)
        end
    end, { closing })

    local chips: { [string]: any } = {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, T.Space.s),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    local list = {}
    if info and (info.moneyMult or 1) > 1 then
        table.insert(list, {
            text = fmtMult(info.moneyMult) .. " CASH",
            colors = { T.Color.green, T.Color.greenDark },
        })
    end
    local need = info and info.needRarity and T.Rarity[info.needRarity]
    if need then
        table.insert(list, {
            text = need.label .. " GATE SMASHED",
            colors = { need.main, need.dark },
            grad = need.grad,
        })
    end
    local coins = z.reward and z.reward.coins
    if coins and coins > 0 then
        table.insert(list, {
            text = "+$" .. Util.commas(coins),
            colors = { T.Color.pill, T.Color.pill },
            grad = T.Grad.cash,
        })
    end
    for i, c in list do
        local w = Pill.width(c.text, "price", T.Space.s)
        chips["C" .. i] = e(PopChip, { delay = 0.55 + i * 0.09, w = w, LayoutOrder = i }, {
            P = e(Pill.Component, {
                text = c.text,
                role = "price",
                colors = c.colors,
                textGradient = c.grad,
                height = 40,
            }),
        })
    end

    local sparkles: { [string]: any } = {}
    for i = 1, 8 do
        local a = i / 8 * math.pi * 2 + 0.4
        local rx, ry = 330 + (i % 3) * 30, 120 + (i % 2) * 40
        sparkles["S" .. i] = e(Img, {
            image = "fx_sparkle",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(cx + math.cos(a) * rx, cy + math.sin(a) * ry),
            Size = Motion.twinkle(clock, 1.8 + (i % 3) * 0.4, i * 0.37):map(function(k: number)
                local s = 26 + (i % 3) * 10
                return UDim2.fromOffset(s * k, s * k)
            end),
            Rotation = Motion.spin(clock, 90, i * 20),
            ImageColor3 = zc:Lerp(Color3.new(1, 1, 1), 0.6),
            ZIndex = 8,
        })
    end
    local nameSize = Util.fitSize(name, { 72, 54 }, T.FontEnum.title, p.unitsWidth - 120)

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 40,
    }, {
        Dim = e("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = T.Color.dim,
            BackgroundTransparency = dim:map(function(v: number)
                return 1 - 0.72 * v
            end),
            Position = UDim2.fromOffset(-T.Window.bleed, -T.Window.bleed),
            Size = UDim2.new(1, T.Window.bleed * 2, 1, T.Window.bleed * 2),
            Active = true,
            ZIndex = 1,
        }),
        Flash = e("Frame", {
            BackgroundColor3 = zc:Lerp(Color3.new(1, 1, 1), 0.7),
            BackgroundTransparency = flash,
            Position = UDim2.fromOffset(-T.Window.bleed, -T.Window.bleed),
            Size = UDim2.new(1, T.Window.bleed * 2, 1, T.Window.bleed * 2),
            ZIndex = 20,
        }),
        Stage = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(1, 1),
            ZIndex = 2,
        }, {
            S = e("UIScale", { Scale = all }),
            Rays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(cx, cy),
                Size = rays:map(function(v: number)
                    return UDim2.fromOffset(Z.rays * v, Z.rays * v)
                end),
                ImageColor3 = zc,
                ImageTransparency = 0.2,
                Rotation = Motion.spin(clock, 9),
                ZIndex = 2,
            }),
            Rays2 = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(cx, cy),
                Size = rays:map(function(v: number)
                    return UDim2.fromOffset(Z.rays * 0.7 * v, Z.rays * 0.7 * v)
                end),
                ImageColor3 = zc:Lerp(Color3.new(1, 1, 1), 0.6),
                ImageTransparency = 0.35,
                Rotation = Motion.spin(clock, -14, 7),
                ZIndex = 3,
            }),
            Glow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(cx, cy),
                Size = UDim2.fromOffset(Z.rays * 0.75, Z.rays * 0.5),
                ImageColor3 = zc,
                ImageTransparency = 0.1,
                ZIndex = 4,
            }),
            Burst = e(Burst, {
                size = 420,
                color = zc:Lerp(Color3.new(1, 1, 1), 0.4),
                Position = UDim2.fromOffset(cx, cy),
                count = 12,
                ZIndex = 9,
            }),
            Sparkles = e(React.Fragment, nil, sparkles),
            NewZone = e(Stamp, {
                text = "NEW ZONE!",
                size = 54,
                gradient = T.Grad.gold,
                Position = UDim2.fromOffset(cx, cy - 96),
                Rotation = -4,
                delay = 0.12,
                ZIndex = 12,
            }),
            Index = e(Stamp, {
                text = "ZONE " .. tostring(idx) .. " OF " .. tostring(
                    if p.zones then #p.zones else 8
                ),
                size = 24,
                gradient = T.Grad.white,
                Position = UDim2.fromOffset(cx, cy - 46),
                delay = 0.22,
                from = 1.4,
                ZIndex = 12,
            }),
            Name = e(Stamp, {
                text = name,
                size = nameSize,
                gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.6), zc },
                Position = UDim2.fromOffset(cx, cy + 16),
                delay = 0.3,
                from = 2.2,
                ZIndex = 13,
            }),
            Chips = e("Frame", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(cx, cy + 92),
                Size = UDim2.fromOffset(p.unitsWidth, 44),
                ZIndex = 12,
            }, chips),
            Btn = e(PlateButton, {
                text = "AWESOME!",
                tone = "green",
                role = "price",
                width = Z.btnW,
                height = Z.btnH,
                shine = true,
                pulse = Motion.heartbeat(clock),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(cx, cy + 172),
                ZIndex = 14,
                onClick = p.onClose,
            }),
        }),
    })
end
