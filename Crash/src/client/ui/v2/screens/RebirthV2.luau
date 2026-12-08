--!strict
-- Rebirth window (GDD-core-v3 §10.2): what the next rebirth costs, the condition (reach
-- zone RequireZone once), the money multiplier before -> after, what it unlocks (case,
-- Drill), and what resets / what stays. One main action: REBIRTH (green when possible,
-- red with the reason otherwise). State: rebirths, rebirthCost, rebirthZoneReached,
-- rebirthMult, drill, coins; static table from Data (Balance.Rebirth).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Icon = require(script.Parent.Parent.components.Icon)
local Img = require(script.Parent.Parent.components.Img)
local Lock = require(script.Parent.Parent.components.Lock)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    rebirths: number,
    rebirthCost: number?,
    zoneReached: boolean,
    rebirthMult: number,
    coins: number,
    zoneName: string, -- name of the required zone
    unitsWidth: number,
    unitsHeight: number,
    onRebirth: () -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL

local function fmtMult(m: number): string
    return "x"
        .. (if m == math.floor(m) then string.format("%.1f", m) else string.format("%.1f", m))
end

-- One list row: coloured dot + body text.
local function row(text: string, color: Color3, x: number, y: number, w: number, order: number)
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, 26),
        ZIndex = 6,
        LayoutOrder = order,
    }, {
        Dot = e("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = color,
            ZIndex = 6,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e(
                "UIStroke",
                { Thickness = 2, Color = T.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
        }),
        L = e(StrokeText, {
            text = text,
            role = "subtitle",
            font = T.Font.body,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(24, 0),
            Size = UDim2.new(1, -24, 1, 0),
            ZIndex = 6,
        }),
    })
end

return function(p: Props)
    local clock = Clock.use()
    local nextR = p.rebirths + 1
    local maxed = p.rebirthCost == nil
    local info = Data.rebirthInfo(nextR)
    local afterMult = info.mult
    local cost = p.rebirthCost or 0
    local canAfford = p.coins >= cost
    local can = not maxed and p.zoneReached and canAfford

    local pad = T.Space.l
    local leftW = math.floor(WELL.w * 0.4)
    local lcx = WELL.l + leftW / 2 + T.Space.s
    local rx = WELL.l + leftW + T.Space.m
    local rw = WELL.r - pad - rx

    -- left column
    local badge = 150
    local badgeCY = WELL.t + pad + badge / 2
    local labelY = badgeCY + badge / 2 + T.Space.xs
    local multY = labelY + T.Text.h1 + T.Space.s

    -- right column lists
    local colW = math.floor((rw - T.Space.m) / 2)
    local listTop = WELL.t + pad
    local headH = 30
    local rowStep = 30
    local resets = { "Cash", "Vehicle upgrades" }
    local keeps = { "Vehicles & garage", "Index & records", "LUCKY bars", "Robux items" }
    local unlocks: { { text: string, color: Color3 } } = {}
    if info.unlocksCase then
        local rar = Data.caseRarity(info.unlocksCase)
        table.insert(unlocks, {
            text = Data.caseName(info.unlocksCase) .. " case",
            color = (T.Rarity[rar] or T.Rarity.Common).main,
        })
    else
        local nextCase, at = Data.nextCaseUnlock(p.rebirths)
        if nextCase and at then
            local rar = Data.caseRarity(nextCase)
            table.insert(unlocks, {
                text = Data.caseName(nextCase) .. " case at R" .. tostring(at),
                color = (T.Rarity[rar] or T.Rarity.Common).main,
            })
        end
    end
    local drillAt, drillRank = Data.nextDrill(nextR)
    if drillAt and drillRank then
        table.insert(unlocks, {
            text = if drillAt == nextR
                then "DRILL: +" .. tostring(drillRank) .. " gate rank for all rides"
                else "DRILL +" .. tostring(drillRank) .. " rank at R" .. tostring(drillAt),
            color = Color3.fromRGB(255, 140, 40),
        })
    end
    local unlockTop = listTop + headH + T.Space.xs + #keeps * rowStep + T.Space.s

    local kids: { [string]: any } = {}
    -- left: badge + label + multiplier
    kids.Rays = e(Img, {
        image = "fx_rays",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(lcx, badgeCY),
        Size = UDim2.fromOffset(badge * 1.7, badge * 1.7),
        ImageColor3 = Color3.fromRGB(150, 255, 170),
        ImageTransparency = 0.3,
        Rotation = Motion.spin(clock, -16),
        ZIndex = 2,
    })
    kids.Glow = e(Img, {
        image = "fx_glow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(lcx, badgeCY),
        Size = UDim2.fromOffset(badge * 1.2, badge * 1.2),
        ImageColor3 = Color3.fromRGB(170, 255, 190),
        ImageTransparency = 0.1,
        ZIndex = 3,
    })
    kids.Icon = e(Icon, {
        image = "icon_rebirth",
        size = badge,
        fill = true,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(lcx, badgeCY),
        Rotation = Motion.wiggle(clock, T.Motion.wigglePeriod),
        ZIndex = 4,
    })
    kids.Label = e(StrokeText, {
        text = if maxed then "MAX REBIRTH" else "REBIRTH " .. tostring(nextR),
        role = "featureName",
        optical = true,
        gradient = T.Grad.gold,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.fromOffset(lcx, labelY),
        Size = UDim2.fromOffset(leftW, T.Text.h1),
        ZIndex = 6,
    })
    if not maxed then
        local fromText = fmtMult(p.rebirthMult)
        local toText = fmtMult(afterMult)
        local role = T.TextRole.featureName
        local fw = Util.textWidth(fromText, T.Text.h2, T.FontEnum.title) + 8
        local aw = 34
        local tw = Util.textWidth(toText, role.size, T.FontEnum.title) + role.stroke * 2
        local gx = lcx - (fw + aw + tw) / 2
        kids.From = e(StrokeText, {
            text = fromText,
            size = T.Text.h2,
            optical = true,
            gradient = { Color3.fromRGB(220, 220, 235), Color3.fromRGB(150, 150, 175) },
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(gx, multY + 5),
            Size = UDim2.fromOffset(fw, T.Text.h2),
            ZIndex = 6,
        })
        kids.Arrow = e(StrokeText, {
            text = ">",
            size = T.Text.h2,
            optical = true,
            gradient = T.Grad.gold,
            Position = UDim2.fromOffset(gx + fw, multY + 5),
            Size = UDim2.fromOffset(aw, T.Text.h2),
            ZIndex = 6,
        })
        kids.To = e(StrokeText, {
            text = toText,
            role = "featureName",
            optical = true,
            gradient = T.Grad.cash,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(gx + fw + aw, multY),
            Size = UDim2.fromOffset(tw, role.size),
            ZIndex = 6,
        })
        kids.Cash = e(StrokeText, {
            text = "CASH FOREVER",
            role = "tag",
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(lcx, multY + T.Text.h1 + T.Space.xxs),
            Size = UDim2.fromOffset(leftW, 18),
            ZIndex = 6,
        })
    end

    -- right: RESETS / KEEPS lists side by side
    local function list(
        key: string,
        title: string,
        colors: { Color3 },
        items: { string },
        dot: Color3,
        x: number
    )
        kids[key .. "Head"] = e(Pill.Component, {
            text = title,
            role = "price",
            colors = colors,
            height = headH,
            Position = UDim2.fromOffset(x, listTop),
            ZIndex = 6,
        })
        for i, it in items do
            kids[key .. i] =
                row(it, dot, x + 4, listTop + headH + T.Space.xs + (i - 1) * rowStep, colW, i)
        end
    end
    list(
        "Resets",
        "RESETS",
        { Color3.fromRGB(255, 110, 110), Color3.fromRGB(170, 20, 40) },
        resets,
        Color3.fromRGB(255, 80, 80),
        rx
    )
    list(
        "Keeps",
        "KEEPS",
        { T.Color.green, T.Color.greenDark },
        keeps,
        T.Color.green,
        rx + colW + T.Space.m
    )

    -- unlocks + condition
    if #unlocks > 0 then
        kids.UnlockHead = e(Pill.Component, {
            text = "UNLOCKS",
            role = "price",
            colors = { T.Color.chipTop, T.Color.chipBottom },
            height = headH,
            Position = UDim2.fromOffset(rx, unlockTop),
            ZIndex = 6,
        })
        for i, u in unlocks do
            kids["Unlock" .. i] = row(
                u.text,
                u.color,
                rx + 4,
                unlockTop + headH + T.Space.xs + (i - 1) * rowStep,
                rw,
                i
            )
        end
    end

    -- main action
    local btnW = 300
    local faceY = WELL.b - T.Space.xl
    local btnText, art
    if maxed then
        btnText, art = "MAXED OUT", "btn_red"
    elseif not p.zoneReached then
        btnText, art = "REACH " .. string.upper(p.zoneName), "btn_red"
    else
        btnText, art = "REBIRTH $" .. Data.short(cost), if canAfford then "btn_green" else "btn_red"
    end
    -- the label always uses the price role; the button grows to fit it (face = ~74 % of the art)
    btnW = math.max(
        btnW,
        math.ceil((Util.textWidth(btnText, T.TextRole.price.size, T.FontEnum.title) + 16) / 0.74)
    )
    local role = "price"
    kids.Go = e(BuyButton.Component, {
        art = art,
        text = btnText,
        role = role,
        width = btnW,
        faceCenter = Vector2.new(WELL.l + WELL.w / 2, faceY),
        pulse = if can then Motion.heartbeat(clock) else nil,
        shine = can,
        ZIndex = 8,
        onClick = p.onRebirth,
    })
    if not maxed and not p.zoneReached then
        kids.ZoneLock = e(Lock, {
            size = 40,
            color = T.ZoneColor[Data.rebirthRequireZone()] or T.Color.white,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(WELL.l + WELL.w / 2 - btnW / 2 - 6, faceY - 18),
            Rotation = -12,
            ZIndex = 9,
        })
    end

    return e(WindowFrame.Component, {
        icon = "icon_rebirth",
        title = "REBIRTH",
        subtitle = "START OVER, EARN MORE FOREVER",
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
