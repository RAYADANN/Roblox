--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.Inventory — Инвентарь / экипировка

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local InventoryWindow = require(script.Parent.Parent.windows.InventoryWindow)

-- initialTab: "BladeSkin" | "GunSkin" | "Technique"
return mount.scaled(React.createElement(InventoryWindow, {
	profile = Mocks.profile(),
	initialTab = "BladeSkin",
	onEquip = function(slot, id) print("equip", slot, id) end,
	onClose = function() print("close") end,
}))
