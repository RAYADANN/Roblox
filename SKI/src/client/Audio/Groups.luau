--!strict
-- Groups (sound v2): шины SoundService. «Music» и «Sfx» — их громкость ставит ui SettingsStore (ползунки Music/Sounds,
-- атрибуты Setting_MusicVolume / Setting_SfxVolume). RideAudio (coder-ride) сам создаёт «SFX» (другой регистр) —
-- её громкость тоже держим по Setting_SfxVolume, чтобы ползунок «Sounds» действовал на все звуки.
-- v3: фильтр полёта (AirEQ) убран — музыка в заезде ровная.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Groups = {}

local function ensure(name: string): SoundGroup
	local g = SoundService:FindFirstChild(name)
	if g and g:IsA("SoundGroup") then
		return g
	end
	local ng = Instance.new("SoundGroup")
	ng.Name = name
	ng.Volume = 1
	ng.Parent = SoundService
	return ng
end

Groups.Music = ensure("Music")
Groups.Sfx = ensure("Sfx")
Groups.RideSfx = ensure("SFX") -- RideAudio (coder-ride) берёт эту группу, если она уже есть

local player = Players.LocalPlayer
local DEF_MUSIC, DEF_SFX = 0.6, 0.8

local function num(v: any, d: number): number
	return math.clamp(tonumber(v) or d, 0, 1)
end

local function apply()
	Groups.Music.Volume = num(player:GetAttribute("Setting_MusicVolume"), DEF_MUSIC)
	local s = num(player:GetAttribute("Setting_SfxVolume"), DEF_SFX)
	Groups.Sfx.Volume = s
	Groups.RideSfx.Volume = s
end

function Groups.Start()
	apply()
	player:GetAttributeChangedSignal("Setting_MusicVolume"):Connect(apply)
	player:GetAttributeChangedSignal("Setting_SfxVolume"):Connect(apply)
end

return Groups
