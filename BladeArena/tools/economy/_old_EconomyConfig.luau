--!strict
-- Экономика (UI v4 этап 5, eco_stage5_backend): валюты, Robux-продукты, геймпассы, дубликаты, Daily Case.
-- Владелец: coder (экономика). Каталог кейсов — CasesConfig, витрина магазина — ShopConfig.
-- ВСЕ id продуктов/пассов — ПЛЕЙСХОЛДЕРЫ (0). Заменить на реальные из Creator Hub до релиза:
--   DevProducts[*].id — Developer Products, GamePasses[*].id — Game Passes.
-- Пока id = 0: в Studio покупка выдаётся сразу без окна оплаты (StudioFakePurchases), в игре — отказ «notConfigured».

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"

local EconomyConfig = {}

-- Валюты профиля: coins (убийства, квесты, дубликаты) и gems (только Robux / награды).
EconomyConfig.Currencies = { "coins", "gems" }

-- Дубликат из кейса → монеты (по редкости выпавшего предмета). ПРЕДЛОЖЕНИЕ, ждёт решения Daniil.
EconomyConfig.DuplicateCoins = {
	Common = 150,
	Rare = 400,
	Epic = 800,
	Legendary = 1500,
	Mythic = 4000,
} :: { [string]: number }

-- Скин из кейса для ножа, которого у игрока нет: true — нож открывается вместе со скином
-- (иначе скин бесполезен). Ножи ивентов (source Unobtainable) так не открываются. ВОПРОС Daniil.
EconomyConfig.GrantKnifeWithSkin = true

-- Бесплатный Daily Case: +amount раз в сутки (граница — resetUtcHour по UTC). Пропущенные дни не копятся.
-- autoGrant = false (этап 6, задания): бесплатный Daily Case выдаётся за 5 Daily-квестов (QuestConfig.Daily), а не сам
-- при входе — как в RA («Claim 5 quests for a free Daily Case»). true — вернуть прежнюю автовыдачу.
EconomyConfig.DailyCase = { caseId = "Rookie", amount = 1, resetUtcHour = 0, autoGrant = false }

-- Множитель монет от пасса 2× Coins — только для этих источников (RA: убийства, победы, квесты, Daily).
EconomyConfig.DoubleCoinsMultiplier = 2
EconomyConfig.DoubledSources = { Kill = true, Win = true, Quest = true, Daily = true } :: { [string]: boolean }

-- VIP: +10 % к пакетам гемов, тег в чате, значок в таблице (атрибут Player VIP).
EconomyConfig.VipGemBonus = 0.10
EconomyConfig.VipChatTag = { text = "[★ VIP ★]", color = "#FFCE6D" }

-- Game Passes. giftProduct — Developer Product «подарить пасс» (у Roblox пасс подарить нельзя:
-- подарок = флаг passes[name] в профиле получателя, работает так же, как купленный пасс).
EconomyConfig.GamePasses = {
	DoubleCoins = { id = 0, robux = 249, giftProduct = "GiftDoubleCoins" },
	VIP = { id = 0, robux = 199, giftProduct = "GiftVIP" },
} :: { [string]: { id: number, robux: number, giftProduct: string } }

-- Developer Products: ключ → { id, robux }. robux — только для подписи цены в UI (настоящую цену задаёт Creator Hub).
-- Каждый ключ используется ровно одним предложением ShopConfig (кроме Limited*: по тиру редкости).
EconomyConfig.DevProducts = {
	-- гемы (ShopConfig.GemPacks)
	GemPouch = { id = 0, robux = 25 },
	GemStack = { id = 0, robux = 119 },
	GemPile = { id = 0, robux = 199 },
	GemSack = { id = 0, robux = 399 },
	GemChest = { id = 0, robux = 599 },
	GemVault = { id = 0, robux = 1299 },
	GemHoard = { id = 0, robux = 2999 },
	-- Limited: один продукт на тир редкости, какой скин — из намерения покупки (pending)
	LimitedMythic = { id = 0, robux = 199 },
	LimitedLegendary = { id = 0, robux = 79 },
	LimitedEpic = { id = 0, robux = 49 },
	-- Sets (ShopConfig.Sets)
	SetStarlight = { id = 0, robux = 299 },
	SetShadow = { id = 0, robux = 249 },
	SetStorm = { id = 0, robux = 199 },
	SetOpal = { id = 0, robux = 99 },
	SetCrystal = { id = 0, robux = 79 },
	-- Бандлы (Featured)
	BundleCaseStack = { id = 0, robux = 499 },
	BundleStarter = { id = 0, robux = 49 },
	-- Подарок пасса
	GiftDoubleCoins = { id = 0, robux = 249 },
	GiftVIP = { id = 0, robux = 199 },
	-- Battle Pass (UI v4 этап 7, PassConfig.Products; offer "bp:Premium" / "bp:Tier1" / "bp:Tier10").
	-- Пасс сезонный → Developer Product (подарок другу — тот же продукт с giftTo).
	BattlePass = { id = 0, robux = 399 },
	BattlePassTier1 = { id = 0, robux = 29 },
	BattlePassTier10 = { id = 0, robux = 199 },
	-- Ranked Pass (UI v4 этап 8, RankedConfig.Pass; offer "rp:<сезон>"). Сезонный → Developer Product (подарок — тот же).
	RankedPass = { id = 0, robux = 399 },
} :: { [string]: { id: number, robux: number } }

-- Покупки за Robux
EconomyConfig.PendingTtl = 3600 -- с: намерение покупки (что именно брал игрок) живёт час
EconomyConfig.PurchaseCacheSize = 100 -- последние PurchaseId в профиле (идемпотентность ProcessReceipt)
EconomyConfig.SaveConfirmTimeout = 20 -- с: ждём сохранения профиля с PurchaseId, иначе NotProcessedYet (Roblox повторит)
-- Чек без известного намерения (Limited-тир, а предложение уже ушло): компенсация гемами за каждый Robux.
EconomyConfig.FallbackGemsPerRobux = 1
EconomyConfig.StudioFakePurchases = true -- Studio + id = 0: выдать без окна оплаты (проверка UI/логики)

-- Подарки: получатель — друг покупателя (Player:IsFriendsWith); не в сервере — доставка ProfileStore:MessageAsync.
EconomyConfig.GiftRequiresFriend = true

-- Ограничение запросов экономики (на игрока): до N за окно, с.
EconomyConfig.RateLimit = { count = 6, window = 1 }

-- Studio: команды консоли/чата (/gems, /case) и стартовые кейсы для проверки. В игре не действует.
EconomyConfig.StudioGrantCases = { Rookie = 3 } :: { [string]: number }

return EconomyConfig
