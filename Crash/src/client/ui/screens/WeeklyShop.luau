--!strict
-- «Машины недели» (contracts §13, state.weeklyShop): 3 машины максимальной редкости с мутацией,
-- таймер до смены набора (endsAt, unix UTC), «Купить — R$» → buyWeekly(index).
-- Покупки за Robux в прототипе нет — сервер отвечает уведомлением «недоступно».

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local RarityTag = require(script.Parent.Parent.components.RarityTag)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useServerNow = require(script.Parent.Parent.hooks.useServerNow)

local e = React.createElement

local function Card(props: { offer: Types.WeeklyOffer, onBuy: () -> () })
    local o = props.offer
    return e("Frame", {
        LayoutOrder = o.index,
        BackgroundColor3 = Theme.Color.panelAlt,
        BackgroundTransparency = 0.3,
    }, {
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, Theme.Space.xs),
            PaddingRight = UDim.new(0, Theme.Space.xs),
            PaddingTop = UDim.new(0, Theme.Space.s),
            PaddingBottom = UDim.new(0, Theme.Space.xs),
        }),
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, Theme.Space.xs),
        }),
        Title = e(Text, {
            layoutOrder = 1,
            size = "h2",
            wrap = true,
            boxSize = UDim2.new(1, 0, 0, 2 * Theme.Text.h2 + 8),
            text = Locale.vehicleName(o),
        }),
        Rarity = e(RarityTag, { layoutOrder = 2, rarity = o.rarity, size = "body" }),
        Mutation = e(Text, {
            layoutOrder = 3,
            size = "body",
            color = if o.mutation ~= "None" then Theme.Color.ok else Theme.Color.textDim,
            text = Locale.t("veh_mutation") .. ": " .. Locale.t("mutation_" .. o.mutation),
        }),
        Buy = e(Button, {
            layoutOrder = 4,
            textSize = "body",
            size = UDim2.new(1, 0, 0, Theme.TouchMin),
            text = Locale.t("weekly_buy", { price = Format.int(o.robuxPrice, Locale.get()) }),
            onActivate = props.onBuy,
        }),
    })
end

local function WeeklyShop(props: { onClose: () -> () })
    local actions = StoreContext.useActions()
    local shop = StoreContext.useSelector(function(s: Types.State)
        return s.weeklyShop
    end)
    local now = useServerNow()
    local cards: { [string]: any } = {
        Grid = e("UIGridLayout", {
            CellSize = UDim2.new(1 / 3, -Theme.Space.s, 0, 300),
            CellPadding = UDim2.fromOffset(Theme.Space.s, Theme.Space.s),
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        }),
    }
    if shop then
        for _, offer in shop.offers do
            cards["W" .. offer.index] = e(Card, {
                offer = offer,
                onBuy = function()
                    actions.buyWeekly(offer.index)
                end,
            })
        end
    end
    local timerH = Theme.Text.body + 12
    return e(Modal, {
        title = Locale.t("weekly_title"),
        width = 960,
        height = 520,
        onClose = props.onClose,
    }, {
        Timer = e(Text, {
            size = "body",
            color = Theme.Color.textDim,
            boxSize = UDim2.new(1, 0, 0, timerH),
            text = if shop
                then Locale.t(
                    "weekly_ends",
                    { t = Format.longTimer(shop.endsAt - now, Locale.get()) }
                )
                else "",
        }),
        Cards = e("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, timerH + Theme.Space.xs),
            Size = UDim2.new(1, 0, 1, -(timerH + Theme.Space.xs)),
            CanvasSize = UDim2.fromScale(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 6,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        }, cards),
    })
end

return WeeklyShop
