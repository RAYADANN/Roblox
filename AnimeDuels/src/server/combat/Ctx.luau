--!strict
-- Общие функции боя для подмодулей (без циклических require). Заполняет CombatServer.start().

local Combatants = require(script.Parent.Combatants)
type Rec = Combatants.Rec

export type Event = {
	kind: string,
	actor: Rec?,
	target: Rec?,
	from: Vector3?,
	to: Vector3?,
	skin: string?,
	data: string?,
}

local Ctx = {
	-- Отправить подтверждённое событие зрителям матча actor-а (или target-а).
	emit = function(_ev: Event) end,
	-- Отказ: только игроку, с seq и причиной (клиент откатывает предсказание).
	reject = function(_rec: Rec, _seq: number, _reason: string) end,
	-- Убийство: решение уже принято сервером.
	kill = function(_victim: Rec, _killer: Rec?, _cause: string) end,
	-- Пинг (с) для лаг-компенсации; у ботов 0.
	ping = function(_rec: Rec): number
		return 0
	end,
	-- Нарушение анти-чита (счётчик → кик). kind: "input" | "move".
	violation = function(_rec: Rec, _kind: string, _reason: string) end,
	-- Разрешить движение сверх нормы (рывок/прыжок техники).
	allowMove = function(_rec: Rec, _extraDistance: number, _extraRise: number, _seconds: number) end,
}

return Ctx
