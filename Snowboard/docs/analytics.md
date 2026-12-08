# Аналитика — Snowboard Universe (coder analytics, 14.11; **v2 — 19.11.2026**)

Встроенный Roblox **AnalyticsService**. Данные: **Creator Hub → Creations → Snowboard Universe → Monetization/Engagement → Analytics**
(разделы *Onboarding*, *Funnels*, *Economy*, *Progression*, *Custom Events*). События уходят только с сервера и только
в опубликованной игре; в Studio вместо отправки — строка `[Analytics] …` в Output. Данные в дашборде появляются с
задержкой (обычно несколько часов), полные KPI — когда игра набирает >10 DAU 7 дней подряд.

> **Analytics v2 — код от 19.11.2026.** Онбординг-воронка с 17.11 по день публикации v2 испорчена (шаги шли не по
> времени, Roblox закрывал «пропущенные» → шаги 1–16 раздуты, 89 % «FirstRobuxPurchase» — ложь). **Смотреть дашборд
> только с даты публикации v2**: _____ (Daniil, впиши дату, когда опубликуешь; до неё данные не сравнивать).
> В Creator Hub при диапазоне дат через смену шагов будет предупреждение «step update» — это оно, ставь дату начала = дата публикации.

## Код
| Файл | Что |
|---|---|
| `src/server/Services/AnalyticsService.luau` | ядро: pcall, троттлинг, Studio-лог, онбординг (по порядку, Skip), воронки, экономика, прогресс, кастом |
| `src/server/Analytics/Config.luau` | **все имена** событий/шагов, белые списки (`Where`), бакеты, лимиты, флаги `Enabled` / `StudioPrint` / `StudioPrintWhere` |
| `src/server/Analytics/Hooks.luau` | доменные вызовы (`RunRiding`, `RunEnded`, `RunCancelled`, `Prompt`, `Purchased`, `Window` …) |
| `src/server/Analytics/Session.luau` | **v2**: Joined + очередь шагов до профиля, New/Returning, «где игрок», **Leave** (PlayerRemoving + BindToClose), FirstSession, шаги онбординга по заездам, RunEnd |
| `src/server/Analytics/ClientEvents.luau` | Zap `AnalyticsClient` (C→S): валидация + лимит 30 сообщений / 10 с; kind `Where` — своё окно 20 / 10 с |
| `src/client/Analytics.luau`, `AnalyticsHooks.luau`, `AnalyticsWhere.luau`, `AnalyticsBoot.client.luau` | клиент: загрузка/кат-сцена, окна, вкладки, туториал, трюк, крах, промпт, настройки, «где игрок» |

Точечные вставки (строка с пометкой `analytics`): RunManager (`RunCancelled` в `cancel`), PlayService, EconomyService,
CaseService, CosmeticService, WeeklyShopService, ProductService, ProgressionService, FxRelayService, QuestService,
PlaytimeService, DataService (поле профиля `AnalyticsV2 = { Mask, Sessions, RunBase }`; старое `AnalyticsOnb` больше не
используется), клиент: WindowStore (`from(src)` / `source()`), UiRoot, LobbyInteract, FreeRewardKiosk, RunClient/Shop,
Audio/MusicPlayer, ui/CaseOpening, ui/windows/Shop/Base, ui/onboarding/Onboarding (SKIP прожектора),
ReplicatedFirst/Loading (атрибут `LoadingStage = "Cutscene"`).

## Лимиты Roblox (сверено с create.roblox.com/docs/production/analytics/event-types, 14.11)
- Запросов в минуту на игру: **120 + 20 × CCU** → бюджет игрока: 40 токенов, +20/мин; обычные события не тратят последние 10
  (важные — онбординг, экономика, покупки — тратят до нуля; критичные `Leave` / `FirstSession` — без проверки, одно на выход).
  Повтор того же кастом-события с теми же полями < 2 с — отброшен.
- Кастом-событий (имён) ≤ 100 — у нас 21. Воронок ≤ 10 — у нас 3 + онбординг. Шагов ≤ 100.
- customFields: 3 поля (`CustomField01..03`), значения — строки; > 8000 комбинаций → «Other». Поэтому всё — из
  ограниченных наборов (id окон/товаров/кейсов, бакеты), никаких userId и сырых чисел. PII нет.
- Economy: itemSku > 100 → «Other», transactionType > 20 → «Other». У нас ~90 SKU (доски/предметы/старты/кейсы/витрина).

## A) Onboarding v2 (раздел Onboarding) — один раз на игрока навсегда
Правило v2: шаги **строго в том порядке, в каком их проходит игрок**, и **только те, что проходит каждый**, если не ушёл.
Покупки, магазин, кейсы, разблокировки — **не здесь** (воронки B, экономика C, кастом E).
Маска в профиле `Data.AnalyticsV2.Mask`. Старые профили (были заезды или TutorialDone) помечены пройденными — не портят воронку.
Если шаг N пришёл, а какой-то шаг < N не был отправлен (игрок его пропустил), сервер **сам отправляет пропущенный шаг**
(порядок не рвётся) и пишет custom **`Skip`** (f1 = пропущенный шаг, f2 = шаг, который его закрыл, value = № шага).
До загрузки профиля шаги ждут в очереди — `Joined` всегда первый.

| # | Шаг | Когда (кто шлёт) | Можно пропустить? |
|---|---|---|---|
| 1 | Joined | профиль загружен (сервер) | нет |
| 2 | LoadingDone | 2D-экран загрузки ушёл, начался пролёт-кат-сцена (клиент `LoadingStage`), или экран закрыт без кат-сцены | только в Studio `SkipLoading` → Skip |
| 3 | LobbyControl | кат-сцена кончилась, управление дано, персонаж в лобби (клиент) | нет |
| 4 | PlayOpen | открыл меню PLAY (кнопка HUD / арка DROP IN / прожектор новичка) | вход на склон пешком мимо меню → Skip |
| 5 | Go | нажал GO! — сервер принял старт (PlayService) или вход пешком (RunManager drop-in) | нет |
| 6 | RideStarted | первый заезд поехал (RunManager, RideState Riding) | нет |
| 7 | TutorialTurn | туториал заезда: TURN | нет |
| 8 | TutorialJump | JUMP (прыжок с кикера, автопилот или сам) | нет |
| 9 | TutorialSpin | SPIN | короткий полёт → сразу READY → Skip |
| 10 | TutorialFlip | FLIP | так же |
| 11 | TutorialUber | UBER | так же |
| 12 | TutorialDone | «NICE! YOU'RE READY» → TutorialDone = true | нет |
| 13 | Run1End | закончился заезд, в котором прошёл туториал (крах / финиш / R) | нет |
| 14 | Run2Start | поехал следующий заезд (с итогов AGAIN или из лобби PLAY) | нет |
| 15 | Run2End | 2 заезда закончено (считая заезд туториала) | нет |
| 16 | Run3End | 3 заезда | нет |
| 17 | Run5End | 5 заездов | нет |
| 18 | Run10End | 10 заездов | нет |

Почему так (сверено с кодом 19.11):
- **Нет `UiPlayTap` / `UiStartPick` / `UiGo`**: прожектор новичка (ui/onboarding) — не у всех (SKIP), а меню PLAY
  открывается с выбранной линией → «выбор старта» не обязателен. Вместо них — `PlayOpen` и `Go` от реальных действий у всех.
  SKIP прожектора → custom `Skip` (f1 = `Guide`, f2 = шаг прожектора Play/Start/Go).
- **Нет `TutorialTuck`**: подсказку TUCK пропускают, если кикер близко, и засчитывают, только если Tuck удержан →
  отдельное событие `TuckHint` (Shown / Held / NoHint).
- **Нет `FirstResults` / `BackToLobby`**: с итогов можно сразу AGAIN (без лобби), а «ушёл на экране итогов» видно в
  `Leave` (Where = Results). Экран итогов идёт сразу за концом заезда.
- **Крах до конца туториала**: заезд кончился, а TutorialDone ещё нет → шаги 13+ ждут (туториал продолжится в следующем
  заезде с JUMP). Поэтому `Run1End` = конец заезда, в котором туториал закончился, а RunNEnd считаются от него
  (`AnalyticsV2.RunBase` = Stats.Runs в момент TutorialDone).
- **Заезды, а не минуты**: «N заездов» — безусловный шаг основного цикла; время сессии — в value события `Leave`.

## B) Funnels (раздел Funnels, повторяемые, `funnelSessionId`) — не менялись
**Run** — цикл заезда: `1 Entry` (f1 = PlayMenu | DropIn | Again) → `2 StartChosen` (f1 = Play | DropIn, f2 = линия)
→ `3 Riding` (f1 = карта) → `4 FirstTrick` (f1 = Air | Grind | Bonus) → `5 FirstUber` (f1 = Uber) → `6 RunOver`
(f1 = Crash | Finish | Abort) → `7 Results` → `8 Next` (f1 = Again | Lobby).
Возрождение — отдельное событие `Revive` (не шаг: после него заезд продолжается).

**RobuxPurchase** — `1 ShopOpen` (окно ROBUX SHOP, f1 = источник) → `2 TabView` (f1 = вкладка) → `3 ProductPrompted`
(f1 = ключ товара, f2 = источник) → `4 Purchased`. Закрыл магазин, не нажав «купить» — сессия закрыта.
Покупки вне магазина (зоны лобби, оффер, Revive) — в кастом-событиях RobuxPrompt / RobuxPurchase / RobuxCancel.

**CaseOpen** — `1 CaseView` (вкладка Cases, f1 = Robux | Cash магазин) → `2 ContentsView` (f1 = кейс) → `3 Open`
(f1 = кейс, f2 = «x10 Cash» / «x1 Robux») → `4 Reveal` (f1 = кейс, f2 = лучшая редкость).

## C) Economy (раздел Economy, валюта `Cash`) — не менялась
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

## D) Progression (раздел Progression)
- `PlayerLevel` — Complete на каждом новом уровне (level = номер).
- `Map<N>` — открытый старт карты N (level = номер старта, имя = линия).

## E) Custom Events (раздел Custom Events; value — число, поля f1..f3)
| Событие | value | f1 / f2 / f3 | Вопрос |
|---|---|---|---|
| **`Leave`** (v2) | секунды сессии | **Where** (где был в момент выхода, список ниже) / **Runs** заездов за сессию (`0`, `1`, `2-3`, `4-9`, `10+`) / **New** \| Returning \| Unknown | **где уходят** |
| `FirstSession` (v2) | секунды первой сессии | последний пройденный шаг онбординга / Runs / устройство | докуда доходит новичок за 1-й вход |
| `Skip` (v2) | № шага (0 для Guide) | пропущенный шаг / чем закрыт; или `Guide` / шаг прожектора (Play, Start, Go) / устройство | что пропускают |
| `TuckHint` (v2) | 1 | `Shown` / `Held` / `NoHint` (кикер близко) / устройство | понимают ли Tuck |
| `RunEnd` (v2) | секунды заезда | **Reason**: Crash / Finish / Restart (R) / Quit (вышел из игры в заезде) / Lobby / Replay (новый PLAY) / Timeout / Reset / № заезда в сессии (`1`, `2-3`, `4-9`, `10+`) / карта `Z1`… | чем кончаются заезды |
| `ExitInfo` | 1 | TutorialDone / TutorialNotDone / устройство / уровень-бакет | кто уходит |
| `SessionStart` | 1 | устройство / New / Returning / уровень-бакет | доли устройств, новички |
| `WindowOpen` | 1 | окно / источник (HUD, LobbyZone, Prompt, Auto, Window, DropIn) / устройство | какие окна открывают и откуда |
| `ShopTab` | 1 | Robux / Cash / вкладка | что смотрят в магазинах |
| `RobuxPrompt` | 1 | ключ товара / источник / устройство | что хотят купить |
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
| `NoCash` | 1 | действие / что / устройство | где не хватает денег |
Старое событие `Exit` (v1) убрано — его заменил `Leave`.

### Leave.Where — точный список
| Where | Что это |
|---|---|
| `Loading` | экран загрузки (управления ещё нет) |
| `Cutscene` | пролёт-кат-сцена после загрузки |
| `Lobby` | в лобби, окна нет |
| `PlayMenu` | открыто меню PLAY |
| `Shop` / `CashShop` | ROBUX SHOP / CASH SHOP |
| `Case` | идёт анимация открытия кейса |
| `Boards` / `Locker` / `Daily` / `Zones` / `Settings` / `Offer` / `FreeReward` / `Playtime` | это окно |
| `OtherWindow` | другое окно |
| `Starting` | летит на старт (после GO!) |
| `Returning` | затемнение: возврат наверх после заезда или перелёт на старт сразу после GO! |
| `Riding` | едет (не туториал) |
| `Tut:Turn` / `Tut:Tuck` / `Tut:Jump` / `Tut:Spin` / `Tut:Flip` / `Tut:Uber` / `Tut:Ready` | на экране подсказка туториала (заморозка) |
| `Tut:Ride` | первый заезд-туториал, между подсказками (автопилот к кикеру) |
| `Crashed` | упал, рэгдолл |
| `ReviveOffer` | на экране предложение REVIVE |
| `Results` | экран итогов |
Фаза заезда — от сервера (RideState RunManager), деталь (окно, подсказка, оффер) — от клиента (`AnalyticsWhere`, Zap kind `Where`).

## Как Daniil читает (ответ на вопрос «где уходят»)
Creator Hub → **Creations → Snowboard Universe → Analytics**. Диапазон дат — **с даты публикации v2** (см. верх).

1. **Где теряем новичков** — **Onboarding** (вкладка Funnels → Onboarding). Столбцы 1 → 18 слева направо = путь новичка
   по времени. Ищи **самое большое падение между соседними шагами** — это и есть место, где уходят:
   - 1→2 / 2→3: уходят на загрузке / кат-сцене (долго грузится);
   - 3→4: зашли в лобби и не нажали PLAY (не понятно, что делать);
   - 4→5: открыли PLAY и не нажали GO;
   - 5→6: старт не случился (техника / перелёт);
   - 7→12: шаг туториала, на котором бросают;
   - 12→13: туториал прошли, но не доехали заезд;
   - 13→14: **главный крючок** — после первого заезда не поехали второй раз;
   - 14→18: удержание в цикле (2, 3, 5, 10 заездов).
   Цифру шага читай как «% новичков, дошедших сюда». Пропуски (Skip) не рвут воронку.
2. **Где именно в игре был игрок, когда вышел** — **Custom Events → `Leave`** → Breakdown по **CustomField01 (Where)**.
   Самый высокий столбец = самое частое место выхода. Добавь фильтр/разбивку по **CustomField03 = New** — только новички;
   по **CustomField02 (Runs)** — сколько заездов они успели. Value (секунды) → среднее = длина сессии.
   Примеры: много `Results` + Runs `1` у New → после первого заезда итоги не цепляют; много `Tut:Jump` → застревают на
   прыжке; много `Lobby` + Runs `0` → не нашли, как начать; `Loading`/`Cutscene` → долгая загрузка.
3. **Докуда новичок доходит за первый вход** — **Custom Events → `FirstSession`**, Breakdown по CustomField01 (последний шаг).
4. **Чем кончаются заезды** — **`RunEnd`**, Breakdown по CustomField01 (Reason): много `Quit` = выходят прямо из заезда;
   `Restart` = жмут R; по CustomField02 — № заезда в сессии.
5. **Подсказки** — `Skip` (что пропускают), `TuckHint` (Shown vs Held = поняли ли Tuck).
Ответ «где уходят» = шаг с наибольшим падением в Onboarding **+** верхние значения `Leave` по Where у New.

## Studio-проверка
Play → Output: `[Analytics] onboarding N …` (номера идут строго по возрастанию; пропущенные — строкой
`… skipped, closed by …` + `custom Skip`), `[Analytics] where → …` (смена «где», флаг `Config.StudioPrintWhere`),
`funnel Run …`, `economy …`, `custom …`. После Stop: `[Analytics] leave via Close|PlayerRemoving: <Where> …` и
`custom Leave = <сек> {f1=Where, f2=Runs, f3=New|Returning}`. `(throttled)` = отброшено бюджетом.
В Studio маска онбординга из профиля не используется (шаги видны каждый Play). Новичок для теста без сброса профиля:
`workspace.OnboardingDev = true` (+ `OnboardingDevAuto`) — прожектор; `TutorialDevStep = 0` + `TutorialDevAuto = true` —
туториал заезда (docs/reports/tutorial.md). Всё → nil после теста. Выключить всё: `Config.Enabled = false`;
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
- **Шаг онбординга v2**: только шаг, который проходит КАЖДЫЙ игрок, и вставлять **на его место по времени** (не в
  конец). После вставки — новая дата в шапке этого документа (данные до неё не сравнимы). Условное (покупки, подсказки,
  которые можно не увидеть) — custom-событие, не шаг.
- Новое место для `Leave.Where`: значение в `Config.Where` (сервер) + вернуть его в `compute()` клиента `AnalyticsWhere`.
- Клиентский шаг: значение `kind` в `net.zap` (`AnalyticsClient`) → `zap net.zap` → белый список и обработка в
  `Analytics/ClientEvents` → вызов `Client.Analytics.Send(kind, a, b)` на клиенте.
- Окно, открытое не с HUD: `WindowStore.from("<источник>").open(id, args)`.
- Обновить таблицы в этом документе.
