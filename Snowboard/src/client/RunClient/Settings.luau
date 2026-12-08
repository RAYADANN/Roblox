--!strict
-- Settings (coder-systems v4): настройки игрока в профиле (раньше только на сессию).
-- Сервер → SettingsSync (после загрузки профиля) → ui SettingsStore.load (он же ставит атрибуты Setting_<key>).
-- ui SettingsStore.changed → через SaveDelay после последнего изменения → SaveSettings на сервер.
-- Призрак рекорда по умолчанию ВКЛЮЧЁН (HideGhost = false в профиле; решение Daniil 12.11, GDD §3-bis):
-- GhostEnabled() = true, пока игрок сам не включил «Hide Ghost» в Settings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local Settings = {}
Settings.Loaded = Signal.new() -- () — настройки из профиля применены
Settings.SaveDelay = 1.5 -- с: ползунок громкости шлёт десятки изменений — сохраняем одно
Settings.MinSaveInterval = 2 -- с: не чаще одного SaveSettings (зум колесом/щипком шлёт поток изменений)
Settings.CamZoomDefault = 8.2 -- old RideConfig.CamDistance; onboarding v3: 8.2 in a profile = «not set» (CamZoom → RideConfig.CamDistance 9.3)

local player = Players.LocalPlayer
local store: any = nil
local loaded = false
local applying = false
local saveToken = 0
local lastSave = -1e9

local function get(key: string, def: any): any
	local v = if store then store.get(key) else player:GetAttribute("Setting_" .. key)
	return if v == nil then def else v
end

local function save()
	lastSave = os.clock()
	Net.SaveSettings.Fire({
		stance = if get("Stance", "Regular") == "Goofy" then "Goofy" else "Regular",
		tiltSensitivity = math.clamp(tonumber(get("TiltSensitivity", 1)) or 1, 0.5, 1.5),
		musicVolume = math.clamp(tonumber(get("MusicVolume", 0.6)) or 0.6, 0, 1),
		sfxVolume = math.clamp(tonumber(get("SfxVolume", 0.8)) or 0.8, 0, 1),
		hideGhost = get("HideGhost", false) == true,
		camZoom = math.clamp(tonumber(get("CamZoom", Settings.CamZoomDefault)) or Settings.CamZoomDefault, 6, 24),
		hideHats = get("HideHats", false) == true,
		tutorialDone = get("TutorialDone", true) ~= false, -- tutorial 11.11
		offerSeen = get("OfferSeen", true) ~= false, -- offers_onboarding 11.11 (сервер только взводит флаг)
	})
end

local function schedule()
	if applying or not loaded then
		return
	end
	saveToken += 1
	local my = saveToken
	local wait = math.max(Settings.SaveDelay, lastSave + Settings.MinSaveInterval - os.clock())
	task.delay(wait, function()
		if my == saveToken then
			save()
		end
	end)
end

function Settings.GhostEnabled(): boolean
	return get("HideGhost", false) ~= true
end

function Settings.Start()
	local ok, mod = pcall(function()
		local ui = script.Parent.Parent:WaitForChild("ui", 10)
		return require((ui :: Instance):WaitForChild("SettingsStore", 10) :: ModuleScript)
	end)
	store = if ok then mod else nil
	if not store then
		warn("[RunClient] Settings: ui SettingsStore missing — settings go to attributes only")
	end
	Net.SettingsSync.On(function(v)
		local t = {
			Stance = v.stance,
			TiltSensitivity = v.tiltSensitivity,
			MusicVolume = v.musicVolume,
			SfxVolume = v.sfxVolume,
			HideGhost = v.hideGhost,
			CamZoom = v.camZoom,
			HideHats = v.hideHats,
			TutorialDone = v.tutorialDone, -- tutorial 11.11
			OfferSeen = v.offerSeen, -- offers_onboarding 11.11: окно Limited Offer уже показано
		}
		applying = true
		if store then
			pcall(store.load, t)
		end
		for k, val in t do -- атрибуты читают Ride / звук без ui; ключ без значения в SettingsStore тоже применится
			player:SetAttribute("Setting_" .. k, val)
		end
		applying = false
		loaded = true
		Settings.Loaded:Fire()
	end)
	if store and store.changed then
		store.changed:Connect(schedule)
	end
	-- Ride/CamZoom пишет только атрибут (не store): переносим в store, чтобы сработал store.changed → дебаунс → SaveSettings
	player:GetAttributeChangedSignal("Setting_CamZoom"):Connect(function()
		local z = player:GetAttribute("Setting_CamZoom")
		if store and not applying and type(z) == "number" and z == z then
			store.set("CamZoom", math.clamp(z, 6, 24))
		end
	end)
	player.AttributeChanged:Connect(function(name)
		if not store and string.sub(name, 1, 8) == "Setting_" then
			schedule()
		end
	end)
end

return Settings
