--!strict
local VoteLogic = require("../src/shared/match/VoteLogic")

local function fixed(v: number): () -> number
	return function()
		return v
	end
end

return {
	["chooseOptions: 3 варианта без текущей карты"] = function(expect)
		local o = VoteLogic.chooseOptions({ "A", "B", "C", "D" }, "A", 3, fixed(0))
		expect(#o).toEqual(3)
		expect(table.find(o, "A")).toEqual(nil)
	end,
	["chooseOptions: карт мало — текущая тоже в списке"] = function(expect)
		local o = VoteLogic.chooseOptions({ "A", "B" }, "A", 3, fixed(0))
		expect(#o).toEqual(2)
		expect(table.find(o, "A") ~= nil).toBeTruthy()
	end,
	["chooseOptions: одна карта — один вариант (механизм тот же)"] = function(expect)
		local o = VoteLogic.chooseOptions({ "A" }, "A", 3, fixed(0.5))
		expect(#o).toEqual(1)
		expect(o[1]).toEqual("A")
	end,
	["cast: неверный индекс отклоняется, голос можно менять"] = function(expect)
		local s = VoteLogic.new({ "A", "B", "C" })
		expect(VoteLogic.cast(s, "p1", 0)).toBeFalsy()
		expect(VoteLogic.cast(s, "p1", 4)).toBeFalsy()
		expect(VoteLogic.cast(s, "p1", 1.5)).toBeFalsy()
		expect(VoteLogic.cast(s, "p1", 1)).toBeTruthy()
		expect(VoteLogic.cast(s, "p1", 2)).toBeTruthy()
		local c = VoteLogic.counts(s)
		expect(c[1]).toEqual(0)
		expect(c[2]).toEqual(1)
	end,
	["winner: больше голосов"] = function(expect)
		local s = VoteLogic.new({ "A", "B", "C" })
		VoteLogic.cast(s, "p1", 3)
		VoteLogic.cast(s, "p2", 3)
		VoteLogic.cast(s, "p3", 1)
		expect(VoteLogic.winner(s, fixed(0))).toEqual(3)
	end,
	["winner: ничья и «никто не голосовал» — случайно среди лидеров"] = function(expect)
		local s = VoteLogic.new({ "A", "B", "C" })
		expect(VoteLogic.winner(s, fixed(0.99))).toEqual(3)
		VoteLogic.cast(s, "p1", 1)
		VoteLogic.cast(s, "p2", 2)
		expect(VoteLogic.winner(s, fixed(0))).toEqual(1)
		expect(VoteLogic.winner(s, fixed(0.99))).toEqual(2)
	end,
	["removeVoter: голос ушедшего не считается"] = function(expect)
		local s = VoteLogic.new({ "A", "B" })
		VoteLogic.cast(s, "p1", 2)
		VoteLogic.removeVoter(s, "p1")
		expect(VoteLogic.counts(s)[2]).toEqual(0)
	end,
	["winner: нет вариантов — nil"] = function(expect)
		expect(VoteLogic.winner(VoteLogic.new({}), fixed(0))).toEqual(nil)
	end,
	["voters: порядок подачи, смена голоса — в конец; lock запрещает голос"] = function(expect)
		local s = VoteLogic.new({ "A", "B", "C" })
		VoteLogic.cast(s, "p1", 1)
		VoteLogic.cast(s, "b2", 2)
		VoteLogic.cast(s, "p1", 3)
		VoteLogic.cast(s, "b2", 2) -- тот же вариант: место не меняется
		local v = VoteLogic.voters(s)
		expect(#v).toEqual(2)
		expect(v[1].voter).toEqual("b2")
		expect(v[2].voter).toEqual("p1")
		expect(v[2].option).toEqual(3)
		VoteLogic.lock(s)
		expect(VoteLogic.cast(s, "p3", 1)).toBeFalsy()
		expect(VoteLogic.counts(s)[3]).toEqual(1)
	end,
}
