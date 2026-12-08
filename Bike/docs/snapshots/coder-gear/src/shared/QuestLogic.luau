--!strict
-- QuestLogic (progression, 11.11): чистые функции заданий — дни/недели UTC, ролл дневных, текст, применение метрик заезда,
-- обрезка заявки клиента. Без сервисов Roblox (кроме Random) — одинаково на сервере и в сторис.
local QuestConfig = require(script.Parent:WaitForChild("QuestConfig"))

local QuestLogic = {}

-- Запись задания в профиле (короткие ключи — DataStore).
export type Entry = {
	T: string, -- Id шаблона
	P: any?, -- параметр (грэб / зона)
	G: number, -- цель
	V: number, -- прогресс
	D: boolean, -- выполнено (награда уже выдана)
	C: number, -- Cash
	X: number, -- XP
	K: string, -- кейс ("" = нет)
}

export type Metrics = { [string]: number }

local DAY = 86400

function QuestLogic.Day(now: number): number
	return now // DAY
end
-- понедельник 00:00 UTC (эпоха — четверг)
function QuestLogic.Week(now: number): number
	return (now // DAY + 3) // 7
end
function QuestLogic.DayEnds(now: number): number
	return (now // DAY + 1) * DAY
end
function QuestLogic.WeekEnds(now: number): number
	return ((now // DAY + 3) // 7 + 1) * 7 * DAY - 3 * DAY
end

local function fmt(n: number): string
	if n ~= math.floor(n) then
		return string.format("%.1f", n)
	end
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
QuestLogic.Format = fmt

function QuestLogic.Text(e: Entry): string
	local t = QuestConfig.ById[e.T]
	if not t then
		return e.T
	end
	local p = if t.Param == "Grab" then tostring(e.P or "Superman") elseif t.Param ~= nil then tostring(t.Param) else ""
	return (t.Text:gsub("{n}", fmt(e.G)):gsub("{p}", p):gsub("{s}", if e.G == 1 then "" else "s"))
end

-- Ключ метрики для записи («Grab:Indy», «Zone:2» или просто Stat).
function QuestLogic.Key(e: Entry): string
	local t = QuestConfig.ById[e.T]
	if not t then
		return ""
	end
	if t.Param == "Grab" then
		return "Grab:" .. tostring(e.P or "Superman")
	elseif t.Param ~= nil then
		return t.Stat .. ":" .. tostring(t.Param)
	end
	return t.Stat
end

function QuestLogic.New(t: QuestConfig.Template, goal: number, cash: number, xp: number, case: string?, rng: Random): Entry
	local p: any = nil
	if t.Param == "Grab" then
		p = QuestConfig.Grabs[rng:NextInteger(1, #QuestConfig.Grabs)]
	elseif t.Param ~= nil then
		p = t.Param
	end
	return { T = t.Id, P = p, G = goal, V = 0, D = false, C = cash, X = xp, K = case or "" }
end

-- 3 дневных: разные шаблоны и разные метрики, слот i = сложность i.
function QuestLogic.RollDaily(rng: Random): { Entry }
	local pool: { QuestConfig.Template } = {}
	for _, t in QuestConfig.Templates do
		if t.Daily ~= false then
			table.insert(pool, t)
		end
	end
	local out: { Entry } = {}
	local usedStat: { [string]: boolean } = {}
	for slot = 1, #QuestConfig.DailyRewards do
		for _ = 1, 40 do
			local t = pool[rng:NextInteger(1, #pool)]
			if not usedStat[t.Stat] then
				usedStat[t.Stat] = true
				local r = QuestConfig.DailyRewards[slot]
				table.insert(out, QuestLogic.New(t, t.Goals[slot] or t.Goals[#t.Goals], r.Cash, r.Xp, nil, rng))
				break
			end
		end
	end
	return out
end

function QuestLogic.RollWeekly(rng: Random): Entry
	local pool: { QuestConfig.Template } = {}
	for _, t in QuestConfig.Templates do
		if t.Week then
			table.insert(pool, t)
		end
	end
	local t = pool[rng:NextInteger(1, #pool)]
	local r = QuestConfig.WeeklyReward
	return QuestLogic.New(t, t.Week :: number, r.Cash, r.Xp, r.Case, rng)
end

-- шаг цепочки (step 1.., round 0..)
function QuestLogic.ChainEntry(step: number, round: number, rng: Random): Entry
	local s = QuestConfig.Chain[((step - 1) % #QuestConfig.Chain) + 1]
	local t = QuestConfig.ById[s.Id]
	local mul = 1 + round * QuestConfig.ChainGrow
	local goal = s.Goal * mul
	goal = if goal >= 10 then math.floor(goal + 0.5) else math.floor(goal * 2 + 0.5) / 2
	return QuestLogic.New(t, goal, math.floor(s.Cash * mul), math.floor(s.Xp * mul), (s :: any).Case, rng)
end

-- Применить метрики заезда. true = только что выполнено.
function QuestLogic.Apply(e: Entry, m: Metrics): boolean
	if e.D then
		return false
	end
	local t = QuestConfig.ById[e.T]
	if not t then
		return false
	end
	local v = tonumber(m[QuestLogic.Key(e)]) or 0
	if v <= 0 then
		return false
	end
	if t.Mode == "Sum" then
		e.V = math.min(e.G, e.V + v)
	else
		e.V = math.max(e.V, math.min(e.G, v))
	end
	if e.V >= e.G then
		e.V = e.G
		e.D = true
		return true
	end
	return false
end

-- Валидная запись из профиля (битые поля → nil).
function QuestLogic.Valid(e: any): boolean
	return type(e) == "table" and type(e.T) == "string" and QuestConfig.ById[e.T] ~= nil and type(e.G) == "number"
		and type(e.V) == "number" and type(e.C) == "number" and type(e.X) == "number"
end

-- ── заявка клиента (QuestRunStats) → метрики, обрезанные по времени заезда ─────────────────────────────────
QuestLogic.Caps = {
	UbersPerSec = 1 / 2.5,
	FlipsPerSec = 1.2,
	GrabsPerSec = 1.5,
	RailsPerSec = 1,
	XLPerSec = 1 / 3,
	CleanPerSec = 1,
	AirMax = 15,
	SpinMax = 2160,
	UberStyle = 2000,
}

export type ClientStats = {
	ubers: number,
	flips: number,
	grabs: { { name: string, n: number } },
	rails: number,
	xl: number,
	airMax: number,
	spinMax: number,
	clean: number,
}

-- server: проверенные значения RunEnd; time = длительность заезда (с)
export type ServerRun = {
	zone: number,
	finished: boolean,
	aborted: boolean,
	style: number,
	bestCombo: number,
	maxMult: number,
	bones: number,
	mph: number,
	meters: number,
	tumble: number,
	crashFlips: number,
	time: number,
}

function QuestLogic.Metrics(s: ServerRun, c: ClientStats?): Metrics
	local m: Metrics = {
		Style = s.style,
		BestCombo = s.bestCombo,
		MaxMult = s.maxMult,
		Bones = s.bones,
		Mph = s.mph,
		Meters = s.meters,
		Tumble = s.tumble,
		CrashFlips = s.crashFlips,
		Finish = if s.finished then 1 else 0,
		Runs = if s.aborted then 0 else 1,
	}
	if not s.aborted then
		m["Zone:" .. tostring(s.zone)] = 1
	end
	if c then
		local T = math.max(1, s.time)
		local C = QuestLogic.Caps
		local function cap(v: any, perSec: number): number
			return math.clamp(math.floor(tonumber(v) or 0), 0, math.ceil(T * perSec))
		end
		-- Uber ≥ 2500 очков: больше, чем Style / UberStyle, быть не может (сгоревшие в крахе комбо — +1 запас)
		m.Ubers = math.min(cap(c.ubers, C.UbersPerSec), s.style // C.UberStyle + 1)
		m.Flips = cap(c.flips, C.FlipsPerSec)
		m.Rails = cap(c.rails, C.RailsPerSec)
		m.XL = cap(c.xl, C.XLPerSec)
		m.Clean = cap(c.clean, C.CleanPerSec)
		m.Air = math.clamp(tonumber(c.airMax) or 0, 0, math.min(C.AirMax, T))
		m.Spin = math.clamp((tonumber(c.spinMax) or 0) // 180 * 180, 0, C.SpinMax)
		local total, budget = 0, math.ceil(T * C.GrabsPerSec)
		for _, g in c.grabs or {} do
			if type(g) == "table" and table.find(QuestConfig.Grabs, g.name) and total < budget then
				local n = math.clamp(math.floor(tonumber(g.n) or 0), 0, budget - total)
				total += n
				m["Grab:" .. g.name] = (m["Grab:" .. g.name] or 0) + n
			end
		end
		m.Grabs = total
	end
	return m
end

return QuestLogic
