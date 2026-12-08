--!strict
-- Пороги серверного анти-чита (GDD §5). Только сервер. Числа боя — в shared/combat/CombatConfig (coder-combat).

local AntiCheatConfig = table.freeze({
	-- Лаг-компенсация: история позиций всех персонажей 1 с, 20 Гц; откат на min(пинг, maxLagComp из CombatConfig.Deflect).
	HistoryLength = 1.0,
	HistoryHz = 20,

	-- Входы
	CombatInputsPerSecond = 12, -- дубль CombatConfig.Net.maxInputsPerSecond, если его нет
	TechniqueInputsPerSecond = 4,
	ClockAheadMax = 0.35, -- t клиента не может быть «из будущего» больше, чем на это
	ClockBehindMax = 1.5, -- и старше этого
	CooldownSlack = 0.08, -- с, допуск джиттера сети на кулдаунах
	MaxOriginOffset = 6, -- studs: origin выстрела/броска от HumanoidRootPart на сервере (+ скорость × пинг)
	SeqWindow = 2048, -- принимаем seq только «вперёд» в этом окне (u16 по кругу)
	InputViolationsToKick = 40, -- явный мусор/повторы за окно ViolationWindow → кик
	ViolationWindow = 20,

	-- Движение
	MoveCheckHz = 10,
	SpeedMultiplier = 1.35, -- допуск к Humanoid.WalkSpeed
	SpeedSlack = 2.5, -- studs за проверку (джиттер репликации)
	RiseSlack = 2.5, -- studs над расчётной высотой прыжка
	MaxAirTime = 3.0, -- с в воздухе без снижения (полёт)
	TeleportDistance = 40, -- studs за проверку — точно телепорт
	MoveViolationsToKick = 8, -- откатов за ViolationWindow → кик

	-- Лимиты экземпляров (краш-защита, GDD §5)
	MaxServerProjectiles = 64,
	MaxInkVeilPerServer = 24,
})

return AntiCheatConfig
