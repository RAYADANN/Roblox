--!strict
-- Сложность ботов (GDD §3.3): точность и реакция. Все числа — [Решение coder-combat], тюнит Daniil.

export type Difficulty = "Easy" | "Normal" | "Hard"

export type BotProfile = {
	reaction: number, -- с от появления цели в поле зрения до первой атаки
	aimErrorDeg: number, -- разброс прицела
	decisionHz: number, -- решений в секунду (не каждый кадр)
	throwChance: number, -- шанс броска клинка за решение (если далеко)
	deflectChance: number, -- шанс «взмахнуть на отбивание», когда враг смотрит на бота
	techniqueChance: number, -- шанс Shadow Step-уворота за решение
	strafe: number, -- 0..1 насколько много бот двигается вбок в бою
	viewDistance: number,
}

local BotConfig: { [Difficulty]: BotProfile } = {
	Easy = {
		reaction = 0.65,
		aimErrorDeg = 5,
		decisionHz = 4,
		throwChance = 0.05,
		deflectChance = 0,
		techniqueChance = 0.02,
		strafe = 0.3,
		viewDistance = 120,
	},
	Normal = {
		reaction = 0.42,
		aimErrorDeg = 3,
		decisionHz = 6,
		throwChance = 0.1,
		deflectChance = 0.08,
		techniqueChance = 0.05,
		strafe = 0.6,
		viewDistance = 160,
	},
	Hard = {
		reaction = 0.26,
		aimErrorDeg = 1.4,
		decisionHz = 8,
		throwChance = 0.15,
		deflectChance = 0.2,
		techniqueChance = 0.08,
		strafe = 0.9,
		viewDistance = 220,
	},
}

return table.freeze(BotConfig)
