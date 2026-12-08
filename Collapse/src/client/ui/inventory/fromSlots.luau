--!strict
-- HUD slots (pen / EggPlace) and backpack JSON → roster rows.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContainerLogic = require(ReplicatedStorage.shared.util.ContainerLogic)
local DisplayTextLogic = require(ReplicatedStorage.shared.util.DisplayTextLogic)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local types = require(script.Parent.types)

local function mutationIds(row: { [string]: any }): { string }?
    if typeof(row.mutations) ~= "table" then
        return nil
    end
    local names: { string } = {}
    for _, mut in row.mutations do
        if typeof(mut) == "string" then
            table.insert(names, mut)
        end
    end
    if #names == 0 then
        return nil
    end
    return names
end

local function rowIncome(row: { [string]: any }): number
    if typeof(row.incomeRate) == "number" then
        return row.incomeRate
    end
    local rarity = if typeof(row.rarity) == "string" then row.rarity else "common"
    return ContainerLogic.incomePerSecond(rarity, mutationIds(row))
end

local function toItem(row: { [string]: any }): types.InventoryItem
    local muts = mutationIds(row)
    if muts then
        for i, m in muts do
            muts[i] = DisplayTextLogic.mutationLabel(m)
        end
    end
    return {
        uid = if typeof(row.uid) == "string" then row.uid else "",
        name = if typeof(row.displayName) == "string" then row.displayName else "???",
        incomePerSec = rowIncome(row),
        heroId = if typeof(row.heroId) == "string" then row.heroId else nil,
        rarity = if typeof(row.rarity) == "string"
            then DisplayTextLogic.rarityLabel(row.rarity)
            else nil,
        mutations = muts,
    }
end

local FromSlots = {}

function FromSlots.fromJson(slotsJson: string): { types.InventoryItem }
    local items: { types.InventoryItem } = {}
    for _, row in NetTypes.decodeJsonArray(slotsJson) do
        if typeof(row) == "table" and row.unpacked == true then
            table.insert(items, toItem(row))
        end
    end
    return items
end

--- Unpacked heroes in backpack (not the pen). For Equip Best.
function FromSlots.fromBagJson(inventoryJson: string): { types.InventoryItem }
    local items: { types.InventoryItem } = {}
    for _, row in NetTypes.decodeJsonArray(inventoryJson) do
        if typeof(row) == "table" and row.unpacked == true then
            table.insert(items, toItem(row))
        end
    end
    return items
end

function FromSlots.resolvePen(
    slotsJson: string,
    override: { types.InventoryItem }?,
    mock: { types.InventoryItem }?
): { types.InventoryItem }
    if override ~= nil then
        return override
    end
    -- Live HUD always wins (including empty). Mock only for stories when json nil.
    if typeof(slotsJson) == "string" then
        return FromSlots.fromJson(slotsJson)
    end
    return mock or {}
end

return FromSlots
