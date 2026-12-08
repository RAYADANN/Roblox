--!strict
-- Speed Power: sneaker icon (treadmill billboard, original colors) + pink counter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Formatters = require(script.Parent.Parent.Parent.util.Formatters)
local HudSpeedAnchor = require(script.Parent.Parent.Parent.fx.HudSpeedAnchor)
local MotionPresets = require(script.Parent.Parent.Parent.motion.MotionPresets)
local SG = require(script.Parent.Parent.layout)
local assets = require(script.Parent.Parent.assets)
local tokens = require(script.Parent.Parent.tokens)
local useFlipperSpring = require(script.Parent.Parent.Parent.hooks.useFlipperSpring)

export type Props = {
    amount: number,
}

local function SpeedPowerDisplay(props: Props): React.Node
    local S = SG.speed
    local amount = props.amount or 0
    local display = useFlipperSpring(amount, MotionPresets.SPRING_NUMBER)
    local popGoal, setPopGoal = React.useState(1)
    local popScale = useFlipperSpring(popGoal, MotionPresets.SPRING_BOUNCY)

    React.useEffect(function()
        HudSpeedAnchor.setPulseHandler(function()
            setPopGoal(MotionPresets.POP_PEAK)
            task.defer(function()
                setPopGoal(1)
            end)
        end)
        return function()
            HudSpeedAnchor.setPulseHandler(nil)
            HudSpeedAnchor.bind(nil)
        end
    end, {})

    return React.createElement("Frame", {
        Size = S.size,
        Position = S.pos,
        AnchorPoint = S.anchor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 100,
        ref = function(rbx: Frame?)
            HudSpeedAnchor.bind(rbx)
        end,
        [React.Change.AbsolutePosition] = function(rbx: Frame)
            HudSpeedAnchor.bind(rbx)
        end,
        [React.Change.AbsoluteSize] = function(rbx: Frame)
            HudSpeedAnchor.bind(rbx)
        end,
    }, {
        PopScale = React.createElement("UIScale", {
            Scale = popScale,
        }),
        Icon = React.createElement("ImageLabel", {
            Size = S.icon.size,
            Position = S.icon.pos,
            AnchorPoint = S.icon.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = assets.speedIcon,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 2,
        }),
        Amount = React.createElement("TextLabel", {
            Size = S.amount.size,
            Position = S.amount.pos,
            AnchorPoint = S.amount.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = Formatters.shortNumber(math.max(0, display or 0)),
            TextScaled = true,
            Font = tokens.font,
            TextColor3 = tokens.titleWhite,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 3,
        }, {
            Stroke = React.createElement("UIStroke", {
                Color = tokens.speedStroke,
                Thickness = tokens.strokeMoney,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                LineJoinMode = Enum.LineJoinMode.Bevel,
            }),
            Gradient = React.createElement("UIGradient", {
                Color = tokens.speedGradient,
                Rotation = 90,
            }),
        }),
    })
end

return SpeedPowerDisplay
