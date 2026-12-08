# coder-systems — v0.1 (18.11.2026)

## Что сделано
**Сеть (`net.zap`, перегенерирован Zap 0.6.29)**
- Удалены legacy `PlayerDataSync` / `BuyUpgrade`.
- `CombatEvent` + поля `actorModel: Instance.Model?`, `targetModel: Instance.Model?` (у ботов нет Player). В схеме — комментарии к смыслу from/to/data каждого kind.

**Boot `src/server/init.server.luau`** — только DI: Profile → Economy → Shop → Monetization → CombatServer → MatchManager → DevCommands (`/gems N`, только Studio). Демо-цикл VfxLab и coins/upgrade убраны.

**Бой + анти-чит `src/server/combat/`** (числа — только из `shared/combat/CombatConfig`/`TechniqueConfig`, логика — `CombatLogic`, кодек — `EventData`)
| Файл | Что |
|---|---|
| `CombatServer` | вход `CombatInput`/`TechniqueInput`, `handleBot(model, input)`, kill → `CombatEvent.Kill` + рэгдолл (`shared/combat/Ragdoll`, импульс от убийцы), API для матчей: `setMatch/setCanFight/registerBot/unregister/setTechnique/teleported/onKill/get` |
| `Combatants` | реестр бойцов (игроки/боты/манекены) и их серверное состояние; атрибут персонажа `Weapon` ("Blade"/"Gun") |
| `LagHistory` | история позиций+взгляда всех бойцов 1 с, 20 Гц; откат на min(пинг, 0,12 с) |
| `Weapons` | выстрел hitscan (капсула тела + 0,6 stud, стены, откат цели), удар (7 studs, конус 70°, линия видимости), бросок (заряд ≥ 0,35 с, клинок нет 1,6 с → `ThrowReturn`), смена 0,15 с, **отбивание** (окно 0,22 с от взмаха минус пинг, ±75°, рикошет в стрелка с разбросом 2° при чистом пути) |
| `Projectiles` | серверный полёт клинка (`throwStep`, пробивает только `Breakable`, столкновение с отбивающим = `Clash`) и сгусток Ink Veil (сквозь стены, `Technique` phase=Hit/End) |
| `Techniques` | ShadowStep / InkVeil / WindLeap: владение + экипировка, кулдауны, «нельзя атаковать в рывке», разрешение на лишнее движение; у ботов двигает сервер |
| `MovementGuard` | 10 Гц: скорость (WalkSpeed×1,35 + допуск + техники), телепорт, высота прыжка (×2,5 у Wind Leap), полёт > 3 с → откат позиции; 8 откатов за 20 с → кик |
| `InputGate` | rate-limit (12/с бой, 4/с техники), анти-повтор seq (u16 по кругу, окно 2048), время клиента (−1,5…+0,35 с), валидность векторов |
| `Dummies` | манекены полигона (тег `Dummy`): цели вне матча, возрождение 3 с |
| `AntiCheatConfig` | все пороги анти-чита |

**Матчи `src/server/match/`**
- `MatchManager`: площадки `DuelPad` (Mode), очередь по факту стояния на площадке, отсчёт 3 с, бот на 1v1 через 20 с (`Notify "BotOffer"` + `MatchState Queued result="BotOffer"` → `MatchAction AcceptBot`), `LeavePad`, `PlayAgain` (в лобби и на площадку того же режима), `ToLobby` (во время боя = поражение), выход из игры = поражение. `Players.CharacterAutoLoads = false` — персонажей грузит сервер; смерть в лобби → возрождение 3 с.
- `Match`: клон арены → раунды (3-2-1 с заморозкой, 60 с, до уничтожения; по таймеру — у кого больше живых, поровну = ничья) → до 5 побед → итоги 15 с → лобби. Kill-счёт, MVP. Бот каждый раунд (новый, если погиб).
- `ArenaLoader`: `ServerStorage.Arenas` (случайная) → `workspace.ActiveArenas.<matchId>`, X = слот × 1000, Y = 500. Нет арен → временная серая коробка `TempBox`, собирается кодом в рантайме (в place не пишется).
- `Pads`: нет `DuelPad` в Studio → временные dev-площадки 1v1/2v2 у спавна (только в Play).
- `StateSync`: `MatchState` + атрибуты игрока `MatchState`, `Team`. `BotBridge`: `require(server.bots.Bots)` в pcall.
- Площадкам ставлю атрибуты `Waiting` и `Capacity` — для BillboardGui (ui).

**Профиль/экономика**
- `shared/types/PlayerData`: gems, xp, level, vip, ownedTechniques {ShadowStep}, ownedSkins {BladeBase, GunBase}, equipped {Technique, BladeSkin, GunSkin}, stats, receipts. Стор `AnimeDuels_PlayerData_v1` (ProfileStore через `ProfileManager`).
- `core/EconomyManager`: `ProfileSync` (json: ownedTechniques, ownedSkins, equipped, xpToNext, stats), атрибуты игрока `Technique/BladeSkin/GunSkin/Level/VIP`, награды за матч → `Notify "MatchReward"` (JSON gems/xp/won/mvp/kills/levelUp/vsBot).
- `core/ShopManager`: `BuyTechnique`, `EquipItem` (слоты Technique/BladeSkin/GunSkin; в бою нельзя — `in_match`), `OpenCase` (`Starter`, дубль → 40% цены гемами).
- `core/MonetizationManager`: VIP (gamepass), 3 пакета гемов, кейс за Robux — id = 0 (заглушки, покупка не предлагается); ProcessReceipt идемпотентен (PurchaseId в профиле).
- `shared/data`: `EconomyConfig`, `SkinCatalog` (6 скинов-заглушек SeriesA/B/C), `CaseConfig` (шансы видны клиенту), `CaseLogic` (`itemChances`, `roll`), `ProgressionLogic` (награды, уровни, MVP), `ProductIds`.

**Тесты (Lune 0.10):** `lune run tests/systems` — 23/23: `CaseLogic`, `ProgressionLogic`, `LagHistory`. Также добавлены в `tests/init.luau` (общий раннер падает на старых тестах starter — `script.Parent` вне Studio).
**Play (2 × ≤ 20 с):** сервер стартует без ошибок (`CombatServer started`, `MatchManager started, pads=4`, профиль грузится). Dev-хук → бот-матч: арена `TempleRooftops` склонирована в `ActiveArenas`, бот заспавнен, отсчёт → `Round`, оружие `Weapon=Gun`, ложных срабатываний анти-чита на телепорте в арену нет. Ручной телепорт без `CombatServer.teleported` → `[WARN][AntiCheat] move:teleport` и откат (так и задумано). Ошибки в консоли — только клиентский UI (`ResourceChip`: нет `theme`) и звук стартового id `203785492` — не моя зона.
**Studio-хуки (только Studio):** чат `/bot` — сразу матч с ботом (без 20 с); `ServerStorage.DevBotMatch:Fire(player)` — то же для агентов; `/gems N`.
**Типы:** luau-lsp 1.70 strict (`~/bin/luau-lsp` в VM + rojo sourcemap) — 0 ошибок во всех моих файлах.

## Анти-чит-меры (GDD §5)
Клиент шлёт намерение; сервер: пересчитывает луч из проверенного origin (≤ 6 studs + скорость×пинг от корня и не за стеной), откатывает цели по истории, держит хитбоксы и все кулдауны/заряды/«нет клинка» у себя (допуск джиттера 0,08 с), окно отбивания — по своей ленте; rate-limit + seq + время; движение → откат и кик; лимиты экземпляров (снаряды 64/сервер, клинок 1/игрок, Ink Veil 1/игрок и 24/сервер); Zap + проверка диапазонов; лимит гемов за матч 150, ×0,5 при 5+ матчах подряд с теми же соперниками, боты 30%. Нарушения пишутся `[WARN][AntiCheat]`.

## Не успел / ограничения
- Статистика аимбота, бан-лист, кнопка «Пожаловаться», ranked — вне v0.1.
- Время заряда броска сервер не видит (клиент шлёт `charge`): проверяется только ≥ 0,35 с. Честно — нужно действие `ThrowCharge` в начале зажатия (одна строка в `net.zap` + у coder-combat отправка).
- Неявная смена оружия (Shoot с клинком в руке) — без задержки 0,15 с; задержка — только после явного `Swap`.
- Снаряды (клинок, Ink Veil) — без лаг-компенсации (позиции целей текущие).
- VIP «второй слот техники» — в v0.1 слот один; VIP даёт +10% гемов.
- Бесплатный кейс за первый матч (GDD §8) — нет.
- Удалять файлы VM не даёт: legacy `src/shared/data/UpgradeDatabase.luau`, `Constants.luau`, `src/shared/net/NetTypes.luau`, `src/server/core/VfxBroadcaster.luau`, `WorldCosmeticPublisher.luau` остались (не используются сервером; UI-шаблон ещё читает UpgradeLogic).

## Вопросы Daniil
1. Цена кейса Starter — 500 гемов? Шансы Rare 65% / Epic 27% / Legendary 8%?
2. Пакеты гемов 500 / 1500 / 4000 — цены в Robux?
3. XP за матч (участие 20, раунд 15, убийство 10, победа 50, MVP 15) и кривая уровня (100 + 50×(ур.−1)) — ок?
4. Лимит гемов за матч 150 — ок?
5. Дубль из кейса → 40% цены гемами — ок?

## Нужно от других
- **ui:** `src/client/ui/GameRoot.luau` слушает удалённые `Zap.PlayerDataSync` / `Zap.BuyUpgrade` — перевести на `ProfileSync` (json) и `BuyTechnique/EquipItem/OpenCase`; `ResourceChip` без `theme` — ошибка UI. Атрибуты площадок `Waiting/Capacity` для табличек; `Notify` kinds: `BotOffer`, `BotUnavailable`, `MatchReward` (JSON), `CaseResult`. `MatchState.result`: `BotOffer` (Queued), `A/B/Draw` (RoundEnd), `Win/Lose` (Results). Шансы кейса — `CaseLogic.itemChances(CaseConfig.Starter)`.
- **coder-combat:** `origin` в CombatInput/TechniqueInput — точка у персонажа (дуло/грудь), а не камера (иначе отказ `origin`); Rejected `reason`: cooldown, origin, noblade, charge, swap, noattack, state, rate, replay, clock, vector, limit, notequipped. Предлагаю `ThrowCharge` (см. выше).
- **level-designer:** арены в `ServerStorage.Arenas` по contracts §4; `SpawnA_n/SpawnB_n` — CanCollide=false; стены — CanCollide=true (рейкасты учитывают только сталкивающиеся детали).
