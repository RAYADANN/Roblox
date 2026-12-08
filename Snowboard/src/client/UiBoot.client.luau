--!nonstrict
-- UiBoot (Snowboard ui 09.11): starts the React UI — ONE ReactRoblox root in ScreenGui «SnowUI» (windows, DisplayOrder 21)
-- + UiRoot (lobby HUD / ride HUD / results / toasts as portals into their own ScreenGuis) + the lobby leaderboard
-- (SurfaceGui) + settings appliers. Look = Kart UI (ui/Theme = Kart UiTheme + Snowboard additions).
-- Open a window from any client script: require(Client.ui.WindowStore).open("Boards" | "Shop" | "Daily" | "Zones" | "Settings")
-- Studio preview: workspace attribute WindowPreview = "<id>" opens it, "" closes.
-- loading-screen (11.11): UI starts after the player leaves the loading screen (ReplicatedFirst/Loading)
require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LoadingGate")).Wait()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("React"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("ReactRoblox"))

local ui = script.Parent:WaitForChild("ui")
local Bridge = require(ui:WaitForChild("Bridge"))
local App = require(ui:WaitForChild("App"))
local UiRoot = require(ui:WaitForChild("UiRoot"))
local WindowStore = require(ui:WaitForChild("WindowStore"))
local SettingsStore = require(ui:WaitForChild("SettingsStore"))
local LeaderBoard = require(ui:WaitForChild("world"):WaitForChild("LeaderBoard"))

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("SnowUI")
if old then
	old:Destroy()
end
local gui = Instance.new("ScreenGui")
gui.Name = "SnowUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
-- ui-phone v3 (Daniil 12.11 19:08: «почему интерфейс не во всё окно?»): the windows' dim / backdrop goes edge to edge
-- (the default DeviceSafeInsets cut it into a visible rectangle); Window keeps its CONTENT in util/SafeArea itself
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 21
gui.Parent = pg

local root = ReactRoblox.createRoot(gui)
root:render(React.createElement(React.Fragment, nil, {
	App = React.createElement(App, { playerGui = pg }),
	Root = React.createElement(UiRoot, { playerGui = pg }),
}))

LeaderBoard.Start(pg)

-- onboarding v3 (17.11): a newcomer (TutorialDone = false, no runs) is led PLAY → Main Line → GO! by a spotlight
do
	local ok, err = pcall(function()
		require(ui:WaitForChild("onboarding"):WaitForChild("Onboarding")).Start(pg)
	end)
	if not ok then
		warn("[UI] onboarding failed to start:", err)
	end
end

-- our HUD has the phone controls (hud/TouchControls → Ride.SetTouchInput): coder-ride's temporary touch UI off for good
if Bridge.Ride and Bridge.Ride.Input and Bridge.Ride.Input.SetBuiltinTouchUi then
	Bridge.Ride.Input.SetBuiltinTouchUi(false)
end

-- settings → game
local function apply(key: string, value: any)
	if key == "HideGhost" and Bridge.Ride and Bridge.Ride.SetGhostHidden then
		Bridge.Ride.SetGhostHidden(value == true)
	elseif key == "MusicVolume" or key == "SfxVolume" then
		local g = SoundService:FindFirstChild(if key == "MusicVolume" then "Music" else "Sfx")
		if g and g:IsA("SoundGroup") then
			g.Volume = value
		end
	end
end
for k, v in SettingsStore.all() do
	apply(k, v)
end
SettingsStore.changed:Connect(apply)

workspace:GetAttributeChangedSignal("WindowPreview"):Connect(function()
	local id = workspace:GetAttribute("WindowPreview")
	if type(id) == "string" and id ~= "" then
		WindowStore.open(id)
	else
		WindowStore.close()
	end
end)

print("[Snowboard] UI ready")
