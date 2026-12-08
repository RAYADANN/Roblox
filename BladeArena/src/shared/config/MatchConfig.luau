--!strict
-- Числа матча FFA, спавна, респауна и счёта (GDD §3.4, §5, §14.6; RA — docs/references/ra/README.md §5–6).
-- Владелец: coder-systems. Тюнятся по ощущениям Daniil; код match/* магических чисел не содержит.

local MatchConfig = {}

-- Состав (§14.6): всегда ровно столько участников; недостающих добивают боты.
MatchConfig.Participants = 8
MatchConfig.Mode = "Free for all" -- подпись под таймером, как в RA

-- Фазы (§5.2; RA: таймер ~5 мин)
MatchConfig.MatchDuration = 300 -- с
MatchConfig.KillLimit = 0 -- убийств лидера для досрочного конца; 0 — только таймер (как FFA в RA)
MatchConfig.ResultsDuration = 8 -- с экрана итогов
MatchConfig.VoteDuration = 15 -- с голосования за карту
MatchConfig.VoteOptions = 3
-- ui-vote 30.11: последние VoteRevealTime с голосования — итог (выбранная карта крупно), голоса закрыты.
MatchConfig.VoteRevealTime = 2.5
-- Боты голосуют случайно, каждый через BotVoteDelay с от начала (RA: карточки заполняются аватарками);
-- с шансом BotVoteSwitchChance бот позже передумывает (один раз).
MatchConfig.BotVoteDelay = { 1.0, 7.5 }
MatchConfig.BotVoteSwitchChance = 0.2

-- Карты: ServerStorage.<MapsFolder>.<Id> (Model/Folder) с папкой <SpawnsFolder>.
-- Новая карта = новый ребёнок папки, код не меняется. Имя в UI — атрибут DisplayName карты, иначе Id.
MatchConfig.MapsFolder = "Maps"
MatchConfig.SpawnsFolder = "Spawns" -- BasePart или Attachment; смотрят по LookVector
MatchConfig.BotPointsFolder = "BotPoints" -- необязательно: точки патруля ботов (иначе — спавны)
MatchConfig.ActiveMapName = "Map" -- имя загруженной карты в workspace
MatchConfig.FallbackMapId = "Fallback" -- арена-заглушка из кода, если карт нет (только для запуска)
MatchConfig.StartMap = "Depot" -- первая карта сервера (maps v5; было PlusYard, GDD §18.3); нет такой в Maps — первая по имени
-- Ротация (голосование) — только эти Id из ServerStorage.Maps, по порядку. Пусто или ни одной нет в Maps — все карты папки.
-- PlusYard / Bay03 лежат в Maps, но в ротацию не входят (maps v5, 28.11).
MatchConfig.MapRotation = { "Depot", "TestSite", "Harbor" }

-- Респаун (§3.4; RA §5: кнопка RESPAWN с отсчётом ~2–3 с)
MatchConfig.RespawnDelay = 2.0 -- с после смерти до активной кнопки RESPAWN (как RA: отсчёт 2.0 на кнопке, решение lead 22.11)
MatchConfig.AutoRespawn = true
MatchConfig.AutoRespawnDelay = 6 -- с после смерти: не нажал — возрождаем сами
MatchConfig.BotRespawnDelay = 2.5
MatchConfig.BotRespawnJitter = 0.8 -- с случайной добавки, чтобы боты не вставали хором
MatchConfig.InvulnerableTime = 1.5 -- с, боты; снимается и броском (бой)
MatchConfig.PlayerInvulnerableTime = 2.5 -- с, игрок: клиенту нужно время прогрузить персонажа и сориентироваться
MatchConfig.SpawnedAtAttribute = "SpawnedAt" -- время появления (сервер) на модели — боты дают «фору» новичку
MatchConfig.SpawnHeight = 3 -- studs над точкой спавна (ноги не в полу)

-- Выбор точки (SpawnLogic)
MatchConfig.Spawn = {
	DistanceCap = 140, -- дальше — одинаково безопасно
	VisiblePenalty = 200, -- studs штрафа за врага, который видит точку (> DistanceCap: любая скрытая точка лучше видимой)
	NearDistance = 40, -- studs: враг ближе — точка опасна даже без прямой видимости
	NearPenalty = 60,
	RecentPenalty = 30,
	RecentWindow = 3, -- с: точка «занята» после появления
	TieMargin = 10, -- studs: почти лучшие точки равноценны (случайный выбор)
	EyeHeight = 4.5, -- studs: высота «глаз» над точкой для проверки видимости
}

-- Экономика матча (RA: +10 монет за убийство). Начисляет server/init по CombatServer.Kill, сумма уходит в KnifeKill.coins.
MatchConfig.KillCoins = 10
-- Монеты за место в конце матча (economy_v1, RA: «1st place +50»). Источник "Win" — пасс 2× Coins удваивает.
-- Только игрокам (не ботам); ranked-матч тоже считается. Начисляет server/init по MatchServer.Ended.
MatchConfig.PlaceCoins = { 50, 30, 15 }

-- Лобби (UI v4 этап 3, ui-lobby 22.11; docs/reports/ui_v4_stage3.md). Игрок появляется в лобби, PLAY — в текущий
-- FFA-матч, Lobby (L) — обратно. В лобби игрок НЕ занимает место в матче (его место у бота), неуязвим, бой его не видит.
-- false — прежнее поведение (вход сразу в бой).
MatchConfig.LobbyEnabled = true
MatchConfig.LobbyFolder = "Lobby" -- Workspace.<LobbyFolder>; нет — строится простая площадка из кода (LobbyArena)
MatchConfig.LobbySpawnName = "LobbySpawn" -- BasePart внутри папки: игрок встаёт на её верх, смотрит по LookVector
MatchConfig.LobbyOrigin = Vector3.new(0, 1200, 0) -- где строится площадка-заглушка (далеко от карт матча)
-- Тестовый переключатель концептов лобби v2 (docs/reports/lobby_v2.md): атрибут Workspace BA_LobbyVariant =
-- "ArenaTarget" | "NightDojo" → сервер клонирует ServerStorage.Lobby_v2.<имя> в Workspace.Lobby (прежнее лобби →
-- Lobby_old, не удаляется). Пусто / нет атрибута — текущее лобби. Меняется и во время игры.
MatchConfig.LobbyVariantAttribute = "BA_LobbyVariant"
MatchConfig.LobbyVariantsFolder = "Lobby_v2" -- ServerStorage.<…>: концепты + PostFX
MatchConfig.LobbyVariants = { "ArenaTarget", "NightDojo", "BladeHub", "BladeHubB" } -- lobby_v4: BladeHubB — палитра B (фиолет/бирюза)
-- lobby_v3 (28.11): атрибута нет — ставится LobbyVariantDefault (хаб по принципу RA). "Off" — прежнее лобби.
MatchConfig.LobbyVariantDefault = "BladeHub"
MatchConfig.LobbySpawnJitter = 5 -- studs: игроки появляются в разных точках подиума, а не друг в друге
MatchConfig.InLobbyAttribute = "InLobby" -- Player и персонаж: true — в лобби (ставит только сервер)
MatchConfig.LobbyRequestRate = 2 -- запросов PLAY/Lobby в секунду на игрока

-- Счёт для HUD
MatchConfig.TopCount = 8 -- плиток топа: весь состав матча (Daniil 27.11: «почему 5, а не 8»; в RA — 5). Предел — net.zap ScoreUpdate.top[0..8]
MatchConfig.ScoreSyncInterval = 0.2 -- с: пачка изменений счёта уходит не чаще

-- Арена-заглушка (если ServerStorage.Maps пуст). Не для показа — только чтобы матч запускался.
MatchConfig.Fallback = {
	Size = 180, -- studs, квадрат
	WallHeight = 24,
	CoverCount = 14,
	CoverSize = Vector3.new(14, 10, 3),
	SpawnCount = 12,
	Seed = 7,
}

-- Имена ботов (DisplayName). Берутся по кругу.
MatchConfig.BotNames = {
	"Vortex",
	"Kestrel",
	"Nyx",
	"Riptide",
	"Ember",
	"Specter",
	"Talon",
	"Quill",
	"Havoc",
	"Shade",
	"Volt",
	"Cinder",
}

return MatchConfig
