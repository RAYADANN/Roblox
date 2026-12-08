--!strict
-- Юнит-тест Ranked (этап 8): ранги и пороги, очки за место (растяжка на <8 игроков), убийства, пол Elo, сезон,
-- Ranked Pass (пороги по best, пасс, повторный Claim), квесты (дневной сброс).
local RankedLogic = require("../src/shared/ranked/RankedLogic")
local RankedConfig = require("../src/shared/config/RankedConfig")

local T0 = RankedConfig.Season1Start + 13 * 86400 + 3600 -- 2026-11-22 01:00 UTC, сезон 1

return {
	["ранги: 22 ступени, Bronze I @0, Bronze II @100, Pro на вершине"] = function(expect)
		expect(#RankedLogic.Ranks).toBe(22)
		expect(RankedLogic.rankOf(0).name).toBe("BRONZE I")
		expect(RankedLogic.rankOf(99.75).name).toBe("BRONZE I")
		expect(RankedLogic.rankOf(100).name).toBe("BRONZE II")
		expect(RankedLogic.rankOf(300).name).toBe("SILVER I")
		local top, nxt = RankedLogic.rankOf(99999)
		expect(top.name).toBe("PRO")
		expect(nxt).toBe(nil)
		expect(RankedLogic.progress(50)).toBeCloseTo(0.5, 1e-9)
		-- порядок как в RA: Diamond → Legendary → Masters → Pro
		expect(RankedLogic.rankOf(1500).name).toBe("LEGENDARY I")
		expect(RankedLogic.rankOf(1799).name).toBe("LEGENDARY III")
		expect(RankedLogic.rankOf(1800).name).toBe("MASTERS I")
		expect(RankedLogic.rankOf(2000).name).toBe("MASTERS III")
		expect(RankedLogic.rankOf(2100).name).toBe("PRO")
	end,
	["очки: 8 игроков — таблица RA, +0.25 за убийство"] = function(expect)
		local want = { 24, 17, 10, 3, -2, -5, -9, -12 }
		for p = 1, 8 do
			expect(RankedLogic.delta(p, 8, 0)).toBe(want[p])
		end
		expect(RankedLogic.delta(1, 8, 9)).toBeCloseTo(26.25, 1e-9)
	end,
	["очки: меньше 8 — первый +24, последний −12"] = function(expect)
		expect(RankedLogic.delta(1, 4, 0)).toBe(24)
		expect(RankedLogic.delta(4, 4, 0)).toBe(-12)
		expect(RankedLogic.delta(2, 4, 0) > RankedLogic.delta(3, 4, 0)).toBe(true)
		expect(RankedLogic.delta(1, 2, 0)).toBe(24)
		expect(RankedLogic.delta(2, 2, 0)).toBe(-12)
		expect(RankedLogic.delta(1, 1, 0)).toBe(24)
	end,
	["матч: Elo не ниже 0, best, wins, ушедший = последний без убийств"] = function(expect)
		local s = RankedLogic.sanitize(nil, T0)
		local r = RankedLogic.applyMatch(s, 8, 8, 3)
		expect(s.elo).toBe(0)
		expect(r.delta).toBe(0)
		RankedLogic.applyMatch(s, 1, 8, 4)
		expect(s.elo).toBe(25)
		expect(s.wins).toBe(1)
		expect(s.matches).toBe(2)
		RankedLogic.applyMatch(s, 1, 4, 10, true)
		expect(s.elo).toBe(13)
		expect(s.best).toBe(25)
		expect(s.wins).toBe(1)
	end,
	["матч: повышение ранга помечается"] = function(expect)
		local s = RankedLogic.sanitize({ elo = 90, best = 90 }, T0)
		local r = RankedLogic.applyMatch(s, 1, 8, 0)
		expect(r.rankUp).toBe(true)
		expect(RankedLogic.rankOf(s.elo).name).toBe("BRONZE II")
	end,
	["сезон: смена — архив и сброс, эксклюзив остаётся"] = function(expect)
		local idx, start, ends = RankedLogic.seasonAt(T0)
		expect(idx).toBe(1)
		expect(ends - start).toBe(RankedConfig.SeasonDays * 86400)
		local s = RankedLogic.sanitize({ season = 1, elo = 420, best = 500, matches = 9, passSeason = 1, exclusive = { X = true } }, ends + 10)
		expect(s.season).toBe(2)
		expect(s.elo).toBe(0)
		expect(s.passSeason).toBe(0)
		expect(s.exclusive.X).toBe(true)
		expect(s.history["1"].best).toBe(500)
	end,
	["пасс: порог по best, PASS требует пасс, повторно нельзя"] = function(expect)
		local s = RankedLogic.sanitize({ elo = 50, best = 150 }, T0)
		expect(RankedLogic.rewardState(s, "free", 2)).toBe("ready") -- Bronze II @100, best 150
		expect(RankedLogic.rewardState(s, "free", 3)).toBe("locked")
		expect(RankedLogic.rewardState(s, "pass", 1)).toBe("pass")
		local rw = RankedLogic.claimReward(s, "free", 2)
		expect(rw and rw.amount).toBe(150)
		local again, why = RankedLogic.claimReward(s, "free", 2)
		expect(again).toBe(nil)
		expect(why).toBe("claimed")
		s.passSeason = s.season
		expect(RankedLogic.rewardState(s, "pass", 2)).toBe("ready")
		local f, p = RankedLogic.readyCounts(s)
		expect(f).toBe(3) -- free 1, pass 1, pass 2
		expect(p).toBe(0)
	end,
	["пасс: финал Pro — эксклюзивный скин"] = function(expect)
		local s = RankedLogic.sanitize({ elo = 2200, best = 2200, passSeason = 1 }, T0)
		local rw = RankedLogic.claimReward(s, "pass", 22)
		expect(rw and rw.kind).toBe("skin")
		expect(s.exclusive[RankedConfig.Pass.Finale.id]).toBe(true)
	end,
	["квесты: прогресс из матча, claim, сброс на новый день"] = function(expect)
		local s = RankedLogic.sanitize(nil, T0)
		RankedLogic.applyMatch(s, 1, 8, 12)
		expect(s.q.rwin).toBe(1)
		expect(s.q.relim).toBe(12)
		local coins = RankedLogic.claimQuest(s, "rwin")
		expect(coins).toBe(300)
		local _, why = RankedLogic.claimQuest(s, "rplay")
		expect(why).toBe("notReady")
		local s2 = RankedLogic.sanitize(s, T0 + 86400)
		expect(s2.q.rwin).toBe(nil)
		expect(s2.qc.rwin).toBe(nil)
		expect(s2.elo).toBe(s.elo)
	end,
}
