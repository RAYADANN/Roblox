--!strict
-- SettingsStore (Snowboard ui 09.11, = Kart ui/SettingsStore): the player's settings on the client. Session-only for now
-- (profile save = coder-systems: PlayerData.Settings + Net SaveSettings, see docs/reports/ui_v1.md). Every value is also
-- mirrored to a LocalPlayer attribute «Setting_<key>» so game scripts can read it without requiring the UI:
--   Setting_TiltSensitivity 0.5..1.5 (touch lean range here; keyboard / pad lean = coder-ride)
--   Setting_HideGhost bool (applied here: Ride.SetGhostHidden)
--   Setting_HideHats bool (read by client/HatHide.client.luau)
--   Setting_Stance "Regular"|"Goofy" (v3: read by coder-ride at Ride.Start; Goofy = right foot forward)
--   Setting_MusicVolume / Setting_SfxVolume 0..1 (applied here to SoundService SoundGroups «Music» / «Sfx» if they exist)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)

local SettingsStore = {}
SettingsStore.changed = Signal.new()

SettingsStore.Defaults = {
	TiltSensitivity = 1,
	HideGhost = false, -- v11 (Daniil 12.11, GDD §3-bis): the record ghost is ON by default («Hide Ghost» toggle in Settings)
	MusicVolume = 0.6,
	SfxVolume = 0.8,
	Stance = "Regular",
	HideHats = false, -- v4 hats: hide avatar hats/hair while the helmet is on (client HatHide.client.luau); default OFF, saved in profile (Settings.hideHats)
	CamZoom = 8.2, -- v5 (coder-systems): ride camera distance 6..24 studs, written by Ride/CamZoom, saved with the profile
	-- tutorial (11.11): first-run hints passed (client/Tutorial). true until the profile says otherwise, so a veteran never
	-- sees the hints before SettingsSync arrives; profile Data.TutorialDone (Net Settings.tutorialDone)
	TutorialDone = true,
	-- offers_onboarding (11.11): the Limited Offer popup was shown once (Data.OfferSeen, Net Settings.offerSeen). true until
	-- the profile says otherwise → no popup before SettingsSync.
	OfferSeen = true,
}

local values: { [string]: any } = table.clone(SettingsStore.Defaults)

local function mirror(key: string, value: any)
	local p = Players.LocalPlayer
	if p then
		p:SetAttribute("Setting_" .. key, value)
	end
end

function SettingsStore.get(key: string): any
	return values[key]
end

function SettingsStore.all(): { [string]: any }
	return table.clone(values)
end

function SettingsStore.set(key: string, value: any)
	if SettingsStore.Defaults[key] == nil or values[key] == value then
		return
	end
	values[key] = value
	mirror(key, value)
	SettingsStore.changed:Fire(key, value)
end

function SettingsStore.load(t: { [string]: any }?)
	for k, v in t or {} do
		if SettingsStore.Defaults[k] ~= nil and typeof(v) == typeof(SettingsStore.Defaults[k]) then
			SettingsStore.set(k, v)
		end
	end
end

if Players.LocalPlayer then
	for k, v in values do
		mirror(k, v)
	end
end

return SettingsStore
