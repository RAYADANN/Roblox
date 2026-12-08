# Контракт агентов — Steal a Door
Меняет только lead. Читать до начала любой задачи вместе с docs/GDD.md (§11–§12).

## Код и синхронизация
- Источник правды — файлы в `C:\Projects\Roblox\StealADoor\src`. Rojo: `src/server` → ServerScriptService.Server, `src/client` → StarterPlayer.StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared, `src/ui` → ReplicatedStorage.UI, `Packages` → ReplicatedStorage.Packages, `ServerPackages` → ServerScriptService.ServerPackages.
- Сеть: `net.zap` — единственный источник (владелец coder-systems). Сгенерированный код руками не править.
- Если Rojo не синкает — запись `.Source` через `execute_luau` + сверка длины.

## Зоны владения — GDD §12.2. Чужое — только через lead.
## Замки — `docs/.studio_lock`, `docs/.blender_lock` (формат `роль-задача HH:MM–HH:MM (мск) статус`).

## Имена и теги (черновик, финал вносит lead)
- `workspace.Lobby` — туннель; `workspace.Lobby.Bases.Base<1..8>` — базы: `Slots` (Parts `Slot<N>`, атрибут `Floor`), `DoorSpot` (Part), `LockButton` (тег `LockButton`), `UpgradeBoard` (SurfaceGui).
- `workspace.Lobby.Conveyor` — путь конвейера (Parts `ConveyorNode`, атрибут `Index`).
- Шаблоны миров: `ServerStorage.Worlds.<Forest|Ice|Desert|Volcano|Ocean|SkyIslands|Space>`: `Entry` (Part, точка входа, LookVector вглубь), `SafeZone` (Part-объём), `Exit` (Part, обратный портал), `Pedestal` (Part), `GuardianSpawn` (Part), `CutsceneCam` (Folder с Parts `Cam<N>` по порядку), `Route` (Parts тег `RouteNode`, атрибут `Index`).
- Слоты копий миров: `workspace.WorldSlots.Slot<1..8>` (точки размещения, закреплены за Base<N>).
- Атрибуты игрока: `State` ("Lobby"/"InWorld"/"Spectating"/"Carrying"), `Speed` (мировая), `Base` (номер).
- Модели: `ReplicatedStorage.Assets.Doors.<Rarity>`, `.Lootboxes.<World>`, `.Pets.<PetId>`, `.Guardians.<World>`.
- Id питомцев = имя без пробелов (GDD §6): `Hedgehog`, `FoxCub`, …, `GalaxyDragon`.

## v1 coder-systems (17.11) — финальные имена и API
- Базы: `workspace.Lobby.Bases.Base<1..8>`: `Slots.Slot1..20` (Parts, атрибут `Floor`), `LockButton` (тег `LockButton`), `DoorSpot` (Part), опц. `Zone`. Беговые дорожки: тег `Treadmill` (атрибуты `Rate`, `MinRebirths`).
- Создаются в рантайме: `workspace.BaseItems`, `workspace.DroppedItems` (модели с атрибутами для ui/vfx).
- Ассеты: `ReplicatedStorage.Assets.Pets.<PetId>`, `.Lootboxes.<World>`, `.Tools.Bat`, `.Anims.BatSwing`.
- Персонажи — группа коллизий `Ragdoll` (игроки проходят сквозь друг друга).
- WalkSpeed ставит только SpeedService по атрибуту игрока `State`; coder-core WalkSpeed не трогает.
- API для coder-core: `EconomyService.TrySpend`, `LootboxService.GiveLootbox(player, world, doorRarity) -> (placed, slot)`, `BaseService.HasFreeSlot`, `BaseService.SetOwnerInWorld(player, bool)`, `SpeedService.GetWorldSpeed(player)`, `DataService.CutsceneSeen/MarkCutsceneSeen`, `RagdollService.Ragdoll`, `StealService.IsCarrying` (с предметом в дверь нельзя).
- [Решение lead] BuyDoor: если нет свободного места — отказ `BaseFull` (очередь Pending остаётся страховкой).
- [Решение lead] DoorConfig старт: цены $100 / 1.5K / 30K / 300K / 3M; рекомендуемая скорость — СТАТ Speed (GDD §15): 0 / 5K / 100K / 2.5M / 100M. Перевод в WalkSpeed — только `SpeedConfig.WalkSpeedFromStat(stat)` (владелец coder-systems).

## v1.1 coder-systems (17.11) — скорость
- Атрибут игрока `Speed` = СТАТ (f64), не WalkSpeed. WalkSpeed в мирах — только `SpeedConfig.WalkSpeedFromStat`. API: `SpeedService.GetSpeedStat`, `GetWorldSpeed`, `AddSpeed`, `Refresh`.
- Тег `Treadmill`: атрибут `Rate` больше не используется, остаётся `MinRebirths`. [Решение lead] Дорожка — у каждой базы (как в Steal An Egg), общих дорожек в лобби нет. Атрибут игрока `Trail` — для vfx.
- net.zap v1.1: `recSpeed` в ConveyorDoor и RunState — f64.

## Для 3d (coder-core v1.1)
- Модель `Pedestal`: PrimaryPart = верхняя плита (на неё ставится лутбокс).

## v2 builder (17.11)
- `workspace.Lobby.Shops.<SpeedShop|TrailsShop|RobuxShop>`: атрибут `Shop`, `PromptAnchor` (Part), `Sign.Gui` (SurfaceGui).
- `workspace.Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen` (Part под SurfaceGui).
- Облака `workspace.Terrain.Clouds` — глобальные (видны и в мирах).

## v3 builder (17.11)
- `VipDoor` удалён (VIP-двери нет). `Showcase.Pedestal1..3` — маленькие пьедесталы, в каждом `PetPoint` (невидимая Part) под модель эксклюзивного питомца.
- Палитра лобби: газон, серый/белый камень, дерево, красный акцент.

## v3 3d-import (17.11)
- `ReplicatedStorage.Assets.Doors.<Rarity>` (PrimaryPart `Frame`, части Leaf_L/Leaf_R/Portal/Float_*/Glow_*/Sun/Halo, Attachments петель/портала/порога).
- `Assets.LootboxVariants.<World>.<Rarity>` (части приварены к Body, `Lid`); `Assets.Lootboxes.<World>` = Common (совместимость).
- Пьедестал Forest: модель, PrimaryPart `Top`. Временная витрина `workspace._Preview` — удалить после просмотра.

## coder-core v1.2 (17.11)
- **Конвейер:** `DoorConfig.Conveyor.ConveyorReverse` (true = от последнего ConveyorNode к первому), `ConveyorYawDeg` (90; поверх `FacingYaw`). Доля пути — `DoorConfig.ConveyorAlpha(t)` (сервер и клиент).
- **Маркеры двери** (`DoorConfig.MakeModel`, и лента, и база): часть `SignAnchor` (невидимая 0.2³, на верху bounding box) — adornee таблички; Attachment `PrimaryPart.PromptPoint` (на `Door.PromptHeight` = 6) — родитель `BuyPrompt`/`EnterPrompt`. Хелперы `DoorConfig.SignAnchor(model)`, `DoorConfig.PromptHolder(model)`.
- **Лутбокс:** `DoorConfig.LootboxSource(world, doorRarity) → Model?` (источник, не клон): `Assets.LootboxVariants.<World>.<Rarity>` → `Assets.Lootboxes.<World>` → nil (заглушка у вызывающего).
- **Створки:** клиент `Run/DoorAnim` — Leaf_L/Leaf_R вокруг `Hinge_*` наружу на `Door.LeafOpenDeg`; Closing=true — закрытие.
- **Fx (vfx, `ReplicatedStorage.Shared.Fx`, все вызовы на клиенте через pcall):** `DoorOpen(doorModel)`, `DoorClose(doorModel)`, `PortalEnter(player)`, `PortalExit(player)`, `GuardianWake(guardianModel?)`, `LootboxGrab(carrier: Player?, box: Model?)`, `Caught(player: Player?)`, `Safe(player)`. Аргументы могут быть nil (стрим) — Fx должен это переживать.
- **Хранитель 3d:** `Assets.Guardians.<World>` = Model + `HumanoidRootPart` + (Humanoid | AnimationController). Анимации `Assets.Anims.<World><Sleep|Idle|Wake|Run|Hit|Cutscene>` (Animation). Без Humanoid код добавит Humanoid (HipHeight по габаритам); Animator — у AnimationController, если он есть.

## coder guardian-anims (17.11)
- **Run-темп:** сервер `Guardian` ставит клипу Run `AdjustSpeed(WalkSpeed / WorldConfig.Guardian.RunAnimSpeed)` (40) при старте и при каждом изменении WalkSpeed.
- **Удар по маркеру:** поимка → лутбокс возвращается сразу, хранитель играет Hit и тянется к пойманному; рэгдолл + пакет `RunState "Caught"` — на маркере `Impact` клипа Hit (страховка `WorldConfig.Guardian.HitImpactMax` = 0.45 с; нет клипа — сразу).
- **Клиент `Run/GuardianMarkers`:** ловит серверные треки хранителя (Animator.AnimationPlayed, по AnimationId из `Assets.Anims.<World><Key>`) и маркеры: Wake `Roar` → `Fx.GuardianWake` + `Run.GuardianRoar(base)`; `Impact` в Wake/Cutscene → `Fx.GuardianStep` + `Run.GuardianImpact(base, "Slam")`; Hit `Impact` → `Fx.Caught(owner)` + `Run.GuardianImpact(base, "Swipe")`; Run `Step` → `Fx.GuardianStep` + `Run.GuardianStep(base)`. Нет клипа/маркера — по страховке (Wake 0.6 с, Hit 0.45 с). Кат-сцена подписывает свой локальный трек (`GuardianMarkers.Hook`).
- **Атрибут `AnimSteps`** (локальный, клиент) на модели Guardian: шаги идут маркером Step → таймерные шаги vfx (`Vfx/Main`) и звука (`Guardian3D`) молчат; для заглушки без клипа таймеры работают как раньше.
- **Звук:** `GuardianRoar` — на `Run.GuardianRoar` (не на GuardianWoke), `GuardianGrowl` — на `GuardianImpact "Swipe"`, `GuardianStep` — на `GuardianImpact "Slam"` и `Run.GuardianStep`. Музыка погони по-прежнему на `GuardianWoke`.

## 3d-ice (17.11) — мир Ice и беговая дорожка
- `Assets.Guardians.Ice` — йети. Риг 1:1 как у `Guardians.Forest`: те же части и Motor6D (`HumanoidRootPart`→`Torso`→`Head`/`Jaw`, `ArmL/R`→`ForearmL/R`→`HandL/R`, `LegL/R`→`FootL/R`, `Tail`), те же точки суставов → клипы Forest можно переиспользовать. Humanoid R15 + Animator. Неон `*_Neon1` (#7FE8FF) приварен к своей части.
- `Assets.Pets.<Penguin|ArcticFox|SealPup|SnowOwl|IceWolf|FrostDragon>` — как Forest-питомцы: `HumanoidRootPart` (PrimaryPart, размер = габарит) → `Body`; кости: Penguin/SnowOwl — `Head`, `WingL/R`, `LegL/R`; ArcticFox/IceWolf — `Head`, `LegFL/FR/BL/BR`, `Tail`; SealPup — `Head`, `LegFL/FR` (ласты), `Tail`; FrostDragon — как WoodDragon. AnimationController + Animator. Якорить только HRP.
- `Assets.LootboxVariants.Ice.<Common|Rare|Epic|Legendary|Mythic>` — структура как Forest (PrimaryPart `Body`, `Lid` + `Weld_Lid`, `Glow_*`, `Float_N`, `Halo`, Attachments `Lid.LidHinge`, `Body.Top`, `Body.Center`). Снег и сосульки — часть `Lid`. `Assets.Lootboxes.Ice` = копия Common.
- `Assets.Pedestals.Ice` — пьедестал (мира Ice ещё нет: builder ставит клон в `Worlds.Ice` под именем `Pedestal`). Model, PrimaryPart `Top` (верх `Top` = самая высокая точка модели, Y = 3.5 от низа), `Top.BoxPoint`, pivot = центр низа, без поворота.
- `Assets.Treadmill` — Model, PrimaryPart `Frame`, перёд (пульт) = LookVector. `Belt` — полотно (Part под ногами, верх = поверхность бега), тег `Treadmill` в Assets **не ставится** (иначе шаблон в ReplicatedStorage у точки 0,0,0 считался бы дорожкой) — ставит тот, кто размещает клон у базы, на `Belt`; внутри `Texture BeltLines` (Top) — анимировать `OffsetStudsV`. `Screen` — Part 5×1.5×0.1 под SurfaceGui, `Face = Front` (смотрит на бегущего). Ставить по одной у каждой базы (builder), пульт — к дальнему краю базы.

## coder-core portal (17.11) — живой портал (GDD §21)
- **Вход/выход без промптов:** `EnterPrompt`/`ExitPrompt` удалены. Пара проёмов = одна «дыра»: проём двери у базы (часть `Portal`, пол — Attachment `Threshold`) ↔ `Exit` копии мира (нормаль — в сторону `Entry`, пол — луч вниз). Шагнул в дверь → вышел из арки Exit в мир; шагнул в Exit → вышел из двери в лобби. Геометрия — `Shared.PortalMath` (Anchor, Transform, Map, Crossed). `Entry` теперь только задаёт сторону мира (точка прибытия — перед Exit).
- **Клиент `Run/Portals`:** переход в RenderStep `Camera−1` (персонаж, скорость, камера в тот же кадр; свет мира/лобби — мгновенно, `Lighting.EnterWorld/EnterLobby(_, true)`), затем `EnterDoor`/`ExitDoor`. `Run/PortalView`: ViewportFrame в проёмах ближе `WorldConfig.Portal.ViewRadius` (клон до `CloneMax` частей в `CloneRadius`, по кадрам). `Portals.DebugStep()` — кадр вручную (Studio, скрытое окно).
- **Сервер `Run/Transit`:** проверка по позиции (у двери/у Exit, ожидание репликации `Run.TransitWait`), отказ → назад к двери; запасной серверный телепорт, если клиент не перенёс себя (и за плоскостью Exit > 0.7 с). Выход с лутбоксом засчитывается только сквозь Exit.
- **Стриминг:** копия мира — `ModelStreamingMode = PersistentPerPlayer` (владельцу с покупки, остальным у двери ≤ `Run.StreamRadius` и пока внутри; place: `StreamOutBehavior = Opportunistic` выгружал копию). Двери у баз — `Persistent`.
- **Дверь у базы проходима:** коллизия `Frame` выключена, вместо неё невидимые `Col_JambL/JambR/Lintel/Sill/RampFront/RampBack` (server `Doors/Walkable`).
- **Для builder:** за плоскостью `Exit` (сторона «не мир», ~16 studs) — открытое пространство: туда сразу после входа попадает камера. Всё у плоскости Exit в пределах проёма+5 studs клиент на 3 с скрывает локально (`LocalTransparencyModifier`), дальше — нет. Сейчас за аркой Forest `ArchBack` (скрывается). То же за дверью у базы (после выхода камера там): не ставить стены/декор вплотную за DoorSpot.
- **Для vfx:** новые хуки `Fx.PortalPass(player, "Enter"|"Exit", doorModel)` — в кадр перехода (звук/вспышка проёма, без экранов/затемнений); `Fx.PortalLive(doorModel, on)` — в проёме двери живой вид (вихрь `Fx/Portal` лучше приглушить до рамки-свечения). Вид лежит поверх грани Portal (+0.03 stud). `PortalEnter/PortalExit` по-прежнему приходят по ответу сервера (~пинг позже).
- **Для ui:** кат-сцены нет (`WorldConfig.FirstEntryCutscene = false`, код сохранён); `Run.WorldEntered(world, firstTime=false, spectating)`; баннер мира — короткий (запасной `Cutscene.BannerSeconds = 1.6`), свой `WorldBanner` сделать ненавязчивым.

## v4 builder (17.11) — миры Ice/Desert, дорожки у баз
- `ServerStorage.Worlds.Ice` / `.Desert`: WorldPivot = Entry = (0,300,−4000) без поворота (как Forest). Внутри: `Gameplay` (Entry, Exit, SafeZone — копия Forest; `Route` 11× RouteNode; `Pedestal` Model PrimaryPart `Top`; `GuardianSpawn`; `CutsceneCam`; `PedestalRune`), `ExitArch` (геометрия Forest, `ArchBack` за Exit), `SafeZoneMark`, `Atmos`, `LightingPreset` (+Sky). Пьедестал: Ice — z −170 от Entry, Desert — z −190 (Desert — ВРЕМЕННО копия Forest, атрибут `TempPlaceholder`).
- [для lead/coder-core] Включение: `WorldConfig.EnabledWorlds = { "Forest", "Ice", "Desert" }` — код не менял.
- Дорожки: `Lobby.Bases.Base<N>.Treadmill` = клон `Assets.Treadmill`, тег `Treadmill` + `MinRebirths = 0` на `Belt`. Пульт — к дальнему от двери концу базы. Старые — `ServerStorage._Snapshots.Treadmills_v3`.

## 3d-desert (17.11) — мир Desert
- `Assets.Guardians.Desert` — каменный сфинкс. Риг 1:1 как у `Guardians.Forest`/`Ice`: те же части и Motor6D (`HumanoidRootPart`→`Torso`→`Head`/`Jaw`, `ArmL/R`→`ForearmL/R`→`HandL/R`, `LegL/R`→`FootL/R`, `Tail`), те же точки суставов → клипы Forest переносятся без правок. Силуэт свой: крылья сокола (часть `Torso`, выше головы, ~19 studs), немес, борода на `Jaw` (двигается с челюстью), длинный хвост. Humanoid R15 + Animator. Неон `*_Neon1` (#FFC83D) приварен к своей части.
- `Assets.Pets.<Fennec|Scarab|CamelCalf|SandLizard|GoldenCobra|SphinxCat>` — как Forest/Ice-питомцы: `HumanoidRootPart` (PrimaryPart, размер = габарит) → `Body`, AnimationController + Animator, якорить только HRP. Кости: Fennec/CamelCalf/SandLizard/SphinxCat — `Head`, `LegFL/FR/BL/BR`, `Tail`; Scarab — `Head`, `WingL/R` (половинки панциря, петля спереди сверху — раскрываются для полёта), `LegFL/FR/BL/BR`; GoldenCobra — `Head` (шея+капюшон+голова, сустав у основания шеи), `Tail`. Неон глаз: GoldenCobra `Head_Neon1` #FF3D5A, SphinxCat `Head_Neon1` #38F0E0.
- `Assets.LootboxVariants.Desert.<Common|Rare|Epic|Legendary|Mythic>` — структура как Forest/Ice (PrimaryPart `Body`, `Lid` + `Weld_Lid`, `Glow_*`, `Float_N`, `Halo`, Attachments `Lid.LidHinge`, `Body.Top`, `Body.Center`; атрибуты Rarity/World/AssetId). Песок на крышке — часть `Lid`, дюны у углов — часть `Body` (габарит 4.4 × 4.4). `Assets.Lootboxes.Desert` = копия Common. Pivot = центр низа, без поворота.
- `Assets.Pedestals.Desert` — ступенчатый зиккурат 13.5 × 3.5 × 13.5. Model, PrimaryPart `Top` (верх `Top` = самая высокая точка, Y = 3.5 от низа), `Top.BoxPoint`, pivot = центр низа. Builder ставит клон в `Worlds.Desert` под именем `Pedestal`.
- Временная витрина `workspace._PreviewDesert` (Y 300, Z 3000) — удалить после просмотра.
