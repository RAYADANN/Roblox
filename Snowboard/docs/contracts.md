# Контракт агентов — Snowboard
Меняет только lead. Читать до начала любой задачи вместе с docs/GDD.md (§9–§10).

## Код и синхронизация
- Источник правды — файлы в `C:\Projects\Roblox\Snowboard\src`. Rojo (`default.project.json`): `src/server` → ServerScriptService.Server, `src/client` → StarterPlayer.StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared, `src/ui` → ReplicatedStorage.UI, `Packages` → ReplicatedStorage.Packages, `ServerPackages` → ServerScriptService.ServerPackages.
- Стек = Kart / roblox-starter: Luau strict, Rokit, Rojo 7.4.4, Wally, StyLua, Selene, Zap 0.6.29, ProfileStore, React-Lua + Flipper, Signal/Trove/Promise.
- Сеть: `net.zap` — единственный источник (владелец coder-systems). Сгенерированные `src/server/net/NetServer.luau` и `src/client/net/NetClient.luau` руками не править; пересборка `zap net.zap`.
- Если Rojo не синкает — запись `.Source` через `execute_luau` по тем же путям + сверка длины.

## Зоны владения
См. GDD §10.2 (таблица ролей). Чужие файлы/инстансы — только через lead.

## Замки
- Studio (запись, Play): `docs/.studio_lock`, формат `роль-задача HH:MM–HH:MM (мск) статус`.
- Blender: `docs/.blender_lock`, только роль 3d.

## Имена и теги
Черновик — GDD §9.1. Финальные имена вносит lead сюда по мере появления.

## Интерфейсы между ролями (lead, 09.11) — менять только через lead
### Персонаж и доска
- Райдер — обычный R15-персонаж игрока (нужен для рэгдолла). Во время заезда `Humanoid.PlatformStand = true`, движение ведёт контроллер coder-ride через HumanoidRootPart (клиент-владелец, raycast к склону, выравнивание по нормали). Доска — `character.Board` (Model), приварена к ногам; точки `FootFront`, `FootBack`, `TrailPoint`.
- Атрибуты на character (ставит клиент coder-ride, читают vfx/sound/ui): `Speed` (studs/s), `Lean` (−1..1), `BalanceZone` ("Green"/"Yellow"/"Red"), `Airborne` (bool), `Tuck` (bool), `EdgeLean` (кант, v2), `Danger` (0..1, близость к падению, v2). `Ride.GetState()` также отдаёт `greenHalf`, `edge`, `danger`.

### Клиентский модуль езды (coder-ride) — `src/client/Ride/init.luau`
- `Ride.Start(startCFrame: CFrame, zone: number, boardId: string)` / `Ride.Stop()`.
- Сигналы (пакет Signal): `Ride.Crashed(info)` где info = `{speed: number, velocity: Vector3, reason: string, distance: number, time: number, maxSpeed: number, angularVelocity: Vector3?, crashType: string?}` (crashType: OverNose / OnBack / EdgeCatch / Washout / Impact / Fall / Generic — v2); `Ride.Finished(info)` = `{time, distance, maxSpeed}`; `Ride.DistanceChanged(distance)`.
- `Ride.GetState()` → `{active, speed, lean, zone, distance, time, maxSpeed}`.
- Статы досок читаются из `src/shared/BoardConfig.luau` (владелец coder-systems): `{Id, Name, Rarity, MaxSpeed, Stability, Grip, Price, RobuxOnly}`.

### Крах и кости (coder-systems) — `src/client/Crash/init.luau`
- Слушает `Ride.Crashed`: рэгдолл (Motor6D → BallSocketConstraint с лимитами), доска отлетает, импульс сохраняется, кости по ударам (`src/shared/BoneConfig.luau`), вызовы `Fx.BoneBreak`, по остановке/6 с → `RunEnd` на сервер.
- **v2 (coder-crash, 10.11):** ждёт от Ride `Crashed.info.crashType` ∈ EdgeCatchHeel / EdgeCatchToe / Washout / OverNose / OnBack / Impact / Fall / Generic (старое `EdgeCatch` делится на Heel/Toe сам), `velocity` (полная скорость тела), `angularVelocity` (необязательно). Лицо персонажа (HRP.LookVector) = сторона носков. Вылет по типу задаёт сам Crash (`CrashConfig.Launch`). Конец — остановка или 8 с.
- Камера падения: `Crash/CrashCamera` (RenderStep `SnowboardCrashCamera`, приоритет Camera+2 — поверх камеры Ride); после краха плавно отдаёт кадр камере Ride.
- Трюки: сигнал `RunClient.Stunt({kind="Flip"|"Air"|"Tumble", value, cash})` — всплывашка; живые счётчики — атрибуты персонажа `CrashTumble` (м), `CrashAirtime` (с), `CrashFlips`; `CrashType` — тип вылета. В `RunEnd.stunts {tumble, airtime, flips}`, в `RunResult` — `tumble, airtime, flips, cashStunts` (входит в `total`).
- Studio-проверка: атрибут игрока `DevForceCrash` = тип → `Ride.ForceCrash("dev")` с этим типом.

### Оркестрация заезда (coder-systems)
- `src/client/RunClient` связывает: кнопку/ворота → `RequestRun` → `RunStart` (S→C: zone, startCFrame, goTime) → отсчёт → `Ride.Start` → крах/финиш → `RunEnd` (C→S: zone, finished, distance, time, maxSpeed, bones) → сервер проверяет и платит → `RunResult` (S→C) → экран итогов (ui).
- Сервер: `src/server/Services/*` (Data на ProfileStore, Run, Economy, Leaderboard). `net.zap` — coder-systems.

### Трасса (level-designer → builder)
- `workspace.Mountain.Zone<N>` (Model). В нём: `StartGate` (Part, тег `StartGate`, атрибут `Zone`, LookVector = вниз по склону), `Finish` (Part-объём, тег `Finish`), центральная линия трассы — Parts тег `TrackNode`, атрибуты `Zone`, `Index` (по порядку сверху вниз; дистанция = прогресс вдоль этой ломаной), поверхности `Snow`/`Ice`, элементы по таблице GDD §3.4 (`Booster`, `Bump`, `Obstacle`, `Soft`, `Pickup`, `Ramp`, `SoftWall`).
- Невидимые служебные Parts: Transparency=1, CanCollide=false, CanQuery=false.
- `workspace.Lobby` — лобби, `SpawnLocation` внутри него.

### Id досок (lead, 09.11) — одинаковые в BoardConfig, Blender и UI
Common: `Rookie` (стартовая, бесплатная), `Pine` · Uncommon: `Glacier`, `Sunset` · Rare: `Thunder`, `Aurora` · Epic: `Phoenix` · Legendary: `Comet`.

## Очередь Studio (10.11, Daniil разрешил короткие проверки)
- Play-проверки ≤ 30 с, только с замком `docs/.studio_lock`. Если Studio в Play у самого Daniil (get_studio_state) — не вмешиваться, ждать/пропустить.
- Очередь: coder-crash v2 → coder-ride v3. Кто первый закончил код — берёт замок; второй ждёт статуса ГОТОВО.

## v4 (10.11 12:40) — трюки, парк, общий спуск. Меняет только lead.
### Теги трассы/лобби (level-designer)
- `workspace.Lobby` — на вершине Zone1. `SpawnLocation` внутри. Край склона: невидимые Parts тег `DropIn` (атрибут `Zone`). Возврат наверх: Part `LobbyReturn` (тег, точка телепорта, LookVector к краю).
- Трамплины: `Ramp` (как было) + атрибут `Size` ("S"/"M"/"L"/"XL"). Обрыв: `Cliff`. Перила/боксы: `Rail`, `Box` — Part, ось скольжения = LookVector, длина = Size.Z, верх = поверхность скольжения.
- Остальные теги — как раньше (TrackNode, Finish, Booster, Bump, Ice, Obstacle, Soft, Pickup, SoftWall, Snow).
### Ride (coder-ride) — `src/client/Ride/*`, новый `src/client/Ride/Tricks.luau`, `src/shared/TrickConfig.luau`
- `Ride.Start(startCFrame, zone, boardId, trackPoints?, initialVelocity: Vector3?)` — старт с текущей скоростью (drop-in).
- Сигналы: `Ride.Trick({name: string, points: number, kind: "Air"|"Grind"|"Bonus"})` (каждый трюк/бонус), `Ride.ComboChanged({points: number, multiplier: number, timeLeft: number, chain: {string}})`, `Ride.ComboBanked({points, multiplier, cash: number, chain})`, `Ride.ComboLost({points, multiplier})`, `Ride.Landed({quality: "Clean"|"Sloppy"})`.
- `Ride.GetState()` += `combo = {points, multiplier, timeLeft}`, `airborne`, `grinding`.
- `Ride.SetTouchInput(edge, weight, tuck, brake?, switchPressed?, jump?: boolean, grab?: boolean)` (обратно совместимо; на тач tuck и grab — одна кнопка: на земле tuck, в воздухе grab).
- Атрибуты character: + `Trick` (текущий трюк в воздухе, строка), `Grinding` (bool), `ComboMult`.
- `Ride.Crashed(info)` += `comboLost: number?`.
### Run (coder-systems) — `src/client/RunClient/*`, `src/server/*`, `net.zap`
- Старт заезда: клиент касается `DropIn` → `RunStartReq(zone)` → сервер подтверждает `RunStart` (без отсчёта) → `Ride.Start(... initialVelocity)`.
- `RunEnd` += `combos: {points, multiplier, cash}[]` (банки за заезд), сервер валидирует (лимиты в EconomyConfig) и платит.
- После итогов → телепорт к `LobbyReturn` (с переходом камеры).
### UI (ui)
- Комбо-метр (очки × множитель, таймер окна, цепочка названий), имя трюка в воздухе, CLEAN/SLOPPY, BANKED +$ / COMBO LOST, бонусы NEAR MISS/SPEED/BIG AIR; тач-кнопки JUMP (крупная), GRAB/TUCK, BRAKE, SWITCH; подсказки ПК по таблице GDD §3-bis.

## v5 трюки (10.11 14:00) — дополнения к v4
- Атрибуты character: `Trick` (полное имя «Backside Rodeo 720 Mute Tweak»), `Grab`, `Tweak` (0..1), `SpinAxis`, `JumpCharge`, `GrindBalance`, `Hype`, `Boosting`, `Uber`.
- `Ride.Trick` += `variety`, `repeats`. События: `SpinRing`, `GrabEnd`, `GrindEnd.parts`, `HypeChanged`, `Boost`.
- Fx-хуки, которые вызывает Ride (если есть): `Fx.SpinRing(rider, axis)`, `Fx.TrickTrail(rider, mult)` (0 = стоп), `Fx.Grab(rider, grabName)`, `Fx.Uber(rider, uberName)`, `Fx.Pop`, `Fx.LandClean`, `Fx.LandSloppy`, `Fx.GrindStart/GrindStop`, `Fx.BoostTrail`, `Fx.ComboBank`.
- Поверхность Terrain: RaycastResult.Material — Snow/Ground снег, Ice/Glacier лёд, Rock/Slate/Basalt камень; тег Part главнее.
- Управление ПК: A/D спин, W/S флип, ЛКМ GRAB (+направление), E BOOST/Uber, Space прыжок, Shift присед, C тормоз, F switch.

## Replay (10.11)
- `require(Client.Replay)`: `Open()`, `Close()`, `Available()`, сигналы `Opened/Closed/StateChanged/Event`, `GetState()`. Временная кнопка REPLAY на итогах — `ReplayConfig.ShowOwnButton` (выключить, когда ui поставит свою).
- **Правило для всех:** Fx вызывать через таблицу `Fx.Name(...)`, не кэшировать функции в локальные — иначе эффекты не попадут в запись повтора.

## v3 систем (10.11) — экономика, уровни, косметика, монетизация
Полный список событий Zap, атрибутов и API RunClient — `docs/reports/coder-systems_v3.md` (раздел для ui/vfx/builder) — он часть контракта.
- Style (очки крутости) считает сервер; leaderstats Level/Style/Cash. События: LevelUp, ReviveOffered; `RunClient.Revive()`.
- Косметика: `CosmeticConfig`, ассеты `Assets.Gear.<Id>`, `Assets.BoardParts.*` (атрибут `BoardSlot`); эффекты — атрибуты игрока `Fx_<Slot>`.
- Пьедесталы: Parts тег `Podium`, атрибут `Rank` 1–3 (ставит builder).
- UberWindow (bool, атрибут character, v7): Uber можно начать сейчас — для подсказки ui.

## v4 систем (10.11, coder-systems v4)
- Доска крупнее: `RideConfig.BoardModelScale` = 1.3 — сервер (BoardService) делает `ScaleTo` у доски на персонаже и у статуй; `RideConfig.StanceHalf` = 0.95 × масштаб (IK ног). Кто строит доску сам (Replay-манекен, призрак, превью с райдером) — тоже `ScaleTo(BoardModelScale)`.
- `BoardService.Attach(char, board, custom, deckOffset?)` — deckOffset = место «пространства деки» от HRP (статуи).
- Статуи пьедестала: позы `src/server/Podium/Poses.luau` (по Rank: Trophy / Shoulder / Lean), атрибут статуи `Pose`.
- lb 19.11: TOP RIDERS и пьедестал — ОДИН список: Zap `PodiumSync` kind `AllTime` (до 10 записей, `RunConfig.Podium.Top`), значение = лучший Style Score одного заезда за всё время (`Data.BestStyle`, OrderedDataStore `StyleBest_v1` + живые игроки сервера). Табло = все 10 строк (`RunClient.Podium("AllTime")`), пьедестал = ранги 1–3. Аватары лобби — общий `src/server/Podium/Avatar.luau`.
- lb 19.11: чемпион табло TOP SPENDERS / MOST PLAYED — builder ставит BasePart с тегом `StatChampion` и атрибутом `Kind` = `Spenders` | `Played` (сейчас `Lobby.TopSpenders.ChampionStand.Spot`, `Lobby.MostPlayed.ChampionStand.Spot`); сервер (`Progression/StatChampionService`) ставит на верх точки аватар №1 (папка `workspace.StatChampions`, тег `ChampionStatue`, атрибуты `UserId`/`PlayerName`/`Rank`=1/`Kind`/`ValueText`), танец через Animator. Плашка — `ui/world/PodiumPlates` (3-я строка = `ValueText`).
- lb 19.11: Studio-тест табло без записи в DataStore — атрибут `workspace.LeaderboardDevMock = true` только в Play (Server), учитывается только в Studio.
- Zap: `PlayerDataSync.casePity[{caseId, left, every}]` → `Store.CasePity(caseId) → left, every` («Epic+ in left»).
- Zap: `UberFx(name)` C→S / `UberFxShow(userId, name)` S→C (unreliable): Uber чужих райдеров → `Fx.Uber(char, name)` (RunClient/UberRelay, сервер FxRelayService, ≤1 раз/с, только RideState Riding).
- v8 (10.11): атрибут игрока `Setting_CamZoom` (6..24, по умолчанию 8.2); событие Ride `UberEnd`; поле `ubers` в сводке посадки; `UberChainBonus` ×1.5 за второй Uber в прыжке.

## Dev-автостарт (11.11, после бага «игра начинается в лобби»)
- Автозаезд в Studio срабатывает только при ДВУХ атрибутах workspace: `RideDevAutoStart` (true = зона 1, число = зона) и `RideDevAutoStartArmed = true`; DevStart снимает `Armed` после первого запуска.
- **Каждый агент после Stop обязан сбросить оба атрибута в nil** (и `DevPlayStart` у игрока не оставлять).

## Монетизация v5 (coder-systems, 11.11) — подробно: docs/reports/monetization_v5.md
- Shared: `ProductConfig` (все Robux-товары по ключу: Pass.* / Board.* / Bundle.* / Starter / Cash.n / Weekly.* / Case.<Id>.n / Item.* / Revive), `BundleConfig`, `WeeklyConfig` (витрина по номеру недели, UTC понедельник), `CaseConfig` (все кейсы + шансы + Secret Case досок).
- Сервер: `ProductService.Grant(player, key)` — единая выдача (ProcessReceipt / Studio). `WeeklyShopService` — Zap `BuyWeekly{id}` (Cash).
- Клиент: `RunClient.BuyProduct(key)`, `BuyWeekly(id)`, `Weekly()`, `WeeklySecondsLeft()`; DevAction `Buy.<key>` (Studio, Id = 0).
- Zap: PlayerDataSync += `xpX2, starterPack, bundles[]`, ownedBoards до 64; ShopReply.action += `Weekly`. Атрибут игрока `XpX2`.
- Редкость `Secret` (выше Mythic) во всех типах; BoardConfig: поля `RobuxId, PriceR, Placeholder`, Source `Robux|Case|Weekly`.

## Зоны лобби v2 (coder, 11.11) — `src/client/ui/world/LobbyInteract.luau`
- Единственный источник — Part в workspace (builder: `workspace.Lobby.Zone_<Name>` или внутри витрины) с тегом `LobbyInteract`. Кодовых запасных зон (HUTS) больше нет: нет Part — нет зоны.
- Атрибуты: `Opens` (обяз., id окна из `ui/windows/Registry`: "CashShop" = хижина SHOP за Cash, "Shop" = ROBUX SHOP, "Locker", "Daily", "Boards", …), `Section`, `Product` (аргументы окна), `Label` (текст таблички, по умолчанию upper(Opens)).
- Срабатывание: корень персонажа внутри коробки Part (CFrame/Size, повороты учитываются). Размер и положение — дело builder; рекомендуемая зона — площадка перед прилавком, высота ≥ 10 стад. Part: Anchored, CanCollide/CanTouch/CanQuery = false, Transparency = 1.
- Настройки в `LobbyInteract.CONFIG` (POLL 0.1 с, EXIT_MARGIN 1.5, CLOSE_ON_EXIT = false).
- v9 (11.11): зона с `Product` = ключ ProductConfig — **прямая покупка**, окно не открывается: ProximityPrompt на соседнем `DiscTop` (или на зоне), E/тап → `RunClient.BuyProduct(key)`. Куплено → промпт скрыт, табличка «OWNED». Id = 0 → тост «Product not set up yet» + warn.
- v10 (11.11): исключение — `Product` = "Case.*" (Secret Case) **не** прямая покупка: вход в зону открывает окно `Opens` (ROBUX SHOP, `Section="Cases"`, карточка Secret Case подсвечена), промпта нет.
- Dev (Studio, Play): атрибут LocalPlayer `UiDevWindow` = "close" | "<window id>" — закрыть/открыть окно (ui/WindowStore). ui-phone-audit 12.11: можно с args — "<id>|key=value|…" (напр. "Locker|tab=Board", "Shop|section=Cash").

## Secret Case v10 + ауры витрины (coder, 11.11) — docs/reports/secret_pity_auras.md
- `CaseConfig.Secret`: `Guarantee = "Seraph"`, `PityKey = "SecretSeraph"`, `PityMin = "Secret"`, `PityEvery = 10` (Odds не менялись). Логика одного открытия — `CaseConfig.Next(case, streak, x, owns) → item, newStreak` (CaseService зовёт её в Mutate). Seraph есть → гарантия = `CaseConfig.GuaranteeItem` (самая редкая недостающая доска; есть всё → Seraph-дубль → Cash).
- Профиль: `Data.CasePity.SecretSeraph` (по умолчанию 0); старый `CasePity.Secret` удаляет migrate. Zap без изменений: `casePity[{caseId="Secret", left, every}]` — left теперь «до гарантированного Seraph».
- ui: `Sections.pityLabel(c)` / `pityText(c)` — «SECRET GUARANTEED in N» у кейса с `Guarantee`.
- BoardAura: Id модели — `BoardAura.IdOf(model)` (атрибут `BoardId` → имя → имя без «Board_»). Клиент сам ставит тег `BoardAura` моделям workspace с атрибутом `AuraMode` (если builder забыл тег). Модели витрины — `ModelStreamingMode = Atomic`.

## Экран загрузки (loading-screen, 11.11) — docs/reports/loading_screen.md
- Код: `src/first/Loading` (Rojo → `ReplicatedFirst.Loading`, LocalScript + модули Config / Screen / Preloader / PreloadList; v2 — лёгкий 2D-экран, без пролёта). Все тексты, тайминги, подсказки — в `Config` (название игры = одна константа `GAME_TITLE`).
- Атрибут LocalPlayer `LoadingState`: `"Loading"` → `"Done"` (v2: автопереход без PLAY — загрузка готова/таймаут 20 с и ≥2.5 с → Done, экран гаснет 0.5 с).
- **Кто показывает UI или запускает музыку — ждёт `Shared.LoadingGate.Wait()`** (уже стоит в `UiBoot`, `ProgressionBoot`, `Audio/Boot`). Новый клиентский скрипт с ScreenGui / музыкой — тоже ставит эту строку первой. Нет экрана загрузки (атрибут не появился за 3 с) — Gate пропускает.
- Пока экран открыт: камеру не трогаем (кроме MODE "Cutscene", см. ниже), управление персонажем выключено (PlayerModule Controls), CoreGui (список игроков, чат, рюкзак, эмоции) скрыт; при Done всё возвращается.
- **Studio / агенты: атрибут workspace `SkipLoading = true` — экран не показывается** (LoadingState сразу "Done"). Автостарт заезда (`RideDevAutoStart` + `RideDevAutoStartArmed`) тоже пропускает экран. Работает только в Studio (скрипт ждёт репликацию атрибутов до 3 с); после теста сбросить SkipLoading в nil, иначе Daniil не увидит экран.
- **Кат-сцена (18.11, `Config.MODE = "Cutscene"`)**: пока экран загрузки открыт, камера `Scriptable` у модуля `Loading.Flyover` (RenderStep `SnowLoadingFlyover`), свой персонаж локально скрыт (LocalTransparencyModifier) до подлёта. Камеру `Custom` + `CameraSubject = Humanoid` модуль возвращает ДО `LoadingState = "Done"` — после Gate камера обычная. Точки облёта: `workspace.Lobby.CutscenePoints.Center / Orbit` (невидимые Part, builder может двигать; не удалять). `MODE = "Screen"` — старый 2D-экран, камеру не трогаем.
- **Профиль игрока (loading-dataready, 19.11)**: сервер `DataService` ставит атрибуты игрока `DataState` = `"Loading"` → `"Ready"` | `"Failed"` (ProfileStore не загрузил, затем Kick) | `"Ended"` (сессия кончилась, Kick) и `DataReady = true` (через Heartbeat после отправки снимка данных клиенту; при конце сессии → nil). **Экран загрузки выпускает только при ассетах (или их таймауте 20 с) И `DataReady` И (2D-путь) персонаже**; без профиля таймаута нет — после `Config.DataSlow` (30 с) статус «STILL LOADING YOUR PROFILE...», при `Failed` — «COULD NOT LOAD YOUR PROFILE - PLEASE REJOIN». UI: хук `ui/hooks/useDataReady` — PLAY / GO / AGAIN серые «LOADING...» до DataReady; `RunClient.PlayStart` без профиля не шлёт PLAY, а при ответе `NotLoaded` ждёт DataReady и повторяет старт один раз. Dev (только Studio): `workspace.DevDataDelay = N` — задержать загрузку профиля на N с (≤120), после теста → nil.
- Предзагрузка: все дети `ReplicatedStorage.Assets.*`, `workspace.Lobby`, стрим карты вокруг `Config.StreamPoints`, все id из `PreloadList` (генерируется: `python3 tools/gen_preload_list.py` — **перезапускать после добавления иконок/текстур/звуков** в src/shared или src/client).

## Обучение (11.11, tutorial)
- Профиль `Data.TutorialDone`; Zap `Settings.tutorialDone`; клиент `Client.Tutorial` (Step / Changed / Completed / Reset / Active / Start), `Bridge.Tutorial`.
- `ui/hud/TouchLayout` — единственный источник позиций тач-кнопок (TouchControls и подсказки).
- Dev: `workspace.TutorialDevStep = 1..6` — показать подсказку N; `0` — прогнать сценарий даже при TutorialDone; `workspace.TutorialDevAuto = true` — сценарий сам «нажимает» на каждой заморозке + лог стадий (только Studio), вернуть nil после теста.
- v2 сценарный (12.11): `Client.Tutorial` + `Frozen()` / `FrozenChanged(on)`, шаги 1 TURN · 2 JUMP · 3 SPIN · 4 FLIP · 5 UBER · 6 READY. Ride: `SetDirector(fn?)` (fn(ctrl, input, dt) → input?, frozen?), `SetAssist({gravityMul, forgive, minSpeed, maxSpeed}?)`, `FillHype()`, `TryUber()`, `IsFrozen()`, событие `Event("Freeze", on)`. Кикер для автопилота = модель с дочерним `Lip` и гранями с тегом `Ramp`. `Client.TutorialFx`: ColorCorrection `Lighting.TutorialFreeze`, `EqualizerSoundEffect TutorialMuffle` в шинах Music/Sfx/SFX.

## Micro-air (11.11, ride v10)
- На микро-подлёте: атрибут персонажа `Airborne` = false, `UberWindow` = false; `Takeoff` не шлётся; при переходе в настоящий полёт — `Takeoff(false)`.
- `BeginOpts.rail` — новое поле. RideConfig: `MicroAirMaxTime` 0.45, `MicroAirMaxHeight` 2, `MicroAirSteerMul` 0.9.
- Dev: `workspace.RideAirDebug` — лог `[Ride.Air]`, вернуть nil.

## Награда за группу (coder group-reward, 11.11) — docs/reports/group_reward.md
- Shared `GroupConfig`: `GROUP_ID` (0 = не настроено — **Daniil даст id**), `GROUP_NAME` (текст окна, "" → «our group»), `BOARD = "Community"` (Snow Crew, Rare, BoardConfig `Source = "Group"`), `CACHE_TTL` 10 с, `MIN_RECHECK` 1.5 с, `KIOSK_TAG = "FreeRewardKiosk"`, `PROMPT_DIST` 12.
- Сервер `GroupRewardService` (Boot после WeeklyShopService): Zap `ClaimGroupReward` (C→S, без данных) → проверка членства `Player:IsInGroupAsync` (pcall), при false — свежая `GroupService:GetGroupsAsync` (серверный кэш IsInGroupAsync живёт всю сессию); свой кэш «состоит» 10 с, чаще 1.5 с не проверяет. Состоит и не получал → `OwnedBoards.Community = true`, `GroupRewardClaimed = true` (доску не надевает). `GROUP_ID = 0`: Studio — выдача без проверки + warn; живая игра — `NotConfigured`.
- Ответ: `ShopReply{action = "Group", ok, error = NotInGroup | NotConfigured | Owned | Busy | NotLoaded | BadId, id = "Community"}` (в enum ShopReply добавлены `Group`, `NotInGroup`, `NotConfigured`). `PlayerDataSync.groupReward: boolean`.
- Профиль: `Data.GroupRewardClaimed` (шаблон и миграция → false). Лайк игре проверить нельзя — не условие, UI только просит.
- Клиент: `RunClient.ClaimGroupReward()`; модуль `Client.GroupReward` = `Bridge.Group` (Configured / Claimed / Claim / CanPrompt / PromptJoin (yields → "Joined"|"Pending"|"Already"|"None"|"Unavailable", `GroupService:PromptJoinAsync`) / IsMember (yields, только для галочки) / Name / Id / Link).
- UI: окно `FreeReward` (Registry), тосты в UiRoot (`Snow Crew is yours!` / `Join the group first, then press CLAIM again`).
- **Для builder:** стойка FREE в лобби — BasePart (или Model: PrimaryPart / первая BasePart) с тегом `FreeRewardKiosk`. Клиент сам вешает ProximityPrompt «FREE BOARD» (E / X / тап, без удержания, 12 studs, сквозь стены), открывает окно; получено → «CLAIMED», окно не открывается. Только фаза Lobby. Надпись FREE и сама стойка — дело builder.

## Аналитика: как добавить событие (14.11)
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

## Онбординг интерфейса v3 + отладка туториала (ui-onboarding-v3, 17.11) — docs/reports/tutorial.md «v3 onboarding»
- Клиент `ui/onboarding/Onboarding` (`Start(pg)` из UiBoot, `Restart(pg?)`, `Running()`, шаги в `CONFIG.Steps`) + вид `ui/onboarding/Spotlight` (ScreenGui `SnowOnboarding`, DisplayOrder 25). Новичок (TutorialDone = false и `totalRuns` = 0): PLAY → строка Main Line (`Line<N>` в окне Play) → `GoButton` → заезд (дальше сценарный туториал v2).
- Имена-якоря (не переименовывать): Plate `PlayButton` (SnowLobby), строки `Line<N>` и ActionButton `GoButton` (окно Play, SnowUI). `ActionButton` получил проп `name`.
- **`Shared/DebugConfig`: `DEBUG_TUTORIAL_BUTTON = true` (false — выключить), `DebugUsers = { 7814861363 }` (Daniil)** — кнопка RESTART TUTORIAL в HUD лобби (над Level/Cash), видна в Studio или DebugUsers: TutorialDone = false (через SaveSettings, как SHOW AGAIN) + онбординг сразу с шага PLAY.
- Аналитика v2 (19.11): онбординг-воронка 18 шагов строго по времени (`Analytics/Config.Onboarding`, docs/analytics.md); прожектор новичка шлёт только SKIP → `Analytics.Send("Skip", "Guide", <шаг>)` (UiPlayTap/UiStartPick/UiGo и `Config.OnboardingUi` убраны).
- Аналитика v2: Zap `AnalyticsClient.kind` + `Where` (a = значение из `Config.Where`; клиент `AnalyticsWhere` → `Analytics.Where(w)`, сервер — свой лимит `Config.WhereMax` 20/10 с, белый список) и `Skip`. Событие `Leave` (Where / Runs / New) — `Analytics/Session` в PlayerRemoving + BindToClose.
- Аналитика v2: атрибут LocalPlayer `LoadingStage = "Cutscene"` (ReplicatedFirst/Loading, начало пролёта) → шаг LoadingDone; `Tutorial.Changed(READY)` → шаг TutorialDone; `RunManager.cancel` → `Analytics.RunCancelled(why)`; поле профиля `AnalyticsV2 = { Mask, Sessions, RunBase }`.
- Dev (Studio): `workspace.OnboardingDev = true` — онбординг при любом профиле + лог `[Onboarding]`; `workspace.OnboardingDevAuto = true` — шаги «нажимаются» сами через 1.2 с. После теста nil.
- Камера езды: `RideConfig.CamDistance` 9.3 (было 8.2), `CamZoomLegacyDefault = 8.2` — сохранённые в профиле 8.2 = «не задано» → берётся CamDistance.

## Стриминг (streaming-fix, 19.11) — docs/reports/streaming_fix.md
- Workspace (в Place, не в Rojo): `StreamingEnabled = true`, `StreamingIntegrityMode = Disabled` (никаких системных пауз «gameplay paused»), `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`, `StreamOutBehavior = Opportunistic`. PauseOutsideLoadedArea/MinimumRadiusPause НЕ ставить: на 150–230 studs/s они паузят посреди спуска. Default не ставить: его смысл Roblox может поменять.
- Стрим вперёд во время заезда — ТОЛЬКО клиент `src/client/RunClient/StreamAhead.luau` (Heartbeat из RunClient, фаза Riding): раз в 0.6 с `RequestStreamAroundAsync` в точке на ~2.5 с хода вперёд по ломаной трассы (RunStart.track; без неё pos + скорость×2.5 с), 96–600 studs, таймаут 2 с, один запрос за раз. Сервер во время Riding стрим не просит (старт/PlayPrep/Revive — PlayService/RunManager, как раньше). Studio-отладка: атрибут LocalPlayer `DevStreamAhead` = число запросов (только Play).
- Земля не догружена: луч Ground не нашёл опору → обычный «воздух» (AirStep), приземление, когда Terrain придёт; провал ниже рельефа ловит OffTrack "below" (крах), не зависание.
- Запасные персонажи (CharacterService) — `ServerStorage._SpareChars` (не ReplicatedStorage: не реплицировать всем клиентам). Никто на клиенте их не ищет.
- Любая модель, которая должна быть у клиента всегда, — `ModelStreamingMode = Atomic/Persistent/PersistentPerPlayer` (как доска в BoardService), не полагаться на радиус.
