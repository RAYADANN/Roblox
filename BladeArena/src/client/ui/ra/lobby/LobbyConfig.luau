--!strict
-- Лобби и страницы меню UI v4 (этап 3, ui-lobby 22.11). Повтор RA: RA_UI_SPEC.md B0–B2, скрины 01_lobby / 02_loadout.
-- Здесь — флаги, раскладка дока, тексты-заготовки и ДАННЫЕ-ЗАГЛУШКИ систем, которых ещё нет (квесты, кейсы, бейджи).

local Tokens = require(script.Parent.Parent.kit.Tokens)

local LobbyConfig = {}

-- Экран Loadout: "v4" — RA-страница (ra/lobby/LoadoutPage); "snow" — прежний snowstyle (ui/loadout/LoadoutScreen, оставлен).
LobbyConfig.LoadoutVersion = "v4"
-- Большое превью ножа в Loadout v4: true — настоящая модель в мире перед камерой (видны частицы скина KnifeFxV5, фон —
-- DepthOfField); false — прежний ViewportFrame (KnifeViewport, без частиц). loadfix 22.11.
LobbyConfig.LoadoutWorldPreview = true

-- ОДИН адаптивный UI: холст = экран / UIScale, UIScale = min(w/1920, h/1080) × TouchBoost на тач-экране.
LobbyConfig.TouchBoost = 1.15
-- HUD лобби (ui-lobbyscale 22.11): размеры = ДОЛЯ ВЫСОТЫ экрана по замеру RA 01_lobby (кадр игры 1919×1009).
-- UIScale лобби = высота_экрана / 1080 (без доп. множителя на ПК), design px элемента = px RA × 1080/1009.
-- На тач-устройстве ×1,15 (максимум по правке Daniil). Таблица замеров: docs/reports/ui_v4_stage3_scale.md.
LobbyConfig.LobbyBoost = { pc = 1, touch = 1.15 }
-- Окна меню (Loadout, Settings, страницы дока; ui-polish 22.11): та же шкала по высоте, но design px = px RA напрямую
-- (кадр RA 1009 px) → UIScale = высота/1080 × 1080/1009. Тач ×1,15, как у лобби. Замеры: docs/reports/ui_v4_polish.md.
LobbyConfig.PageBoost = { pc = 1080 / 1009, touch = 1080 / 1009 * 1.15 }

export type DockEntry = { id: string, label: string, icon: string }

-- B0: нижний док лобби (7 кнопок). На страницах — Leave + первые 6 (Shop и Settings — без дока, с красным X).
LobbyConfig.Dock = {
	{ id = "Loadout", label = "Loadout", icon = Tokens.Icon.knife },
	{ id = "Cases", label = "Cases", icon = Tokens.Icon.case_daily },
	{ id = "Tasks", label = "Tasks", icon = Tokens.Icon.calendar },
	{ id = "Pass", label = "Pass", icon = Tokens.Icon.ticket },
	{ id = "Ranked", label = "Ranked", icon = Tokens.Icon.shield },
	{ id = "Shop", label = "Shop", icon = Tokens.Icon.shop },
	{ id = "Settings", label = "Settings", icon = Tokens.Icon.toggles },
} :: { DockEntry }

LobbyConfig.NoDockPages = { Shop = true, Settings = true } :: { [string]: boolean }

-- Заголовки страниц (B0: иконка + Title 44 + подзаголовок 16). Пустые страницы — «Coming soon» (этапы 4–8).
LobbyConfig.Pages = {
	Loadout = { title = "Loadout", sub = "Your knife, your skin and your kill effect", icon = Tokens.Icon.knife },
	Cases = { title = "Cases", sub = "Open cases to get new knives and skins", icon = Tokens.Icon.case_daily },
	Tasks = { title = "Tasks", sub = "Complete tasks to earn coins and cases", icon = Tokens.Icon.calendar },
	Pass = { title = "Battle Pass", sub = "Play matches to unlock rewards", icon = Tokens.Icon.ticket },
	Ranked = { title = "Ranked", sub = "Climb the ranks and earn exclusive rewards", icon = Tokens.Icon.shield },
	Shop = { title = "Shop", sub = "Knives, cases, gems and passes", icon = Tokens.Icon.shop },
	Settings = { title = "Settings", sub = "Controls, sound, graphics and more", icon = Tokens.Icon.toggles },
} :: { [string]: { title: string, sub: string, icon: string } }

LobbyConfig.Text = {
	play = "Play",
	pressToPlay = "Press to play!",
	voteNextMap = "VOTE NEXT MAP",
	matchLive = "MATCH IN PROGRESS",
	matchEnding = "MATCH ENDING",
	dailyQuests = "Daily Quests",
	dailyCase = "Daily Case",
	server = "Server",
	level = "Level",
	soon = "Coming soon",
	soonSub = "This page is in development",
	modes = "Game mode",
	ffa = "Free for all",
	leave = "Leave",
	inspect = "Inspect",
	dragToTurn = "drag to turn",
	equipped = "EQUIPPED",
	equip = "EQUIP",
	owned = "owned",
	openCases = "OPEN CASES",
	unobtainable = "UNOBTAINABLE",
	needKnife = "Unlock the %s knife to equip this skin",
}

-- ======================= ЗАГЛУШКИ (систем ещё нет) =======================
-- ЗАГЛУШКА: квесты дня (система квестов — этап 6). Таймер — реальный (до полуночи UTC).
LobbyConfig.StubQuests = {
	{ icon = Tokens.Icon.target, name = "Eliminate 35 In One Match", progress = 0, goal = 35, reward = 100 },
	{ icon = Tokens.Icon.trophy, name = "Top 3 In 4 Matches", progress = 0, goal = 4, reward = 100 },
	{ icon = Tokens.Icon.fire, name = "Get A 3 Kill Streak", progress = 0, goal = 3, reward = 60 },
}
-- ЗАГЛУШКА: до бесплатного Daily Case осталось квестов (этап 6).
LobbyConfig.StubDailyCaseLeft = 5
-- ЗАГЛУШКА: красные бейджи дока (кейсы/пасс/ранкед — этапы 5, 7, 8).
LobbyConfig.StubBadges = { Cases = 3, Pass = 1, Ranked = 1 } :: { [string]: number }
-- ЗАГЛУШКА: уровень игрока, пока сервер не ставит атрибут Player.Level (этап 6).
LobbyConfig.StubLevel = 1

return LobbyConfig
