--!strict
-- Daily rewards (monetization-v1 §4.1 + contracts §29): 7-day streak calendar. Claim once
-- per day (reset 00:00 UTC), missing a day restarts at day 1. Day 7 of the FIRST cycle is a
-- free Golden Trophy; later cycles give 2 N cash + x2 Cash 60 min.
-- Layout: 6 day tiles + a wide day-7 tile (Exclusive art) in one row; under it the streak
-- line and the one main action: CLAIM DAY N (green, heartbeat + shine) or the countdown to
-- the next reward.
-- Data (store): daily = { day 1..7 (claimable: the day to claim; else the day claimed
-- today), streak, claimable, firstCycle, nextResetAt, days = { {RewardView} x7 } } -> the
-- tiles show exactly what the server will give (Catalog.tile).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local RewardCard = require(script.Parent.Parent.components.RewardCard)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    daily: any, -- state.daily
    catalog: { any }?, -- state.shopCatalog (cosmetic names)
    unitsWidth: number,
    unitsHeight: number,
    onClaim: () -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL

local function fmtTime(sec: number): string
    sec = math.max(0, math.floor(sec))
    return string.format("%d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

return function(p: Props)
    local D = T.Daily
    local M = T.Motion
    local clock = Clock.use()
    local d = p.daily
    local claimedToday = not d.claimable
    local byKey = Catalog.index(p.catalog)
    local rowW = D.cardW * 6 + D.card7W + D.gap * 6
    local x0 = WELL.l + (WELL.w - rowW) / 2
    local y0 = math.floor(WELL.t + (WELL.h - (D.cardH + D.claimGap + 34)) / 2 + T.Space.xs)
    local kids: { [string]: any } = {}
    for i = 1, 7 do
        local state = if i < d.day or (i == d.day and claimedToday)
            then "claimed"
            elseif i == d.day then "ready"
            else "locked"
        local wide = i == 7
        local tile = Catalog.tile((d.days or {})[i], byKey)
        kids["D" .. i] = e(RewardCard, {
            header = "DAY " .. i,
            icon = tile.icon,
            text = tile.text,
            amount = tile.amount,
            state = state,
            rarity = if wide and state ~= "claimed" then "Exclusive" else nil,
            width = if wide then D.card7W else D.cardW,
            height = D.cardH,
            iconSize = if wide then 128 else 80,
            index = i,
            appearDelay = M.childDelay + (i - 1) * M.stagger,
            Position = UDim2.fromOffset(x0 + (i - 1) * (D.cardW + D.gap), y0),
        })
    end
    local canClaim = d.claimable == true
    local by = y0 + D.cardH + D.claimGap
    kids.Streak = e(StrokeText, {
        text = if (d.streak or 0) <= 0
            then "START YOUR STREAK!"
            else "STREAK: " .. tostring(d.streak) .. (if d.streak == 1 then " DAY" else " DAYS"),
        role = "subtitle",
        gradient = T.Grad.gold,
        alignX = Enum.TextXAlignment.Left,
        optical = true,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromOffset(x0, by),
        Size = UDim2.fromOffset(260, T.Text.body + 8),
        ZIndex = 6,
    })
    kids.Hint = e(StrokeText, {
        text = "Miss a day and the streak restarts!",
        role = "blurb",
        font = T.Font.body,
        alignX = Enum.TextXAlignment.Right,
        gradient = { Color3.fromRGB(200, 210, 255), Color3.fromRGB(170, 180, 230) },
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromOffset(x0 + rowW, by),
        Size = UDim2.fromOffset(260, T.Text.small + 6),
        ZIndex = 6,
    })
    if canClaim then
        kids.Claim = e(BuyButton.Component, {
            art = "btn_green",
            text = "CLAIM DAY " .. tostring(d.day),
            role = "cardName",
            width = D.claimW,
            faceCenter = Vector2.new(WELL.l + WELL.w / 2, by),
            shine = true,
            pulse = Motion.heartbeat(clock),
            ZIndex = 10,
            onClick = p.onClaim,
        })
    else
        kids.Next = e(StrokeText, {
            text = clock:map(function()
                local left = (d.nextResetAt or 0) - workspace:GetServerTimeNow()
                return "NEXT REWARD IN " .. fmtTime(left)
            end),
            role = "cardName",
            gradient = T.Grad.depth,
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(WELL.l + WELL.w / 2, by),
            Size = UDim2.fromOffset(D.claimW + 120, T.Text.h2 + 8),
            ZIndex = 6,
        })
    end
    return e(WindowFrame.Component, {
        icon = "icon_daily",
        title = "DAILY",
        subtitle = "COME BACK EVERY DAY!",
        decor = { "icon_cash", "icon_cases" },
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
