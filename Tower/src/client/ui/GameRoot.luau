--!strict
-- Root: one layer per screen. Each screen reads ClientStore and decides whether it is visible.
-- Windows render into a separate "modal" ScreenGui, above the tutorial spotlight (UiScreen order).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local ElevatorMenu = require(script.Parent.tower.ElevatorMenu)
local FightHud = require(script.Parent.tower.FightHud)
local Hud = require(script.Parent.tower.Hud)
local ResultScreen = require(script.Parent.tower.ResultScreen)
local StarterPick = require(script.Parent.tower.StarterPick)

local function layer(order: number, child: React.Node): React.Node
    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = order,
    }, { Content = child })
end

export type Props = {
    modalGui: ScreenGui,
}

local function GameRoot(props: Props): React.Node
    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, {
        Hud = layer(1, React.createElement(Hud)),
        Fight = layer(2, React.createElement(FightHud)),
        Windows = ReactRoblox.createPortal({
            Result = layer(3, React.createElement(ResultScreen)),
            Elevator = layer(4, React.createElement(ElevatorMenu)),
            Starter = layer(5, React.createElement(StarterPick)),
        }, props.modalGui),
    })
end

return GameRoot
