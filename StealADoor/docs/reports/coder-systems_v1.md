# coder-systems v1 — сеть и серверные системы зоны 1
17.11.2026 · coder-systems. Play не запускался (по брифу). Проверка: `luau-lsp analyze` (strict, Roblox-типы, rojo sourcemap) — 0 ошибок по всем моим файлам; Zap 0.6.29 генерирует без ошибок; Rojo синкнул всё в Studio (Services видны в ServerScriptService). Selene не запустился (не скачал Roblox API dump в контейнере). Снапшот до/после: `docs/snapshots/coder-systems_v1/before.tgz`, `after.tgz`.

## Что сделано
- **net.zap** — полная схема игры: [systems] PlayerDataSync, OfflineEarnings, BaseSync, LockBase, UpgradeBase, UpgradePet, SellPet, Unpacked, PickupItem, PickupDropped, DropItem, HitWithBat, BatHit, StealAlert, Rebirth, RebirthDone, SpeedTrain, RobuxPurchase, PurchaseResult, ServerAnnouncement, Notify; [core] ConveyorSync, BuyDoor, BuyDoorResult, DoorPlaced, DoorRemoved, EnterDoor, ExitDoor, GrabLootbox, RunState, GuardianState. Общие типы: Rarity, DoorRarity, World, Mutation, Item, ConveyorDoor. Все события ManyAsync, все *At — `workspace:GetServerTimeNow()`. NetServer/NetClient сгенерированы.
- **Данные** (ProfileStore, `PlayerData_v1`, DataVersion 1): Cash, Speed (мировая), Rebirths, Slots, Items[slot] (питомец: Pet/Level/Mutation/Robux; лутбокс: World/Door/ReadyAt unix), Pending (очередь, если база полна), Cutscenes[world], Vip, SpeedX2, PurchaseHistory, LastOnline, Stats. Миграции/чистка битого — DataMigrate.
- **Сервисы** (`src/server/Services`): DataService, DataMigrate, EconomyService, RagdollService, BaseService + BaseVisuals, StealService + Bat, LootboxService, PetService, RebirthService, SpeedService, MonetizationService, Notifier; `src/server/Util/RateLimit`.
- **Конфиги** (`src/shared`): RarityConfig, PetConfig (42 + 2 эксклюзива-заглушки), EconomyConfig, BaseConfig, SpeedConfig, RebirthConfig, MonetizationConfig, RagdollConfig, GameConfig.
- **Клиент** `src/client/Systems` (init, Bat, Prompts, Ragdoll) — состояние + сигналы для ui, бита, локальная видимость промптов, рэгдолл владельца.
- **Boot**: сервер — сервисы по порядку, затем `src/server/Doors/init.luau` и `src/server/Run/init.luau` (если есть, `Start()`); клиент — Systems, затем `src/client/Run/init.luau`.

## API для coder-core (`require(ServerScriptService.Server.Services.<X>)`)
| Вызов | Что |
|---|---|
| `EconomyService.TrySpend(player, amount, quiet?) → bool` | атомарная трата (покупка двери); нет денег → Notify "Not enough cash!" |
| `LootboxService.GiveLootbox(player, worldId, doorRarity) → (placed, slot?)` | лутбокс на свободное место; база полна → **очередь Pending** (не теряется, встанет на первое свободное место) |
| `BaseService.HasFreeSlot(player) → bool` | **предложение:** проверять в BuyDoor и отвечать `BuyDoorResult.reason = "BaseFull"` — тогда очередь почти не нужна |
| `BaseService.SetOwnerInWorld(player, bool)` | авто-защита, пока владелец в своей двери |
| `BaseService.GetBase(player)`, `GetOwner(base)`, `BaseModel(base)` | база игрока / владелец базы |
| `SpeedService.GetWorldSpeed(player)` | мировая скорость |
| `SpeedService.Refresh(player)` | пересчитать WalkSpeed (и так ловится по атрибуту State) |
| `DataService.CutsceneSeen(player, world)`, `MarkCutsceneSeen(player, world)` | кат-сцена первого входа |
| `RagdollService.Ragdoll(player, seconds, impulse?)` | рэгдолл (бита; можно и для поимки хранителем) |
| `StealService.IsCarrying(player)` | несёт ли игрок предмет — **не пускать в дверь** (иначе предмет вернётся владельцу) |

Договорённости:
- **WalkSpeed ставит только SpeedService.** coder-core ставит атрибут игрока `State` ("Lobby"/"InWorld"/"Carrying"/"Spectating"); в мирах (InWorld/Carrying/Spectating) — мировая скорость, в лобби — 16 (вор ×0.88). Хранителю нужна своя скорость — у него свой Humanoid.
- Бита и кража работают только при State nil/"Lobby".
- Все персонажи в группе коллизий `Ragdoll` (Ragdoll↔Ragdoll не сталкиваются) — игроки проходят сквозь друг друга.

## API для ui (`require(Players.LocalPlayer.PlayerScripts.Client.Systems)`)
Состояние: `Systems.Data` (PlayerDataSync), `Systems.Bases[1..8]` (BaseSync), `MyBase()`, `IsProtected(base)`, `TimeLeft(readyAt)`, `ServerLuck()`, `Now()`.
Сигналы: DataChanged, BaseChanged(base, packet), Notify, Announcement, Unpacked, StealAlert, BatHit, BatSwung, SpeedTrain, OfflineEarnings, RebirthDone, PurchaseResult, Ragdolled.
Действия: LockBase, UpgradeBase, UpgradePet(slot), SellPet(slot), Rebirth(slots?), PickupItem(base, slot), PickupDropped(id), DropItem, Buy(key, slot?).
Формулы для подписей (цены, доход) — из PetConfig/BaseConfig/RebirthConfig (общие для клиента и сервера).

## Что я жду в мире (для contracts.md)
- `workspace.Lobby.Bases.Base<1..8>` (Model): `Slots.Slot<1..20>` (Part, предмет ставится на верхнюю грань; Slot11–20 = 2-й этаж), `LockButton` (Part, **тег `LockButton`**, касание владельца = защита), опционально `Zone` (Part-объём «донёс до базы»; без него — габариты модели +10 studs вверх). Нет баз/слотов — код не падает, предметы просто не рисуются (warn один раз).
- Атрибуты, которые ставлю на модель базы: OwnerUserId, OwnerName, Slots, Floors, ProtectedUntil, OwnerInWorld, Protected. Показ 2-го этажа по `Floors` — builder/ui.
- Беговые дорожки: Parts с **тегом `Treadmill`**, атрибуты (необяз.) `Rate` (скорость/с), `MinRebirths`.
- Runtime-папки (создаю сам): `workspace.BaseItems.Base<N>.Slot<K>` — модели предметов (атрибуты Kind, Pet, Rarity, Mutation, Level, Income, World, Door, ReadyAt, Robux, Base, Slot, OwnerUserId, Protected; промпт `StealPrompt`) — для билбордов ui и лучей защиты vfx; `workspace.DroppedItems.Drop<id>` (DropId, OwnerUserId, промпт `PickupPrompt`); над головой несущего — Model `HeldItem` в персонаже.
- Модели (3d): `ReplicatedStorage.Assets.Pets.<PetId>`, `Assets.Lootboxes.<World>`, `Assets.Tools.Bat` (Tool с Handle); анимация `Assets.Anims.BatSwing` (animator). Нет — заглушки (куб цвета редкости / палка).
- Атрибуты игрока: Base, Speed, Rebirths, Vip, SpeedX2, HeldItem (PetId|"Lootbox"|""), HeldStolen; персонажа — Ragdolled, RagdollImpulse. Workspace: ServerLuckUntil, ServerLuckBuyer.

## Стартовый баланс [Решение coder, тюнит Daniil]
- Старт $100 (= Common-дверь сразу). Доход по редкости, $/с: Common 1, Uncommon 3, Rare 9, Epic 28, Legendary 90, Mythic 300, Godly 1000, Secret 3500 (внутри мира ×1/1.15/1.3/1.5 у базовых, ×1/1.4 у старших).
- Розыгрыш лутбокса: базовые веса 27/24/21/18, старшие 7/3 (~10 %); старшие × удача двери (Common 1, Rare 1.35, Epic 1.7, Legendary 2.1, Mythic 2.6) × x2 Luck. Мутации: Gold 5 % ×2, Rainbow 1.5 % ×4, Crystal 0.5 % ×8 (x2 Luck удваивает шанс).
- Распаковка: Common 20 с, Rare 60 с, Epic 3 мин, Legendary 8 мин, Mythic 15 мин.
- Улучшение питомца: до 10 ур., +30 %/ур., цена = доход × 60 с × 1.5^(ур−1). Продажа = доход × 30 с.
- Места: 11-е $2 500, далее ×1.6 (20-е ≈ $172 K). Офлайн: 50 % дохода, до 8 ч.
- Скорость: лобби 16; мир старт 16, дорожка +0.25/с (x2 pass — +0.5), максимум 120.
- Перерождения: 1) $50K + 3 Rare → ×1.5; 2) $250K + 3 Epic → ×2; 3) $1M + 3 Legendary → ×2.5; 4) $5M + 2 Mythic → ×3; 5) $25M + 2 Godly → ×4; 6) $150M + 1 Secret → ×5.
- **Предложение цен дверей для DoorConfig (coder-core):** Common $100, Rare $1 500, Epic $30 000, Legendary $300 000, Mythic $3 000 000; рек. скорость 20 / 26 / 34 / 44 / 56. Оценка: 2-я дверь через ~1 мин, Rare через ~8–10 мин, Epic через ~45–60 мин.
- Robux (ориентир, Id = 0 заглушки в MonetizationConfig): SpeedX2 149, VIP 299, ServerLuck 199 (15 мин), SkipUnpack 29, эксклюзивы 499/999. В Studio при Id = 0 выдаётся бесплатно (тест).

## Открытые вопросы (Daniil)
1. **Продажа питомцев** (SellPet) — в GDD нет, добавил: без неё 10 мест забиваются и прогресс встаёт. Оставляем?
2. База полна при выносе лутбокса: сейчас очередь Pending + предложение coder-core блокировать покупку двери. Что выбираем?
3. x2 Speed = двойной прирост на дорожках (а не скорость ×2) — так задумано?
4. Эксклюзивные питомцы: имена/модели/доход (сейчас заглушки Neon Unicorn, Crown Dragon).
5. Кнопка защиты: нажать можно только когда защита закончилась (как в Steal a Brainrot). Нужен ли кулдаун между защитами?
6. Бита бьёт любого игрока в лобби (не только вора), лежачего — нет. Ок?
7. Владелец вышел из игры, пока его предмет несут → предмет остаётся у владельца (защита от дюпа). Ок?
8. Требования/награды перерождений и все числа баланса — §14 GDD.

## Известное / долги
- Скрипты чуть больше ~300 строк: BaseService 384, StealService 357, DataService 336 — разбить при следующем проходе.
- SkipUnpack: если лутбокс успел распаковаться между окном покупки и чеком — Robux списаны, ускорять нечего (Notify, warn). Редкий случай; можно добавить «жетон ускорения».
- Отклик (звук/VFX/камера) — только сигналы и атрибуты; эффекты делают vfx/sound/ui по ним.
- stylua.toml проекта — пробелы ×4, а весь код (Snowboard, Boot lead) — табы; не форматировал, чтобы не ломать стиль. Решить lead.
