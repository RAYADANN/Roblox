--!strict
-- MusicPlayer (sound v3): публичный API аудиоплеера для UI. UI-агент только вызывает эти функции и слушает сигналы,
-- музыкой и громкостью сам не управляет.
--
--   local MusicPlayer = require(StarterPlayerScripts.Client.Audio.MusicPlayer)
--   MusicPlayer.Next() / Prev() / Toggle() / Pause() / Resume() / PlayIndex(i)
--   MusicPlayer.SetVolume(0..1) / GetVolume()        -- громкость музыки = настройка «MusicVolume» (та же, что ползунок в Settings)
--   MusicPlayer.GetCurrent() -> { Name, Artist, Index, Count, Id, Length, Mode, Paused }? (nil, пока музыки нет: старт/крах)
--   MusicPlayer.GetPlaylist() -> { { Index, Name, Artist, Length } }  -- плейлист текущего режима (лобби или заезд)
--   MusicPlayer.IsPaused() -> boolean
--   MusicPlayer.TrackChanged:Connect(function(info) end)   -- новый трек (в т.ч. автопереход и смена лобби↔заезд)
--   MusicPlayer.PausedChanged:Connect(function(paused) end)
--   MusicPlayer.VolumeChanged:Connect(function(volume) end)
-- Громкость хранится в SettingsStore («MusicVolume»); RunClient/Settings сам сохраняет её в профиль с дебаунсом
-- (так же, как остальные настройки), а Audio/Groups применяет к SoundGroup «Music».
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Music = require(script.Parent.Music)

local MusicPlayer = {}
MusicPlayer.TrackChanged = Music.TrackChanged
MusicPlayer.PausedChanged = Music.PausedChanged
MusicPlayer.VolumeChanged = Signal.new()

local DEFAULT_VOLUME = 0.6
local player = Players.LocalPlayer
local store: any = nil

local function getStore(): any
	if store == nil then
		local ok, mod = pcall(function()
			local ui = script.Parent.Parent:WaitForChild("ui", 5)
			return require((ui :: Instance):WaitForChild("SettingsStore", 5) :: ModuleScript)
		end)
		store = if ok then mod else false
	end
	return store or nil
end

local function track(v: string) -- analytics 14.11: что игрок делает с музыкой
	pcall(function()
		require(script.Parent.Parent:WaitForChild("Analytics")).Setting("Music", v)
	end)
end

function MusicPlayer.Next()
	track("Next")
	Music.Next()
end

function MusicPlayer.Prev()
	track("Prev")
	Music.Prev()
end

function MusicPlayer.PlayIndex(i: number)
	Music.PlayIndex(i)
end

function MusicPlayer.Pause()
	track("Pause")
	Music.SetPaused(true)
end

function MusicPlayer.Resume()
	track("Play")
	Music.SetPaused(false)
end

function MusicPlayer.Toggle()
	track(if Music.IsPaused() then "Play" else "Pause")
	Music.SetPaused(not Music.IsPaused())
end

function MusicPlayer.IsPaused(): boolean
	return Music.IsPaused()
end

function MusicPlayer.GetCurrent(): Music.TrackInfo?
	return Music.Current()
end

function MusicPlayer.GetPlaylist()
	return Music.Playlist()
end

function MusicPlayer.GetVolume(): number
	local v = player and player:GetAttribute("Setting_MusicVolume")
	return math.clamp(tonumber(v) or DEFAULT_VOLUME, 0, 1)
end

function MusicPlayer.SetVolume(v: number)
	v = math.clamp(v, 0, 1)
	local s = getStore()
	if s then
		s.set("MusicVolume", v) -- атрибут Setting_MusicVolume + сохранение в профиль делают SettingsStore и RunClient/Settings
	elseif player then
		player:SetAttribute("Setting_MusicVolume", v)
	end
end

if player then
	player:GetAttributeChangedSignal("Setting_MusicVolume"):Connect(function()
		MusicPlayer.VolumeChanged:Fire(MusicPlayer.GetVolume())
	end)
end

return MusicPlayer
