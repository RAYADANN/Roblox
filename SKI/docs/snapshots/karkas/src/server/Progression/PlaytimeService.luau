--!strict
-- PlaytimeService (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.2): награды за время в игре, перенос Kart
-- ShopService (playtime). Профиль: Data.Playtime = { Day, Seconds, Claimed {id} } (часы за день UTC) и
-- Data.PlaySecondsTotal (всё время — табло MOST PLAYED, StatBoardService). Часы пишутся в профиль раз в SaveEvery с
-- напрямую (без PlayerDataSync, как в Kart), клиент получает PlaytimeState и дорисовывает сам.
--   ClaimPlaytime(id): слот открыт по времени и не забран → Cash (Mutate) или кейс (CaseService.GrantRobuxCase).
--   Studio: атрибут workspace DevPlaytimeFast = true — часы идут ×30 (проверка без ожидания).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlaytimeConfig = require(Shared:WaitForChild("PlaytimeConfig"))
local QuestLogic = require(Shared:WaitForChild("QuestLogic"))
local server = script.Parent.Parent
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local Services = server:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local CaseService = require(Services:WaitForChild("CaseService"))
local Analytics = require(Services:WaitForChild("AnalyticsService")) -- analytics 14.11

local PlaytimeService = {}

type Session = { base: number, at: number, total: number, claimed: { [string]: boolean }, day: number }
local sessions: { [Player]: Session } = {}

local function clock(): number
	return workspace:GetServerTimeNow()
end
local function speed(): number
	return if RunService:IsStudio() and workspace:GetAttribute("DevPlaytimeFast") == true then 30 else 1
end
local function played(s: Session): number
	return PlaytimeConfig.Played(s.base, s.at, s.at + (clock() - s.at) * speed())
end

local function track(d: any): any
	local day = QuestLogic.Day(os.time())
	local t = d.Playtime
	if type(t) ~= "table" or t.Day ~= day then
		t = { Day = day, Seconds = 0, Claimed = {} }
		d.Playtime = t
	end
	if type(t.Claimed) ~= "table" then
		t.Claimed = {}
	end
	t.Seconds = math.max(0, math.floor(tonumber(t.Seconds) or 0))
	if type(d.PlaySecondsTotal) ~= "number" then
		d.PlaySecondsTotal = 0
	end
	return t
end

local function ensure(player: Player): Session?
	local s = sessions[player]
	local d: any = DataService.Get(player)
	if not d then
		return s
	end
	local t = track(d)
	if s and s.day == t.Day then
		return s
	end
	s = { base = t.Seconds, at = clock(), total = d.PlaySecondsTotal, claimed = PlaytimeConfig.ClaimedSet(t.Claimed), day = t.Day }
	sessions[player] = s
	return s
end

-- часы → профиль (без sync) и новый отрезок
local function store(player: Player, s: Session)
	local d: any = DataService.Get(player)
	if not d then
		return
	end
	local p = played(s)
	local add = math.max(0, clock() - s.at)
	local t = track(d)
	if t.Day ~= s.day then -- новый день: часы сначала
		sessions[player] = nil
		return
	end
	t.Seconds = p
	d.PlaySecondsTotal = math.floor((tonumber(d.PlaySecondsTotal) or 0) + add)
	s.base, s.at, s.total = p, clock(), d.PlaySecondsTotal
end

function PlaytimeService.TotalSeconds(player: Player): number
	local s = sessions[player]
	if s then
		return s.total + math.max(0, clock() - s.at)
	end
	local d: any = DataService.Get(player)
	return if d then tonumber(d.PlaySecondsTotal) or 0 else 0
end

function PlaytimeService.Send(player: Player)
	local s = ensure(player)
	if not s then
		return
	end
	local ids = {}
	for _, slot in PlaytimeConfig.Slots do
		if s.claimed[slot.id] then
			table.insert(ids, slot.id)
		end
	end
	-- клиент дорисовывает (now - at) × 1: при ×30 в Studio шлём чаще
	Net.PlaytimeState.Fire(player, {
		seconds = math.clamp(played(s), 0, 4294967295),
		at = clock(),
		claimed = ids,
		dayEndsAt = QuestLogic.DayEnds(os.time()),
	})
end

local function onClaim(player: Player, id: any)
	if type(id) ~= "string" then
		return
	end
	local s = ensure(player)
	local slot = PlaytimeConfig.Get(id)
	if not s or not slot or s.claimed[id] or played(s) < slot.min * 60 then
		PlaytimeService.Send(player)
		return
	end
	store(player, s)
	s = ensure(player)
	if not s or s.claimed[id] then
		return
	end
	local wrote = DataService.Mutate(player, function(d)
		local t = track(d)
		if not table.find(t.Claimed, id) then
			table.insert(t.Claimed, id)
		end
		if slot.kind == "Cash" then
			d.Cash += math.max(0, math.floor(slot.amount or 0))
		end
	end)
	if not wrote then
		return
	end
	s.claimed[id] = true
	if slot.kind == "Cash" then
		Analytics.Cash(player, "Source", slot.amount or 0, "TimedReward", "Playtime", id)
	end
	print(("[Playtime] %s claim %s → %s"):format(player.Name, id, if slot.kind == "Cash" then tostring(slot.amount) .. " Cash" else tostring(slot.caseId)))
	PlaytimeService.Send(player)
	if slot.kind == "Case" and slot.caseId then
		CaseService.GrantRobuxCase(player, slot.caseId, 1)
	end
end

local started = false
function PlaytimeService.Start()
	if started then
		return
	end
	started = true
	Net.ClaimPlaytime.On(onClaim)
	local function onLoaded(player: Player)
		sessions[player] = nil
		ensure(player)
		PlaytimeService.Send(player)
	end
	DataService.OnLoaded:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		if DataService.Get(p) then
			task.spawn(onLoaded, p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		local s = sessions[p]
		if s then
			store(p, s) -- DataService может закрыть профиль раньше — тогда спасает запись каждые SaveEvery с
		end
		sessions[p] = nil
	end)
	task.spawn(function()
		local sinceSync = 0
		while true do
			task.wait(PlaytimeConfig.SaveEvery)
			sinceSync += PlaytimeConfig.SaveEvery
			local sync = sinceSync >= PlaytimeConfig.SyncEvery or speed() > 1
			if sync then
				sinceSync = 0
			end
			for player, s in sessions do
				if player.Parent then
					local day = s.day
					store(player, s)
					if sync or sessions[player] == nil or (sessions[player] and sessions[player].day ~= day) then
						PlaytimeService.Send(player)
					end
				end
			end
		end
	end)
end

return PlaytimeService
