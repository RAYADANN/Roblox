# coder-systems v1 — данные, заезд, крах/кости, экономика, рейтинг, Robux
09.11 · coder-systems. Снапшот прежних файлов каркаса: `docs/snapshots/coder-systems_v1/`.

## Файлы
**Сервер** (`src/server`)
- `Boot.server.luau` — запуск сервисов по порядку (pcall на каждый).
- `Services/DataService` — ProfileStore (`PlayerData_v1`), сессионная блокировка, миграции, Reconcile, leaderstats **Cash** и **Best** (метры), атрибуты Player `Board`/`Vip`/`CashX2`/`UnlockedZones`, синхронизация `PlayerDataSync`.
- `Services/TrackService` — StartGate, ломаная TrackNode (длина, точки), число пикапов участка. Кэш сбрасывается при изменении тегов.
- `Services/CharacterService` — группа коллизий `Rider` (райдеры не сталкиваются), рэгдолл-риг каждому персонажу; **запасной путь R6→R15**: пересборка через `GetHumanoidDescriptionFromUserId` + `CreateHumanoidModelFromDescription(R15)`.
- `Services/BoardService` — доска на персонаже **создаётся на сервере** (`character.Board`, Weld `HRP.BoardWeld`, модель из `Assets.Boards.<Id>`, иначе заглушка в цвете редкости), отрывается при крахе.
- `Services/RunManager` — жизненный цикл заезда, `RideState`, таймаут, начисление, рекорды, призрак.
- `Services/RunValidate` — античит и расчёт денег (чистые функции).
- `Services/EconomyService` — покупка и экипировка доски, покупка участка, ежедневная награда.
- `Services/MonetizationService` — единственный ProcessReceipt (идемпотентный, как в Kart), game passes.
- `Services/LeaderboardService` — рейтинг сервера по участкам.
- `Services/DevService` — Studio-only DevAction.
- `Util/Base64` — сохранение буфера призрака в DataStore.

**Shared**: `BoardConfig`, `BoneConfig` (20 костей + суставы), `EconomyConfig`, `RunConfig`, `Ragdoll` (общий модуль рэгдолла), `Fx` (заглушка — наполнит vfx).

**Клиент**: `Boot.client.luau`; `Crash/init` (рэгдолл, доска, конец краха), `Crash/Bones` (переломы); `RunClient/init` (оркестрация + API для ui), `RunClient/Store` (кэш данных), `Gates` (LobbyStart), `Pickups`, `OffTrack`.

## События Zap (`net.zap`, пересобран 0.6.29)
| Событие | Направление | Суть |
|---|---|---|
| PlayerDataSync | S→C | cash, equippedBoard, ownedBoards, unlockedZones, vip, cashX2, records[{zone,bestDistance м,bestTime,finished}], dailyStreak, dailyNextAt (unix), totalRuns |
| RequestRun | C→S | zone |
| RunStart | S→C | runId, zone, startCFrame, goTime (ServerTimeNow), boardId, ghost buffer?, track (точки TrackNode) |
| RunCrashed | C→S | runId — сервер ставит Crashed, рэгдолл и отрыв доски видны всем |
| RunEnd | C→S | runId, zone, finished, aborted, distance (studs), time, maxSpeed, pickups, bones[{bone,speed}], ghost? |
| RunResult | S→C | accepted, finished, aborted, distance (м), time, maxSpeed, bones[{bone,cash}], cashDistance/Bones/Pickups/Finish, multiplier, total, newRecord, recordKind (None/Distance/Time) |
| LeaveResults | C→S | экран итогов → лобби (респаун) |
| BuyBoard / EquipBoard | C→S | id |
| UnlockZone | C→S | zone (строго следующий) |
| ClaimDaily | C→S | — |
| ShopReply | S→C | action (BuyBoard/EquipBoard/UnlockZone/ClaimDaily/Robux/Run), ok, error?, id?, amount? |
| LeaderboardSync | S→C | zone, entries[{userId,name,distance м,time,finished}] (топ-10) |
| DevAction | C→S | key (только Studio) |

## Поток заезда
Ворота `LobbyStart` (касание или ProximityPrompt «Ride/Unlock») / PLAY → `RunClient.RequestRun(zone)`. Если участок закрыт — сигнал `ZoneLocked(zone, price)`. Иначе сервер:
1. проверяет профиль, открытый участок и кулдаун;
2. при надобности делает свежего персонажа (после рэгдолла);
3. ставит доску;
4. телепортирует на `Mountain.Zone<N>.StartGate` (+3.5 studs, взгляд по LookVector) и стримит область;
5. шлёт `RunStart`; RideState = Countdown, в goTime → Riding.

Клиент якорит HRP на воротах, считает 3-2-1 до goTime (`Countdown(n)`), затем `Ride.Start` + `Ride.PlayGhost`.
- **Крах**: `Ride.Crashed` → `RunCrashed` → `Crash.Begin`. Конец краха: тело почти остановилось (< 3 studs/s 0.7 с, не раньше 1.2 с) или 6 с → `RunEnd` с костями.
- **Финиш**: `Ride.Finished` → 1.5 с скольжения → `RunEnd`.
- Сервер проверяет и платит → `RunResult` → RideState Results. Если `RunResult` не пришёл за 8 с — клиент сам уходит в лобби.
- **LOBBY**: `RunClient.Leave()` → респаун в лобби. **AGAIN**: `RunClient.Again()`.
- **R / Y**: `Restart()`. Во время езды — прерывание (платится только дистанция, без рекорда) и сразу новый старт; во время краха — крах засчитывается с уже сломанными костями.
- Пока ui не вызвал `RunClient.SetResultsUi(true)`, через 5 с после итогов автоматический возврат в лобби.
- **Вылет с трассы** (просьба lead): каждые 0.15 с — по горизонтали > 120 studs от ломаной TrackNode или ниже неё на 45 studs → крах «offtrack». Точки трассы приходят с сервера, потому что включён StreamingEnabled. Если coder-ride добавит `Ride.ForceCrash(reason)`, будет вызван он; иначе `Ride.Stop` + рэгдолл с сохранённой скоростью.

## Валидация (RunValidate)
- time ≤ серверного времени с goTime + 2.5 с;
- maxSpeed ≤ 165;
- distance ≤ min(длина трассы × 1.04, maxSpeed × time + 40);
- финиш: ≥ 90% трассы, time ≥ мин. по скорости, расхождение с сервером ≤ 6.5 с;
- пикапы ≤ min(на участке, 3/с);
- кости только при крахе (сервер получил RunCrashed), уникальные, из BoneConfig, скорость удара ≤ max(maxSpeed, MaxSpeed доски) + 60. Деньги за кости сервер считает сам;
- потолок Cash за заезд (2500/4000/6000).

Нарушения обрезаются и пишутся в лог `[Run] suspicious`. Проверено в Edit на копиях модулей: краш, финиш, чит.

## Рэгдолл и кости
- Суставы R15 в этой версии Roblox — **AnimationConstraint** (Avatar Joint Upgrade), не Motor6D. `Ragdoll` поддерживает оба вида.
- 14 суставов: 10 BallSocket (шея 35°/±45, пояс 25°/±30, плечи 100°/±70, бёдра 75°/±30, запястья, лодыжки) + 4 Hinge (колени 0…−140°, локти 0…140°). У всех лимиты и трение — без «желе». Root (HRP↔таз) не трогается.
- 15 коллайдеров (×0.85 от части тела, голова — шар), группа `Rider`.
- Проверено на R15-риге вне DataModel: оси сустава правильные (бедро вниз, шея вверх, колено по правому вектору), Enable выключает все 14 суставов.
- **Перелом**: скачок скорости части тела ≥ 32 studs/s за кадр при касании мира (≤ 0.12 с), между переломами ≥ 0.08 с; каждая кость — один раз. Деньги = Base × Mult × clamp(speed/40, 0.5, 3) × (x2/VIP — только для всплывашки).
- **Доска**: рвётся `HRP.BoardWeld`. У владельца летит локальная копия (без задержки сети), у остальных — серверная (Detach), исчезает через 8 с.

## Экономика (EconomyConfig)
`Cash = метры × 0.5 + Σ кости + пикапы × 5 + финиш (300/500/800)`, затем × x2 (game pass) × 1.2 (VIP). 1 stud = 0.28 м. Zone1: трасса 4611 studs ≈ 1290 м, 41 снежинка.

| Исход (Zone1, без множителей) | Cash |
|---|---|
| Ранний крах: 150 м, 40 studs/s, ~5 костей | ~135 |
| Крах на 784 м, 2 кости (тест валидатора) | 570 |
| Крах на 800 м на 90 studs/s, ~8 костей | ~670 |
| Финиш (тест валидатора, 30 пикапов) | 1094 |
| Максимум краха (все 20 костей ×3) | ~1760 |

Хорошая езда выгоднее раннего краха в 4–8 раз.

**Доски** (Stability/Grip — множители, 1 = стартовая, как читает Ride):

| Id | Редкость | MaxSpeed | Stab | Grip | Цена |
|---|---|---|---|---|---|
| Rookie | Common | 90 | 1.00 | 1.00 | 0 (стартовая) |
| Pine | Common | 94 | 1.04 | 1.06 | 1500 (~2 заезда) |
| Glacier | Uncommon | 98 | 1.08 | 1.30 | 4000 |
| Sunset | Uncommon | 104 | 1.06 | 1.12 | 7500 |
| Thunder | Rare | 112 | 1.12 | 1.18 | 15000 |
| Aurora | Rare | 110 | 1.25 | 1.30 | Robux (VIP) |
| Phoenix | Epic | 120 | 1.20 | 1.30 | 40000 (~45 заездов) |
| Comet | Legendary | 130 | 1.35 | 1.45 | Robux (пропуск 399 R$) |

- **Участки**: Pine Ridge 6000 (~6–8 заездов), Ice Canyon 25000.
- **Ежедневная награда**: 150/200/300/400/500/700/1200; раз в 20 ч, серия сбрасывается после 48 ч.
- **Robux** (все ID = 0, заполнит Daniil): x2 Cash 149 R$, VIP 249 R$ (Aurora + ×1.2 + атрибут Vip), Comet 399 R$, наборы 2500/12000/40000 Cash за 49/199/499 R$.

## API для ui
`local RunClient = require(StarterPlayerScripts.Client.RunClient)`

**Функции**: `RequestRun(zone)`, `Again()`, `Leave()`, `Restart()`, `Phase()`, `SetResultsUi(true)`, `LiveCash()`, `BuyBoard(id)`, `EquipBoard(id)`, `UnlockZone(zone)`, `ClaimDaily()`, `Leaderboard(zone)`, `Dev(key)`.

**Сигналы**:
- `PhaseChanged(phase)` — Lobby / Starting / Countdown / Riding / Crashed / Results;
- `Countdown(n)` — 3, 2, 1, 0 = GO;
- `RunStarted(zone, boardId)`;
- `BoneBroken({bone, name, part, speed, cash}, part)` — всплывашка «CRACK! Left Femur +$12»;
- `PickupTaken(count)`;
- `Result(RunResult)`;
- `ZoneLocked(zone, price)`;
- `OffTrack(why)`;
- `LeaderboardChanged(zone, entries)`.

**Данные**: `RunClient.Store.Data` (как PlayerDataSync), `Store.DataChanged`, `Store.ShopReply(reply)`, `Store.Owns(id)`, `Store.Unlocked(zone)`, `Store.Record(zone)`.

Robux-покупки UI открывает сам: `MarketplaceService:PromptGamePassPurchase/PromptProductPurchase` с ID из `EconomyConfig.Robux`. Студийная выдача: `RunClient.Dev("Robux.X2" | "Robux.VIP" | "Robux.Comet" | "Robux.Pack1..3" | "Cash.Add" | "Zones.All" | "Boards.All" | "Daily.Reset" | "Data.Reset")`.

**Табло `LeaderBoard`** (`workspace.Lobby.LeaderBoard.Base`): рисовать на клиенте из `RunClient.Leaderboard(zone)` + `LeaderboardChanged`. Сортировка: прошедшие участок — по времени, затем остальные — по дистанции, топ-10.

## API для vfx (`src/shared/Fx`, заглушка)
`SnowSpray`, `Boost`, `Wobble`, `Crash(rider, impact)`, `BoneBreak(part, boneName, amount)`, `Record(rider)` — по GDD §9.1. Добавлена `Fx.Pickup(part)` (подбор снежинки; группа скрывается локально). `Fx.Record` вызывается при `newRecord` в итогах.

## Нужно от других
- **Daniil / lead**: Game Settings → Avatar → **R15** (код делает пересборку R6→R15, но это запасной путь: один лишний спавн); ID Robux-товаров в `EconomyConfig.Robux`; включить API Services для настоящих сохранений (без них ProfileStore работает в MOCK).
- **coder-ride**:
  1. `Ride.ForceCrash(reason)` — штатный крах для вылета с трассы (сейчас запасной путь через Stop);
  2. Ride уже находит серверную `character.Board` — не уничтожать её в `Ride.Stop` (created=false — OK);
  3. в `DevStart` boardId `"Starter"` → `"Rookie"`;
  4. призрак ≤ 24 КБ (лимит net.zap; GhostMaxSamples 1800 × 20 Б = 36 КБ — ограничить до ~1200 сэмплов / 120 с, иначе призрак длинного заезда не сохранится).
- **ui**: экран итогов из `RunClient.Result` + `SetResultsUi(true)`; магазин; выбор участка; табло; тосты из `Store.ShopReply`.
- **vfx**: наполнить `Fx` (сейчас пустые функции).
- **builder**: на `LobbyStart` можно положить свой ProximityPrompt — код возьмёт его, иначе создаст `RunPrompt`.

## Проверка
- Studio-замок был занят (level-designer, затем builder-world до 23:59) — **Play не запускал**.
- Rojo синкнул все файлы; `loadstring` всех скриптов Server/Client/Shared — без ошибок.
- В Edit на клонах модулей проверены: Base64 туда-обратно, RunValidate (краш/финиш/чит), Ragdoll.Build/Enable на R15-риге.
- **Нужна одна проверка Play ≤ 20 с** («грузится без ошибок» + LobbyStart → отсчёт → старт), когда освободится замок.

## Риски
- Порог перелома (32 studs/s) и трение суставов подобраны расчётом; нужен просмотр падений Daniil (ручки — `RunConfig.BoneImpactSpeed`, `BoneConfig.JointFrictionScale`/`Joints`).
- Пересборка R6→R15 даёт один лишний спавн при входе.
- Кламп высоты `OffTrackBelow` = 45 studs: если на трассе есть глубокие овраги под ломаной, поднять значение.

## fix crash dir (10.11, small-fix-1)
Снимок: `docs/snapshots/small-fix-1/Crash_init.luau`. Studio не трогал.
- `Crash.Begin`: если в info есть `angularVelocity` — вращение рэгдолла = оно × (1 ± 15 %), вместо случайного кувырка. Без него: прежний кувырок, но `CrashTumble × 0.25`. Тип info расширен (`angularVelocity`, `crashType`).
- `crashType` пишется атрибутом `CrashType` на character (по умолчанию "Generic") — Fx/итоги могут читать оттуда.
- net.zap НЕ менял. Если серверу нужен crashType в `RunEnd`/`RunResult` — нужно новое поле (напр. `crashType: string.utf8(..16)?`) в net.zap + пересборка zap + RunClient (около строки 253). Решает lead.
- Не проверено в Play.
