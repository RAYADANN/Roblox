--!strict
-- Глобальные лидерборды лобби BladeHub (coder-lb, 30.11; отчёт docs/reports/lobby_lb_v1.md).
-- Метрики копятся в профиле (PlayerData.stats), топ — OrderedDataStore на метрику; Rating — Elo из RankedBoard.
-- Сцена (builder): Workspace.Lobby…BladeHub.Leaderboards.LB_<Id> — SurfaceGui "Board" (10 строк) и часть Spot1
-- (на ней стоит 3D-аватар игрока №1). Числа/эмоции/надписи — здесь, код не трогать.

export type Metric = {
	id: string, -- LB_<id> в сцене
	title: string, -- заголовок таблицы (если builder не нарисовал свой)
	stat: string?, -- поле PlayerData.stats (nil — Rating: берётся из RankedBoard)
	format: "robux" | "time" | "number" | "elo",
	emote: string, -- ключ Emotes — анимация игрока №1
}

local LeaderboardConfig = {}

LeaderboardConfig.Metrics = {
	{ id = "Spenders", title = "TOP SPENDERS", stat = "robux", format = "robux", emote = "Dance3" },
	{ id = "Playtime", title = "MOST PLAYTIME", stat = "playtime", format = "time", emote = "Wave" },
	{ id = "Kills", title = "MOST KILLS", stat = "kills", format = "number", emote = "Dance2" },
	{ id = "Wins", title = "MOST WINS", stat = "wins", format = "number", emote = "Cheer" },
	{ id = "Rating", title = "TOP RATING", stat = nil, format = "elo", emote = "Dance1" },
} :: { Metric }

-- Анимации-эмоции Roblox (стандартные R15 из скрипта Animate — грузятся в любом месте, свои не нужны).
LeaderboardConfig.Emotes = {
	Dance1 = "rbxassetid://507771019",
	Dance2 = "rbxassetid://507776043",
	Dance3 = "rbxassetid://507777268",
	Cheer = "rbxassetid://507770677",
	Wave = "rbxassetid://507770239",
	Laugh = "rbxassetid://507770818",
	Point = "rbxassetid://507770453",
} :: { [string]: string }

LeaderboardConfig.Top = 10 -- строк в таблице
LeaderboardConfig.StorePrefix = "LB_" -- OrderedDataStore: LB_<stat>_v1 (UserId → целое)
LeaderboardConfig.StoreVersion = "v1" -- сменить — таблицы начнутся заново
LeaderboardConfig.WriteEvery = 120 -- с: запись изменившихся метрик игрока (лимит SetAsync 60+10·игроков/мин)
LeaderboardConfig.ReadEvery = 180 -- с: чтение топов (лимит GetSortedAsync 5+2·игроков/мин; 4 чтения за раз)
LeaderboardConfig.PlaytimeTick = 60 -- с: шаг начисления времени в игре
LeaderboardConfig.LocalPushEvery = 15 -- с: Studio/без DataStore — как часто пересчитывать локальную таблицу
LeaderboardConfig.RequestRate = 2 -- запросов таблиц (LeaderboardRequest) в 10 с на игрока

-- Игрок №1 на Spot1 (клиент): высота над верхом Spot1, анимации только в лобби, дальше Range — стоп.
LeaderboardConfig.Leader = {
	ModelsFolder = "BA_LeaderModels", -- ReplicatedStorage.<папка>.<Id> — шаблон аватара (строит сервер)
	Range = 160, -- studs: дальше от камеры эмоция на паузе
	CrownOffset = 1.2, -- studs над головой
	BillboardSize = Vector2.new(6, 2.2), -- studs
	ScaleToSpot = false, -- true — подогнать рост под атрибут Spot1 Height (если есть)
}

-- Тексты
LeaderboardConfig.Text = {
	empty = "—",
	you = "YOU",
	local_ = "SERVER", -- подпись источника, когда глобальной таблицы нет (Studio без API)
}

return LeaderboardConfig
