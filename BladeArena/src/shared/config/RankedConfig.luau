--!strict
-- Ranked (UI v4 этап 8, RA B6/E7): ранги по Elo, очки FFA за место, сезон, лидерборд, Ranked Pass, ranked-квесты.
-- Владелец: coder «ranked». Логика — shared/ranked/RankedLogic (тесты tests/RankedLogic.test.luau), сервер —
-- server/ranked/*, режим матча — server/match/MatchMode. Все числа тюнятся здесь, код магических чисел не содержит.

local RankedConfig = {}

-- ===================== Ранги =====================
-- Порядок тиров — как в RA (решение lead 22.11): … Diamond < Legendary < Masters < Pro (RA 12: Legendary III 1,773 <
-- Masters I 1,801). Эмблемы привязаны к тиру, не к порядку.
-- divisions = 3 → «BRONZE I / II / III», каждая следующая через divisionStep Elo. 0 — без дивизионов (Pro).
-- emblem — ключ RankedConfig.Emblem (Blender-рендеры tools/blender/ui_icons/i_rank.py).
export type Tier = { id: string, name: string, divisions: number, emblem: string, color: string }
RankedConfig.Tiers = {
	{ id = "Bronze", name = "BRONZE", divisions = 3, emblem = "bronze", color = "#CD7F48" },
	{ id = "Silver", name = "SILVER", divisions = 3, emblem = "silver", color = "#C8D0E0" },
	{ id = "Gold", name = "GOLD", divisions = 3, emblem = "gold", color = "#FFC22A" },
	{ id = "Platinum", name = "PLATINUM", divisions = 3, emblem = "platinum", color = "#5ED8D0" },
	{ id = "Diamond", name = "DIAMOND", divisions = 3, emblem = "diamond", color = "#5AA8FF" },
	{ id = "Legendary", name = "LEGENDARY", divisions = 3, emblem = "legendary", color = "#FF4A5E" },
	{ id = "Masters", name = "MASTERS", divisions = 3, emblem = "masters", color = "#8A80FF" },
	{ id = "Pro", name = "PRO", divisions = 0, emblem = "pro", color = "#3AE07A" },
} :: { Tier }
RankedConfig.DivisionStep = 100 -- Elo между соседними дивизионами (RA: «100 Elo to BRONZE II»)
RankedConfig.StartElo = 0
RankedConfig.MinElo = 0 -- ниже не падает

-- Эмблемы (Decal → Image id через game:GetObjects; все Approved, users/7814861363)
RankedConfig.Emblem = {
	bronze = "rbxassetid://88871187226287",
	silver = "rbxassetid://124246431239711",
	gold = "rbxassetid://134144737160839",
	platinum = "rbxassetid://135944263263728",
	diamond = "rbxassetid://103169385757527",
	masters = "rbxassetid://86491587493606",
	legendary = "rbxassetid://135890050243897",
	pro = "rbxassetid://96759549301680",
} :: { [string]: string }
RankedConfig.Icon = {
	ticket = "rbxassetid://98150694690240", -- билет Ranked Pass (красно-синий со звездой)
	play = "rbxassetid://74012146923617", -- зелёный треугольник вкладки Play
}

-- ===================== Очки за матч (FFA) =====================
-- RA: +24 / +17 / +10 / +3 / −2 / −5 / −9 / −12 и +0.25 за убийство.
RankedConfig.PlacePoints = { 24, 17, 10, 3, -2, -5, -9, -12 } :: { number }
RankedConfig.KillPoints = 0.25
-- Матч меньше чем на 8: место растягивается на шкалу (1-й всегда +24, последний всегда −12), иначе при 4 игроках
-- все были бы в плюсе. Ушёл из ranked-матча до конца (Lobby / выход с сервера) — последнее место, убийства не считаются.
RankedConfig.ScalePlaces = true
RankedConfig.LeaverPlace = "last"

-- ===================== Матч (gameplay_v2: ranked = обычный FFA) =====================
-- Ranked ничем не отличается от обычного матча: те же правила, боты добивают состав. PLAY в окне Ranked — сразу
-- в текущий матч (очереди нет). Место для Elo — среди всех участников (боты тоже).
-- Вошёл в идущий матч позже LateJoinSeconds от его старта — этот матч без Elo, следующий — в зачёт.
RankedConfig.LateJoinSeconds = 60
-- Сила ботов по рангу: средний Elo ranked-игроков матча → тир → коэффициент (workspace-атрибут BotStrengthAttribute).
-- Сейчас везде 1.0 — Daniil решит позже. Применяют боты (BotBrain/BotConfig), когда коэффициенты станут ≠ 1.
RankedConfig.BotStrengthAttribute = "RankedBotStrength"
RankedConfig.BotStrength = {
	Bronze = 1.0,
	Silver = 1.0,
	Gold = 1.0,
	Platinum = 1.0,
	Diamond = 1.0,
	Legendary = 1.0,
	Masters = 1.0,
	Pro = 1.0,
} :: { [string]: number }

-- ===================== Сезон =====================
-- Сезоны идут подряд по SeasonDays от Season1Start (UTC). Новый сезон: Elo/статистика/пасс/награды с нуля,
-- итог прошлого сезона — в history. RA: «Season 1 ends in 14d 05h».
RankedConfig.Season1Start = 1794182400 -- 2026-11-09 00:00 UTC
RankedConfig.SeasonDays = 28

-- ===================== Лидерборд =====================
RankedConfig.Board = {
	StorePrefix = "RankedElo_S", -- OrderedDataStore на сезон: RankedElo_S1 …
	Top = 100,
	RefreshMinutes = 2, -- чтение топ-100 из OrderedDataStore не чаще
	WriteDebounce = 30, -- с: запись Elo игрока не чаще (лимиты DataStore)
	RequestRate = 2, -- запросов таблицы в 10 с на игрока (клиент получает кеш)
}

-- ===================== Ranked Pass =====================
-- Награда на каждом пороге Elo (= дивизион). FREE — всем, PASS — купившим пасс сезона (Robux, EconomyConfig.DevProducts
-- RankedPass, id — плейсхолдер 0). Порог берётся по ЛУЧШЕМУ Elo сезона (упал — награда остаётся). Купил пасс позже —
-- забирает все уже открытые PASS-награды. Финал (Pro) — эксклюзивный скин «PASS ONLY» (заглушка: id в профиль,
-- модели пока нет — ждёт арт от 3D).
export type Reward = { kind: string, amount: number?, id: string?, name: string? } -- coins | gems | case | skin
RankedConfig.Pass = {
	Robux = 399,
	Product = "RankedPass", -- ключ EconomyConfig.DevProducts (и подарок — тот же продукт)
	Finale = { kind = "skin", id = "RankedS1Ethereal", name = "Ethereal", rarity = "Mythic", knife = "KATANA" },
}
-- Индекс = номер ранга (1 = Bronze I @0, 2 = Bronze II @100, …, 22 = Pro @2100).
RankedConfig.FreeTrack = {
	{ kind = "coins", amount = 100 },
	{ kind = "coins", amount = 150 },
	{ kind = "gems", amount = 5 },
	{ kind = "case", id = "Rookie" },
	{ kind = "coins", amount = 250 },
	{ kind = "gems", amount = 10 },
	{ kind = "coins", amount = 300 }, -- econ-audit: RA 13_ranked_pass, порог 600 — 300 coins (было Rookie)
	{ kind = "coins", amount = 300 },
	{ kind = "gems", amount = 15 },
	{ kind = "case", id = "Crown" },
	{ kind = "coins", amount = 400 },
	{ kind = "gems", amount = 20 },
	{ kind = "case", id = "Crown" },
	{ kind = "coins", amount = 500 },
	{ kind = "gems", amount = 25 },
	{ kind = "case", id = "Nebula" },
	{ kind = "coins", amount = 600 },
	{ kind = "gems", amount = 30 },
	{ kind = "case", id = "Nebula" },
	{ kind = "coins", amount = 800 },
	{ kind = "gems", amount = 40 },
	{ kind = "case", id = "Ronin" },
} :: { Reward }
RankedConfig.PassTrack = {
	{ kind = "gems", amount = 20 },
	{ kind = "coins", amount = 400 },
	{ kind = "case", id = "Crown" },
	{ kind = "gems", amount = 25 },
	{ kind = "coins", amount = 500 },
	{ kind = "case", id = "Crown" },
	{ kind = "gems", amount = 35 },
	{ kind = "coins", amount = 700 },
	{ kind = "case", id = "Nebula" },
	{ kind = "gems", amount = 45 },
	{ kind = "coins", amount = 900 },
	{ kind = "case", id = "Nebula" },
	{ kind = "gems", amount = 60 },
	{ kind = "coins", amount = 1200 },
	{ kind = "case", id = "Ronin" },
	{ kind = "gems", amount = 80 },
	{ kind = "coins", amount = 1500 },
	{ kind = "case", id = "Ronin" },
	{ kind = "gems", amount = 100 },
	{ kind = "coins", amount = 2000 },
	{ kind = "case", id = "Ronin" },
	{ kind = "skin", id = "RankedS1Ethereal", name = "Ethereal" }, -- финал Pro, PASS ONLY
} :: { Reward }
RankedConfig.PassPage = 7 -- карточек на странице дорожки (RA: 7)

-- ===================== Ranked-квесты (вкладка Quests) =====================
-- Простые ежедневные (сброс в 00:00 UTC, как Daily у заданий). Считаются только ranked-матчи.
-- stat: matches | top3 | kills | wins. Награда — монеты через EconomyServer.addCoins(…, "Quest").
export type Quest = { id: string, name: string, desc: string, stat: string, goal: number, coins: number, icon: string }
RankedConfig.Quests = {
	{ id = "rplay", name = "PLAY 3 RANKED MATCHES", desc = "Finish three ranked matches.", stat = "matches", goal = 3, coins = 150, icon = "calendar" },
	{ id = "rtop3", name = "FINISH TOP 3 TWICE", desc = "Place 1st, 2nd or 3rd in two ranked matches.", stat = "top3", goal = 2, coins = 200, icon = "trophy" },
	{ id = "relim", name = "GET 20 RANKED ELIMINATIONS", desc = "Eliminations in ranked matches count.", stat = "kills", goal = 20, coins = 150, icon = "target" },
	{ id = "rwin", name = "WIN A RANKED MATCH", desc = "Take 1st place in a ranked match.", stat = "wins", goal = 1, coins = 300, icon = "crown" },
} :: { Quest }

RankedConfig.RequestRate = { count = 6, window = 3 } -- запросов RankedRequest на игрока

return RankedConfig
