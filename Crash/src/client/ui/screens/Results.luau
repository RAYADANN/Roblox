--!strict
-- Экран итогов (GDD 9.4): по порядку, с докруткой чисел — глубина (+рекорд), лучшее комбо,
-- кости, монеты, кейс (если выпал; золотой; из тоннеля), зелье удачи. Одна главная кнопка «Ещё раз».
-- Строки появляются по очереди; кнопка доступна сразу (анимация не блокирует ввод).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BreakIcons = require(script.Parent.Parent.data.BreakIcons)
local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useCountUp = require(script.Parent.Parent.hooks.useCountUp)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local ROW_H = Theme.Text.h2 + 10
local STEP = 0.35 -- пауза между строками, с

type RowProps = {
    order: number,
    label: string,
    value: number?, -- число для докрутки
    format: ((number) -> string)?,
    valueText: string?, -- или готовый текст
    sub: string?,
    highlight: boolean?,
    delay: number?, -- задержка появления; по умолчанию (order − 1) × STEP
    minor: boolean?, -- строка-подпункт (кость): мельче, с отступом
}

local function Row(props: RowProps)
    local delay = props.delay or (props.order - 1) * STEP
    local size: "h2" | "body" = if props.minor then "body" else "h2"
    local rowH = if props.minor then Theme.Text.body + 8 else ROW_H
    local indent = if props.minor then Theme.Space.m else 0
    local appear, motor = useMotor(0)
    React.useEffect(function()
        local th = task.delay(delay, function()
            motor:spring(1, 5, 1) -- без перелёта: строка не вылезает за край окна
        end)
        return function()
            task.cancel(th)
        end
    end, {})
    local count = useCountUp(props.value or 0, Theme.Motion.countUp, delay)
    local fmt = props.format
        or function(v: number)
            return Format.int(v, Locale.get())
        end

    local valueText: any = if props.valueText
        then props.valueText
        else count:map(function(v: number)
            return fmt(v)
        end)

    return e("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = props.order,
        Size = UDim2.new(1, 0, 0, if props.sub then rowH + Theme.Text.small + 4 else rowH),
    }, {
        Scale = e("UIScale", { Scale = appear }),
        Label = e(Text, {
            size = size,
            bold = false,
            xAlign = Enum.TextXAlignment.Left,
            color = Theme.Color.textDim,
            position = UDim2.fromOffset(indent, 0),
            boxSize = UDim2.new(0.55, -indent, 0, rowH),
            text = props.label,
        }),
        Value = e(Text, {
            size = size,
            xAlign = Enum.TextXAlignment.Right,
            color = if props.highlight then Theme.Color.ok else Theme.Color.text,
            position = UDim2.fromScale(0.55, 0),
            boxSize = UDim2.new(0.45, -Theme.Space.xs, 0, rowH),
            text = valueText,
        }),
        Sub = props.sub and e(Text, {
            size = "small",
            xAlign = Enum.TextXAlignment.Right,
            color = if props.highlight then Theme.Color.ok else Theme.Color.textDim,
            position = UDim2.new(0, 0, 0, rowH - 4),
            boxSize = UDim2.new(1, -Theme.Space.xs, 0, Theme.Text.small + 8),
            text = props.sub,
        }) or nil,
    })
end

local function Results(_props: {})
    local actions = StoreContext.useActions()
    local data = StoreContext.useSelector(function(s: Types.State)
        return { result = s.result, best = s.bestDepth }
    end)
    local r = data.result
    if not r then
        return nil
    end
    local lang = Locale.get()

    local boneList: { { bone: string, count: number } } = r.boneList or {}
    local money = function(v: number)
        return Locale.t("money_plus", { n = Format.int(v, lang) })
    end
    -- Порядок (§14): глубина → кости (+список) → машина (детали) → комбо → итого.
    local step = 1
    local extra: { [string]: any } = {}
    step += 1
    extra.BonesMoney = e(Row, {
        order = 100,
        delay = (step - 1) * STEP,
        label = Locale.t("res_bones_money"),
        value = r.boneCoins or 0,
        format = money,
        sub = if #boneList == 0 then Locale.t("res_no_bones") else nil,
    })
    for i, b in boneList do
        local name = Locale.t("bone_" .. b.bone)
        if string.sub(name, 1, 5) == "bone_" then
            name = b.bone
        end
        name = BreakIcons.get("bone", b.bone) .. " " .. name
        extra["Bone" .. i] = e(Row, {
            order = 100 + i,
            delay = (step - 1) * STEP + i * 0.12,
            minor = true,
            label = name,
            valueText = "×" .. b.count,
        })
    end
    step += 1
    extra.CarMoney = e(Row, {
        order = 200,
        delay = (step - 1) * STEP + #boneList * 0.12,
        label = Locale.t("res_car_money", { n = r.carParts or 0 }),
        value = r.carCoins or 0,
        format = money,
    })
    step += 1
    extra.Combo = e(Row, {
        order = 300,
        delay = (step - 1) * STEP + #boneList * 0.12,
        label = Locale.t("res_combo"),
        value = r.bestCombo,
        format = function(v: number)
            return Locale.t("unit_x", { n = Format.int(v, lang) })
        end,
    })
    step += 1
    extra.Crits = e(Row, {
        order = 350,
        delay = (step - 1) * STEP + #boneList * 0.12,
        label = Locale.t("res_crits"),
        value = r.crits or 0,
        highlight = (r.crits or 0) > 0,
    })
    step += 1
    extra.Total = e(Row, {
        order = 400,
        delay = (step - 1) * STEP + #boneList * 0.12,
        label = Locale.t("res_total"),
        value = r.coins,
        format = function(v: number)
            return Locale.t("money", { n = Format.int(v, lang) })
        end,
        highlight = true,
    })

    local rows: { [string]: any } = {
        Extra = e(React.Fragment, nil, extra),
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 0),
        }),
        Pad = e("UIPadding", { PaddingRight = UDim.new(0, 12) }),
        Depth = e(Row, {
            order = 1,
            label = Locale.t("res_depth"),
            value = r.depth,
            format = function(v: number)
                return Locale.t("unit_m", { n = Format.int(v, lang) })
            end,
            sub = if r.isRecord
                then Locale.t("res_record")
                else Locale.t(
                    "res_best",
                    { depth = Format.int(math.max(data.best, r.depth), lang) }
                ),
            highlight = r.isRecord,
        }),
        Potion = r.luckPotion and e(Row, {
            order = 900,
            delay = (step + 1) * STEP,
            label = "",
            valueText = Locale.t("res_potion"),
            highlight = true,
        }) or nil,
    }

    return e(Modal, {
        title = Locale.t("res_title"),
        width = 640,
        height = 620,
        footer = {
            Again = e(Button, {
                text = Locale.t("res_again"),
                textSize = "h2",
                size = UDim2.fromOffset(320, Theme.TouchMin),
                onActivate = function()
                    actions.closeResults()
                end,
            }),
        },
    }, {
        Scroll = e("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.fromScale(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 6,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, rows),
    })
end

return Results
