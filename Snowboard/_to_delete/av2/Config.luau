--!strict
-- Analytics/Config (coder analytics, 14.11; v2 19.11): все имена событий, шаги воронок, белые списки и лимиты аналитики.
-- Лимиты Roblox (create.roblox.com/docs/production/analytics/event-types, 14.11): запросов в минуту на игру
-- 120 + 20 × CCU; кастомных eventName ≤ 100; воронок ≤ 10 (шагов ≤ 100); customFields ≤ 3 (CustomField01..03),
-- 8000 комбинаций значений → дальше «Other»; economy itemSku > 100 → «Other», transactionType > 20 → «Other».
-- Новое событие / шаг — только здесь (имя) + вызов в сервисе; см. docs/analytics.md «Как добавить событие».
local Config = {}

Config.Enabled = true -- общий выключатель (false → ничего не логируется и не печатается)
Config.StudioPrint = true -- Studio: вместо отправки — print "[Analytics] …" в Output (Roblox не принимает события из Studio)
Config.StudioPrintWhere = true -- Studio: печатать и смену «где игрок» (Where, не событие — только состояние для Leave)
Config.Currency = "Cash"

-- Бюджет на игрока (токены): ёмкость и пополнение в минуту. 20/мин = доля игрока в лимите 120 + 20 × CCU.
-- Важные события (онбординг, экономика, покупки) тратят до нуля, обычные — только пока остаётся Reserve.
-- Критичные (Leave, FirstSession) бюджет не проверяют: одно на выход игрока.
Config.Budget = { Capacity = 40, PerMinute = 20, Reserve = 10 }
Config.RepeatGap = 2 -- с: то же самое кастом-событие с теми же полями чаще — отбрасывается
Config.ClientMax = { Count = 30, Window = 10 } -- C→S AnalyticsClient: не больше 30 сообщений за 10 с на игрока
Config.WhereMax = { Count = 20, Window = 10 } -- C→S kind Where (своё окно, не съедает ClientMax)
Config.DistinctCap = 48 -- свободное значение (вкладка, id окна): после стольких разных — «Other» (кардинальность)

-- A) Онбординг v2 (19.11, Daniil: «на каком шаге игрок реально уходит»). СТРОГО по времени и ТОЛЬКО шаги, которые
-- проходит каждый игрок, если не ушёл. Один раз на игрока навсегда (маска Data.AnalyticsV2.Mask). Шаг N, пришедший
-- раньше какого-то шага < N (игрок его пропустил), закрывает пропущенные (как и сам Roblox) + custom «Skip»
-- (f1 = пропущенный шаг, f2 = шаг, который его закрыл) — воронка не рвётся, пропуск виден.
Config.Onboarding = {
	"Joined", -- 1  профиль загружен (сервер)
	"LoadingDone", -- 2  2D-экран загрузки ушёл: началась кат-сцена пролёта (или вход без неё)
	"LobbyControl", -- 3  кат-сцена кончилась, управление дано, персонаж в лобби
	"PlayOpen", -- 4  открыл меню PLAY (кнопка HUD / арка DROP IN / прожектор новичка)
	"Go", -- 5  нажал GO! — сервер принял старт (PlayService) или вход на склон пешком (RunManager drop-in)
	"RideStarted", -- 6  первый заезд начался (RunManager: RideState Riding)
	"TutorialTurn", -- 7  туториал заезда: TURN выполнен
	"TutorialJump", -- 8  JUMP
	"TutorialSpin", -- 9  SPIN (короткий полёт → пропуск, закрывается шагом 12 + Skip)
	"TutorialFlip", -- 10 FLIP (так же)
	"TutorialUber", -- 11 UBER (так же)
	"TutorialDone", -- 12 «YOU'RE READY», TutorialDone = true
	"Run1End", -- 13 конец заезда, в котором закончился туториал (крах / финиш / R)
	"Run2Start", -- 14 старт следующего заезда
	"Run2End", -- 15 2-й заезд (считая от заезда с туториалом) закончен
	"Run3End", -- 16
	"Run5End", -- 17
	"Run10End", -- 18
}
-- RunNEnd: N заездов закончено, считая заезд, в котором закончился туториал (Data.AnalyticsV2.RunBase)
Config.RunEndSteps = { { 1, "Run1End" }, { 2, "Run2End" }, { 3, "Run3End" }, { 5, "Run5End" }, { 10, "Run10End" } }
-- client kind "Tutorial": a = "1".."6" (Tutorial.STEP TURN..READY) → эти шаги; "TuckShown" / "TuckHeld" → TuckHint
Config.TutorialSteps = { "TutorialTurn", "TutorialJump", "TutorialSpin", "TutorialFlip", "TutorialUber", "TutorialDone" }

-- B) Повторяемые воронки (funnelSessionId). Имя воронки → шаги по порядку.
Config.Funnels = {
	Run = { "Entry", "StartChosen", "Riding", "FirstTrick", "FirstUber", "RunOver", "Results", "Next" },
	RobuxPurchase = { "ShopOpen", "TabView", "ProductPrompted", "Purchased" },
	CaseOpen = { "CaseView", "ContentsView", "Open", "Reveal" },
}

-- E) Кастом-события (имена фиксированы: лимит 100 имён на игру).
Config.Events = {
	Leave = "Leave", -- v2: ГЛАВНОЕ. Where / Runs (заездов за сессию) / New|Returning (value = секунды сессии)
	FirstSession = "FirstSession", -- v2: только новичок, на выходе: последний шаг онбординга / Runs / устройство (value = с)
	Skip = "Skip", -- v2: пропущенный шаг: шаг / чем закрыт; Guide (прожектор новичка SKIP) / шаг прожектора
	TuckHint = "TuckHint", -- v2: Shown | Held | NoHint (подсказка TUCK туториала заезда)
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
	RunEnd = "RunEnd", -- v2: Reason (Crash/Finish/Restart/Quit/Lobby/Replay/Timeout/Reset) / № заезда сессии / карта (value = с)
}

-- RunManager cancel(why) → RunEnd Reason
Config.CancelReasons = { left = "Lobby", play = "Replay", timeout = "Timeout", ["new character"] = "Reset" }
Config.OutcomeReasons = { Finish = "Finish", Crash = "Crash", Abort = "Restart" }

-- «Где игрок» (Leave.Where). Клиент шлёт kind Where при смене; сервер сверяет с RideState (RunManager) и белым списком.
Config.Where = {
	Loading = true, Cutscene = true, -- до управления (сервер ставит сам, если клиент молчит)
	Lobby = true, PlayMenu = true, Shop = true, CashShop = true, Case = true, Boards = true, Locker = true, Daily = true,
	Zones = true, Settings = true, Offer = true, FreeReward = true, Playtime = true, OtherWindow = true,
	Starting = true, Returning = true, -- перелёт на старт / затемнение наверх
	Riding = true, Crashed = true, ReviveOffer = true, Results = true,
	["Tut:Turn"] = true, ["Tut:Tuck"] = true, ["Tut:Jump"] = true, ["Tut:Spin"] = true, ["Tut:Flip"] = true,
	["Tut:Uber"] = true, ["Tut:Ready"] = true, ["Tut:Ride"] = true, -- туториал заезда (Ride = между подсказками)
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
Config.GuideSteps = { Play = true, Start = true, Go = true } -- прожектор новичка (ui/onboarding): шаг, на котором SKIP

-- Бакеты (кардинальность): верхние границы → подпись
Config.DurationBuckets = { { 60, "<1m" }, { 180, "1-3m" }, { 600, "3-10m" }, { 1800, "10-30m" }, { math.huge, "30m+" } }
Config.RunBuckets = { { 0, "0" }, { 1, "1" }, { 3, "2-3" }, { 9, "4-9" }, { math.huge, "10+" } }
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
