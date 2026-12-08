--!strict
-- Магазин кейсов (contracts §13, state.caseShop): уровни Common…Mythic + Robux-кейс.
-- Строка: название уровня, время распаковки, шансы редкости, «Купить — цена» → buyCase(tier).
-- Robux-кейс помечен «Robux»; покупки за Robux в прототипе нет — сервер отвечает уведомлением.
-- Окно открывается кнопкой в HUD, когда игрок рядом с Hub.CaseShop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)

local e = React.createElement

local RARITY_ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local ROW_H = 112
local LEFT_W = 230
local RIGHT_W = 240

local function pct(p: number, lang: string): string
    return Format.percent(math.floor(p * 1000 + 0.5) / 10, lang)
end

local function OddsChips(props: { odds: { [string]: number } })
    local lang = Locale.get()
    local kids: { [string]: any } = {
        Grid = e("UIGridLayout", {
            CellSize = UDim2.fromOffset(132, Theme.Text.small + 10),
            CellPadding = UDim2.fromOffset(Theme.Space.xs, 4),
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        }),
    }
    for i, rarity in RARITY_ORDER do
        local p = props.odds[rarity] or 0
        if p > 0 then
            kids[rarity] = e("Frame", { BackgroundTransparency = 1, LayoutOrder = i }, {
                Swatch = e("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(6, Theme.Text.small),
                    BackgroundColor3 = (Theme.Rarity :: any)[rarity],
                    BorderSizePixel = 0,
                }),
                Label = e(Text, {
                    size = "small",
                    bold = false,
                    xAlign = Enum.TextXAlignment.Left,
                    position = UDim2.fromOffset(12, 0),
                    boxSize = UDim2.new(1, -12, 1, 0),
                    text = Locale.t("rarity_" .. rarity) .. " " .. pct(p, lang),
                }),
            })
        end
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(LEFT_W + Theme.Space.s, 0),
        Size = UDim2.new(1, -(LEFT_W + RIGHT_W + 2 * Theme.Space.s), 1, 0),
    }, kids)
end

local function Row(
    props: { item: Types.CaseShopItem, order: number, coins: number, onBuy: () -> () }
)
    local it = props.item
    local lang = Locale.get()
    local robux = it.tier == "Robux"
    return e("Frame", {
        LayoutOrder = props.order,
        BackgroundColor3 = Theme.Color.panelAlt,
        BackgroundTransparency = 0.3,
        Size = UDim2.new(1, 0, 0, ROW_H),
    }, {
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, Theme.Space.s),
            PaddingRight = UDim.new(0, Theme.Space.s),
            PaddingTop = UDim.new(0, Theme.Space.xs),
            PaddingBottom = UDim.new(0, Theme.Space.xs),
        }),
        Left = e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0, LEFT_W, 1, 0),
        }, {
            List = e("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            }),
            Title = e(Text, {
                layoutOrder = 1,
                size = "h2",
                xAlign = Enum.TextXAlignment.Left,
                wrap = true,
                text = Locale.t("case_name", { tier = Locale.t("tier_" .. it.tier) }),
            }),
            Unpack = e(Text, {
                layoutOrder = 2,
                size = "small",
                bold = false,
                color = Theme.Color.textDim,
                xAlign = Enum.TextXAlignment.Left,
                text = Locale.t("shop_unpack", { t = Format.timer(it.unpackSeconds) }),
            }),
            Mut = it.guaranteedMutation and e(Text, {
                layoutOrder = 3,
                size = "small",
                color = Theme.Color.ok,
                xAlign = Enum.TextXAlignment.Left,
                text = Locale.t("shop_guaranteed_mut"),
            }) or nil,
        }),
        Odds = e(OddsChips, { odds = it.odds }),
        Right = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0, RIGHT_W, 1, 0),
        }, {
            Tag = robux and e(Text, {
                size = "small",
                color = Theme.Color.ok,
                xAlign = Enum.TextXAlignment.Right,
                boxSize = UDim2.new(1, 0, 0, Theme.Text.small + 6),
                text = Locale.t("shop_robux_tag"),
            }) or nil,
            Buy = e(Button, {
                anchor = Vector2.new(1, 1),
                position = UDim2.fromScale(1, 1),
                size = UDim2.new(1, 0, 0, Theme.TouchMin),
                variant = if robux then "secondary" else "primary",
                disabled = (not robux) and props.coins < it.price,
                text = if robux
                    then Locale.t(
                        "shop_buy_robux",
                        { price = Format.int(it.robuxPrice or 0, lang) }
                    )
                    else Locale.t("shop_buy", { price = Format.int(it.price, lang) }),
                onActivate = props.onBuy,
            }),
        }),
    })
end

local function CaseShop(props: { onClose: () -> () })
    local actions = StoreContext.useActions()
    local data = StoreContext.useSelector(function(s: Types.State)
        return { shop = s.caseShop, coins = s.coins }
    end)
    local rows: { [string]: any } = {
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, Theme.Space.xs),
        }),
        Pad = e("UIPadding", { PaddingRight = UDim.new(0, 12) }),
    }
    local shop: { Types.CaseShopItem } = data.shop or {}
    for i, item in shop do
        rows["Tier_" .. item.tier] = e(Row, {
            item = item,
            order = i,
            coins = data.coins,
            onBuy = function()
                actions.buyCase(item.tier)
            end,
        })
    end
    return e(Modal, {
        title = Locale.t("shop_cases"),
        width = 960,
        height = 680,
        onClose = props.onClose,
    }, {
        Scroll = e("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.fromScale(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 6,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        }, rows),
    })
end

return CaseShop
