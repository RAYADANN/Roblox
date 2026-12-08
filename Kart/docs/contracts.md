# Контракт агентов — Kart

Меняет только lead. Читать до начала любой задачи.

## Зоны
| Роль | Владеет |
|---|---|
| coder-kart | `src/shared/KartConfig`, `src/shared/KartController`, `src/client/KartInput`, `src/client/KartCamera`, `src/client/KartAudio` (звук двигателя/шин) |
| coder-combat | `src/shared/ItemConfig`, `src/server/RoundService`, `src/server/ItemService`, `src/server/BotService`, `src/client/Hud`, `src/client/ItemClient` |
| builder | `workspace.Arena` (вся геометрия, теги, точки) |
| vfx | `ReplicatedStorage.Assets.Vfx`, `ReplicatedStorage.Assets.Sfx`, модуль `src/shared/Fx` (функции эффектов) |
| tester / critic | только отчёты в `docs/reports/` |

## Код и синхронизация
- Источник правды — файлы в `C:\Projects\Roblox\Kart\src` (Luau, `--!strict` где возможно). Rojo-раскладка: `src/server` → ServerScriptService.Server, `src/client` → StarterPlayer.StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared (`default.project.json`).
- Пока Даниил не подключил Rojo-плагин, код заливается в Studio через MCP `execute_luau` (запись `.Source` у ModuleScript/Script/LocalScript по тем же путям). После заливки — проверка, что исходник в Studio совпадает с файлом (сравнить длину и первую/последнюю строку).
- Стек как в roblox-starter (см. v14): Wally-пакеты, ProfileStore. Сеть — Zap: `net.zap` единственный источник, сгенерированные `src/server/net/NetServer.luau` и `src/client/net/NetClient.luau` руками не править (пересборка: `zap net.zap`, zap 0.6.29). Папки `ReplicatedStorage.Remotes` больше нет.

## Имена и теги (арена ↔ код)
- `workspace.Arena` — модель арены.
- Точки старта: Parts с тегом `KartSpawn`, атрибут `Index` 1–8, ориентация = направление старта.
- Коробки бонусов: Parts с тегом `ItemBoxSpawn` (код сам создаёт коробку над точкой).
- Укрытия: тег `Cover` (информация для ботов).
- Опасные зоны (яма/лава): тег `Hazard` (касание = −1 шарик и респаун).
- Точки респауна у края: тег `RespawnPoint`.
- Стены/борта: тег `Wall` (для отскоков дротика и звука удара).
- Навигация ботов: Parts тег `BotWaypoint` (невидимые, CanCollide=false), атрибут `Links` = строка индексов соседей.

## Карт (код ↔ эффекты)
- Модель карта: `workspace.Karts.<UserId или Bot_N>`; корень физики — `Chassis` (невидимый Part). Визуальная модель — потомок `Visual`.
- Атрибуты на модели карта: `Balloons` (0–3), `Item` (""/"Dart"/"Rocket"/"Banana"), `DriftLevel` (0–3), `Boosting` (bool), `Spinning` (bool), `Invulnerable` (bool), `Alive` (bool), `IsBot` (bool), `DisplayName`.
- Шарики: `Model.Balloons.Balloon1..3` (Part; нитка — Beam, держит AlignPosition без обратной силы; RopeConstraint НЕ использовать — тянет карт при телепорте).
- Доп. атрибуты карта от боя: `Slot`, `Color`, `ItemRolling`.
- Атрибуты workspace: `RoundPhase`, `RoundEndsAt`, `GoTime`, `AliveCount`, `SuddenRadius`; dev: `KartTestSpawn=true` выключает раунды и ботов.
- Папки: `workspace.Projectiles` (атрибуты `Item`, `Owner`, `Target` = имя карта-цели), `workspace.ItemBoxes` (`BasePos`, `Active`). Группа столкновений `Item` (только с миром).
- `workspace.Arena` — ModelStreamingMode Persistent.
- Доп. атрибут `Frozen` (bool) — карт стоит (отсчёт, конец раунда).
- Точки на Chassis: `SparkPoint`×2, `BoostPoint`, `DustPoint`, `RiderPoint`.
- Группы столкновений: `Kart` (Chassis), `KartVisual`, `KartRider`.
- **KartService API (сервер, `src/server/KartService`)**: `Spawn(owner|nil, name, cf, rosterPath)`, `Despawn(kart)`, `GetKart(owner|name)`, `Boost(kart, sec)`, `SpinOut(kart, sec)`, `ResetTo(kart, cf)`, `SetFrozen(kart, bool)`, `SetBotInput(kart, throttle, steer, drift)`, `Event` (BindableEvent). Раунды спавнят сами: `KartConfig.AutoSpawnOnJoin = false`.

## События для VFX/звука (`src/shared/Fx`, вызываются кодом)
`Fx.DriftSparks(kart, level)`, `Fx.Boost(kart, seconds)`, `Fx.Land(kart, impact)`, `Fx.WallHit(pos, normal, impact)`, `Fx.KartBump(pos, impact)`, `Fx.BalloonPop(balloonPart, colour)`, `Fx.DartFly(projectile)`, `Fx.DartHit(pos)`, `Fx.RocketFly(projectile)`, `Fx.RocketExplode(pos)`, `Fx.BananaDrop(banana)`, `Fx.BananaSpin(kart)`, `Fx.ItemBoxBreak(pos)`, `Fx.KartEliminated(kart)`, `Fx.Victory(kart)`, `Fx.StartCountdown(n)`.
Пока VFX-агент не сделал модуль, кодеры вызывают заглушки (пустые функции в `src/shared/Fx`, создаёт coder-kart).

## Сеть (Zap, net.zap) — 05.11
| Событие | Направление | Тип | Шлёт → слушает |
|---|---|---|---|
| PlayerDataSync | S→C | Reliable | PlayerData → PlayerState |
| KartState | C→S | Reliable | KartClient → KartService |
| KartFx | C→S | Unreliable | KartClient → KartService |
| KartFell | C→S | Reliable | KartClient → KartService |
| KartFxOut | S→C (все, кроме владельца) | Unreliable | KartService → KartClient |
| KartCommand | S→C | Reliable | KartService → KartClient |
| UseItem | C→S | Reliable | ItemClient → ItemService |
| ItemRoll | S→C | Reliable | ItemService → ItemClient |
| Knock | S→C | Reliable | ItemService (Motion.SendKnock) → ItemClient |
| Hit | S→все | Reliable (out = KO) | RoundService/Health → ItemClient |
| Feed | S→все | Reliable | Health, Growth, ItemService, RoundService → ItemClient |
| RoundState | S→все | Reliable | RoundService → ItemClient |
| RespawnRequest | C→S | Reliable | KartDeath → Health |
| RevengeTest | C→S | Reliable | KartDeath → Monetization (только Studio) |
| SetDeck / SetCar | C→S | Reliable | DevMenu → ItemService / KartBoot (Studio) |
| Equip | C→S | Reliable | KartInventory → PlayerData (kind Kart/Skill/KillFx, id, slot 1..8?) |
| FxRelay | S→все | Reliable | Shared/Fx |
| FxRelayFast | S→все | Unreliable | Shared/Fx (только мелкие аргументы: unknown-поля, >998 байт молча пропадут) |
Новое событие — только через net.zap + перегенерация.

## Studio: кто держит Play
Один Studio на всех. Перед Play или серией правок в Edit: проверить `docs/.studio_lock`; если пусто — записать туда `роль HH:MM до HH:MM (что)`, по окончании стереть. Lock старше своего «до» на 15+ мин считается протухшим: можно взять, написав об этом в отчёте. Play держать коротко и всегда останавливать. Builder правит Edit только без Play.

## Сохранение
Карту и модели Studio хранит только в плейсе: lead напоминает Даниилу сохранить (Ctrl+S). Агент в конце задачи сохраняет плейс, если инструмент позволяет.

## v2 (03.11) — GDD-v2.md. Там, где этот раздел расходится с разделами выше, он главнее
### Зоны
- coder-kart: управление, автодрифт, профили машин, SetScale, перки движения.
- coder-combat: HP, возрождение, матч 5:00, очки, монеты, рост лидера, логика 7 карточек, коробки, боты, перки боя.
- vfx: эффекты и звуки 7 карточек, монет, роста, выбивания.
- ui: HUD v2, dev-меню выбора машины и колоды, подиум.
### Атрибуты карта (новые)
`Car`, `HP`, `MaxHP`, `Mass`, `Perk`, `Coins` (на борту), `Streak`, `GrowthLevel` (0–3, 3 = Босс), `Bounty`, `Kills`, `Card` (в руке: ""/имя карточки), `CardRolling`, `Dead`, `RespawnAt`, `Invulnerable`. Атрибуты шариков (`Balloons`) больше не используются.
### Атрибуты workspace
`MatchPhase` (Intro/Countdown/Play/Podium), `MatchEndsAt`, `RichestKart`, `BossKart`.
### Имена карточек (id)
`MachineGun`, `Harpoon`, `TrampolineMine`, `BowlingBall`, `SkyHammer`, `EnergyWave`, `MeteorRain`. Числа живут в `src/shared/CardConfig` (владелец — coder-combat): Name, Rarity, Description для UI.
### Fx v2 (вызывает coder-combat на сервере, Fx сам передаёт всем клиентам)
- (vfx-integrator 04.11) Для карт с шаблонами `Assets.Vfx.V5.<Card>` базовые `CardCast`/`CardHit` в Fx.luau визуала не дают (только звук и статус): весь вид карты — в её FxCards-модуле. Runtime-папка эффектов одна: `FxTemplate.runtimeFolder()` (Play: `workspace.FxRuntime` с атрибутом `FxLive`; Edit-превью: `workspace._VfxPreviewRuntime`). FxCards грузятся по имени, `Harpoon`/`EnergyWave` не грузятся.
- Общие: `Fx.CardCast(kart, cardId)`, `Fx.CardHit(cardId, pos, victimKart)`, `Fx.Damage(kart, amount)`, `Fx.KartExplode(kart)`, `Fx.Respawn(kart)`, `Fx.CoinsDrop(pos, amount)`, `Fx.CoinPickup(kart, amount)`, `Fx.GrowthUp(kart, level)`, `Fx.BossKilled(pos)`, `Fx.Podium(karts)`.
- По карточкам:
  - `Fx.MachineGunShot(kart, from, dir)`
  - `Fx.HarpoonFly(projectile)`, `Fx.HarpoonPull(kart, target, seconds)`
  - `Fx.TrampolineMine(mine)`, `Fx.TrampolineLaunch(kart)`
  - `Fx.BowlingRoll(ball)`, `Fx.BowlingStrike(pos)`
  - `Fx.SkyHammerWarn(pos, radius, seconds)`, `Fx.SkyHammerSlam(pos, radius)`
  - `Fx.EnergyWaveCharge(kart, seconds)`, `Fx.EnergyWaveBeam(from, to, width, seconds)`
  - `Fx.MeteorWarn(pos, seconds)`, `Fx.MeteorImpact(pos)`, `Fx.MeteorRainStart(kart, seconds)`
- Снаряды лежат в `workspace.Projectiles`, атрибуты `Card`, `Owner`, `Target`. Модель снаряда (визуал) делает vfx: шаблоны `ReplicatedStorage.Assets.Cards.<cardId>`. Если шаблона ещё нет, coder-combat ставит заглушку-деталь.
- Доп. Fx: `Fx.HitConfirm(attacker, victim, amount)`. Вызывает coder-combat рядом с `Fx.Damage`; «ПОПАЛ!» и пинг видит только стрелок. `Fx.SkidMarks(kart, on)` вызывает KartVisual. Частицы карточек лежат в `Assets.Vfx.Cards`, модели в `Assets.Cards` (включая `Coin` и `Pin`).
### Ввод
Выстрел приходит от KartInput (API опишет coder-kart). ItemClient шлёт `UseItem("Forward")`.

## v3 (03.11, coder-kart) — езда под аренный шутер. Главнее разделов выше
- **Буста нет вообще.** `KartService.Boost(kart, sec)` и `KartController:Boost` оставлены как пустые функции (старые вызовы не ломаются). `KartService.PerkTrigger(...)` всегда `false`. Атрибут `Boosting` всегда `false`. Событие `Boost` контроллер больше не шлёт, `Fx.Boost` не вызывается. Команда `KartCommand "Boost"` клиентом игнорируется.
- **Авто-дрифт остаётся** (Daniil 23:44): `Drifting`, `DriftLevel` 0–3, `Fx.DriftSparks(kart, level)`, `Fx.SkidMarks(kart, on)` как раньше. После дрифта мини-турбо НЕТ, уровни искр — только вид и звук.
- Перки `BoostOnKO`/`BoostOnBox` — `Disabled = true` (только данные). `QuickRespawn` = только `RespawnFaster = 1.0` с. `SpinDrift` = дрифт круче (×1.2, +8°), без турбо.
- События контроллера: `Land(impact)` (только реальные падения), `WallHit(pos, normal, impact)`, `Bump(pos, impact)`, `State(drifting, level, false)`, `Fell`. `Hop`/`Trick`/`Boost` не шлются.
- Стены: шасси Elasticity 0 (вес 100) — отскока нет; удар гасит только скорость в стену, вращение от удара обнуляется, курс не меняется. Карт-карт: лёгкий толчок по массе (`BumpPushExtra 0.25`, потолок 55).
- Рампы: машина не взлетает на гребнях (подъём <45 studs/s гасится, к земле тянет). Подброс боем быстрее 45 вверх (`CombatMotion.Launch`) не трогается.
- Размер: `VisualLength 6.5`, шасси 3.9×1.2×6.0, `VisualHover 0.86`. Скорости 44–54, HP машин 80–150 (`KartConfig.Cars`).
- Новый файл `src/shared/KartControllerDrift.luau` (методы дрифта, подмешиваются в KartController).


## v3 (03.11 23:50)
- Card ids: MachineGun, FrostCannon, TrampolineMine (display "Fire Mine"), BowlingBall, SkyHammer, EnergyWave, MeteorRain. Harpoon removed.
- Kart status attributes: Burning (until time), FrozenUntil (time). Owner: combat; KartService respects FrozenUntil (no throttle/steer).
- No boosts: StartBoost / mini-turbo / Boost perks removed. Auto-drift stays (visual + handling only).
- **`FrozenUntil`** (атрибут карта, число = `workspace:GetServerTimeNow()`; ставит coder-combat, FrostCannon): пока now < FrozenUntil, газ и руль игнорируются, дрифт обрывается, карт тормозит до 0 за ~0.3 с (`KartConfig.IcedBrakeMul`). Работает и у игроков (клиент), и у ботов (сервер). Снимать не нужно — просто истекает.
- HP машин 80–150 (лёгкие < тяжёлые): Scooter 80, Chair 85, GoKart 100, UFO 100, Police 115, Taxi 120, Garbage 145, Tank 150.

## v4 (04.11, coder-combat). Главнее разделов выше
- Card ids без изменений: MachineGun, FrostCannon, TrampolineMine (display "Fire Mine"), BowlingBall, SkyHammer, EnergyWave, MeteorRain. Колода 6+1 как в v3. Flamethrower и эвент метеоров отменены Daniil 13:21.
- **SkyHammer — самонаводящийся.** Цель: ближайший враг в конусе 60° на дальности ≤70, иначе ближайший в передней полуплоскости на дальности ≤120. Если цели нет, удар в 25 впереди. Числа в `CardConfig.Cards.SkyHammer`: TrackTime, LockTime, WarnTime, ConeDeg, Range, FallbackDeg, FallbackRange.
  - `Fx.SkyHammerWarn(pos, radius, seconds, target?, track?)`. Есть `target` — зона на клиенте следует за его Chassis (по полу) `track` с. Без `target` — фиксированная точка, как раньше.
  - `Fx.SkyHammerLock(target, pos)` — **новое**. Шлётся через `track` с: зона замирает в `pos`, по этой же точке через LockTime бьёт `SkyHammerSlam(pos, radius)`.
  - `FxTemplate.play(..., opts.follow)` — **новое**, необязательное: `() -> Vector3?` мировое смещение каждый кадр, nil = держать последнее.
  - `ItemService.Cards[id]` — модули карт. `Cards.SkyHammer.Pick(kart, chassis, karts) -> Model?`.
- **MeteorRain**: кастер исключён из урона, поджога и прицела (сравнение и по модели, и по Name). Метеор не падает ближе `Radius + CasterGap` к кастеру сейчас и через WarnTime.
- Dev: `ServerStorage.CombatDev:Invoke("hammer", shooter, victim, "1"?)` → `pick/used/loss`.

## v4 (04.11, coder-kart). Главнее разделов выше
- **Все машины одинаковые по ходовым** (Daniil 14:59): `KartConfig.BaseCar = { MaxSpeed 37, Accel0to95 1.0, Handling 4, MaxHP 100, Mass 2, Size 1 }`. `KartConfig.Cars[name]` по-прежнему содержит эти поля (скопированы из BaseCar), а также Path / Class / Perk. Машины различаются только видом.
- **Перки выключены:** `KartConfig.PerksEnabled = false`. Атрибут карта `Perk` = "", поэтому все проверки перков по атрибуту не срабатывают. `Profile().PerkData = {}`, `Hover = false`. Поле `Perk` в `Cars` осталось как данные.
- **Размер ×1.5:** `ChassisSize 5.85×1.8×9.0`, `VisualLength 9.75`, `VisualHover 1.29`, `CornerInset (2.475, 0, 3.525)`, `SuspRest 2.4`. Высота спавна по-прежнему `ChassisSize.Y/2 + VisualHover` (Health.lua читает её из конфига, ничего менять не нужно). Хитбокс = Chassis.
- **Без разворота на месте:** `TurnInPlace = 0`, поворот растёт с 0 до полного к `TurnFullAtSpeed = 14`. Касается и ботов (`SetBotInput`): стоя бот не повернёт.
- Камера: Dist 22.5, Height 12, Focus 3.3, LookAhead 30, FOV 70–75.

## v5 (04.11, coder-combat). Главнее разделов выше
- **Card ids (9):** MachineGun, FrostCannon, TrampolineMine (display "Fire Mine"), BowlingBall, **Turret**, SkyHammer, **HomingRockets** (display "Rocket Salvo"), **BlackHole**, MeteorRain. **EnergyWave убрана** (Daniil 04.11 14:41): серверный модуль в `_trash_combat_v1/EnergyWave.luau`; `FxCards/EnergyWave.luau` и шаблоны `V5.EnergyWave` оставлены, но не вызываются. Числа — `CardConfig.Cards.<id>`. В v5 у HomingRockets/BlackHole `ConeDeg` — ПОЛНЫЙ угол (в коде делится на 2).
- `CardConfig.Muzzle(chassis, extra?) -> (pos, flatFwd)` — **новое**: дуло карта = передний край шасси по его реальному Size (карты масштабируются). Им пользуются серверные пули и клиентские трассеры.
- **Снаряды** (`workspace.Projectiles`, атрибуты Card/Owner): `HomingRockets` ×6 (детали, шаблон `Assets.Cards.HomingRockets` или Neon-заглушка), `BlackHole` (шар, шаблон `Assets.Cards.BlackHole` или заглушка), `FrostCannon` (невидимый шар-носитель), `Turret` (стоит на месте, атрибут HP; шаблон `Assets.Cards.Turret` с дочерней `Head`, или заглушка), `TrampolineMine` ×3.
- **Fx v5** (сервер вызывает, Fx передаёт клиентам; в Fx.luau стоят МИНИМАЛЬНЫЕ заглушки, vfx заменяет через `FxCards/<Name>` теми же именами):
  - `RocketLaunch(kart, rockets: {BasePart})` — один раз на залп; `RocketExplode(pos)` — на каждую ракету (касание карта/стены, конец жизни).
  - `BlackHoleSpawn(kart, orb: BasePart)` — клиент сам следит за деталью `orb` (отдельного BlackHoleMove нет); `BlackHoleExplode(pos, radius)`.
  - `FrostCharge(kart, seconds)` — 0.25 с зарядки перед выстрелом (атрибут карта `Charging` = true на это время).
  - `FrostShot(kart, from, dir, orb?)` — **4-й аргумент новый**: серверная деталь шара; Orb из FxCards/FrostCannon едет на ней (медленный самонаводящийся шар — виден там, где он реально есть).
  - `MachineGunShot(kart?, from, dir, speed?)` — **4-й аргумент новый**: скорость пули. Если `kart` есть, клиент берёт `from` = `CardConfig.Muzzle` своего локального шасси, а вспышка дула едет вместе с картом. Для турели `kart = nil`, `from` = дуло турели.
  - `TurretSpawn(turret: BasePart)`, `TurretDestroyed(pos)`.
  - `CardHit(cardId, …)` получает и новые id (цвета в `CARD_COL`).
- `Projectiles.Blast(pos, radius, owner, amount, card, direct?) -> {Model}` — урон по площади всем, кроме owner. `Projectiles.ShootMines(a, b, radius, shooter?)` — 4-й аргумент: свою турель стрелок не задевает. В `Projectiles.Mines` лежат и турели (`Kind == "Turret"`, `Pop(true)` = −HitDamage HP).
- **Мины (Daniil 14:59):** 3 штуки веером позади, без таймера; срабатывают только под ВРАГОМ (радиус мины по модели + полуширина шасси), владелец не срабатывает и не получает урон. Живут 35 с, потом тихо исчезают.
- Dev: `ServerStorage.CombatDev:Invoke("v5", shooter, card, "victim:ahead:side", ...)` → потери HP (остальные карты на время теста заморожены и неуязвимы).

## v6 (04.11, coder-combat). Главнее разделов выше
**Монеты (Daniil 15:58): в матче только фиксированная награда за выбивание.**
- Атрибут карта `MatchCoins` — монеты, заработанные за этот матч. Убийца получает `ItemConfig.Coins.PerKO` (25); боты тоже, но в leaderstats идут только игроки. Сбрасывается в 0 при входе в матч. В конце матча `Coins.Payout()` переносит `MatchCoins` игроков в `leaderstats.Coins`. Значение подиума `Top[i].Coins` = MatchCoins.
- `LastKOReward` на убийце — всегда PerKO (HUD «+25»).
- **Удалено:** атрибут `Coins` на карте (монеты на борту), `workspace.CoinPiles`, `workspace.RichestKart`, атрибут `Bounty`, `Growth.Levels[].Bounty`, выпадение/кража/потеря монет (мина), перк `CoinMagnet` (у GarbageTruck нет перка), `Bot.RichWeight`/`CoinDetour`, `Targets.PickCoins`. API `RoundService.Coins`: `Get, Reset, Add, RewardKO, Payout, EnsureLeaderstats` (Drop/Take/Steal/DropFrom/UpdateRichest/Clear/Start удалены).
- Fx `CoinsDrop` / `CoinPickup` код больше не вызывает (реализации в Fx.luau остались). Золотой столб «самого богатого» в Fx.luau тоже остался, но не включится: RichestKart больше не ставится.

**Король (Daniil 16:04): у лидера только статус.**
- Игроку показываем **KING**, в коде остаются id `Boss` / `BossKart` / `GrowthLevel` / `BossLevel` / `Fx.BossKilled` / `Fx.GrowthUp`. Тексты: плашка «KING: name» / «YOU ARE THE KING!», бейдж «KING», пилюля уровня «KING», лента «NEW KING: name», Fx «KING!» / «KING DOWN!».
- `Growth.Levels`: Scale 1.0 и HP 1.0 на всех уровнях (без роста и бонуса HP), `Growth.RamEnabled = false` (тарана Короля нет). Корона/аура (Fx.GrowthUp) остаются. Боты по-прежнему охотятся на Короля в первую очередь (BossWeight).

**Правило «70% попаданий = убийство» (Daniil 16:01).** Все машины 100 HP (`CardConfig.KillHP`).
| Карта | Урон | Убийство |
|---|---|---|
| MachineGun | 17 × 8 пуль | 6 из 8 |
| HomingRockets | 26 × 6 ракет | 4 из 6 |
| Turret | 10 × 32 выстрела за 8 с | 10 из 32 |
| TrampolineMine (Fire Mine) | 100 (+ поджог 20 как вид) | 1 мина |
| MeteorRain | 100 за метеор (+ поджог от пятна) | 1 метеор |
| BowlingBall / SkyHammer / BlackHole | 110 / 150 / 999 | 1 попадание |
| FrostCannon | 0, заморозка 1.5 с | таран замороженного |
- **Таран замороженного:** любой живой незамороженный карт, коснувшийся замороженного (`FrozenUntil` > now; зазор = размеры шасси × 0.35 + `RamReach` 2.5) со скоростью сближения ≥ `RamMinSpeed` 6, убивает его. Урон 9999, карта `"FrostCannon"` (в ленте иконка Frost), убийство засчитывается тому, кто таранил. Проверка — `Status.Start()` каждые `RamCheck` 0.05 с.
- Оглушений, замедлений и отбрасываний нет (CombatMotion.Enabled — всё false, SpinOut никто не вызывает). Есть только Freeze.
- Боты: новый режим `ram` (`Targets.PickFrozen`) — едут в замороженного врага впереди, ближе `Bot.FrozenRamRange` 60, если успевают до оттаивания.
- `Projectiles.Prepare` теперь снимает Anchored и с корня снаряда: шаблоны vfx бывают заякорены, и тогда SetNetworkOwner падал (ракеты и Black Hole не стреляли).

## v7 (04.11, coder-combat). Главнее разделов выше
- **Хитбокс = коробка шасси.** `Projectiles.HitKart` и `Projectiles.Blast` меряют расстояние до коробки `Chassis` (реальный Size, OBB), а не до сферы 1.5 вокруг центра. `HitRadius` в CardConfig теперь — studs от поверхности коробки (MG 1.8, Frost 2.0, Bowling 2.6, Rockets 1.2, BlackHole 2.2). Новые помощники: `Projectiles.BoxDist(chassis, p)`, `FlatBoxDist(chassis, p)` (SkyHammer / MeteorRain), `SegBoxDist(a, b, chassis)`.
- **Новый shared-модуль `src/shared/CardTarget.luau`** — единое правило автоцели (сервер и клиент): `Supports(cardId)`, `Karts()`, `Pick(cardId, kart, chassis, list?) -> Model?`, `Validate(cardId, kart, chassis, claimed) -> Model?` (допуск +12° / ×1.15 дальности на задержку). Карты с автоцелью: MachineGun, HomingRockets, SkyHammer, BlackHole. Цель не бывает владельцем, мёртвой или `Invulnerable`.
- **Remote `UseItem("Forward", target?)`** — 2-й аргумент новый: Model цели из рамки клиента. Сервер не доверяет: `Validate`, иначе `Pick`. `ItemService.Use(kart, claimed?)`; `Cards[id].Fire(kart, ctx, aim?)` — 3-й аргумент новый (цель для самонаводящихся карт).
- `Cards.SkyHammer.Pick` оставлен (боты), внутри — `CardTarget.Pick("SkyHammer", …)`.
- **Клиент:** `src/client/ItemClient/TargetLock.luau` — рамка захвата (BillboardGui `PlayerGui.TargetLock` на Attachment `Terrain.TargetLockAnchor`), `TargetLock.Current() -> Model?`. Запускается из ItemClient.Start.
- **FrostCannon** без автоприцела: без выбора цели, упреждения и доворота, шар летит по носу. `ConeDeg` (8) теперь только для ботов. Полей `Lead` / `HomingDeg` у Frost больше нет.
- Скорости: BlackHole `Speed` 28 → 55, BowlingBall `Speed` 90 → 155.

## v8 (04.11, coder-combat). Главнее разделов выше
- **Card ids (12), `CardConfig.Order`:** MachineGun, FrostCannon, TrampolineMine ("Fire Mine"), BowlingBall, Turret, SkyHammer, HomingRockets ("Rocket Salvo"), **SpiritWave** (L), **RubberFist** (L), BlackHole (**display "Hollow Void"**, L), MeteorRain (M), **SwordRain** (M). Id `BlackHole` не меняется (ассеты, Fx, колоды). `Theme.CardOrder` = тот же список.
- Новые карты без автоцели (`CardTarget.Supports` = false, рамки TargetLock нет): SpiritWave и RubberFist бьют строго по текущему носу, SwordRain — по всей арене.
- **SpiritWave**: `Charging` = true на `Charge` 0.6 с, `Fx.SpiritWaveCharge(kart)`; затем `Fx.SpiritWaveBeam(kart, Range 80, Width 6)` на `Duration` 1.0 с. Линия на сервере каждые `Tick` 0.1 с строится заново от `CardConfig.Muzzle(chassis, 1) − 0.2·Size.Y` (как у визуала), т.е. луч едет с картом. Попадание = коробка шасси в `Width/2 + HitPad` (3.5) от оси. Урон = `DPS` 150 × реальное время в луче (целые HP с переносом остатка): 0.7 с = 105 = убийство. Стены луч не режут (визуал тоже не режет). Мины на линии лопаются. `Fx.CardHit("SpiritWave", pos, victim)` — один раз на жертву за луч.
- **RubberFist**: `Fx.RubberFistLaunch(kart, Range 40)`. Вылет кулака на сервере повторяет тайминг шаблона: `Inflate` 0.16 → `Shoot` 0.2 (полная длина в 0.36 с) → `Hold` 0.1 → `Back` 0.24. Пока кулак летит вперёд и держится, первая (ближайшая к бамперу) машина, чья коробка в `HitRadius` 3 от отрезка «дуло → кулак», получает `Damage` 999; `Fx.RubberFistHit(contact)` + `Fx.CardHit("RubberFist", …)`. Одна жертва за удар. Модуль `Cards.RubberFist.ReachAt(t)` — длина руки в момент t.
- **SwordRain**: `Fx.SwordRainStart(kart)`, атрибут карта `SwordRainUntil` (server time). `Duration` 6 с, ~`Rate` 2 меча/с. Цель меча — соперник, дольше всех ждавший меча (не кастер, не `Invulnerable`). Точка = позиция + скорость × время предупреждения × `Lead` 1.0 + разброс ≤ `Scatter` 1.5. `Fx.SwordPortal(pos, warn)` (pos = земля), `warn` = `WarnMin..WarnMax` 0.5–1.0 с, и `ctx.Danger` для ботов; затем `Fx.SwordStrike(pos)`: урон `Damage` 100 всем, кроме кастера, чья коробка (по плоскости) в `Radius` 4, высота −4..+12. Мины в радиусе лопаются (свою турель кастер не задевает).
- `Fx.luau`: в `CARD_COL` добавлены цвета SpiritWave / RubberFist / SwordRain (для CardHit). Hud `Icons`: иконки новых карт берутся из шаблонов vfx (`Assets.Cards.EnergyWave`, `Assets.Vfx.V5.RubberFist.Fist`, `Assets.Vfx.V5.SwordRain.Sword`), если нет `Assets.Cards.<id>`.
- Боты (`BotService.Shoot`): SpiritWave — соперник на линии луча (прогноз на Charge, полоса ≤ Width/2 + 2.5, 4..72 studs, угол < 25°); RubberFist — на линии удара (прогноз 0.26 с, полоса ≤ HitRadius + 1.5, 3..42 studs); SwordRain — если есть хоть один соперник (как MeteorRain, с учётом grace).
- DevMenu: ряд колоды — горизонтальный ScrollingFrame, плитки 128 px (12 карт).
- Dev: `CombatDev:Invoke("v5", shooter, card, "victim:ahead:side", …)` ждёт `max(2.2, Duration + Charge + 1.2)` с (Sword Rain ≈ 7.2 с).

## v9 (04.11, coder-combat). Главнее разделов выше
- **Card ids (16), `CardConfig.Order` = `Theme.CardOrder`:** MachineGun, FrostCannon, TrampolineMine, BowlingBall, Turret, **LaserRifle** (R), **SawBoomerang** (R), SkyHammer, HomingRockets, **ChainLightning** (E), **ShadowClones** (E), SpiritWave, RubberFist, BlackHole, MeteorRain, SwordRain. Числа — `CardConfig.Cards.<id>`, серверные модули — `ItemService/Cards/<id>.luau`. Визуал — `FxCards/<id>` (vfx пачка 5), сигнатуры Fx — `docs/reports/vfx_batch5.md`.
- **Автоцель (`CardTarget.Supports` = true):** добавлены `ChainLightning` (конус `ConeDeg` 60 полный, ±30°, ≤ `Range` 70) и `ShadowClones` (как SkyHammer: конус 120 полный ≤ 90, иначе ближайший в передней полуплоскости ≤ 120). Рамка TargetLock показывает их первую цель; `UseItem("Forward", target)` проверяется `Validate` как раньше.
- **LaserRifle**: `Charging` = true на `Charge` 0.3 с, `Fx.LaserCharge(kart)`; затем от `CardConfig.Muzzle(chassis, 0.4)` по ТЕКУЩЕМУ носу raycast (`Projectiles.Cast`, машины не в луче) до первой стены/рампы ≤ `Range` 600. Все соперники, чья коробка шасси в `HitRadius` 1.5 от линии, получают `Damage` 100. `Fx.LaserFire(kart, endPos, hits: {Model})`. Мины на линии лопаются. Автоцели нет.
- **SawBoomerang**: серверный невидимый носитель (Part 1×1×1, `workspace.Projectiles`, атрибуты Card/Owner) = центр диска на `Height` 1.5 над землёй; `Fx.SawThrow(kart, saw)`. Летит по носу `Speed` 70 (не медленнее стрелка + 20), отскок от стены (Normal.Y < 0.55) → `Fx.SawBounce(pos, normal)`, после 2-го отскока или через `OutTime` 1.2 с летит к стрелку `ReturnSpeed` 80 **сквозь стены**, пойман в `CatchRadius` 3 от его коробки (жизнь ≤ `Life` 5 с). Каждое касание соперника (коробка ≤ `HitRadius` 3) = `Damage` 60 + `Fx.SawHit(pos)`, одна машина не чаще `Rehit` 0.3 с. Туда + обратно = 120 = убийство.
- **ChainLightning**: мгновенно. Цель 1 = aim/`CardTarget.Pick`; затем `Jumps` 2 прыжка, каждый к ближайшему к ПРЕДЫДУЩЕЙ цели (плоско ≤ `JumpRange` 35, не в цепи, не кастер/мёртвый/Invulnerable). `Fx.ChainLightning(kart, {Model...})`; урон `Damage` 100 каждой с задержкой (i−1)·`Hop` 0.09 с (вместе с молнией). Цели нет → `Fx.ChainLightning(kart, {Vector3})` в землю на 30 впереди, без урона.
- **ShadowClones**: `Count` 3 невидимых серверных носителя (Part 1×1×1, атрибуты Card/Owner/Target) на высоте центра шасси кастера над землёй; `Fx.ShadowClonesSpawn(kart, clones)`. Веер ±`SpreadDeg` 30 на `FanTime` 0.25 с, затем доворот ≤ `TurnDeg` 240°/с к своей цели, `Speed` 55, `Life` 4 с. Цели: #1 = aim/Pick, далее ближайшие впереди; клон i → цель ((i−1) % n)+1. Цель умерла → ближайший впереди клона (≤ 90), иначе прямо. Стены: клон скользит вдоль, в лоб — исчезает. Касание любого соперника (коробка ≤ `HitRadius` 2.2) = `Damage` 100 + `Fx.ShadowCloneHit(pos)`, носитель удаляется. Неуязвимых проходит насквозь. Кастера не бьёт.
- `Fx.luau` `CARD_COL`: цвета 4 новых карт (кольцо CardCast). `Fx.CardHit` для них НЕ вызывается — у каждой свой удар.
- Hud `Icons`: SawBoomerang — иконка из `Assets.Vfx.V5.SawBoomerang.Saw`; LaserRifle / ChainLightning / ShadowClones — фигуры-заглушки (TODO vfx: модели `Assets.Cards.<id>` для иконок).
- Боты (`BotService.Shoot`): ShadowClones — на цель `CardTarget.Pick`; ChainLightning — на цель Pick в прямой видимости; LaserRifle — соперник на линии носа (прогноз на Charge, полоса ≤ HitRadius + 2, 4..160, угол < 20°, видим); SawBoomerang — соперник на линии (полоса ≤ HitRadius + 3, 4..84, видим).
- Dev: `CombatDev "v5"` ждёт `Cards[id].TestWait`, если он есть (ShadowClones 4.5 с).

## v10 (04.11, coder-combat). Главнее разделов выше
- **Card ids (20), `CardConfig.Order` = `Theme.CardOrder`:** MachineGun, FrostCannon, TrampolineMine, **Shotgun** (C), **Rocket** (C), BowlingBall, Turret, LaserRifle, SawBoomerang, **SeekerMissile** (R), **TeslaCoil** (R), SkyHammer, HomingRockets, ChainLightning, ShadowClones, SpiritWave, RubberFist, BlackHole, MeteorRain, SwordRain. Числа — `CardConfig.Cards.<id>`, модули — `ItemService/Cards/<id>.luau`, визуал — `FxCards/{Shotgun,Rocket,SeekerMissile,TeslaCoil}` (vfx пачка 6, сигнатуры — `docs/reports/vfx_batch6.md`).
- **Автоцель:** добавлен `SeekerMissile` (`CardTarget.Supports` = true, конус `ConeDeg` 70 полный ±35°, ≤ `Range` 100, как HomingRockets). Рамка TargetLock показывает его цель; `UseItem("Forward", target)` → `Validate`/`Pick`. Shotgun, Rocket, TeslaCoil — без автоцели.
- **Shotgun**: мгновенно, `Pellets` 9 лучей веером ±`SpreadDeg` 18 (+ разброс ±`Jitter` 1.5°) по ТЕКУЩЕМУ носу от `CardConfig.Muzzle(chassis)` на высоте центра шасси. Каждая дробина — луч до первой стены или первой коробки шасси соперника (≤ `HitRadius` 1.0) в пределах `Range` 30; дальше урона нет. Дробины на одной машине суммируются в ОДИН `Damage` (`Damage` 17 × n; 6 из 9 = 102 = убийство), урон приходит через `ближайшая дистанция / PelletSpeed 300` с. `Fx.ShotgunFire(kart, dirs, Range)` один раз (dirs = мировые направления дробин), `Fx.ShotgunHit(pos)` на каждую попавшую дробину (в момент урона). Мины/турели на пути дробины получают попадание.
- **Rocket**: невидимый серверный носитель (Part 1×1×2, `workspace.Projectiles`, атрибуты Card/Owner), прямо по носу `Speed` 85 (не медленнее стрелка + 20), над землёй `Height` 2.2, CFrame/AlignOrientation по курсу. Взрыв: касание коробки соперника (≤ `HitRadius` 1.4), стена (Normal.Y < 0.55), мина/турель на пути или `Life` 2.5 с. `Damage` 100 всем соперникам, чья коробка в `BlastRadius` 6 (`Projectiles.Blast`), стрелку — нет. `Fx.RocketFire(kart, rocket)`, `Fx.RocketBoom(pos, 6)`.
- **SeekerMissile**: невидимый носитель (Part 1×1×2, атрибуты Card/Owner/**Target** = имя цели). `Speed` 65, первые `HomingDelay` 0.15 с прямо, затем доворот ≤ `TurnDeg` 150°/с к точке упреждения цели (`Projectiles.Home`; цель > 70° от курса = летит прямо, резкий уворот уводит). Цель умерла/неуязвима → ближайший соперник в ±`RetargetDeg` 35 от курса ≤ 100. Высота: `Height` 2.4 над землёй, ближе `ClimbRange` 25 к цели — высота её шасси. Взрыв как у Rocket, `Life` 4 с, `Damage` 100 в `BlastRadius` 4. `Fx.SeekerLaunch(kart, missile, target?)`, `Fx.SeekerBoom(pos)`.
- **TeslaCoil**: заякоренная деталь-заглушка `TeslaCoil` (Size 3×11×3, центр = основание + 5.5, атрибуты Card/Owner/HP; FxCards прячет её локально) в `BackGap` 4 за задним краем шасси. Живёт `Life` 6 с. С `FirstZap` 0.6 с, не чаще `ZapEvery` 0.5 с: ближайший соперник, чья коробка (по плоскости) в `Radius` 30 от основания и видна лучом от шара (основание + `OrbY` 9.7); не владелец, не `Invulnerable`. `Damage` 50 за разряд (2 = убийство). `Fx.TeslaSpawn(stub)`, `Fx.TeslaZap(stub, targetKart)`, `Fx.TeslaEnd(stub)` (истекла/сломана/конец раунда); деталь удаляется через 1 с после TeslaEnd.
- **`Projectiles.Mines`: `Kind == "Turret"` теперь значит «поставленный объект с HP»** (Turret и TeslaCoil; различать по полю `Card`). Правила прежние: чужие пули/взрывы → `Pop(true)` = −`HitDamage` HP, свои выстрелы владельца не задевают (`ShootMines`, SkyHammer, MeteorRain, SwordRain). TeslaCoil: `HP` 60, `HitDamage` 15, `HitRadius` 2.5.
- `Fx.luau` `CARD_COL`: цвета 4 новых карт (кольцо CardCast). `Fx.CardHit` для них не вызывается (у каждой свой удар).
- Hud `Icons`: иконки из шаблонов vfx — Shotgun `V5.Shotgun.Shell`, Rocket `V5.Rocket.Body`, SeekerMissile `V5.Seeker.Missile`, TeslaCoil `V5.TeslaCoil.Coil`. `Theme` FALLBACK: тексты 4 карт.
- Боты (`BotService.Shoot`): Shotgun — соперник ≤ `BotRange` 22 в ±`ConeDeg` 15 и в прямой видимости; Rocket — соперник на линии (прогноз на время полёта, полоса < BlastRadius·0.6, 6..128 studs, видим); SeekerMissile — цель `CardTarget.Pick`, видима; TeslaCoil — соперник ближе `Radius`·0.8 и видим.
- Dev: `CombatDev "v5"` ждёт `TestWait` (TeslaCoil 6.6 с). Autotest `rule70` включает 4 новые карты.

## Камера и тряска (coder-kart, v5 04.11 — Daniil: «камера при попадании отдаляется», «машину трясёт»)
- **Боевые события камеру не двигают.** `KartCamera.Kick(fov)` и `KartCamera.AddTrauma(x)` оставлены для совместимости, но **ничего не делают**. FOV меняется только от скорости (`CamFovBase` 70 → `CamFovSpeed` 75), дистанция только от скорости вперёд (до `CamSpeedPullback`, на скорости выше максимума не растёт).
- Единственная встряска — `KartCamera.Jolt()`: только смещение, ≤ `CamJoltAmp` 0.15 studs, `CamJoltTime` 0.12 с, повтор перезапускает и не суммируется. Вызывает ItemClient: попадание по мне (кроме щита) и моё убийство (`data.Out`, когда атакующий — я).
- `Fx.ShakeHook` (ItemClient) — пустой. `Fx.shake(...)` и FxCards (Harpoon `fovKick` и др.) камеру не трогают. vfx: новую тряску или FOV из Fx не добавлять. Если нужна встряска, сначала согласовать с coder-kart и Daniil.
- Стоп-кадр `CameraDirector.HitStop` больше не вызывается: камера замирала, а машина уезжала, и это выглядело как отдаление.
- Лучи камеры от стен с `RespectCanCollide = true`: VFX-детали без коллизии (сферы взрывов, щиты, снаряды) камеру не притягивают. От препятствия камера отъезжает плавно.
- Подвеска: на шасси есть `VectorForce "KartLift"`. Пока машина на земле, он гасит гравитацию движка, а гравитацию учитывает сам KartController. Создаёт его тот, кто симулирует машину. Чужим коду и ассетам `KartLift` не трогать и в шасси свою силу/массу не добавлять: изменится высота посадки.

## v12 (04.11, coder-combat). Главнее разделов выше
- **Card ids (24, все из «Скиллы v6»), `CardConfig.Order` = `Theme.CardOrder`:** MachineGun, FrostCannon, TrampolineMine, Shotgun, Rocket, **BarrelBomb** (C), **SpikeTrap** (C), **Firework** (C, display "Firework Show"), BowlingBall, Turret, LaserRifle, SawBoomerang, SeekerMissile, TeslaCoil, SkyHammer, HomingRockets, ChainLightning, ShadowClones, **LightningStorm** (E), SpiritWave, RubberFist, BlackHole, MeteorRain, SwordRain. Числа — `CardConfig.Cards.<id>`, модули — `ItemService/Cards/<id>.luau`, визуал — `FxCards/{BarrelBomb,SpikeTrap,Firework,LightningStorm}` (шаблоны `V5.BarrelBomb/SpikeTrap/Firework/Storm`, сигнатуры — `docs/reports/vfx_batch7.md`). Автоцели у 4 новых карт нет (`CardTarget.Supports` = false).
- **BarrelBomb**: заякоренная деталь-заглушка (цилиндр Ø 3.2 × 4.2, атрибуты Card/Owner; FxCards прячет её локально) в `BackGap` 4.5 за задним краем шасси (центр ≈ 9 от центра машины). Живёт `Life` 30 с, потом тихо исчезает. Взрыв: коробка шасси СОПЕРНИКА (не владелец, не `Invulnerable`) по плоскости ≤ `Radius` 1.6 + `TriggerPad` 0.6, или `Pop(true)` (чужой выстрел через `ShootMines`, чужой взрыв через `BlastMines`; через `ChainDelay` 0.12 с). `Fx.BarrelBoom(центр, BlastRadius 10)` + `Projectiles.Blast(центр, 10, владелец, Damage 100, "BarrelBomb", тронувший)`; владельца не бьёт, убийство — владельца. Заглушка удаляется через `EndDelay` 1 с после взрыва. `Fx.BarrelSpawn(stub)`.
- **SpikeTrap**: плоская заглушка `Size` 8×0.4×8 (атрибуты Card/Owner, повёрнута по курсу), ближний край в `BackGap` 1.5 за задним краем шасси. Живёт `Life` 30 с. Первый соперник (не владелец, не `Invulnerable`), чья коробка шасси заходит в квадрат на `TriggerPad` 0.3, получает `Damage` 100; `Fx.SpikeHit(stub, позиция жертвы)`. Одно срабатывание, без замедления. Чужой выстрел/взрыв ломает ловушку (`Pop(true)`). Заглушка живёт `EndDelay` 1 с после удара/поломки (шипы уходят в пол). `Fx.SpikeSpawn(stub)`.
- BarrelBomb и SpikeTrap лежат в `Projectiles.Mines` с `Kind == "Turret"` (= «поставленный объект, свои выстрелы владельца не задевают»), различать по `Card`. Лимит — `MaxActive` 24 каждой карты на карте (все владельцы, старый уходит первым), как у мин; `Projectiles.CapPlaced(card, max)` — **новое**.
- **`Projectiles.BlastMines(pos, radius, owner?)` — новое.** Взрыв по площади задевает поставленные объекты в радиусе (+ их `HitRadius`): мины лопаются, бочки взрываются (цепочка), Turret/Tesla теряют `HitDamage`. Свои объекты `Kind == "Turret"` владельца пропускаются (сравнение по модели и по Name). Объект, который этот же снаряд только что сбил на пути (`ShootMines`, < 0.05 с), второй раз не бьётся. **`Projectiles.Blast` теперь сам вызывает `BlastMines`** (Rocket, SeekerMissile, HomingRockets, BlackHole, BarrelBomb). Также вызывают Firework и LightningStorm.
- **Firework**: `Fx.FireworkStart(kart, shells)` — `Shells` 8 точек: по одной на `SkyY` 30 над каждой целью, остальные вокруг кастера. Цели — `CountMin..CountMax` 4–6 случайных соперников по всей арене (не кастер, не `Invulnerable`; меньше соперников — все). Через `StartDelay` 1.0 с, с шагом `Stagger` 0.15 с, на каждую цель: точка = позиция + скорость × `Fall` 0.6 × `Lead` 1.0, `Fx.FireworkStrike(точка на земле, Fall)` + `ctx.Danger`; через `Fall` урон `Damage` 100 всем соперникам, чья коробка по плоскости ≤ `Radius` 4 (высота −4..+12) + `BlastMines`.
- **LightningStorm**: `Fx.StormStart(kart, Duration 6)`, атрибут карта `StormUntil` (server time). Через 0.3 с и до `Duration − Warn`, ~`Rate` 1.5 удара/с: соперник, дольше всех ждавший удара (не кастер, не `Invulnerable`); точка = позиция + скорость × `Warn` 0.6 × `Lead` 0.7. `Fx.StormWarn(p, Warn)` + `ctx.Danger`, через `Warn` `Fx.StormStrike(p)` и `Damage` 100 всем соперникам в `Radius` 4 (по плоскости, высота −4..+12) + `BlastMines`. ≈ 8 ударов за шторм.
- `Fx.luau` `CARD_COL`: BarrelBomb ff3a20, SpikeTrap c8ccd4, Firework ff46b9, LightningStorm 8fdcff (кольцо CardCast; при наличии V5-шаблона его не рисуется). `Fx.CardHit` эти карты сами не шлют (Health.Damage шлёт как для всех, для V5 — только звук).
- Hud `Icons`: BarrelBomb `V5.BarrelBomb.Barrel`, SpikeTrap `V5.SpikeTrap.Trap`, Firework `V5.Firework.Rocket`; LightningStorm — фигура-заглушка Wedge (TODO vfx: модель для иконки). `Theme` FALLBACK: тексты 4 карт.
- Боты (`BotService.Shoot`): BarrelBomb / SpikeTrap — как Fire Mine (соперник догоняет сзади ближе `MineChaseRange`, или держит дольше `MineHoldMax`); Firework / LightningStorm — как SwordRain (есть хоть один соперник, с учётом grace). Lightning Storm — Epic, ботам выдаётся.
- Dev: `CombatDev "v5"` теперь паркует стрелка на месте (ResetTo + нулевая скорость) до расстановки жертв: замороженный бот катился, и жертвы «сзади» оказывались далеко от бочки/ловушки. `TestWait`: Firework 3.0, LightningStorm 7.2. Autotest `rule70` включает 4 новые карты.

## v13 (04.11, lead) — мгновенный выстрел
- Клиент стрелка рисует свой выстрел сам (src/client/ItemClient/ShotPredict.luau); серверный дубль события для своей машины поглощается фильтром Fx.RelayFilter. Урон — только сервер.
- Правило для vfx/FxCards: эффект на снаряде заканчивается, когда носитель удалён; НЕ предполагать, что носитель лежит в workspace.Projectiles (локальные «призраки» — в FxRuntime).
- ~~Известная проблема: из-за StreamingEnabled серверный носитель может прийти в Fx-событие как nil.~~ **Решено (vfx-integrator 04.11, docs/reports/vfx_streaming_fix.md):** `workspace.Projectiles` теперь Model с `ModelStreamingMode = Persistent` (не Folder). Новый модуль `Shared.FxStream`: сервер даёт каждому аргументу-носителю из Projectiles атрибут `FxId` и тег `FxCarrier` и шлёт meta (снимок CFrame/Size/скорости/Card/Owner). Клиент при nil ждёт носитель по id ≤ 0.5 с, иначе рисует эффект на призраке `FxGhost*` в FxRuntime (Ghost=true, FxId). Удаление носителя → `"__gone"`. Внутренний формат FxRelay: `(name, meta, ...)`. Слать в FxRelay в обход Fx нельзя. Правила для coder-combat: носитель класть в `P.Folder` (прямым ребёнком) до вызова `ctx.fx`. Атрибуты `FxId` и тег `FxCarrier` не трогать. FxCards по-прежнему заканчивают эффект по `carrier.Parent == nil` (так же заканчивается и призрак).


## v14 (05.11) Стек и данные игрока
- Стек как в roblox-starter: Wally (wally.toml/lock — источник версий, новые пакеты только через wally), `ReplicatedStorage.Packages` (React, ReactRoblox, Flipper, Signal, Trove, Promise), `ServerScriptService.ServerPackages` (ProfileStore). Дальше: Zap (net.zap — единственный источник сети), React-Lua для UI.
- Данные игрока: единственный владелец `ServerScriptService.Server.PlayerData` (ProfileStore, session lock, mock в Studio без API). API: Get / Mutate / AddCoins / AddStats / WaitForProfile / Profile / OnLoaded. Шаблон: Coins, Vip, OwnedKarts {[id]=true}, EquippedKart, OwnedKillFx {[id]=true}, PurchaseHistory, Stats {Kills, Matches}. Никто не пишет в leaderstats.Coins напрямую.
- Монетизация: идемпотентность через Data.PurchaseHistory, PurchaseGranted только после сохранения в профиль. DataStore PurchaseHistory_v1 убран.
- Атрибуты игрока: `Vip` (bool, из профиля), `SelectedCar` ставится и из `EquippedKart`.
- UI-тема: `ReplicatedStorage.Shared.UiTheme` — единый источник цветов/градиентов/анимаций (палитра видео магазина).

## v15 (06.11) Инвентарь
- Профиль: + OwnedCards, Deck, EquippedKillFx. Стартовые всегда во владении: DefaultCar, DefaultDeck (4 карты), KillFx ClassicBoom.
- PlayerDataSync: + ownedCards, deck, equippedKillFx (owned* включают стартовые).
- Атрибуты игрока SelectedCar / Deck / KillFx ставит PlayerData (загрузка + Equip); Deck пишется и на текущий карт (колода матча меняется сразу).
- KartService.SetCar — смена облика на респавне; атрибут карта `Car` может меняться в раунде, клиенты пересобирают KartVisual.
- Конфиги: Shared.KillFxConfig, KartConfig.Cars[*].Rarity. Studio-хук выдачи: ServerStorage.DevPlayerData:Invoke(player, {...}).

## v16 (07.11) Bucks и аватары ботов
- Валюта BUCKS: профиль Data.Bucks (миграция Coins→Bucks при загрузке), leaderstats.Bucks, PlayerData.AddBucks (AddCoins — алиас). Окно BucksShop, BucksShopConfig. Не переименованы пока: Zap-поле `coins` в PlayerDataSync, MatchCoins, ItemConfig.Coins, ShopCoins (Robux-наборы).
- В бою денег в HUD нет; начисление матча показывается на подиуме («+N BUCKS»).
- Лобби-слой HUD — только при атрибуте игрока InLobby=true / LobbyPreview / фаза Lobby без своего карта.
- Боты: BotService/Persona — ник + HumanoidDescription; голова в ReplicatedStorage.BotFaces.<id>, атрибут карта BotFace; клиент рисует ViewportFrame.

## v17 (07.11) Флоу матча (docs/reports/flow_0711.md — полный список)
- Фазы: Lobby → Intro → Countdown → Play → Podium → Lobby. Zap: JoinMatch, LeaveQueue, VoteMap; RoundState включает Lobby и голоса.
- Атрибуты игрока: InLobby, Queued, VotedMap. ReplicatedStorage.MapVote, ReplicatedStorage.Leaderboards (Shared.LeaderboardData — клиентское чтение).
- Карты: ServerStorage.Maps.<Id> → workspace.Arena (Arena.MapId). Серверный код берёт теги только из workspace.
- Builder-имена: workspace.LobbyIsland {Spawns, Boards, Bounds, FallY}; workspace.PodiumStage {Step1..3, Focus, Winners}.
- Stats: Kills, Matches (= Played), Wins, BucksSpent; PlayerData.AddBucksSpent вызывать при каждой трате баксов.

## v18 (07.11) Магазин: сервер
- Сеть: BuyCase, CaseResult, ClaimDaily, DailyState, SaveSettings, SettingsSync, ShopTest (Studio).
- Профиль: + DailyRewards {Day, LastDay}, Settings {MusicVolume, SfxVolume, CameraShake, EffectsQuality, Language}.
- Сервер: ShopService — единственный, кто роллит кейсы и выдаёт награды магазина; ProcessReceipt по-прежнему только Monetization.
- Клиент: CaseOpening.Play(result) → Promise — API кат-сцены (vfx); ShopClient — единственная точка запросов магазина.
- ProductConfig.ShopBucks (было ShopCoins, алиас оставлен). VIP: атрибут игрока Vip, ×1.5 баксов за матч.


## v19 (07.11) Вход в матч и свет карт
1. Фаза Play: PLAY (JoinMatch) = сразу в матч вместо бота (MidJoin); вход посреди матча снова есть. Очередь — только
   если ботов нет; Intro/Countdown → вход на GO; Podium → следующий матч.
2. workspace-атрибут `MatchBots` (число заменяемых ботов); PLAY-лейбл `JOINING…` / `WAITING…`.
3. Вошедший посреди матча стартует с 0 киллов/баксов, наград как обычный участник.
4. `ServerStorage.Maps.<Id>.LightingPreset` применяется кодом при загрузке карты (MapLighting); формат атрибутов — выше.
   builder: свет карты менять только в пресете, не в Lighting place'а (тот = «исходный» снимок).
