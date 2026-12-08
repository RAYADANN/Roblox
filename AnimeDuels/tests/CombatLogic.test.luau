--!strict
local CombatLogic = require("../src/shared/combat/CombatLogic")
local EventData = require("../src/shared/combat/EventData")
local V = require("@lune/roblox").Vector3

local LOOK = V.new(0, 0, -1)

return {
	["isDeflect: пуля спереди в окне"] = function(expect)
		-- стрелок впереди (−Z), пуля летит к жертве по +Z
		expect(CombatLogic.isDeflect(LOOK, V.new(0, 0, 1), 0.1)).toBe(true)
	end,
	["isDeflect: вне окна 0.22"] = function(expect)
		expect(CombatLogic.isDeflect(LOOK, V.new(0, 0, 1), 0.23)).toBe(false)
		expect(CombatLogic.isDeflect(LOOK, V.new(0, 0, 1), -0.01)).toBe(false)
	end,
	["isDeflect: граница угла 75"] = function(expect)
		local a70 = math.rad(70)
		local a80 = math.rad(80)
		-- направление НА стрелка под углом от взгляда; пуля летит обратно
		local toShooter70 = V.new(math.sin(a70), 0, -math.cos(a70))
		local toShooter80 = V.new(math.sin(a80), 0, -math.cos(a80))
		expect(CombatLogic.isDeflect(LOOK, -toShooter70, 0.05)).toBe(true)
		expect(CombatLogic.isDeflect(LOOK, -toShooter80, 0.05)).toBe(false)
	end,
	["isDeflect: пуля в спину"] = function(expect)
		expect(CombatLogic.isDeflect(LOOK, V.new(0, 0, -1), 0.05)).toBe(false)
	end,
	["rayHit: точно в центр"] = function(expect)
		local a, b = CombatLogic.bodyCapsule(V.new(0, 3, -20), 2.6, 2)
		local hit, t = CombatLogic.rayHit(V.new(0, 3, 0), LOOK, 300, a, b, 1, 0.6)
		expect(hit).toBe(true)
		expect(t).toBeCloseTo(20, 0.01)
	end,
	["rayHit: прощение 0.6 stud"] = function(expect)
		local a, b = CombatLogic.bodyCapsule(V.new(1.5, 3, -20), 2.6, 2)
		-- ось тела в 1.5 stud сбоку: радиус 1 + 0.6 = 1.6 → попадание
		expect((CombatLogic.rayHit(V.new(0, 3, 0), LOOK, 300, a, b, 1, 0.6))).toBe(true)
		-- 1.7 stud → мимо
		local a2, b2 = CombatLogic.bodyCapsule(V.new(1.7, 3, -20), 2.6, 2)
		expect((CombatLogic.rayHit(V.new(0, 3, 0), LOOK, 300, a2, b2, 1, 0.6))).toBe(false)
	end,
	["rayHit: дальше дальности — мимо"] = function(expect)
		local a, b = CombatLogic.bodyCapsule(V.new(0, 3, -50), 2.6, 2)
		expect((CombatLogic.rayHit(V.new(0, 3, 0), LOOK, 40, a, b, 1, 0.6))).toBe(false)
	end,
	["throwStep: скорость и падение"] = function(expect)
		local pos, vel = V.new(0, 10, 0), CombatLogic.throwVelocity(LOOK, 140)
		for _ = 1, 60 do
			pos, vel = CombatLogic.throwStep(pos, vel, 1 / 60, 12)
		end
		-- за 1 с: 140 studs вперёд, падение g/2 = 6
		expect(pos.Z).toBeCloseTo(-140, 0.01)
		expect(pos.Y).toBeCloseTo(4, 0.01)
		expect(vel.Y).toBeCloseTo(-12, 0.01)
	end,
	["ricochet: летит к стрелку"] = function(expect)
		local origin, dir, dist = CombatLogic.ricochet(V.new(0, 0, 0), V.new(0, 0, 30), 2, 0, 0)
		expect(origin.Z).toBe(0)
		expect(dist).toBeCloseTo(30, 1e-4)
		expect(dir.Z).toBeCloseTo(1, 1e-4)
	end,
	["ricochet: разброс не больше 2°"] = function(expect)
		for i = 0, 10 do
			local _, dir = CombatLogic.ricochet(V.new(0, 0, 0), V.new(0, 0, 30), 2, 1, i / 10)
			expect(CombatLogic.angleDeg(dir, V.new(0, 0, 1)) <= 2.001).toBe(true)
		end
		local _, up = CombatLogic.ricochet(V.new(0, 0, 0), V.new(0, 30, 0), 2, 1, 0.3)
		expect(CombatLogic.angleDeg(up, V.new(0, 1, 0))).toBeCloseTo(2, 1e-3)
	end,
	["slashHits: дальность и конус 70"] = function(expect)
		local o = V.new(0, 0, 0)
		expect(CombatLogic.slashHits(o, LOOK, V.new(0, 0, -6), 7, 70)).toBe(true)
		expect(CombatLogic.slashHits(o, LOOK, V.new(0, 0, -8), 7, 70)).toBe(false)
		expect(CombatLogic.slashHits(o, LOOK, V.new(5, 0, -3), 7, 70)).toBe(false) -- ~59°
		expect(CombatLogic.slashHits(o, LOOK, V.new(0, 0, 1), 7, 70)).toBe(true) -- вплотную
	end,
	["тап/заряд/кулдаун"] = function(expect)
		expect(CombatLogic.isThrowHold(0.1, 0.2)).toBe(false)
		expect(CombatLogic.isThrowHold(0.25, 0.2)).toBe(true)
		expect(CombatLogic.chargeReady(0.34, 0.35)).toBe(false)
		expect(CombatLogic.chargeReady(0.35, 0.35)).toBe(true)
		expect(CombatLogic.ready(10, nil, 2)).toBe(true)
		expect(CombatLogic.ready(11.9, 10, 2)).toBe(false)
		expect(CombatLogic.cooldownFraction(11, 10, 2)).toBeCloseTo(0.5)
	end,
	["EventData: encode/decode"] = function(expect)
		local s = EventData.encode({ seq = 12, reason = "cooldown" })
		expect(s).toBe("reason=cooldown;seq=12")
		local d = EventData.decode(s)
		expect(d.seq).toBe("12")
		expect(EventData.decode("ShadowStep").value).toBe("ShadowStep")
	end,
}
