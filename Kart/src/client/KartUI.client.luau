--!nonstrict
-- KartUI (client, ui-react 07.11): starts the React UI — ONE ReactRoblox root in ScreenGui «KartUI» (PlayerGui),
-- tree: PlayerDataProvider (PlayerState ← PlayerDataSync, EQUIP → Net.Equip) → App (open window from ui/WindowStore)
-- + HudRoot (ui-hud 07.11: lobby HUD, combat HUD, death screen — portals into their own ScreenGuis CombatHud /
-- KartLobby / KartDeath; Hud API events from ItemClient arrive through ui/hud/HudBus).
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
local HudRoot = require(ui:WaitForChild("hud"):WaitForChild("HudRoot"))
local HudContext = require(ui.hud:WaitForChild("HudContext"))
local DeathActions = require(ui.hud:WaitForChild("DeathActions")) -- also starts RespawnFx (respawn camera)
local KartInput = require(script.Parent:WaitForChild("KartInput"))
require(script.Parent:WaitForChild("ShopClient")).Start() -- coder-shop 07.11: CaseResult / DailyState / settings sync
require(script.Parent:WaitForChild("StallShop")) -- walk up to LobbyIsland.Stall → Bucks shop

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

-- old StarterGui windows that are not React yet (KartShop): their Open BindableEvent; extra args go to Fire
-- (KartShop: section id, e.g. openLegacy("KartShop", "Coins") — the coin shop «+», ui-react 07.11)
local function openLegacy(name: string, ...)
	local g = pg:FindFirstChild(name)
	local ev = g and g:FindFirstChild("Open")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire(...)
	end
end

-- old KartShop (Robux): open on a section / close (it hides the lobby + HUD layers itself, by name)
local function openShop(section: string?)
	local g = pg:FindFirstChild("KartShop")
	local ev = g and g:FindFirstChild("Open")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire(section)
	end
end
local function closeShop()
	local g = pg:FindFirstChild("KartShop")
	local ev = g and g:FindFirstChild("Close")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire()
	end
end

local hudCtx = {
	playerGui = pg,
	kartInput = KartInput,
	actions = DeathActions,
	openShop = openShop,
	closeShop = closeShop,
	-- coder-kart's test pad has no rounds: no combat HUD there (as CombatClient)
	noCombatHud = workspace:GetAttribute("KartTestSpawn") == true,
}

local root = ReactRoblox.createRoot(gui)
root:render(React.createElement(PlayerDataProvider, { source = PlayerState, onEquip = onEquip }, {
	App = React.createElement(App, { playerGui = pg, openLegacy = openLegacy }),
	Hud = React.createElement(HudContext.Provider, { value = hudCtx }, {
		Root = React.createElement(HudRoot),
	}),
}))

if workspace:GetAttribute("InventoryPreview") then
	task.delay(2, WindowStore.open, "Inventory")
end
-- ui-react 07.11: Studio preview of ANY window — workspace attribute WindowPreview = "BucksShop" | "Settings" |
-- "Rewards" | "Inventory" opens it, "" closes (also lets an agent open windows from the Studio command bar in Play)
workspace:GetAttributeChangedSignal("WindowPreview"):Connect(function()
	local id = workspace:GetAttribute("WindowPreview")
	if type(id) == "string" and id ~= "" then
		WindowStore.open(id)
	else
		WindowStore.close()
	end
end)
workspace:GetAttributeChangedSignal("InventoryPreview"):Connect(function()
	if workspace:GetAttribute("InventoryPreview") then
		WindowStore.open("Inventory")
	else
		WindowStore.close("Inventory")
	end
end)
