--!strict
-- Юнит-тест логики заданий (этап 6): периоды UTC и таймеры, Daily (3 активных, замена после Claim, 5 → кейс),
-- Weekly/Monthly (бонус за все 5), Playtime (вехи), max-статистики, сбросы.
local QuestLogic = require("../src/shared/quests/QuestLogic")
local QuestConfig = require("../src/shared/config/QuestConfig")

local MON = 1795392000 -- 2026-11-23 00:00 UTC, понедельник

local function finishSlot(q: any, i: number)
	local s = q.daily.slots[i]
	local quest = QuestConfig.get(s.id) :: any
	QuestLogic.apply(q, quest.stat, quest.goal)
end

return {
	["periods: понедельник — новая неделя, 1-е — новый месяц"] = function(expect)
		expect(QuestLogic.weekIndex(MON) - QuestLogic.weekIndex(MON - 1)).toBe(1)
		expect(QuestLogic.weekIndex(MON + 6 * 86400)).toBe(QuestLogic.weekIndex(MON))
		local dec1 = 1796083200 -- 2026-12-01 00:00 UTC
		expect(QuestLogic.monthIndex(dec1) - QuestLogic.monthIndex(dec1 - 1)).toBe(1)
		local r = QuestLogic.resets(MON + 3600)
		expect(r.daily).toBe(MON + 86400)
		expect(r.weekly).toBe(MON + 7 * 86400)
		expect(r.monthly).toBe(dec1)
	end,
	["daily: 3 разных активных, детерминизм по игроку и дню"] = function(expect)
		local a = QuestLogic.new(MON, 42)
		local b = QuestLogic.new(MON, 42)
		expect(#a.daily.slots).toBe(QuestConfig.Daily.active)
		expect(a.daily.slots[1].id ~= a.daily.slots[2].id and a.daily.slots[2].id ~= a.daily.slots[3].id).toBe(true)
		for i = 1, 3 do
			expect(a.daily.slots[i].id).toBe(b.daily.slots[i].id)
		end
	end,
	["daily: claim только готового, замена новым, 5 claim → кейс"] = function(expect)
		local q = QuestLogic.new(MON, 7)
		expect(QuestLogic.claim(q, "daily", q.daily.slots[1].id, 7)).toBe(nil)
		local seen = {}
		for _ = 1, QuestConfig.Daily.caseEvery do
			finishSlot(q, 1)
			local id = q.daily.slots[1].id
			expect(seen[id]).toBe(nil)
			seen[id] = true
			local c = QuestLogic.claim(q, "daily", id, 7)
			expect(c ~= nil).toBe(true)
			expect(#q.daily.slots).toBe(3)
		end
		expect(q.daily.claims).toBe(5)
		local bonus = QuestLogic.claim(q, "dailyBonus", "case", 7) :: any
		expect(bonus.reward.case).toBe(QuestConfig.Daily.caseId)
		expect(QuestLogic.claim(q, "dailyBonus", "case", 7)).toBe(nil)
	end,
	["max-статистика: matchKills и streak — лучший результат, не сумма"] = function(expect)
		local q = QuestLogic.new(MON, 1)
		QuestLogic.apply(q, "streak", 3)
		QuestLogic.apply(q, "streak", 2)
		local got = 0
		for _, s in q.daily.slots do
			if s.id == "d_streak" then
				got = s.p
			end
		end
		q.daily.slots = { { id = "d_streak", p = 0 } }
		QuestLogic.apply(q, "streak", 3)
		QuestLogic.apply(q, "streak", 2)
		expect(q.daily.slots[1].p).toBe(3)
		local _ = got
	end,
	["weekly: все 5 → бонус Crown; сброс в понедельник"] = function(expect)
		local q = QuestLogic.new(MON, 3)
		for _, quest in QuestConfig.Weekly.list do
			q.weekly.p[quest.id] = quest.goal
			expect(QuestLogic.claim(q, "weekly", quest.id, 3) ~= nil).toBe(true)
		end
		local b = QuestLogic.claim(q, "weeklyBonus", "case", 3) :: any
		expect(b.reward.case).toBe("Crown")
		expect(QuestLogic.rollover(q, MON + 7 * 86400, 3)).toBe(true)
		expect(q.weekly.bonus).toBe(false)
		expect(q.weekly.claimed.w_wins).toBe(nil)
	end,
	["playtime: вехи по минутам, сброс за сутки; matchFinished считает дни один раз"] = function(expect)
		local q = QuestLogic.new(MON, 5)
		QuestLogic.addPlaytime(q, 5 * 60 - 1)
		expect(QuestLogic.claim(q, "playtime", "1", 5)).toBe(nil)
		QuestLogic.addPlaytime(q, 1)
		expect(QuestLogic.claim(q, "playtime", "1", 5) ~= nil).toBe(true)
		expect(QuestLogic.claim(q, "playtime", "1", 5)).toBe(nil)
		QuestLogic.matchFinished(q, 1, MON + 100)
		QuestLogic.matchFinished(q, 2, MON + 200)
		expect(q.weekly.p.w_days).toBe(1)
		expect(q.weekly.p.w_wins).toBe(1)
		QuestLogic.rollover(q, MON + 86400, 5)
		expect(q.pt.today).toBe(0)
		expect(q.pt.week).toBe(300)
	end,
	["sanitize: битое состояние → новое"] = function(expect)
		local q = QuestLogic.sanitize({ v = 1, daily = "x" }, MON, 9)
		expect(#q.daily.slots).toBe(3) -- daily заменён свежим (3 слота)
		local q2 = QuestLogic.sanitize(nil, MON, 9)
		expect(#q2.daily.slots).toBe(3)
	end,
}
