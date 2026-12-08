--!strict
-- Scale vs StarterGui.Main.Inventory (panel). Close / Equip Best added.

local SG = {
    panel = {
        size = UDim2.fromScale(0.25, 0.6),
        pos = UDim2.fromScale(0.85, 0.5),
        anchor = Vector2.new(0.5, 0.5),
    },
    title = {
        size = UDim2.fromScale(0.99, 0.15),
        pos = UDim2.fromScale(0.5, 0.08),
        anchor = Vector2.new(0.5, 0.5),
        count = {
            size = UDim2.fromScale(0.4, 0.6),
            pos = UDim2.fromScale(0.2, 0.5),
            anchor = Vector2.new(0.5, 0.5),
        },
        extra = {
            size = UDim2.fromScale(0.5, 0.6),
            pos = UDim2.fromScale(0.7, 0.5),
            anchor = Vector2.new(0.5, 0.5),
        },
    },
    list = {
        size = UDim2.fromScale(1, 0.62),
        pos = UDim2.fromScale(0.5, 0.545),
        anchor = Vector2.new(0.5, 0.5),
        --- Gap title↔list and list↔Equip Best (panel scale).
        stackGap = 0.018,
        padY = 0,
        --- Small gap between rows (panel scale).
        gapY = 0.02,
        bottomReserve = 0.008,
    },
    row = {
        -- Item 0.95×0.15 of panel
        widthScale = 0.95,
        heightScale = 0.15,
        icon = {
            size = UDim2.fromScale(0.24, 0.92),
            pos = UDim2.fromScale(0.14, 0.5),
            anchor = Vector2.new(0.5, 0.5),
            --- Index fill 0.624×1.5, then −20%.
            fill = 0.749,
        },
        name = {
            size = UDim2.fromScale(0.3, 0.9),
            pos = UDim2.fromScale(0.4, 0.5),
            anchor = Vector2.new(0.5, 0.5),
        },
        unequip = {
            size = UDim2.fromScale(0.4, 0.6),
            pos = UDim2.fromScale(0.788, 0.5),
            anchor = Vector2.new(0.5, 0.5),
            labelY = 0.45,
        },
    },
    equipBest = {
        size = UDim2.fromScale(0.95, 0.12),
        pos = UDim2.fromScale(0.5, 0.93),
        anchor = Vector2.new(0.5, 0.5),
    },
    close = {
        size = UDim2.fromScale(0.16, 0.11),
        pos = UDim2.fromScale(-0.03, 0.5),
        anchor = Vector2.new(1, 0.5),
        collapsedSize = UDim2.fromScale(0.04, 0.066),
        collapsedPos = UDim2.fromScale(1, 0.5),
        collapsedAnchor = Vector2.new(1, 0.5),
    },
}

return SG
