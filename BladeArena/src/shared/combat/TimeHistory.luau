--!strict
-- Кольцевой буфер моментов времени для лаг-компенсации. Хранит только время;
-- значения (CFrame частей) лежат у вызывающего в параллельных массивах по номеру слота,
-- поэтому запись в историю не аллоцирует таблиц каждый кадр. Pure, тест: tests/TimeHistory.test.luau.

export type History = {
	times: { number },
	capacity: number,
	head: number, -- слот последней записи (1..capacity), 0 — пусто
	count: number,
}

local TimeHistory = {}

function TimeHistory.new(capacity: number): History
	assert(capacity >= 2, "TimeHistory: capacity must be >= 2")
	return {
		times = table.create(capacity, 0),
		capacity = capacity,
		head = 0,
		count = 0,
	}
end

-- Возвращает слот, куда писать значения момента t. Время должно расти.
function TimeHistory.push(h: History, t: number): number
	local slot = h.head % h.capacity + 1
	h.head = slot
	h.times[slot] = t
	if h.count < h.capacity then
		h.count += 1
	end
	return slot
end

-- Слот, отстоящий на `back` записей от последней (0 = последняя).
local function slotAt(h: History, back: number): number
	return (h.head - 1 - back) % h.capacity + 1
end

function TimeHistory.newest(h: History): number?
	if h.count == 0 then
		return nil
	end
	return h.times[h.head]
end

function TimeHistory.oldest(h: History): number?
	if h.count == 0 then
		return nil
	end
	return h.times[slotAt(h, h.count - 1)]
end

-- Ищет пару слотов вокруг t и долю alpha между ними (0 → slotA, 1 → slotB).
-- t вне истории зажимается к краю. nil — история пуста.
function TimeHistory.bracket(h: History, t: number): (number?, number?, number)
	if h.count == 0 then
		return nil, nil, 0
	end
	local newest = h.head
	if t >= h.times[newest] or h.count == 1 then
		return newest, newest, 0
	end
	-- Идём от новых к старым: при перемотке на ≤0.4 с это несколько шагов.
	local later = newest
	for back = 1, h.count - 1 do
		local slot = slotAt(h, back)
		local ts = h.times[slot]
		if ts <= t then
			local tl = h.times[later]
			local span = tl - ts
			local alpha = if span > 1e-9 then (t - ts) / span else 0
			return slot, later, alpha
		end
		later = slot
	end
	return later, later, 0 -- t старше самой старой записи
end

function TimeHistory.clear(h: History)
	h.head = 0
	h.count = 0
end

return TimeHistory
