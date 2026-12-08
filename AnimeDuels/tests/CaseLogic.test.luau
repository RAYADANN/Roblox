--!strict
-- Кейсы: шансы видимы и суммируются в 1, ролл попадает в правильную редкость.
local CaseLogic = require("../src/shared/data/CaseLogic")

local CASE = {
	tiers = {
		{ rarity = "Rare", weight = 65, items = { "A1", "A2" } },
		{ rarity = "Epic", weight = 27, items = { "B1", "B2" } },
		{ rarity = "Legendary", weight = 8, items = { "C1", "C2" } },
	},
}

return {
	["itemChances: сумма = 1"] = function(expect)
		local sum = 0
		for _, c in CaseLogic.itemChances(CASE) do
			sum += c
		end
		expect(sum).toBeCloseTo(1, 1e-9)
	end,
	["itemChances: Legendary предмет = 4%"] = function(expect)
		expect(CaseLogic.itemChances(CASE).C1).toBeCloseTo(0.04, 1e-9)
	end,
	["roll: 0 → первый Rare"] = function(expect)
		local id, rarity = CaseLogic.roll(CASE, 0)
		expect(id).toBe("A1")
		expect(rarity).toBe("Rare")
	end,
	["roll: 0.999 → последний Legendary"] = function(expect)
		local id, rarity = CaseLogic.roll(CASE, 0.999)
		expect(id).toBe("C2")
		expect(rarity).toBe("Legendary")
	end,
	["roll: граница 0.65 → Epic"] = function(expect)
		local _, rarity = CaseLogic.roll(CASE, 0.65)
		expect(rarity).toBe("Epic")
	end,
	["roll: распределение 100k ≈ весам"] = function(expect)
		local counts = { Rare = 0, Epic = 0, Legendary = 0 }
		local n = 100000
		for i = 1, n do
			local _, r = CaseLogic.roll(CASE, (i - 0.5) / n)
			counts[r :: string] += 1
		end
		expect(counts.Legendary / n).toBeCloseTo(0.08, 0.001)
		expect(counts.Epic / n).toBeCloseTo(0.27, 0.001)
	end,
	["roll: пустой кейс → nil"] = function(expect)
		expect(CaseLogic.roll({ tiers = {} }, 0.5)).toBe(nil)
	end,
}
