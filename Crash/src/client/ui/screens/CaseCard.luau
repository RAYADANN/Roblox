--!strict
-- Карточка кейса (GDD 7.1, 14.2, contracts §13): кейс по уровню (tier), таймер, шансы уровня
-- (из caseShop + зелье удачи, см. data/CaseOdds),
-- «Открыть» (готов) / «Ускорить (цена)», «Пропустить за Robux» — заглушка без покупки.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local CaseOdds = require(script.Parent.Parent.data.CaseOdds)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)

local e = React.createElement

export type CaseSlot = {
    kind: "Case",
    caseId: string,
    tier: Types.CaseTier?,
    readyAt: number,
    speedUpCost: number,
}

local CaseCard = {}

function CaseCard.title(c: { tier: Types.CaseTier? }): string
    if not c.tier then
        return Locale.t("case_unknown")
    end
    return Locale.t("case_name", { tier = Locale.t("tier_" .. c.tier) })
end

function CaseCard.body(c: CaseSlot, now: number, baseOdds: { [string]: number }?, luck: boolean)
    local lang = Locale.get()
    local left = c.readyAt - now
    local odds = CaseOdds.get(baseOdds, luck)
    local kids: { [string]: any } = {
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
        }),
        Pad = e("UIPadding", { PaddingRight = UDim.new(0, 12) }),
        Timer = e(Text, {
            layoutOrder = 1,
            size = "h1",
            color = if left <= 0 then Theme.Color.good else Theme.Color.text,
            text = if left <= 0
                then Locale.t("case_ready")
                else Locale.t("case_timer", { t = Format.timer(left) }),
        }),
        OddsTitle = e(Text, {
            layoutOrder = 2,
            size = "h2",
            xAlign = Enum.TextXAlignment.Left,
            text = Locale.t("case_odds"),
        }),
    }
    if odds then
        for i, rarity in CaseOdds.Order do
            local p = odds[i]
            kids["Odd" .. i] = e("Frame", {
                LayoutOrder = 10 + i,
                BackgroundColor3 = Theme.Color.panelAlt,
                BackgroundTransparency = if i % 2 == 0 then 0.6 else 1,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, Theme.Text.body + 10),
            }, {
                Swatch = e("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 4, 0.5, 0),
                    Size = UDim2.fromOffset(8, Theme.Text.body),
                    BackgroundColor3 = (Theme.Rarity :: any)[rarity],
                    BorderSizePixel = 0,
                }),
                Title = e(Text, {
                    size = "body",
                    bold = false,
                    xAlign = Enum.TextXAlignment.Left,
                    position = UDim2.fromOffset(Theme.Space.s + 4, 0),
                    boxSize = UDim2.new(0.6, 0, 1, 0),
                    text = Locale.t("rarity_" .. rarity),
                }),
                Pct = e(Text, {
                    size = "body",
                    xAlign = Enum.TextXAlignment.Right,
                    position = UDim2.new(0.6, 0, 0, 0),
                    boxSize = UDim2.new(0.4, -Theme.Space.xs, 1, 0),
                    color = if p > 0 then Theme.Color.text else Theme.Color.textDim,
                    text = if p > 0 then Format.percent(p, lang) else "—",
                }),
            })
        end
    end
    kids.Note = e(Text, {
        layoutOrder = 30,
        size = "small",
        bold = false,
        wrap = true,
        color = Theme.Color.textDim,
        xAlign = Enum.TextXAlignment.Left,
        boxSize = UDim2.new(1, 0, 0, 0),
        autoSize = Enum.AutomaticSize.Y,
        text = if luck then Locale.t("case_luck") else "",
    })
    return e("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.fromScale(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 6,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    }, kids)
end

function CaseCard.footer(
    c: CaseSlot,
    slotIndex: number,
    now: number,
    coins: number,
    actions: Types.Actions
): { [string]: any }
    local lang = Locale.get()
    local ready = c.readyAt - now <= 0
    if ready then
        return {
            Open = e(Button, {
                textSize = "h2",
                size = UDim2.fromOffset(320, Theme.TouchMin),
                text = Locale.t("case_open"),
                onActivate = function()
                    actions.openCase(slotIndex)
                end,
            }),
        }
    end
    return {
        SpeedUp = e(Button, {
            layoutOrder = 1,
            size = UDim2.fromOffset(300, Theme.TouchMin),
            disabled = coins < c.speedUpCost,
            text = Locale.t("case_speedup", { price = Format.int(c.speedUpCost, lang) }),
            onActivate = function()
                actions.speedUpCase(slotIndex)
            end,
        }),
        Robux = e(Button, {
            layoutOrder = 2,
            variant = "secondary",
            size = UDim2.fromOffset(300, Theme.TouchMin),
            -- contracts §9: в прототипе сервер отвечает уведомлением notice.robux_unavailable (NoticeToast)
            text = Locale.t("case_skip_robux"),
            onActivate = function()
                actions.skipCaseRobux(slotIndex)
            end,
        }),
    }
end

return CaseCard
