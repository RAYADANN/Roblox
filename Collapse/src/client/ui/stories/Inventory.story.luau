--!strict
-- Hoarcekat: right-side Inventory. Path: ReplicatedStorage.UI.stories.Inventory

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local InventoryPanel = require(script.Parent.Parent.inventory.InventoryPanel)
local MockData = require(script.Parent.Parent.inventory.MockData)
local mount = require(script.Parent.mount)

local function Story(): React.Node
    return React.createElement(InventoryPanel, {
        open = true,
        items = MockData.items(),
        maxSlots = 12,
        onUnequip = function(uid: string)
            print(`[Inventory] unequip {uid}`)
        end,
        onEquipBest = function()
            print("[Inventory] Equip Best")
        end,
        onBuyExtraSlot = function()
            print("[Inventory] +1 EQUIP")
        end,
        onClose = function()
            print("[Inventory] close")
        end,
    })
end

return mount.screen(React.createElement(Story))
