--!strict
-- Pen roster: animals currently on EggPlace. Backpack UI comes later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local InventoryImageButton = require(script.Parent.components.InventoryImageButton)
local InventoryRow = require(script.Parent.components.InventoryRow)
local MotionPresets = require(script.Parent.Parent.motion.MotionPresets)
local PenRosterLogic = require(ReplicatedStorage.shared.util.PenRosterLogic)
local SG = require(script.Parent.layout)
local StrokeText = require(script.Parent.Parent.shop.components.StrokeText)
local assets = require(script.Parent.assets)
local tokens = require(script.Parent.tokens)
local types = require(script.Parent.types)
local useFlipperSpring = require(script.Parent.Parent.hooks.useFlipperSpring)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)

export type Props = {
    items: { types.InventoryItem },
    maxSlots: number,
    extraSlotText: string?,
    open: boolean?,
    onClose: (() -> ())?,
    onUnequip: ((uid: string) -> ())?,
    onEquipBest: (() -> ())?,
    onBuyExtraSlot: (() -> ())?,
}

type ListMetrics = {
    rowW: number,
    rowH: number,
    gapY: number,
    canvasY: number,
    listTop: number,
    listH: number,
    equipTop: number,
    equipH: number,
}

local function InventoryPanel(props: Props): React.Node
    local items = table.clone(props.items)
    table.sort(items, PenRosterLogic.incomeFirst)
    local maxSlots = math.max(1, props.maxSlots)
    local equipped = #items
    local extraText = props.extraSlotText or "+ 1 EQUIP"
    local open = props.open == true
    local shown = useFlipperSpring(if open then 1 else 0, MotionPresets.SPRING_SNAPPY)
    local closeScale, closeHandlers = useHoverPress({})

    local metricsB, setMetrics = React.useBinding({
        rowW = 0,
        rowH = 0,
        gapY = 0,
        canvasY = 0,
        listTop = 0,
        listH = 0,
        equipTop = 0,
        equipH = 0,
    } :: ListMetrics)
    local lastKeyRef = React.useRef("")
    local panelRef = React.useRef(nil :: Frame?)

    local function syncMetrics(panel: Frame)
        local ax = panel.AbsoluteSize.X
        local ay = panel.AbsoluteSize.Y
        if ax <= 1 or ay <= 1 then
            return
        end
        local titleBottom = ay * (SG.title.pos.Y.Scale + SG.title.size.Y.Scale * 0.5)
        local stackGap = ay * SG.list.stackGap
        local bottomReserve = ay * SG.list.bottomReserve
        local equipH = ay * SG.equipBest.size.Y.Scale
        local rowW = ax * SG.row.widthScale
        local rowH = ay * SG.row.heightScale
        local gapY = ay * SG.list.gapY
        local n = #items
        local contentH = if n == 0 then 0 else n * rowH + math.max(0, n - 1) * gapY
        local listTop = titleBottom + stackGap
        local equipTop = ay - bottomReserve - equipH
        local listH = math.max(0, equipTop - stackGap - listTop)
        local canvasY = contentH
        local key = string.format("%.1f:%.1f:%.1f:%.1f:%d", rowW, rowH, listH, equipTop, n)
        if lastKeyRef.current == key then
            return
        end
        lastKeyRef.current = key
        setMetrics({
            rowW = rowW,
            rowH = rowH,
            gapY = gapY,
            canvasY = canvasY,
            listTop = listTop,
            listH = listH,
            equipTop = equipTop,
            equipH = equipH,
        })
    end

    React.useEffect(function()
        lastKeyRef.current = ""
        local panel = panelRef.current
        if panel ~= nil then
            syncMetrics(panel)
        end
        return nil
    end, { #items })

    local function onClose()
        if props.onClose then
            props.onClose()
        end
    end

    local function onUnequip(uid: string)
        if props.onUnequip then
            props.onUnequip(uid)
        end
    end

    local rows: { [string]: React.Node } = {
        Layout = React.createElement("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Top,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = metricsB:map(function(m: ListMetrics): UDim
                return UDim.new(0, m.gapY)
            end),
        }),
    }
    for i, item in items do
        rows["R" .. item.uid] = React.createElement(InventoryRow, {
            item = item,
            layoutOrder = i,
            size = metricsB:map(function(m: ListMetrics): UDim2
                return UDim2.fromOffset(m.rowW, m.rowH)
            end),
            onUnequip = onUnequip,
        })
    end

    local restX = SG.panel.pos.X.Scale
    local panelX = restX + (1 - shown) * 0.28
    local panelScale = 0.9 + 0.1 * shown

    local closeBtn = React.createElement("ImageButton", {
        Size = SG.close.size,
        Position = SG.close.pos,
        AnchorPoint = SG.close.anchor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = assets.close,
        ScaleType = Enum.ScaleType.Fit,
        AutoButtonColor = false,
        ImageTransparency = 1 - shown,
        ZIndex = 20,
        [React.Event.Activated] = onClose,
        [React.Event.MouseEnter] = closeHandlers.onMouseEnter,
        [React.Event.MouseLeave] = closeHandlers.onMouseLeave,
        [React.Event.MouseButton1Down] = closeHandlers.onMouseDown,
        [React.Event.MouseButton1Up] = closeHandlers.onMouseUp,
    }, {
        Scale = React.createElement("UIScale", { Scale = closeScale }),
    })

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 12,
        Active = false,
    }, {
        Cluster = React.createElement("Frame", {
            Size = SG.panel.size,
            Position = UDim2.fromScale(panelX, SG.panel.pos.Y.Scale),
            AnchorPoint = SG.panel.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = shown > 0.02,
            Active = shown > 0.12,
            ClipsDescendants = false,
            ZIndex = 1,
        }, {
            Scale = React.createElement("UIScale", { Scale = panelScale }),
            Close = closeBtn,
            -- Stroke outside CanvasGroup — in-group UIStroke is clipped to the fill.
            Stroke = React.createElement("UIStroke", {
                Color = tokens.titleShadow,
                Thickness = tokens.strokePanel,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
            }),
            Body = React.createElement("CanvasGroup", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                GroupTransparency = 1 - shown,
                ZIndex = 1,
            }, {
                Panel = React.createElement("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = tokens.windowBg,
                    BackgroundTransparency = tokens.windowBgTransparency,
                    BorderSizePixel = 0,
                    ZIndex = 1,
                    ref = function(panel: Frame?)
                        panelRef.current = panel
                        if panel ~= nil then
                            syncMetrics(panel)
                        end
                    end,
                    [React.Change.AbsoluteSize] = function(panel: Frame)
                        syncMetrics(panel)
                    end,
                }, {
                    Title = React.createElement("Frame", {
                        Size = SG.title.size,
                        Position = SG.title.pos,
                        AnchorPoint = SG.title.anchor,
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ZIndex = 2,
                    }, {
                        Stroke = React.createElement("UIStroke", {
                            Color = tokens.titleShadow,
                            Thickness = tokens.strokeCard,
                            StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                        }),
                        Bg = React.createElement("ImageLabel", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Image = assets.titleBar,
                            ScaleType = Enum.ScaleType.Stretch,
                            ZIndex = 1,
                        }),
                        Count = React.createElement(StrokeText, {
                            text = `{equipped}/{maxSlots}`,
                            strokeThickness = tokens.strokeText,
                            size = SG.title.count.size,
                            position = SG.title.count.pos,
                            anchorPoint = SG.title.count.anchor,
                            zIndex = 3,
                        }),
                        Extra = React.createElement(InventoryImageButton, {
                            image = assets.equip,
                            text = extraText,
                            size = SG.title.extra.size,
                            position = SG.title.extra.pos,
                            anchorPoint = SG.title.extra.anchor,
                            zIndex = 3,
                            onActivated = function()
                                if props.onBuyExtraSlot then
                                    props.onBuyExtraSlot()
                                end
                            end,
                        }),
                    }),
                    List = React.createElement("ScrollingFrame", {
                        Size = metricsB:map(function(m: ListMetrics): UDim2
                            return UDim2.new(1, 0, 0, m.listH)
                        end),
                        Position = metricsB:map(function(m: ListMetrics): UDim2
                            return UDim2.new(0.5, 0, 0, m.listTop)
                        end),
                        AnchorPoint = Vector2.new(0.5, 0),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ScrollBarThickness = 4,
                        ScrollBarImageColor3 = tokens.titleWhite,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        CanvasSize = metricsB:map(function(m: ListMetrics): UDim2
                            return UDim2.fromOffset(0, m.canvasY)
                        end),
                        AutomaticCanvasSize = Enum.AutomaticSize.None,
                        ClipsDescendants = true,
                        ZIndex = 2,
                    }, rows),
                    EquipBest = React.createElement(InventoryImageButton, {
                        image = assets.equip,
                        text = "Equip Best",
                        size = metricsB:map(function(m: ListMetrics): UDim2
                            return UDim2.new(SG.equipBest.size.X.Scale, 0, 0, m.equipH)
                        end),
                        position = metricsB:map(function(m: ListMetrics): UDim2
                            return UDim2.new(0.5, 0, 0, m.equipTop)
                        end),
                        anchorPoint = Vector2.new(0.5, 0),
                        zIndex = 4,
                        onActivated = function()
                            if props.onEquipBest then
                                props.onEquipBest()
                            end
                        end,
                    }),
                }),
            }),
        }),
    })
end

return InventoryPanel
