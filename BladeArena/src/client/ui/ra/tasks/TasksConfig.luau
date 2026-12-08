--!strict
-- Окно Tasks (UI v4 этап 6): повтор RA B4, скрины ra_full/06–09_tasks_*.png. Тексты, вкладки, раскладка (px RA,
-- кадр 1009 — холст окна = высота/1009, LobbyConfig.PageBoost), цвета баннеров. Данные квестов — QuestConfig.

local Tokens = require(script.Parent.Parent.kit.Tokens)

local TasksConfig = {}

TasksConfig.Tabs = {
	{ id = "Daily", label = "Daily", icon = Tokens.Icon.calendar },
	{ id = "Playtime", label = "Playtime", icon = Tokens.Icon.clock },
	{ id = "Weekly", label = "Weekly", icon = Tokens.Icon.lightning },
	{ id = "Monthly", label = "Monthly", icon = Tokens.Icon.trophy },
}

-- Шапка по вкладке (RA меняет заголовок и иконку вместе с вкладкой).
TasksConfig.Head = {
	Daily = { title = "Daily Quests", sub = "Claim one and a new quest takes its place.", icon = Tokens.Icon.calendar, timer = "Free case resets in" },
	Playtime = { title = "Playtime", sub = "Time in the game earns rewards, lobby included.", icon = Tokens.Icon.clock, timer = "Resets in" },
	Weekly = { title = "Weekly Tasks", sub = "Five bigger ones. New ones every Monday.", icon = Tokens.Icon.lightning, timer = "Resets in" },
	Monthly = { title = "Monthly Tasks", sub = "The long haul. New ones on the 1st.", icon = Tokens.Icon.trophy, timer = "Resets in" },
} :: { [string]: { title: string, sub: string, icon: string, timer: string } }

TasksConfig.Text = {
	goPlay = "GO PLAY",
	claim = "CLAIM",
	claimed = "CLAIMED",
	locked = "LOCKED",
	dailyBanner = "Claim %d quests for a free %s",
	dailySub = "One free case a day. Every rarity inside.",
	weeklyBanner = "Finish all 5 for a %s",
	weeklySub = "A new one every week.",
	monthlyBanner = "Finish all 5 for a %s",
	monthlySub = "A new one every month.",
	allDone = "All done for today",
	allDoneSub = "New quests after the reset.",
	playedToday = "PLAYED TODAY",
	next = "Next: %s in %s",
	allClaimed = "All rewards claimed today",
	toGo = "%s to go",
	min = "%d MIN",
	today = "TODAY",
	week = "THIS WEEK",
	month = "THIS MONTH",
	allTime = "ALL TIME",
	-- лобби
	questsToCase = "%d quests to a free case",
	caseReady = "Free case ready!",
	caseTaken = "Free case claimed today",
}

-- Цвет баннера = редкость кейса-награды (RA: Daily синий, Royal золотой, Holo красный).
TasksConfig.BannerColors = {
	Rare = { Tokens.hex("#2A5A9A"), Tokens.hex("#1A2F55") },
	Legendary = { Tokens.hex("#8A6A20"), Tokens.hex("#4A3A14") },
	Mythic = { Tokens.hex("#8A1428"), Tokens.hex("#3A0C14") },
	Epic = { Tokens.hex("#5A2A9A"), Tokens.hex("#2A1550") },
	Common = { Tokens.hex("#4A4F5A"), Tokens.hex("#25282F") },
} :: { [string]: { Color3 } }

-- Иконка кейса по id (CasesConfig) — наши 3D-рендеры кейсов RA.
TasksConfig.CaseIcon = {
	Rookie = Tokens.Icon.case_daily,
	Crown = Tokens.Icon.case_royal,
	Nebula = Tokens.Icon.case_holo,
	Ronin = Tokens.Icon.case_shogun,
} :: { [string]: string }

-- Раскладка (px RA из кадра 1009; замер 06–09).
TasksConfig.L = {
	colW = 1308, -- колонка 306–1614
	tabsTop = 149,
	tabSize = Vector2.new(165, 48),
	tabGap = 8,
	top = 217, -- верх первой строки
	dailyRowH = 131,
	dailyGap = 15,
	compactRowH = 97,
	compactGap = 10,
	bannerH = 150, -- Daily
	compactBannerH = 120, -- Weekly / Monthly
	bannerGap = 17,
	ptPanelH = 372,
	ptStatsH = 150,
	ptGap = 16,
	btn = Vector2.new(226, 70),
	compactBtn = Vector2.new(226, 63),
	timerRight = 119, -- правый край «Resets in …» от края холста
	timerY = 58,
}

-- Кегли (прописная RA / 0,56, как ui_v4_polish).
TasksConfig.FS = {
	title = 27, -- ELIMINATE 35 IN ONE MATCH
	compactTitle = 23,
	desc = 17,
	compactDesc = 15,
	count = 17,
	reward = 29,
	button = 30,
	bannerTitle = 34,
	bannerSub = 18,
	ptLabel = 20,
	ptValue = 40,
	ptNext = 20,
	cardHead = 18,
	cardReward = 29,
	cardCase = 20,
	cardFoot = 16,
	statLabel = 17,
	statValue = 40,
}

-- Полёт монет при Claim (как монеты в HUD — ra/hud/CoinBank): веер вверх, дугой в монету валютной плашки.
TasksConfig.Fly = { pop = 0.16, fly = 0.5, stagger = 0.06, fan = 30, fanR = 90, min = 5, max = 10, size = 54 }

return TasksConfig
