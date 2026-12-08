--!nonstrict
-- KartInventory (client, ui-inv 06.11): inventory window = StarterGui.KartInventory + KartInventoryView.Mount.
-- Data: PlayerState (PlayerDataSync: equippedKart, ownedKarts, ownedKillFx); what the sync does not carry yet
-- (owned skills, deck, equipped kill effect, kart rarity, kill effect list) = KartInventoryView mocks.
-- EQUIP: local only + gui.Equip:Fire(kind, id) + print — the server event Equip is coder's task (docs/reports/ui_inventory.md).
-- Open from any client script: PlayerGui.KartInventory.Open:Fire()  or  :Fire("Skills")  (Karts / Skills / KillFx).
-- Studio preview without the lobby: workspace attribute InventoryPreview = true opens it.
local Players = game:GetService("Players")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local View = require(script.Parent:WaitForChild("KartInventoryView"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = Tpl.Screen("KartInventory")
gui.Enabled = false

local mock = View.MockState() -- local copy: EQUIP changes it until the server event exists
local function getState()
	local s = PlayerState.Get()
	if s then
		mock.coins = s.coins
		mock.equippedKart = s.equippedKart
		mock.ownedKarts = s.ownedKarts
		if s.ownedKillFx and #s.ownedKillFx > 0 then
			mock.ownedKillFx = s.ownedKillFx
		end
	end
	return mock
end

local inv = View.Mount(gui, { playerGui = pg, getState = getState, stateChanged = PlayerState.Changed })
Tpl.Find(gui, "Open").Event:Connect(inv.open)
Tpl.Find(gui, "Close").Event:Connect(inv.close)
if workspace:GetAttribute("InventoryPreview") then
	task.delay(2, inv.open)
end
workspace:GetAttributeChangedSignal("InventoryPreview"):Connect(function()
	if workspace:GetAttribute("InventoryPreview") then
		inv.open()
	else
		inv.close()
	end
end)
