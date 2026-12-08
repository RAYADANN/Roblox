--!strict
-- Голосование за карту (GDD §5.2: ~15 с, 3 варианта). Pure, тест: tests/VoteLogic.test.luau.
-- Вариантов столько, сколько есть карт (до count): с одной картой — один вариант, механизм тот же.

export type State = {
	options: { string }, -- id карт
	votes: { [string]: number }, -- голосующий (ключ участника) → индекс варианта
	order: { [string]: number }, -- ui-vote: порядок голоса (для мест аватарок на карточке; смена карты = новый номер)
	seq: number,
	locked: boolean, -- ui-vote: итог объявлен — голоса больше не принимаются
}

export type Voter = { voter: string, option: number }

local VoteLogic = {}

local function shuffle(list: { string }, random: () -> number)
	for i = #list, 2, -1 do
		local j = math.clamp(math.floor(random() * i) + 1, 1, i)
		list[i], list[j] = list[j], list[i]
	end
end

-- Варианты: без текущей карты, если без неё хватает на count; иначе она тоже участвует.
function VoteLogic.chooseOptions(mapIds: { string }, current: string?, count: number, random: () -> number): { string }
	local others: { string } = {}
	for _, id in mapIds do
		if id ~= current and not table.find(others, id) then
			table.insert(others, id)
		end
	end
	shuffle(others, random)
	local out: { string } = {}
	for i = 1, math.min(count, #others) do
		table.insert(out, others[i])
	end
	if #out < count and current and table.find(mapIds, current) then
		table.insert(out, current)
	end
	return out
end

function VoteLogic.new(options: { string }): State
	return { options = options, votes = {}, order = {}, seq = 0, locked = false }
end

-- Голос можно менять до конца голосования. Возвращает false на неверный индекс.
function VoteLogic.cast(s: State, voter: string, option: number): boolean
	if s.locked or option ~= math.floor(option) or option < 1 or option > #s.options then
		return false
	end
	if s.votes[voter] ~= option then
		s.seq += 1
		s.order[voter] = s.seq
	end
	s.votes[voter] = option
	return true
end

function VoteLogic.removeVoter(s: State, voter: string)
	s.votes[voter] = nil
	s.order[voter] = nil
end

-- ui-vote: все голоса в порядке подачи (первый проголосовавший — первым).
function VoteLogic.voters(s: State): { Voter }
	local out: { Voter } = {}
	for voter, option in s.votes do
		table.insert(out, { voter = voter, option = option })
	end
	table.sort(out, function(a: Voter, b: Voter): boolean
		return (s.order[a.voter] or 0) < (s.order[b.voter] or 0)
	end)
	return out
end

-- ui-vote: объявить итог (дальше голоса не меняются).
function VoteLogic.lock(s: State)
	s.locked = true
end

function VoteLogic.counts(s: State): { number }
	local out = table.create(#s.options, 0)
	for _, option in s.votes do
		out[option] += 1
	end
	return out
end

-- Индекс победителя: больше голосов; ничья (и «никто не голосовал») — случайно среди лидеров. nil — вариантов нет.
function VoteLogic.winner(s: State, random: () -> number): number?
	if #s.options == 0 then
		return nil
	end
	local counts = VoteLogic.counts(s)
	local best = -1
	local tied: { number } = {}
	for i, c in counts do
		if c > best then
			best = c
			tied = { i }
		elseif c == best then
			table.insert(tied, i)
		end
	end
	local k = math.clamp(math.floor(random() * #tied) + 1, 1, #tied)
	return tied[k]
end

return VoteLogic
