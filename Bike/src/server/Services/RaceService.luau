--!strict
-- RaceService (coder-systems race, 14.11): режим RACE на сервере (GDD «Режимы игры v1: FREERIDE + RACE»).
--   Старт сервера: ворота (Race/Gates — арки в workspace.RaceTrack), пады-очереди (Race/Pads), шаблон ботов (Race/Bots).
--   Опрос падов (RaceConfig.PadPoll): вход/выход, таймер 3 с / потолок 12 с, билборд, RaceQueueState всем.
--   Таймер вышел → Race/Session: люди пада + боты до MinRacers → решётка → отсчёт → гонка → итоги и награды.
--   Сеть: RaceCheckpoint (C→S) → Session.Checkpoint; RunManager шлёт RunEvents.RaceRunEnded (бонус за трюки) и
--   RunEvents.Crashed (если клиент всё же прислал RunCrashed — респаун на воротах сервером).
--   FREERIDE не тронут: PlayService / RunManager работают как раньше; пады берут только игроков в RideState Lobby.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared:WaitForChild("RaceConfig"))
local RaceTrack = require(Shared:WaitForChild("RaceTrack"))
local RacePath = require(Shared:WaitForChild("RacePath"))
local server = script.Parent.Parent
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local RunEvents = require(script.Parent:WaitForChild("RunEvents"))
local Race = server:WaitForChild("Race")
local Gates = require(Race:WaitForChild("Gates"))
local Pads = require(Race:WaitForChild("Pads"))
local Bots = require(Race:WaitForChild("Bots"))
local Session = require(Race:WaitForChild("Session"))

local RaceService = {}

local sessions: { [number]: Session.Session } = {}
local nextRaceId = 0
local path: RacePath.Path? = nil

local function activeCount(): number
	local n = 0
	for _, s in sessions do
		if not s.Closed then
			n += 1
		end
	end
	return n
end

local function newId(): number
	repeat
		nextRaceId = (nextRaceId % 65535) + 1
	until sessions[nextRaceId] == nil
	return nextRaceId
end

local function broadcast(p: Pads.PadState)
	Net.RaceQueueState.FireAll(Pads.Net(p))
end

local function pollPads()
	local now = workspace:GetServerTimeNow()
	local ready = Pads.Poll(now, function()
		return activeCount() < RaceConfig.MaxRaces
	end)
	for _, p in ready do
		if activeCount() >= RaceConfig.MaxRaces then
			break
		end
		local humans = Pads.Take(p, p.Cfg.Size, now)
		if #humans > 0 and path then
			local id = newId()
			local ok, s = pcall(Session.new, id, p.Cfg, humans, path :: RacePath.Path)
			if ok then
				sessions[id] = s
			else
				warn("[Race] session failed:", s)
			end
		end
	end
	for _, p in Pads.List() do
		if p.Dirty then
			p.Dirty = false
			broadcast(p)
		end
	end
	Pads.Render(now)
end

local function sessionOf(player: Player, raceId: number?): Session.Session?
	local s = if raceId then sessions[raceId] else nil
	if s and not s.Closed and s.ByPlayer[player] then
		return s
	end
	return nil
end

function RaceService.Start()
	path = RacePath.new(RaceTrack.Points)
	local okG, errG = pcall(Gates.Init)
	if not okG then
		warn("[Race] gates init failed:", errG)
	end
	Bots.Init()
	local okP, errP = pcall(Pads.Init)
	if not okP then
		warn("[Race] pads init failed:", errP)
	end
	Net.RaceCheckpoint.On(function(player: Player, v: { raceId: number, index: number })
		local s = sessionOf(player, v.raceId)
		if s then
			s:Checkpoint(player, v.index)
		end
	end)
	RunEvents.RaceRunEnded:Connect(function(player: Player, raceId: number, _res: any, style: number)
		local s = sessions[raceId]
		if s and not s.Closed then
			s:OnRunEnded(player, style)
		end
	end)
	RunEvents.Crashed:Connect(function(player: Player, _runId: number, raceId: number?)
		local s = if raceId then sessionOf(player, raceId) else nil
		if s then
			s:OnCrashed(player)
		end
	end)
	Players.PlayerAdded:Connect(function(player)
		for _, p in Pads.List() do -- новичку — состояние падов (для ui)
			Net.RaceQueueState.Fire(player, Pads.Net(p))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Pads.Remove(player)
		for _, s in sessions do
			s:Drop(player)
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(pollPads)
			if not ok then
				warn("[Race] pads:", err)
			end
			task.wait(RaceConfig.PadPoll)
		end
	end)
	local fails: { [number]: number } = {}
	RunService.Heartbeat:Connect(function(dt)
		for id, s in sessions do
			local ok, err = pcall(s.Step, s, dt)
			if not ok then
				fails[id] = (fails[id] or 0) + 1
				if fails[id] <= 3 then
					warn(("[Race] race %d step: %s"):format(id, tostring(err)))
				end
				if fails[id] >= 120 then -- ~2 с подряд ошибок: гонку снимаем, ботов убираем (без итогов)
					warn(("[Race] race %d aborted after errors"):format(id))
					s.Closed = true
					for _, e in s.Entries do
						if e.Bot then
							pcall(Bots.Destroy, e.Bot)
						end
						if e.Player then
							e.Player:SetAttribute("RaceId", nil)
						end
					end
				end
			else
				fails[id] = nil
			end
			if s.Closed then
				sessions[id] = nil
				fails[id] = nil
			end
		end
	end)
	print(("[Race] ready: track %s %.0f studs, %d gates"):format(RaceTrack.Id, (path :: RacePath.Path).Length, #Gates.List()))
end

return RaceService
