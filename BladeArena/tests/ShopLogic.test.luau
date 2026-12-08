--!strict
-- Юнит-тест логики магазина: ротация Limited (детерминизм, смена эпохи, без повторов), Featured, выдача, VIP.
local ShopLogic = require("../src/shared/economy/ShopLogic")
local CaseLogic = require("../src/shared/economy/CaseLogic")

local function pool(n: number): { any }
	local out = {}
	for i = 1, n do
		table.insert(out, { kind = "Skin", id = string.format("K@S%02d", i), rarity = "Legendary" })
	end
	return out
end

return {
	["prng: одинаковый сид — одинаковая последовательность, значения в [0,1)"] = function(expect)
		local a, b = ShopLogic.prng(42), ShopLogic.prng(42)
		for _ = 1, 1000 do
			local x = a()
			expect(x).toBe(b())
			expect(x >= 0 and x < 1).toBe(true)
		end
	end,
	["limitedEpoch: эпоха и конец по периоду"] = function(expect)
		local e, ends = ShopLogic.limitedEpoch(1_800_000_123, 600)
		expect(e).toBe(3_000_000)
		expect(ends).toBe(1_800_000_600)
	end,
	["limitedItems: детерминизм (как на разных серверах) и без повторов"] = function(expect)
		local p = pool(20)
		for epoch = 1000, 1100 do
			local a = ShopLogic.limitedItems(epoch, p, 3, 7331)
			local b = ShopLogic.limitedItems(epoch, p, 3, 7331)
			expect(#a).toBe(3)
			for i = 1, 3 do
				expect(a[i].id).toEqual(b[i].id)
			end
			expect(a[1].id ~= a[2].id and a[2].id ~= a[3].id and a[1].id ~= a[3].id).toBe(true)
		end
	end,
	["limitedItems: ротация меняется между эпохами и покрывает пул"] = function(expect)
		local p = pool(20)
		local changed, seen = 0, {}
		local prev = ShopLogic.limitedItems(0, p, 3, 7331)
		for epoch = 1, 300 do
			local cur = ShopLogic.limitedItems(epoch, p, 3, 7331)
			if cur[1].id ~= prev[1].id or cur[2].id ~= prev[2].id or cur[3].id ~= prev[3].id then
				changed += 1
			end
			for _, e in cur do
				seen[e.id] = true
			end
			prev = cur
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		expect(changed >= 290).toBe(true)
		expect(n).toBe(20)
	end,
	["limitedItems: пул меньше count — сколько есть"] = function(expect)
		expect(#ShopLogic.limitedItems(5, pool(2), 3, 1)).toBe(2)
	end,
	["parseOffer"] = function(expect)
		local k, id = ShopLogic.parseOffer("limited:Kunai@Grave")
		expect(k).toEqual("limited")
		expect(id).toEqual("Kunai@Grave")
		expect((ShopLogic.parseOffer("junk"))).toBe(nil)
	end,
	["gemPackAmount: VIP +10% вниз"] = function(expect)
		expect(ShopLogic.gemPackAmount(130, false, 0.1)).toBe(130)
		expect(ShopLogic.gemPackAmount(130, true, 0.1)).toBe(143)
		expect(ShopLogic.gemPackAmount(25, true, 0.1)).toBe(27)
	end,
	["featured: пропускает недоступные, не больше count"] = function(expect)
		local f = ShopLogic.featured({ "a", "b", "c", "d", "e" }, function(o)
			return o ~= "b"
		end, 3)
		expect(#f).toBe(3)
		expect(f[2]).toEqual("c")
	end,
	["grant: валюта, кейсы, предметы, дубликат → монеты"] = function(expect)
		local data: any = { coins = 100, gems = 0, cases = { owned = { Nebula = 1 } }, loadout = { owned = { Knife = {}, Skin = { ["Kunai@Grave"] = true }, KillFx = {} } } }
		local s = ShopLogic.grant(data, {
			items = { { kind = "Skin", id = "Kunai@Grave" }, { kind = "Skin", id = "Fang@Rift" } },
			coins = 1000,
			gems = 50,
			cases = { Nebula = 3 },
		}, {
			rarityOf = function(_k, id)
				return if id == "Kunai@Grave" then "Legendary" else "Epic"
			end,
			dupCoins = { Legendary = 1500, Epic = 800 },
			grantKnife = true,
			grantItem = CaseLogic.grantItem,
		})
		expect(data.coins).toBe(100 + 1000 + 1500)
		expect(data.gems).toBe(50)
		expect(data.cases.owned.Nebula).toBe(4)
		expect(data.loadout.owned.Skin["Fang@Rift"]).toBe(true)
		expect(data.loadout.owned.Knife.Fang).toBe(true)
		expect(s.items[1].duplicate).toBe(true)
		expect(s.items[2].duplicate).toBe(false)
	end,
	["ownsAll: набор целиком куплен"] = function(expect)
		local owned = { a = true }
		local function isOwned(_k, id)
			return owned[id] == true
		end
		local c = { items = { { kind = "Skin", id = "a" }, { kind = "Skin", id = "b" } } }
		expect(ShopLogic.ownsAll(c, isOwned)).toBe(false)
		owned.b = true
		expect(ShopLogic.ownsAll(c, isOwned)).toBe(true)
		expect(ShopLogic.ownsAll({ coins = 5 }, isOwned)).toBe(false)
	end,
}
