# Кодер — ядро v3, этап 1: экономика и данные (сервер решает всё)

Источник: contracts §24–§26, `docs/GDD-core-v3.md`, `docs/balance/balance-v3.md`. Порядок зон — §26:
1 Junkyard, 2 Forest, 3 Old Mine, 4 Crystal Caves, 5 Lost City, 6 Ice Caves, 7 Magma, 8 Core. Числа привязаны к номеру зоны.
Способности — этап 2 (сейчас в конфиге только их id). Коммитов нет. Rojo подключён, всё в Studio через Rojo.

## 1. Что сделано

1. **Конфиг** `src/shared/config/Balance.luau` переписан под v3:
   - 8 редкостей (`Rarity[r]`: rank, baseSpeed, armor, partsMult, parts min–max, income, upgradeBase, sell); Exclusive — ранг 5, не продаётся; Secret — заглушка (ранг 7, машин нет).
   - 6 профилей (`Profiles`: speedMult, W/B/P, runMoneyMult, incomeMult, caseWeight) и формулы статов (`StatPhysics`).
   - **42 машины** (`Vehicles[id]`): displayName, case, rarity, profile, ability (Epic+), speed, weight, bounce, parts, partCount, income, sell. Строятся из ростера (профили — GDD-core-v3 §5.4). `CaseVehicles[caseId]`, `CaseOfRarity`.
   - **7 кейсов** (`Cases[caseId]`, `CASE_ORDER`): цена, Robux-заглушка, распаковка (первый кейс — 10 с), шансы own/+1/+2, LUCKY (n, guarantee, resetOn), замок по перерождению, unlocksZone, у Golden Trophy — гарантированная мутация 60/30/10 и веса профилей 25/20/20/15/12/8.
   - **8 зон** (`Zones`: глубины, gateRank, moneyMult, полоса скорости, GateLaunchSpeed, цикл) + `Gates`, `Bones.ZoneMult = {1, 2.2, 5, 11, 25, 55, 120, 260}`, `Bones.Launch` (speed/55)^0.5, max 3.
   - Прокачка 10 ур. (+2.2 %/ур., цена = база × 1.45^(Lv−1)); слоты 3K…2.5M; доход/офлайн (25 %, до 8 ч, VIP ×2 — заглушка); перерождение (цены R1–R12, +50 %/R, Drill R6/R12, условие — зона 4); Index (+2 %/машина, +10 %/набор); мутации (+IncomeMult, GateBonus); `Body.MaxSpeed 300`, `Stop.MaxFlightTime 90`, серия ×1.5/×2/×3.
   - Старый баланс с «невезением вниз» удалён: кейс никогда не даёт ниже своей редкости (тест).
   - Переходники для старых сохранений: `LegacyCaseTier` (Common→JunkCrate … Robux→GoldenTrophy), `LegacyVehicles` (Scooter→SchoolMinibus, Buggy→HotRod, RaceCar→BigRed07, JetCouch→PhoenixBike, SecretProto→DragonTruck).
2. **Модели** (Studio): 42 машины из `Workspace._VehicleRoster` клонированы в `ServerStorage.Vehicles.<VehicleId>` (все детали Anchored=false, атрибуты VehicleId/DisplayName/Rarity/Case/Profile), 7 кейсов из `_CaseLineup` — в `ServerStorage.Cases.<CaseId>` (атрибуты CaseId, Rarity). Витрины не тронуты. Старые прототипы перенесены (не удалены) в `ServerStorage._LegacyVehicles` и `ServerStorage._LegacyCases`.
3. **Кейсы** (`CaseService` + `CaseLogic`): покупка за монеты с замком перерождения (Crystal Core — R1, Dragon Egg — R3), Golden Trophy — «недоступно» (выдать: DevHooks `grantRobuxCase`); смешанные шансы → машина по весам профиля → мутация → LUCKY (счётчик на кейс в сохранении, перерождение не сбрасывает); распаковка на общих слотах (мастерская как раньше); `CaseOpened` по §25; `RarePull` всем (Legendary+, Exclusive, любая Rainbow); рекорд сервера `RarestPull` (по chanceOneIn; новому игроку — при входе).
4. **Доход гаража** (`ProgressService`, `SessionStore.settleRegister`): машины на открытых слотах дают $/с = база × Star × мутация × перерождение × Index × VIP. Касса без тиков: `cashRegister` + доход × (сейчас − `registerAt`), пересчёт перед каждым действием экономики (`EconomyRouter`). Сбор — ProximityPrompt «Collect / Cash» у кассы своего гаража или `ClientActions.collectCash()`. Офлайн при входе — 25 %, до 8 ч, в кассу (notice). Дубликаты — обычные машины.
5. **Ворота** (`GateLogic`, `RunManager`, `ObstacleReactor`): ранг = редкость + мутация (Gold/Neon +1, Rainbow +2; Exclusive фиксировано 5) + Drill, потолок 8; reachZone = самая глубокая зона с gateRank ≤ ранга. Сервер: RunStart несёт gateRank/reachZone; деньги за кости и детали — по зоне не глубже reachZone; глубина итога обрезается до низа reachZone (если за ней на карте есть зона); зоны за воротами не открываются; итог несёт `blockedGate` и `needRarity`. Клиент: деталь `RarityGate` (по имени или тегу) — ранг хватает → ворота локально исчезают, тело не медленнее GateLaunchSpeed (`gate_break`); не хватает → мягкий отскок, ворота у себя твёрдые, через 1.5 с заход кончается с причиной `Gate` (`gate_block`). Деньги × множитель зоны — и кости, и детали (детали раньше зоны не учитывали).
6. **Прокачка/перерождение/Index/миграция**: прокачка по новым ценам; перерождение (`ClientActions.rebirth()`) — тратит цену, обнуляет деньги, кассу и уровни, сохраняет машины/слоты/Index/рекорды/LUCKY; Index считается из `discovered`. Сохранение v3 (миграция v2→v3: id машин и кейсов, Index из коллекции, санация неизвестных id/уровней/мутаций, касса с нуля).
7. **Статы в физике** (дёшево, без новых систем): WEIGHT → плотность машины × (0.6 + 0.2 W) и броня тела + 0.03 × (W − 3); BOUNCE → сила отбойников/батутов × (0.8 + 0.1 B); PARTS → платят только первые `partCount` деталей (клиент и сервер).
8. Исправлено по дороге: заход, отменённый клиентом (респавн), висел на сервере в «Finished» навсегда → снимается через 30 с (`Validation.ResultsCloseTimeout`).

## 2. Файлы
Новые: `src/shared/logic/GateLogic.luau`, `src/shared/logic/ProgressLogic.luau`, `src/server/economy/CaseService.luau`, `src/server/economy/ProgressService.luau`, `src/server/economy/EconomyRouter.luau`, `tests/Progress.test.luau`.
Изменены: `net.zap` (+ сгенерированные `NetServer`/`NetClient`), `Balance.luau`, `CaseLogic.luau`, `MapRefs.luau`, `PlayerData.luau`, `SessionStore.luau`, `GarageService.luau`, `RewardService.luau`, `ShopService.luau`, `RunManager.luau`, `VehicleSpawner.luau`, `GarageDisplay.luau`, `ModelKit.luau`, `DevHooks.luau`, `init.server.luau`, `ClientStore.luau`, `StateBridge.luau`, `ClientActions.luau`, `RunController.luau`, `RunTypes.luau`, `LaunchSequence.luau`, `FlightController.luau`, `ObstacleReactor.luau`, `BoneTracker.luau`, `CarWreck.luau`, тесты `CaseLogic/Economy/Bones/Shop/init`.

## 3. Проверки
- **lune 66/66** (новые: 7 кейсов/42 машины/цены; шансы = 1 и никогда ниже своей; распределение 200 000 открытий Junk Crate и Garage Vault ±0.5 % по редкости и мутациям; веса профилей (Star ≈ 4 %); LUCKY: гарантия на N-м, сброс на «лучше», Dragon Egg → Gold+, Golden Trophy → Rainbow (сброс только на Rainbow); «1 in N»; ранг ворот (все примеры GDD §4.1, Q1/Q2); reachZone; потолок прокачки — Lv10 любого профиля < базы следующей редкости; доход/VIP/Exclusive 40 $/с; офлайн; Index; перерождение; слоты; продажа).
- selene 0 ошибок, luau-lsp 0 ошибок по моим файлам, stylua, `rojo build` ок.
- **Studio (Play)**: покупка Junk Crate (первый — 10 с) и Toolbox; Crystal Core отклонён (R1); 22 открытия Junk Crate — счётчик LUCKY растёт и сбрасывается на Uncommon/Rare, «1 in N» верные (Tow Truck Rare = 1 in 108 = 1/(0.05·0.2·0.925)); касса копится и собирается (`cash_collect`); перерождение отклонено (нет зоны 4); миграция v2-сохранения на копии модуля — id машин/кейсов переведены, уровень 14 → 10, битый кейс → JunkCrate, Index заполнен.
- **Заходы** (стенд ворот вне карты: `Workspace._TestGates.RarityGate`, GateRank 2, создавался только в Play):
  - Shopping Cart (ранг 1): отскок от ворот Forest, причина `Gate`, 7 с, глубина 238 (обрезана), Forest не открыт.
  - Golf Cart (ранг 2): ворота пройдены (`gate_break`), Forest открыт (+300), тело дальше провалилось в Old Mine (ворот 3 на стенде не было) → сервер обрезал глубину до 404 и Old Mine не открыл.
  - Без стенда (первая сессия) тележка физически улетала в зону 3 — сервер обрезал итог до зоны 1 (на этом нашёл и исправил открытие зоны 2 на границе).
- **2/3-колёсные**: на разгоне машина ведётся кинематически (PivotTo каждый кадр), колёса роли не играют; в полёте — свободная физика (кувырок — норма). Тест «поставить на пол без якоря на 4 с»: Wheelbarrow Racer, Pizza Scooter, Phoenix Bike, Shopping Cart стоят (0°), **Neon Jet Bike падает набок (47°)**. Мешает только там, где байк стоит на полу без закрепления (сейчас таких мест нет: гараж/витрины закреплены).
- **Негабарит** (по 3D-отчётам, в пределах 7×6×12 на Lv1 не все): Diamond Limo 17 длины, Dragon Truck 14.4, Shark Car 14.2, Drag Racer/Garbage Truck/Tow Truck 13.6–13.7, Ice Cream Truck 10.6 высоты, Kraken 9.9, Ghost Hearse 9.6 высоты. На полосе и в желобе ошибок не видно; при Lv10 (×1.5) Diamond Limo ≈ 25 studs — проверить слот гаража.
- Скриншоты: не сделаны — `screen_capture` в Play снимает камеру Studio, а не игрока; полезного кадра не получилось.

## 4. Контракт состояния для UI (contracts §5/§14 — новое)
**State (ClientStore):**
- Типы: `Rarity` = Common | Uncommon | Rare | Epic | Legendary | Mythic | Exclusive | Secret. `CaseTier` теперь = CaseId: JunkCrate | Toolbox | GarageVault | NitroEngine | CrystalCore | DragonEgg | GoldenTrophy.
- `vehicles[i]` +: `caseId`, `profile` (Allrounder/Speedster/Tank/Bouncer/Pinata/Star), `weight`, `bounce`, `parts` (1–5), `partCount`, `incomePerSec`, `gateRank` (1–8), `reachZone` (1–8), `sellable` (false у Exclusive; тогда `sellPrice` = 0), `abilityId?`.
- `slots[i]` (Case): `caseId` = `tier` = CaseId.
- Касса: `cashRegister`, `registerAt` (os.time сервера), `incomePerSec`. Живая сумма: `cashRegister + incomePerSec × (workspace:GetServerTimeNow() − registerAt)`.
- Перерождение: `rebirths`, `rebirthCost?` (nil — все пройдены), `rebirthZoneReached`, `drill`, `rebirthMult`.
- Index: `indexMult`, `indexCount`, `indexTotal` (42), `indexSets`, `discovered: {vehicleId}`. Общий `moneyMult` = rebirthMult × indexMult.
- LUCKY: `luckyCounters[caseId]` (открытий без улучшения; N — `caseShop[i].luckyN`).
- `casesBought`, `zones` (8 × {index, name, gateRank, moneyMult, needRarity}).
- `caseShop[i]`: `tier` (= caseId), `caseId`, `tierIndex` 1..7, `displayName`, `rarity`, `price`, `robuxPrice?`, `unpackSeconds`, `firstUnpackSeconds?`, `odds` (редкость → доля), `guaranteedMutation`, `mutationOdds`, `luckyN`, `luckyGuarantee` (RarityUp | MutationGold | Rainbow), `rebirthRequired`, `unlocksZone`, `unlocksZoneName`, `vehicles` (6 id).
- `lastOpened` — полный `CaseOpened`: `uid`, `slot`, `vehicleId`, `rarity`, `caseTier`, `mutation`, `isNew`, `ownedCount`, `chanceOneIn`, `upgraded` (выше кейса → «UPGRADE!»), `luckyTriggered`, `luckyProgress`, `luckyN`.
- `rarePulls` (последние 5 объявлений: userId, playerName, vehicleId, displayName, rarity, mutation, caseTier, chanceOneIn), `rarestPull?` (то же + `at`).
- `flight` +: `reachZone`, `gateRank`. `result` +: `zoneIndex`, `reachZone`, `blockedGate?`, `needRarity?` (экран «Need a <RARITY> ride»).

**ClientActions:** `buyCase(caseId)` (было tier), новые `collectCash()`, `rebirth()`.

**Net (zap):** `Rarity` +Uncommon/Exclusive; `CaseTier` = 7 CaseId; `StopReason` +Gate; `OwnedVehicle`, `StateSync`, `RunStart` (+gateRank, reachZone, moneyMult, vehicleId), `RunResult` (+zoneIndex, reachZone, blockedGate?, needRarity?, moneyMult), `CaseOpened` (§25); новые события `RarePull`, `RarestPull`; `EconomyAction` +`collectCash`, `rebirth`.

**Notice-ключи (новые):** `notice.case_locked_rebirth` (value = нужное R), `notice.cant_sell_exclusive`, `notice.cash_collected` (value = сумма), `notice.offline_income` (value), `notice.rebirth_done` (value = R), `notice.rebirth_need_zone`, `notice.rebirth_max`; `notice.not_enough_coins` теперь и у перерождения (value = цена).

**Feedback id (новые, для VFX и звука):** `gate_break` (ворота пройдены), `gate_block` (отскок от запертых), `rare_pull` (объявление на сервер; data.rarity, data.mutation), `case_open` теперь с data.rarity/mutation/upgraded/lucky, `cash_collect` — при сборе кассы (data.amount). Сейчас у звука нет `gate_block`/`gate_break` (лог «нет звука»).

**Атрибуты моделей:** кейс в гараже/витрине — `Tier` (= CaseId), `CaseId`, `CaseFx` (= CaseId, чтобы CaseFx нашёл пресет); машина заезда — `VehicleId`.

## 5. Запросы
**Строителю (контракт ворот, прошу внести в contracts):**
- `Workspace.Map.Tunnel.Zone_N.RarityGate` (N = 2…8) — Part (или Model с тегом `RarityGate`, кодер ищет по имени `RarityGate` или тегу), ворота на ВХОДЕ в зону N (граница N−1/N): `CanCollide=false`, `CanTouch=true`, `Anchored`; атрибуты `GateRank:number` (= N) и `GateLaunchSpeed:number` (balance-v3 §1.3: 70/90/115/150/190/200/200). Должна перекрывать желоб целиком, включая вертикальный сброс (тело падает почти вертикально — нужна толщина/объём, а не тонкая плоскость; на стенде работал объём 140×40×60).
- Перед воротами — мягкий отбойник и `StopCatch` («ловушка»), куда падает отскочившее тело (сейчас заход сам кончается через 1.5 с после отскока).
- Атрибуты зон 4–8 (`ZoneIndex`, `TopDepth`/`BottomDepth` по balance-v3 §1.3, `ZoneName` по §26) — сервер берёт границы зон с карты.
- `Garage_N.CashRegister` (Part у входа) — сейчас его нет, prompt «Collect» временно висит на `Showcase`.
- Магазин кейсов: 7 подставок `Pedestal_<CaseId>` с атрибутом `CaseId`. Сейчас 6 старых с `Tier` (переводятся: Common→Junk Crate, Rare→Garage Vault, Epic→Nitro Engine, Legendary→Crystal Core, Mythic→Dragon Egg, Robux→Golden Trophy) — **Toolbox без подставки**.
**UI:** подключить новые поля (§4): Case Shop V2 (кейсы по `caseShop`, LUCKY-полоса, замок R, «Unlocks: <Zone>»), касса (живая сумма), кнопка Rebirth, Index, экран «Need a <RARITY> ride» (`result.blockedGate/needRarity`), полоса глубины (`flight.reachZone`, `zones`), катсцена по `lastOpened`, объявления `rarePulls`/`rarestPull`. В старом UI нет строк `tier_<CaseId>` и цветов `Theme.Rarity` для Uncommon/Exclusive — покажет ключ и без цвета (не падает).
**VFX/звук:** эффекты и звуки `gate_break`, `gate_block`, `rare_pull`; `case_open` по редкости/мутации.

## 6. Известные проблемы и что не сделано
- **Калибровка денег за заход грубая** (3 захода): цены костей ×0.25, деталь 10→4, глубина 0.5→0.1 $/stud, удар 2→0.5. Тележка до калибровки давала $606–654 (цель 114–172), после — Golf Cart в Forest $455 при Index ×2.54 (все 42 машины выданы) ≈ $180 без Index (цель 286–433, но кости в основном ломались в зоне 1). Нужна серия тестера по 2 захода на редкость после того, как строитель сделает ворота и зоны 4–8 (урок lead: баланс ломается после правок физики).
- Скорости v3 ниже прежних (тележка 55 вместо 70) — глубина внутри зоны поменялась; полосы скорости зон (35–95 % длины) не подбирались: нужны зоны и трение по balance-v3.
- Ворота на карте ещё нет: без них тело физически пролетает дальше, сервер обрезает итог (глубина и деньги верные, картинка — нет).
- Зелье удачи (старая механика, в GDD v3 нет) оставлено: ×2 к шансам +1/+2 на 10 мин. Убрать — одна строка в Balance (`LuckPotionChance = 0`). Вопрос lead/Даниилу.
- `speedUpPerMinute` кейсов — моё [Предложение] (в balance-v3 нет): 20/30/60/150/250/1000/20 $/мин.
- Награда «Открыта зона» для зон 7–8 — моё [Предложение] (50 000 / 150 000).
- VIP ×2 — заглушка (атрибут игрока `DbgVip`, только для проверки).
- Neon Jet Bike падает набок, если стоит без якоря (см. §3).
- В Studio нет доступа к DataStore — проверял на ProfileStore.Mock-подобном режиме (данные не сохраняются); миграция проверена на копии модуля.

## Small requests 01.11
Source: ui-core-v3.md "Requests to the coder", contracts §27–§28. No commits.

### Changes
1. **Lifetime bones.** Save field `bonesTotal` (default 0; old saves get 0 in `migrate`, no version bump). The server adds +1 for every bone it accepts in `RunManager.onBoneBroken`, after the rate-limit and anti-cheat checks. The new value reaches the client with the StateSync that follows the run.
2. **Vehicle catalogue and zones in the store** (static, read-only, built from Balance on the client). UI no longer needs `shared/config/Balance`.
3. **Previews.** At boot the server (`src/server/world/Previews.luau`) copies `ServerStorage.Vehicles` → `ReplicatedStorage.VehiclePreviews.<VehicleId>` (42 models) and `ServerStorage.Cases` → `ReplicatedStorage.CasePreviews.<CaseId>` (7 models). The copies have no scripts, welds, constraints, lights, particles, sounds, prompts, billboards or attachments. All parts are Anchored, CanCollide/CanTouch/CanQuery = false and Massless. Size: about 11 950 + 1 317 instances, which is less than the current `Workspace._VehicleRoster` showcase. Client helper `src/client/state/Previews.luau`: `Previews.vehicle(vehicleId, timeout?)` and `Previews.case(caseId, timeout?)` return a **fresh clone** for a ViewportFrame, or nil. They wait up to 5 s for the folder, so call them from `useEffect`, not from render. The models are Lv1 with no mutation and keep their attributes (VehicleId/Rarity/Case… and CaseId/Rarity).
4. **`rarePulls[i].id` / `rarestPull.id`**: a number that grows within the client session. A new announcement always has a higher id than earlier ones.
5. **Cash register.** `ProgressService` puts the "Collect" prompt on `Garage_N.CashRegister.PromptAnchor` (Attachment). If that is missing, it uses the CashRegister part itself, or the PrimaryPart if it is a Model, and falls back to `Showcase` when there is no register. Play: all 8 prompts are on PromptAnchor.
6. **Need-a-ride.** Save field `seenGateBlock: { ["<rank>"] = true }` (default {}). In `finalize`, when there is a `blockedGate`, the server computes `firstBlockAtGate = not seenGateBlock[gate]` and then marks the gate as seen. If the client never gets a server result (local fallback), it uses `firstBlockAtGate = false`.

### State contract additions (ClientStore) — for the UI agent
- `state.bonesTotal: number` — lifetime bone count for the top-bar Bones pill.
- `state.seenGateBlock: { number }` — gate ranks the player has already been stopped at (sorted).
- `state.result.firstBlockAtGate: boolean` — `true` means the full-screen "Need a <needRarity> ride"; `false` means the compact strip. It only matters when `result.blockedGate ~= nil`.
- `state.vehicleCatalog: { [vehicleId]: VehicleInfo }` (frozen, never changes):
  `id, displayName, caseId, rarity, profile, speed (Lv1, no mutation), weight, bounce, parts, partCount, income ($/s base), sellPrice? (nil = not sellable), abilityId? (Epic+), chanceOneIn (1 in N inside its OWN case, any mutation), order`.
- `state.vehicleOrder: { string }` — 42 ids in Index order (case by CASE_ORDER, then the case's own order).
- `state.zones[i]` + `topDepth`, `bottomDepth` (metres, same units as `flight.depth` / `result.depth`). Existing fields stay: `index, name, gateRank, moneyMult, needRarity`.
- `rarePulls[i].id: number`, `rarestPull.id: number`.
- Models: `ReplicatedStorage.VehiclePreviews.<VehicleId>`, `ReplicatedStorage.CasePreviews.<CaseId>`, via `client/state/Previews` (`.vehicle(id)`, `.case(id)`). After switching to these, `Workspace._VehicleRoster` / `_CaseLineup` can be removed (VFX still uses them for its showcase).

Net (zap): `StateSync` + `bonesTotal: u32`, `seenGateBlock: u8[]`. `RunResult` + `firstBlockAtGate: boolean`.
Shared: `CaseLogic.vehicleChanceOneIn(B, vehicleId)`.

### Files
New: `src/server/world/Previews.luau`, `src/client/state/Previews.luau`.
Changed: `net.zap` (+ generated Net*), `PlayerData.luau`, `SessionStore.luau`, `RunManager.luau`, `ProgressService.luau`, `init.server.luau`, `CaseLogic.luau`, `ClientStore.luau`, `StateBridge.luau`, `RunController.luau`, `tests/CaseLogic.test.luau`.

### Checks
- lune 68/68 (new: vehicleChanceOneIn — Shopping Cart = 1/(0.78×0.30), all 42 > 0). selene: 0 errors (2 old warnings outside these files). stylua ok. luau-lsp: 0 errors in my files. `rojo build` ok.
- Play (1 run, Shopping Cart): stopped at the Zone_2 gate (`Gate`, depth 239). Save after the run: `bonesTotal` 0 → 7, `seenGateBlock` = {"2": true}. Previews: 42 / 7 models. Client: `Previews.vehicle("DragonTruck")` and `.case("GoldenTrophy")` return clones; `vehicleCatalog` has 42 entries; zone 2 = 240–405. No errors from the code in the console.
- I did not see the client-side `firstBlockAtGate` value directly (execute_luau on the client gets its own module instances). The server side, where the flag is decided, was checked through the save.

### Notes
- Lifetime bones count only bones the server accepted. The run result `bones` is the client's count, so the two can differ slightly.
- If the next Index pass adds stats for mutations or levels, those still come from the player's own `vehicles[i]`. The catalogue is the base only.
