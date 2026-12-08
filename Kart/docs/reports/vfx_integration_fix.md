# VFX в игре ≠ стенд: разбор и исправление (vfx-integrator, 04.11)

Вопрос Daniil (20:13): «Почему в игре скиллы и эффекты не такие же, как на стенде?»

## Главные причины (найдены и исправлены)

1. **Старые v1-вспышки поверх новых эффектов.** Сервер на каждое применение карты шлёт `Fx.CardCast(kart, card)` (ItemService), а на каждое попадание — `Fx.CardHit(card, pos, victim)` (Health.Damage, для ВСЕХ карт). FxCards перехватывали CardCast только для MeteorRain, а CardHit — только для MachineGun, FrostCannon, TrampolineMine и MeteorRain. Для остальных 16 карт срабатывала старая реализация в `Fx.luau`: цветной взрыв `Cards.Cast` (7 частиц + свет 12 studs) у машины при каждом касте и `Cards.Impact` (22 частицы + свет 18–21 studs) на жертве при каждом попадании. У BowlingBall к этому добавлялись 3 v1-кегли. На стенде этого нет: в циклах `kit.impl.CardCast/CardHit` — пустые заглушки. Поэтому в игре всё выглядело «грязнее и по-другому».
   **Исправление (`src/shared/Fx.luau`):** `hasV5(cardId)` — есть ли у карты папка шаблонов `Assets.Vfx.V5.<Card>` (алиасы SeekerMissile→Seeker, LightningStorm→Storm). Для таких карт базовый CardCast ничего не делает, базовый CardHit не рисует Impact и свет, а старые кегли не летят. Звуки попадания и «звёздочки» SkyHammer остаются. Для «Hazard», «Ram» и неизвестных id старое поведение сохранено.
   **Проверено в Play:** 21 CardCast и 22 CardHit дали 0 вложений `Cast`/`Impact` (раньше было бы ≈43 вспышки).

2. **Мусор превью в `workspace.FxRuntime`.** В Edit-плейсе лежала папка FxRuntime со 105 объектами циклов (Ring, Shock, Sword, Trap, Coil…). Она сохранялась в плейс и попадала в Play. На клиенте при этом было ДВЕ папки FxRuntime (замерено в Play: старая с 21 пустой копией и живая). `FxTemplate` писал детали в старую, а `Fx.luau` — в новую. Списки исключений лучей (`FindFirstChild("FxRuntime")` в Shotgun, LaserRifle, DevMenu) могли найти не ту папку.
   **Исправление:** одна функция `FxTemplate.runtimeFolder()` для Fx, FxTemplate и FxCards. В Play это новая папка `FxRuntime` с атрибутом `FxLive`. Старые `FxRuntime` и `_VfxPreviewRuntime` удаляются при старте (`FxTemplate.cleanStale()`, на сервере и на клиенте) и при появлении (ChildAdded). В Edit превью пишет в `_VfxPreviewRuntime`, Play её не использует. Все 8 циклов в `ServerStorage._VfxLib` (B1–B7, B4Shot) перенаправлены на `_VfxPreviewRuntime`. Старая FxRuntime удалена, циклы B6 и B7 перезапущены.
   **Проверено в Play (2 запуска):** папка FxRuntime ровно одна, `FxLive=true`. В Edit после Play FxRuntime не появляется.

3. **Модули удалённых карт.** `Harpoon.luau` и `EnergyWave.luau` больше не загружаются (список `SKIP` в загрузчике Fx.luau). Файлы оставлены на диске. Цепочка CardCast/CardHit рвалась не из-за них (каждый модуль передаёт чужие id дальше), но порядок загрузки был не определён. Теперь модули грузятся по имени, и цепочка всегда одна: `CardHit = TrampolineMine → MeteorRain → MachineGun → FrostCannon → база`, `CardCast = MeteorRain → база`.

## Подозрения, которые не подтвердились

- **PreviewScale/PreviewDuration/PreviewHeight.** Стенды B1–B7 вызывают те же функции FxCards, что и игра, а не `FxTemplate.preview`. Preview-атрибуты есть только у SkyHammer (Scale 18 = игровое `r*2` при Radius 9) и у Height-сдвигов маркеров. Масштаб и длительность шаблонов в игре и на стенде одинаковые.
- **Серверный релей.** Все события из боя дошли до клиента: CardCast, CardHit, MachineGunShot, SkyHammerWarn/Slam, RocketFire/Boom, RocketLaunch/Explode, ShotgunFire, SpiritWaveCharge/Beam, RubberFistLaunch/Hit, FrostCharge/Shot/Hit, BlackHoleSpawn/Explode, ChainLightning, SawThrow/Hit/Bounce, TrampolineMine, BowlingRoll/Strike, KartExplode, Respawn, Damage, HitConfirm, GrowthUp. Ошибок `[Fx]`/`[DevMenu]` — 0.
- **RenderStepped/Heartbeat.** FxTemplate и модули сами выбирают RenderStepped в Play и Heartbeat в Edit, всё корректно.
- **Bloom и свет.** Скрипты не меняют Lighting, кроме задуманных затемнений MeteorRain и LightningStorm.
- **StreamingEnabled.** Носители — физические детали, их движение интерполируется. Arena `Persistent`. Модули проверяют nil/Parent у аргументов (BowlingBall, Harpoon и т.д.). Атрибутов `FxPreviewFreeze`/`FxPause` в workspace нет (они заморозили бы эффекты в Play).

## Таблица «событие → обработчик в Play → совпадает со стендом»

Обработчики проверены в Play на клиенте: реальные модули грузились тем же порядком. Каждое событие принадлежит ровно одному модулю.

| Карта | События сервера | Обработчик | Как на стенде |
|---|---|---|---|
| MachineGun | MachineGunShot, CardHit("MachineGun"), CardCast | FxCards.MachineGun (CardHit в цепочке) | да (раньше: лишний Cast при касте) |
| FrostCannon | FrostCharge, FrostShot, FrostHit; аура по `FrozenUntil` | FxCards.FrostCannon | да (раньше: лишний Cast) |
| TrampolineMine | TrampolineMine, CardHit("TrampolineMine"); аура по `Burning` | FxCards.TrampolineMine | да (раньше: лишний Cast) |
| BowlingBall | BowlingRoll, BowlingStrike, CardHit | FxCards.BowlingBall; CardHit → база, теперь только звук | да (раньше: Impact + 3 старые кегли на каждой жертве) |
| SkyHammer | SkyHammerWarn(9, 0.75), SkyHammerLock, SkyHammerSlam(9), CardHit | FxCards.SkyHammer; CardHit → база: звёздочки над жертвой | да; звёздочки — статус, на стенде их нет (раньше: + Impact) |
| HomingRockets | RocketLaunch, RocketExplode, CardHit | FxCards.HomingRockets | да (раньше: Cast + Impact) |
| BlackHole | BlackHoleSpawn, BlackHoleExplode(10), CardHit | FxCards.BlackHole | да (раньше: Cast + Impact) |
| Turret | TurretSpawn, MachineGunShot, CardHit("MachineGun"), TurretDestroyed | FxCards.Turret + MachineGun | да (раньше: Cast) |
| MeteorRain | MeteorRainStart(6), MeteorWarn, MeteorImpact, CardCast, CardHit | FxCards.MeteorRain | да; дождь идёт 6 с (CardConfig), на стенде 3.4 с |
| SpiritWave | SpiritWaveCharge, SpiritWaveBeam(80, 6), CardHit | FxCards.SpiritWave | да; луч 80 studs (на стенде 56) (раньше: Cast + Impact) |
| RubberFist | RubberFistLaunch(40), RubberFistHit, CardHit | FxCards.RubberFist | да; длина 40 (на стенде 30) (раньше: Cast + Impact) |
| SwordRain | SwordRainStart, SwordPortal(0.5–1.0 с), SwordStrike, CardHit | FxCards.SwordRain | да; портал 0.5–1.0 с (на стенде 1.2) (раньше: Cast + Impact на каждом мече) |
| ShadowClones | ShadowClonesSpawn, ShadowCloneHit, CardHit | FxCards.ShadowClones | да (раньше: Cast + Impact) |
| ChainLightning | ChainLightning, CardHit | FxCards.ChainLightning | да (раньше: Cast + Impact на каждой цели) |
| LaserRifle | LaserCharge, LaserFire, CardHit | FxCards.LaserRifle | да (раньше: Cast + Impact) |
| SawBoomerang | SawThrow, SawHit, SawBounce, CardHit | FxCards.SawBoomerang | да (раньше: Cast + Impact) |
| Shotgun | ShotgunFire, ShotgunHit, CardHit | FxCards.Shotgun | да (раньше: Cast + Impact на каждой дробине) |
| Rocket | RocketFire, RocketBoom(6), CardHit | FxCards.Rocket | да (раньше: Cast + Impact) |
| SeekerMissile | SeekerLaunch, SeekerBoom, CardHit | FxCards.SeekerMissile (шаблоны V5.Seeker) | да (раньше: Cast + Impact) |
| TeslaCoil | TeslaSpawn, TeslaZap, TeslaEnd, CardHit (жертвы и «MachineGun» при обстреле катушки) | FxCards.TeslaCoil | да (раньше: Cast + Impact) |
| BarrelBomb | BarrelSpawn, BarrelBoom (только кнопки DevMenu) | FxCards.BarrelBomb | да, те же функции; механики пока нет |
| SpikeTrap | SpikeSpawn, SpikeHit (только DevMenu) | FxCards.SpikeTrap | да, механики пока нет |
| Firework | FireworkStart, FireworkShell, FireworkStrike (только DevMenu) | FxCards.Firework | да, механики пока нет |
| LightningStorm | StormStart, StormWarn, StormStrike (только DevMenu) | FxCards.LightningStorm (V5.Storm) | да, механики пока нет |
| KartExplode | KartExplode (KartEliminated не шлётся) | FxCards.KartExplode (Core/Ground/Wreck/Shock = шаблон V5.KartExplode.Explode) | да |

Отличаются данные, а не эффект: длительность и длину задаёт CardConfig, а циклы стенда взяли числа короче. Если игра должна совпадать со стендом и в этом, решает Daniil: поменять CardConfig (coder-combat) или числа в циклах (vfx).

Есть в игре, нет на стенде (так задумано, на стенде это заглушки): `Damage` (красная подсветка, цифра урона, 9 частиц), `HitConfirm` («HIT!»), звуки, тряска камеры, вспышка экрана. Машины после роста (`GrowthLevel`) крупнее, и эффекты на них масштабируются через `kartScale`. На стенде масштаб всегда 1.

## Что ещё может отличаться на глаз (кодом не исправить)

- **Качество графики.** В Studio стоит Automatic и для Edit, и для Play. В бою с 8 ботами FPS ниже, автокачество падает, а Roblox при низком уровне сокращает число частиц и свет. Для честного сравнения: Studio Settings → Rendering → Quality Level = 21 (или Graphics Quality 10 в клиенте).
- **Камера.** На стенд смотрят вблизи из свободной камеры, а в игре камера стоит за машиной, далеко и с FOV-kick. Мелкие слои читаются хуже.

## Проверка

- Play 1 (~30 с): CombatDev `fire` от игрока: MachineGun, SkyHammer, Rocket, Shotgun, SpiritWave, RubberFist, BlackHole, ChainLightning, плюс бой ботов. Записаны лог FxRelay и вложения в Terrain. Ошибок `[Fx]`, `FxCards`, `FxTemplate` — 0. Cast/Impact — 0.
- Play 2 (~15 с): кнопки DevMenu VFX 1–28 через `workspace.DevFx`. Ошибок 0, Cast/Impact 0, папка FxRuntime одна.
- Rojo: файлы на диске и `.Source` в Studio совпадают по длине (FxTemplate 11951, Fx 112895).

## Изменённые файлы

- `src/shared/FxTemplate.luau`: `runtimeFolder()` / `cleanStale()` / `PREVIEW_RUNTIME` (Play — живая FxRuntime, Edit — `_VfxPreviewRuntime`).
- `src/shared/Fx.luau`: общая runtime-папка, `hasV5` (CardCast, CardHit, кегли), `SKIP = {Harpoon, EnergyWave}`, сортировка загрузки FxCards.
- Studio (не файлы): `ServerStorage._VfxLib.B1–B7Loop, B4Shot` пишут в `_VfxPreviewRuntime`. `workspace.FxRuntime` удалена.

## Для Daniil

Перед Ctrl+S останови циклы превью, чтобы в плейс не сохранились детали в полёте: `_G.VfxLoop6Run = 0; _G.VfxLoop7Run = 0` (сейчас работают B6 и B7). Затем нажми **Ctrl+S**. Даже если не остановить, мусор теперь лежит в `_VfxPreviewRuntime` и в Play удаляется сам.
