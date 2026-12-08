--!strict
-- World HUD (GDD 12.1): Team Power big at top centre with the next floor; coins and +N/s on the left;
-- Train; on a floor, the lift home. Hidden while a fight or its result is on screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Button = require(script.Parent.Parent.components.Button)
local Formatters = require(script.Parent.Parent.util.Formatters)
local GameNet = require(script.Parent.Parent.Parent.core.GameNet)
local MotionPresets = require(script.Parent.Parent.motion.MotionPresets)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local theme = require(script.Parent.Parent.theme)
local useClientStore = require(script.Parent.Parent.hooks.useClientStore)
local useFlipperSpring = require(script.Parent.Parent.hooks.useFlipperSpring)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local function text(layout: any, props: { [string]: any }): React.Node
    return React.createElement("TextLabel", {
        BackgroundTransparency = 1,
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Text = props.Text,
        TextSize = layout.text(props.TextSize or 16),
        Font = props.Font or theme.Font.title,
        TextColor3 = props.TextColor3 or theme.Colors.textMain,
        TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
        LayoutOrder = props.LayoutOrder,
    }, {
        Stroke = React.createElement(
            "UIStroke",
            { Thickness = 1.5, Color = theme.Colors.outlineDark, Transparency = 0.3 }
        ),
    })
end

local function Hud(): React.Node
    local layout = useLayout()
    local state = useClientStore()
    local hud = state.hud
    local power = useFlipperSpring(hud.teamPower, MotionPresets.SPRING_NUMBER)
    local coins = useFlipperSpring(hud.coins, MotionPresets.SPRING_NUMBER)

    if not state.loaded or #hud.fighters == 0 or state.fight ~= nil or state.result ~= nil then
        return nil
    end

    local nextFloor = math.min(hud.highestFloor + 1, hud.maxFloor)
    local atTop = hud.highestFloor >= hud.maxFloor
    local nextReq = PowerLogic.floorRequirement(nextFloor)
    local nextLine = if atTop
        then "More floors soon!"
        else `Next: Floor {nextFloor}{if PowerLogic.isBossFloor(nextFloor) then " BOSS" else ""} — {Formatters.compact(
            nextReq
        )}`

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, {
        Top = React.createElement("Frame", {
            Size = UDim2.fromOffset(layout.px(360), layout.px(86)),
            Position = UDim2.new(0.5, 0, 0, layout.safeTop + layout.px(10)),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = theme.Colors.panelBg,
            BackgroundTransparency = 0.15,
        }, {
            Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.panel }),
            Stroke = React.createElement(
                "UIStroke",
                { Color = theme.Colors.gold, Thickness = theme.Stroke.thick, Transparency = 0.3 }
            ),
            Caption = text(layout, {
                Text = "TEAM POWER",
                TextSize = 12,
                TextColor3 = theme.Colors.gold,
                Size = UDim2.new(1, 0, 0, layout.px(18)),
                Position = UDim2.fromOffset(0, layout.px(6)),
            }),
            Power = text(layout, {
                Text = Formatters.compact(power),
                TextSize = 34,
                Font = theme.Font.heavy,
                TextColor3 = theme.Colors.white,
                Size = UDim2.new(1, 0, 0, layout.px(38)),
                Position = UDim2.fromOffset(0, layout.px(22)),
            }),
            Next = text(layout, {
                Text = nextLine,
                TextSize = 14,
                TextColor3 = theme.Colors.textSub,
                Size = UDim2.new(1, 0, 0, layout.px(20)),
                Position = UDim2.fromOffset(0, layout.px(62)),
            }),
        }),
        Left = React.createElement("Frame", {
            Size = UDim2.fromOffset(layout.px(190), layout.px(200)),
            Position = UDim2.new(0, layout.safeLeft + layout.px(16), 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
        }, {
            List = React.createElement(
                "UIListLayout",
                { Padding = UDim.new(0, layout.gap(8)), SortOrder = Enum.SortOrder.LayoutOrder }
            ),
            Coins = React.createElement("Frame", {
                Size = UDim2.fromOffset(layout.px(190), layout.px(58)),
                BackgroundColor3 = theme.Colors.panelBg,
                BackgroundTransparency = 0.15,
                LayoutOrder = 1,
            }, {
                Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.chip }),
                Stroke = React.createElement("UIStroke", {
                    Color = theme.Colors.gold,
                    Thickness = theme.Stroke.medium,
                    Transparency = 0.4,
                }),
                Amount = text(layout, {
                    Text = `◎ {Formatters.compact(coins)}`,
                    TextSize = 22,
                    Font = theme.Font.heavy,
                    TextColor3 = theme.Colors.gold,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Size = UDim2.new(1, -layout.px(16), 0, layout.px(30)),
                    Position = UDim2.fromOffset(layout.px(10), layout.px(4)),
                }),
                Rate = text(layout, {
                    Text = `+{if hud.incomePerSec >= 100
                        then Formatters.compact(hud.incomePerSec)
                        else string.format("%.1f", hud.incomePerSec)}/s`,
                    TextSize = 13,
                    TextColor3 = theme.Colors.textSub,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Size = UDim2.new(1, -layout.px(16), 0, layout.px(18)),
                    Position = UDim2.fromOffset(layout.px(10), layout.px(34)),
                }),
            }),
            Train = React.createElement(Button, {
                label = `Train ◎{Formatters.compact(hud.trainCost)}`,
                variant = if hud.coins >= hud.trainCost then "sell" else "secondary",
                layoutOrder = 2,
                onActivated = function()
                    GameNet.train(2)
                end,
            }),
        }),
        Home = if state.currentFloor > 0
            then React.createElement("Frame", {
                Size = UDim2.fromOffset(layout.px(140), layout.touch(theme.Design.ROW_H)),
                Position = UDim2.new(0.5, 0, 1, -layout.px(20)),
                AnchorPoint = Vector2.new(0.5, 1),
                BackgroundTransparency = 1,
            }, {
                Button = React.createElement(Button, {
                    label = "▼ Dojo",
                    variant = "primary",
                    onActivated = function()
                        GameNet.useElevator(0)
                    end,
                }),
            })
            else nil,
    })
end

return Hud
