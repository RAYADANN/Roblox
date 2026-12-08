--!nonstrict
-- KartInventory (client, ui-inv 06.11 + coder 06.11): inventory window = StarterGui.KartInventory + KartInventoryView.Mount.
-- Data: PlayerState (PlayerDataSync: equippedKart, ownedKarts, ownedCards, deck, ownedKillFx, equippedKillFx).
-- EQUIP: the view updates its local copy at once and fires gui.Equip(kind, id) → Zap Equip (C→S); the server checks
-- ownership, saves and answers with PlayerDataSync → the window refreshes from the real data (a refused Equip snaps back).
-- Open from any client script: PlayerGui.KartInventory.Open:Fire()  or  :Fire("Skills")  (Karts / Skills / KillFx).
-- Studio preview without the lobby: workspace attribute InventoryPreview = true opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local View = require(script.Parent:WaitForChild("KartInventoryView"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = Tpl.Screen("KartInventory")
gui.Enabled = false

-- fresh copy every time (the view edits its state locally on EQUIP; PlayerState stays the server's snapshot)
local function getState()
	local s = PlayerState.Get()
	if not s then -- profile not loaded yet: starter items only
		return {
			coins = 0, equippedKart = "", ownedKarts = {}, ownedSkills = table.clone(CardConfig.DefaultDeck),
			deck = table.clone(CardConfig.DefaultDeck), ownedKillFx = { KillFxConfig.Default }, equippedKillFx = KillFxConfig.Default,
		}
	end
	return {
		coins = s.coins,
		equippedKart = s.equippedKart,
		ownedKarts = table.clone(s.ownedKarts),
		ownedSkills = table.clone(s.ownedCards),
		deck = table.clone(s.deck),
		ownedKillFx = table.clone(s.ownedKillFx),
		equippedKillFx = s.equippedKillFx,
	}
end

Tpl.Find(gui, "Equip").Event:Connect(function(kind, id)
	if (kind == "Kart" or kind == "Skill" or kind == "KillFx") and type(id) == "string" then
		Net.Equip.Fire({ kind = kind, id = id })
	end
end)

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
