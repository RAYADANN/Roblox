--!strict
-- Магазин: CanvasSize в Offset от AbsoluteSize (без AbsoluteContentSize — иначе петля).
-- Speed stack: высота секции считается от контента, чтобы phone/PC не разъезжались.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BoostCard = require(script.Parent.components.BoostCard)
local CashCard = require(script.Parent.components.CashCard)
local SG = require(script.Parent.layout)
local ShopWindow = require(script.Parent.ShopWindow)
local SpeedDoubleCard = require(script.Parent.components.SpeedDoubleCard)
local StrokeText = require(script.Parent.components.StrokeText)
local tokens = require(script.Parent.tokens)
local types = require(script.Parent.types)

export type Props = {
    boosts: { types.BoostOffer },
    cash: { types.CashOffer },
    speedDoubles: { types.SpeedDoubleOffer }?,
    speedPacks: { types.CashOffer }?,
    onBuy: (productId: string) -> (),
    onGift: ((productId: string) -> ())?,
    onClose: () -> (),
}

-- Boosts / Speed / Cash share Cash heading + title-to-cards inset.
local SECTION_COUNT = 3
local SPEED_LONG_TO_PACK = 0.82
local SPEED_STACK_GAP_FRAC = 0.1 -- of packH
local SPEED_PACK_GAP_FRAC = 0.08 -- of packW
local SPEED_BODY_PAD_FRAC = 0.04 -- bottom pad inside Speed body
local TITLE_REF = "-- Boosts --"
local TITLE_BOX_Y = 0.95

type ScrollMetrics = {
    blockH: number,
    speedBlockH: number,
    headingH: number,
    titleH: number,
    contentPadH: number,
    luckW: number,
    luckH: number,
    packH: number,
    packW: number,
    longH: number,
    stackGap: number,
    packGap: number,
    gap: number,
    topPad: number,
    canvasY: number,
}

local function sectionBlock(
    order: number,
    title: string,
    headingHB: any,
    titleHB: any,
    bodyHB: any,
    content: { [string]: React.Node }
): React.Node
    return React.createElement("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = order,
        ClipsDescendants = true,
    }, {
        List = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 0),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        }),
        Heading = React.createElement("Frame", {
            Size = headingHB:map(function(h: number): UDim2
                return UDim2.new(1, 0, 0, h)
            end),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = SG.sectionLabel.zIndex,
        }, {
            Label = React.createElement(StrokeText, {
                text = `-- {title} --`,
                strokeThickness = tokens.strokeText,
                size = titleHB:map(function(h: number): UDim2
                    return UDim2.new(SG.sectionLabel.size.X.Scale, 0, 0, h)
                end),
                position = UDim2.fromScale(0.5, 1),
                anchorPoint = Vector2.new(0.5, 1),
                zIndex = SG.sectionLabel.zIndex,
                font = tokens.sectionFont,
                uniformFitRef = TITLE_REF,
            }),
        }),
        Body = React.createElement("Frame", {
            Size = bodyHB:map(function(h: number): UDim2
                return UDim2.new(1, 0, 0, h)
            end),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 2,
            ClipsDescendants = true,
        }, content),
    })
end

local function ExclusiveShopPanel(props: Props): React.Node
    local b1, b2 = props.boosts[1], props.boosts[2]
    local L = SG.luck
    local M = SG.money
    local P = SG.specialPack
    local speedDoubles = props.speedDoubles or {}
    local speedPacks = props.speedPacks or {}

    local metricsB, setMetrics = React.useBinding({
        blockH = 0,
        speedBlockH = 0,
        headingH = 0,
        titleH = 0,
        contentPadH = 0,
        luckW = 0,
        luckH = 0,
        packH = 0,
        packW = 0,
        longH = 0,
        stackGap = 0,
        packGap = 0,
        gap = 0,
        topPad = 0,
        canvasY = 0,
    } :: ScrollMetrics)
    local lastKeyRef = React.useRef("")

    local function syncMetrics(scroll: ScrollingFrame)
        local ax = scroll.AbsoluteSize.X
        local ay = scroll.AbsoluteSize.Y
        if ay <= 1 or ax <= 1 then
            return
        end

        local headingH = ay * SG.sectionLabel.height
        local titleH = headingH * TITLE_BOX_Y
        local cashBodyH = ay * SG.section.height
        -- Same title→cards air as Cash (cards sit at rowY in the Cash body).
        local contentPadH = math.max(0, (M.rowY - M.size.Y.Scale * 0.5) * cashBodyH)
        local luckH = L.size.Y.Scale * cashBodyH
        local luckW = L.size.X.Scale * ax
        local packH = M.size.Y.Scale * cashBodyH
        local packW = M.size.X.Scale * ax
        local longH = packH * SPEED_LONG_TO_PACK
        local stackGap = packH * SPEED_STACK_GAP_FRAC
        local packGap = packW * SPEED_PACK_GAP_FRAC

        local nLong = #speedDoubles
        local nPackRows = 0
        if #speedPacks > 0 then
            nPackRows = if #speedPacks > 3 then 2 else 1
        end
        local nStack = nLong + nPackRows
        local contentH = nLong * longH + nPackRows * packH
        if nStack > 1 then
            contentH += (nStack - 1) * stackGap
        end
        contentH += packH * SPEED_BODY_PAD_FRAC

        local boostsBodyH = contentPadH + luckH
        local speedBodyH = if nStack == 0 then cashBodyH else contentPadH + contentH
        local speedBlockH = headingH + speedBodyH
        local boostsBlockH = headingH + boostsBodyH
        local blockH = headingH + cashBodyH

        local gap = ay * SG.section.gap
        local topPad = ay * SG.section.bottomPad * 0.4
        local canvasY = topPad
            + boostsBlockH
            + speedBlockH
            + blockH
            + (SECTION_COUNT - 1) * gap
            + ay * SG.section.bottomPad

        local key = string.format(
            "%.1f:%.1f:%.1f:%.1f:%.1f:%.1f",
            headingH,
            contentPadH,
            speedBlockH,
            packH,
            packW,
            canvasY
        )
        if lastKeyRef.current == key then
            return
        end
        lastKeyRef.current = key
        setMetrics({
            blockH = blockH,
            speedBlockH = speedBlockH,
            headingH = headingH,
            titleH = titleH,
            contentPadH = contentPadH,
            luckW = luckW,
            luckH = luckH,
            packH = packH,
            packW = packW,
            longH = longH,
            stackGap = stackGap,
            packGap = packGap,
            gap = gap,
            topPad = topPad,
            canvasY = canvasY,
        })
    end

    local titleHB = metricsB:map(function(m: ScrollMetrics): number
        return m.titleH
    end)
    local headingHB = metricsB:map(function(m: ScrollMetrics): number
        return m.headingH
    end)
    local bodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.blockH - m.headingH
    end)
    local boostsBodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.contentPadH + m.luckH
    end)
    local speedBodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.speedBlockH - m.headingH
    end)

    local cashChildren: { [string]: React.Node } = {}
    for i, offer in props.cash do
        local x = M.rowX[i]
        if x ~= nil then
            cashChildren["C" .. i] = React.createElement(CashCard, {
                offer = offer,
                onBuy = props.onBuy,
                onGift = props.onGift,
                size = M.size,
                position = UDim2.fromScale(x, M.rowY),
                anchorPoint = M.anchor,
            })
        end
    end

    local speedCards: { [string]: React.Node } = {
        List = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Top,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = metricsB:map(function(m: ScrollMetrics): UDim
                return UDim.new(0, m.stackGap)
            end),
        }),
    }

    local order = 1
    local singleSpeedLong = #speedDoubles == 1 and #speedPacks == 0
    for i, offer in speedDoubles do
        speedCards["D" .. i] = React.createElement("Frame", {
            Size = if singleSpeedLong
                then P.size
                else metricsB:map(function(m: ScrollMetrics): UDim2
                    return UDim2.new(0.98, 0, 0, m.longH)
                end),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = order,
            ZIndex = 2,
        }, {
            Card = React.createElement(SpeedDoubleCard, {
                offer = offer,
                onBuy = props.onBuy,
                size = UDim2.fromScale(1, 1),
                position = UDim2.fromScale(0.5, 0.5),
                anchorPoint = Vector2.new(0.5, 0.5),
            }),
        })
        order += 1
    end

    local function packRow(rowOffers: { types.CashOffer }, layoutOrder: number): React.Node
        local cards: { [string]: React.Node } = {
            List = React.createElement("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = metricsB:map(function(m: ScrollMetrics): UDim
                    return UDim.new(0, m.packGap)
                end),
            }),
        }
        for i, offer in rowOffers do
            cards["P" .. i] = React.createElement(CashCard, {
                offer = offer,
                onBuy = props.onBuy,
                onGift = props.onGift,
                size = metricsB:map(function(m: ScrollMetrics): UDim2
                    return UDim2.fromOffset(m.packW, m.packH)
                end),
                layoutOrder = i,
            })
        end
        return React.createElement("Frame", {
            Size = metricsB:map(function(m: ScrollMetrics): UDim2
                return UDim2.new(1, 0, 0, m.packH)
            end),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = layoutOrder,
            ZIndex = 2,
        }, cards)
    end

    if #speedPacks > 0 then
        local row1: { types.CashOffer } = {}
        local row2: { types.CashOffer } = {}
        for i, offer in speedPacks do
            if i <= 3 then
                table.insert(row1, offer)
            else
                table.insert(row2, offer)
            end
        end
        if #row1 > 0 then
            speedCards.Row1 = packRow(row1, order)
            order += 1
        end
        if #row2 > 0 then
            speedCards.Row2 = packRow(row2, order)
        end
    end

    local speedChildren: { [string]: React.Node } = {
        Stack = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Top,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 0),
        }),
        TitlePad = React.createElement("Frame", {
            Size = metricsB:map(function(m: ScrollMetrics): UDim2
                return UDim2.new(1, 0, 0, m.contentPadH)
            end),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 1,
        }),
        Cards = React.createElement("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = 2,
        }, speedCards),
    }

    return React.createElement(ShopWindow, {
        title = "Exclusive Shop",
        onClose = props.onClose,
    }, {
        Scroll = React.createElement("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 6,
            ScrollBarImageColor3 = tokens.titleWhite,
            CanvasSize = metricsB:map(function(m: ScrollMetrics): UDim2
                return UDim2.fromOffset(0, m.canvasY)
            end),
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.Always,
            ClipsDescendants = true,
            ref = function(scroll: ScrollingFrame?)
                if scroll ~= nil then
                    syncMetrics(scroll)
                end
            end,
            [React.Change.AbsoluteSize] = function(scroll: ScrollingFrame)
                syncMetrics(scroll)
            end,
        }, {
            TopPad = React.createElement("UIPadding", {
                PaddingTop = metricsB:map(function(m: ScrollMetrics): UDim
                    return UDim.new(0, m.topPad)
                end),
            }),
            List = React.createElement("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = metricsB:map(function(m: ScrollMetrics): UDim
                    return UDim.new(0, m.gap)
                end),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }),

            Boosts = sectionBlock(1, "Boosts", headingHB, titleHB, boostsBodyHB, {
                Stack = React.createElement("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Top,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 0),
                }),
                TitlePad = React.createElement("Frame", {
                    Size = metricsB:map(function(m: ScrollMetrics): UDim2
                        return UDim2.new(1, 0, 0, m.contentPadH)
                    end),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 1,
                }),
                Row = React.createElement("Frame", {
                    Size = metricsB:map(function(m: ScrollMetrics): UDim2
                        return UDim2.new(1, 0, 0, m.luckH)
                    end),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                }, {
                    Yellow = if b1
                        then React.createElement(BoostCard, {
                            offer = b1,
                            onBuy = props.onBuy,
                            onGift = props.onGift,
                            size = metricsB:map(function(m: ScrollMetrics): UDim2
                                return UDim2.fromOffset(m.luckW, m.luckH)
                            end),
                            position = UDim2.fromScale(L.leftPos.X.Scale, 0.5),
                            anchorPoint = L.anchor,
                        })
                        else nil,
                    Pink = if b2
                        then React.createElement(BoostCard, {
                            offer = b2,
                            onBuy = props.onBuy,
                            onGift = props.onGift,
                            size = metricsB:map(function(m: ScrollMetrics): UDim2
                                return UDim2.fromOffset(m.luckW, m.luckH)
                            end),
                            position = UDim2.fromScale(L.rightPos.X.Scale, 0.5),
                            anchorPoint = L.anchor,
                        })
                        else nil,
                }),
            }),

            Speed = sectionBlock(2, "Speed", headingHB, titleHB, speedBodyHB, speedChildren),

            Cash = sectionBlock(3, "Cash", headingHB, titleHB, bodyHB, cashChildren),
        }),
    })
end

return ExclusiveShopPanel
