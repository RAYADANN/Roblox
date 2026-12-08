--!strict
-- Общие типы и константы боя (клиент + сервер).

local CombatTypes = {}

-- Рука броска. В сети — u8 (Zap), в сигналах — строка для читаемости у animator/vfx.
CombatTypes.HandRight = 0
CombatTypes.HandLeft = 1

export type HandName = "Right" | "Left"

function CombatTypes.handName(hand: number): HandName
	return if hand == CombatTypes.HandLeft then "Left" else "Right"
end

-- Причины отказа сервера в броске (логи / отладка).
export type RejectReason =
	"ok"
	| "reloading"
	| "empty"
	| "cadence"
	| "dead"
	| "badInput"
	| "origin"
	| "blocked"
	| "unknownActor"

return CombatTypes
