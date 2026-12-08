# Аналитика — Snowboard Universe (coder analytics, 14.11)

Встроенный Roblox **AnalyticsService**. Данные: **Creator Hub → Creations → Snowboard Universe → Monetization/Engagement → Analytics**
(разделы *Onboarding*, *Funnels*, *Economy*, *Progression*, *Custom Events*). События уходят только с сервера и только
в опубликованной игре; в Studio вместо отправки — строка `[Analytics] …` в Output. Данные в дашборде появляются с
задержкой (обычно несколько часов), полные KPI — когда игра набирает >10 DAU 7 дней подряд.

## Код
| Файл | Что |
|---|---|
| `src/server/Services/AnalyticsService.luau` | ядро: pcall, троттлинг, Studio-лог, онбординг, воронки, экономика, прогресс, кастом |
| `src/server/Analytics/Config.luau` | **все имена** событий/шагов, белые списки, бакеты, лимиты, флаг `Enabled` |
| `src/server/Analytics/Hooks.luau` | доменные вызовы (`RunRiding`, `Prompt`, `Purchased`, `Window`, выход …) |
| `src/server/Analytics/ClientEvents.luau` | Zap `AnalyticsClient` (C→S): валидация + лимит 30 сообщений / 10 с |
| `src/client/Analytics.luau`, `AnalyticsHooks.luau`, `AnalyticsBoot.client.luau` | клиент: окна, вкладки, туториал, трюк, крах, промпт, настройки |

Точечные вставки (строка с пометкой `analytics`): RunManager, PlayService, EconomyService, CaseService, CosmeticService,
WeeklyShopService, ProductService, ProgressionService, FxRelayService, QuestService, PlaytimeService, DataService
(поле профиля `AnalyticsOnb`), клиент: WindowStore (`from(src)` / `source()`), UiRoot, LobbyInteract, FreeRewardKiosk,
RunClient/Shop, Audio/MusicPlayer, ui/CaseOpening, ui/windows/Shop/Base.

## Лимиты Roblox (сверено с create.roblox.com/docs/production/analytics/event-types, 14.11)
- Запросов в минуту на игру: **120 + 20 × CCU** → бюджет игрока: 40 токенов, +20/мин; обычные события не тратят последние 10
  (важные — онбординг, экономика, покупки, выход — тратят до нуля). Повтор того же кастом-события с теми же полями < 2 с — отброшен.
- Кастом-событий (имён) ≤ 100 — у нас 18. Воронок ≤ 10 — у нас 3 + онбординг. Шагов ≤ 100.
- customFields: 3 поля (`CustomField01..03`), значения — строки; > 8000 комбинаций → «Other». Поэтому всё — из
  ограниченных наборов (id окон/товаров/кейсов, бакеты), никаких userId и сырых чисел.
- Economy: itemSku > 100 → «Other», transactionType > 20 → «Other». У нас ~90 SKU (доски/предметы/старты/кейсы/витрина).

Во всех воронках и большинстве событий поле 3 = устройство (`Touch` / `Keyboard` / `Gamepad`).

## A) Onboarding (раздел Onboarding) — один раз на игрока навсегда
Маска в профиле `Data.AnalyticsOnb`. Старые профили (были заезды) помечены пройденными — не портят воронку.
| # | Шаг | Когда |
|---|---|---|
| 1 | Joined | профиль загружен |
| 2 | LoadingDone | экран загрузки закрыт |
| 3 | LobbySpawned | персонаж в лобби после загрузки |
| 4–8 | TutorialTurn / Jump / Spin / Flip / Uber | шаг сценарного туториала пройден |
| 9 | TutorialDone | «YOU'RE READY» (TutorialDone = true) |
| 10 | FirstRunFinished | первый заезд закончен (крах или финиш) |
| 11 | FirstShopOpen | первое окно ROBUX SHOP или CASH SHOP |
| 12 | FirstPurchaseCash | первая трата Cash (любая) |
| 13 | SecondRun | старт второго заезда |
| 14 | FirstZoneUnlock | первый купленный старт/карта |
| 15 | FirstRobuxPrompt | первое окно покупки за Robux |
| 16 | FirstRobuxPurchase | первая покупка за Robux |
| 17 | UiPlayTap | онбординг v3: новичок нажал PLAY под прожектором (по времени — между 3 и 4) |
| 18 | UiStartPick | онбординг v3: выбрал Main Line в меню PLAY |
| 19 | UiGo | онбординг v3: нажал GO! (дальше шаги 4–9 туториала заезда) |
| 20 | TutorialTuck | туториал заезда: удержал Tuck ~1 с (подсказка после TURN; клиент шлёт kind Tutorial с именем) |

**Вопросы:** где теряем новичков (загрузка? шаг туториала? не дошли до 2-го заезда?), сколько % новичков вообще видят
магазин и Robux-окно, какой % конвертируется в первую покупку. Логирование шага автоматически закрывает пропущенные
предыдущие, поэтому шаги 11–16 идут не строго по порядку — смотреть каждый шаг как «% игроков дошли».

## B) Funnels (раздел Funnels, повторяемые, `funnelSessionId`)
**Run** — цикл заезда: `1 Entry` (f1 = PlayMenu | DropIn | Again) → `2 StartChosen` (f1 = Play | DropIn, f2 = линия)
→ `3 Riding` (f1 = карта) → `4 FirstTrick` (f1 = Air | Grind | Bonus) → `5 FirstUber` (f1 = Uber) → `6 RunOver`
(f1 = Crash | Finish | Abort) → `7 Results` → `8 Next` (f1 = Again | Lobby).
Возрождение — отдельное событие `Revive` (не шаг: после него заезд продолжается).
*Вопросы:* открыв PLAY, выбирают ли старт; какая доля заездов доходит до трюка/Uber; играют ли ещё раз (Again) или уходят в лобби.

**RobuxPurchase** — `1 ShopOpen` (окно ROBUX SHOP, f1 = источник) → `2 TabView` (f1 = вкладка) → `3 ProductPrompted`
(f1 = ключ товара, f2 = источник) → `4 Purchased`. Закрыл магазин, не нажав «купить» — сессия закрыта.
Покупки вне магазина (зоны лобби, оффер, Revive) — в кастом-событиях RobuxPrompt / RobuxPurchase / RobuxCancel.
*Вопросы:* сколько открывших магазин смотрят вкладки, жмут купить, и сколько из нажавших платят (отказ = цена/товар).

**CaseOpen** — `1 CaseView` (вкладка Cases, f1 = Robux | Cash магазин) → `2 ContentsView` (f1 = кейс) → `3 Open`
(f1 = кейс, f2 = «x10 Cash» / «x1 Robux») → `4 Reveal` (f1 = кейс, f2 = лучшая редкость). *Вопросы:* смотрят ли
содержимое перед открытием, досматривают ли рулетку, какие кейсы открывают.

## C) Economy (раздел Economy, валюта `Cash`)
| Source (откуда Cash) | transactionType | itemSku |
|---|---|---|
| заезд (без костей) | Gameplay | `Run` (f1 исход, f2 карта) |
| кости в заезде | Gameplay | `Bones` |
| задания | Gameplay | `Quest.Daily` / `Quest.Weekly` / `Quest.Chain` |
| ежедневная награда | TimedReward | `Daily` (f1 «Day N») |
| награда за время | TimedReward | `Playtime` (f1 id слота) |
| уровень | Gameplay | `LevelUp` (f1 уровень) |
| возврат за дубль кейса | Gameplay | `CaseRefund` (f1 кейс) |
| Cash-пак за Robux | IAP | `Cash.1` … `Cash.4` |
| Cash из Robux-товаров (бонус набора, компенсация дубля) | IAP | `RobuxBonus` (f1 ключ) |

| Sink (куда Cash) | transactionType | itemSku |
|---|---|---|
| доска | Shop | `Board.<Id>` (f1 редкость) |
| косметика | Shop | `Item.<Id>` (f1 редкость) |
| кейс | Shop | `Case.<Id>` (f1 x1/x3/x10) |
| старт / карта | Shop | `Start.<карта>.<линия>` |
| витрина недели | Shop | `Weekly.<Id>` |
FREE-доска за группу Cash не даёт — событие `FreeBoard`. Robux в economy не пишется (не внутренняя валюта).
*Вопросы:* баланс источников и стоков, на что реально тратят, сколько Cash приносит заезд vs задания vs Robux.

## D) Progression (раздел Progression)
- `PlayerLevel` — Complete на каждом новом уровне (level = номер).
- `Map<N>` — открытый старт карты N (level = номер старта, имя = линия).

## E) Custom Events (раздел Custom Events; value — число, поля f1..f3)
| Событие | value | f1 / f2 / f3 | Вопрос |
|---|---|---|---|
| `Exit` | минуты сессии | фаза выхода (`Lobby` / `Riding` / `Crashed` / `Results` / `Window:<id>`) / длительность (<1m, 1-3m, 3-10m, 10-30m, 30m+) / заездов (0, 1, 2-3, 4-10, 11+) | где и когда уходят |
| `ExitInfo` | 1 | TutorialDone / TutorialNotDone / устройство / уровень-бакет | кто уходит |
| `SessionStart` | 1 | устройство / New / Returning / уровень-бакет | доли устройств, новички |
| `WindowOpen` | 1 | окно (Shop, CashShop, Locker, Boards, Daily, Playtime, Play, Offer, FreeReward, Settings, Zones) / источник (HUD, LobbyZone, Prompt, Auto, Window, DropIn) / устройство | какие окна открывают и откуда |
| `ShopTab` | 1 | Robux / Cash / вкладка | что смотрят в магазинах |
| `RobuxPrompt` | 1 | ключ товара / источник (окно, LobbyZone, Ride, Results, Revive) / устройство | что хотят купить |
| `RobuxPurchase` | цена R$ | ключ / источник / устройство | что покупают |
| `RobuxCancel` | 1 | ключ / источник / устройство | от чего отказываются |
| `LimitedOffer` | 1 | Shown / Bought / Closed (+ источник) | работает ли оффер |
| `FreeBoard` | 1 | Claimed / NotInGroup / NotConfigured / Owned / Busy / устройство | вступают ли в группу |
| `SecretGuarantee` | кол-во | выпавшая доска | как часто срабатывает гарантия |
| `Crash` | 1 | тип краха / карта / устройство | от чего падают |
| `Uber` | 1 | Uber / карта / устройство (первый в заезде) | какие Uber делают |
| `Record` | 1 | Style / Time / Cash / Distance / Combo / карта | частота рекордов |
| `Revive` | 1 | Token / Robux / Studio / номер / карта | покупают ли возрождение |
| `Setting` | 1 | Ghost On/Off, Music Next/Prev/Pause/Play | настройки |
| `NoCash` | 1 | действие (BuyBoard / BuyItem / UnlockStart / OpenCase / Weekly) / что / устройство | где не хватает денег |
| `RunEnd` | Cash заезда | исход / карта / дистанция-бакет | качество заездов |

## Studio-проверка
Play → Output: `[Analytics] onboarding …`, `funnel Run …`, `economy …`, `custom …`. `(throttled)` = отброшено бюджетом.
В Studio маска онбординга из профиля не используется (шаги видны каждый Play). Выключить всё: `Config.Enabled = false`;
только убрать печать: `Config.StudioPrint = false`.

## Для contracts.md — «Аналитика: как добавить событие» (вносит lead)
- Вызывать только серверный `AnalyticsService` (`require(Services.AnalyticsService)`), никогда Roblox AnalyticsService
  напрямую и никогда с клиента. Вызовы не yield'ят и сами в pcall — ставить строкой после успешного действия (после `Mutate`).
- Кастом-событие: имя добавить в `Analytics/Config.Events` (лимит 100 имён на игру), вызвать
  `Analytics.Custom(player, Config.Events.X, value, f1, f2, f3, important?)`. Поля — только из ограниченных наборов
  (id из конфигов, бакеты `Config.Bucket`), без userId/сырых чисел.
- Деньги: каждое новое начисление/списание Cash → `Analytics.Cash(player, "Source"|"Sink", amount, txType, itemSku, f1?)`,
  txType — имя `Enum.AnalyticsEconomyTransactionType` (Gameplay, Shop, IAP, TimedReward, Onboarding, ContextualPurchase).
- Шаг воронки: добавить в `Config.Funnels.<Имя>` (по порядку), вызвать `Analytics.Funnel(player, имя, шаг, fresh?, f1, f2)`.
  Шаг онбординга — только в конец `Config.Onboarding` (номера уже отправленных шагов не менять).
- Клиентский шаг: значение `kind` в `net.zap` (`AnalyticsClient`) → `zap net.zap` → белый список и обработка в
  `Analytics/ClientEvents` → вызов `Client.Analytics.Send(kind, a, b)` на клиенте.
- Окно, открытое не с HUD: `WindowStore.from("<источник>").open(id, args)`.
- Обновить таблицы в этом документе.
