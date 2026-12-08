--!strict
-- SettingsStore (ui-react 07.11): the player's settings on the client. Plain module (no React) like WindowStore.
-- For now LOCAL to this session (Roblox has no client-side save): coder moves it into the profile — field
-- PlayerData.Settings + Net event SaveSettings (docs/reports/ui_react_windows.md). Every value is also mirrored to a
-- LocalPlayer attribute «Setting_<key>» so game scripts can read / listen without requiring the UI:
--   player:GetAttribute("Setting_CameraShake") → true/false     (KartCamera: skip shake when false)
--   Setting_MusicVolume / Setting_SfxVolume 0..1, Setting_EffectsQuality "Low" | "High", Setting_Language "EN" | "RU"
--   SettingsStore.get(key) / set(key, value) / all() / changed:Connect(function(key, value) end) / load(tbl)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)

local SettingsStore = {}
SettingsStore.changed = Signal.new()

SettingsStore.Defaults = {
	MusicVolume = 0.6,
	SfxVolume = 0.8,
	CameraShake = true,
	EffectsQuality = "High",
	Language = "EN",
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

-- coder: call with PlayerData.Settings when the profile arrives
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
