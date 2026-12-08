--!strict
-- PlaytimeService (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.2): награды за время в игре, перенос Kart
-- ShopService (playtime). 16.11 (Daniil): награды за ВРЕМЯ СЕССИИ — таймер с 0 при каждом входе, все слоты снова
-- доступны; время и забранные слоты живут только в памяти (sessions[player]), в профиль не пишутся (Data.Playtime
-- больше не читается и не пишется). Data.PlaySecondsTotal (всё время — табло MOST PLAYED, StatBoardService) копится и
-- сохраняется как раньше (напрямую раз в SaveEvery, без PlayerDataSync). Клиент получает PlaytimeState и дорисовывает сам.
--   ClaimPlaytime(id): слот открыт по времени этой сессии и не забран в ней → Cash (Mutate) или кейс (CaseService.GrantRobuxCase).
--   Studio: атрибут workspace DevPlaytimeFast = true — часы сессии идут ×30 (проверка без ожидания).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlaytimeConfig = require(Shared:WaitForChild("PlaytimeConfig"))
local server = script.Parent.Parent
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local Services = server:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local CaseService = require(Services:WaitForChild("CaseService"))
local Analytics = require(Services:WaitForChild("AnalyticsService")) -- analytics 14.11

local PlaytimeService = {}

-- start: os.clock() входа (загрузка профиля); at: os.clock() последней записи PlaySecondsTotal; total: PlaySecondsTotal на at
type Session = { start: number, at: number, total: number, claimed: { [string]: boolean } }
local sessions: { [Player]: Session } = {}

local function speed(): number
	return if RunService:IsStudio() and workspace:GetAttribute("DevPlaytimeFast") == true then 30 else 1
end
-- секунды этой сессии (Studio ×30 при DevPlaytimeFast)
local function played(s: Session): number
	return math.max(0, math.floor((os.clock() - s.start) * speed()))
end

local function ensure(player: Player): Session?
	local s = sessions[player]
	if s then
		return s
	end
	local d: any = DataService.Get(player)
	if not d then
		return nil
	end
	if type(d.PlaySecondsTotal) ~= "number" then
		d.PlaySecondsTotal = 0
	end
	local now = os.clock()
	s = { start = now, at = now, total = d.PlaySecondsTotal, claimed = {} }
	sessions[player] = s
	return s
end

-- общее время → профиль (без sync)
local function store(player: Player, s: Session)
	local d: any = DataService.Get(player)
	if not d then
		return
	end
	local now = os.clock()
	d.PlaySecondsTotal = math.floor((tonumber(d.PlaySecondsTotal) or 0) + math.max(0, now - s.at))
	s.at, s.total = now, d.PlaySecondsTotal
end

function PlaytimeService.TotalSeconds(player: Player): number
	local s = sessions[player]
	if s then
		return s.total + math.max(0, os.clock() - s.at)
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
		at = workspace:GetServerTimeNow(),
		claimed = ids,
		dayEndsAt = 0, -- поле протокола (Zap) осталось, не используется: сброса по дню нет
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
	s.claimed[id] = true -- сразу: повторный ClaimPlaytime до конца Mutate ничего не даст
	local wrote = DataService.Mutate(player, function(d)
		if slot.kind == "Cash" then
			d.Cash += math.max(0, math.floor(slot.amount or 0))
		end
	end)
	if not wrote then
		s.claimed[id] = nil
		return
	end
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
		sessions[player] = nil -- новый вход: таймер с 0, все слоты снова доступны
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
			store(p, s) -- только PlaySecondsTotal; DataService может закрыть профиль раньше — тогда спасает запись каждые SaveEvery с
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
					store(player, s)
					if sync then
						PlaytimeService.Send(player)
					end
				end
			end
		end
	end)
end

return PlaytimeService
