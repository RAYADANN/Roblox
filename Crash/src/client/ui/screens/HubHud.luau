--!strict
-- HUD хаба (GDD 14.2): монеты, касса гаража, лучший рекорд, кнопка «Гараж», выбранная машина,
-- временный переключатель рэгдолла Soft/Real (для Даниила, помечен DEV).
-- Раскладка под телефон: информация сверху, частая кнопка справа над кнопкой прыжка Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Panel = require(script.Parent.Parent.components.Panel)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useCountUp = require(script.Parent.Parent.hooks.useCountUp)

local e = React.createElement

local function selectedName(s: Types.State): string?
    if not s.selectedUid then
        return nil
    end
    for _, v in s.vehicles do
        if v.uid == s.selectedUid then
            return Locale.vehicleName(v)
        end
    end
    return nil
end

export type Props = {
    onOpenGarage: () -> (),
    -- §13: кнопки магазинов появляются, когда игрок рядом с CaseShop / WeeklyShop в хабе
    nearCaseShop: boolean?,
    nearWeekly: boolean?,
    onOpenCaseShop: (() -> ())?,
    onOpenWeekly: (() -> ())?,
}

local GARAGE_BLOCK_H = Theme.TouchMin + Theme.Text.small + 16

local function HubHud(props: Props)
    local actions = StoreContext.useActions()
    local data = StoreContext.useSelector(function(s: Types.State)
        return {
            coins = s.coins,
            best = s.bestDepth,
            mode = s.ragdollMode,
            vehicle = selectedName(s),
        }
    end)
    local lang = Locale.get()
    local coins = useCountUp(data.coins, Theme.Motion.countUp, 0, false)

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
    }, {
        -- Верх слева: монеты
        Wallet = e(Panel, {
            position = UDim2.fromOffset(Theme.Space.s, Theme.Space.s),
            size = UDim2.fromOffset(0, 0),
            autoSize = Enum.AutomaticSize.XY,
            list = "vertical",
            align = Enum.HorizontalAlignment.Left,
            gap = 0,
            padding = Theme.Space.xs,
        }, {
            Coins = e(Text, {
                layoutOrder = 1,
                size = "h2",
                xAlign = Enum.TextXAlignment.Left,
                boxSize = UDim2.fromOffset(0, Theme.Text.h2 + 8),
                autoSize = Enum.AutomaticSize.X,
                text = coins:map(function(v: number)
                    return Locale.t("money", { n = Format.int(v, lang) })
                end),
            }),
        }),
        -- Верх по центру: рекорд глубины
        Best = e(Text, {
            size = "h2",
            anchor = Vector2.new(0.5, 0),
            position = UDim2.new(0.5, 0, 0, Theme.Space.s),
            boxSize = UDim2.fromOffset(360, Theme.Text.h2 + 8),
            text = Locale.t("hub_best", { depth = Format.int(data.best, lang) }),
        }),
        -- Верх справа (под меткой «прототип»): DEV-переключатель рэгдолла
        Ragdoll = e(Button, {
            variant = "secondary",
            textSize = "small",
            anchor = Vector2.new(1, 0),
            position = UDim2.new(1, -Theme.Space.s, 0, Theme.Space.l + Theme.Space.xs),
            size = UDim2.fromOffset(220, Theme.TouchMin),
            text = Locale.t("hub_dev") .. " · " .. Locale.t("hub_ragdoll", { mode = data.mode }),
            onActivate = function()
                actions.setRagdollMode(if data.mode == "Soft" then "Real" else "Soft")
            end,
        }),
        -- Над «Гаражом»: кнопки магазинов, только рядом с магазином (справа — зона большого пальца)
        Shops = (props.nearCaseShop or props.nearWeekly)
                and e("Frame", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 1),
                    Position = UDim2.new(
                        1,
                        -Theme.Space.s,
                        0.48,
                        -(GARAGE_BLOCK_H / 2 + Theme.Space.s)
                    ),
                    Size = UDim2.fromOffset(220, 2 * Theme.TouchMin + Theme.Space.xs),
                }, {
                    List = e("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, Theme.Space.xs),
                    }),
                    Weekly = props.nearWeekly and e(Button, {
                        layoutOrder = 1,
                        textSize = "body",
                        size = UDim2.new(1, 0, 0, Theme.TouchMin),
                        text = Locale.t("weekly_open"),
                        onActivate = props.onOpenWeekly,
                    }) or nil,
                    CaseShop = props.nearCaseShop and e(Button, {
                        layoutOrder = 2,
                        textSize = "body",
                        size = UDim2.new(1, 0, 0, Theme.TouchMin),
                        text = Locale.t("shop_open"),
                        onActivate = props.onOpenCaseShop,
                    }) or nil,
                })
            or nil,
        -- Справа по центру: гараж + выбранная машина (над зоной кнопки прыжка на телефоне)
        GarageBlock = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -Theme.Space.s, 0.48, 0),
            Size = UDim2.fromOffset(220, Theme.TouchMin + Theme.Text.small + 16),
        }, {
            Garage = e(Button, {
                text = Locale.t("hub_garage"),
                textSize = "h2",
                size = UDim2.new(1, 0, 0, Theme.TouchMin),
                onActivate = props.onOpenGarage,
            }),
            Vehicle = e(Text, {
                size = "small",
                color = Theme.Color.textDim,
                position = UDim2.fromOffset(0, Theme.TouchMin + 4),
                boxSize = UDim2.new(1, 0, 0, Theme.Text.small + 8),
                text = if data.vehicle
                    then Locale.t("hub_vehicle", { name = data.vehicle })
                    else Locale.t("hub_no_vehicle"),
            }),
        }),
    })
end

return HubHud
