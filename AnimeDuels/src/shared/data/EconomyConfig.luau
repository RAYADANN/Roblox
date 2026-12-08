--!strict
-- Числа экономики (GDD §6.1). Тюнятся здесь, не в коде.
-- [Решение lead] — из GDD; [Предложение systems] — нет в GDD, ждёт подтверждения Daniil.

local EconomyConfig = {
	-- Гемы за матч [Решение lead, GDD §6.1]
	Gems = {
		RoundWin = 10,
		Kill = 5,
		MatchWin = 40,
		MVP = 15,
	},
	-- XP за матч [Предложение systems]
	Xp = {
		Played = 20,
		RoundWin = 15,
		Kill = 10,
		MatchWin = 50,
		MVP = 15,
	},
	BotMultiplier = 0.3, -- матч с ботом: 30% (GDD §3.3)
	VipGemMultiplier = 1.1, -- VIP +10% гемов (GDD §6.2)
	MaxGemsPerMatch = 150, -- лимит гемов за матч, анти-фарм (GDD §5) [Предложение systems]
	RepeatOpponentStreak = 5, -- 5+ матчей подряд с теми же соперниками...
	RepeatOpponentMultiplier = 0.5, -- ...награды ×0.5 (GDD §5)
	-- Кривая уровня: XP до следующего = Base + PerLevel * (level - 1) [Предложение systems]
	Level = {
		Max = 100,
		Base = 100,
		PerLevel = 50,
	},
	-- Пакеты гемов (dev products) [Предложение systems, цены R$ — GDD §19.3]
	GemPacks = {
		GemPackSmall = 500,
		GemPackMedium = 1500,
		GemPackLarge = 4000,
	},
	DuplicateRefund = 0.4, -- дубль из кейса → доля цены кейса гемами [Предложение systems]
}

return EconomyConfig
