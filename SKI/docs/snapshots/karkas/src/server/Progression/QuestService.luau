--!strict
-- QuestService (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.1): задания. Сервер — единственный судья.
--   Профиль: Data.Quests = { Day, Daily {Entry×3}, Week, Weekly Entry, Chain { Step, Round, E Entry } } (QuestLogic.Entry).
--   Дневные — новые в 00:00 UTC, недельное — в понедельник 00:00 UTC, цепочка — без сброса.
--   Прогресс: RunEvents.Ended (проверенный RunEnd) + QuestRunStats клиента (обрезан QuestLogic.Metrics по времени).
--   Сервер ждёт заявку клиента QuestConfig.StatsWait с после RunEnd, потом считает без неё.
--   Награда — автозачисление (проще для игрока): Cash в том же Mutate, XP через ProgressionService.Grant, кейс через
--   CaseService.GrantRobuxCase (бесплатно, рулетка у клиента). Событие QuestDone → всплывашка QUEST COMPLETE.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestConfig = require(Shared:WaitForChild("QuestConfig"))
local QuestLogic = require(Shared:WaitForChild("QuestLogic"))
local server = script.Parent.Parent
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local Services = server:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local ProgressionService = require(Services:WaitForChild("ProgressionService"))
local CaseService = require(Services:WaitForChild("CaseService"))
local Analytics = require(Services:WaitForChild("AnalyticsService")) -- analytics 14.11
local RunEvents = require(Services:WaitForChild("RunEvents"))

type Entry = QuestLogic.Entry
type Kind = "Daily" | "Weekly" | "Chain"

local QuestService = {}
local rng = Random.new()
local MPH = 0.28 * 2.23694 -- studs/s → mph (как HUD: RunConfig.MetersPerStud × 2.23694)

type Pending = { runId: number, info: any?, stats: any?, at: number }
local pending: { [Player]: Pending } = {}

local function now(): number
	return os.time()
end

-- Данные заданий (создаёт/чинит, катит новые день/неделю). Без yield; вызывать внутри Mutate или на сырых данных.
local function ensure(d: any): (any, boolean)
	local q = d.Quests
	local changed = false
	if type(q) ~= "table" then
		q = {}
		d.Quests = q
		changed = true
	end
	local day, week = QuestLogic.Day(now()), QuestLogic.Week(now())
	local daily = if type(q.Daily) == "table" then q.Daily else {}
	local okDaily = q.Day == day and #daily == #QuestConfig.DailyRewards
	for _, e in daily do
		okDaily = okDaily and QuestLogic.Valid(e)
	end
	if not okDaily then
		q.Day, q.Daily = day, QuestLogic.RollDaily(rng)
		changed = true
	end
	if q.Week ~= week or not QuestLogic.Valid(q.Weekly) then
		q.Week, q.Weekly = week, QuestLogic.RollWeekly(rng)
		changed = true
	end
	local ch = q.Chain
	if type(ch) ~= "table" or type(ch.Step) ~= "number" or not QuestLogic.Valid(ch.E) then
		local step = if type(ch) == "table" and type(ch.Step) == "number" then math.max(1, math.floor(ch.Step)) else 1
		local round = if type(ch) == "table" and type(ch.Round) == "number" then math.max(0, math.floor(ch.Round)) else 0
		q.Chain = { Step = step, Round = round, E = QuestLogic.ChainEntry(step, round, rng) }
		changed = true
	end
	return q, changed
end

local function toNet(e: Entry, kind: Kind, id: string): any
	local t = QuestConfig.ById[e.T]
	return {
		id = string.sub(id, 1, 24),
		kind = kind,
		text = string.sub(QuestLogic.Text(e), 1, 96),
		icon = if t then t.Icon else "Star",
		progress = e.V,
		goal = e.G,
		done = e.D == true,
		cash = math.clamp(math.floor(e.C), 0, 4294967295),
		xp = math.clamp(math.floor(e.X), 0, 4294967295),
		caseId = string.sub(e.K or "", 1, 16),
	}
end

local function list(q: any): { any }
	local out = {}
	for i, e in q.Daily do
		table.insert(out, toNet(e, "Daily", ("D%d_%s"):format(i, e.T)))
	end
	table.insert(out, toNet(q.Weekly, "Weekly", "W_" .. q.Weekly.T))
	table.insert(out, toNet(q.Chain.E, "Chain", ("C%d_%s"):format(q.Chain.Step, q.Chain.E.T)))
	return out
end

function QuestService.Send(player: Player)
	local d = DataService.Get(player)
	if not d then
		return
	end
	local q = ensure(d)
	Net.QuestSync.Fire(player, {
		quests = list(q),
		dayEndsAt = QuestLogic.DayEnds(now()),
		weekEndsAt = QuestLogic.WeekEnds(now()),
	})
end

-- Применить метрики ко всем заданиям; награды Cash сразу, XP / кейсы / QuestDone после Mutate.
function QuestService.ApplyMetrics(player: Player, m: QuestLogic.Metrics)
	local done: { { net: any, xp: number, case: string } } = {}
	local ok = DataService.Mutate(player, function(d)
		local q = ensure(d)
		local data: any = d
		local function pay(e: Entry, kind: Kind, id: string)
			data.Cash += math.max(0, math.floor(e.C))
			table.insert(done, { net = toNet(e, kind, id), xp = e.X, case = e.K or "" })
		end
		for i, e in q.Daily do
			if QuestLogic.Apply(e, m) then
				pay(e, "Daily", ("D%d_%s"):format(i, e.T))
			end
		end
		if QuestLogic.Apply(q.Weekly, m) then
			pay(q.Weekly, "Weekly", "W_" .. q.Weekly.T)
		end
		local ch = q.Chain
		if QuestLogic.Apply(ch.E, m) then
			pay(ch.E, "Chain", ("C%d_%s"):format(ch.Step, ch.E.T))
			ch.Step += 1
			if ch.Step > #QuestConfig.Chain then
				ch.Step, ch.Round = 1, ch.Round + 1
			end
			ch.E = QuestLogic.ChainEntry(ch.Step, ch.Round, rng)
		end
	end)
	if not ok then
		return
	end
	for _, c in done do
		Net.QuestDone.Fire(player, c.net)
		print(("[Quest] %s done: %s (+%d Cash, +%d XP%s)"):format(player.Name, c.net.text, c.net.cash, c.xp,
			if c.case ~= "" then ", case " .. c.case else ""))
	end
	for _, c in done do
		Analytics.Cash(player, "Source", c.net.cash, "Gameplay", "Quest." .. tostring(c.net.kind))
		ProgressionService.Grant(player, c.xp)
		if c.case ~= "" then
			CaseService.GrantRobuxCase(player, c.case, 1)
		end
	end
	QuestService.Send(player)
end

local function finish(player: Player, p: Pending)
	if pending[player] ~= p then
		return
	end
	pending[player] = nil
	local info = p.info
	if not info then
		return
	end
	local m = QuestLogic.Metrics({
		zone = info.zone,
		finished = info.finished,
		aborted = info.aborted,
		style = info.style,
		bestCombo = info.bestCombo,
		maxMult = info.maxMult,
		bones = info.bones,
		mph = math.floor(info.maxSpeed * MPH + 0.5),
		meters = info.meters,
		tumble = if info.crashed then info.tumble else 0,
		crashFlips = if info.crashed then info.flips else 0,
		time = info.time,
	}, p.stats)
	QuestService.ApplyMetrics(player, m)
end

local function onRunEnded(player: Player, info: any)
	local p: Pending = { runId = info.runId, info = info, stats = nil, at = os.clock() }
	local old = pending[player]
	if old and old.runId == info.runId and old.stats then
		p.stats = old.stats -- заявка пришла раньше
	end
	pending[player] = p
	if p.stats then
		finish(player, p)
		return
	end
	task.delay(QuestConfig.StatsWait, finish, player, p)
end

local function onStats(player: Player, v: any)
	local p = pending[player]
	if p and p.runId == v.runId and p.info then
		if p.stats == nil then
			p.stats = v
			finish(player, p)
		end
	elseif not p then
		pending[player] = { runId = v.runId, info = nil, stats = v, at = os.clock() }
	end
end

local started = false
function QuestService.Start()
	if started then
		return
	end
	started = true
	RunEvents.Ended:Connect(onRunEnded)
	Net.QuestRunStats.On(onStats)
	local function onLoaded(player: Player)
		DataService.Mutate(player, function(d)
			ensure(d)
		end)
		QuestService.Send(player)
	end
	DataService.OnLoaded:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		if DataService.Get(p) then
			task.spawn(onLoaded, p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		pending[p] = nil
	end)
	-- смена дня / недели у тех, кто в игре
	task.spawn(function()
		local lastDay, lastWeek = QuestLogic.Day(now()), QuestLogic.Week(now())
		while true do
			task.wait(15)
			local day, week = QuestLogic.Day(now()), QuestLogic.Week(now())
			if day ~= lastDay or week ~= lastWeek then
				lastDay, lastWeek = day, week
				for _, p in Players:GetPlayers() do
					if DataService.Get(p) then
						DataService.Mutate(p, function(d)
							ensure(d)
						end)
						QuestService.Send(p)
					end
				end
			end
		end
	end)
	-- Studio: атрибут игрока DevQuest = "Reroll" (новые задания) | "Done" (выполнить первое невыполненное)
	if RunService:IsStudio() then
		local function watch(p: Player)
			p:GetAttributeChangedSignal("DevQuest"):Connect(function()
				local a = p:GetAttribute("DevQuest")
				p:SetAttribute("DevQuest", nil)
				if a == "Reroll" then
					DataService.Mutate(p, function(d)
						local data: any = d
						data.Quests = nil
						ensure(data)
					end)
					QuestService.Send(p)
				elseif a == "Done" then
					local d = DataService.Get(p)
					local q = d and ensure(d)
					local e = q and q.Daily[1]
					for _, x in (q and q.Daily or {}) do
						if not x.D then
							e = x
							break
						end
					end
					if e and not e.D then
						QuestService.ApplyMetrics(p, { [QuestLogic.Key(e)] = e.G })
					end
				end
			end)
		end
		Players.PlayerAdded:Connect(watch)
		for _, p in Players:GetPlayers() do
			watch(p)
		end
	end
end

return QuestService
