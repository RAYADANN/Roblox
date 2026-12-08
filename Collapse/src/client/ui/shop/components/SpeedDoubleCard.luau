--!strict
-- Wide Speed pass card: left icon, dual-color/rainbow title, from → to, buy (no gift).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RobuxButton = require(script.Parent.RobuxButton)
local SG = require(script.Parent.Parent.layout)
local StrokeText = require(script.Parent.StrokeText)
local tokens = require(script.Parent.Parent.tokens)
local types = require(script.Parent.Parent.types)

export type Props = {
    offer: types.SpeedDoubleOffer,
    onBuy: (productId: string) -> (),
    layoutOrder: number?,
    size: UDim2?,
    position: UDim2?,
    anchorPoint: Vector2?,
}

local RAINBOW_PERIOD = 1.6

local function rainbowAt(t: number): ColorSequence
    local function hue(off: number): Color3
        return Color3.fromHSV((t + off) % 1, 1, 1)
    end
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, hue(0)),
        ColorSequenceKeypoint.new(0.2, hue(0.16)),
        ColorSequenceKeypoint.new(0.4, hue(0.33)),
        ColorSequenceKeypoint.new(0.6, hue(0.5)),
        ColorSequenceKeypoint.new(0.8, hue(0.66)),
        ColorSequenceKeypoint.new(1, hue(0.83)),
    })
end

local function SpeedDoubleCard(props: Props): React.Node
    local offer = props.offer
    local L = SG.speed.long
    local buyVariant = offer.buyVariant or "special"
    local leadRainbow = offer.titleLeadGradient ~= nil
    local toRainbow = offer.toTextGradient ~= nil
    local titleGradRef = React.useRef(nil :: UIGradient?)
    local toGradRef = React.useRef(nil :: UIGradient?)

    React.useEffect(function()
        if not leadRainbow and not toRainbow then
            return nil
        end
        local t0 = os.clock()
        local conn = RunService.RenderStepped:Connect(function()
            local seq = rainbowAt((os.clock() - t0) / RAINBOW_PERIOD)
            local lead = titleGradRef.current
            if lead then
                lead.Color = seq
            end
            local toGrad = toGradRef.current
            if toGrad then
                toGrad.Color = seq
            end
        end)
        return function()
            conn:Disconnect()
        end
    end, { leadRainbow, toRainbow })

    return React.createElement("Frame", {
        Size = props.size or L.size,
        Position = props.position or L.pos,
        AnchorPoint = props.anchorPoint or L.anchor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = props.layoutOrder,
        ZIndex = 2,
    }, {
        Bg = React.createElement("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = offer.image or "",
            ScaleType = Enum.ScaleType.Stretch,
            ZIndex = 1,
        }, {
            Stroke = React.createElement("UIStroke", {
                Color = tokens.titleShadow,
                Thickness = tokens.strokeCard,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
            }),
        }),
        Icon = React.createElement("ImageLabel", {
            Size = L.icon.size,
            Position = L.icon.pos,
            AnchorPoint = L.icon.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = offer.iconImage or "",
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 3,
        }),
        Title = React.createElement("Frame", {
            Size = L.title.size,
            Position = L.title.pos,
            AnchorPoint = L.title.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 4,
        }, {
            List = React.createElement("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0.02, 0),
            }),
            Lead = React.createElement(StrokeText, {
                text = offer.titleLead,
                color = if leadRainbow
                    then tokens.titleWhite
                    else (offer.titleLeadColor or tokens.speedDoubleGreen),
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(0, 1),
                automaticSize = Enum.AutomaticSize.X,
                textWrapped = false,
                layoutOrder = 1,
                zIndex = 4,
                gradient = if leadRainbow
                    then {
                        color = rainbowAt(0),
                        rotation = 0,
                    }
                    else nil,
                gradientRef = if leadRainbow
                    then function(rbx: UIGradient?)
                        titleGradRef.current = rbx
                    end
                    else nil,
            }),
            Rest = React.createElement(StrokeText, {
                text = offer.titleRest,
                color = tokens.titleWhite,
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(0, 1),
                automaticSize = Enum.AutomaticSize.X,
                textWrapped = false,
                layoutOrder = 2,
                zIndex = 4,
            }),
        }),
        Mult = React.createElement("Frame", {
            Size = L.mult.size,
            Position = L.mult.pos,
            AnchorPoint = L.mult.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 4,
        }, {
            List = React.createElement("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0.06, 0),
            }),
            From = React.createElement(StrokeText, {
                text = offer.fromText,
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(0, 1),
                automaticSize = Enum.AutomaticSize.X,
                textWrapped = false,
                textYAlignment = Enum.TextYAlignment.Center,
                layoutOrder = 1,
                zIndex = 4,
            }),
            Arrow = React.createElement(StrokeText, {
                text = ">",
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(0, 0.7),
                automaticSize = Enum.AutomaticSize.X,
                textWrapped = false,
                textYAlignment = Enum.TextYAlignment.Center,
                layoutOrder = 2,
                zIndex = 4,
            }),
            To = React.createElement(StrokeText, {
                text = offer.toText,
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(0, 1),
                automaticSize = Enum.AutomaticSize.X,
                textWrapped = false,
                textYAlignment = Enum.TextYAlignment.Center,
                layoutOrder = 3,
                zIndex = 4,
                color = if toRainbow then tokens.titleWhite else nil,
                gradient = if toRainbow
                    then {
                        color = rainbowAt(0),
                        rotation = 0,
                    }
                    else {
                        color = tokens.speedX2Gold,
                        rotation = 90,
                    },
                gradientRef = if toRainbow
                    then function(rbx: UIGradient?)
                        toGradRef.current = rbx
                    end
                    else nil,
            }),
        }),
        Buy = React.createElement(RobuxButton, {
            price = offer.offer.price,
            originalPrice = offer.offer.originalPrice,
            variant = buyVariant,
            size = L.buy.size,
            position = L.buy.pos,
            anchorPoint = L.buy.anchor,
            onActivated = function()
                props.onBuy(offer.offer.productId)
            end,
        }),
    })
end

return SpeedDoubleCard
