--!strict
-- Гараж (GDD 8, 14.2): общие места (пусто / машина / кейс с таймером), коллекция машин,
-- касса и сбор, покупка места с ценой, очередь кейсов. Нажатие на место/машину открывает
-- карточку машины или кейса внутри того же окна (кнопка «назад»).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local CaseCard = require(script.Parent.CaseCard)
local CaseOdds = require(script.Parent.Parent.data.CaseOdds)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local VehicleCard = require(script.Parent.VehicleCard)
local useServerNow = require(script.Parent.Parent.hooks.useServerNow)

local e = React.createElement

type View =
    { kind: "List" }
    | { kind: "Vehicle", uid: string }
    | { kind: "Sell", uid: string }
    | { kind: "Case", slot: number }
type Tab = "Slots" | "Collection"

local CELL = Vector2.new(188, 124)

local function findVehicle(s: Types.State, uid: string): Types.OwnedVehicle?
    for _, v in s.vehicles do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

-- Ячейка сетки: кнопка с 2–3 строками текста и полоской редкости.
local function Cell(
    props: {
        order: number,
        title: string,
        line2: string?,
        line3: string?,
        rarity: Types.Rarity?,
        dim: boolean?,
        selected: boolean?,
        onActivate: (() -> ())?,
        -- кнопка внутри ячейки (инвентарь кейсов: «Поставить»)
        actionText: string?,
        actionDisabled: boolean?,
        onAction: (() -> ())?,
    }
)
    local hover, setHover = React.useState(false)
    return e("TextButton", {
        LayoutOrder = props.order,
        AutoButtonColor = false,
        Text = "",
        Active = props.onActivate ~= nil,
        BackgroundColor3 = if hover then Theme.Color.secondary else Theme.Color.panelAlt,
        BackgroundTransparency = if props.dim then 0.5 else 0,
        [React.Event.MouseEnter] = function()
            setHover(true)
        end,
        [React.Event.MouseLeave] = function()
            setHover(false)
        end,
        [React.Event.Activated] = function()
            if props.onActivate then
                props.onActivate()
            end
        end,
    }, {
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Stroke = e("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Thickness = if props.selected then 4 else Theme.StrokeThickness,
            Color = if props.selected then Theme.Color.text else Theme.Color.stroke,
        }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, Theme.Space.xs),
            PaddingRight = UDim.new(0, Theme.Space.xs),
            PaddingTop = UDim.new(0, Theme.Space.xs),
        }),
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 2),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        }),
        Title = e(Text, {
            layoutOrder = 1,
            size = "body",
            wrap = true,
            boxSize = UDim2.new(1, 0, 0, 2 * Theme.Text.body + 4),
            text = props.title,
            color = if props.dim then Theme.Color.textDim else Theme.Color.text,
        }),
        L2 = props.line2 and e(Text, {
            layoutOrder = 2,
            size = "small",
            bold = false,
            color = Theme.Color.textDim,
            text = props.line2,
        }) or nil,
        L3 = props.line3 and e(Text, {
            layoutOrder = 3,
            size = "small",
            text = props.line3,
        }) or nil,
        Action = props.actionText and e(Button, {
            layoutOrder = 4,
            textSize = "small",
            size = UDim2.new(1, 0, 0, Theme.TouchMin),
            disabled = props.actionDisabled,
            text = props.actionText,
            onActivate = props.onAction,
        }) or nil,
        -- Полоска редкости сверху карточки (цвет — предложение GDD 6.1).
        Rarity = props.rarity and e("Frame", {
            LayoutOrder = 0,
            Size = UDim2.new(0.6, 0, 0, 6),
            BackgroundColor3 = Theme.Rarity[props.rarity],
            BorderSizePixel = 0,
        }) or nil,
    })
end

local function Grid(props: { children: any })
    return e("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.fromScale(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 6,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, {
        Grid = e("UIGridLayout", {
            CellSize = UDim2.fromOffset(CELL.X, CELL.Y),
            CellPadding = UDim2.fromOffset(Theme.Space.s, Theme.Space.s),
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        }),
        Pad = e("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, Theme.Space.s),
        }),
        Kids = e(React.Fragment, nil, props.children),
    })
end

local function Garage(props: { onClose: () -> () })
    local ctx = StoreContext.useCtx()
    local actions = ctx.actions
    local s = StoreContext.useSelector(function(st: Types.State)
        return st
    end)
    local view: View, setView = React.useState({ kind = "List" } :: View)
    local tab: Tab, setTab = React.useState("Slots" :: Tab)
    local now = useServerNow()
    local lang = Locale.get()

    local back = function()
        setView({ kind = "List" })
    end

    -- Карточка машины
    if view.kind == "Vehicle" then
        local v = findVehicle(s, view.uid)
        if v then
            return e(Modal, {
                title = Locale.vehicleName(v),
                width = 840, -- три кнопки снизу (Прокачать / Выбрать / Продать)
                height = 600,
                onBack = back,
                onClose = props.onClose,
                footer = VehicleCard.footer(v, s, actions, function()
                    setView({ kind = "Sell", uid = v.uid })
                end),
            }, { Body = VehicleCard.body(v) })
        end
    elseif view.kind == "Sell" then
        local v = findVehicle(s, view.uid)
        if v then
            local uid = v.uid
            return e(Modal, {
                title = Locale.vehicleName(v),
                width = 640,
                height = 400,
                onBack = function()
                    setView({ kind = "Vehicle", uid = uid })
                end,
                onClose = props.onClose,
                footer = VehicleCard.sellFooter(function()
                    actions.sellVehicle(uid)
                    setView({ kind = "List" })
                end, function()
                    setView({ kind = "Vehicle", uid = uid })
                end),
            }, { Body = VehicleCard.sellBody(v) })
        end
    elseif view.kind == "Case" then
        local slot = s.slots[view.slot]
        if slot and slot.kind == "Case" then
            local c = slot :: CaseCard.CaseSlot
            return e(Modal, {
                title = CaseCard.title(c),
                width = 720,
                height = 640,
                onBack = back,
                onClose = props.onClose,
                footer = CaseCard.footer(c, view.slot, now, s.coins, actions),
            }, {
                Body = CaseCard.body(
                    c,
                    now,
                    CaseOdds.forTier(s.caseShop, c.tier),
                    (s.luckUntil or 0) > os.time()
                ),
            })
        end
    end

    -- Список
    local used = 0
    local onSlots: { [string]: boolean } = {}
    local cells: { [string]: any } = {}
    for i, slot in s.slots do
        if slot.kind == "Empty" then
            cells["S" .. i] = e(Cell, {
                order = i,
                title = Locale.t("gar_empty"),
                dim = true,
            })
        elseif slot.kind == "Vehicle" then
            used += 1
            local uid = slot.uid
            onSlots[uid] = true
            local v = findVehicle(s, uid)
            cells["S" .. i] = e(Cell, {
                order = i,
                title = if v then Locale.vehicleName(v) else "?",
                line2 = if v then Locale.t("rarity_" .. v.rarity) else nil,
                line3 = if v
                    then Locale.t("gar_level", { lvl = v.level, max = v.maxLevel })
                    else nil,
                rarity = if v then v.rarity else nil,
                selected = s.selectedUid == uid,
                onActivate = function()
                    setView({ kind = "Vehicle", uid = uid })
                end,
            })
        elseif slot.kind == "Case" then
            used += 1
            local c = slot :: CaseCard.CaseSlot
            local left = c.readyAt - now
            cells["S" .. i] = e(Cell, {
                order = i,
                title = CaseCard.title(c),
                line2 = if left <= 0 then nil else Format.timer(left),
                line3 = if left <= 0 then Locale.t("gar_case_ready") else nil,
                onActivate = function()
                    setView({ kind = "Case", slot = i })
                end,
            })
        end
    end

    -- Кейсы в запасе (caseInventory, этап 1в): «Поставить» → placeCase(i), если есть пустое место.
    local hasFree = false
    for _, slot in s.slots do
        if slot.kind == "Empty" then
            hasFree = true
            break
        end
    end
    local inventory: { Types.CaseItem } = s.caseInventory or {}
    for i, item in inventory do
        cells["I" .. i] = e(Cell, {
            order = 100 + i,
            title = CaseCard.title(item),
            actionText = if hasFree then Locale.t("gar_place") else Locale.t("gar_no_free_slot"),
            actionDisabled = not hasFree,
            onAction = function()
                actions.placeCase(i)
            end,
        })
    end

    local coll: { [string]: any } = {}
    for i, v in s.vehicles do
        local uid = v.uid
        coll["V" .. i] = e(Cell, {
            order = i,
            title = Locale.vehicleName(v),
            line2 = Locale.t("rarity_" .. v.rarity),
            line3 = if s.selectedUid == uid
                then Locale.t("gar_selected")
                else Locale.t("gar_level", { lvl = v.level, max = v.maxLevel }),
            rarity = v.rarity,
            selected = s.selectedUid == uid,
            onActivate = function()
                setView({ kind = "Vehicle", uid = uid })
            end,
        })
    end

    local TOP = Theme.TouchMin + Theme.Space.s

    return e(Modal, {
        title = Locale.t("gar_title"),
        width = 960,
        height = 680,
        onClose = props.onClose,
        footer = {
            Buy = e(Button, {
                layoutOrder = 1,
                size = UDim2.fromOffset(340, Theme.TouchMin),
                disabled = s.coins < s.slotPrice,
                text = Locale.t("gar_buy_slot", { price = Format.int(s.slotPrice, lang) }),
                onActivate = function()
                    actions.buySlot()
                end,
            }),
        },
    }, {
        Top = e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Theme.TouchMin),
        }, {
            List = e("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, Theme.Space.xs),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
            TabSlots = e(Button, {
                layoutOrder = 1,
                variant = "secondary",
                textSize = "small",
                selected = tab == "Slots",
                size = UDim2.fromOffset(190, Theme.TouchMin),
                text = Locale.t("gar_slots", { used = used, total = #s.slots }),
                onActivate = function()
                    setTab("Slots")
                end,
            }),
            TabColl = e(Button, {
                layoutOrder = 2,
                variant = "secondary",
                textSize = "small",
                selected = tab == "Collection",
                size = UDim2.fromOffset(190, Theme.TouchMin),
                text = Locale.t("gar_collection", { n = #s.vehicles }),
                onActivate = function()
                    setTab("Collection")
                end,
            }),
        }),
        Queue = (s.caseQueue > 0 or #inventory > 0) and e(Text, {
            size = "small",
            color = Theme.Color.ok,
            xAlign = Enum.TextXAlignment.Left,
            position = UDim2.fromOffset(0, TOP - 4),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.small + 4),
            text = Locale.t("gar_queue", { n = s.caseQueue }) .. (if #inventory > 0
                then " · " .. Locale.t("gar_inventory", { n = #inventory })
                else ""),
        }) or nil,
        Content = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, TOP + Theme.Text.small + 4),
            Size = UDim2.new(1, 0, 1, -(TOP + Theme.Text.small + 4)),
        }, {
            Grid = if tab == "Slots"
                then e(Grid, nil, cells)
                elseif #s.vehicles == 0 then e(
                    Text,
                    { size = "body", text = Locale.t("gar_no_vehicles") }
                )
                else e(Grid, nil, coll),
        }),
    })
end

return Garage
