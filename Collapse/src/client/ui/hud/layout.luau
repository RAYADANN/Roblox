--!strict
-- Размеры HUD = StarterGui.ScreenGui.HUD.

local HUD_SCALE = 0.85 -- global −15% vs prior layout

-- Money was already −15% from 0.3×0.1; apply HUD_SCALE again with the rest.
local MONEY_W = 0.3 * 0.85 * HUD_SCALE
local MONEY_H = 0.1 * 0.85 * HUD_SCALE
local MONEY_Y = 0.92
-- Icons are 1.5× row height → need gap ≥ 0.5×MONEY_H or they overlap.
local STAT_GAP = math.max(0.055 * HUD_SCALE, MONEY_H * 0.65)
local SPEED_Y = MONEY_Y - MONEY_H - STAT_GAP

local STAT_ICON = {
    size = UDim2.fromScale(0.3, 1.5),
    pos = UDim2.fromScale(0.2, 0.5),
    anchor = Vector2.new(0.5, 0.5),
}
local STAT_AMOUNT = {
    size = UDim2.fromScale(0.6, 1),
    pos = UDim2.fromScale(0.65, 0.5),
    anchor = Vector2.new(0.5, 0.5),
}

local ICON_PAD = 1.5 -- extra clip box so hover scale / labels are not cropped

local SG = {
    money = {
        size = UDim2.fromScale(MONEY_W, MONEY_H),
        pos = UDim2.fromScale(0.14, MONEY_Y),
        anchor = Vector2.new(0.5, 0.5),
        icon = STAT_ICON,
        amount = STAT_AMOUNT,
    },
    speed = {
        size = UDim2.fromScale(MONEY_W, MONEY_H),
        pos = UDim2.fromScale(0.14, 0.82),
        anchor = Vector2.new(0.5, 0.5),
        icon = STAT_ICON,
        amount = STAT_AMOUNT,
    },
    icons = {
        size = UDim2.fromScale(
            0.16 * HUD_SCALE * 0.68 * ICON_PAD,
            0.48 * HUD_SCALE * 0.68 * ICON_PAD
        ),
        pos = UDim2.fromScale(0.09, 0.5),
        anchor = Vector2.new(0.5, 0.5),
        buttonSize = UDim2.fromScale(0.82 / ICON_PAD, 0.42 / ICON_PAD),
        -- Vertical: Shop above Index
        shop = { pos = UDim2.fromScale(0.5, 0.34), anchor = Vector2.new(0.5, 0.5) },
        index = { pos = UDim2.fromScale(0.5, 0.66), anchor = Vector2.new(0.5, 0.5) },
        label = {
            size = UDim2.fromScale(1, 0.37),
            pos = UDim2.fromScale(0.5, 0.95),
            anchor = Vector2.new(0.5, 0.5),
        },
        icon = {
            size = UDim2.fromScale(1, 1),
            pos = UDim2.fromScale(0.5, 0.5),
            anchor = Vector2.new(0.5, 0.5),
        },
    },
    rightIcons = {
        size = UDim2.fromScale(
            0.16 * HUD_SCALE * 0.68 * ICON_PAD,
            0.48 * HUD_SCALE * 0.68 * ICON_PAD
        ),
        pos = UDim2.fromScale(0.91, 0.5),
        anchor = Vector2.new(0.5, 0.5),
        -- Vertical: Rewards above Inventory
        gift = { pos = UDim2.fromScale(0.5, 0.34), anchor = Vector2.new(0.5, 0.5) },
        inventory = { pos = UDim2.fromScale(0.5, 0.66), anchor = Vector2.new(0.5, 0.5) },
    },
}

return SG
