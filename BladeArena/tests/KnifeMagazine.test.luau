--!strict
local KnifeMagazine = require("../src/shared/combat/KnifeMagazine")

local P = { capacity = 8, throwInterval = 0.22, reloadTime = 1.5 }

return {
	["new: полная обойма, первая рука правая"] = function(expect)
		local s = KnifeMagazine.new(8)
		expect(s.knives).toEqual(8)
		expect(s.reloading).toBeFalsy()
		expect(s.nextHand).toEqual(0)
	end,
	["consume: руки чередуются, нож тратится"] = function(expect)
		local s = KnifeMagazine.new(8)
		expect(KnifeMagazine.consume(s, 0)).toEqual(0)
		expect(KnifeMagazine.consume(s, 0.3)).toEqual(1)
		expect(KnifeMagazine.consume(s, 0.6)).toEqual(0)
		expect(s.knives).toEqual(5)
	end,
	["canThrow: темп 0.22 c"] = function(expect)
		local s = KnifeMagazine.new(8)
		KnifeMagazine.consume(s, 1)
		local ok, reason = KnifeMagazine.canThrow(s, 1.1, P)
		expect(ok).toBeFalsy()
		expect(reason).toEqual("cadence")
		expect((KnifeMagazine.canThrow(s, 1.22, P))).toBeTruthy()
	end,
	["canThrow: допуск сервера пропускает джиттер"] = function(expect)
		local s = KnifeMagazine.new(8)
		KnifeMagazine.consume(s, 1)
		expect((KnifeMagazine.canThrow(s, 1.17, P, 0.7))).toBeTruthy()
		expect((KnifeMagazine.canThrow(s, 1.1, P, 0.7))).toBeFalsy()
	end,
	["пусто → empty, перезарядка 1.5 c не прерывается и восполняет 8"] = function(expect)
		local s = KnifeMagazine.new(1)
		KnifeMagazine.consume(s, 0)
		local _, reason = KnifeMagazine.canThrow(s, 1, P)
		expect(reason).toEqual("empty")
		expect(KnifeMagazine.startReload(s, 1, P)).toBeTruthy()
		expect(KnifeMagazine.startReload(s, 1.2, P)).toBeFalsy()
		local _, r2 = KnifeMagazine.canThrow(s, 2, P)
		expect(r2).toEqual("reloading")
		expect(KnifeMagazine.update(s, 2.4, P)).toBeFalsy()
		expect(KnifeMagazine.update(s, 2.5, P)).toBeTruthy()
		expect(s.knives).toEqual(8)
		expect(s.nextHand).toEqual(0)
	end,
	["startReload: полная обойма — не нужна"] = function(expect)
		local s = KnifeMagazine.new(8)
		expect(KnifeMagazine.startReload(s, 0, P)).toBeFalsy()
	end,
	["finishReloadIfWithin: окно допуска"] = function(expect)
		local s = KnifeMagazine.new(8)
		KnifeMagazine.consume(s, 0)
		KnifeMagazine.startReload(s, 0, P)
		expect(KnifeMagazine.finishReloadIfWithin(s, 1.2, P, 0.12)).toBeFalsy()
		expect(KnifeMagazine.finishReloadIfWithin(s, 1.4, P, 0.12)).toBeTruthy()
		expect(s.knives).toEqual(8)
	end,
	["timeUntilReady"] = function(expect)
		local s = KnifeMagazine.new(8)
		expect(KnifeMagazine.timeUntilReady(s, 0, P)).toEqual(0)
		KnifeMagazine.consume(s, 0)
		expect(KnifeMagazine.timeUntilReady(s, 0.1, P)).toBeCloseTo(0.12)
	end,
}
