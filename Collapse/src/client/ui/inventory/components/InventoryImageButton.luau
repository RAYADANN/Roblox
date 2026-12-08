--!strict
-- Image + stroked label (StarterGui Inventory ImageButtons).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local StrokeText = require(script.Parent.Parent.Parent.shop.components.StrokeText)
local tokens = require(script.Parent.Parent.tokens)
local useHoverPress = require(script.Parent.Parent.Parent.hooks.useHoverPress)

export type Props = {
    image: string,
    text: string,
    size: UDim2,
    position: UDim2,
    anchorPoint: Vector2,
    onActivated: () -> (),
    zIndex: number?,
    labelY: number?,
}

local function InventoryImageButton(props: Props): React.Node
    local scale, handlers = useHoverPress({})
    local z = props.zIndex or 3
    local labelY = if props.labelY ~= nil then props.labelY else 0.5

    return React.createElement("ImageButton", {
        Size = props.size,
        Position = props.position,
        AnchorPoint = props.anchorPoint,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = props.image,
        ScaleType = Enum.ScaleType.Stretch,
        AutoButtonColor = false,
        ZIndex = z,
        [React.Event.Activated] = props.onActivated,
        [React.Event.MouseEnter] = handlers.onMouseEnter,
        [React.Event.MouseLeave] = handlers.onMouseLeave,
        [React.Event.MouseButton1Down] = handlers.onMouseDown,
        [React.Event.MouseButton1Up] = handlers.onMouseUp,
    }, {
        Scale = React.createElement("UIScale", { Scale = scale }),
        Stroke = React.createElement("UIStroke", {
            Color = tokens.titleShadow,
            Thickness = tokens.strokeBtn,
            StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
        }),
        Label = React.createElement(StrokeText, {
            text = props.text,
            strokeThickness = tokens.strokeText,
            size = UDim2.fromScale(0.9, 0.7),
            position = UDim2.fromScale(0.5, 0.45),
            anchorPoint = Vector2.new(0.5, 0.5),
            zIndex = z + 1,
        }),
    })
end

return InventoryImageButton
