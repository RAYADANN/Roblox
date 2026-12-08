# coder-core v1 — двери, конвейер, миры, забег, хранитель
17.11.2026 · coder-core. Play не запускался (по брифу). Проверка: `luau-lsp analyze` (strict, Roblox-типы, rojo sourcemap) по src/server, src/client, src/shared — **0 ошибок**, с net.zap v1.1 (recSpeed f64) и SpeedConfig.WalkSpeedFromStat. Снапшоты: `docs/snapshots/coder-core_v1/before.tgz` (весь src до), `after.tgz` (мои файлы). `sys_sync.tgz` там же — служебная копия, удалить (у меня нет прав на удаление).

## Что сделано
- **DoorConfig**: 5 редкостей. Цены $100 / 1.5K / 30K / 300K / 3M. Рекомендуемая скорость — **стат** (GDD §15): 0 / 5K / 100K / 2.5M / 100M. Веса конвейера 60/25/10/4/1. Пулы миров — GDD §3. Имена: Wooden / Iron / Crystal / Golden / Cosmic Door. Цвет берётся из RarityConfig. Ещё: `Roll`, `PickWorld`, `MakeModel` (ассет или заглушка), `WalkSpeedFromStat` (прокси к SpeedConfig), `Short` (K/M/B).
- **WorldConfig**: 7 миров. Для каждого: имя для билборда, хранитель, длина маршрута заглушки 150…300, разброс скорости хранителя ±4…8 %, цвет. Плюс все числа забега, хранителя, анти-чита, кат-сцены и заглушки мира.
- **Сервер `Doors/`**: `init` (покупка, дверь у базы, жизненный цикл), `Conveyor` (логическая лента; ConveyorSync), `WorldCopy` (клон шаблона в слот), `StubWorld` (мир-заглушка), `Types`.
- **Сервер `Run/`**: `init` (вход, зрители, Grab, сейф-зона, выход, поимка, смерть/выход игрока), `Guardian` (NPC и автомат состояний), `Loot` (лутбокс на пьедестале или в руках), `AntiCheat`.
- **Клиент `Run/`**: `init` (состояние, сигналы, действия), `Conveyor` (локальные модели дверей на ленте, промпт Buy), `Signs` (табличка; скорость красная, если стат меньше), `Cutscene` (облёт, Skip, запасной баннер), `Prompts` (текст и видимость серверных промптов), `FxHook`.
- Boot: оба модуля подхватываются автоматически (`Doors`, затем `Run`; клиент — `Run`). Boot-файлы я не трогал.

## Как работает цикл
1. **Конвейер.** Сервер раз в 3 с выкатывает дверь (не больше 28 одновременно) и рассылает ConveyorSync. Клиент сам двигает модели (`at` + `travelTime`) по пути из `ReplicatedStorage.CoreRuntime`, куда сервер копирует узлы — поэтому клиент не зависит от стриминга лобби.
2. **BuyDoor.** Порядок проверок: дверь есть (`Gone`) → игрок в лобби (`Busy`) → нет активной двери (`HasDoor`) → `HasFreeSlot` (`BaseFull`) → дистанция ≤16 до расчётной позиции двери (`TooFar`) → `TrySpend` (`NoCash`). Если дверь не удалось поставить — деньги возвращаются.
3. **Дверь у базы.** Встаёт на `DoorSpot` (`workspace.Doors.Base<N>`, Atomic). Мир выбирается из пула редкости, копия ставится в `workspace.WorldCopies.Copy<N>` (Atomic), сразу вызывается `RequestStreamAroundAsync(Entry)` для владельца.
4. **Вход** (EnterPrompt или EnterDoor). Ещё раз стрим (таймаут 3 с), телепорт к Entry. Владелец: `SetOwnerInWorld(true)`, State = InWorld. Остальные: State = Spectating. Если игрок что-то несёт (`IsCarrying`), его не пускает. Кат-сцена: `firstVisit = not CutsceneSeen`, и `MarkCutsceneSeen` ставится сразу при входе (события «досмотрел» в net.zap нет).
5. **Grab** (только владелец, ≤10 до Pedestal, cooldown). Лутбокс приваривается над головой, State = Carrying. Хранитель: Wake → через 0.8 с Chase (MoveTo каждые 0.1 с). Скорость хранителя = `WalkSpeedFromStat(рек.)` × (1 ± разброс мира).
6. **Поимка** (≤5 studs по горизонтали). Хранитель переходит в Hit; игрок получает `RagdollService.Ragdoll(2 с, отброс)`; лутбокс возвращается на пьедестал; State = InWorld; хранитель идёт назад (Return → Idle).
7. **SafeZone.** Хранитель останавливается (Stop → Return). Если выйти из зоны с лутбоксом, погоня начнётся снова. Касание Exit (или ExitDoor в сейф-зоне ≤12 от Exit) → `GiveLootbox`, владелец телепортируется к своей двери, зрители — к этой же двери (State = Lobby), дверь закрывается (`Closing` → удаление через 0.8 с), копия удаляется, `SetOwnerInWorld(false)`.
8. **Без лутбокса** выйти можно всегда (Exit или ExitPrompt «Leave»), дверь остаётся. Если игрок умер, лутбокс возвращается, а сам он появляется в лобби. Если вышел из игры — дверь и копия удаляются, зрители выводятся.
9. **Анти-чит.** Сервер проверяет все дистанции и cooldown. Скорость в мире за окно 0.5 с должна быть ≤ WalkSpeed × 1.35 + 6; после телепортов и во время рэгдолла — пауза. Нарушение → откат на последнюю честную позицию, лутбокс возвращается на пьедестал.

## Что я жду от builder (точные имена)
- `workspace.Lobby.Conveyor`: BaseParts с атрибутом **`Index`** (1, 2, 3…; имя `ConveyorNode`). Двери стоят на верхней грани узла и смотрят вбок от ленты (`FacingYaw` = 90°).
- `workspace.Lobby.Bases.Base<N>.DoorSpot` (Part): дверь встаёт на верхнюю грань, лицо = **LookVector** (к проходу). Точка возврата — 7 studs перед ней.
- `workspace.WorldSlots.Slot<1..8>` (любой PVInstance): на его pivot ставится **pivot шаблона мира**. Нужно далеко от лобби и друг от друга (зазор > размера мира).
- `ServerStorage.Worlds.<Forest|Ice|Desert|Volcano|Ocean|SkyIslands|Space>` (Model). Части ищутся на любой глубине:
  - обязательные: `Entry`, `Exit`, `SafeZone`, `Pedestal`, `GuardianSpawn`;
  - необязательная: `CutsceneCam` (Folder с `Cam1..N`).
  Если чего-то из обязательного нет, вместо мира будет заглушка (warn).
  - `Entry` — LookVector вглубь мира, **не внутри** объёма `Exit` (иначе игрок сразу выйдет).
  - `Exit` — объём-портал (CanCollide=false), лежит **внутри** `SafeZone`.
  - `SafeZone` — Part-объём ~20 studs у выхода, CanCollide=false.
  - `Pedestal` — лутбокс встаёт на его верхнюю грань.
  - `GuardianSpawn` — LookVector = куда смотрит хранитель.
  - `Cam<N>` — невидимые, CanCollide/CanQuery=false; камера смотрит по их LookVector.
- Мир — одна Model (копия стримится целиком, Atomic). Держать её компактной по числу частей.

## Что я жду от 3d / animator
- `ReplicatedStorage.Assets.Doors.<Common|Rare|Epic|Legendary|Mythic>` (Model): pivot = низ по центру, лицо = LookVector, PrimaryPart — главная часть (на ней табличка и промпт).
- `Assets.Lootboxes.<World>` (Model, PrimaryPart). На пьедестал встаёт по габаритам. На модели атрибуты `World`, `Door`, `Base`, `Held` — по ним vfx делает свечение и частицы.
- `Assets.Guardians.<World>` (Model с **Humanoid**, **HumanoidRootPart**, Animator внутри Humanoid). Без Humanoid или HRP — заглушка-блок.
- animator: `Assets.Anims.<World>Idle`, `<World>Run`, `<World>Hit` (их играет сервер), `<World>Cutscene` (играет клиент в кат-сцене). Тип — Animation.

## Хуки для ui / vfx / sound
- Клиент: `require(PlayerScripts.Client.Run)`.
  - Сигналы: `WorldEntered(world, firstTime, spectating)`, `WorldLeft(world, done)`, `CutsceneStarted/Ended(world)`, `LootboxGrabbed`, `GuardianWoke(base)`, `GuardianChanged({base,state,at})`, `Caught`, `Safe`, `RunDone(world)`, `DoorPlaced/DoorRemoved`, `BuyResult({id,ok,reason})`, `ConveyorChanged`, `StateChanged`.
  - Действия: `BuyDoor`, `EnterDoor`, `ExitDoor`, `GrabLootbox`, `SkipCutscene`; `WorldName(world)`.
  - ui со своими элементами ставит `Run.BuiltinSkip = false` и `Run.BuiltinBanner = false`.
- vfx: `ReplicatedStorage.Shared.Fx` — я вызываю `Fx.PortalEnter(player)` и `Fx.PortalExit(player)`. Пока модуля нет — no-op. Остальные эффекты — по сигналам выше и атрибутам:
  - модель хранителя: `State` (Idle/Wake/Chase/Hit/Return/Stop);
  - модель двери: `Closing`, `World`, `Rarity`, `OwnerUserId`;
  - копия мира: `Base`, `World`, `Rarity`.
- Табличка двери и кнопка Skip — простые функциональные, финальный стиль за ui. Табличку можно заменить через `Signs.Make`.

## net.zap
С v1.1 (recSpeed f64) всего хватает. Предложение на будущее: событие C→S `CutsceneDone`, чтобы отмечать кат-сцену после просмотра, а не при показе.

## Открытые вопросы (Daniil / lead)
1. Шансы конвейера 60/25/10/4/1 и интервал 3 с — ок?
2. Имена дверей и миров (Wooden/Iron/Crystal/Golden/Cosmic Door; Enchanted Forest, Frozen Peaks, Sunset Dunes, Molten Core, Ocean Depths, Sky Islands, Deep Space) — рабочие.
3. Хранитель бежит со скоростью рек. стата ±разброс. При равной скорости игрок уходит за счёт форы и паузы пробуждения 0.8 с. Тюнить: WakeDelay, CatchRange, SpeedSpread.
4. Кат-сцену и баннер видят и зрители (первый раз в этом мире) — ок?
5. VIP-дверь на конвейере пока не выкатывается (`vip = false`) — ждёт монетизации.
6. Если выйти из сейф-зоны с лутбоксом, погоня возобновляется — так задумано?

## Известное / долги
- `server/Run/init.luau` — 411 строк (больше ~300). При следующем проходе вынести вход/выход в отдельный модуль.
- Selene не запускался (как и у coder-systems). Форматирование — табы, как в остальном коде.
- Play не запускался: tester должен проверить «грузится без ошибок». Без карты всё работает на заглушках: дверь появится рядом с игроком, мир — в FallbackSlot, конвейер — без моделей (пути нет), поэтому купить можно только из консоли клиента: `require(game.Players.LocalPlayer.PlayerScripts.Client.Run).BuyDoor(id)` (id — из `Run.ConveyorDoors`), сервер в этом случае не проверяет дистанцию.
