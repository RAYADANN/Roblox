--!strict
-- Данные техник (GDD §4.2). v0.1: ShadowStep, InkVeil, WindLeap.
-- Добавить технику = новая запись + клиентский обработчик в src/client/combat/Techniques.luau
-- + серверная обработка у coder-systems + Fx.Technique(id, phase).

export type Technique = {
	id: string,
	name: string, -- текст игроку (англ.)
	cooldown: number, -- с
	priceGems: number, -- 0 = стартовая бесплатная
	-- параметры по типу
	dashDistance: number?,
	noAttackTime: number?,
	projectileSpeed: number?,
	projectileRadius: number?,
	projectileRange: number?,
	blindTime: number?,
	jumpMultiplier: number?,
	slowFallTime: number?,
	slowFallGravityScale: number?,
	maxActivePerPlayer: number?,
}

local TechniqueConfig: { [string]: Technique } = {
	ShadowStep = table.freeze({
		id = "ShadowStep",
		name = "Shadow Step",
		cooldown = 6,
		priceGems = 0,
		dashDistance = 14, -- мгновенный рывок
		noAttackTime = 0.15, -- в рывке атаковать нельзя
	}),
	InkVeil = table.freeze({
		id = "InkVeil",
		name = "Ink Veil",
		cooldown = 8,
		priceGems = 2500,
		projectileSpeed = 70, -- [Решение coder-combat, нет в GDD]
		projectileRadius = 4, -- сгусток крупный, летит сквозь стены
		projectileRange = 120,
		blindTime = 2.5,
		maxActivePerPlayer = 1,
	}),
	WindLeap = table.freeze({
		id = "WindLeap",
		name = "Wind Leap",
		cooldown = 7,
		priceGems = 1250,
		jumpMultiplier = 2.5, -- высота ×2.5 от обычного прыжка
		slowFallTime = 1.0,
		slowFallGravityScale = 0.3, -- доля гравитации при медленном падении
	}),
}

-- Порядок и стартовая — в CombatConfig.TechniqueOrder / CombatConfig.DefaultTechnique.
return table.freeze(TechniqueConfig)
