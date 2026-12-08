--!strict
-- Юнит-тест логики кейсов: пулы, шансы (статистика), pity, лента рулетки, дубликаты, Daily.
local CaseLogic = require("../src/shared/economy/CaseLogic")

local function shop(): any
	return { kind = "Shop" }
end
local CATALOG: any = {
	Knife = {
		{ id = "Kunai", rarity = "Common", default = true, source = shop() },
		{ id = "Tactical", rarity = "Common", source = shop() },
		{ id = "Dragon", rarity = "Mythic", event = true, source = { kind = "Unobtainable" } },
	},
	Skin = {
		{ id = "Kunai", rarity = "Common", default = true, knife = "Kunai", source = shop() },
		{ id = "Kunai@Mecha", rarity = "Rare", knife = "Kunai", source = shop() },
		{ id = "Kunai@Oni", rarity = "Epic", knife = "Kunai", source = shop() },
		{ id = "Tactical@Ripper", rarity = "Legendary", knife = "Tactical", source = shop() },
		{ id = "Dragon@Boo", rarity = "Epic", knife = "Dragon", source = shop() },
	},
	KillFx = {
		{ id = "Prism", rarity = "Mythic", source = shop() },
		{ id = "Void", rarity = "Mythic", event = true, source = { kind = "Unobtainable" } },
	},
}
local function knifeLookup(id: string): any
	for _, k in CATALOG.Knife do
		if k.id == id then
			return k
		end
	end
	return nil
end
local function pools(): any
	return CaseLogic.buildPools(CATALOG, { "Skin", "Knife", "KillFx" }, knifeLookup)
end

-- Детерминированный rng (LCG) для воспроизводимой статистики.
local function lcg(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local ROOKIE = { odds = { Common = 40, Rare = 40, Epic = 15, Legendary = 4.5, Mythic = 0.5 } }

return {
	["buildPools: без default, ивентов и скинов ивентовых ножей"] = function(expect)
		local p = pools()
		expect(#p.Common).toBe(1) -- Tactical
		expect(p.Common[1].id).toEqual("Tactical")
		expect(#p.Epic).toBe(1) -- Kunai@Oni, без Dragon@Boo
		expect(#p.Mythic).toBe(1) -- Prism, без Dragon/Void
		expect(p.Mythic[1].id).toEqual("Prism")
	end,
	["displayOdds: сумма 100, пустая редкость выпадает"] = function(expect)
		local p = pools()
		local o = CaseLogic.displayOdds({ odds = { Rare = 50, Epic = 30, Legendary = 10, Mythic = 10 } }, p)
		local sum = 0
		for _, v in o do
			sum += v
		end
		expect(sum).toBeCloseTo(100, 1e-9)
		p.Legendary = nil
		local o2 = CaseLogic.displayOdds({ odds = { Rare = 50, Epic = 30, Legendary = 10, Mythic = 10 } }, p)
		expect(o2.Legendary).toBe(nil)
		expect(o2.Rare).toBeCloseTo(50 / 90 * 100, 1e-9)
	end,
	["roll: частоты редкостей сходятся с шансами (200k бросков)"] = function(expect)
		local p = pools()
		local rng = lcg(12345)
		local counts: { [string]: number } = {}
		local N = 200000
		for _ = 1, N do
			local e = CaseLogic.roll(ROOKIE, p, rng, 0)
			assert(e, "roll nil")
			counts[e.rarity] = (counts[e.rarity] or 0) + 1
		end
		expect((counts.Common or 0) / N * 100).toBeCloseTo(40, 0.6)
		expect((counts.Rare or 0) / N * 100).toBeCloseTo(40, 0.6)
		expect((counts.Epic or 0) / N * 100).toBeCloseTo(15, 0.5)
		expect((counts.Legendary or 0) / N * 100).toBeCloseTo(4.5, 0.3)
		expect((counts.Mythic or 0) / N * 100).toBeCloseTo(0.5, 0.1)
	end,
	["roll: Mythic 0.5 / 5 / 10 % для трёх кейсов"] = function(expect)
		local p = pools()
		for _, case in { { odds = { Epic = 45, Legendary = 50, Mythic = 5 }, want = 5 }, { odds = { Epic = 30, Legendary = 60, Mythic = 10 }, want = 10 } } do
			local rng = lcg(777)
			local m, N = 0, 100000
			for _ = 1, N do
				local e = CaseLogic.roll(case :: any, p, rng, 0)
				if e and e.rarity == "Mythic" then
					m += 1
				end
			end
			expect(m / N * 100).toBeCloseTo(case.want, 0.4)
		end
	end,
	["pity: на after-м открытии гарантирована редкость"] = function(expect)
		local p = pools()
		local case = { odds = { Rare = 99, Mythic = 1 }, pity = { rarity = "Mythic", after = 5 } }
		local always0 = function()
			return 0
		end -- без pity всегда первая редкость (Rare)
		local count = 0
		for i = 1, 4 do
			local e
			e, count = CaseLogic.roll(case, p, always0, count)
			expect((e :: any).rarity).toEqual("Rare")
			expect(count).toBe(i)
		end
		local e5
		e5, count = CaseLogic.roll(case, p, always0, count)
		expect((e5 :: any).rarity).toEqual("Mythic")
		expect(count).toBe(0)
	end,
	["pity Legendary+: Mythic тоже сбрасывает счётчик, гарантия даёт Legendary или Mythic"] = function(expect)
		local p = pools()
		local case = { odds = { Rare = 90, Legendary = 5, Mythic = 5 }, pity = { rarity = "Legendary", after = 3 } }
		local always0 = function()
			return 0
		end
		local count = 0
		local e
		e, count = CaseLogic.roll(case, p, always0, count)
		expect((e :: any).rarity).toEqual("Rare")
		e, count = CaseLogic.roll(case, p, always0, count)
		expect(count).toBe(2)
		e, count = CaseLogic.roll(case, p, always0, count) -- 3-е открытие: гарантия
		expect(CaseLogic.Rank[(e :: any).rarity] >= CaseLogic.Rank.Legendary).toBe(true)
		expect(count).toBe(0)
		-- Mythic, выпавший сам, тоже Legendary+ → счётчик в ноль
		local almost1 = function()
			return 0.999
		end
		e, count = CaseLogic.roll(case, p, almost1, 2)
		expect((e :: any).rarity).toEqual("Mythic")
		expect(count).toBe(0)
	end,
	["pity: на N-м открытии подряд гарантирован Legendary+ (статистика, все кейсы конфига)"] = function(expect)
		local CasesConfig = require("../src/shared/config/CasesConfig")
		local p = pools()
		for _, c in CasesConfig.List do
			expect(c.pity ~= nil).toBe(true)
			expect((c.pity :: any).rarity).toEqual("Legendary")
			local after = (c.pity :: any).after
			local rng = lcg(31 + after)
			local count, streak, maxStreak = 0, 0, 0
			for _ = 1, 20000 do
				local e
				e, count = CaseLogic.roll(c :: any, p, rng, count)
				if CaseLogic.Rank[(e :: any).rarity] >= CaseLogic.Rank.Legendary then
					streak = 0
				else
					streak += 1
					maxStreak = math.max(maxStreak, streak)
				end
			end
			expect(maxStreak <= after - 1).toBe(true) -- больше after-1 открытий подряд без Legendary+ не бывает
		end
	end,
	["strip: длина и победитель на WinIndex"] = function(expect)
		local p = pools()
		local win = p.Mythic[1]
		local s = CaseLogic.strip(ROOKIE, p, win, lcg(9), 48, 40)
		expect(#s).toBe(48)
		expect(s[40].id).toEqual("Prism")
		for i = 1, 48 do
			expect(s[i] ~= nil).toBe(true)
		end
	end,
	["grantItem: новый → в owned, повтор → дубликат с монетами, скин открывает нож"] = function(expect)
		local l = { owned = { Knife = {}, Skin = {}, KillFx = {} } }
		local dup = { Legendary = 1500 }
		local e = { kind = "Skin", id = "Tactical@Ripper", rarity = "Legendary" }
		local free = function(id: string)
			return id == "Kunai"
		end
		local g1 = CaseLogic.grantItem(l :: any, e, dup, true, free)
		expect(g1.duplicate).toBe(false)
		expect(g1.knifeUnlocked).toEqual("Tactical")
		expect(l.owned.Knife.Tactical).toBe(true)
		local g2 = CaseLogic.grantItem(l :: any, e, dup, true, free)
		expect(g2.duplicate).toBe(true)
		expect(g2.coins).toBe(1500)
		local g3 = CaseLogic.grantItem(l :: any, { kind = "Skin", id = "Kunai@Oni", rarity = "Epic" }, dup, true, free)
		expect(g3.knifeUnlocked).toBe(nil) -- Kunai бесплатный
	end,
	["dailyDay: граница суток по UTC-часу"] = function(expect)
		local d1, next1 = CaseLogic.dailyDay(86400 * 10 + 3600, 0)
		expect(d1).toBe(10)
		expect(next1).toBe(86400 * 11)
		local d2 = CaseLogic.dailyDay(86400 * 10 + 3600, 2) -- 01:00, сброс в 02:00 — ещё прошлый день
		expect(d2).toBe(9)
	end,
	-- ui-vote 30.11: гарантия работает во ВСЕХ кейсах CasesConfig (rng = 0 всегда даёт самую частую редкость)
	["pity: каждый кейс CasesConfig — на after-м открытии Legendary+, до него — нет"] = function(expect)
		local CasesConfig = require("../src/shared/config/CasesConfig")
		local pools = {}
		for _, r in CaseLogic.Rarities do
			pools[r] = { { kind = "Skin", id = r .. "1", rarity = r } }
		end
		local zero = function()
			return 0
		end
		for _, c in CasesConfig.List do
			expect(c.pity ~= nil).toBeTruthy()
			local count = 0
			for k = 1, c.pity.after do
				local entry, nextCount = CaseLogic.roll(c :: any, pools, zero, count)
				local hit = CaseLogic.Rank[entry.rarity] >= CaseLogic.Rank[c.pity.rarity]
				expect(hit).toBe(k == c.pity.after)
				count = nextCount
			end
			expect(count).toEqual(0)
		end
	end,
	["displayOdds: сумма 100 во всех кейсах"] = function(expect)
		local CasesConfig = require("../src/shared/config/CasesConfig")
		local pools = {}
		for _, r in CaseLogic.Rarities do
			pools[r] = { { kind = "Skin", id = r .. "1", rarity = r } }
		end
		for _, c in CasesConfig.List do
			local sum = 0
			for _, p in CaseLogic.displayOdds(c :: any, pools) do
				sum += p
			end
			expect(sum).toBeCloseTo(100, 1e-6)
		end
	end,
}
