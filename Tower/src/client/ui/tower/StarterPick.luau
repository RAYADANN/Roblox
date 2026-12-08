--!strict
-- First action (GDD 7): choose one of three starter fighters. Shown until the profile has a fighter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local GameNet = require(script.Parent.Parent.Parent.core.GameNet)
local PopIn = require(script.Parent.PopIn)
local theme = require(script.Parent.Parent.theme)
local useClientStore = require(script.Parent.Parent.hooks.useClientStore)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local ARCHETYPE = { kenta = "Sword", momo = "Ninja", ganzo = "Monk" }

local function Card(props: {
    def: any,
    layout: any,
    order: number,
    busy: boolean,
    onPick: (string) -> (),
}): React.Node
    local layout = props.layout
    local def = props.def
    local scale, handlers = useHoverPress({ disabled = props.busy })
    local color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
    return React.createElement("TextButton", {
        Size = UDim2.fromOffset(layout.px(180), layout.px(240)),
        BackgroundColor3 = theme.Colors.bg3,
        AutoButtonColor = false,
        Text = "",
        LayoutOrder = props.order,
        [React.Event.Activated] = function()
            if not props.busy then
                props.onPick(def.id)
            end
        end,
        [React.Event.MouseEnter] = handlers.onMouseEnter,
        [React.Event.MouseLeave] = handlers.onMouseLeave,
        [React.Event.MouseButton1Down] = handlers.onMouseDown,
        [React.Event.MouseButton1Up] = handlers.onMouseUp,
    }, {
        Scale = React.createElement("UIScale", { Scale = scale }),
        Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.panel }),
        Stroke = React.createElement("UIStroke", { Color = color, Thickness = 3 }),
        Swatch = React.createElement("Frame", {
            Size = UDim2.fromOffset(layout.px(96), layout.px(96)),
            Position = UDim2.new(0.5, 0, 0, layout.px(18)),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = color,
        }, {
            Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
        }),
        Name = React.createElement("TextLabel", {
            Size = UDim2.new(1, 0, 0, layout.px(30)),
            Position = UDim2.fromOffset(0, layout.px(124)),
            BackgroundTransparency = 1,
            Text = def.name,
            TextSize = layout.text(24),
            Font = theme.Font.heavy,
            TextColor3 = theme.Colors.white,
        }),
        Title = React.createElement("TextLabel", {
            Size = UDim2.new(1, 0, 0, layout.px(22)),
            Position = UDim2.fromOffset(0, layout.px(156)),
            BackgroundTransparency = 1,
            Text = ARCHETYPE[def.id] or def.title,
            TextSize = layout.text(16),
            Font = theme.Font.title,
            TextColor3 = color,
        }),
        Power = React.createElement("TextLabel", {
            Size = UDim2.new(1, 0, 0, layout.px(22)),
            Position = UDim2.fromOffset(0, layout.px(196)),
            BackgroundTransparency = 1,
            Text = `{BalanceConfig.STARTER_POWER} Power`,
            TextSize = layout.text(14),
            Font = theme.Font.body,
            TextColor3 = theme.Colors.textSub,
        }),
    })
end

local function StarterPick(): React.Node
    local layout = useLayout()
    local state = useClientStore()
    local busy, setBusy = React.useState(false)

    if not state.loaded or #state.hud.fighters > 0 then
        return nil
    end

    local cards: { [string]: React.Node } = {
        List = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, layout.gap(20)),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for i, def in FighterDatabase.starters() do
        cards[def.id] = React.createElement(Card, {
            def = def,
            layout = layout,
            order = i,
            busy = busy,
            onPick = function(id: string)
                setBusy(true)
                if not GameNet.pickStarter(id) then
                    setBusy(false)
                end
            end,
        })
    end

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Colors.bg1,
        BackgroundTransparency = 0.35,
        Active = true,
    }, {
        Pop = React.createElement(PopIn, nil, {
            Title = React.createElement("TextLabel", {
                Size = UDim2.new(1, 0, 0, layout.px(56)),
                Position = UDim2.new(0.5, 0, 0.5, -layout.px(200)),
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundTransparency = 1,
                Text = "Choose your fighter!",
                TextSize = layout.text(40),
                Font = theme.Font.heavy,
                TextColor3 = theme.Colors.gold,
            }, {
                Stroke = React.createElement(
                    "UIStroke",
                    { Thickness = 2, Color = theme.Colors.outlineDark }
                ),
            }),
            Cards = React.createElement("Frame", {
                Size = UDim2.new(1, 0, 0, layout.px(250)),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.4),
                BackgroundTransparency = 1,
            }, cards),
        }),
    })
end

return StarterPick
