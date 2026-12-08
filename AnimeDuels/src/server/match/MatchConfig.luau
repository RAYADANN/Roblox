--!strict
-- Числа матча (GDD §3). Тюнятся здесь.

local MatchConfig = table.freeze({
	PadCountdown = 3, -- с: площадка заполнена → телепорт (GDD §3.1.1)
	RoundCountdown = 3, -- с: 3-2-1 перед раундом
	RoundTime = 60, -- с: таймер раунда [Решение lead]
	RoundEndTime = 3, -- с: экран счёта между раундами
	WinsToWin = 5, -- до 5 побед
	ResultsTime = 15, -- с: экран итогов, потом авто-возврат в лобби
	BotOfferAfter = 20, -- с ожидания на 1v1 → предложение бота (GDD §3.3)
	ArenaSpacing = 2000, -- studs по X между клонами арен (contracts §4)
	ArenaLiftY = 300, -- studs: подъём клона над позицией шаблона (иначе арена встаёт на Baseplate)
	PadPollInterval = 0.25,
	RespawnInLobby = 3, -- с: возрождение в лобби после смерти вне матча
	Modes = { ["1v1"] = 1, ["2v2"] = 2, ["3v3"] = 3, ["4v4"] = 4 } :: { [string]: number },
})

return MatchConfig
