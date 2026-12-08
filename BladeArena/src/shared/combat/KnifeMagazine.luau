--!strict
-- Обойма ножей: темп, руки, перезарядка. Pure (без game API) — один код для
-- предсказания на клиенте и авторитета на сервере. Тест: tests/KnifeMagazine.test.luau.

export type Hand = number -- 0 = правая, 1 = левая (CombatTypes.Hand)

export type Params = {
	capacity: number,
	throwInterval: number,
	reloadTime: number,
}

export type State = {
	knives: number,
	reloading: boolean,
	reloadEndsAt: number,
	lastThrowAt: number,
	nextHand: Hand,
}

export type Reason = "ok" | "reloading" | "empty" | "cadence"

local KnifeMagazine = {}

function KnifeMagazine.new(capacity: number): State
	return {
		knives = capacity,
		reloading = false,
		reloadEndsAt = 0,
		lastThrowAt = -math.huge,
		nextHand = 0,
	}
end

-- Завершает перезарядку, если время вышло. true — перезарядка закончилась именно сейчас.
function KnifeMagazine.update(state: State, now: number, params: Params): boolean
	if state.reloading and now >= state.reloadEndsAt then
		state.reloading = false
		state.knives = params.capacity
		state.nextHand = 0
		return true
	end
	return false
end

-- tolerance: доля интервала (1 = строго; сервер даёт < 1 из-за джиттера сети).
function KnifeMagazine.canThrow(state: State, now: number, params: Params, tolerance: number?): (boolean, Reason)
	if state.reloading then
		return false, "reloading"
	end
	if state.knives <= 0 then
		return false, "empty"
	end
	local minGap = params.throwInterval * (tolerance or 1)
	if now - state.lastThrowAt < minGap - 1e-6 then
		return false, "cadence"
	end
	return true, "ok"
end

-- Сколько секунд до готовности броска (0 — можно сейчас; math.huge — пусто без перезарядки).
function KnifeMagazine.timeUntilReady(state: State, now: number, params: Params): number
	if state.reloading then
		return math.max(0, state.reloadEndsAt - now)
	end
	if state.knives <= 0 then
		return math.huge
	end
	return math.max(0, state.lastThrowAt + params.throwInterval - now)
end

-- Тратит нож. Вызывать только после canThrow. Возвращает руку броска.
function KnifeMagazine.consume(state: State, now: number): Hand
	local hand = state.nextHand
	state.knives -= 1
	state.lastThrowAt = now
	state.nextHand = 1 - hand
	return hand
end

-- false — перезарядка не нужна (полная обойма) или уже идёт.
function KnifeMagazine.startReload(state: State, now: number, params: Params): boolean
	if state.reloading or state.knives >= params.capacity then
		return false
	end
	state.reloading = true
	state.reloadEndsAt = now + params.reloadTime
	return true
end

-- Сервер: досрочно закрыть перезарядку, если клиент закончил чуть раньше (сетевой джиттер).
function KnifeMagazine.finishReloadIfWithin(state: State, now: number, params: Params, window: number): boolean
	if state.reloading and state.reloadEndsAt - now <= window then
		state.reloading = false
		state.knives = params.capacity
		state.nextHand = 0
		return true
	end
	return false
end

function KnifeMagazine.refill(state: State, capacity: number)
	state.knives = capacity
	state.reloading = false
	state.nextHand = 0
end

return KnifeMagazine
