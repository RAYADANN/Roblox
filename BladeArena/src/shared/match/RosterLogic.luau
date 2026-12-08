--!strict
-- Состав матча: ровно `capacity` мест (GDD §14.6: всегда 8). Место занимает бот или игрок.
-- Зашёл игрок — вытесняет бота; вышел — на его место приходит новый бот. Pure, тест: tests/RosterLogic.test.luau.

export type Occupant = "bot" | "player"

export type Slot = {
	occupant: Occupant,
	botId: number?, -- у бота
	playerId: number?, -- у игрока (UserId)
}

export type Roster = {
	capacity: number,
	slots: { Slot },
	nextBotId: number,
	overflow: { number }, -- игроки сверх мест (MaxPlayers > capacity): играют без слота
}

local RosterLogic = {}

function RosterLogic.new(capacity: number): Roster
	assert(capacity >= 1, "RosterLogic: capacity must be >= 1")
	local slots = table.create(capacity)
	for i = 1, capacity do
		slots[i] = { occupant = "bot", botId = i, playerId = nil } :: Slot
	end
	return { capacity = capacity, slots = slots, nextBotId = capacity + 1, overflow = {} }
end

function RosterLogic.findPlayer(r: Roster, playerId: number): number?
	for i, slot in r.slots do
		if slot.occupant == "player" and slot.playerId == playerId then
			return i
		end
	end
	return nil
end

function RosterLogic.findBot(r: Roster, botId: number): number?
	for i, slot in r.slots do
		if slot.occupant == "bot" and slot.botId == botId then
			return i
		end
	end
	return nil
end

function RosterLogic.count(r: Roster, occupant: Occupant): number
	local n = 0
	for _, slot in r.slots do
		if slot.occupant == occupant then
			n += 1
		end
	end
	return n
end

function RosterLogic.botIds(r: Roster): { number }
	local out: { number } = {}
	for _, slot in r.slots do
		if slot.occupant == "bot" and slot.botId then
			table.insert(out, slot.botId)
		end
	end
	return out
end

--[[ Игрок занимает место бота. cost(botId) — «цена» вытеснения (меньше — охотнее: мёртвый бот,
	бот с малым счётом); nil — первый по порядку. Возвращает (slotIndex, вытесненный botId).
	Повторный вход — (тот же слот, nil). Мест нет — (nil, nil), игрок уходит в overflow. ]]
function RosterLogic.addPlayer(r: Roster, playerId: number, cost: ((botId: number) -> number)?): (number?, number?)
	local existing = RosterLogic.findPlayer(r, playerId)
	if existing then
		return existing, nil
	end
	local bestIndex: number? = nil
	local bestCost = math.huge
	for i, slot in r.slots do
		if slot.occupant == "bot" and slot.botId then
			local c = if cost then cost(slot.botId) else i
			if c < bestCost then
				bestCost = c
				bestIndex = i
			end
		end
	end
	if not bestIndex then
		if not table.find(r.overflow, playerId) then
			table.insert(r.overflow, playerId)
		end
		return nil, nil
	end
	local slot = r.slots[bestIndex]
	local replaced = slot.botId
	slot.occupant = "player"
	slot.playerId = playerId
	slot.botId = nil
	return bestIndex, replaced
end

--[[ Игрок вышел. Если в overflow кто-то ждёт — он получает место (вернётся как (slot, nil, waitingId)).
	Иначе место получает новый бот: (slot, newBotId, nil). Не было в составе — (nil, nil, nil). ]]
function RosterLogic.removePlayer(r: Roster, playerId: number): (number?, number?, number?)
	local waitIndex = table.find(r.overflow, playerId)
	if waitIndex then
		table.remove(r.overflow, waitIndex)
		return nil, nil, nil
	end
	local index = RosterLogic.findPlayer(r, playerId)
	if not index then
		return nil, nil, nil
	end
	local slot = r.slots[index]
	if #r.overflow > 0 then
		local waiting = table.remove(r.overflow, 1) :: number
		slot.playerId = waiting
		return index, nil, waiting
	end
	local botId = r.nextBotId
	r.nextBotId += 1
	slot.occupant = "bot"
	slot.botId = botId
	slot.playerId = nil
	return index, botId, nil
end

return RosterLogic
