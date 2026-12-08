# Обучение первого заезда (tutorial, 11.11)

Решение лида, одобрено идеей Daniil «обучение — коротко». Четыре контекстные подсказки прямо на трассе. Без отдельного уровня, без стены текста, без замедления времени, управление не блокируется.

## Как работает
| # | Когда появляется | ПК | Геймпад | Телефон | Когда исчезает |
|---|---|---|---|---|---|
| 1 | с начала заезда (через 0.6 с) | [A] [D] TURN | [L STICK] TURN | DRAG [< >] TURN + указатель на зону стика | наклон на оба канта (≥ 10°, `Ride.GetState().edge`) |
| 2 | кикер (тег `Ramp`) впереди на линии движения: ≤ 3.2 с хода (80–260 studs), вбок ≤ 34; или через 10 с после шага 1 | HOLD [SPACE] JUMP | HOLD [A] JUMP | HOLD [JUMP] + кольцо и тег HOLD на кнопке JUMP | первый прыжок (событие Ride `Pop` или `Takeoff` с трамплина) |
| 3 | в воздухе после настоящего прыжка | [A][D] SPIN · [W][S] FLIP · [LMB] GRAB | [L STICK] SPIN / FLIP · [RT] GRAB | [STICK] SPIN / FLIP · HOLD [GRAB] + указатель на GRAB | первое вращение (`SpinRing`), грэб (`Grab`) или Air-трюк не Ollie/Air |
| 4 | шкала Hype впервые полная (`HypeChanged.uberReady`), на снегу | [E] BOOST | [B] BOOST | TAP [BOOST] + указатель на BOOST | `Ride.Boost(true)` или `UberStart` |

- Одна подсказка за раз. Приоритет: 3 (миг в воздухе короткий) → 4 → 1 → 2. Действие, сделанное раньше своей подсказки, тоже засчитывается: не учим тому, что игрок уже делает.
- Шаг выполнен → в плашке «NICE!» (поп 0.45 с, акцент) и тихий звук `ExclaimNice` (Audio/Sfx). Затем плашка уходит, следующая въезжает.
- Все 4 шага выполнены → `TutorialDone = true` сохраняется в профиль. Шаги считаются за сессию: если выйти из игры, не закончив, обучение начнётся с шага 1.
- Вид в стиле HUD v3 (Theme.Ride, как UberHint): тёмная стеклянная плашка, белые слова, ледяная обводка «дышит» ~1 Гц. Клавиши — объёмные кнопки-колпачки: белый→лёд, тёмная «толщина», чернильный кант. Под плашкой 4 точки прогресса. Появление: сверху 18 px, масштаб 0.86→1 (Back 0.28 с) + проявление; уход: Quad In 0.18 с; в покое лёгкое покачивание ±2 px. `Interactable = false`.
- Место: верх-центр под строкой STYLE / комбо / имя трюка (ПК y = 192, телефон y = 140, design px). Райдер и склон ниже горизонта свободны.
- Телефон: пульсирующее кольцо вокруг настоящей кнопки и прыгающий тег над ней (HOLD / TAP / GRAB / DRAG < >). Позиции кнопок вынесены в общий `hud/TouchLayout.luau`. TouchControls берёт их оттуда же, поэтому указатели и кнопки не разъедутся.
- Settings: новая строка «Tutorial» с кнопкой **SHOW AGAIN**. Нажатие → `TutorialDone = false` (сохраняется), тост «Tutorial will show on your next run», кнопка становится «NEXT RUN» (неактивна). Строки окна стали 56 px (было 64), чтобы 7 рядов влезли в окно 760×560.

## Сохранение (профиль)
- `Data.TutorialDone: boolean`, в шаблоне `false`. Миграция (до Reconcile, без смены DataVersion): поля нет → `true`, если `Stats.Runs > 0`, иначе `false`. Ветераны обучение не видят, новички видят.
- Транспорт — существующие Zap-события настроек: в `type Settings` (net.zap) добавлено поле `tutorialDone: boolean`. Сервер отдаёт его в `SettingsSync`, клиент шлёт в `SaveSettings` (дебаунс RunClient/Settings), сервер пишет `Data.TutorialDone`. Zap пересобран (`~/zapbin/zap net.zap`).
- Клиент: ключ `SettingsStore.TutorialDone` (по умолчанию `true`, пока не пришёл профиль, — ветеран не увидит подсказку по ошибке), атрибут `Setting_TutorialDone`.
- `DataService.DevReset` даёт `TutorialDone = false` (через шаблон).

## Файлы
- новые: `src/client/Tutorial.luau` (логика, конечный автомат шагов, все числа в `Tutorial.CONFIG`), `src/client/ui/hud/TutorialHint.luau` (только отображение), `src/client/ui/hud/TouchLayout.luau`, 11 сторис `src/ui/stories/Tutorial_*.story.luau`;
- изменены: `net.zap` + сгенерированные NetServer/NetClient, `DataService`, `RunClient/Settings`, `ui/SettingsStore`, `ui/Bridge` (`Bridge.Tutorial` + `Start()`), `hud/RideHud` (монтирует TutorialHint в фазе Riding), `hud/TouchControls` (позиции из TouchLayout, внешне без изменений), `windows/Settings/init`, сторис `MockBridge` (мок `Bridge.Tutorial`, `Mock.setTutorial`) и `Screens.Ride` (опции `tutorial`, `tutorialLoop`, `device`).
- снимки до правок: `docs/snapshots/tutorial/`.

## Dev
- `workspace.TutorialDevStep = 1..4` (только Studio) — принудительно показать подсказку N, игнорируя флаг и условия. После теста — nil.

## Проверка
- `~/luau-compile`: все изменённые и новые файлы без ошибок.
- Edit, сторис на свежем клоне Shared + клоне stories (11 шт.). Монтируются без ошибок, тексты верные:
  - ПК: Turn, Jump, Trick, Boost, Pad (геймпад);
  - телефон: Turn, Jump, Trick, Boost;
  - Loop для ПК и телефона: смена 1→NICE!→2→…→4, плашка уходит и приходит, ошибок 0.
  - На телефоне центр указателя совпадает с кнопкой: JUMP (744,295) = (744,295), GRAB (744,147) = TUCK (744,147), BOOST (800,233) = BOOST (800,233).
  - Ширина плашек на ПК 1920: от 288 (E BOOST) до 896 px (шаг 3, одна строка).
  - Найдена и исправлена ошибка: проп `key` у React-компонента указателя съедался React, переименован в `target`.
  - Временные объекты (`__TutorialShot`, клоны Shared и stories, `__StoryUI`) удалены, Shared оригинал на месте.
- Play (1 сессия, дольше 40 с — см. ниже):
  - профиль в Studio — MOCK, свежий (`TutorialDone = false`) → **подсказка 1 «A D TURN» появилась** через ~1 с после старта, проявление 0.84→1.0. Держится весь заезд, на каждом новом заезде снова появляется (шаг 1 не выполнен);
  - ошибок `[Tutorial]` / UI в консоли нет.
  - **Исчезновение после поворотов в Play не подтверждено.** Виртуальные клавиши MCP (`user_keyboard_input`) до управления Ride не доходят: D «зажата» по `UIS:IsKeyDown`, но `Edge = Flat 0`. `Ride.SetTouchInput` из `execute_luau` попадает в другой экземпляр модуля (там нет сессии). Логика завершения шагов проверена только чтением кода и в сторис. **Нужен прогон Daniil: свежий профиль (или SHOW AGAIN) → A/D → подсказка исчезает с NICE!.**
- После Stop: SkipLoading / RideDevAutoStart / Armed / TutorialDevStep = nil. Place не сохранён, ничего не загружено.
- **Кадров нет.** `screen_capture`: «Target is not reachable» (окно Studio не рисует). Как выглядит:
  - ПК: по центру сверху, под строкой трюка, тёмная полупрозрачная плашка-«таблетка» высотой 72 px со светло-голубой дышащей обводкой. В ней белые колпачки клавиш [A] [D] с тёмным кантом и синей «толщиной» снизу и крупное белое слово TURN с чёрной обводкой. Под плашкой 4 маленькие точки, текущая белая и крупнее.
  - Телефон: та же плашка меньше (54 px). Над нужной кнопкой справа внизу голубой тег-«пузырь» с хвостиком вниз (HOLD / TAP / GRAB), он покачивается. Вокруг кнопки пульсирует голубое кольцо.
  - Смотреть в Hoarcekat: `Tutorial_Loop`, `Tutorial_Phone_Loop`.

## Замечания и риски
- **Экран загрузки в Play не пропустился**, хотя `SkipLoading = true` и автостарт стояли: `LoadingState` = Ready, UI (SnowRide) не стартовал, пока я не поставил `LoadingState = "Done"` с клиента. По отчёту loading-screen, `ReplicatedFirst.Loading` в Studio — копия исходников «до перезапуска rojo serve», возможно устаревшая. → lead / loading-screen.
- Касание «TILT» не делал: в игре нет наклона телефона, руление — стиком, поэтому «DRAG < > TURN».
- Порог шага 1 — наклон тела ≥ 10° (`Phi`). Если на малой скорости наклон меньше, подсказка задержится. Порог в `Tutorial.CONFIG.EdgeDeg`.
- Плашка на телефоне (y 140 из ~453) чуть заходит в верх центральной зоны 50 %. Выше нельзя: там имя трюка.
- PC-плашка шага 3 широкая (~47 % экрана), но в одну строку и над горизонтом.

## Для контракта (lead)
- Профиль `Data.TutorialDone`; Zap `Settings.tutorialDone`; клиент `Client.Tutorial` (`Step / Changed / Completed / Reset / Active / Start`), `Bridge.Tutorial`; ui `hud/TouchLayout` — единственный источник позиций тач-кнопок; dev-атрибут `workspace.TutorialDevStep`.

---

# v2 сценарный (12.11, coder-ride/ui; Daniil 15:51) — заменяет v1
Старые 3 подсказки удалены (одна система). Снимок до правок: `docs/snapshots/tutorial_v2/`. Старые сторис Trick/Phone_Trick → `_to_delete/tutorial_v1_stories/`.

## Сценарий первого заезда
| # | Момент | ПК | Геймпад | Телефон | Нажал → |
|---|---|---|---|---|---|
| 1 | 0.6 с после старта — ЗАМОРОЗКА | [A] [D] TURN | [L STICK] TURN | DRAG [< >] TURN, кольцо на стике | заезд идёт, 0.9 с игрок рулит сам |
| — | автопилот: ввод перехвачен, доска ведётся к ближайшему кикеру впереди (≤ 400 studs), скорость держится 115–175 studs/s (присед, если медленно) | | | | |
| 2 | на грани кикера, за ~0.14 с (≥ 9 studs) до кромки — ЗАМОРОЗКА | [SPACE] JUMP | [A] JUMP | TAP [JUMP], кольцо на JUMP | автопилот держит прыжок до кромки и отпускает = обычный ollie-pop с кромки |
| 3 | 0.16 с в воздухе — ЗАМОРОЗКА | [A] / [D] SPIN | [L STICK < >] SPIN | DRAG [< >] SPIN | управление в воздухе у игрока |
| 4 | через 0.4 с спина — ЗАМОРОЗКА | [W] / [S] FLIP | [L STICK ^ v] FLIP | DRAG [^ v] FLIP | флип |
| 5 | через 0.55 с флипа (или флип ≥ 300°) Hype = 100 принудительно — ЗАМОРОЗКА | [E] UBER | [B] UBER | TAP [BOOST] UBER, кольцо на BOOST | Uber (Space тоже работает); не стартовал за 0.15 с → `Ride.TryUber()` |
| 6 | приземление | «NICE!  YOU'RE READY» 2.6 с + звук ExclaimHuge | | | `TutorialDone = true` → профиль (SaveSettings) |

- Полёт: в этом воздухе гравитация ×0.4 до старта Uber (дальше Uber парит сам), приземление **всегда CLEAN** (`forgive`: доска ставится по ходу, без краха от угла/удара/незаконченного Uber). Высота нужна: ~3.9 с воздуха.
- Кикер: модель с дочерним `Lip` и гранями с тегом `Ramp` (Kicker_S/M/L, Jump_J*). Выбор: ближайший впереди 60–400 studs, вбок ≤ 0.45 × расстояния, ось кикера сонаправлена ходу (cos ≥ 0.5), кромка ниже райдера. Руление — преследование точки на оси кикера (выходит точно на центр грани).
- Нет кикера в 400 studs → шаги 2–5 ждут: заморозка JUMP на первом естественном кикере (на его грани), или сценарий воздуха на большом прыжке самого игрока (≥ 0.9 с до земли). Кикер упущен (проехал / 14 с) → тот же режим.
- Крах посреди сценария → следующий заезд продолжает с автопилота (TURN не спрашивается). Settings → SHOW AGAIN как раньше (сценарий с следующего заезда). Счёт/Cash заезда — как обычно (Uber, спин, флип засчитываются).
- Заморозка: флаг director в `Ride` — шаг симуляции пропускается (скорость, воздух, время заезда сохранены), тело держится на месте, камера живая, поза «дышит» на 6 % скорости (лёгкий slow-mo). `TutorialFx`: мир чуть темнее и холоднее (ColorCorrection, насыщенность −0.35), все шины звука глушатся (EQ: верх −26 dB, середина −12, низ 0) за 0.2 с, обратно 0.25 с. UI: тёмно-синяя виньетка от краёв + подсказка.
- Отклик нажатия: подсказка уходит (Quad In 0.14 с), тихий ExclaimNice, звук размораживается.

## Файлы
- переписаны: `src/client/Tutorial.luau` (сценарий, все числа в `Tutorial.CONFIG`), `src/client/ui/hud/TutorialHint.luau` (6 шагов, 5 точек, виньетка, READY);
- новый: `src/client/TutorialFx.luau`;
- Ride: `init.luau` (`SetDirector / SetAssist / FillHype / TryUber / IsFrozen`, событие `Freeze`), `AirStep` (гравитация × `AirGravityMul`, LandIn с ней же; препятствие при forgive не крах), `Landing` (`Forgive`), `Controller` (поля);
- сторис: `MockBridge` (Frozen/FrozenChanged, `Mock.setFrozen`), `Screens` (`tutorial` 1..6, `tutorialLoop` = весь сценарий), 13 сторис `Tutorial_*` (Turn/Jump/Spin/Flip/Uber/Ready/Pad, Phone_Turn/Jump/Flip/Uber, Loop, Phone_Loop);
- `docs/contracts.md` (раздел «Обучение»), коммент Settings.

## Dev
- `workspace.TutorialDevStep`: 1..6 — только подсказка N (UI); 0 — сценарий даже при TutorialDone = true.
- `workspace.TutorialDevAuto = true` — сценарий сам «нажимает» каждую заморозку через 0.5 с (виртуальные клавиши MCP до ввода Ride не доходят) + лог `[Tutorial] stage …` / `landed …`. Всё только Studio; после теста nil.

## Проверка
- `~/luau-compile`: все изменённые файлы ок.
- Play ×2 (автостарт зоны 1, MOCK-профиль, `TutorialDevStep = 0`, `TutorialDevAuto`): ~30 с + ~40 с игры (2-й дольше по часам из-за зависшего screen_capture).
  - Лог: `StartWait → Turn → TurnFree → autopilot → Zone1 Kicker_S, 405 studs → Auto → Lip → Launch → AirStart → AirSpin → Spinning → AirFlip → Flipping → AirUber → Ubering → landed Clean after 3.89 s of air (spin 540°, flip 360°, uber Superman) → Ready → TutorialDone = true`. Прогон 1 — то же, комбо $701 засчитано.
  - Заморозка TURN: райдер стоит (смещение HRP за 0.5 с = 0), подсказка «A D TURN» и виньетка в PlayerGui; ждала ~80 с, пока я не «нажал» — заезд не шёл.
  - Ошибок `[Tutorial]` / Ride / UI нет (в консоли только чужое: SslConnectFail звуков, DataStore в Studio).
  - Крах в 1-м прогоне был **после** сценария (EdgeCatchHeel: райдер ехал без управления) — не туториал.
- Edit: сторис на клоне `ReplicatedStorage.UI.__TutV2Stories` в CoreGui (Shared не трогал): Uber «E UBER» + виньетка, Pad «B UBER», Phone_Uber «TAP BOOST UBER» + тег TAP, Phone_Flip «DRAG ^ v FLIP», Ready «NICE!  YOU'RE READY» без виньетки — монтируются без ошибок; клоны удалены.
- После Stop: SkipLoading / RideDevAutoStart / Armed / TutorialDevStep / TutorialDevAuto = nil. Place не сохранён, ничего не загружено.
- **Кадров нет**: screen_capture не ответил (80 с таймаут).

## Замечания и риски
- В Studio без отрисовки окна TweenService стоит → цвет/EQ заморозки в моём Play не проверены глазами (код создаёт эффекты, твины в живом клиенте идут). **Нужен прогон Daniil**: Settings → SHOW AGAIN → заезд → нажимать по подсказкам.
- Автопилот едет по прямой к кикеру — если на линии к нему дерево, возможен крах (тогда следующий заезд повторит автопилот к другому кикеру). На карте C ведёт к Kicker_S в ~400 studs.
- Выбрался Kicker_S (маленький); воздух всё равно 3.9 с за счёт гравитации ×0.4. Если полёт кажется «лунным» — `AirGravityMul` 0.4 → 0.5.
- Ride теперь читает `Input.Get()` и при заморозке (раньше читал внутри Step) — тапы прыжка/SWITCH во время заморозки съедаются, а не копятся.

---

# v3 onboarding — онбординг интерфейса для новичка (17.11, ui; Daniil)
Новичок после экрана загрузки ведётся «прожектором» по настоящим кнопкам: **PLAY (HUD лобби) → строка Main Line в меню PLAY → GO!** → заезд, дальше без изменений сценарный туториал v2 (TURN → JUMP → SPIN → FLIP → UBER). Снимок до правок: `docs/snapshots/onboarding/`.

## Как работает
- Кому: `Setting_TutorialDone = false` и `Store.Data.totalRuns = 0`. Один раз за сессию, старт через 0.9 с после появления HUD лобби (UiBoot → `Onboarding.Start`, уже после LoadingGate).
- Вид (`ui/onboarding/Spotlight`, ScreenGui `SnowOnboarding`, DisplayOrder 25 — над окнами, под тостами): весь экран затемнён (чернильно-синий, 75 %), вокруг кнопки скруглённый «вырез» (+10 px × k), ледяная обводка пульсирует 1 Гц, наружу раз в 1.4 с расходится белое кольцо, сверху двойной шеврон покачивается и подпись крупно белым с чернильной обводкой: «CLICK PLAY» / «TAP PLAY» (телефон) / «PRESS PLAY» (геймпад), затем «… MAIN LINE», «… GO!». Нет места сверху — подпись и стрелка под кнопкой. Первое появление — «ирис» сужается к кнопке, между шагами вырез плавно перетекает к следующей кнопке; звук ExclaimNice на каждом нажатии.
- Позиция — `AbsolutePosition/AbsoluteSize` реальной кнопки каждый кадр (раскладка ПК/телефон, анимация открытия окна, поворот экрана). Кнопки ищутся по именам: `PlayButton` (SnowLobby), `Line<N>` (N = индекс Main Line в PlayConfig, окно Play), `GoButton` (ActionButton получил проп `name`).
- Ввод: 4 невидимые кнопки вокруг выреза глотают клики/тапы (промах перезапускает кольцо — «смотри сюда»), в вырезе клик доходит до настоящей кнопки. Встроенный стик/прыжок Roblox спрятан на время онбординга.
- Возврат на шаг: шаг вычисляется из экрана каждый кадр. Окно PLAY закрыли → шаг 1. Открылось любое другое окно (зона лобби и т. п.) → закрывается, шаг 1. Меню открылось на другой карте → переоткрывается на PEAK/Main Line. GO нажат, но старт не случился за 10 с (отказ/таймаут) → шаг 1. Фаза Countdown/Riding → онбординг закончен.
- **SKIP** — маленькая «таблетка» справа сверху под топбаром Roblox: конец онбординга на сессию (туториал заезда всё равно будет в первом заезде).
- DAILY / Limited Offer новичку не открываются (проверено по коду UiRoot: DAILY только при TutorialDone = true и totalRuns ≥ 1, Offer — только по возвращении после заезда при totalRuns ≥ 1).
- Все числа и тексты — `Onboarding.CONFIG` (шаги `Steps`, StartDelay, Zone/Line, GoTimeout) и `Spotlight.CONFIG` (цвет/сила затемнения, пульс, размеры).

## Отладка: RESTART TUTORIAL (Daniil 17.11)
- `src/shared/DebugConfig.luau`: `DEBUG_TUTORIAL_BUTTON = true` (одна строка — выключить), `DebugUsers = { 7814861363 }`. Кнопка видна в Studio или этим аккаунтам: HUD лобби слева над Level/Cash, «RESTART TUTORIAL».
- Нажатие: `Tutorial.Reset()` → `TutorialDone = false` в профиль (тот же SaveSettings, что SHOW AGAIN в Settings — сервер это и так принимает от любого игрока, отдельная серверная проверка не нужна) + онбординг сразу заново с шага PLAY (`Onboarding.Restart`, без проверки totalRuns). Туториал заезда v2 пойдёт в ближайшем заезде. Маску аналитики онбординга не сбрасываю (это статистика, не прогресс).

## Аналитика
- Новые шаги онбординга **в конец** `Config.Onboarding`: 17 `UiPlayTap`, 18 `UiStartPick`, 19 `UiGo` (docs/analytics.md обновлён). Клиент шлёт существующий kind `Tutorial` с именем шага, сервер принимает только имена из `Config.OnboardingUi`; Zap не менялся.

## Камера («чуть отдали»)
- `RideConfig`: CamDistance 8.2 → **9.3** (+13 %), CamHeight 3.0 → 3.4 (угол тот же), CamSpeedPullback 2.5 → 2.8, CamAirPullback 6 → 6.8. CamZoom-диапазон 6..24 прежний.
- Важно: у всех профилей сохранено `Settings.CamZoom = 8.2` (старый дефолт), без правки новая дистанция никому бы не применилась. `CamZoom` теперь считает 8.2 (`RideConfig.CamZoomLegacyDefault`) «не задано» → берёт CamDistance 9.3; выбранное игроком колесом/щипком значение остаётся (у Daniil 17.8 — не трогается).
- Лобби: своей камеры нет (стандартная Roblox) — не менял.

## Файлы
- новые: `src/client/ui/onboarding/Onboarding.luau`, `src/client/ui/onboarding/Spotlight.luau`, `src/shared/DebugConfig.luau`;
- изменены: `UiBoot.client` (старт), `ui/hud/Lobby` (кнопка RESTART TUTORIAL), `ui/components/ActionButton` (проп `name`), `ui/windows/Play/init` (`GoButton`), `Ride/CamZoom`, `RunClient/Settings` (коммент), `shared/RideConfig`, `server/Analytics/Config` + `ClientEvents`, `docs/analytics.md`, `docs/contracts.md` (раздел «Онбординг интерфейса v3»).

## Dev
- `workspace.OnboardingDev = true` — онбординг при любом профиле + лог `[Onboarding] …`; `workspace.OnboardingDevAuto = true` — шаги «нажимаются» сами через 1.2 с. Только Studio, после теста nil.

## Проверка
- `~/luau-compile`: все новые и изменённые файлы без ошибок. Rojo синкает (длины Source в Studio = файлы, включая Shared/DebugConfig и RideConfig) — Shared руками не трогал.
- Play ×2 (SkipLoading, OnboardingDev; профиль Daniil не сбрасывал — TutorialDone не менял, Cash не трогал):
  - Play 1: прожектор над PLAY; шаги прошли живыми кликами (похоже, Daniil нажимал в Studio): `step 1 → tap Play → step 2 → tap Start → step 3 → tap Go → заезд`. Нашёл баг: после GO фаза ещё Lobby кадр → онбординг на миг возвращался к шагу 1 и закрывался как «riding (no GO)». Исправлено: после GO свет выключен до старта (таймаут 10 с).
  - Play 2 (+ TutorialDevStep = 0, OnboardingDevAuto): ПК 1243×619. Вырез PLAY (511,444 219×84) = кнопка (518,451 206×71) + отступ; вырез Main Line (522,294 470×61) = строка Line3 (529,301 457×48) + отступ. Лог `step 1 → 2 → 3 → GO → done: riding`, через 5.5 с RideState = Riding, `SnowOnboarding` удалён, на экране подсказка туториала заезда «A D TURN». Аналитика: `onboarding 17 UiPlayTap`, `18 UiStartPick`, `19 UiGo`. Ошибок `[Onboarding]`/UI нет (в Output только чужое: ContentId 203785492).
  - Stop сразу после старта заезда (итогов/RunEnd не было, Cash не начислялся). Побочно: сервер записал Daniil старт заезда (воронка Run / SecondRun в Studio-логе).
- Кадры: `docs/reports/shots/onboarding_play.jpg` (затемнение + вырез над PLAY, CLICK PLAY, SKIP, кнопка RESTART TUTORIAL слева), `onboarding_start.jpg` (меню PLAY, вырез на Main Line). После кадра затемнение усилено 68 % → 75 % (на снегу читалось слабовато).
- После Stop: SkipLoading / RideDevAutoStart / Armed / TutorialDevStep / TutorialDevAuto / OnboardingDev / OnboardingDevAuto = nil. Place не сохранён.

## Замечания
- Телефон в Play не прогонял (эмулятор не включал): позиция берётся из AbsolutePosition, тексты TAP; нужен взгляд Daniil на телефоне.
- Подпись «CLICK MAIN LINE» ложится поверх (затемнённой) строки Left Ridge — читается, но если мешает, `Spotlight.CONFIG.Gap` больше.
- Новый игрок, ушедший в заезд пешком через арку DROP IN, — онбординг завершится по фазе Riding (это тоже правильный итог).

- 18.11 ui (v3 onboarding, стрелка): нарисованный шеврон в `Spotlight.luau` заменён на PNG Daniil `icon_arrow_up_white.png` (ImageLabel, ScaleType Fit, без тонировки, Rotation 180 над кнопкой / 0 под ней, покачивание и фейд сохранены, размер 72 px × k). Загружено (разрешение Daniil) Open Cloud от группы 435795083: Image `rbxassetid://89551446442241` (Approved); лишний Decal 118462581671821 не используется. Исходник: `assets/icons/ui/icon_arrow_up_white.png`. Кадр: `docs/reports/shots/onboarding_arrow.jpg`. 3 Play ≤25 с, атрибуты → nil, Shared не трогал, Place не сохранён.
- 18.11 ui (ride tutorial: TUCK hint, решение Daniil): новая подсказка-шаг 7 «TUCK» между TURN и JUMP, без заморозки (игрок едет сам). Текст: ПК `HOLD [SHIFT] TUCK FOR SPEED`, геймпад `HOLD [RT] TUCK FOR SPEED`, телефон `HOLD [TUCK] GO FASTER` + указатель на настоящую кнопку TUCK (TouchLayout.Tuck). `Tutorial.luau`: стадия `Tuck` после `TurnFree` (до автопилота), засчитывается за `TuckHold` = 1.0 с удержанного `inp.tuck` на снегу, иначе `TuckTimeout` = 3 с / взлёт — идём дальше без засчёта; пропускается, если кикер ближе speed×3 с + 90 студов или в «крашнутом» заезде (turnDone уже был). Механика не тронута (RideConfig/GroundStep/Controller — нет). Тренировочный `tuck = slow` в autoInput не менялся. `TutorialHint.luau`: контент/указатель для шага 7, точки прогресса на шаге 7 стоят «после 1». Аналитика: **в конец** `Config.Onboarding` добавлен 20 `TutorialTuck` (+ в `OnboardingUi`), клиент шлёт по имени (`AnalyticsHooks`), порядок существующих и `TutorialSteps` не менялись; docs/analytics.md обновлён. Dev: `TutorialDevStep = 7` показывает только эту подсказку. luau-compile 4 файлов без ошибок, Rojo синкнул. Play ×1 ~20 с (SkipLoading, TutorialDevStep=0, TutorialDevAuto, автостарт): лог `TurnFree → Tuck → Auto`, `onboarding 20 TutorialTuck`, дальше Lip → Launch → Spin → Flip → Uber без ошибок; кадр `docs/reports/shots/tutorial_tuck.jpg` (ПК, TutorialDevStep=7 поверх). Телефон/геймпад — только по коду (не снимал). После Stop: SkipLoading / RideDevAutoStart / Armed / TutorialDevStep / TutorialDevAuto = nil. Shared не трогал, Place не сохранён.
