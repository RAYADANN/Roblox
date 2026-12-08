--!strict
-- Ranked: чистая логика (без сервисов Roblox) — ранги по Elo, очки за место, сезон, Ranked Pass, ranked-квесты.
-- Состояние живёт в профиле: PlayerData.ranked (форма — State). Ключи наград/квестов — строки (DataStore JSON).
-- Тесты: tests/RankedLogic.test.luau.

local RankedConfig = if script then require(script.Parent.Parent.config.RankedConfig) else (require :: any)("../config/RankedConfig")

local RankedLogic = {}

export type Rank = {
	index: number, -- 1..#ranks
	tier: string, -- Bronze …
	name: string, -- «BRONZE I», «PRO»
	short: string, -- «Bronze I», «Pro» (таблица лидеров)
	min: number, -- порог Elo
	emblem: string, -- ключ RankedConfig.Emblem
	color: string,
}

export type State = {
	season: number,
	elo: number,
	matches: number,
	wins: number,
	best: number, -- лучший Elo сезона (пороги Ranked Pass)
	passSeason: number, -- сезон купленного пасса (0 — нет)
	free: { [string]: boolean }, -- забранные FREE-награды (ключ — индекс ранга строкой)
	pass: { [string]: boolean }, -- забранные PASS-награды
	qday: number, -- UTC-день прогресса квестов
	q: { [string]: number }, -- прогресс квестов
	qc: { [string]: boolean }, -- забранные квесты
	exclusive: { [string]: boolean }, -- эксклюзивы пасса (скин-заглушка финала)
	pend: number, -- идёт ranked-матч на N игроков (0 — нет): не доиграл (вылет, краш) — при входе последнее место
	history: { [string]: { elo: number, best: number, matches: number } },
}

local ROMAN = { "I", "II", "III", "IV", "V" }

-- Плоский список рангов из тиров конфига.
local function buildRanks(): { Rank }
	local out: { Rank } = {}
	local elo = 0
	for _, t in RankedConfig.Tiers do
		local n = math.max(t.divisions, 1)
		for d = 1, n do
			local suffix = if t.divisions > 0 then " " .. ROMAN[d] else ""
			local short = string.upper(string.sub(t.id, 1, 1)) .. string.lower(string.sub(t.id, 2))
			table.insert(out, {
				index = #out + 1,
				tier = t.id,
				name = t.name .. suffix,
				short = short .. suffix,
				min = elo,
				emblem = t.emblem,
				color = t.color,
			})
			elo += RankedConfig.DivisionStep
		end
	end
	return out
end
RankedLogic.Ranks = buildRanks()

function RankedLogic.rankIndex(elo: number): number
	local idx = 1
	for i, r in RankedLogic.Ranks do
		if elo >= r.min then
			idx = i
		else
			break
		end
	end
	return idx
end

-- Ранг и следующий ранг (nil на вершине).
function RankedLogic.rankOf(elo: number): (Rank, Rank?)
	local i = RankedLogic.rankIndex(elo)
	return RankedLogic.Ranks[i], RankedLogic.Ranks[i + 1]
end

-- Доля пути до следующего ранга 0..1 (на вершине — 1).
function RankedLogic.progress(elo: number): number
	local r, nxt = RankedLogic.rankOf(elo)
	if not nxt then
		return 1
	end
	return math.clamp((elo - r.min) / (nxt.min - r.min), 0, 1)
end

-- Место в матче из count участников → индекс шкалы PlacePoints (1..8). При count < 8 места растягиваются:
-- 1-й всегда первая клетка, последний — последняя.
function RankedLogic.placeSlot(place: number, count: number): number
	local n = #RankedConfig.PlacePoints
	place = math.clamp(math.floor(place), 1, math.max(count, 1))
	if not RankedConfig.ScalePlaces or count >= n then
		return math.min(place, n)
	end
	if count <= 1 then
		return 1
	end
	return math.clamp(math.floor(1 + (place - 1) * (n - 1) / (count - 1) + 0.5), 1, n)
end

-- Изменение Elo за матч.
function RankedLogic.delta(place: number, count: number, kills: number): number
	local pts = RankedConfig.PlacePoints[RankedLogic.placeSlot(place, count)]
	return pts + math.max(0, math.floor(kills)) * RankedConfig.KillPoints
end

-- ===================== Сезон =====================
local DAY = 86400

function RankedLogic.seasonAt(t: number): (number, number, number)
	local len = RankedConfig.SeasonDays * DAY
	local idx = math.max(1, math.floor((t - RankedConfig.Season1Start) / len) + 1)
	local start = RankedConfig.Season1Start + (idx - 1) * len
	return idx, start, start + len
end

function RankedLogic.dayIndex(t: number): number
	return math.floor(t / DAY)
end

-- ===================== Состояние =====================
function RankedLogic.new(season: number, day: number): State
	return {
		season = season,
		elo = RankedConfig.StartElo,
		matches = 0,
		wins = 0,
		best = RankedConfig.StartElo,
		passSeason = 0,
		free = {},
		pass = {},
		qday = day,
		q = {},
		qc = {},
		exclusive = {},
		pend = 0,
		history = {},
	}
end

local function num(v: any, d: number): number
	return if type(v) == "number" and v == v then v else d
end
local function boolMap(v: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(v) == "table" then
		for k, b in v do
			if b == true then
				out[tostring(k)] = true
			end
		end
	end
	return out
end

-- Привести сырые данные профиля к State; новый сезон — архив и сброс; новый день — сброс квестов.
function RankedLogic.sanitize(raw: any, t: number): State
	local season = RankedLogic.seasonAt(t)
	local day = RankedLogic.dayIndex(t)
	if type(raw) ~= "table" then
		return RankedLogic.new(season, day)
	end
	local s: State = {
		season = num(raw.season, season),
		elo = math.max(RankedConfig.MinElo, num(raw.elo, RankedConfig.StartElo)),
		matches = math.max(0, num(raw.matches, 0)),
		wins = math.max(0, num(raw.wins, 0)),
		best = num(raw.best, 0),
		passSeason = num(raw.passSeason, 0),
		free = boolMap(raw.free),
		pass = boolMap(raw.pass),
		qday = num(raw.qday, day),
		q = {},
		qc = boolMap(raw.qc),
		exclusive = boolMap(raw.exclusive),
		pend = math.max(0, num(raw.pend, 0)),
		history = if type(raw.history) == "table" then raw.history else {},
	}
	if type(raw.q) == "table" then
		for k, v in raw.q do
			if type(v) == "number" then
				s.q[tostring(k)] = math.max(0, v)
			end
		end
	end
	s.best = math.max(s.best, s.elo)
	if s.season ~= season then
		s.history[tostring(s.season)] = { elo = s.elo, best = s.best, matches = s.matches }
		local fresh = RankedLogic.new(season, day)
		fresh.exclusive = s.exclusive
		fresh.history = s.history
		s = fresh
	end
	if s.qday ~= day then
		s.qday = day
		s.q = {}
		s.qc = {}
	end
	return s
end

function RankedLogic.hasPass(s: State): boolean
	return s.passSeason == s.season
end

-- ===================== Матч =====================
export type MatchResult = { delta: number, before: number, after: number, rankUp: boolean, rankDown: boolean }

-- Применить итог ranked-матча (place из count, kills). leaver — ушёл до конца: последнее место без убийств.
function RankedLogic.applyMatch(s: State, place: number, count: number, kills: number, leaver: boolean?): MatchResult
	if leaver then
		place, kills = math.max(count, 1), 0
	end
	local before = s.elo
	local d = RankedLogic.delta(place, count, kills)
	s.elo = math.max(RankedConfig.MinElo, before + d)
	s.matches += 1
	if place == 1 and not leaver then
		s.wins += 1
	end
	s.best = math.max(s.best, s.elo)
	-- квесты
	if not leaver then
		RankedLogic.addQuest(s, "matches", 1)
		RankedLogic.addQuest(s, "kills", kills)
		if place <= 3 then
			RankedLogic.addQuest(s, "top3", 1)
		end
		if place == 1 then
			RankedLogic.addQuest(s, "wins", 1)
		end
	end
	local rb, ra = RankedLogic.rankIndex(before), RankedLogic.rankIndex(s.elo)
	return { delta = s.elo - before, before = before, after = s.elo, rankUp = ra > rb, rankDown = ra < rb }
end

-- ===================== Квесты =====================
function RankedLogic.addQuest(s: State, stat: string, amount: number)
	if amount <= 0 then
		return
	end
	for _, q in RankedConfig.Quests do
		if q.stat == stat then
			s.q[q.id] = math.min(q.goal, (s.q[q.id] or 0) + amount)
		end
	end
end

function RankedLogic.questById(id: string): RankedConfig.Quest?
	for _, q in RankedConfig.Quests do
		if q.id == id then
			return q
		end
	end
	return nil
end

-- Забрать квест: награда (монеты) или nil + причина.
function RankedLogic.claimQuest(s: State, id: string): (number?, string?)
	local q = RankedLogic.questById(id)
	if not q then
		return nil, "unknown"
	end
	if s.qc[id] then
		return nil, "claimed"
	end
	if (s.q[id] or 0) < q.goal then
		return nil, "notReady"
	end
	s.qc[id] = true
	return q.coins, nil
end

-- ===================== Ranked Pass =====================
function RankedLogic.trackOf(track: string): { RankedConfig.Reward }?
	return if track == "free" then RankedConfig.FreeTrack elseif track == "pass" then RankedConfig.PassTrack else nil
end

-- Состояние награды: "claimed" | "ready" | "locked" (порог не взят) | "pass" (порог взят, нужен пасс)
function RankedLogic.rewardState(s: State, track: string, i: number): string
	local r = RankedLogic.Ranks[i]
	local claimed = if track == "free" then s.free else s.pass
	if claimed[tostring(i)] then
		return "claimed"
	end
	if not r or s.best < r.min then
		return "locked"
	end
	if track == "pass" and not RankedLogic.hasPass(s) then
		return "pass"
	end
	return "ready"
end

-- Забрать награду дорожки: Reward или nil + причина. Выдачу (монеты, гемы, кейсы) делает сервер.
function RankedLogic.claimReward(s: State, track: string, i: number): (RankedConfig.Reward?, string?)
	local list = RankedLogic.trackOf(track)
	if not list or not list[i] then
		return nil, "unknown"
	end
	local st = RankedLogic.rewardState(s, track, i)
	if st ~= "ready" then
		return nil, st
	end
	if track == "free" then
		s.free[tostring(i)] = true
	else
		s.pass[tostring(i)] = true
	end
	local reward = list[i]
	if reward.kind == "skin" and reward.id then
		s.exclusive[reward.id] = true
	end
	return reward, nil
end

-- Сколько можно забрать сейчас (бейдж дока / вкладок).
function RankedLogic.readyCounts(s: State): (number, number)
	local pass = 0
	for i in RankedLogic.Ranks do
		if RankedLogic.rewardState(s, "free", i) == "ready" then
			pass += 1
		end
		if RankedLogic.rewardState(s, "pass", i) == "ready" then
			pass += 1
		end
	end
	local quests = 0
	for _, q in RankedConfig.Quests do
		if not s.qc[q.id] and (s.q[q.id] or 0) >= q.goal then
			quests += 1
		end
	end
	return pass, quests
end

-- Следующая FREE-награда после текущего ранга (карточка «NEXT AT BRONZE II · 150 coins»).
function RankedLogic.nextFree(s: State): (Rank?, RankedConfig.Reward?)
	local i = RankedLogic.rankIndex(s.best) + 1
	local r = RankedLogic.Ranks[i]
	return r, if r then RankedConfig.FreeTrack[i] else nil
end

return RankedLogic
