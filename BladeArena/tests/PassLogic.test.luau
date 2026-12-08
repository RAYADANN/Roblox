--!strict
-- Юнит-тест Battle Pass: тиры/XP, потолок, Claim (free/prem/locked/повтор), премиум задним числом, сезон, маски, SAVE %.
local PassLogic = require("../src/shared/pass/PassLogic")

local function cfg(): PassLogic.Cfg
	local track = {}
	for t = 1, 50 do
		track[t] = { free = { kind = "coins", amount = 50 }, prem = { kind = "coins", amount = 100 } }
	end
	return { Tiers = 50, XpPerTier = 1000, Track = track }
end

return {
	["tier: тир 1 сразу, тир 2 на 1000 XP, потолок 50"] = function(expect)
		local c = cfg()
		expect(PassLogic.tier(0, c)).toBe(1)
		expect(PassLogic.tier(999, c)).toBe(1)
		expect(PassLogic.tier(1000, c)).toBe(2)
		expect(PassLogic.tier(49000, c)).toBe(50)
		expect(PassLogic.tier(999999, c)).toBe(50)
		local into, f = PassLogic.progress(1446, c)
		expect(into).toBe(446)
		expect(f).toBeCloseTo(0.446)
		local _, full = PassLogic.progress(49000, c)
		expect(full).toBe(1)
	end,
	["addXp: потолок maxXp, новые тиры, мусор игнорируется"] = function(expect)
		local c = cfg()
		local s = PassLogic.sanitize(nil, c, 1)
		local added, up = PassLogic.addXp(s, 2500, c)
		expect(added).toBe(2500)
		expect(up).toBe(2)
		expect(PassLogic.addXp(s, -5, c)).toBe(0)
		expect(PassLogic.addXp(s, 0 / 0, c)).toBe(0)
		PassLogic.addXp(s, 10 ^ 9, c)
		expect(s.xp).toBe(49000)
		expect(PassLogic.addXp(s, 100, c)).toBe(0)
	end,
	["addTiers: +10 тиров сохраняет остаток XP"] = function(expect)
		local c = cfg()
		local s = PassLogic.sanitize({ season = 1, xp = 446 }, c, 1)
		PassLogic.addTiers(s, 10, c)
		expect(s.xp).toBe(10446)
		expect(PassLogic.tier(s.xp, c)).toBe(11)
	end,
	["claim: free открытого тира, повтор и закрытый тир — отказ"] = function(expect)
		local c = cfg()
		local s = PassLogic.sanitize(nil, c, 1)
		local r = PassLogic.claim(s, 1, "free", c)
		expect(r ~= nil).toBe(true)
		local r2, why2 = PassLogic.claim(s, 1, "free", c)
		expect(r2).toBe(nil)
		expect(why2).toBe("claimed")
		local r3, why3 = PassLogic.claim(s, 2, "free", c)
		expect(r3).toBe(nil)
		expect(why3).toBe("locked")
		local _, bad = PassLogic.claim(s, 0, "free", c)
		expect(bad).toBe("bad")
		local _, bad2 = PassLogic.claim(s, 1.5, "free", c)
		expect(bad2).toBe("bad")
		local _, bad3 = PassLogic.claim(s, 1, "gold", c)
		expect(bad3).toBe("bad")
	end,
	["claim prem: без пасса — pass; после покупки — задним числом все открытые"] = function(expect)
		local c = cfg()
		local s = PassLogic.sanitize({ season = 1, xp = 3500 }, c, 1) -- тир 4
		expect(PassLogic.countClaimable(s, c)).toBe(4)
		expect(PassLogic.earnedPrem(s, c)).toBe(4)
		local _, why = PassLogic.claim(s, 1, "prem", c)
		expect(why).toBe("pass")
		s.premium = true
		expect(PassLogic.countClaimable(s, c)).toBe(8)
		for t = 1, 4 do
			expect(PassLogic.claim(s, t, "prem", c) ~= nil).toBe(true)
		end
		local _, why5 = PassLogic.claim(s, 5, "prem", c)
		expect(why5).toBe("locked")
		expect(PassLogic.countClaimable(s, c)).toBe(4)
		expect(PassLogic.cell(s, 2, "prem", c)).toBe("claimed")
	end,
	["sanitize: новый сезон сбрасывает, битые маски чинятся"] = function(expect)
		local c = cfg()
		local old = { season = 1, xp = 20000, premium = true, free = "111", prem = "1x1" }
		local s = PassLogic.sanitize(old, c, 1)
		expect(#s.free).toBe(50)
		expect(PassLogic.isClaimed(s.free, 3)).toBe(true)
		expect(PassLogic.isClaimed(s.prem, 2)).toBe(false)
		expect(s.premium).toBe(true)
		local s2 = PassLogic.sanitize(old, c, 2)
		expect(s2.xp).toBe(0)
		expect(s2.premium).toBe(false)
		local s3 = PassLogic.sanitize({ season = 1, xp = -50 }, c, 1)
		expect(s3.xp).toBe(0)
	end,
	["savePct: 10 тиров за 199 при 29 за тир — 31%"] = function(expect)
		expect(PassLogic.savePct(199, 10, 29)).toBe(31)
	end,
}
