--!strict
-- Чистая логика заданий (UI v4 этап 6): периоды UTC, сбросы, прогресс по статистикам, Claim, бейдж «готово».
-- Без сервисов Roblox (тесты Lune: tests/QuestLogic.test.luau). Состояние живёт в профиле: PlayerData.quests.

-- В Roblox — через script; в Lune (tests) script нет — путь относительно файла.
local QuestConfig = if script then require(script.Parent.Parent.config.QuestConfig) else (require :: any)("../config/QuestConfig")

export type Slot = { id: string, p: number }
export type Period = { p: { [string]: number }, claimed: { [string]: boolean }, bonus: boolean }
export type State = {
	v: number,
	day: number,
	week: number,
	month: number,
	daily: { slots: { Slot }, used: { string }, claims: number, caseClaimed: boolean },
	weekly: Period,
	monthly: Period,
	pt: { today: number, week: number, month: number, total: number, claimed: { [string]: boolean } },
	lastMatchDay: number,
}
export type Claim = { kind: string, id: string, reward: QuestConfig.Reward, xpKey: string }

local QuestLogic = {}

local DAY = 86400

-- ===== Время (UTC, граница суток — ResetUtcHour) =====
local function shifted(t: number): number
	return t - QuestConfig.ResetUtcHour * 3600
end

function QuestLogic.dayIndex(t: number): number
	return shifted(t) // DAY
end

-- 1970-01-01 — четверг; неделя с понедельника → (день + 3) // 7.
function QuestLogic.weekIndex(t: number): number
	return (QuestLogic.dayIndex(t) + 3) // 7
end

-- Дни от эпохи → год, месяц, день (алгоритм Hinnant, григорианский календарь).
local function civil(z: number): (number, number, number)
	z += 719468
	local era = (if z >= 0 then z else z - 146096) // 146097
	local doe = z - era * 146097
	local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
	local y = yoe + era * 400
	local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
	local mp = (5 * doy + 2) // 153
	local d = doy - (153 * mp + 2) // 5 + 1
	local m = if mp < 10 then mp + 3 else mp - 9
	if m <= 2 then
		y += 1
	end
	return y, m, d
end

local function daysFromCivil(y: number, m: number, d: number): number
	if m <= 2 then
		y -= 1
	end
	local era = (if y >= 0 then y else y - 399) // 400
	local yoe = y - era * 400
	local mm = if m > 2 then m - 3 else m + 9
	local doy = (153 * mm + 2) // 5 + d - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	return era * 146097 + doe - 719468
end

function QuestLogic.monthIndex(t: number): number
	local y, m = civil(QuestLogic.dayIndex(t))
	return y * 12 + (m - 1)
end

local function at(days: number): number
	return days * DAY + QuestConfig.ResetUtcHour * 3600
end

-- Моменты следующих сбросов (UTC-секунды) — для таймеров «Resets in».
function QuestLogic.resets(t: number): { daily: number, weekly: number, monthly: number }
	local day = QuestLogic.dayIndex(t)
	local week = QuestLogic.weekIndex(t)
	local y, m = civil(day)
	local ny, nm = if m == 12 then y + 1 else y, if m == 12 then 1 else m + 1
	return {
		daily = at(day + 1),
		weekly = at((week + 1) * 7 - 3),
		monthly = at(daysFromCivil(ny, nm, 1)),
	}
end

-- ===== Состояние =====
local function newPeriod(): Period
	return { p = {}, claimed = {}, bonus = false }
end

-- Детерминированный выбор (сид: игрок + день + номер замены) — без Random (Lune-тесты), LCG 32 бит.
local function pickIndex(userId: number, day: number, n: number, count: number): number
	local x = ((userId % 1000003) * 7919 + day * 131 + n * 977) % 4294967296
	for _ = 1, 3 do
		x = (1664525 * x + 1013904223) % 4294967296
	end
	return x % count + 1
end

-- Добрать активные Daily до QuestConfig.Daily.active из ещё не бывших сегодня.
function QuestLogic.fillDaily(q: State, userId: number)
	local d = q.daily
	local active = QuestConfig.Daily.active
	while #d.slots < active do
		local free = {}
		local usedSet = {}
		for _, id in d.used do
			usedSet[id] = true
		end
		for _, quest in QuestConfig.Daily.pool do
			if not usedSet[quest.id] then
				table.insert(free, quest.id)
			end
		end
		if #free == 0 then
			return
		end
		local id = free[pickIndex(userId, q.day, #d.used, #free)]
		table.insert(d.used, id)
		table.insert(d.slots, { id = id, p = 0 })
	end
end

function QuestLogic.new(t: number, userId: number): State
	local q: State = {
		v = 1,
		day = QuestLogic.dayIndex(t),
		week = QuestLogic.weekIndex(t),
		month = QuestLogic.monthIndex(t),
		daily = { slots = {}, used = {}, claims = 0, caseClaimed = false },
		weekly = newPeriod(),
		monthly = newPeriod(),
		pt = { today = 0, week = 0, month = 0, total = 0, claimed = {} },
		lastMatchDay = -1,
	}
	QuestLogic.fillDaily(q, userId)
	return q
end

-- Починка старого/битого состояния (профиль). Возвращает рабочее состояние.
function QuestLogic.sanitize(raw: any, t: number, userId: number): State
	if type(raw) ~= "table" or raw.v ~= 1 then
		return QuestLogic.new(t, userId)
	end
	local q = raw :: State
	local fresh = QuestLogic.new(t, userId)
	for k, v in fresh :: any do
		if type((q :: any)[k]) ~= type(v) then
			(q :: any)[k] = v
		end
	end
	for _, name in { "weekly", "monthly" } do
		local p = (q :: any)[name]
		p.p = if type(p.p) == "table" then p.p else {}
		p.claimed = if type(p.claimed) == "table" then p.claimed else {}
		p.bonus = p.bonus == true
	end
	local slots = {}
	for _, s in q.daily.slots or {} do
		if type(s) == "table" and QuestConfig.get(s.id) and type(s.p) == "number" then
			table.insert(slots, s)
		end
	end
	q.daily.slots = slots
	q.daily.used = if type(q.daily.used) == "table" then q.daily.used else {}
	q.daily.claims = tonumber(q.daily.claims) or 0
	q.daily.caseClaimed = q.daily.caseClaimed == true
	q.pt.claimed = if type(q.pt.claimed) == "table" then q.pt.claimed else {}
	for _, k in { "today", "week", "month", "total" } do
		(q.pt :: any)[k] = tonumber((q.pt :: any)[k]) or 0
	end
	return q
end

-- Смена суток / недели / месяца. Возвращает true, если что-то сбросилось.
function QuestLogic.rollover(q: State, t: number, userId: number): boolean
	local changed = false
	local day, week, month = QuestLogic.dayIndex(t), QuestLogic.weekIndex(t), QuestLogic.monthIndex(t)
	if q.day ~= day then
		q.day = day
		q.daily = { slots = {}, used = {}, claims = 0, caseClaimed = false }
		q.pt.today = 0
		q.pt.claimed = {}
		QuestLogic.fillDaily(q, userId)
		changed = true
	end
	if q.week ~= week then
		q.week = week
		q.weekly = newPeriod()
		q.pt.week = 0
		changed = true
	end
	if q.month ~= month then
		q.month = month
		q.monthly = newPeriod()
		q.pt.month = 0
		changed = true
	end
	return changed
end

local function bump(cur: number, stat: string, amount: number, goal: number): number
	local v = if QuestConfig.MaxStats[stat] then math.max(cur, amount) else cur + amount
	return math.min(v, goal)
end

-- Прогресс: stat += amount (или max для MaxStats). Возвращает список квестов, которые сдвинулись (для трекера).
function QuestLogic.apply(q: State, stat: string, amount: number): { string }
	local moved = {}
	for _, s in q.daily.slots do
		local quest = QuestConfig.get(s.id)
		if quest and quest.stat == stat and s.p < quest.goal then
			local nv = bump(s.p, stat, amount, quest.goal)
			if nv ~= s.p then
				s.p = nv
				table.insert(moved, s.id)
			end
		end
	end
	for _, pair in { { q.weekly, QuestConfig.Weekly.list }, { q.monthly, QuestConfig.Monthly.list } } do
		local period, list = pair[1] :: Period, pair[2] :: { QuestConfig.Quest }
		for _, quest in list do
			local cur = period.p[quest.id] or 0
			if quest.stat == stat and cur < quest.goal then
				local nv = bump(cur, stat, amount, quest.goal)
				if nv ~= cur then
					period.p[quest.id] = nv
					table.insert(moved, quest.id)
				end
			end
		end
	end
	return moved
end

local function allClaimed(period: Period, list: { QuestConfig.Quest }): boolean
	for _, quest in list do
		if not period.claimed[quest.id] then
			return false
		end
	end
	return true
end

local function claimable(q: State): { Claim }
	local out: { Claim } = {}
	for _, s in q.daily.slots do
		local quest = QuestConfig.get(s.id)
		if quest and s.p >= quest.goal then
			table.insert(out, { kind = "daily", id = s.id, reward = quest.reward, xpKey = "daily" })
		end
	end
	if q.daily.claims >= QuestConfig.Daily.caseEvery and not q.daily.caseClaimed then
		table.insert(out, { kind = "dailyBonus", id = "case", reward = { case = QuestConfig.Daily.caseId }, xpKey = "bonus" })
	end
	for _, pair in { { "weekly", q.weekly, QuestConfig.Weekly }, { "monthly", q.monthly, QuestConfig.Monthly } } do
		local kind, period, cfg = pair[1] :: string, pair[2] :: Period, pair[3] :: any
		for _, quest in cfg.list do
			if not period.claimed[quest.id] and (period.p[quest.id] or 0) >= quest.goal then
				table.insert(out, { kind = kind, id = quest.id, reward = quest.reward, xpKey = kind })
			end
		end
		if not period.bonus and allClaimed(period, cfg.list) then
			table.insert(out, { kind = kind .. "Bonus", id = "case", reward = { case = cfg.bonusCase }, xpKey = "bonus" })
		end
	end
	for i, m in QuestConfig.Playtime do
		if not q.pt.claimed[tostring(i)] and q.pt.today >= m.min * 60 then
			table.insert(out, { kind = "playtime", id = tostring(i), reward = m.reward, xpKey = "playtime" })
		end
	end
	return out
end
QuestLogic.claimable = claimable

-- Сколько наград можно забрать (бейдж на доке).
function QuestLogic.readyCount(q: State): number
	return #claimable(q)
end

-- Забрать награду. Меняет состояние (Daily — замена квеста). Возвращает Claim или nil (нельзя).
function QuestLogic.claim(q: State, kind: string, id: string, userId: number): Claim?
	local found: Claim? = nil
	for _, c in claimable(q) do
		if c.kind == kind and c.id == id then
			found = c
			break
		end
	end
	if not found then
		return nil
	end
	if kind == "daily" then
		for i, s in q.daily.slots do
			if s.id == id then
				table.remove(q.daily.slots, i)
				break
			end
		end
		q.daily.claims += 1
		QuestLogic.fillDaily(q, userId)
	elseif kind == "dailyBonus" then
		q.daily.caseClaimed = true
	elseif kind == "weekly" then
		q.weekly.claimed[id] = true
	elseif kind == "monthly" then
		q.monthly.claimed[id] = true
	elseif kind == "weeklyBonus" then
		q.weekly.bonus = true
	elseif kind == "monthlyBonus" then
		q.monthly.bonus = true
	elseif kind == "playtime" then
		q.pt.claimed[id] = true
	end
	return found
end

-- Время в игре: +sec ко всем счётчикам и к playtime-квестам.
function QuestLogic.addPlaytime(q: State, sec: number): { string }
	q.pt.today += sec
	q.pt.week += sec
	q.pt.month += sec
	q.pt.total += sec
	return QuestLogic.apply(q, "playtime", sec)
end

-- Матч доигран: matches/top3/wins + первый матч дня → days.
function QuestLogic.matchFinished(q: State, place: number, t: number): { string }
	local moved = QuestLogic.apply(q, "matches", 1)
	local function add(list: { string })
		for _, id in list do
			table.insert(moved, id)
		end
	end
	if place <= 3 then
		add(QuestLogic.apply(q, "top3", 1))
	end
	if place == 1 then
		add(QuestLogic.apply(q, "wins", 1))
	end
	local day = QuestLogic.dayIndex(t)
	if q.lastMatchDay ~= day then
		q.lastMatchDay = day
		add(QuestLogic.apply(q, "days", 1))
	end
	return moved
end

return QuestLogic
