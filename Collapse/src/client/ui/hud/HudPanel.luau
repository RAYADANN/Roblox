--!strict
-- HUD: left Shop / Index; right Rewards / Inventory.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local HudIcon = require(script.Parent.components.HudIcon)
local MotionPresets = require(script.Parent.Parent.motion.MotionPresets)
local SG = require(script.Parent.layout)
local assets = require(script.Parent.assets)
local types = require(script.Parent.types)
local useFlipperSpring = require(script.Parent.Parent.hooks.useFlipperSpring)

export type Props = {
    data: types.HudData?,
    onShop: (() -> ())?,
    onIndex: (() -> ())?,
    onGift: (() -> ())?,
    onInventory: (() -> ())?,
    --- Pulse REWARDS icon when a timed reward can be claimed.
    giftAttention: boolean?,
    --- Hide right dock while the pen inventory is open.
    rightVisible: boolean?,
}

local function HudPanel(props: Props): React.Node
    local I = SG.icons
    local R = SG.rightIcons
    local rightOn = props.rightVisible ~= false
    local rightShow = useFlipperSpring(if rightOn then 1 else 0, MotionPresets.SPRING_GENTLE)

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, {
        Left = React.createElement("Frame", {
            Size = I.size,
            Position = I.pos,
            AnchorPoint = I.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = false,
            ZIndex = 2,
        }, {
            Shop = React.createElement(HudIcon, {
                image = assets.shop,
                label = "SHOP",
                position = I.shop.pos,
                onActivated = props.onShop,
            }),
            Index = React.createElement(HudIcon, {
                image = assets.index,
                label = "INDEX",
                position = I.index.pos,
                onActivated = props.onIndex,
            }),
        }),
        Right = React.createElement("CanvasGroup", {
            Size = R.size,
            Position = R.pos,
            AnchorPoint = R.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            GroupTransparency = 1 - rightShow,
            Visible = rightShow > 0.02,
            Active = rightShow > 0.35,
            ZIndex = 2,
        }, {
            Gift = React.createElement(HudIcon, {
                image = assets.gift,
                label = "REWARDS",
                position = R.gift.pos,
                onActivated = props.onGift,
                attention = props.giftAttention == true,
            }),
            Inventory = React.createElement(HudIcon, {
                image = assets.inventory,
                label = "INVENTORY",
                position = R.inventory.pos,
                onActivated = props.onInventory,
            }),
        }),
    })
end

return HudPanel
