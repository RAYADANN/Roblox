--!nonstrict
-- ui Boot (ui v1): the UI entry point — a LocalScript inside StarterPlayerScripts.Client.ui (runs by itself, the
-- client Boot of coder-systems is not touched). Waits for Systems / Run, takes over the core Skip button and world
-- banner (Run.BuiltinSkip / BuiltinBanner = false), replaces the door sign (Run/Signs.Make), starts the world labels
-- and mounts the React UI:
--   ScreenGui «DoorUI»  (IgnoreGuiInset, full screen, DisplayOrder 10) — windows, popups, hints, toasts
--   ScreenGui «DoorHUD» (ScreenInsets CoreUISafeInsets, DisplayOrder 5) — the HUD (portal), out of the top bar / notch
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local client = script.Parent.Parent
client:WaitForChild("Systems")
client:WaitForChild("Run")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)

local ui = script.Parent
local Bridge = require(ui.Bridge)
Bridge.TakeOverRunUi()

for _, name in { "DoorSign", "ItemTags", "BaseSigns", "Leaderboards" } do
	local ok, err = pcall(function()
		require(ui.world:FindFirstChild(name)).Start()
	end)
	if not ok then
		warn("[UI] world/" .. name .. " failed:", err)
	end
end

local pg = player:WaitForChild("PlayerGui")

local function screen(name: string, order: number, safe: boolean): ScreenGui
	local old = pg:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	if safe then
		g.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	else
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.None
	end
	g.Parent = pg
	return g
end

local hud = screen("DoorHUD", 5, true)
local main = screen("DoorUI", 10, false)

local root = ReactRoblox.createRoot(main)
root:render(React.createElement(require(ui.Root), { hudGui = hud }))

print("[StealADoor] ui ready")
