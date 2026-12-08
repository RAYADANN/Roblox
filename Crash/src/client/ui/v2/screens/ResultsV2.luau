--!strict
-- Run results (GDD 9.4, contracts §5/§14 result), V2 window. Shown after a run that did NOT
-- bounce off a gate (blocked runs get NeedRideV2, same frame and buttons).
-- One main action: AGAIN (green, heartbeat + shine). The X / backdrop close it too.
--   left  : DEPTH "412m" (rolls up) + NEW RECORD! stamp or BEST chip; the zone reached (name
--           in the zone colour, its xN cash); best combo / crits chips; NEW ZONE banner when a
--           zone was unlocked on this run (state.zoneUnlocked pending: the big celebration
--           follows in the hub).
--   right : BONES BROKEN chips (bone x count), BONES +$ and CAR PARTS +$ rows, TOTAL that
--           counts up last and punches with a burst; zone / boost multiplier chips next to it.
-- Motion: rows stagger in after the window lands (Tokens.Motion.childDelay + stagger), every
-- number rolls (outQuart), the total lands last. Nothing blocks AGAIN.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Burst = require(script.Parent.Parent.components.Burst)
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Locale = require(script.Parent.Parent.Parent.i18n.Locale)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local Stamp = require(script.Parent.Parent.components.Stamp)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    result: any, -- state.result
    bestDepth: number,
    zones: { any }?,
    zoneUnlocked: any?, -- state.zoneUnlocked (pending celebration)
    boostMult: number?, -- shop.boostMult (passes x boosts)
    unitsWidth: number,
    unitsHeight: number,
    onAgain: () -> (),
}

local WELL = WindowFrame.WELL

local function fmtMult(m: number): string
    return "x" .. (if m == math.floor(m) then tostring(m) else string.format("%.1f", m))
end

-- Pops its children in (UIScale about the AnchorPoint) after `delay`.
local function Appear(p: {
    delay: number,
    Position: UDim2,
    Size: UDim2,
    AnchorPoint: Vector2?,
    ZIndex: number?,
    children: any,
})
    local v = Motion.useAppear(p.delay, T.Motion.seq.popIn)
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = p.AnchorPoint or Vector2.new(0, 0),
        Position = p.Position,
        Size = p.Size,
        ZIndex = p.ZIndex or 4,
    }, {
        S = e("UIScale", { Scale = v }),
        Kids = e(React.Fragment, nil, p.children),
    })
end

-- Number that rolls 0 -> target after `delay` (binding), then calls onDone.
local function useCount(target: number, delay: number, dur: number?, onDone: (() -> ())?): any
    local v, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.set(0)
        anim.play({ { target, dur or T.Motion.dur.ticker, "outQuart" } }, delay, onDone)
    end, { target })
    return v
end

local function MoneyRow(p: {
    label: string,
    value: number,
    delay: number,
    y: number,
    x: number,
    w: number,
})
    local v = useCount(p.value, p.delay + 0.05)
    return e(Appear, {
        delay = p.delay,
        Position = UDim2.fromOffset(p.x, p.y),
        Size = UDim2.fromOffset(p.w, T.Results.rowH),
    }, {
        L = e(StrokeText, {
            text = p.label,
            role = "subtitle",
            optical = true,
            alignX = Enum.TextXAlignment.Left,
            Size = UDim2.fromScale(0.62, 1),
            ZIndex = 5,
        }),
        V = e(StrokeText, {
            text = v:map(function(n: number)
                return "+$" .. Util.commas(n)
            end),
            role = "cardName",
            optical = true,
            gradient = T.Grad.cash,
            alignX = Enum.TextXAlignment.Right,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 5,
        }),
    })
end

local function Total(p: {
    value: number,
    delay: number,
    x: number,
    y: number,
    w: number,
    chips: { { text: string, colors: { Color3 } } },
})
    local punch, punchAnim = Motion.useValue(1)
    local landed, setLanded = React.useState(false)
    local v = useCount(p.value, p.delay, 0.8, function()
        punchAnim.play(T.Motion.seq.punch)
        setLanded(true)
    end)
    local h = T.Results.totalH
    local chipKids: { [string]: any } = {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, T.Space.xs),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for i, c in p.chips do
        chipKids["C" .. i] = e(Pill.Component, {
            text = c.text,
            role = "tag",
            colors = c.colors,
            height = 28,
            LayoutOrder = i,
        })
    end
    return e(Appear, {
        delay = p.delay - 0.1,
        Position = UDim2.fromOffset(p.x, p.y),
        Size = UDim2.fromOffset(p.w, h),
    }, {
        Label = e(StrokeText, {
            text = "TOTAL",
            role = "cardName",
            optical = true,
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(90, 30),
            ZIndex = 5,
        }),
        Value = e(StrokeText, {
            text = v:map(function(n: number)
                return "+$" .. Util.commas(n)
            end),
            role = "windowTitle",
            optical = true,
            gradient = T.Grad.cash,
            alignX = Enum.TextXAlignment.Left,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 96, 0.5, 0),
            Size = UDim2.new(1, -96, 0, 60),
            scale = punch,
            ZIndex = 6,
        }),
        Chips = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(p.w * 0.45, 30),
            ZIndex = 6,
        }, chipKids),
        Burst = landed and p.value > 0 and e(Burst, {
            size = 180,
            color = T.Color.green,
            Position = UDim2.new(0, 200, 0.5, 0),
            ZIndex = 7,
        }) or nil,
    })
end

return function(p: Props)
    local clock = Clock.use()
    local M = T.Motion
    local r = p.result or {}
    local d0 = M.childDelay
    local st = M.stagger
    local depthV = useCount(r.depth or 0, d0 + 0.05, 0.7)

    local pad = T.Space.m
    local lx = WELL.l + pad
    local lw = math.floor(WELL.w * T.Results.colW) - pad
    local lcx = lx + lw / 2
    local rx = lx + lw + T.Space.m
    local rw = WELL.r - pad - rx
    local y0 = WELL.t + T.Space.s

    local zi = r.zoneIndex or 1
    local z = p.zones and p.zones[zi]
    local zc = T.ZoneColor[zi] or T.Color.white
    local zoneName = if z then string.upper(z.name) else ("ZONE " .. tostring(zi))
    local isRecord = r.isRecord == true

    -- bone chips
    local bones = r.boneList or {}
    local boneKids: { [string]: any } = {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Wraps = true,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Top,
            Padding = UDim.new(0, T.Space.xs),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for i, b in bones do
        if i > 8 then
            break
        end
        local name = Locale.t("bone_" .. tostring(b.bone))
        if string.sub(name, 1, 5) == "bone_" then
            name = tostring(b.bone)
        end
        boneKids["B" .. i] = e(Appear, {
            delay = d0 + 0.2 + i * st,
            Position = UDim2.new(),
            Size = UDim2.fromOffset(
                Pill.width(string.upper(name) .. " x" .. tostring(b.count), "tag", T.Space.s),
                T.Results.boneChipH
            ),
        }, {
            P = e(Pill.Component, {
                text = string.upper(name) .. " x" .. tostring(b.count),
                role = "tag",
                colors = { Color3.fromRGB(255, 248, 226), Color3.fromRGB(226, 190, 120) },
                textGradient = T.Grad.white,
                height = T.Results.boneChipH,
            }),
        })
    end
    -- Appear frames inside a list layout: the layout positions them, sizes are fixed above
    if #bones == 0 then
        boneKids.None = e(StrokeText, {
            text = "NO BONES BROKEN?! GO FASTER!",
            role = "subtitle",
            font = T.Font.body,
            alignX = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 26),
        })
    end

    local chips = {}
    if z and (z.moneyMult or 1) > 1 then
        table.insert(chips, {
            text = zoneName .. " " .. fmtMult(z.moneyMult),
            colors = { zc:Lerp(Color3.new(1, 1, 1), 0.2), zc:Lerp(Color3.new(0, 0, 0), 0.35) },
        })
    end
    if (p.boostMult or 1) > 1 then
        table.insert(chips, {
            text = "BOOST " .. fmtMult(p.boostMult or 1),
            colors = { T.Color.chipTop, T.Color.chipBottom },
        })
    end

    local zu = p.zoneUnlocked
    local zuName = zu and string.upper(zu.zoneNameEn or zu.zoneName or "") or ""
    local zuColor: Color3 = if zu
        then (T.ZoneColor[zu.zoneIndex] or T.Color.white)
        else T.Color.white

    local faceY = WELL.b - T.Space.xl + T.Space.xxs
    local btnW = 280

    return e(WindowFrame.Component, {
        icon = "icon_bone",
        title = "CRASHED!",
        subtitle = "LOOK WHAT YOU BROKE",
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onAgain,
    }, {
        -- left column ------------------------------------------------------------------
        LeftBg = e(InkPanel, {
            Position = UDim2.fromOffset(lx - T.Space.xs, y0 - T.Space.xs),
            Size = UDim2.fromOffset(lw + T.Space.s, WELL.b - y0 - T.Space.s),
            radius = 18,
            transparency = 0.35,
            rim = zc,
            rimTransparency = 0.5,
            ZIndex = 2,
        }),
        DepthTag = e(Appear, {
            delay = d0,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(lcx, y0 + T.Space.xs),
            Size = UDim2.fromOffset(lw, 92),
        }, {
            T = e(StrokeText, {
                text = "DEPTH",
                role = "tag",
                Size = UDim2.new(1, 0, 0, 18),
                ZIndex = 5,
            }),
            V = e(StrokeText, {
                text = depthV:map(function(n: number)
                    return Util.commas(n) .. "m"
                end),
                size = 64,
                stroke = 6,
                depth = 5,
                optical = true,
                gradient = T.Grad.depth,
                Position = UDim2.fromOffset(0, 24),
                Size = UDim2.new(1, 0, 0, 64),
                ZIndex = 5,
            }),
        }),
        Record = if isRecord
            then e(Stamp, {
                text = "NEW RECORD!",
                size = 34,
                gradient = T.Grad.gold,
                Position = UDim2.fromOffset(lcx, y0 + 124),
                Rotation = -5,
                delay = d0 + 0.75,
                ZIndex = 8,
            })
            else e(Appear, {
                delay = d0 + 0.3,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(lcx, y0 + 124),
                Size = UDim2.fromOffset(lw, 32),
            }, {
                P = e(Pill.Component, {
                    text = "BEST " .. Util.commas(math.max(p.bestDepth, r.depth or 0)) .. "m",
                    role = "tag",
                    colors = { Color3.fromRGB(60, 140, 255), Color3.fromRGB(20, 60, 170) },
                    height = 30,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                }),
            }),
        Zone = e(Appear, {
            delay = d0 + st * 3,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, y0 + 176),
            Size = UDim2.fromOffset(lw, 40),
        }, {
            P = e(Pill.Component, {
                text = zoneName,
                role = "price",
                colors = { zc:Lerp(Color3.new(1, 1, 1), 0.25), zc:Lerp(Color3.new(0, 0, 0), 0.35) },
                height = 38,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
            }),
        }),
        Stats = e(Appear, {
            delay = d0 + st * 5,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, y0 + 224),
            Size = UDim2.fromOffset(lw, 30),
        }, {
            L = e("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, T.Space.xs),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
            Combo = e(Pill.Component, {
                text = "COMBO x" .. tostring(r.bestCombo or 0),
                colors = { T.Color.plateTop, T.Color.plateBottom },
                height = 28,
                LayoutOrder = 1,
            }),
            Crits = (r.crits or 0) > 0
                    and e(Pill.Component, {
                        text = tostring(r.crits) .. " CRIT" .. (if r.crits == 1 then "" else "S"),
                        colors = { Color3.fromRGB(255, 150, 90), Color3.fromRGB(200, 40, 40) },
                        height = 28,
                        LayoutOrder = 2,
                    })
                or nil,
        }),
        NewZone = zu and e(Appear, {
            delay = d0 + 1.1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(lcx, y0 + 296),
            Size = UDim2.fromOffset(lw - T.Space.xs, 66),
        }, {
            B = e(InkPanel, {
                Size = UDim2.fromScale(1, 1),
                radius = 16,
                colors = {
                    zuColor:Lerp(Color3.new(1, 1, 1), 0.15),
                    zuColor:Lerp(Color3.new(0, 0, 0), 0.45),
                },
                rim = zuColor:Lerp(Color3.new(1, 1, 1), 0.6),
                ZIndex = 6,
            }, {
                Shine = e("Frame", {
                    BackgroundColor3 = T.Color.white,
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 7,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
                    G = e("UIGradient", {
                        Rotation = 20,
                        Transparency = M.shineSeq,
                        Offset = Motion.shine(clock),
                    }),
                }),
                T1 = e(StrokeText, {
                    text = "NEW ZONE UNLOCKED!",
                    role = "tag",
                    gradient = T.Grad.gold,
                    Position = UDim2.fromOffset(0, 6),
                    Size = UDim2.new(1, 0, 0, 18),
                    ZIndex = 8,
                }),
                T2 = e(StrokeText, {
                    text = zuName,
                    size = Util.fitSize(zuName, { 34, 24 }, T.FontEnum.title, lw - 40),
                    stroke = 4,
                    depth = 3,
                    optical = true,
                    Position = UDim2.fromOffset(0, 24),
                    Size = UDim2.new(1, 0, 0, 36),
                    ZIndex = 8,
                }),
            }),
        }) or nil,
        -- right column -------------------------------------------------------------------
        BonesHead = e(Appear, {
            delay = d0 + st,
            Position = UDim2.fromOffset(rx, y0),
            Size = UDim2.fromOffset(rw, 24),
        }, {
            T = e(StrokeText, {
                text = "BONES BROKEN: " .. Util.commas(r.bones or 0),
                role = "cardName",
                optical = true,
                gradient = T.Grad.bone,
                alignX = Enum.TextXAlignment.Left,
                ZIndex = 5,
            }),
        }),
        BoneChips = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(rx, y0 + 36),
            Size = UDim2.fromOffset(rw, 2 * T.Results.boneChipH + T.Space.xs),
            ZIndex = 4,
        }, boneKids),
        BonesMoney = e(MoneyRow, {
            label = "BONES",
            value = r.boneCoins or 0,
            delay = d0 + 0.45,
            x = rx,
            y = y0 + 120,
            w = rw,
        }),
        PartsMoney = e(MoneyRow, {
            label = "CAR PARTS (" .. tostring(r.carParts or 0) .. ")",
            value = r.carCoins or 0,
            delay = d0 + 0.6,
            x = rx,
            y = y0 + 120 + T.Results.rowH + T.Space.xxs,
            w = rw,
        }),
        Rule = e("Frame", {
            BackgroundColor3 = T.Color.plateRim,
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(rx, y0 + 202),
            Size = UDim2.fromOffset(rw, 3),
            ZIndex = 4,
        }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
        Total = e(Total, {
            value = r.coins or 0,
            delay = d0 + 0.85,
            x = rx,
            y = y0 + 212,
            w = rw,
            chips = chips,
        }),
        Again = e(BuyButton.Component, {
            art = "btn_green",
            text = "AGAIN!",
            width = btnW,
            faceCenter = Vector2.new(rx + rw / 2, faceY),
            pulse = Motion.heartbeat(clock),
            shine = true,
            ZIndex = 8,
            onClick = p.onAgain,
        }),
    })
end
