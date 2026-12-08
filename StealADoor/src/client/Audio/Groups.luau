--!strict
-- Groups (sound v2): шины SoundService Music / Sfx / UI + MusicDuck (дочерняя шина музыки для приглушения на стингерах).
-- Громкости: атрибуты игрока Setting_MusicVolume / Setting_SfxVolume (0..1) — ползунки ui, когда появятся; UI-шина
-- следует за Sfx. Нет атрибутов — значения по умолчанию.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Groups = {}

local function ensure(name: string, parent: Instance): SoundGroup
	local g = parent:FindFirstChild(name)
	if g and g:IsA("SoundGroup") then
		return g
	end
	local ng = Instance.new("SoundGroup")
	ng.Name = name
	ng.Volume = 1
	ng.Parent = parent
	return ng
end

Groups.Music = ensure("Music", SoundService)
Groups.MusicDuck = ensure("MusicDuck", Groups.Music)
Groups.Sfx = ensure("Sfx", SoundService)
Groups.UI = ensure("UI", SoundService)

local player = Players.LocalPlayer
local DEF_MUSIC, DEF_SFX = 0.7, 0.9

local function num(v: any, d: number): number
	return math.clamp(tonumber(v) or d, 0, 1)
end

local function apply()
	Groups.Music.Volume = num(player:GetAttribute("Setting_MusicVolume"), DEF_MUSIC)
	local s = num(player:GetAttribute("Setting_SfxVolume"), DEF_SFX)
	Groups.Sfx.Volume = s
	Groups.UI.Volume = s
end

function Groups.Start()
	apply()
	player:GetAttributeChangedSignal("Setting_MusicVolume"):Connect(apply)
	player:GetAttributeChangedSignal("Setting_SfxVolume"):Connect(apply)
end

function Groups.ByName(name: string): SoundGroup
	if name == "Music" then
		return Groups.MusicDuck
	elseif name == "UI" then
		return Groups.UI
	end
	return Groups.Sfx
end

return Groups
