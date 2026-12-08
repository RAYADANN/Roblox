--!strict
-- Lift menu (GDD 4.4): floors up to the highest open one, the current floor highlighted, boss floors marked.
-- Locked floors show their requirement so the next goal is visible early (Bible 14.4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Button = require(script.Parent.Parent.components.Button)
local ClientStore = require(script.Parent.Parent.Parent.core.ClientStore)
local Formatters = require(script.Parent.Parent.util.Formatters)
local GameNet = require(script.Parent.Parent.Parent.core.GameNet)
local PopIn = require(script.Parent.PopIn)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local SoundManager = require(script.Parent.Parent.Parent.core.SoundManager)
local theme = require(script.Parent.Parent.theme)
local useClientStore = require(script.Parent.Parent.hooks.useClientStore)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local COLUMNS = 5
local CELL = 96

local function FloorButton(props: {
    floor: number,
    open: boolean,
    current: boolean,
    layout: any,
    onPick: (number) -> (),
}): React.Node
    local layout = props.layout
    local boss = PowerLogic.isBossFloor(props.floor)
    local accent = if props.current
        then theme.Colors.gold
        elseif boss then theme.Chance.red
        else theme.Colors.primary
    return React.createElement("TextButton", {
        Size = UDim2.fromOffset(layout.px(CELL), layout.px(CELL - 20)),
        BackgroundColor3 = if props.open then theme.Colors.bg3 else theme.Colors.bg2,
        AutoButtonColor = props.open,
        Text = "",
        LayoutOrder = props.floor,
        [React.Event.Activated] = function()
            if props.open then
                props.onPick(props.floor)
            else
                SoundManager.play("ui_error")
            end
        end,
    }, {
        Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.btn }),
        Stroke = React.createElement("UIStroke", {
            Color = accent,
            Thickness = if props.current then 3 else 1.5,
            Transparency = if props.open then 0 else 0.6,
        }),
        Number = React.createElement("TextLabel", {
            Size = UDim2.new(1, 0, 0.6, 0),
            BackgroundTransparency = 1,
            Text = if props.open then tostring(props.floor) else "🔒",
            TextSize = layout.text(26),
            Font = theme.Font.heavy,
            TextColor3 = if props.open then theme.Colors.white else theme.Colors.textMuted,
        }),
        Sub = React.createElement("TextLabel", {
            Size = UDim2.new(1, 0, 0.35, 0),
            Position = UDim2.fromScale(0, 0.6),
            BackgroundTransparency = 1,
            Text = if boss
                then `BOSS {Formatters.compact(PowerLogic.floorRequirement(props.floor))}`
                else Formatters.compact(PowerLogic.floorRequirement(props.floor)),
            TextSize = layout.text(12),
            Font = theme.Font.title,
            TextColor3 = if boss then theme.Chance.red else theme.Colors.textSub,
        }),
    })
end

local function ElevatorMenu(): React.Node
    local layout = useLayout()
    local state = useClientStore()
    if state.modal ~= "elevator" or state.fight ~= nil then
        return nil
    end
    local hud = state.hud
    local open = math.min(hud.highestFloor + 1, hud.maxFloor)
    local close = function()
        SoundManager.play("ui_close")
        ClientStore.update({ modal = "none" })
    end
    local pick = function(floor: number)
        ClientStore.update({ modal = "none" })
        GameNet.useElevator(floor)
    end

    local grid: { [string]: React.Node } = {
        Grid = React.createElement("UIGridLayout", {
            CellSize = UDim2.fromOffset(layout.px(CELL), layout.px(CELL - 20)),
            CellPadding = UDim2.fromOffset(layout.gap(10), layout.gap(10)),
            FillDirectionMaxCells = COLUMNS,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for floor = 1, hud.maxFloor do
        grid[`F{floor}`] = React.createElement(FloorButton, {
            floor = floor,
            open = floor <= open,
            current = floor == state.currentFloor,
            layout = layout,
            onPick = pick,
        })
    end

    local w = layout.px(CELL * COLUMNS + 10 * (COLUMNS - 1) + 48)
    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Colors.bg1,
        BackgroundTransparency = 0.5,
        Active = true,
    }, {
        Pop = React.createElement(PopIn, nil, {
            Panel = React.createElement("Frame", {
                Size = UDim2.fromOffset(w, layout.px(330)),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = theme.Colors.panelBg,
            }, {
                Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.panel }),
                Stroke = React.createElement(
                    "UIStroke",
                    { Color = theme.Colors.gold, Thickness = theme.Stroke.thick }
                ),
                Title = React.createElement("TextLabel", {
                    Size = UDim2.new(1, 0, 0, layout.px(44)),
                    BackgroundTransparency = 1,
                    Text = "ELEVATOR",
                    TextSize = layout.text(24),
                    Font = theme.Font.heavy,
                    TextColor3 = theme.Colors.gold,
                }),
                Floors = React.createElement("Frame", {
                    Size = UDim2.new(1, -layout.px(24), 0, layout.px(180)),
                    Position = UDim2.fromOffset(layout.px(12), layout.px(50)),
                    BackgroundTransparency = 1,
                }, grid),
                Actions = React.createElement("Frame", {
                    Size = UDim2.new(1, 0, 0, layout.touch(theme.Design.ROW_H)),
                    Position = UDim2.new(0, 0, 1, -layout.px(16)),
                    AnchorPoint = Vector2.new(0, 1),
                    BackgroundTransparency = 1,
                }, {
                    List = React.createElement("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, layout.gap(12)),
                    }),
                    Dojo = if state.currentFloor > 0
                        then React.createElement(Button, {
                            label = "Dojo",
                            variant = "primary",
                            onActivated = function()
                                pick(0)
                            end,
                        })
                        else nil,
                    Close = React.createElement(
                        Button,
                        { label = "Close", variant = "secondary", onActivated = close }
                    ),
                }),
            }),
        }),
    })
end

return ElevatorMenu
