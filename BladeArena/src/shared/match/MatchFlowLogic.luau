--!strict
-- Фазы матча FFA (GDD §5.2): Playing (таймер) → Results (итоги) → Voting (карта) → Playing (новый матч).
-- Конечный автомат без флагов. Время — общие часы (workspace:GetServerTimeNow()). Pure, тест: tests/MatchFlowLogic.test.luau.

export type Phase = "Playing" | "Results" | "Voting"

export type Params = {
	matchDuration: number,
	resultsDuration: number,
	voteDuration: number,
}

export type State = {
	phase: Phase,
	phaseStartedAt: number,
	phaseEndsAt: number,
	matchNumber: number,
}

local MatchFlowLogic = {}

local function durationOf(phase: Phase, p: Params): number
	if phase == "Playing" then
		return p.matchDuration
	elseif phase == "Results" then
		return p.resultsDuration
	end
	return p.voteDuration
end

local function nextPhase(phase: Phase): Phase
	if phase == "Playing" then
		return "Results"
	elseif phase == "Results" then
		return "Voting"
	end
	return "Playing"
end

local function enter(s: State, phase: Phase, startAt: number, p: Params)
	s.phase = phase
	s.phaseStartedAt = startAt
	s.phaseEndsAt = startAt + durationOf(phase, p)
	if phase == "Playing" then
		s.matchNumber += 1
	end
end

function MatchFlowLogic.new(now: number, p: Params): State
	local s: State = { phase = "Playing", phaseStartedAt = now, phaseEndsAt = now, matchNumber = 0 }
	enter(s, "Playing", now, p)
	return s
end

function MatchFlowLogic.remaining(s: State, now: number): number
	return math.max(0, s.phaseEndsAt - now)
end

--[[ Один переход за вызов (каждый переход — свои побочные эффекты у сервера).
	Новая фаза отсчитывается от момента конца старой, а не от now: подвисание сервера не удлиняет матч.
	Если сервер «проспал» больше фазы — следующая начинается с now. Возвращает новую фазу или nil. ]]
function MatchFlowLogic.step(s: State, now: number, p: Params): Phase?
	if now < s.phaseEndsAt then
		return nil
	end
	local startAt = s.phaseEndsAt
	local phase = nextPhase(s.phase)
	if now - startAt >= durationOf(phase, p) then
		startAt = now
	end
	enter(s, phase, startAt, p)
	return phase
end

-- Досрочный конец матча (лимит убийств). Только из Playing. Возвращает true, если матч завершён.
function MatchFlowLogic.endMatch(s: State, now: number, p: Params): boolean
	if s.phase ~= "Playing" then
		return false
	end
	enter(s, "Results", now, p)
	return true
end

return MatchFlowLogic
