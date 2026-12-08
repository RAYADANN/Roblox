--!strict
-- Лаг-компенсация: история 1 с / 20 Гц, интерполяция, откат = min(пинг, 0.12).
local Vector3 = (require("@lune/roblox") :: any).Vector3
local LagHistory = require("../src/server/combat/LagHistory")

local function filled()
	local h = LagHistory.new(1)
	-- бежит по X со скоростью 20 studs/s, сэмплы 20 Гц на 2 с
	for i = 0, 40 do
		local t = i / 20
		LagHistory.push(h, t, Vector3.new(t * 20, 0, 0), Vector3.new(0, 0, -1))
	end
	return h
end

return {
	["хранит только ~1 с истории"] = function(expect)
		local h = filled()
		expect(h.samples[1].t >= 0.9).toBeTruthy()
		expect(#h.samples <= 22).toBeTruthy()
	end,
	["интерполяция между сэмплами"] = function(expect)
		local pos = LagHistory.at(filled(), 1.925)
		expect(pos.X).toBeCloseTo(38.5, 1e-6)
	end,
	["откат на 120 мс от t=2.0 → X = 37.6"] = function(expect)
		local rewind = LagHistory.rewindFor(0.3, 0.12)
		local pos = LagHistory.at(filled(), 2.0 - rewind)
		expect(rewind).toBeCloseTo(0.12, 1e-9)
		expect(pos.X).toBeCloseTo(37.6, 1e-4)
	end,
	["откат: пинг 50 мс → 0.05; отрицательный → 0"] = function(expect)
		expect(LagHistory.rewindFor(0.05, 0.12)).toBeCloseTo(0.05, 1e-9)
		expect(LagHistory.rewindFor(-1, 0.12)).toBe(0)
	end,
	["вне диапазона → крайние сэмплы"] = function(expect)
		local h = filled()
		expect(LagHistory.at(h, 5).X).toBeCloseTo(40, 1e-6)
		expect(LagHistory.at(h, -5).X).toBeCloseTo(h.samples[1].pos.X, 1e-6)
	end,
	["пустая история → nil"] = function(expect)
		expect(LagHistory.at(LagHistory.new(1), 0)).toBe(nil)
	end,
}
