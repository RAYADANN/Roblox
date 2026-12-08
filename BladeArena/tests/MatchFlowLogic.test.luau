--!strict
local MatchFlowLogic = require("../src/shared/match/MatchFlowLogic")

local P = { matchDuration = 300, resultsDuration = 8, voteDuration = 15 }

return {
	["new: Playing, матч №1, таймер 300 с"] = function(expect)
		local s = MatchFlowLogic.new(100, P)
		expect(s.phase).toEqual("Playing")
		expect(s.matchNumber).toEqual(1)
		expect(MatchFlowLogic.remaining(s, 100)).toEqual(300)
		expect(MatchFlowLogic.remaining(s, 250)).toEqual(150)
	end,
	["step: до конца таймера фаза не меняется"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		expect(MatchFlowLogic.step(s, 299.9, P)).toEqual(nil)
		expect(s.phase).toEqual("Playing")
	end,
	["step: Playing → Results → Voting → Playing"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		expect(MatchFlowLogic.step(s, 300, P)).toEqual("Results")
		expect(s.phaseEndsAt).toEqual(308)
		expect(MatchFlowLogic.step(s, 308, P)).toEqual("Voting")
		expect(s.phaseEndsAt).toEqual(323)
		expect(MatchFlowLogic.step(s, 323, P)).toEqual("Playing")
		expect(s.matchNumber).toEqual(2)
		expect(s.phaseEndsAt).toEqual(623)
	end,
	["step: отсчёт от конца фазы, а не от кадра (лаг не удлиняет матч)"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		MatchFlowLogic.step(s, 302, P)
		expect(s.phaseStartedAt).toEqual(300)
		expect(s.phaseEndsAt).toEqual(308)
	end,
	["step: сервер проспал фазу — следующая с now, по одному переходу"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		expect(MatchFlowLogic.step(s, 400, P)).toEqual("Results")
		expect(s.phaseStartedAt).toEqual(400)
		expect(MatchFlowLogic.step(s, 400, P)).toEqual(nil)
	end,
	["remaining: не отрицательный"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		expect(MatchFlowLogic.remaining(s, 1000)).toEqual(0)
	end,
	["endMatch: досрочно только из Playing"] = function(expect)
		local s = MatchFlowLogic.new(0, P)
		expect(MatchFlowLogic.endMatch(s, 120, P)).toBeTruthy()
		expect(s.phase).toEqual("Results")
		expect(s.phaseEndsAt).toEqual(128)
		expect(MatchFlowLogic.endMatch(s, 121, P)).toBeFalsy()
	end,
}
