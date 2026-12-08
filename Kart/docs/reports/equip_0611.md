# Отчёт coder — бэкенд инвентаря (Equip), 06.11

## Сделано
1. **net.zap** (zap 0.6.29, бинарь `~/zapbin/zap` в Linux-шелле; NetServer/NetClient перегенерированы, руками не правились):
   - новое `event Equip` C→S `{ kind: enum { Kart, Skill, KillFx }, id: string.utf8(..64), slot: u8(1..8)? }`;
   - `PlayerDataSync` + `ownedCards: string.utf8(..32)[..64]`, `deck: string.utf8(..32)[..8]`, `equippedKillFx: string.utf8(..64)`.
2. **Сервер, PlayerData.luau**: шаблон + `OwnedCards {}`, `Deck {}`, `EquippedKillFx ""` (Reconcile добавит в старые сейвы).
   `Net.Equip.On` → проверка владения → запись → атрибуты игрока → PlayerDataSync. Чужое/неизвестное — молча игнор.
   - Kart: `OwnsKart` = DefaultCar или OwnedKarts → `EquippedKart` (DefaultCar хранится как "") → атрибут `SelectedCar`.
   - Skill: `OwnsCard` = DefaultDeck (стартовые, всегда есть) или OwnedCards → `Deck`; без slot — в конец, при полной колоде
     вытесняется слот 1 (как в UI); со slot — в слот (если карта уже в колоде — обмен). Атрибут `Deck` игрока **и текущего карта**
     (ItemService.Give берёт колоду из атрибута карта → следующий бокс уже из новой колоды).
   - KillFx: `OwnsKillFx` = `KillFxConfig.Default` (ClassicBoom) или OwnedKillFx → `EquippedKillFx` → атрибут игрока `KillFx` (пока его никто не читает — эффекты = задача vfx).
   - При загрузке профиля ставятся все три атрибута (раньше SelectedCar ставился только если был nil).
   - Синк шлёт «эффективные» списки: ownedCards/ownedKillFx уже включают стартовые, deck = `DeckOf` (только свои карты, никогда не пустая).
   - Studio-only: `ServerStorage.DevPlayerData:Invoke(player, { OwnedKarts={..}, OwnedCards={..}, OwnedKillFx={..} })` — выдать предметы для тестов
     (execute_luau получает свою копию модулей, _G не общий).
3. **Конфиги**: `KartConfig.Cars[*].Rarity` (из мока ui-inv), новый `src/shared/KillFxConfig.luau` (8 заглушек: List, ById, Default).
   `KartInventoryView`: `View.KartRarity` / `View.KillFx` теперь из конфигов; вид не трогал; убрал print «server event not made yet».
   `MockState` оставлен только для стори (Hoarcekat).
4. **Клиент**: `KartInventory.client.luau` — состояние из PlayerState (копия на каждый getState, до загрузки — стартовые предметы),
   `gui.Equip` → `Net.Equip.Fire`. UI меняет вид сразу, ответный PlayerDataSync перерисовывает (отказ сервера откатит).
5. **Респавн в новой машине**: в раунде респавн не пересоздаёт модель (Health.Respawn), поэтому машина менялась бы только в следующем матче.
   Добавил `KartService.SetCar(model, car)` — меняет только Visual/сиденье/атрибут `Car` (все машины сейчас ездят одинаково;
   при `PerksEnabled = true` или выросшем карте возвращает false → машина со следующего спавна). `Health.Respawn` вызывает его,
   если `SelectedCar` ≠ `Car`. `KartClient` на смену атрибута `Car` пересоздаёт KartVisual (колёса).
6. **Баг «две KartDeath»**: в Studio `KartDeath.ResetOnSpawn = false`, причина не ResetOnSpawn. Локальный `screen()` в KartDeath ждал копию
   движка 6 с и клонировал свою; если первый спавн персонажа позже (медленный старт Studio) — движок потом добавлял вторую.
   Заменил на `Hud/Tpl.Screen` (держит одну копию, поздние удаляет) — как у KartLobby/KartShop/KartInventory.
   Во всех трёх прогонах была 1 копия (до фикса тоже — гонка зависит от скорости старта, воспроизвести не удалось).

## Проверка (Play ×3 — третий понадобился после п.5, каждый ~30–60 с, тестов геймплея не было)
- Не купленное (OldTaxi, Shotgun) → отказ, атрибуты не изменились.
- После выдачи через DevPlayerData: Equip Kart OldTaxi → `SelectedCar=OldTaxi`; Equip Skill Shotgun → `Deck=FrostCannon,HomingRockets,BlackHole,Shotgun`
  у игрока и у карта; Equip KillFx CoinBurst → `KillFx=CoinBurst`; PlayerState на клиенте получил deck/ownedCards(5)/equippedKillFx.
- KO (CombatDev hit 500) → респавн 5 с: `Car=OldTaxi`, один Visual, VisualWeld есть, персонаж сидит, на клиенте колёса пересобраны.
- Ошибок скриптов нет (только чужие звуки/ассеты и DataStore mock). Source в Studio = файлы (Rojo синкает src/server, src/client, src/shared).
- **Не проверено глазами**: само окно инвентаря с реальными данными (клик EQUIP мышью). Daniil, ~1 мин: Play → Inventory → EQUIP машины/скилла
  → в Output `[PlayerData] Equip …`; умереть → респавн в выбранной машине.

## Решения (Daniil спал)
- Стартовые предметы всегда во владении: машина DefaultCar, 4 карты DefaultDeck, Kill Effect ClassicBoom.
- `slot` в Equip 1-based `u8(1..8)` (ui предлагал `u8(..3)`); UI пока slot не шлёт.
- Equip скилла в матче меняет колоду сразу (текущая карточка в руке не трогается).
- DevMenu SetCar теперь тоже срабатывает на ближайшем респавне (тот же атрибут SelectedCar).

## Правки контракта (docs/contracts.md — правит lead)
- Таблица событий: `Equip | C→S | Reliable | KartInventory → PlayerData`.
- PlayerDataSync: поля ownedCards, deck, equippedKillFx; ownedCards/ownedKillFx включают стартовые.
- Данные профиля: OwnedCards, Deck, EquippedKillFx.
- Атрибуты игрока: `SelectedCar`, `Deck`, `KillFx` ставит PlayerData (загрузка + Equip); `Deck` также пишется на текущий карт.
- KartService.SetCar (смена облика на респавне), атрибут карта `Car` может меняться в раунде — клиенты пересобирают KartVisual.
- Shared.KillFxConfig; KartConfig.Cars[*].Rarity.
- Studio: ServerStorage.DevPlayerData.

## Слабые места
- KillFx пока только хранится — эффекта на KO нет (vfx).
- SetCar — только облик; если включат перки/статы машин, на респавне машина не сменится до следующего матча (нужен полный Spawn).
- Продажи скиллов/Kill Effects в магазине нет — OwnedCards/OwnedKillFx пополняются только кодом (DevPlayerData в Studio).

## Файлы
- новые: `src/shared/KillFxConfig.luau`, этот отчёт;
- изменены: `net.zap`, `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau` (генерация), `src/server/PlayerData.luau`,
  `src/server/KartService.luau`, `src/server/RoundService/Health.luau`, `src/shared/KartConfig.luau`, `src/client/KartInventory.client.luau`,
  `src/client/KartInventoryView.luau`, `src/client/PlayerState.luau`, `src/client/KartClient.client.luau`, `src/client/KartDeath.client.luau`;
- копии до правок: `docs/snapshots/equip_0611/`. KartRoster и _VfxPreviewRuntime не трогал.
