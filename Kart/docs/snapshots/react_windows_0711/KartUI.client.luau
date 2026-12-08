--!nonstrict
-- KartUI (client, ui-react 07.11): starts the React UI — ONE ReactRoblox root in ScreenGui «KartUI» (PlayerGui),
-- tree: PlayerDataProvider (PlayerState ← PlayerDataSync, EQUIP → Net.Equip) → App (open window from ui/WindowStore).
-- Open a window from any client script:  require(Client.ui.WindowStore).open("Inventory", { tab = "Skills" })
-- Studio preview without the lobby: workspace attribute InventoryPreview = true opens the inventory.
-- How the UI is built and how to add a window: docs/reports/ui_react_foundation.md.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("React"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("ReactRoblox"))

local ui = script.Parent:WaitForChild("ui")
local App = require(ui:WaitForChild("App"))
local WindowStore = require(ui:WaitForChild("WindowStore"))
local PlayerDataProvider = require(ui:WaitForChild("context"):WaitForChild("PlayerDataProvider"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("KartUI")
if old then
	old:Destroy()
end
local gui = Instance.new("ScreenGui")
gui.Name = "KartUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 21 -- above lobby / HUD (20), below the old KartShop if both ever show
gui.Parent = pg

local function onEquip(kind: string, id: string, slot: number?)
	Net.Equip.Fire({ kind = kind, id = id, slot = slot })
end

-- old StarterGui windows that are not React yet (KartShop): their Open BindableEvent
local function openLegacy(name: string)
	local g = pg:FindFirstChild(name)
	local ev = g and g:FindFirstChild("Open")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire()
	end
end

local root = ReactRoblox.createRoot(gui)
root:render(React.createElement(PlayerDataProvider, { source = PlayerState, onEquip = onEquip }, {
	App = React.createElement(App, { playerGui = pg, openLegacy = openLegacy }),
}))

if workspace:GetAttribute("InventoryPreview") then
	task.delay(2, WindowStore.open, "Inventory")
end
workspace:GetAttributeChangedSignal("InventoryPreview"):Connect(function()
	if workspace:GetAttribute("InventoryPreview") then
		WindowStore.open("Inventory")
	else
		WindowStore.close("Inventory")
	end
end)
