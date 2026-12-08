# Analytics v2 — отчёт (coder, 19.11.2026)

Задача: аналитика должна отвечать на вопрос «на каком шаге игрок уходит из игры».
Что было не так в v1: шаги 17–19 (UiPlayTap/UiStartPick/UiGo) игрок проходит в первые секунды, но номера у них были последние. Roblox при логе шага N сам закрывает все шаги < N, поэтому шаги 1–16 оказались раздуты. Кроме того, в воронке стояли условные шаги (покупки, TutorialTuck).

## Что сделано
- **Онбординг v2** (`src/server/Analytics/Config.luau` → `Config.Onboarding`): 18 шагов строго в порядке прохождения, только те, что проходит каждый игрок:
  1 Joined · 2 LoadingDone · 3 LobbyControl · 4 PlayOpen · 5 Go · 6 RideStarted · 7 TutorialTurn · 8 TutorialJump · 9 TutorialSpin · 10 TutorialFlip · 11 TutorialUber · 12 TutorialDone · 13 Run1End · 14 Run2Start · 15 Run2End · 16 Run3End · 17 Run5End · 18 Run10End.
  - Если шаг пропущен, сервер отправляет его сам, по порядку, и пишет custom `Skip`.
  - Пока профиль не загружен, шаги ждут в очереди; `Joined` всегда уходит первым.
  - Маска хранится в профиле: `AnalyticsV2.Mask`. Старые игроки (были заезды или TutorialDone) помечены как прошедшие всё.
  - Run1End — конец заезда, в котором закончился туториал. Следующие RunNEnd считаются от `AnalyticsV2.RunBase`.
  - Покупки, магазин и разблокировки из онбординга убраны.
- **Событие `Leave`** (`src/server/Analytics/Session.luau`): пишется в PlayerRemoving и BindToClose, не режется бюджетом событий. value = секунды сессии.
  - f1 **Where** — фаза заезда от сервера (RideState) плюс деталь от клиента через Zap kind `Where` (`src/client/AnalyticsWhere.luau`, белый список, лимит 20 за 10 с).
  - f2 **Runs** — заездов за сессию: 0 / 1 / 2-3 / 4-9 / 10+.
  - f3 **New** — New / Returning / Unknown (`AnalyticsV2.Sessions`).
- **Новые события:**
  - `FirstSession` — у новичка: последний шаг, Runs, устройство;
  - `Skip` — пропущенный шаг онбординга или SKIP прожектора;
  - `TuckHint` — Shown / Held / NoHint.
- **`RunEnd` переделан:** Reason = Crash / Finish / Restart / Quit / Lobby / Replay / Timeout / Reset; номер заезда в сессии; карта. value = секунды заезда.
- **Событие `Exit` убрано** — его заменил `Leave`. Воронки Run / RobuxPurchase / CaseOpen и экономика не изменены: в тестах шли как раньше.
- **Zap:** `AnalyticsClient.kind` получил значения `Where` и `Skip`, NetServer/NetClient перегенерированы.
- **Документы:** docs/analytics.md переписан (онбординг, Leave.Where, раздел «Как Daniil читает»), docs/contracts.md — 3 строки.
- **Другие файлы:**
  - DataService: поле `AnalyticsV2` + миграция;
  - RunManager.cancel → `RunCancelled`;
  - Loading: атрибут `LoadingStage = "Cutscene"`;
  - ui/onboarding/Onboarding: SKIP → событие Skip, тапы прожектора больше не шаги;
  - client Analytics: `Where()`.
- Оригиналы до правок: `_to_delete/av2/orig/`.

## Проверка
- luau-compile: 0 ошибок. Rojo синкает (Session, AnalyticsWhere, NetServer и Loading видны в Studio). Studio — «Snowboard Universe».
- **Play 1** (с экраном загрузки и кат-сценой, OnboardingDev/Auto + TutorialDevStep=0/Auto):
  - Output: onboarding 1 → 11 строго по порядку;
  - Where менялся так: Loading → Cutscene → Lobby → PlayMenu → Tut:Turn/Jump/Spin/Flip/Uber/Ready → Riding;
  - после Stop: `leave via PlayerRemoving: Riding`, `RunEnd {Quit}`, `Leave = 69 {Riding, 1, Returning}`.
  - Найдено 2 бага, оба исправлены:
    - TutorialDone не приходил, если флаг TutorialDone уже стоял (dev / SHOW AGAIN). Теперь шаг шлётся по READY.
    - SessionStart показывал New до загрузки профиля. Теперь ждёт профиль.
- **Play 2** (SkipLoading):
  - onboarding 1 → 14 по порядку, включая 12 TutorialDone, 13 Run1End после краха и 14 Run2Start;
  - сработали TuckHint Shown/Held, Crashed → ReviveOffer → Results;
  - после Stop: `Leave = 100 {Riding, 2-3, Returning}`.
  - Найдено: быстрый PLAY пришёл раньше LobbyControl, потому что клиент ждал 1 с → появился Skip. Исправлено (Spawned шлётся сразу). Повторным Play не проверял — правка в одну строку.
- Dev-атрибуты → nil. Профиль не сбрасывал: в Studio реальный DataStore, у профиля Daniil только добавилось поле AnalyticsV2 (миграция; для старого игрока = «всё пройдено»), сессии +2. Place не сохранён.

## Ограничения
- Шаги 15–18 (Run2End…Run10End) и Leave из лобби, окон, загрузки не прогонялись в Play — логика та же, что у проверенных шагов.
- Значение Where `Returning` означает затемнение экрана: и возврат наверх, и перелёт на старт после GO!. Отличить их без правки RunClient нельзя.

## Daniil
Опубликовать игру, вписать дату публикации в шапку docs/analytics.md и смотреть дашборд только с этой даты.
- Где теряем новичков: Funnels → Onboarding, самое большое падение между соседними шагами.
- Где именно выходят: Custom Events → Leave, разбивка по CustomField01 (Where), фильтр CustomField03 = New.
