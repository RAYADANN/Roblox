--!strict
-- Inventory assets (StarterGui.Main.Inventory + close / Equip Best).

local function thumb(id: number): string
    return `rbxthumb://type=Asset&id={id}&w=420&h=420`
end

local Assets = {
    --- Title bar (StarterGui Inventory.Title.ImageLabel).
    titleBar = thumb(105712678344252),
    --- Row chrome (StarterGui Inventory.Item.ImageLabel).
    rowBg = thumb(127142786977685),
    unequip = thumb(139082441071809),
    --- Header +1 EQUIP and bottom Equip Best (user id).
    equip = thumb(102732915688009),
    --- Collapse chevron (missing in StarterGui template).
    close = thumb(71889464339387),
}

return Assets
