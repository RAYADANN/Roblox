--!strict
-- Счёт матча FFA: убийства, смерти, стрик, лучший стрик; рейтинг для HUD (топ-5, лидер) и итогов.
-- Место: больше убийств → меньше смертей → кто раньше набрал счёт → кто раньше вошёл.
-- Pure, тест: tests/ScoreLogic.test.luau. Атрибуты Kills/Deaths/Streak на бойцах ставит бой — это зеркало для матча.

export type Entry = {
	key: string, -- "p<UserId>" или "b<BotId>"
	name: string,
	userId: number, -- 0 у ботов
	isBot: boolean,
	kills: number,
	deaths: number,
	streak: number,
	bestStreak: number,
	headshots: number, -- coder-hs2: хедшоты за матч (итоги, колонка HS)
	lastScoreAt: number, -- когда достигнут текущий счёт убийств
	joinOrder: number,
}

export type Board = {
	entries: { [string]: Entry },
	joinCounter: number,
}

local ScoreLogic = {}

function ScoreLogic.new(): Board
	return { entries = {}, joinCounter = 0 }
end

function ScoreLogic.add(b: Board, key: string, name: string, userId: number, isBot: boolean): Entry
	local existing = b.entries[key]
	if existing then
		return existing
	end
	b.joinCounter += 1
	local e: Entry = {
		key = key,
		name = name,
		userId = userId,
		isBot = isBot,
		kills = 0,
		deaths = 0,
		streak = 0,
		bestStreak = 0,
		headshots = 0,
		lastScoreAt = 0,
		joinOrder = b.joinCounter,
	}
	b.entries[key] = e
	return e
end

function ScoreLogic.remove(b: Board, key: string)
	b.entries[key] = nil
end

-- killerKey nil — смерть без убийцы. Самоубийство не даёт очков.
function ScoreLogic.recordKill(b: Board, killerKey: string?, victimKey: string, now: number)
	local victim = b.entries[victimKey]
	if victim then
		victim.deaths += 1
		victim.streak = 0
	end
	if not killerKey or killerKey == victimKey then
		return
	end
	local killer = b.entries[killerKey]
	if killer then
		killer.kills += 1
		killer.streak += 1
		killer.bestStreak = math.max(killer.bestStreak, killer.streak)
		killer.lastScoreAt = now
	end
end

-- Хедшот убийцы (coder-hs2): только счётчик для итогов, на место в рейтинге не влияет.
function ScoreLogic.recordHeadshot(b: Board, killerKey: string?)
	local killer = if killerKey then b.entries[killerKey] else nil
	if killer then
		killer.headshots += 1
	end
end

function ScoreLogic.reset(b: Board)
	for _, e in b.entries do
		e.kills = 0
		e.headshots = 0
		e.deaths = 0
		e.streak = 0
		e.bestStreak = 0
		e.lastScoreAt = 0
	end
end

local function better(a: Entry, c: Entry): boolean
	if a.kills ~= c.kills then
		return a.kills > c.kills
	end
	if a.deaths ~= c.deaths then
		return a.deaths < c.deaths
	end
	if a.lastScoreAt ~= c.lastScoreAt then
		return a.lastScoreAt < c.lastScoreAt
	end
	return a.joinOrder < c.joinOrder
end

-- Все участники по местам (1 — лидер). Аллоцирует — вызывать при изменении счёта, не каждый кадр.
function ScoreLogic.ranking(b: Board): { Entry }
	local list: { Entry } = {}
	for _, e in b.entries do
		table.insert(list, e)
	end
	table.sort(list, better)
	return list
end

function ScoreLogic.placeOf(ranking: { Entry }, key: string): number?
	for i, e in ranking do
		if e.key == key then
			return i
		end
	end
	return nil
end

-- Победитель (место 1) или nil, если участников нет.
function ScoreLogic.leader(ranking: { Entry }): Entry?
	return ranking[1]
end

return ScoreLogic
