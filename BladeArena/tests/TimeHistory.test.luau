--!strict
local TimeHistory = require("../src/shared/combat/TimeHistory")

return {
	["bracket: пустая история → nil"] = function(expect)
		local h = TimeHistory.new(4)
		local a = TimeHistory.bracket(h, 1)
		expect(a).toEqual(nil)
	end,
	["bracket: интерполяция между записями"] = function(expect)
		local h = TimeHistory.new(4)
		local s1 = TimeHistory.push(h, 1.0)
		local s2 = TimeHistory.push(h, 2.0)
		local a, b, alpha = TimeHistory.bracket(h, 1.25)
		expect(a).toEqual(s1)
		expect(b).toEqual(s2)
		expect(alpha).toBeCloseTo(0.25)
	end,
	["bracket: будущее зажимается к новейшей"] = function(expect)
		local h = TimeHistory.new(4)
		TimeHistory.push(h, 1.0)
		local s2 = TimeHistory.push(h, 2.0)
		local a, b, alpha = TimeHistory.bracket(h, 5)
		expect(a).toEqual(s2)
		expect(b).toEqual(s2)
		expect(alpha).toEqual(0)
	end,
	["кольцо: старые записи вытесняются, старше старой — край"] = function(expect)
		local h = TimeHistory.new(3)
		for i = 1, 5 do
			TimeHistory.push(h, i)
		end
		expect(TimeHistory.oldest(h)).toEqual(3)
		expect(TimeHistory.newest(h)).toEqual(5)
		local a, b = TimeHistory.bracket(h, 0)
		expect(h.times[a :: number]).toEqual(3)
		expect(a).toEqual(b)
	end,
	["кольцо: интерполяция через границу массива"] = function(expect)
		local h = TimeHistory.new(3)
		for i = 1, 4 do
			TimeHistory.push(h, i)
		end
		local a, b, alpha = TimeHistory.bracket(h, 3.5)
		expect(h.times[a :: number]).toEqual(3)
		expect(h.times[b :: number]).toEqual(4)
		expect(alpha).toBeCloseTo(0.5)
	end,
}
