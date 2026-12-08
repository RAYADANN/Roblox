--!strict
-- Награды за матч (GDD §6.1), боты 30%, лимит, VIP, повторы; кривая уровня.
local ProgressionLogic = require("../src/shared/data/ProgressionLogic")

local CFG = {
	Gems = { RoundWin = 10, Kill = 5, MatchWin = 40, MVP = 15 },
	Xp = { Played = 20, RoundWin = 15, Kill = 10, MatchWin = 50, MVP = 15 },
	BotMultiplier = 0.3,
	VipGemMultiplier = 1.1,
	MaxGemsPerMatch = 150,
	RepeatOpponentStreak = 5,
	RepeatOpponentMultiplier = 0.5,
	Level = { Max = 100, Base = 100, PerLevel = 50 },
}

local function stats(over: { [string]: any })
	local s: any = { kills = 0, roundsWon = 0, wonMatch = false, mvp = false, vsBot = false, vip = false, repeatStreak = 1 }
	for k, v in over do
		s[k] = v
	end
	return s
end

return {
	["победа 5-2, 6 убийств, MVP = 50+30+40+15 = 135"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({ kills = 6, roundsWon = 5, wonMatch = true, mvp = true }), CFG)
		expect(r.gems).toBe(135)
	end,
	["лимит гемов за матч 150"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({ kills = 20, roundsWon = 5, wonMatch = true, mvp = true }), CFG)
		expect(r.gems).toBe(150)
	end,
	["бот: 30% (135 → 41)"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({ kills = 6, roundsWon = 5, wonMatch = true, mvp = true, vsBot = true }), CFG)
		expect(r.gems).toBe(41)
	end,
	["VIP +10% (100 → 110)"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({ kills = 2, roundsWon = 5, vip = true }), CFG)
		expect(r.gems).toBe(66)
	end,
	["5-й матч подряд с теми же соперниками ×0.5"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({ roundsWon = 4, repeatStreak = 5 }), CFG)
		expect(r.gems).toBe(20)
	end,
	["поражение 0-5 без убийств: 0 гемов, 20 XP за участие"] = function(expect)
		local r = ProgressionLogic.matchReward(stats({}), CFG)
		expect(r.gems).toBe(0)
		expect(r.xp).toBe(20)
	end,
	["xpToNext: ур.1 = 100, ур.3 = 200"] = function(expect)
		expect(ProgressionLogic.xpToNext(1, CFG)).toBe(100)
		expect(ProgressionLogic.xpToNext(3, CFG)).toBe(200)
	end,
	["addXp: 260 XP с 1 ур. → 3 ур., 10 XP"] = function(expect)
		local lvl, xp, gained = ProgressionLogic.addXp(1, 0, 260, CFG)
		expect(lvl).toBe(3)
		expect(xp).toBe(10)
		expect(gained).toBe(2)
	end,
	["addXp: на максимуме не растёт"] = function(expect)
		local lvl, xp = ProgressionLogic.addXp(100, 0, 99999, CFG)
		expect(lvl).toBe(100)
		expect(xp).toBe(0)
	end,
	["pickMvp: больше убийств; равенство → первый; 0 → nil"] = function(expect)
		expect(ProgressionLogic.pickMvp({ a = 2, b = 3 }, { "a", "b" })).toBe("b")
		expect(ProgressionLogic.pickMvp({ a = 3, b = 3 }, { "a", "b" })).toBe("a")
		expect(ProgressionLogic.pickMvp({ a = 0 }, { "a" })).toBe(nil)
	end,
}
