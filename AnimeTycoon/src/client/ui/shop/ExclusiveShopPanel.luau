--!strict
-- Магазин: сетка как Collapse — равные heading/title, одинаковый title→cards pad,
-- карточки в Offset от AbsoluteSize (без AbsoluteContentSize — иначе петля).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BoostCard = require(script.Parent.components.BoostCard)
local CashCard = require(script.Parent.components.CashCard)
local SG = require(script.Parent.layout)
local ShopWindow = require(script.Parent.ShopWindow)
local SpecialPackCard = require(script.Parent.components.SpecialPackCard)
local StrokeText = require(script.Parent.components.StrokeText)
local tokens = require(script.Parent.tokens)
local types = require(script.Parent.types)

export type Props = {
    boosts: { types.BoostOffer },
    cash: { types.CashOffer },
    gamepasses: { types.GamepassOffer }?,
    onBuy: (productId: string) -> (),
    onGift: ((productId: string) -> ())?,
    onClose: () -> (),
}

local SECTION_COUNT = 3
local TITLE_REF = "-- Boosts --"
local TITLE_BOX_Y = 0.95
local CASH_PACK_GAP_FRAC = 0.06 -- of packW
local BODY_SIDE_PAD = 0.01 -- keep cards off scroll edges

type ScrollMetrics = {
    blockH: number,
    gamePassBlockH: number,
    boostsBlockH: number,
    headingH: number,
    titleH: number,
    contentPadH: number,
    luckW: number,
    luckH: number,
    packH: number,
    packW: number,
    packGap: number,
    specialH: number,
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
    local gamepasses = props.gamepasses or {}
    local special = gamepasses[1]
    local cashCount = #props.cash

    local metricsB, setMetrics = React.useBinding({
        blockH = 0,
        gamePassBlockH = 0,
        boostsBlockH = 0,
        headingH = 0,
        titleH = 0,
        contentPadH = 0,
        luckW = 0,
        luckH = 0,
        packH = 0,
        packW = 0,
        packGap = 0,
        specialH = 0,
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
        local specialH = P.size.Y.Scale * cashBodyH
        local packH = M.size.Y.Scale * cashBodyH
        local packW = M.size.X.Scale * ax
        local packGap = packW * CASH_PACK_GAP_FRAC
        local nCash = math.max(1, cashCount)
        local usable = ax * (1 - 2 * BODY_SIDE_PAD)
        local need = nCash * packW + (nCash - 1) * packGap
        if need > usable then
            packW = (usable - (nCash - 1) * packGap) / nCash
            packGap = packW * CASH_PACK_GAP_FRAC
        end

        local gamePassBodyH = contentPadH + specialH
        local boostsBodyH = contentPadH + luckH
        local gamePassBlockH = headingH + gamePassBodyH
        local boostsBlockH = headingH + boostsBodyH
        local blockH = headingH + cashBodyH

        local gap = ay * SG.section.gap
        local topPad = ay * SG.section.bottomPad * 0.4
        local canvasY = topPad
            + gamePassBlockH
            + boostsBlockH
            + blockH
            + (SECTION_COUNT - 1) * gap
            + ay * SG.section.bottomPad

        local key = string.format(
            "%.1f:%.1f:%.1f:%.1f:%.1f:%.1f:%.1f",
            headingH,
            contentPadH,
            luckH,
            specialH,
            packW,
            packH,
            canvasY
        )
        if lastKeyRef.current == key then
            return
        end
        lastKeyRef.current = key
        setMetrics({
            blockH = blockH,
            gamePassBlockH = gamePassBlockH,
            boostsBlockH = boostsBlockH,
            headingH = headingH,
            titleH = titleH,
            contentPadH = contentPadH,
            luckW = luckW,
            luckH = luckH,
            packH = packH,
            packW = packW,
            packGap = packGap,
            specialH = specialH,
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
    local cashBodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.blockH - m.headingH
    end)
    local boostsBodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.contentPadH + m.luckH
    end)
    local gamePassBodyHB = metricsB:map(function(m: ScrollMetrics): number
        return m.contentPadH + m.specialH
    end)

    local cashCards: { [string]: React.Node } = {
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
    for i, offer in props.cash do
        cashCards["C" .. i] = React.createElement(CashCard, {
            offer = offer,
            onBuy = props.onBuy,
            onGift = props.onGift,
            size = metricsB:map(function(m: ScrollMetrics): UDim2
                return UDim2.fromOffset(m.packW, m.packH)
            end),
            layoutOrder = i,
        })
    end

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

            GamePass = sectionBlock(1, "GamePass", headingHB, titleHB, gamePassBodyHB, {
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
                        return UDim2.new(1, 0, 0, m.specialH)
                    end),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                }, {
                    Pack = if special
                        then React.createElement(SpecialPackCard, {
                            offer = special,
                            onBuy = props.onBuy,
                            onGift = props.onGift,
                            size = UDim2.fromScale(P.size.X.Scale, 1),
                            position = UDim2.fromScale(0.5, 0.5),
                            anchorPoint = P.anchor,
                        })
                        else nil,
                }),
            }),

            Boosts = sectionBlock(2, "Boosts", headingHB, titleHB, boostsBodyHB, {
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

            Cash = sectionBlock(3, "Cash", headingHB, titleHB, cashBodyHB, {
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
                        return UDim2.new(1, 0, 0, m.packH)
                    end),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                }, cashCards),
            }),
        }),
    })
end

return ExclusiveShopPanel
