# tester_integration (интеграция, 2 Play)

Studio «Snowboard 2». Place не сохранён. RideDevAutoStart вернул в nil (проверено в Edit).

| Фича | Статус | Доказательство |
|---|---|---|
| Play A: автостарт + drop-in | OK | `[Ride.Dev] auto start zone 1`, `[Run] drop-in run 1..3 zone 1 board Rookie` |
| Крах/завершение заезда | OK | `[Ride] crash obstacle / Impact at 97 studs/s`, `[Run] end run 1: CRASH 801 m 24.3 s … cash 522` |
| RunResult дошёл (сервер без NetServer-ошибки) | OK | в консоли нет `NetServer:1837/1843`; экран SnowResults заполнен; `[Level] → 2/3` пришли после результата |
| Итоги: Style/Cash/XP | OK | экран: STYLE 1,661; +$833 (Distance $511, bones $177, Stunts $144, Combos $1); +153 XP; LEVEL 3; NEW RECORD; 1,023 m / 27.4 s / 125 mph |
| leaderstats в Play A | OK | Level=1, Style=1057, Cash=522 после заезда 1 |
| Replay.Open() через DevOpenReplay | OK | `[Replay] ready 35.4 s, 1063 samples, 320 events`, `dev open → true`; ReplayGui включён, SnowUI выключен, камера Scriptable |
| Replay: закрытие | НЕ ПРОВЕРЕНО | вызвал Close() из execute_luau — это другой require-кэш, не закрывает реальный экземпляр; Stop прервал Play |
| Replay: открытие во время езды | OK (по контракту) | `[Replay] nothing to show (no recording / still riding)`, `dev open → false` |
| Play B: спавн в лобби, leaderstats | OK | Level/Style/Cash есть (5/0/1180 после Items.All + Xp.Add) |
| Строки ready (server/client/UI/Vfx/Audio/DevTune) | OK | `[Snowboard] server ready`, `client ready`, `UI ready`, `[Vfx] ready v5 hooks 11/11`, `[Audio] ready`, `[Ride.DevTune] ready` |
| Строка `[Replay] ready` при старте | ОТЛИЧИЕ | печатается только при открытии повтора (Replay/init.luau:240), при старте не пишется. Не ошибка |
| Экипировка надевается (CosmeticService) | OK | через клиентский Net DevAction Items.All + EquipItem: на персонаже (Server) Accessory: Helmet_Rookie, Goggles_Rookie, Left, Right (Mitts_Rookie), Buff_Pine |
| Графика Deck_* + крепления на Rookie, доска на персонаже | НЕ ПРОВЕРЕНО | SetBoardCustom(Deck_Rookie_Flames / Binding_Neon) отправлен, ошибок нет, но Board на персонаже появляется только на заезде (RunManager.luau:242), а в Play B заезд не стартовал (RunStartReq без касания DropIn: «suspicious … 171 studs from DropIn»; телепорт к DropIn не вызвал старт). Сварку Deck+Binding смотреть в живом заезде |
| PodiumService / таблички | ЧАСТИЧНО | теги Podium = 3 (OK). Статуй 0 и PodiumPlate 0 в Play B — ожидаемо, нет рекорда в этой сессии (Style=0). В Play A статуя/табличка не проверялась |
| LOCKER открывается | OK | WindowStore.open("Locker") → get() = Locker, ошибок нет |
| SHOP открывается | OK | WindowStore.open("Shop") → get() = Shop, ошибок нет |

## Ошибки и варнинги дословно
Чужая зона/шум Studio (не баги кода):
- `DataStoreService: StudioAccessToApisNotAllowed … GetSortedAsync, Data Store: StyleBest_v1` и `[Podium] OrderedDataStore unavailable → AllTime = top of this server …` — PodiumService.luau:268, окружение Studio (coder-systems), ожидаемо.
- `StudioAccessToApisNotAllowed … SetAsync, Data Store: ____PS`, `[profilestore]: Roblox API services unavailable - data will not be saved`, `[Data] loaded … (MOCK NoAccess)` — окружение Studio.

Реальные замечания:
1. `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (6 раз за Play A и B) — вероятнее всего звук/анимация с неверным типом ассета; источник по логу не виден. Зона: sound/vfx (искать rbxassetid://203785492 в src/client/Audio, Vfx, RideAudio).
2. `ContentId: rbxassetid://73703819924346 / 100550046328293 / 97208054325717 / 139414039071857 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true.` (по 3 раза, после надевания Gear / BoardParts) — меши/текстуры экипировки не грузятся (вероятно, ассеты 3d-gear без прав/не обработаны). Зона: 3d (Assets.Gear / BoardParts), файл:строка в логе нет.
3. `[Shop] EquipItem failed: BadId ` x2 — мой первый вызов с пустым slot (ошибка теста, не баг).
4. `[Run] suspicious MuraMitchiRAYA: RunStartReq 171 studs from DropIn` и `[Shop] Run failed: Busy nil` — вызваны моим искусственным RunStartReq из лобби; защита сервера сработала корректно. Однако текст `Busy nil` в ошибке выглядит как пропущенное сообщение (Shop.luau / RunClient, зона coder-systems) — мелочь.

## Не воспроизведено (со Stage)
- Прежняя `NetServer:1837 Invalid enumerator` / `1843 writeu32 nil` на RunEnd — в этом прогоне НЕ появились (3 заезда с крахом, RunResult дошёл).
- `[RunClient] return: no character at LobbyReturn` — не появилось.
- `[Ride] crash offtrack` — не появилось.

## Методические ограничения
execute_luau (Client/Server) имеет свой require-кэш: сигналы RunClient/Replay и DataService/BoardService через require не видят живые экземпляры. Состояние читал по атрибутам, GUI и персонажу, а действия слал через Net (NetClient).

## asset-fix (10.11, ~16:00–16:20 мск)
**1. `No asset content representation found` (73703819924346 / 100550046328293 / 97208054325717 / 139414039071857).** Это `MeshPart.TextureID` у `Handle` в `ReplicatedStorage.Assets.Gear`: Helmet_Rookie, Goggles_Rookie, Mitts_Rookie (Left и Right), Buff_Pine. Остальные вещи Gear, Deck_* и Binding_* дают ту же ошибку, когда попадают в кадр (проверено: Deck_Rookie_Flames, Binding_Classic, Goggles_Pine — по 1 ошибке). Ссылки правильные: это Image-ассеты (assetType Image, Approved, creator 7814861363), id модели вместо картинки нет, модерация пройдена. Доски `Assets.Boards` (Image от 10:36Z) той же проверки не дают — ошибок 0.
Проверено и НЕ помогло: свежая загрузка палитры как Image (89459255329487) — те же 3 ошибки; замена TextureID на SurfaceAppearance.ColorMap — ошибка уходит на производные id; вынос Handle из Accessory/персонажа в Workspace — то же. Значит дело не в свойстве и не в способе надевания, а в самих картинках: у недавних загрузок (после 12:11Z) у Roblox ещё нет представления контента (похоже на задержку обработки, а не на наш баг). Всё вернул как было (TextureID, 25 Handle/Neon-частей), в place ничего не менял.
Что делать: перепроверить позже (через несколько часов) один Play с надеванием Helmet_Rookie; если ошибка осталась, перезалить палитры через Open Cloud (Image) и проставить новые id. Отдельно лишние загруженные ассеты (нигде не используются): Decal 132508025779014, Image 89459255329487 (Helmet_Rookie_pal).
**2. `rbxassetid://203785492 … Asset type does not match` (x6).** Источника в нашем проекте нет: поиск по всем инстансам place (Image/Texture/SoundId/MeshId/AnimationId/ColorMap, атрибуты, Source скриптов), по `Snowboard/src`, `tools`, `Kart/src` — 0 совпадений; в Play у клиента в PlayerGui/Workspace/Lighting тоже нет. Строка идёт в клиентском логе №9–10, сразу рядом с `14450889522 SslConnectFail` и `75774547395433 not trusted for this place` — это ассеты, которые запрашивают Studio/CoreGui (ассистент, встроенные иконки), не игра. Убрать или заменить нечего; в lead-log пометка «иконка из Kart-UI» неверна.
**Итог:** предупреждения по п.2 остаются (внешние, шум Studio); по п.1 причина установлена, но исправить на нашей стороне не удалось.

## zone2 + textures (tester-zone2)

**Текстуры (Edit, PreloadAsync):** уникальных MeshPart.TextureID в Assets.Gear + Assets.BoardParts = 64; проверено первые 30 (лимит задания): Success 30/30, не-Success 0. (Первый вызов execute_luau дал "Target is not reachable" — разовый сбой MCP, повтор прошёл.)

**Play ~25 с, RideDevAutoStart=2:** в консоли есть `[Ride.Dev] auto start zone 2`, `[Run] ... travel to zone 2`, `[Run] ... drop-in run 1 zone 2 board Rookie (track 11972 studs, 32 pickups)`. Client HRP: t=8 с X=8024 Y=4552 Z=11572; t=12 с X=7955; t=16 с X=7907 (Z падает 11572→10598) — в диапазоне Zone 2 (6464..9536), едет. Speed: атрибут на LocalPlayer = nil, на Character = 117→134→164 (>0).
**Предупреждения:** `[Run] suspicious ...: RunStartReq 215 studs from DropIn` (без file:line); `[Shop] Run failed: Busy nil`; 3× `rbxassetid://507766388 failed: HttpError: SslConnectFail` (анимация); 3× `rbxassetid://122693562169537: No asset content representation found...`; 5× `rbxassetid://203785492: Asset type does not match requested type`; DataStore (Studio без API; GetSortedAsync StyleBest_v1 InternalServerError → [Podium] фолбэк). Ошибок Lua со стеком/file:line нет.
Stop выполнен, RideDevAutoStart → nil. Place не сохранён.
