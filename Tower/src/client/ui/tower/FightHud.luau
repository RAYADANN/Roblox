--!strict
-- Fight HUD (GDD 5.1, 12.1): guardian HP bar on top; team portraits with ult rings at the bottom.
-- A tap anywhere in the bottom third presses the active ring. Ring motion runs on a binding, not state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local FightController = require(script.Parent.Parent.Parent.core.FightController)
local FightLogic = require(ReplicatedStorage.shared.util.FightLogic)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local Formatters = require(script.Parent.Parent.util.Formatters)
local theme = require(script.Parent.Parent.theme)
local useClientStore = require(script.Parent.Parent.hooks.useClientStore)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local PORTRAIT = 72 -- design px; ≥ 64 pt on phones (GDD 12.1)
local RING_GROW = 1.3 -- extra ring scale at the start of the charge
local BANNER_SEC = 1.1

local GRADE_TEXT = { perfect = "PERFECT!", good = "GOOD", auto = "AUTO" }

local function rgb(c: { number }): Color3
    return Color3.fromRGB(c[1], c[2], c[3])
end

local function ringColor(p: number): Color3
    if p >= BalanceConfig.PERFECT_FROM then
        return theme.Chance.green
    elseif p >= BalanceConfig.GOOD_FROM then
        return theme.Chance.yellow
    end
    return theme.Colors.textSub
end

local function Portrait(props: { ult: any, time: any, layout: any, order: number }): React.Node
    local u = props.ult
    local layout = props.layout
    local def = FighterDatabase.get(u.fighterId)
    local size = layout.touch(PORTRAIT)
    local color = if def then rgb(def.color) else theme.Colors.textSub
    local progress = props.time:map(function(t: number)
        return (t - u.readyAt) / BalanceConfig.ULT_RING_SEC
    end)
    local charging = props.time:map(function(t: number)
        return u.grade == nil and t >= u.readyAt and t <= FightLogic.autoAt(u.readyAt)
    end)

    return React.createElement("Frame", {
        Size = UDim2.fromOffset(size, size + layout.px(22)),
        BackgroundTransparency = 1,
        LayoutOrder = props.order,
    }, {
        Face = React.createElement("Frame", {
            Size = UDim2.fromOffset(size, size),
            BackgroundColor3 = color,
            BackgroundTransparency = if u.grade then 0.45 else 0,
        }, {
            Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
            Stroke = React.createElement("UIStroke", {
                Color = if def then theme.Rarity[def.rarity] else theme.Colors.outline,
                Thickness = 3,
            }),
            Initial = React.createElement("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = if def then string.sub(def.name, 1, 1) else "?",
                TextSize = layout.text(30),
                Font = theme.Font.heavy,
                TextColor3 = theme.Colors.white,
            }),
            Ring = React.createElement("Frame", {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Visible = charging,
            }, {
                Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
                Scale = React.createElement("UIScale", {
                    Scale = progress:map(function(p: number)
                        return 1 + RING_GROW * math.clamp(1 - p, 0, 1)
                    end),
                }),
                Stroke = React.createElement("UIStroke", {
                    Thickness = 5,
                    Color = progress:map(ringColor),
                }),
            }),
        }),
        Label = React.createElement("TextLabel", {
            Size = UDim2.new(1, layout.px(30), 0, layout.px(20)),
            Position = UDim2.new(0.5, 0, 0, size + layout.px(2)),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Text = if u.grade then GRADE_TEXT[u.grade] or "" else (if def then def.name else ""),
            TextSize = layout.text(13),
            Font = theme.Font.heavy,
            TextColor3 = if u.grade == "perfect"
                then theme.Chance.green
                elseif u.grade == "good" then theme.Chance.yellow
                else theme.Colors.textMain,
        }, {
            Stroke = React.createElement(
                "UIStroke",
                { Thickness = 1.5, Color = theme.Colors.outlineDark }
            ),
        }),
    })
end

local function FightHud(): React.Node
    local layout = useLayout()
    local state = useClientStore()
    local fight = state.fight
    local time, setTime = React.useBinding(0)

    React.useEffect(function()
        if fight == nil then
            return nil
        end
        local conn = RunService.RenderStepped:Connect(function()
            setTime(os.clock() - fight.startedAt)
        end)
        return function()
            conn:Disconnect()
        end
    end, { fight and fight.fightId })

    if fight == nil then
        return nil
    end

    local guardian = FighterDatabase.get(fight.guardianId)
    local grades = {}
    -- Banner: the name of the latest ult, held for BANNER_SEC (GDD 6.1: move name in big type).
    local banner: string? = nil
    local bannerAt = -math.huge
    for _, u in fight.ults do
        if u.grade == "perfect" or u.grade == "good" then
            table.insert(grades, u.grade)
        end
        local def = FighterDatabase.get(u.fighterId)
        if u.firedAt and def and u.firedAt - fight.startedAt > bannerAt then
            banner = def.ultName
            bannerAt = u.firedAt - fight.startedAt
        end
    end
    -- Projected share of the requirement; the bar drains toward it over the fight (server decides the end).
    local projected = FightLogic.percent(
        FightLogic.finalPower(fight.teamPower, grades :: any, #fight.ults),
        fight.requirement
    )
    local hp = time:map(function(t: number)
        return 1 - projected * math.clamp(t / fight.duration, 0, 1)
    end)

    local portraits: { [string]: React.Node } = {
        List = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, layout.gap(16)),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for i, u in fight.ults do
        portraits[`P{i}`] =
            React.createElement(Portrait, { ult = u, time = time, layout = layout, order = i })
    end

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, {
        Boss = React.createElement("Frame", {
            Size = UDim2.fromOffset(layout.px(520), layout.px(64)),
            Position = UDim2.new(0.5, 0, 0, layout.safeTop + layout.px(12)),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
        }, {
            Name = React.createElement("TextLabel", {
                Size = UDim2.new(1, 0, 0, layout.px(26)),
                BackgroundTransparency = 1,
                Text = `{if guardian then guardian.name .. ", " .. guardian.title else "Guardian"} · Floor {fight.floor} · {Formatters.compact(
                    fight.requirement
                )}`,
                TextSize = layout.text(18),
                Font = theme.Font.heavy,
                TextColor3 = if guardian
                    then theme.Rarity[guardian.rarity]
                    else theme.Colors.textMain,
            }, {
                Stroke = React.createElement(
                    "UIStroke",
                    { Thickness = 1.5, Color = theme.Colors.outlineDark }
                ),
            }),
            Bar = React.createElement("Frame", {
                Size = UDim2.new(1, 0, 0, layout.px(22)),
                Position = UDim2.fromOffset(0, layout.px(32)),
                BackgroundColor3 = theme.Colors.bg2,
            }, {
                Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
                Stroke = React.createElement(
                    "UIStroke",
                    { Color = theme.Colors.outlineDark, Thickness = 2 }
                ),
                Fill = React.createElement("Frame", {
                    Size = hp:map(function(v: number)
                        return UDim2.fromScale(math.clamp(v, 0, 1), 1)
                    end),
                    BackgroundColor3 = theme.Chance.red,
                }, {
                    Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
                }),
            }),
        }),
        Banner = if banner
            then React.createElement("TextLabel", {
                Size = UDim2.new(1, 0, 0, layout.px(70)),
                Position = UDim2.fromScale(0.5, 0.36),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Visible = time:map(function(t: number)
                    return t - bannerAt < BANNER_SEC
                end),
                Text = string.upper(banner),
                TextSize = layout.text(52),
                Font = theme.Font.heavy,
                TextColor3 = theme.Colors.gold,
            }, {
                Stroke = React.createElement(
                    "UIStroke",
                    { Thickness = 3, Color = theme.Colors.outlineDark }
                ),
            })
            else nil,
        TapZone = React.createElement("TextButton", {
            Size = UDim2.fromScale(1, 1 / 3),
            Position = UDim2.fromScale(0, 2 / 3),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            [React.Event.Activated] = function()
                FightController.press()
            end,
        }, {
            Portraits = React.createElement("Frame", {
                Size = UDim2.new(1, 0, 0, layout.touch(PORTRAIT) + layout.px(24)),
                Position = UDim2.new(0, 0, 1, -layout.px(24)),
                AnchorPoint = Vector2.new(0, 1),
                BackgroundTransparency = 1,
            }, portraits),
        }),
    })
end

return FightHud
