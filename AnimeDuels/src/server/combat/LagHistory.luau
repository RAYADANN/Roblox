--!strict
-- Кольцевая история позиций/взгляда одного персонажа для лаг-компенсации.
-- Чистый модуль: значения — Vector3 (или любой тип с :Lerp), без game API → тестируется Lune.

export type Sample = { t: number, pos: any, look: any }
export type History = { samples: { Sample }, length: number }

local LagHistory = {}

function LagHistory.new(length: number): History
	return { samples = {}, length = length }
end

function LagHistory.push(h: History, t: number, pos: any, look: any)
	table.insert(h.samples, { t = t, pos = pos, look = look })
	local cutoff = t - h.length
	-- выкидываем старое, но оставляем один сэмпл старше окна для интерполяции на краю
	while #h.samples > 2 and h.samples[2].t < cutoff do
		table.remove(h.samples, 1)
	end
end

function LagHistory.clear(h: History)
	table.clear(h.samples)
end

-- Позиция и взгляд на момент t (линейная интерполяция). Вне диапазона — крайний сэмпл.
function LagHistory.at(h: History, t: number): (any, any)
	local s = h.samples
	local n = #s
	if n == 0 then
		return nil, nil
	end
	if t >= s[n].t then
		return s[n].pos, s[n].look
	end
	if t <= s[1].t then
		return s[1].pos, s[1].look
	end
	-- бинарный поиск: s[lo].t <= t < s[hi].t
	local lo, hi = 1, n
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if s[mid].t <= t then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = s[lo], s[hi]
	local span = b.t - a.t
	local alpha = if span > 1e-6 then (t - a.t) / span else 0
	return a.pos:Lerp(b.pos, alpha), a.look:Lerp(b.look, alpha)
end

-- Откат: min(пинг, maxRewind), не меньше 0.
function LagHistory.rewindFor(ping: number, maxRewind: number): number
	return math.clamp(ping, 0, maxRewind)
end

return LagHistory
