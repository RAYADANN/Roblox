--!strict
-- Rewards (monetization-v1 §4.2 variant A + contracts §29): tabs GIFTS (active) and QUESTS
-- (SOON, the slot for the quests variant later, no UI rework needed).
--   Gifts : 8 playtime gifts (3 / 6 / 10 / 15 / 20 / 30 / 45 / 60 min, reset daily) in one
--           row; each tile shows its timer, a CLAIM button when ready, or CLAIMED.
--   Group : "Join the group" strip -> free x2 Cash 30 min + Crew Trail (once).
-- Data (store): gifts = { seconds, at, resetAt, claimed {bool x8}, list {{minutes, reward}} }
-- (live time = seconds + (now - at)); group = { groupId (0 = not set up), claimed, rewards }.
-- Motion: tiles stagger in; a gift that becomes ready lifts and starts its gold ring; claim
-- = burst + icon reveal + CLAIMED stamp (RewardCard).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Parent.components.Icon)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local RewardCard = require(script.Parent.Parent.components.RewardCard)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Tabs = require(script.Parent.Parent.components.Tabs)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    gifts: any, -- state.gifts
    group: any, -- state.group
    catalog: { any }?,
    unitsWidth: number,
    unitsHeight: number,
    onClaimGift: (i: number) -> (),
    onClaimGroup: () -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL
local S = T.Shop

local function fmt(sec: number): string
    sec = math.max(0, math.ceil(sec))
    return string.format("%d:%02d", sec // 60, sec % 60)
end

return function(p: Props)
    local M = T.Motion
    local clock = Clock.use()
    local _, setTick = React.useState(0)
    local g = p.gifts
    local function played(): number
        return (g.seconds or 0) + math.max(0, workspace:GetServerTimeNow() - (g.at or 0))
    end
    -- re-render once per second while a gift is still counting (ready state flips)
    React.useEffect(function()
        local alive = true
        task.spawn(function()
            while alive do
                task.wait(1)
                if alive then
                    setTick(os.clock())
                end
            end
        end)
        return function()
            alive = false
        end
    end, {})
    local now = played()
    local cw = WELL.w - S.pad * 2
    local list = g.list or {}
    local byKey = Catalog.index(p.catalog)
    local n = math.max(1, #list)
    local gap = 10
    local tw = math.floor((cw - gap * (n - 1)) / n)
    local th = 206
    local x0 = WELL.l + S.pad
    local y0 = WELL.t + S.contentTop + T.Space.s
    local kids: { [string]: any } = {
        Tabs = e(Tabs, {
            tabs = {
                { id = "Gifts", label = "GIFTS", icon = "icon_rewards" },
                { id = "Quests", label = "QUESTS", icon = "icon_index", soon = true },
            },
            active = "Gifts",
            width = 420,
            Position = UDim2.fromOffset(x0, WELL.t + T.Space.xs),
            ZIndex = 6,
            onSelect = function() end,
        }),
        Reset = e(StrokeText, {
            text = "GIFTS RESET EVERY DAY",
            role = "tag",
            gradient = { Color3.fromRGB(200, 210, 255), Color3.fromRGB(170, 180, 230) },
            alignX = Enum.TextXAlignment.Right,
            optical = true,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromOffset(x0 + cw, WELL.t + T.Space.xs),
            Size = UDim2.fromOffset(300, S.tabH),
            ZIndex = 6,
        }),
    }
    for i, def in list do
        local claimed = (g.claimed or {})[i] == true
        local need = def.minutes * 60
        local ready = not claimed and now >= need
        local tile = Catalog.tile({ def.reward }, byKey)
        kids["G" .. i] = e(RewardCard, {
            header = tostring(def.minutes) .. " MIN",
            icon = if tile.big then "icon_cases" else "icon_rewards",
            text = if tile.amount then "CASH" else tile.text,
            amount = tile.amount,
            state = if claimed then "claimed" elseif ready then "ready" else "locked",
            rarity = if tile.big and not claimed then "Epic" else nil,
            timer = if not claimed and not ready
                then clock:map(function()
                    return fmt(need - played())
                end)
                else nil,
            width = tw,
            height = th,
            iconSize = 70,
            index = i,
            showButton = true,
            appearDelay = M.childDelay + (i - 1) * M.stagger,
            Position = UDim2.fromOffset(x0 + (i - 1) * (tw + gap), y0),
            onClaim = function()
                p.onClaimGift(i)
            end,
        })
    end
    -- group strip
    local gy = y0 + th + T.Space.l
    local gh = T.Gifts.groupH
    local grp = p.group or {}
    local grpSoon = (grp.groupId or 0) == 0
    local grpText = Catalog.tile(grp.rewards, byKey).text
    kids.Group = e("Frame", {
        BackgroundColor3 = T.Color.white,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x0 + cw / 2, gy + gh / 2),
        Size = UDim2.fromOffset(cw, gh),
        ZIndex = 5,
    }, {
        Sc = e("UIScale", { Scale = Motion.useAppear(M.childDelay + n * M.stagger) }),
        C = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e(
            "UIGradient",
            { Color = ColorSequence.new(T.Color.plateTop, T.Color.plateBottom), Rotation = 90 }
        ),
        Icon = e(Icon, {
            image = "icon_rewards",
            size = 76,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(44, gh / 2 - 6),
            Rotation = -8,
            ZIndex = 6,
        }),
        Title = e(StrokeText, {
            text = "JOIN THE GROUP",
            role = "cardName",
            gradient = T.Grad.gold,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(92, 6),
            Size = UDim2.fromOffset(400, T.Text.h2 + 4),
            ZIndex = 6,
        }),
        Sub = e(StrokeText, {
            text = "Free: " .. grpText,
            role = "blurb",
            font = T.Font.body,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(92, 8 + T.Text.h2 + 2),
            Size = UDim2.fromOffset(400, T.Text.small + 6),
            ZIndex = 6,
        }),
        Btn = if grp.claimed
            then e(Pill.Component, {
                text = "CLAIMED",
                role = "price",
                colors = { Color3.fromRGB(150, 255, 90), T.Color.greenDark },
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -T.Space.s, 0.5, 0),
                ZIndex = 7,
            })
            else e(BuyButton.Component, {
                art = "btn_green",
                text = if grpSoon then "SOON" else "CLAIM",
                disabled = grpSoon,
                width = 168,
                faceCenter = Vector2.new(cw - T.Space.s - 84, gh / 2),
                shine = not grpSoon,
                ZIndex = 7,
                onClick = p.onClaimGroup,
            }),
    })
    return e(WindowFrame.Component, {
        icon = "icon_rewards",
        title = "REWARDS",
        subtitle = "PLAY TO OPEN GIFTS!",
        decor = { "icon_cash", "icon_x2cash" },
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
