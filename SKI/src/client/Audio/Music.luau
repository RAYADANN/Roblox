--!strict
-- Music (sound v2/v3): лобби/заезд с кроссфейдом, плейлист и API плеера (Next/Prev/Pause/Current/TrackChanged).
--   музыка в заезде ровная (v3, правка Daniil 11.11 16:31): без фильтра/приглушения в полёте, на приземлении, при Boost/Uber и под толпу;
--   крах    — скретч, лента замедляется за CrashSlowTime и обрывается → тишина под хруст костей;
--   итоги   — через ResultsDelay лобби-музыка (рок спокойнее); рекорд — стингер.
-- Публичный фасад для UI — Audio/MusicPlayer.luau. Числа — MusicConfig.Mix.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("MusicConfig"))
local Groups = require(script.Parent.Groups)

type Track = typeof(Cfg.Ride[1])
type Voice = { Sound: Sound, Base: number, Fade: number, Target: number, Rate: number }
export type Mode = "None" | "Lobby" | "Ride"

export type TrackInfo = {
	Name: string,
	Artist: string,
	Index: number,
	Count: number,
	Id: number,
	Length: number,
	Mode: string,
	Paused: boolean,
}

local Music = {}
Music.TrackChanged = Signal.new() -- (info: TrackInfo) — новый трек стал текущим
Music.PausedChanged = Signal.new() -- (paused: boolean)
local M = Cfg.Mix

local mode: Mode = "None"
local voices: { Voice } = {}
local current: Voice? = nil
local index: { [string]: number } = { Lobby = 0, Ride = 0, None = 0 }
local folder: Folder = Instance.new("Folder")

local crashToken = 0
local paused = false
local curTrack: Track? = nil
local curMode: Mode = "None" -- режим текущего трека (остаётся после Crash/Silence, пока не начнётся новый)

local function newVoice(t: Track, looped: boolean): Voice
	local s = Instance.new("Sound")
	s.Name = t.Name
	s.SoundId = "rbxassetid://" .. t.Id
	s.Looped = looped
	s.Volume = 0
	s.SoundGroup = Groups.Music
	s.Parent = folder
	s:Play()
	if paused then
		s:Pause()
	end
	local v: Voice = { Sound = s, Base = t.Volume, Fade = 0, Target = 1, Rate = 1 / M.FadeIn }
	table.insert(voices, v)
	return v
end

local function fadeOutAll(time: number)
	for _, v in voices do
		v.Target = 0
		v.Rate = 1 / math.max(time, 0.01)
	end
	current = nil
end

local function listOf(m: Mode): { Track }
	return if m == "Ride" then Cfg.Ride else Cfg.Lobby
end

local function info(): TrackInfo?
	local t = curTrack
	if not t or curMode == "None" then
		return nil
	end
	return {
		Name = t.Name,
		Artist = t.Artist,
		Index = index[curMode] or 1,
		Count = #listOf(curMode),
		Id = t.Id,
		Length = t.Len,
		Mode = curMode,
		Paused = paused,
	}
end

-- Играть трек i (1..N) плейлиста режима m с кроссфейдом.
local function playAt(m: Mode, i: number)
	local list = listOf(m)
	if #list == 0 then
		return
	end
	i = (i - 1) % #list + 1
	index[m] = i
	local t = list[i]
	fadeOutAll(M.FadeOut)
	local v = newVoice(t, false)
	current = v
	curTrack, curMode = t, m
	v.Sound.Ended:Connect(function()
		if current == v and mode == m then
			playAt(m, index[m] + 1) -- следующий трек того же режима
		end
	end)
	local inf = info()
	if inf then
		Music.TrackChanged:Fire(inf)
	end
end

local function playNext(m: Mode)
	playAt(m, (index[m] or 0) + 1)
end

-- ── режимы ──────────────────────────────────────────────────────────────────────────────────────────────
function Music.Lobby()
	crashToken += 1
	if mode == "Lobby" and current then
		return
	end
	mode = "Lobby"
	playNext("Lobby")
end

function Music.Ride()
	crashToken += 1
	mode = "Ride"
	playNext("Ride")
end

function Music.Silence(fade: number?)
	mode = "None"
	fadeOutAll(fade or M.FadeOut)
end

function Music.Mode(): Mode
	return mode
end

-- ── динамика заезда ────────────────────────────────────────────────────────────────────────────────────
-- v3 (правка Daniil 11.11 16:31): музыка в заезде ровная — никакого приглушения/фильтра/панча в полёте,
-- на приземлении, при Boost/Uber и под толпу. Функции оставлены как заглушки, чтобы не ломать вызовы
-- (Sfx.luau, DevPanel). Единственное исключение — обрыв музыки при крахе (Music.Crash), это не полёт.
function Music.SetAir(_on: boolean) end

function Music.SetHeight(_h: number) end

function Music.Landed(_quality: string) end

function Music.SetBoost(_on: boolean) end

function Music.Uber() end

function Music.Duck(_depth: number, _hold: number?) end

-- ── API плеера (UI: Audio/MusicPlayer) ───────────────────────────────────────────────────────────────────
function Music.Current(): TrackInfo?
	return info()
end

function Music.Next()
	if mode ~= "None" then
		playAt(mode, (index[mode] or 0) + 1)
	end
end

function Music.Prev()
	if mode ~= "None" then
		playAt(mode, (index[mode] or 1) - 1)
	end
end

function Music.PlayIndex(i: number)
	if mode ~= "None" then
		playAt(mode, i)
	end
end

function Music.Playlist(): { { Index: number, Name: string, Artist: string, Length: number } }
	local out = {}
	if mode ~= "None" then
		for i, t in listOf(mode) do
			table.insert(out, { Index = i, Name = t.Name, Artist = t.Artist, Length = t.Len })
		end
	end
	return out
end

function Music.SetPaused(p: boolean)
	if p == paused then
		return
	end
	paused = p
	local v = current
	if v then
		if p then
			v.Sound:Pause()
		else
			v.Sound:Resume()
		end
	end
	Music.PausedChanged:Fire(paused)
end

function Music.IsPaused(): boolean
	return paused
end

function Music.Crash()
	if mode ~= "Ride" or not current then
		return
	end
	crashToken += 1
	local my = crashToken
	local v = current :: Voice
	mode = "None"
	current = nil
	TweenService:Create(v.Sound, TweenInfo.new(M.CrashSlowTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		PlaybackSpeed = M.CrashSlowSpeed,
	}):Play()
	v.Target = 0
	v.Rate = 1 / M.CrashSlowTime
	-- остальные голоса (кроссфейд) — сразу в ноль
	for _, o in voices do
		if o ~= v then
			o.Target, o.Rate = 0, 20
		end
	end
	task.delay(M.CrashSlowTime + 0.05, function()
		if my == crashToken then
			v.Sound:Stop()
		end
	end)
end

-- Короткий музыкальный удар/стингер (идёт в группу Music, поверх трека). key = MusicConfig.Stingers[key]
function Music.Stinger(key: string)
	local t = Cfg.Stingers[key]
	if not t then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. t.Id
	s.Volume = t.Volume
	s.SoundGroup = Groups.Music
	s.Parent = folder
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(t.Len + 1, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

-- ── кадр ───────────────────────────────────────────────────────────────────────────────────────────────
local function step(dt: number)
	for i = #voices, 1, -1 do
		local v = voices[i]
		v.Fade += math.clamp(v.Target - v.Fade, -v.Rate * dt, v.Rate * dt)
		v.Sound.Volume = v.Base * v.Fade
		if v.Target == 0 and v.Fade <= 0.001 then
			v.Sound:Destroy()
			table.remove(voices, i)
		end
	end
end

function Music.Start()
	folder.Name = "Music"
	folder.Parent = SoundService
	RunService.Heartbeat:Connect(step)
end

return Music
