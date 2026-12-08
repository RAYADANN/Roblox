--!strict
local SpawnLogic = require("../src/shared/match/SpawnLogic")

local P = { distanceCap = 140, visiblePenalty = 45, recentPenalty = 30, tieMargin = 10 }

-- Боевые числа (MatchConfig.Spawn): видимость важнее дистанции, враг рядом — штраф.
local LIVE = {
	distanceCap = 140,
	visiblePenalty = 200,
	recentPenalty = 30,
	tieMargin = 10,
	nearDistance = 40,
	nearPenalty = 60,
}

local function c(nearest: number, visible: number?, recent: boolean?)
	return { nearestEnemy = nearest, visibleEnemies = visible or 0, recentlyUsed = recent or false }
end

local function fixed(v: number): () -> number
	return function()
		return v
	end
end

return {
	["pick: нет точек — nil"] = function(expect)
		expect(SpawnLogic.pick({}, P, fixed(0))).toEqual(nil)
	end,
	["pick: самая дальняя от врагов"] = function(expect)
		expect(SpawnLogic.pick({ c(20), c(90), c(50) }, P, fixed(0))).toEqual(2)
	end,
	["pick: точку видят враги — штраф"] = function(expect)
		-- 100 - 45 = 55 < 70
		expect(SpawnLogic.pick({ c(100, 1), c(70) }, P, fixed(0))).toEqual(2)
	end,
	["pick: недавно занятая уступает"] = function(expect)
		expect(SpawnLogic.pick({ c(90, 0, true), c(80) }, P, fixed(0))).toEqual(2)
	end,
	["pick: дальше cap — равноценны, выбор случайный"] = function(expect)
		local list = { c(math.huge), c(500), c(200) }
		expect(SpawnLogic.pick(list, P, fixed(0))).toEqual(1)
		expect(SpawnLogic.pick(list, P, fixed(0.5))).toEqual(2)
		expect(SpawnLogic.pick(list, P, fixed(0.99))).toEqual(3)
	end,
	["pick: tieMargin — почти лучшие в пуле, худшие нет"] = function(expect)
		local list = { c(100), c(95), c(40) }
		expect(SpawnLogic.pick(list, P, fixed(0.99))).toEqual(2)
	end,
	["pick: random() == 1 не выходит за границы"] = function(expect)
		expect(SpawnLogic.pick({ c(10), c(10) }, P, fixed(1))).toEqual(2)
	end,
	["score: cap и штрафы"] = function(expect)
		expect(SpawnLogic.score(c(1000, 2, true), P)).toEqual(140 - 90 - 30)
	end,
	["pick (боевые числа): любая скрытая точка лучше видимой"] = function(expect)
		expect(SpawnLogic.pick({ c(math.huge, 1), c(25) }, LIVE, fixed(0))).toEqual(2)
	end,
	["pick (боевые числа): враг ближе nearDistance — штраф"] = function(expect)
		-- 35 - 60 = -25 < 50
		expect(SpawnLogic.pick({ c(35), c(50) }, LIVE, fixed(0))).toEqual(2)
	end,
}
