--!strict
local ParkourMath = require("../src/shared/movement/ParkourMath")

local RULES = { vaultMin = 1.1, vaultMax = 4.2, vaultMaxDepth = 4.5, climbMax = 9.5 }

return {
	["approach: не перескакивает цель"] = function(expect)
		expect(ParkourMath.approach(0, 10, 4)).toBe(4)
		expect(ParkourMath.approach(9, 10, 4)).toBe(10)
		expect(ParkourMath.approach(10, 0, 3)).toBe(7)
	end,

	["jumpVelocity: v² = 2gh"] = function(expect)
		local v = ParkourMath.jumpVelocity(7.5, 196.2)
		expect(v * v).toBeCloseTo(2 * 196.2 * 7.5, 1e-6)
		expect(ParkourMath.jumpVelocity(-1, 196.2)).toBe(0)
	end,

	["slideSpeed: трение тормозит, склон вниз разгоняет, потолок"] = function(expect)
		expect(ParkourMath.slideSpeed(30, 1, 15, 0, 1, 196.2, 44)).toBeCloseTo(15, 1e-6)
		expect(ParkourMath.slideSpeed(30, 0.1, 15, 0.3, 1, 196.2, 44) > 30).toBeTruthy()
		expect(ParkourMath.slideSpeed(43, 1, 15, 0.5, 1, 196.2, 44)).toBe(44)
		expect(ParkourMath.slideSpeed(1, 1, 15, 0, 1, 196.2, 44)).toBe(0)
	end,

	["slideEntrySpeed: буст только когда готов"] = function(expect)
		expect(ParkourMath.slideEntrySpeed(22, 9, true, 44)).toBe(31)
		expect(ParkourMath.slideEntrySpeed(22, 9, false, 44)).toBe(22)
		expect(ParkourMath.slideEntrySpeed(40, 9, true, 44)).toBe(44)
	end,

	["approachAngleDeg: вдоль стены 0, в лоб 90"] = function(expect)
		expect(ParkourMath.approachAngleDeg(0)).toBeCloseTo(0, 1e-6)
		expect(ParkourMath.approachAngleDeg(1)).toBeCloseTo(90, 1e-6)
		expect(ParkourMath.approachAngleDeg(0.5)).toBeCloseTo(30, 1e-6)
	end,

	["classifyObstacle: ступенька / перелаз / подъём / слишком высоко"] = function(expect)
		expect(ParkourMath.classifyObstacle(0.8, 2, RULES)).toBe("None")
		expect(ParkourMath.classifyObstacle(3, 2, RULES)).toBe("Vault")
		expect(ParkourMath.classifyObstacle(3, math.huge, RULES)).toBe("Climb")
		expect(ParkourMath.classifyObstacle(7, 1, RULES)).toBe("Climb")
		expect(ParkourMath.classifyObstacle(12, 1, RULES)).toBe("None")
	end,

	["classifyObstacle: низкий широкий уступ ниже climbMin — не подъём"] = function(expect)
		local rules = { vaultMin = 1.1, vaultMax = 4.2, vaultMaxDepth = 4.5, climbMax = 9.5, climbMin = 3 }
		expect(ParkourMath.classifyObstacle(2, math.huge, rules)).toBe("None")
		expect(ParkourMath.classifyObstacle(3.5, math.huge, rules)).toBe("Climb")
		expect(ParkourMath.classifyObstacle(2, 2, rules)).toBe("Vault")
	end,

	["controlForApex: вершина кривой проходит через apex"] = function(expect)
		local c = ParkourMath.controlForApex(0, 5, 2)
		expect(ParkourMath.bezier(0, c, 2, 0.5)).toBeCloseTo(5, 1e-6)
		expect(ParkourMath.bezier(0, c, 2, 0)).toBe(0)
		expect(ParkourMath.bezier(0, c, 2, 1)).toBe(2)
	end,

	["easing: границы 0 и 1"] = function(expect)
		expect(ParkourMath.easeInOutSine(0)).toBeCloseTo(0, 1e-9)
		expect(ParkourMath.easeInOutSine(1)).toBeCloseTo(1, 1e-9)
		expect(ParkourMath.easeOutCubic(1)).toBeCloseTo(1, 1e-9)
		expect(ParkourMath.easeOutQuad(0)).toBeCloseTo(0, 1e-9)
	end,

	["within и quantize"] = function(expect)
		expect(ParkourMath.within(1.05, 1, 0.1)).toBeTruthy()
		expect(ParkourMath.within(1.2, 1, 0.1)).toBeFalsy()
		expect(ParkourMath.quantize(21.74, 0.5)).toBeCloseTo(21.5, 1e-9)
		expect(ParkourMath.quantize(21.76, 0.5)).toBeCloseTo(22, 1e-9)
	end,

	["scaledDuration: не меньше минимума"] = function(expect)
		expect(ParkourMath.scaledDuration(0.48, 0.22, 0.1)).toBe(0.22)
		expect(ParkourMath.scaledDuration(0.48, 0.22, 1)).toBeCloseTo(0.48, 1e-9)
	end,
}
