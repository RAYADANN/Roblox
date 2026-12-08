--!strict
local ScoreLogic = require("../src/shared/match/ScoreLogic")

local function board()
	local b = ScoreLogic.new()
	ScoreLogic.add(b, "p1", "Ann", 1, false)
	ScoreLogic.add(b, "b1", "Vortex", 0, true)
	ScoreLogic.add(b, "b2", "Nyx", 0, true)
	return b
end

return {
	["recordKill: убийства, смерти, стрик, лучший стрик"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, "p1", "b1", 1)
		ScoreLogic.recordKill(b, "p1", "b2", 2)
		ScoreLogic.recordKill(b, "b1", "p1", 3)
		local p = b.entries["p1"]
		expect(p.kills).toEqual(2)
		expect(p.deaths).toEqual(1)
		expect(p.streak).toEqual(0)
		expect(p.bestStreak).toEqual(2)
		expect(b.entries["b1"].deaths).toEqual(1)
	end,
	["recordKill: смерть без убийцы — без очков"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, nil, "p1", 1)
		ScoreLogic.recordKill(b, "p1", "p1", 2)
		expect(b.entries["p1"].kills).toEqual(0)
		expect(b.entries["p1"].deaths).toEqual(2)
	end,
	["ranking: больше убийств выше, при равенстве — меньше смертей"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, "b2", "b1", 1)
		ScoreLogic.recordKill(b, "p1", "b2", 2)
		-- p1: 1/0, b2: 1/1, b1: 0/1
		local r = ScoreLogic.ranking(b)
		expect(r[1].key).toEqual("p1")
		expect(r[2].key).toEqual("b2")
		expect(r[3].key).toEqual("b1")
		expect(ScoreLogic.placeOf(r, "b1")).toEqual(3)
	end,
	["ranking: при полном равенстве выше тот, кто набрал раньше"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, "b1", "x", 5)
		ScoreLogic.recordKill(b, "b2", "x", 3)
		local r = ScoreLogic.ranking(b)
		expect(r[1].key).toEqual("b2")
		expect(r[2].key).toEqual("b1")
	end,
	["leader и reset"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, "b1", "p1", 1)
		local leader = ScoreLogic.leader(ScoreLogic.ranking(b))
		expect(leader and leader.key).toEqual("b1")
		ScoreLogic.reset(b)
		expect(b.entries["b1"].kills).toEqual(0)
		expect(b.entries["p1"].deaths).toEqual(0)
		expect(b.entries["b1"].bestStreak).toEqual(0)
	end,
	["add повторно не обнуляет; remove убирает из рейтинга"] = function(expect)
		local b = board()
		ScoreLogic.recordKill(b, "p1", "b1", 1)
		ScoreLogic.add(b, "p1", "Ann", 1, false)
		expect(b.entries["p1"].kills).toEqual(1)
		ScoreLogic.remove(b, "b1")
		expect(#ScoreLogic.ranking(b)).toEqual(2)
	end,
}
