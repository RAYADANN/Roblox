--!strict
-- Case Shop window (style V2) on real data: 7 cases from state.caseShop (config order,
-- Golden Trophy as the wide featured card), prices, afford / rebirth-locked states,
-- "UNLOCKS <ZONE>", odds own / +1 / +2, LUCKY bar per case (luckyCounters), Robux stub.
-- Window chrome = components/WindowFrame (approved Case Shop geometry). Cards laid out in
-- the frame's measured content well, 4 + 3, staggered pop-in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local CaseCard = require(script.Parent.Parent.components.CaseCard)
local Data = require(script.Parent.Parent.Data)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    shop: { any }, -- state.caseShop (CaseShopItem)
    coins: number,
    rebirths: number,
    luckyCounters: { [string]: number },
    focusCase: string?,
    unitsWidth: number,
    unitsHeight: number,
    forceHover: number?,
    onClose: () -> (),
    onBuy: (caseId: string) -> (),
    onLocked: () -> (),
}

local W = T.Window
local WELL = WindowFrame.WELL

local BLURB = "Rides you can't get anywhere else!"

local function computeGrid()
    local G = W.grid
    local C = T.Card
    local cardW = math.floor((WELL.w - 2 * G.padX - (G.cols - 1) * G.gap) / G.cols)
    local gridW = cardW * G.cols + (G.cols - 1) * G.gap
    local _, below = BuyButton.extents(C.buttonWidth)
    local overhang = below - C.buttonDrop -- button body below the card's bottom edge
    local rowGap = overhang + C.modelBreakOut + T.Space.xs
    local cardH =
        math.floor((WELL.h - G.padTop - G.padBottom - C.modelBreakOut - rowGap - overhang) / 2)
    local used = C.modelBreakOut + cardH * 2 + rowGap + overhang
    return {
        x0 = math.floor(WELL.l + (WELL.w - gridW) / 2),
        y0 = math.floor(WELL.t + (WELL.h - used) / 2 + C.modelBreakOut),
        cardW = cardW,
        cardH = cardH,
        stepX = cardW + G.gap,
        stepY = cardH + rowGap,
    }
end
local GRID = computeGrid()

-- odds chips: own / +1 / +2 rarity (non-zero only), Golden Trophy: mutation odds.
local function chipsFor(item: any): ({ CaseCard.Chip }, { string })
    local chips: { CaseCard.Chip } = {}
    local labels: { string } = {}
    if item.guaranteedMutation and item.mutationOdds then
        for _, m in { "Gold", "Neon", "Rainbow" } do
            local f = item.mutationOdds[m] or 0
            if f > 0 then
                local mc = T.Mutation[m]
                table.insert(
                    chips,
                    { text = Data.pct(f), colors = mc.grad, rainbow = m == "Rainbow" }
                )
                table.insert(labels, mc.label)
            end
        end
        return chips, labels
    end
    local start = table.find(T.RarityOrder, item.rarity) or 1
    for k = 0, 2 do
        local rar = T.RarityOrder[start + k]
        local f = rar and item.odds and item.odds[rar] or 0
        if rar and f > 0 then
            local rc = T.Rarity[rar]
            table.insert(chips, { text = Data.pct(f), colors = { rc.main, rc.dark } })
            table.insert(labels, rc.label)
        end
    end
    return chips, labels
end

local function CaseShopV2(p: Props)
    local cards = {}
    local col, row = 0, 0
    for i, item in p.shop do
        local id = item.caseId or item.tier
        local robux = item.robuxPrice ~= nil and (item.price or 0) <= 0
        local wide = robux
        local span = if wide then 2 else 1
        if col + span > W.grid.cols then
            col, row = 0, row + 1
        end
        local w = GRID.cardW * span + W.grid.gap * (span - 1)
        local locked = (item.rebirthRequired or 0) > p.rebirths
        local chips, chipLabels = chipsFor(item)
        local data: CaseCard.CaseData = {
            id = id,
            name = item.displayName or Data.caseName(id),
            rarity = item.rarity,
            price = if robux then item.robuxPrice else item.price,
            robux = robux,
            model = id,
            blurb = if robux then BLURB else nil,
            light = T.CaseLight[id],
            unlockZone = item.unlocksZone,
            unlockName = item.unlocksZoneName,
            chips = chips,
            chipLabels = chipLabels,
            luckyN = item.luckyN,
            luckyProgress = p.luckyCounters[id] or 0,
            rebirthRequired = item.rebirthRequired,
        }
        cards[id] = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(GRID.x0 + col * GRID.stepX, GRID.y0 + row * GRID.stepY),
            Size = UDim2.fromOffset(w, GRID.cardH),
            ZIndex = 10 + (if row == 0 then 2 else 1),
        }, {
            C = e(CaseCard, {
                data = data,
                index = i,
                width = w,
                height = GRID.cardH,
                wide = wide,
                affordable = robux or p.coins >= (item.price or 0),
                locked = locked,
                focused = p.focusCase == id,
                forceHover = p.forceHover == i,
                appearDelay = T.Motion.childDelay + (i - 1) * T.Motion.stagger,
                onBuy = function()
                    p.onBuy(id)
                end,
                onLocked = p.onLocked,
            }),
        })
        col += span
    end

    return e(WindowFrame.Component, {
        icon = "icon_cases",
        title = "CASES",
        subtitle = "OPEN A CASE, WIN A RIDE!",
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, cards)
end

return CaseShopV2
