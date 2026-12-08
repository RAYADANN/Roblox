# coder-systems — каркас SKI (GDD §15, §17 этап 0) — 15.11

## Сделано
1. **Переименование (§15).** `src/shared/SkiConfig.luau` — каталог лыж. Все ссылки `BoardConfig` в src (server, client, ui, stories, shared; 23 файла) → `SkiConfig`. `src/client/Ride/*` не тронут; для него `src/shared/BoardConfig.luau` = алиас `return require(script.Parent.SkiConfig)` (комментарий «временно для Ride, удалит coder-ride»).
   - Атрибут игрока `Board` → `Skis` (DataService.applyAttributes). Чтений этого атрибута в коде не было.
   - `Assets.Boards` → `Assets.Skis`: BoardService, ui/components/BoardView, ui/util/Cosmetics, first/Loading/Preloader («WAXING SKIS»).
   - Не переименовано (вне задачи/чужие зоны): модель на персонаже `character.Board`, ключи `Bridge.Cfg.Boards`, окно `Boards`, поля профиля `OwnedBoards/EquippedBoard`, ключи товаров `Board.<Id>`, `Assets.BoardParts`. Ride/Board.luau ищет `Assets.Boards` — не мешает (берёт готовую `character.Board`, которую ставит сервер); поправит coder-ride.
2. **SkiConfig**: 31 запись, статы/цены/редкость/Source/Level/Order 1:1. Id = `Ski01..Ski31`, Name = `Ski 01..Ski 31` (номер = Order), Default = `Ski01`. Таблица соответствия старым Id: Rookie→01, Pine→02, Glacier→03, Cloud→04, Sunset→05, Guitar→06, Thunder→07, Shark→08, Rocket→09, Crystal→10, Aurora→11 (VIP), Phoenix→12, IceBlade→13, Katana→14, Comet→15 (Robux), Hover→16, LavaWing→17, Dragon→18, NeonViper→19, Phantom→20, Celestial→21, Kraken→22, Mecha→23, GalaxyWhale→24, VoidReaper→25, Seraph→26 (Secret), WeeklyAurora→27, WeeklyCandy→28, WeeklyTiger→29, Community→30 (группа), DailyLegend→31 (день 7).
   - Ссылки на Id досок переведены: EconomyConfig (VIP, ExclusiveBoard, StarterPack.BoardPool, LimitedOffer, Daily.Boards), GroupConfig.BOARD, WeeklyConfig, CaseConfig (Secret: Boards, Guarantee), BundleConfig.Boards (Id наборов не менял), CosmeticConfig `Board = …` у график, FreeReward/Shop Sections/Cosmetics.luau фолбэки, RunClient/Shop и DevService (`Board.Ski15`), все сторис.
   - **Все ID товаров/пассов → 0**: SkiConfig (4), BundleConfig (5), WeeklyConfig (5), CosmeticConfig (FinExplosion + 6 кейсов), CaseConfig (3), EconomyConfig (3 пасса, 4 CashPacks, Starter, Offer, Revive). Других ID товаров в src нет (проверено grep).
   - Поведение при 0 (уже было в коде, проверено чтением): клиент `Shop.BuyProduct` → в Studio бесплатная выдача через DevAction `Buy.<ключ>`, в живой игре `warn` без промпта; MonetizationService пропускает пассы с Id 0. **Кнопки не скрываются** в живой игре — до релиза товары всё равно создаются (этап 7).
3. **CosmeticConfig**: слоты/редкость/источники/цены/Id предметов не трогал (кроме `Board =` у график и ID товаров). Gear/Cosmetics/BoardCustom ищут ассеты через FindFirstChild — без ассета пусто/заглушка, без ошибок (Play подтвердил).
4. **Название**: Loading/Config `GAME_TITLE = "SKI"`; заголовки вариантов A/B/C: первая строка «SKI», вторая («UNIVERSE») пустая; Version.Game = "SKI"; логи `[SKI] server/client/UI ready`. GroupConfig — группа 435795083 оставлена.
5. **Пустой place**: в Edit созданы пустые `ReplicatedStorage.Assets.{Skis,Poles,Gear,BoardParts,Vfx,Props,Sfx}`. Vfx/Ambient: `Vfx:WaitForChild("Camera")` (вечное ожидание) → таймаут 5 с + мягкий выход с сообщением. Остальные ожидания Assets/Lobby/Mountain уже были с таймаутом или FindFirstChild.
6. `default.project.json`: маппинг `ServerStorage._TerrainData` удалён, папка `tools/terrain_data` на месте. Кодом не читается.
7. Dev-модули: DevStart (двойной замок RideDevAutoStart+Armed), Showcase (только при workspace.VfxShowcase), MonetizationTest (пассивный хук в Studio), DevService (только по DevAction в Studio) — все выключены по умолчанию, править не понадобилось.
8. **workspace.TestSlope** (серый блокаут): площадка 600×150 (верх Y=400) → склон 600×1200, 18°, вниз по −Z (перепад 371) → выкат 600×400. Теги: `Snow` (площадка/склон/выкат), `DropIn` (Zone=1, Line="Center", LookVector вниз), `StartGate` (Zone=1), `LobbyReturn`, 16 `TrackNode` (Zone=1, Index; трасса 1499 st), `Finish` (CanQuery=true, на выкате 150 st после низа). Свой `SpawnLocation` на площадке; **стандартный workspace.SpawnLocation на Baseplate выключен (Enabled=false)**, чтобы спавн был наверху.
9. **Проверка**: 3 запуска Play (последний 12 с), Stop. Консоль: 0 ошибок наших скриптов. Заезд проверен: DevPlayStart «1:Center» (+ TutorialDevAuto) → RideState Riding, лыжи-заглушка на персонаже, спуск z 3 → −716 за 8 с. Dev-атрибуты workspace сброшены (атрибутов не осталось).

## Остаток в консоли (не наши скрипты)
- DataStore/OrderedDataStore «Studio access to APIs is not allowed» — нет доступа к API в настройках новой игры (Daniil: Game Settings → Security → Enable Studio Access to API Services, когда понадобятся сохранения в Studio).
- `rbxassetid://203785492 Asset type does not match` ×3 — id нет в src (Packages/CoreScripts), безвреден; `SslConnectFail` — сетевой сбой загрузки.
- Сообщения UI «StatBoard/LeaderBoard not found in workspace.Lobby» — ожидаемо без лобби.

## Не проверено / риски
- **Rojo**: `_TerrainData` всё ещё лежит в place (Rojo не перечитал проект без переподключения). Если Daniil сохранит place — данные карты Snowboard попадут в файл; лучше переподключить Rojo или удалить `ServerStorage._TerrainData` руками.
- Новый игрок → туториал: шаг TURN замораживает заезд до A/D (виртуальные клавиши MCP не доходят). Агентам для теста — `workspace.TutorialDevAuto = true`, после — сбросить.
- Вход пешком в DropIn открывает меню PLAY (карты/линии из PlayConfig Snowboard: PEAK / SUNSET PINES). На тестовом склоне работает только линия «Main Line» (Center) зоны 1; остальные кнопки ответят «нет DropIn». PlayConfig/QuestConfig/тексты зон — переделать под новую карту (этап 4).
- UI-тексты Board(s) → Skis, превью лыж (BoardView/Cosmetics рисуют доску-заглушку) — зона ui/3d (§12), не трогал.
- `docs/contracts.md` не обновлял (меняет lead): нужно внести SkiConfig, атрибут `Skis`, `Assets.Skis`, Id Ski01..31, TestSlope.
- Luau-анализатор не запускал; проверка — Play без ошибок.
- Отладочный длинный Play в первом прогоне превысил 20 с (~1,5 мин, искал причину стоящего заезда — заморозка туториала).

## Файлы
Снимок до правок: `docs/snapshots/karkas/` (src + default.project.json). Изменены: src/shared/{SkiConfig (новый), BoardConfig (алиас), EconomyConfig, GroupConfig, WeeklyConfig, CaseConfig, BundleConfig, CosmeticConfig, ProductConfig, RideConfig (комментарий), Version}, src/server/{Boot, Services/*: Board, Case, Cosmetic, Data, Dev, Economy, GroupReward, Podium, Product, RunValidate}, src/client/{Boot, UiBoot, Vfx/Ambient, RunClient/Shop, ui/*: Bridge, util/SortItems, util/Cosmetics, components/BoardView, windows/Boards/*, Locker/BoardStats, Offer, FreeReward, Shop/Sections}, src/first/Loading/{Config, Preloader, Variants/A,B,C}, src/ui/stories/*, default.project.json.
