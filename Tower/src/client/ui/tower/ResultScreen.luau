--!strict
-- Fight result (GDD 5.4, 5.5, 12.1): VICTORY or "Almost! 87%", the recruit card, coins, one hint,
-- and Again / Next Floor / Dojo. Epic and above pause before the card (Bible 3.4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Button = require(script.Parent.Parent.components.Button)
local ClientStore = require(script.Parent.Parent.Parent.core.ClientStore)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local Formatters = require(script.Parent.Parent.util.Formatters)
local GameNet = require(script.Parent.Parent.Parent.core.GameNet)
local PopIn = require(script.Parent.PopIn)
local SoundManager = require(script.Parent.Parent.Parent.core.SoundManager)
local theme = require(script.Parent.Parent.theme)
local useClientStore = require(script.Parent.Parent.hooks.useClientStore)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

-- Bible 3.4 ladder, mapped to five rarities.
local REVEAL_PAUSE = { common = 0, rare = 0, epic = 0.3, legendary = 0.5, mythic = 0.8 }
local MUTATION_TEXT = { gold = "GOLD", shadow = "SHADOW", celestial = "CELESTIAL" }

local function label(layout: any, props: { [string]: any }): React.Node
    return React.createElement("TextLabel", {
        Size = props.Size or UDim2.new(1, 0, 0, layout.px(props.h or 24)),
        BackgroundTransparency = 1,
        Text = props.Text,
        TextSize = layout.text(props.TextSize or 16),
        Font = props.Font or theme.Font.title,
        TextColor3 = props.TextColor3 or theme.Colors.textMain,
        LayoutOrder = props.LayoutOrder,
        TextWrapped = true,
    }, {
        Stroke = React.createElement(
            "UIStroke",
            { Thickness = 1.5, Color = theme.Colors.outlineDark, Transparency = 0.3 }
        ),
    })
end

local function RecruitCard(props: { recruit: any, layout: any }): React.Node
    local r = props.recruit
    local layout = props.layout
    local def = FighterDatabase.get(r.fighterId)
    local rarity = if def then def.rarity else "common"
    local color = theme.Rarity[rarity]
    local mutation = MUTATION_TEXT[r.mutation]
    return React.createElement("Frame", {
        Size = UDim2.fromOffset(layout.px(300), layout.px(110)),
        BackgroundColor3 = theme.Colors.bg3,
        LayoutOrder = 3,
    }, {
        Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.panel }),
        Stroke = React.createElement("UIStroke", { Color = color, Thickness = 3 }),
        List = React.createElement("UIListLayout", {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
        Tag = label(layout, {
            Text = if r.released then "RELEASED (dojo full)" else "JOINS YOUR TEAM!",
            TextSize = 12,
            TextColor3 = theme.Colors.textSub,
            h = 18,
            LayoutOrder = 1,
        }),
        Name = label(layout, {
            Text = if def then `{def.name}, {def.title}` else r.fighterId,
            TextSize = 22,
            Font = theme.Font.heavy,
            TextColor3 = color,
            h = 30,
            LayoutOrder = 2,
        }),
        Info = label(layout, {
            Text = `{string.upper(rarity)}{if mutation then " · " .. mutation else ""} · {Formatters.compact(
                r.power
            )} Power`,
            TextSize = 14,
            h = 22,
            LayoutOrder = 3,
        }),
    })
end

local function ResultScreen(): React.Node
    local layout = useLayout()
    local state = useClientStore()
    local result = state.result
    local showCard, setShowCard = React.useState(false)

    React.useEffect(function()
        setShowCard(false)
        if result == nil or result.recruit == nil then
            return nil
        end
        local def = FighterDatabase.get(result.recruit.fighterId)
        local rarity = if def then def.rarity else "common"
        local thread = task.delay(REVEAL_PAUSE[rarity] or 0, function()
            setShowCard(true)
            SoundManager.play(`reward_{rarity}`)
        end)
        return function()
            task.cancel(thread)
        end
    end, { result and result.fightId })

    if result == nil then
        return nil
    end

    local close = function()
        ClientStore.clear("result")
    end
    local floor = result.floor
    local canNext = result.win
        and floor < state.hud.maxFloor
        and floor + 1 <= state.hud.highestFloor + 1

    local buttons: { [string]: React.Node } = {
        List = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, layout.gap(12)),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
        Again = React.createElement(Button, {
            label = "Again",
            variant = "secondary",
            layoutOrder = 1,
            onActivated = function()
                GameNet.challenge(floor)
            end,
        }),
        Dojo = React.createElement(Button, {
            label = "Dojo",
            variant = "secondary",
            layoutOrder = 3,
            onActivated = function()
                close()
                GameNet.useElevator(0)
            end,
        }),
    }
    if canNext then
        buttons.Next = React.createElement(Button, {
            label = "Next Floor",
            variant = "sell",
            layoutOrder = 2,
            onActivated = function()
                close()
                GameNet.useElevator(floor + 1)
            end,
        })
    end

    local title = if result.win then "VICTORY" else `ALMOST! {Formatters.percent(result.percent)}`

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Colors.bg1,
        BackgroundTransparency = 0.5,
        Active = true,
    }, {
        Pop = React.createElement(PopIn, nil, {
            Panel = React.createElement("Frame", {
                Size = UDim2.fromOffset(layout.px(460), layout.px(400)),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = theme.Colors.panelBg,
            }, {
                Corner = React.createElement("UICorner", { CornerRadius = theme.Radius.panel }),
                Stroke = React.createElement("UIStroke", {
                    Color = if result.win then theme.Colors.gold else theme.Chance.red,
                    Thickness = theme.Stroke.thick,
                }),
                Pad = React.createElement("UIPadding", {
                    PaddingTop = UDim.new(0, layout.px(16)),
                    PaddingBottom = UDim.new(0, layout.px(16)),
                }),
                List = React.createElement("UIListLayout", {
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, layout.gap(10)),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
                Title = label(layout, {
                    Text = title,
                    TextSize = 40,
                    Font = theme.Font.heavy,
                    TextColor3 = if result.win then theme.Colors.gold else theme.Colors.white,
                    h = 50,
                    LayoutOrder = 1,
                }),
                Sub = label(layout, {
                    Text = if result.win
                        then `Floor {floor}{if result.firstClear then " conquered!" else " cleared"}{if result.newSlot
                            then " · Team Slot +1"
                            else ""}`
                        else (result.hint or "So close!"),
                    TextSize = 16,
                    TextColor3 = theme.Colors.textSub,
                    LayoutOrder = 2,
                }),
                Card = if result.recruit and showCard
                    then React.createElement(
                        RecruitCard,
                        { recruit = result.recruit, layout = layout }
                    )
                    else nil,
                Coins = if result.coins > 0
                    then label(layout, {
                        Text = `+◎{Formatters.compact(result.coins)}`,
                        TextSize = 24,
                        Font = theme.Font.heavy,
                        TextColor3 = theme.Colors.gold,
                        h = 30,
                        LayoutOrder = 4,
                    })
                    else nil,
                Buttons = React.createElement("Frame", {
                    Size = UDim2.new(1, 0, 0, layout.touch(theme.Design.ROW_H)),
                    BackgroundTransparency = 1,
                    LayoutOrder = 5,
                }, buttons),
            }),
        }),
    })
end

return ResultScreen
