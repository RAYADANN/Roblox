--!strict
-- Экономика (UI v4 этап 5, eco_stage5_backend): валюты, Robux-продукты, геймпассы, дубликаты, Daily Case.
-- Владелец: coder (экономика). Каталог кейсов — CasesConfig, витрина магазина — ShopConfig.
-- economy_v1 (30.11, docs/economy_v1.md): цены Robux — как в RA. id = 0 → продукт ещё не создан в Creator Hub
-- (Open Cloud: нужны права developer-product:write / game-pass:write — см. docs/reports/economy_v1.md).
--   DevProducts[*].id — Developer Products, GamePasses[*].id — Game Passes.
-- Пока id = 0: в Studio покупка выдаётся сразу без окна оплаты (StudioFakePurchases), в игре — отказ «notConfigured».

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"

local EconomyConfig = {}

-- Валюты профиля: coins (убийства, квесты, дубликаты) и gems (только Robux / награды).
EconomyConfig.Currencies = { "coins", "gems" }

-- Дубликат из кейса → монеты (по редкости выпавшего предмета). economy_v1: возврат ≈ 36 % цены Rookie, ≈ 20 % Crown.
EconomyConfig.DuplicateCoins = {
	Common = 150,
	Rare = 400,
	Epic = 800,
	Legendary = 1500,
	Mythic = 4000,
} :: { [string]: number }

-- Скин из кейса для ножа, которого у игрока нет: true — нож открывается вместе со скином
-- (иначе скин бесполезен). Ножи ивентов (source Unobtainable) так не открываются. economy_v1: оставлено true —
-- ножи дешёвые (Common), а скин без ножа игрок не наденет.
EconomyConfig.GrantKnifeWithSkin = true

-- ui-freeskin 01.12 (RA «FREE EPIC SKIN»): окно «3 шага» — лайк игры (доверительно), избранное, вступить в группу.
-- Награда — Epic, которого нет в Robux-скинах, пассе и витринах: Dragon@Firework (самая богатая модель без эффекта:
-- 15 деталей, 13 Neon, 11 анимаций — docs/economy_v1.md). Нож Dragon открывается вместе со скином (GrantKnifeWithSkin).
-- Сервер проверяет при Claim только группу (Player:IsInGroupAsync) и флаг профиля freeSkin; лайк/избранное
-- Roblox сервером проверить не даёт. LikeDelay — сек после CHECK, пока шаг «лайк» засчитается (как RA).
EconomyConfig.FreeSkin = {
	skin = "Dragon@Firework",
	groupId = 435795083,
	groupName = "J-inx Games",
	likeDelay = 4,
}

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
	DoubleCoins = { id = 0, robux = 299, giftProduct = "GiftDoubleCoins" }, -- econ-audit 30.11: RA live 299 (на скрине 22.11 было 249, RA подняли 23.11)
	VIP = { id = 0, robux = 249, giftProduct = "GiftVIP" }, -- econ-audit 30.11: RA live 249 (скрин 22.11 — 199)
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
	-- Robux-скины (RobuxSkins): свой продукт на скин — витрина лобби и Shop → Limited продают один и тот же продукт.
	Skin_Dragon_Toxic = { id = 0, robux = 199 },
	Skin_Fang_SpiderQueen = { id = 0, robux = 199 },
	Skin_Tanto_ChristmasTree = { id = 0, robux = 199 },
	Skin_Dragon_JingleBells = { id = 0, robux = 199 },
	Skin_Dragon_Sakura = { id = 0, robux = 199 },
	Skin_RoyalStiletto_Unicorn = { id = 0, robux = 79 },
	Skin_Tactical_Ripper = { id = 0, robux = 79 },
	Skin_Kunai_Whirlwind = { id = 0, robux = 79 },
	-- (запасные, economy_v1 не использует: у каждого Robux-скина свой продукт выше; в Creator Hub НЕ создавать)
	LimitedMythic = { id = 0, robux = 199 },
	LimitedLegendary = { id = 0, robux = 79 },
	LimitedEpic = { id = 0, robux = 49 },
	-- Sets (ShopConfig.Sets)
	SetStarlight = { id = 0, robux = 399 },
	SetShadow = { id = 0, robux = 299 },
	SetStorm = { id = 0, robux = 99 },
	SetOpal = { id = 0, robux = 79 },
	SetCrystal = { id = 0, robux = 79 },
	-- Бандлы (Featured)
	BundleCaseStack = { id = 0, robux = 549 }, -- econ-audit: RA Case Stack live 549 (скрин — 499)
	BundleStarter = { id = 0, robux = 39 }, -- econ-audit: RA Starter Kit R$39 (состав у RA — нет данных)
	-- Подарок пасса
	GiftDoubleCoins = { id = 0, robux = 299 },
	GiftVIP = { id = 0, robux = 249 },
	-- Battle Pass (UI v4 этап 7, PassConfig.Products; offer "bp:Premium" / "bp:Tier1" / "bp:Tier10").
	-- Пасс сезонный → Developer Product (подарок другу — тот же продукт с giftTo).
	BattlePass = { id = 0, robux = 399 },
	BattlePassTier1 = { id = 0, robux = 29 },
	BattlePassTier10 = { id = 0, robux = 199 },
	-- Ranked Pass (UI v4 этап 8, RankedConfig.Pass; offer "rp:<сезон>"). Сезонный → Developer Product (подарок — тот же).
	RankedPass = { id = 0, robux = 399 },
} :: { [string]: { id: number, robux: number } }

-- Robux-скины (economy_v1, решение Daniil 30.11): самые «вау» скины продаются ТОЛЬКО за Robux — не выпадают из кейсов,
-- не дают их пасс и монеты. Где купить: витрины лобби (offer "stand:<id>") и Shop → Limited (ротация 3 из этого списка,
-- offer "limited:<id>"). У каждого свой Developer Product: DevProducts["Skin_<Knife>_<Skin>"] (цена как Limited в RA:
-- Mythic R$199, Legendary R$79). В Loadout у них source = Unobtainable с подписью RobuxSkinNote.
EconomyConfig.RobuxSkins = {
	"Dragon@Toxic", -- Mythic
	"Fang@SpiderQueen", -- Mythic
	"Tanto@ChristmasTree", -- Mythic
	"Dragon@JingleBells", -- Mythic
	"Dragon@Sakura", -- Mythic
	"RoyalStiletto@Unicorn", -- Legendary
	"Tactical@Ripper", -- Legendary
	"Kunai@Whirlwind", -- Legendary
} :: { string }
EconomyConfig.RobuxSkinNote = "Robux exclusive · lobby stands & Shop"

-- Витрины лобби BladeHub: ЧТО стоит на витринах, по порядку Stand_1, Stand_2, … (строитель расставляет по этому списку,
-- код читает отсюда — атрибут PriceKind больше не решает). "Knife@Skin" — Robux-скин из RobuxSkins;
-- "case:<id>" — кейс (кнопка открывает страницу Cases; сейчас кейсов в лобби нет — решение Daniil 30.11). Скинов за монеты/гемы на витринах нет (решение Daniil 30.11).
EconomyConfig.LobbyStands = {
	"Dragon@Toxic",
	"Fang@SpiderQueen",
	"Tanto@ChristmasTree",
	"Dragon@JingleBells",
	"Dragon@Sakura",
	"RoyalStiletto@Unicorn",
	"Tactical@Ripper",
	"Kunai@Whirlwind",
	-- stands_fix 30.11: кейсы убраны из лобби (Stand_9/10 → ServerStorage._Lobby_removed); "case:<id>" код ещё понимает
} :: { string }

local robuxSet: { [string]: boolean } = {}
for _, id in EconomyConfig.RobuxSkins do
	robuxSet[id] = true
end
function EconomyConfig.isRobuxSkin(id: string): boolean
	return robuxSet[id] == true
end
-- Ключ Developer Product Robux-скина: "Dragon@Toxic" → "Skin_Dragon_Toxic".
function EconomyConfig.skinProduct(id: string): string
	return "Skin_" .. (string.gsub(id, "@", "_"))
end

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
