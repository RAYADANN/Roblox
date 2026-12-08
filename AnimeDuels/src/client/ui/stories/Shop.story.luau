--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.Shop — Магазин техник

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local ShopWindow = require(script.Parent.Parent.windows.ShopWindow)

return mount.scaled(React.createElement(ShopWindow, {
	profile = Mocks.profile(),
	onBuy = function(id) print("buy", id) end,
	onEquip = function(slot, id) print("equip", slot, id) end,
	onClose = function() print("close") end,
}))
