# coder-replay — повтор заезда (Replay) v1 — 10.11

## Что сделано
Зона: `src/client/Replay/*` (init, Recorder, Format, Dummy, Cameras, Controls, Panel, Screen, Boot.client), `src/shared/ReplayConfig.luau`. Чужие файлы не тронуты.

**Запись** (RunClient.RunStarted → фаза Results/Lobby): 30 Гц, 16 частей R15 (+HRP) и доска. Формат 261 Б/кадр: якорь f32, части — смещение i16 (0.01 stud) + кватернион i16×4; доска — f32 + кватернион, флаг видимости. После краха доска = локальная `workspace.CrashBoard` (оригинал скрыт Crash'ем) — рэгдолл и полёт доски пишутся. Буфер один на клиент (5400 кадров ≈ 1.4 МБ, 3 мин); длиннее — прореживание ×2 (заезд всегда целиком). Снимок персонажа (экипировка + доска) — Clone в task.defer на старте.
**События**: Ride.Trick / Landed / Event, RunClient.BoneBroken / Stunt, и все вызовы Fx на нашем райдере (обёртка функций таблицы Fx в рантайме, Fx.luau не правился; рэгдолл-части → индекс).
**Просмотр**: манекен = снимок без суставов/скриптов/коллайдеров, всё Anchored, один `workspace:BulkMoveTo` в кадр (≈20–30 частей) с интерполяцией (Lerp) — дёшево для телефона. Fx повторяются на манекене (спрей, трюк-следы, кольца, приземления, крах, кости); при перемотке не дублируются.
**Камеры**: BEHIND (кино-сзади), HELI (сбоку/вертолёт), ORBIT (тянуть — вращать, колесо/щипок — дистанция, сама медленно крутится), FREE (WASD + ПКМ-мышь, Q/E, Shift; тач: левая половина — стик, правая — взгляд), STATIC (остаётся где камера: долететь во FREE → выбрать STATIC, панорамирует за райдером). Переключение без склейки.
**Панель** (простая, стиль HUD: navy-плашки, FredokaOne, ice-blue активное): ▶/❚❚, время, таймлайн-ползунок, 5 камер, 0.25×/0.5×/1×/2×, FOV 20–100, HIDE UI, EXIT. Клавиши: Space, ←/→ ±2 с, ↑/↓ скорость, 1–5 камеры, H. Скрытый UI — подсказка 2 с, потом чистый экран; вернуть — H / двойной тап.
**Экран на время повтора**: все прочие ScreenGui выключены, CoreGui скрыт, персонаж скрыт (LocalTransparencyModifier, в т.ч. если персонаж переродился), камера Scriptable; на выходе всё восстанавливается как было (камера, FOV, гуи, скрытая Crash'ем доска).
**Временная кнопка ▶ REPLAY** — слева внизу на экране итогов (фаза Results), `ReplayConfig.ShowOwnButton=false` после ui v4.

## API для ui (`require(Client.Replay)`)
`Open(): boolean`, `Close()`, `Available()`, сигналы `Opened`, `Closed`, `StateChanged(state)`, `Event(kind, …)` (для звука/оверлеев: Trick/Landed/Bone/Stunt/Ride/Fx), `GetState()` → `{open, playing, time, duration, speed, camera, fov, uiHidden}`, `SetPlaying/TogglePlay/Seek/SetSpeed/SetCamera/SetFov/SetUiHidden`. Open разрешён в Results и Lobby, не во время езды. Close → туда, где был игрок (экран итогов / лобби). Автозакрытие: RunClient.Returning(true), новый заезд.

## Проверка
- luau-compile: все 10 файлов ок.
- Studio, 2 Play (замок взят/снят, RideDevAutoStart вернул в nil): заезд → DevForceCrash → лобби → `DevOpenReplay` → `[Replay] recorded 24.3 s, 712 samples @30 Hz, 181 events, 181 KB`, `[Replay] ready 24.3 s…`; манекен с доской двигается (≈225 studs/с), ReplayGui включён, SnowUI выключен, камера Scriptable. Ошибок Replay — 0.
- Исправлено по ходу: dev-атрибут теперь срабатывает на любое новое значение (локальный сброс не реплицировался); скрытие нового персонажа, если тот переродился при открытом повторе.

## Не моё, но мешает (lead)
- **Сервер не шлёт RunResult**: `NetServer:1837 Invalid enumerator` из `RunManager.onRunEnd` (строка 385/426, похоже поле нового enum в RunResult после v3-правок coder-systems). Экрана итогов нет → клиент уходит в лобби по таймауту. Поэтому кнопку на итогах проверить не удалось; повтор проверен из лобби.

## Контракты (предложение lead)
- Добавить раздел «Replay (coder-replay)»: API выше; Replay оборачивает функции Fx в рантайме (vfx: функции Fx вызывать через таблицу `Fx.Name(...)`, не кэшировать в locals — иначе не запишутся); `workspace.CrashBoard` — имя локальной доски краха (Crash), используется записью.
- ui v4: кнопка REPLAY на итогах → `Replay.Open()`, затем `ReplayConfig.ShowOwnButton=false`.
- sound: можно озвучить повтор по `Replay.Event` (кинды как у Ride.Event).

## Открыто / для Daniil
- Выход из повтора — назад на экран итогов (оттуда LOBBY/AGAIN как обычно), а не сразу в лобби. Если нужно сразу в лобби — одна строка.
- Fx-частицы на 0.25× играют с обычной скоростью (ограничение ParticleEmitter); тело/камера замедляются корректно.
- init.luau 440 строк (>300) — разбить при следующем проходе.

## scale fix (10.11, small-fix): доска ×1.3 на клиентских досках
Снимок «до»: `docs/snapshots/small-fix-scale/` (Ride/Board, Replay/Dummy).
- `Ride/Board.Attach`: доска, созданная на клиенте (призрак без серверной доски, клон из Assets, заглушка), получает `ScaleTo(RideConfig.BoardModelScale)`; если `GetScale()` уже равен масштабу (доска пришла с сервера) — не трогается, двойного масштаба нет. Призрак идёт через Attach, правок в Ghost не нужно (клон персонажа несёт уже масштабированную серверную доску).
- `Board.BuildPlaceholder`: стойка строится как `StanceHalf / BoardModelScale` и затем масштабируется, FootFront/FootBack итого = `StanceHalf` (как на сервере).
- `Replay/Dummy.new`: снимок несёт серверную (или CrashBoard-копию) доску ×1.3; добавлена страховка — если `GetScale()` расходится, `ScaleTo` до расчёта BoardOffsets.
- AnimationConstraint: `Ride/Rider` уже поддерживает (wrapConstraint, как и RiderTricks); в `Dummy` суставы вырезаются, а `limbOf` теперь понимает и AnimationConstraint при поиске конечности аксессуара. `Others.luau` и превью (BoardView) доску не строят/масштаб не нужен.
- `luau-compile`: Board, Dummy, Ghost, Rider — 0 ошибок. В Studio/Play не проверял (запрещено).
