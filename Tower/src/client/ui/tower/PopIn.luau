--!strict
-- Window entrance (Bible 3.3): scale 0.88 → 1 on SPRING_BOUNCY. Wrap any panel in it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local MotionPresets = require(script.Parent.Parent.motion.MotionPresets)
local useFlipperSpring = require(script.Parent.Parent.hooks.useFlipperSpring)

local FROM_SCALE = 0.88

export type Props = {
    children: any,
}

local function PopIn(props: Props): React.Node
    local target, setTarget = React.useState(FROM_SCALE)
    React.useEffect(function()
        setTarget(1)
    end, {})
    local scale = useFlipperSpring(target, MotionPresets.SPRING_BOUNCY)
    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, {
        Scale = React.createElement("UIScale", { Scale = scale }),
        Content = React.createElement(React.Fragment, nil, props.children),
    })
end

return PopIn
