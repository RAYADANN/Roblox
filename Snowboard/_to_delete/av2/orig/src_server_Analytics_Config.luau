--!strict
-- Analytics/Config (coder analytics, 14.11): все имена событий, шаги воронок, белые списки и лимиты аналитики.
-- Лимиты Roblox (create.roblox.com/docs/production/analytics/event-types, 14.11): запросов в минуту на игру
-- 120 + 20 × CCU; кастомных eventName ≤ 100; воронок ≤ 10 (шагов ≤ 100); customFields ≤ 3 (CustomField01..03),
-- 8000 комбинаций значений → дальше «Other»; economy itemSku > 100 → «Other», transactionType > 20 → «Other».
-- Новое событие / шаг — только здесь (имя) + вызов в сервисе; см. docs/analytics.md «Как добавить событие».
local Config = {}

Config.Enabled = true -- общий выключатель (false → ничего не логируется и не печатается)
Config.StudioPrint = true -- Studio: вместо отправки — print "[Analytics] …" в Output (Roblox не принимает события из Studio)
Config.Currency = "Cash"

-- Бюджет на игрока (токены): ёмкость и пополнение в минуту. 20/мин = доля игрока в лимите 120 + 20 × CCU.
-- Важные события (онбординг, экономика, покупки, выход) тратят до нуля, обычные — только пока остаётся Reserve.
Config.Budget = { Capacity = 40, PerMinute = 20, Reserve = 10 }
Config.RepeatGap = 2 -- с: то же самое кастом-событие с теми же полями чаще — отбрасывается
Config.ClientMax = { Count = 30, Window = 10 } -- C→S AnalyticsClient: не больше 30 сообщений за 10 с на игрока
Config.DistinctCap = 48 -- свободное значение (вкладка, id окна): после стольких разных — «Other» (кардинальность)

-- A) Онбординг: шаг → номер (один раз на игрока навсегда, маска в профиле Data.AnalyticsOnb).
Config.Onboarding = {
	"Joined", "LoadingDone", "LobbySpawned", "TutorialTurn", "TutorialJump", "TutorialSpin", "TutorialFlip",
	"TutorialUber", "TutorialDone", "FirstRunFinished", "FirstShopOpen", "FirstPurchaseCash", "SecondRun",
	"FirstZoneUnlock", "FirstRobuxPrompt", "FirstRobuxPurchase",
	-- onboarding v3 (17.11): UI spotlight for newcomers (happens between 3 LobbySpawned and 4 TutorialTurn in time;
	-- numbers only appended — already sent steps keep theirs)
	"UiPlayTap", "UiStartPick", "UiGo",
	-- ride tutorial (18.11): the TUCK hint after TURN (sent by name; appended — order of the others untouched)
	"TutorialTuck",
}
-- client kind "Tutorial" with a = one of these names → that onboarding step (Analytics/ClientEvents)
Config.OnboardingUi = { UiPlayTap = true, UiStartPick = true, UiGo = true, TutorialTuck = true }
Config.TutorialSteps = { "TutorialTurn", "TutorialJump", "TutorialSpin", "TutorialFlip", "TutorialUber", "TutorialDone" }

-- B) Повторяемые воронки (funnelSessionId). Имя воронки → шаги по порядку.
Config.Funnels = {
	Run = { "Entry", "StartChosen", "Riding", "FirstTrick", "FirstUber", "RunOver", "Results", "Next" },
	RobuxPurchase = { "ShopOpen", "TabView", "ProductPrompted", "Purchased" },
	CaseOpen = { "CaseView", "ContentsView", "Open", "Reveal" },
}

-- E) Кастом-события (имена фиксированы: лимит 100 имён на игру).
Config.Events = {
	Exit = "Exit", -- phase, duration bucket, runs bucket (value = минуты сессии)
	ExitInfo = "ExitInfo", -- tutorial Done/NotDone, device, level bucket
	Session = "SessionStart", -- device, NewPlayer/Returning, level bucket
	Window = "WindowOpen", -- window id, source, device
	Tab = "ShopTab", -- shop kind, tab
	Prompt = "RobuxPrompt", -- key, source, device
	Purchase = "RobuxPurchase", -- key, source (value = цена R$)
	Cancel = "RobuxCancel", -- key, source
	Offer = "LimitedOffer", -- Shown | Bought | Closed
	FreeBoard = "FreeBoard", -- Claimed | NotInGroup | NotConfigured | Owned | Busy
	SecretPity = "SecretGuarantee", -- item id (value = кол-во гарантий в открытии)
	Crash = "Crash", -- crashType, zone, device
	Uber = "Uber", -- uber name (первый Uber заезда)
	Record = "Record", -- kind (Style/Time/Cash/Distance/Combo), zone
	Revive = "Revive", -- Token | Robux | Studio, revive number
	Setting = "Setting", -- Ghost | Music, value
	NoCash = "NoCash", -- action (BuyBoard/BuyItem/UnlockStart/OpenCase/Weekly), item category
	RunEnd = "RunEnd", -- outcome, zone, distance bucket (value = Cash заезда)
}

-- Белые списки клиентских значений
Config.Devices = { Touch = true, Keyboard = true, Gamepad = true }
Config.Windows = {
	Boards = true, Shop = true, CashShop = true, Daily = true, Zones = true, Settings = true, Locker = true,
	Play = true, Offer = true, FreeReward = true, Playtime = true,
}
Config.WindowSources = { HUD = true, LobbyZone = true, Prompt = true, Auto = true, Window = true, DropIn = true }
Config.ShopKinds = { Robux = "Shop", Cash = "CashShop" } -- Base kind → id окна
Config.ShopTabs = { Featured = true, Passes = true, Bundles = true, Weekly = true, Cases = true, Boards = true, Cash = true, Gear = true }
Config.TrickKinds = { Air = true, Grind = true, Bonus = true }
Config.CrashTypes = {
	OverNose = true, OnBack = true, EdgeCatch = true, EdgeCatchHeel = true, EdgeCatchToe = true, Washout = true,
	Impact = true, Fall = true, Generic = true,
}
Config.PromptSources = {
	Shop = true, CashShop = true, Offer = true, Boards = true, Locker = true, Daily = true, Play = true, FreeReward = true,
	LobbyZone = true, World = true, Revive = true, Results = true, Ride = true,
}
Config.Settings = { Ghost = { On = true, Off = true }, Music = { Next = true, Prev = true, Pause = true, Play = true } }

-- Бакеты (кардинальность): верхние границы → подпись
Config.DurationBuckets = { { 60, "<1m" }, { 180, "1-3m" }, { 600, "3-10m" }, { 1800, "10-30m" }, { math.huge, "30m+" } }
Config.RunBuckets = { { 0, "0" }, { 1, "1" }, { 3, "2-3" }, { 10, "4-10" }, { math.huge, "11+" } }
Config.LevelBuckets = { { 1, "1" }, { 3, "2-3" }, { 5, "4-5" }, { 10, "6-10" }, { 20, "11-20" }, { math.huge, "21+" } }
Config.MeterBuckets = { { 100, "<100m" }, { 300, "100-300m" }, { 700, "300-700m" }, { 1500, "700-1500m" }, { math.huge, "1500m+" } }

function Config.Bucket(list: { { any } }, x: number): string
	for _, b in list do
		if x <= b[1] then
			return b[2]
		end
	end
	return "?"
end

return Config
