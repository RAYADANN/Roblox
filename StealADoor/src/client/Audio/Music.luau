--!strict
-- Music (sound v2): три петли — Lobby / Forest / Chase — с кроссфейдом 0.5–1 с. Все Sound создаются при Start
-- (предзагрузка в фоне); активный набирает громкость, остальные уходят в 0 и ставятся на паузу.
-- Duck(depth, hold) — приглушение музыки на стингерах (шина MusicDuck).
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SfxConfig"))
local Groups = require(script.Parent.Groups)

local Music = {}

export type Mode = "None" | "Lobby" | "Forest" | "Chase"

local KEYS: { [string]: string } = { Lobby = "MusicLobby", Forest = "MusicForest", Chase = "MusicChase" }
local FADE_IN: { [string]: number } = { Lobby = 1.0, Forest = 1.0, Chase = 0.5 } -- набор громкости трека
local FADE_OUT = 0.8

local voices: { [string]: Sound } = {}
local mode: Mode = "None"
local folder = Instance.new("Folder")
folder.Name = "Music"

function Music.Start()
	folder.Parent = workspace
	local list: { Instance } = {}
	for m, key in KEYS do
		local d = Cfg[key]
		if d then
			local s = Instance.new("Sound")
			s.Name = key
			s.SoundId = d.Asset
			s.Looped = true
			s.Volume = 0
			s.SoundGroup = Groups.MusicDuck
			s.Parent = folder
			voices[m] = s
			table.insert(list, s)
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

local function fadeTo(m: string, on: boolean)
	local s = voices[m]
	local d = Cfg[KEYS[m]]
	if not s or not d then
		return
	end
	if on then
		if not s.IsPlaying then
			s:Play()
		end
		TweenService:Create(s, TweenInfo.new(FADE_IN[m], Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Volume = d.Volume }):Play()
	elseif s.IsPlaying then
		local t = TweenService:Create(s, TweenInfo.new(FADE_OUT, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Volume = 0 })
		t:Play()
		t.Completed:Once(function()
			-- Pause, не Stop: возврат (лес ↔ погоня) продолжит с того же места
			if mode ~= m and s.Volume <= 0.001 then
				s:Pause()
			end
		end)
	end
end

function Music.Set(m: Mode)
	if m == mode then
		return
	end
	mode = m
	for name in KEYS do
		fadeTo(name, name == m)
	end
end

function Music.Mode(): Mode
	return mode
end

function Music.Duck(depth: number, hold: number)
	local g = Groups.MusicDuck
	TweenService:Create(g, TweenInfo.new(0.15), { Volume = depth }):Play()
	task.delay(hold, function()
		TweenService:Create(g, TweenInfo.new(0.6), { Volume = 1 }):Play()
	end)
end

return Music
