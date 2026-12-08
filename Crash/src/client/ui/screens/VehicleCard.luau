--!strict
-- Карточка машины (GDD 6, 14.2, contracts §13): редкость, мутация, скорость, уровень/макс, цена продажи,
-- «Прокачать (цена)» и «Выбрать». Рендерится внутри окна гаража (контент + кнопки низа).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local RarityTag = require(script.Parent.Parent.components.RarityTag)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)

local e = React.createElement

local VehicleCard = {}

local function stat(order: number, label: string, value: string)
    return e("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, Theme.Text.body + 12),
    }, {
        L = e(Text, {
            size = "body",
            bold = false,
            color = Theme.Color.textDim,
            xAlign = Enum.TextXAlignment.Left,
            boxSize = UDim2.fromScale(0.5, 1),
            text = label,
        }),
        V = e(Text, {
            size = "body",
            xAlign = Enum.TextXAlignment.Right,
            position = UDim2.fromScale(0.5, 0),
            boxSize = UDim2.fromScale(0.5, 1),
            text = value,
        }),
    })
end

function VehicleCard.body(v: Types.OwnedVehicle)
    local lang = Locale.get()
    return e("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.fromScale(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 6,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    }, {
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, Theme.Space.xs),
        }),
        Pad = e("UIPadding", { PaddingRight = UDim.new(0, 12) }),
        Rarity = e(RarityTag, { layoutOrder = 2, rarity = v.rarity, size = "body" }),
        Mut = stat(3, Locale.t("veh_mutation"), Locale.t("mutation_" .. v.mutation)),
        Speed = stat(
            4,
            Locale.t("veh_speed"),
            Locale.t("veh_speed_value", { n = Format.int(v.speed, lang) })
        ),
        Level = stat(5, Locale.t("veh_level"), `{v.level} / {v.maxLevel}`),
        Sell = stat(
            6,
            Locale.t("veh_sell_price"),
            Locale.t("money", { n = Format.int(v.sellPrice or 0, lang) })
        ),
    })
end

function VehicleCard.footer(
    v: Types.OwnedVehicle,
    s: Types.State,
    actions: Types.Actions,
    onSell: () -> ()
)
    local lang = Locale.get()
    local maxed = v.level >= v.maxLevel or v.upgradeCost == nil
    local cost = v.upgradeCost or 0
    local selected = s.selectedUid == v.uid
    return {
        Upgrade = e(Button, {
            layoutOrder = 1,
            variant = "secondary",
            size = UDim2.fromOffset(260, Theme.TouchMin),
            disabled = maxed or s.coins < cost,
            text = if maxed
                then Locale.t("veh_maxed")
                else Locale.t("veh_upgrade", { price = Format.int(cost, lang) }),
            onActivate = function()
                actions.upgradeVehicle(v.uid)
            end,
        }),
        Select = e(Button, {
            layoutOrder = 2,
            size = UDim2.fromOffset(200, Theme.TouchMin),
            disabled = selected,
            selected = selected,
            text = if selected then Locale.t("veh_selected") else Locale.t("veh_select"),
            onActivate = function()
                actions.selectVehicle(v.uid)
            end,
        }),
        -- Продажа (§13) — через подтверждение; правила (последняя / выбранная) проверяет сервер → notice.*
        Sell = e(Button, {
            layoutOrder = 3,
            variant = "secondary",
            size = UDim2.fromOffset(260, Theme.TouchMin),
            text = Locale.t("veh_sell", { price = Format.int(v.sellPrice or 0, lang) }),
            onActivate = onSell,
        }),
    }
end

-- Подтверждение продажи: текст + «Да, продать» / «Отмена».
function VehicleCard.sellBody(v: Types.OwnedVehicle)
    return e(Text, {
        size = "h2",
        wrap = true,
        boxSize = UDim2.fromScale(1, 1),
        text = Locale.t("veh_sell_confirm", {
            name = Locale.vehicleName(v),
            price = Format.int(v.sellPrice or 0, Locale.get()),
        }),
    })
end

function VehicleCard.sellFooter(onYes: () -> (), onNo: () -> ())
    return {
        No = e(Button, {
            layoutOrder = 1,
            variant = "secondary",
            size = UDim2.fromOffset(240, Theme.TouchMin),
            text = Locale.t("veh_sell_no"),
            onActivate = onNo,
        }),
        Yes = e(Button, {
            layoutOrder = 2,
            size = UDim2.fromOffset(240, Theme.TouchMin),
            text = Locale.t("veh_sell_yes"),
            onActivate = onYes,
        }),
    }
end

return VehicleCard
