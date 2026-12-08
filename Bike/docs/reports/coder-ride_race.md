# coder-ride race: клиент гонки, Boost в гонке, позы ботов (14.11, ночь; Studio не трогал, только файлы)

Задача lead по GDD «Режимы игры v1: FREERIDE + RACE». Daniil спал, поэтому решения мои, они перечислены ниже. В Studio ничего не проверено.

## Что сделано
**Новые файлы** (`src/client/RunClient/`):
- `Race.luau` — клиент гонки. Ui работает с ним через `RunClient.Race`, API сделан по contracts «RunClient.Race (для ui)».
  - Сигналы: QueueChanged, Started, Countdown(3,2,1,0), StateChanged, GatePassed, MissedChanged(missed, gatePos), Finished(myEntry), Results(RaceFinish), Ended. Мои дополнительные: Crashed(сек), Respawned(gate), PhaseChanged.
  - Функции: Active, Info, State, NextGate → (index, pos, total), Queue(pad), MyPad, GoToPads(pad?), Respawn, Leave. Мои дополнительные: Phase, Time, Totals, IsMissed.
  - Атрибуты игрока, которые ставит клиент: `RaceNextGate`, `RaceGateCount`, `RaceMissed`, `RaceArrow` (Vector3 ворот для стрелки), `RacePhase`.
- `RaceGates.luau` — ворота и проверка их прохождения. Источники по порядку: `RaceStart.gates {pos, dir, radius, finish}` → `Shared.RaceTrack.Gates` → теги `RaceGate`.
  - Пройдены: отрезок движения за кадр пересёк плоскость следующих ворот в пределах проёма. Ширина проёма R + GateSlack, высота от −80 до GateHeight над P.
  - MISSED: плоскость пересечена мимо проёма, либо уехал на MissMargin дальше ворот вдоль направления гонки, либо пересёк проём более поздних ворот.
  - Засчитываются только по порядку. Срезать между воротами можно.
- `RaceBody.luau` — снимает клиентский рэгдолл без нового персонажа: включает обратно суставы, возвращает коллайдеры и физ.свойства по снимку со старта, показывает велосипед, убирает летящую копию.
- `RaceBots.luau` — позы ботов (тег `RaceBot`) через BikeRider/BikeRig, как у `Others`:
  - колёса крутятся по Speed, шатун по Pedal (0 = накат);
  - велосипед и тело кренятся по Steer, руль поворачивается;
  - в воздухе райдер встаёт и делает клип трюка `Trick` (грэбы BikeLib, Uber-клипы) или стиль полёта, при приземлении приседает;
  - `Spin` поворачивает райдера с велосипедом;
  - при `Crashed` поза «лежит»;
  - LOD: до 160 studs поза каждый кадр, до 450 — 15 Гц, дальше позы нет.
  - Сглаживание CFrame (буфер ~0.1 с) включается только у anchored-корня. По контракту боты двигаются AlignPosition, и Roblox уже интерполирует их сам.

**Правки:**
- `Ride/init.luau`:
  - `Ride.Start(..., opts)`, где opts = `{noFinish, locked, hype}`;
  - `Ride.SetLocked(on)` — держит тело на решётке без события Freeze;
  - `Ride.ForceFinish()` — финиш по последним воротам.
- `Ride/Contacts.luau` — при `NoFinish` Finish карты игнорируется.
- `RideConfig.Race` — числа клиента. Если в RaceConfig есть то же число, побеждает RaceConfig (CrashTime, GateSlack, GateHeight, MissMargin, MissedAutoRespawn, RespawnUp, Countdown, FinishGlide).
- `RunClient/init.luau`, правки помечены «coder-ride race»:
  - RunStart гонки уходит в Race; run остаётся, чтобы копить банки комбо и отправить RunEnd на финише (бонус за трюки);
  - onCrashed в гонке не запускает рэгдолл/RunCrashed/Revive;
  - onFinished отправляет время от GO и путь всех отрезков;
  - RunResult в гонке не показывается;
  - R в гонке возвращает на последние ворота, после финиша — в лобби;
  - кости и трюки краха в гонке не всплывают (`+$`);
  - CharacterAdded гонку не сбрасывает;
  - Leave и PlayStart вызывают `Race.Reset`.
- `RunClient/Return.luau` — добавлен `Return.Fade`, то же затемнение для респауна.

## Поток гонки
1. RaceStart: Freeride закрывается.
2. RunStart (до 4 с; goTime в будущем = гонка): ставлю на слот (`RunStart.startCFrame`, иначе `RaceTrack.Grid[slot]`). Если земля под точкой ещё не подгрузилась, жду её. `Ride.Start(locked)`, фаза RunClient = Countdown.
3. Countdown по серверному времени, на GO — `SetLocked(false)`. Дальше велосипед стоит, пока игрок не нажмёт W (как обычно).
4. Ворота: `RaceCheckpoint.Fire({raceId, index})`.
5. На последних воротах: ForceFinish → накат FinishGlide → стоп → RunEnd(finished) → фаза Results → RaceFinish → `Results`. Если ui не взял экран итогов, через 15 с выход в лобби.

## Решения (мои, по GDD)
1. **Крах в гонке только на клиенте.**
   - Тот же рэгдолл Crash, но через `RaceConfig.CrashTime` (2.5 с, ограничено ≤ 2.5) я сам возвращаю тело (RaceBody) и ставлю на последние пройденные ворота: 6 studs за ними, на земле, лицом к следующим, скорость 0.
   - Новый персонаж не нужен: LoadCharacter занимает около 1 с и грузит аватар.
   - RunCrashed не шлю, Revive в гонке нет.
   - Если тело пропало, жду нового персонажа и ставлю на ворота.
2. **Hype после краха** — остаётся 50 % (`HypeKeepOnCrash`). После R или MISSED шкала сохраняется целиком. Как в SSX: падение стоит, но не всего.
3. **MISSED** — если игрок не вернулся к воротам за 8 с, респаун на последних воротах (`MissedAutoRespawn`, для телефона без R). На ПК R делает то же сразу. Падение на 220 studs ниже последних ворот — тоже респаун.
4. **Boost в гонке (задача 2) проверен чтением кода, менять не пришлось.**
   - E/BOOST тратит Hype: +55 studs/s², потолок ×1.3. Это работает и в BikeGround (велосипед).
   - Трюки заполняют шкалу. Uber стоит 2600–3400 очков × 0.06, то есть 156+ Hype — после приземления шкала полная.
   - На старте Uber оставляет 35 % шкалы, так что следующий идёт подряд — «огромный Hype».
   - Booster-пады и бонус CLEAN-приземления выключены глобальными флагами (`BikeBoosters`/`BikeCleanLandBoost = false`), это решение 13.11, в гонке они тоже выключены.
5. Финиш = последние ворота. Finish-объём карты в гонке игнорируется, чтобы не финишировать, пропустив ворота.
6. Если сервер сменил `Mode` с "Race" (во время Grid/Riding/Crashed), клиент выходит в лобби через Leave. После финиша смена Mode итоги не сбивает.

## Что не проверено (всё — в Studio, Daniil / тестер)
- Ни одного запуска не было: Studio занята. luau-analyze и selene на ПК не установлены. В контейнере запуск скачанных бинарников запретил классификатор, поэтому проверка была только внимательным чтением плюс баланс блоков и скобок.
- Сеть: в net.zap (на 20:30 мск) ещё нет Race-событий. Код берёт `Net.RaceStart`/… через проверку на nil и пишет warn, если события нет. Поля читаются по contracts «Race». Если имена в net.zap окажутся другими, править только в `Race.luau` (`readStart`/`begin`).
- Нужно проверить в Studio:
  - снятие рэгдолла (RaceBody): суставы, коллайдеры, не «дёргается» ли тело;
  - не мешает ли Humanoid при `ChangeState(Running)`;
  - что видят другие: их клиенты рэгдолл не увидят (Motor6D выключены только локально) — велосипед и тело просто проедут по траектории;
  - срабатывание ворот на реальной V2: P берётся по высоте схемы, вертикальный допуск от −80 до +160. Также ложный MISSED на зигзагах — тест по `rel.Z > MissMargin` ограничен боковыми 260 studs;
  - позы ботов: имена Trick и знак Spin.

## Для coder-systems / lead
- **Риск перезаписи:** в `/mnt/user-data/outputs/race/src/client/RunClient/init.luau` лежит копия coder-systems, сделанная ДО моих правок. Если её закоммитят поверх, клиент гонки отключится. Нужно перестейджить файл с диска и вносить свои правки поверх моих (они помечены «coder-ride race»). Связаться с coder-systems напрямую не получилось (агент недоступен).
- Сервер:
  - RunEnd гонки приходит с `time` от GO, `distance` = сумма отрезков, `finished = true` и combos. RunValidate должен принимать финиш гонки без краха и без «телепортов» респауна: тело переставлено клиентом на ворота, а дистанция вдоль трассы скачет.
  - RunCrashed в гонке не приходит.
  - Чтобы чужие игроки в гонке получали позу из Others, у них должен быть `RideState = "Riding"`.

## Файлы
Новые: `src/client/RunClient/Race.luau`, `RaceGates.luau`, `RaceBody.luau`, `RaceBots.luau`.
Изменены: `src/client/RunClient/init.luau`, `Return.luau`, `src/client/Ride/init.luau`, `Contacts.luau`, `src/shared/RideConfig.luau` (`Race = {…}`).
Снапшот до правок: `docs/snapshots/coder-ride-race/src`.
