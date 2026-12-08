--!strict
-- Выбор самой безопасной точки спавна (GDD §3.4: «дальше всех от врагов»). Pure, тест: tests/SpawnLogic.test.luau.
-- Сервер считает для каждой точки дистанцию до ближайшего врага, число врагов в прямой видимости
-- и «недавно занята»; здесь — только оценка и выбор (случайно среди почти лучших, чтобы спавн не угадывался).

export type Candidate = {
	nearestEnemy: number, -- studs до ближайшего живого врага (math.huge — врагов нет)
	visibleEnemies: number, -- сколько врагов видят точку
	recentlyUsed: boolean, -- кто-то появился здесь только что
}

export type Params = {
	distanceCap: number, -- дальше этого точки считаются одинаково безопасными
	visiblePenalty: number, -- studs штрафа за каждого видящего врага
	recentPenalty: number, -- studs штрафа за недавно занятую точку
	tieMargin: number, -- точки в пределах этого отставания от лучшей — равноценны
	nearDistance: number?, -- враг ближе этого — точка опасна и без видимости (из-за угла выбежит сразу)
	nearPenalty: number?,
}

local SpawnLogic = {}

function SpawnLogic.score(c: Candidate, p: Params): number
	local s = math.min(c.nearestEnemy, p.distanceCap)
	s -= c.visibleEnemies * p.visiblePenalty
	if p.nearDistance and p.nearPenalty and c.nearestEnemy < p.nearDistance then
		s -= p.nearPenalty
	end
	if c.recentlyUsed then
		s -= p.recentPenalty
	end
	return s
end

-- Индекс выбранной точки или nil, если точек нет. random() -> [0, 1).
function SpawnLogic.pick(candidates: { Candidate }, p: Params, random: () -> number): number?
	local n = #candidates
	if n == 0 then
		return nil
	end
	local scores = table.create(n, 0)
	local best = -math.huge
	for i, c in candidates do
		local s = SpawnLogic.score(c, p)
		scores[i] = s
		if s > best then
			best = s
		end
	end
	local pool: { number } = {}
	for i, s in scores do
		if s >= best - p.tieMargin then
			table.insert(pool, i)
		end
	end
	local k = math.clamp(math.floor(random() * #pool) + 1, 1, #pool)
	return pool[k]
end

return SpawnLogic
