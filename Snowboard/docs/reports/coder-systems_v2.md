# coder-systems v2 — drop-in, общий спуск, комбо в экономике (10.11)
Снимок «до»: `docs/snapshots/coder-systems_v2/`. Studio весь срок был под замком level-designer-v2 (до 14:35) — проверка **чтением** + `luau-compile` всех изменённых файлов (синтаксис 0 ошибок). Play не было.

## Что сделано
1. **Drop-in** (`RunClient/DropIn.luau`, `RunManager.onRunStartReq`). Клиент 10 раз в секунду проверяет: корень внутри коробки `DropIn` (+1 stud) и персонаж идёт к склону (скорость > 2 studs/s или ввод вниз) → `RunStartReq(zone)` (бывший `RequestRun`), не чаще 1 раза в 1 с, только в фазе Lobby (не в Results и не во время возврата). Сервер: профиль, участок открыт, состояние не Results, живой не рэгдолл, позиция ≤ 30 studs от коробки DropIn → доска на персонаже → `RunStart` сразу (без отсчёта, без телепорта). Клиент: `Ride.Start(текущий CFrame по ходу, zone, board, track, initialVelocity = скорость корня, но ≥ 10 studs/s вниз)`. Направление «вниз» = от `LobbyReturn` к `DropIn`. Нет ответа 3 с → снова Lobby. Закрытый участок → `RunClient.ZoneLocked`.
2. **Конец заезда → наверх** (`RunClient/Return.luau`). Итоги (как было) → `Leave()`: затемнение 0.4 с → стоп езды/падения → `LeaveResults` → сервер: после краха новый персонаж, иначе снимает доску; переносит к `LobbyReturn` (+3 studs, взгляд по LookVector) → камера за спину → проявление 0.4 с. Без краха клиент переносит себя сразу (не ждёт сеть). Нет `LobbyReturn` → SpawnLocation лобби. **R** = прервать и сразу наверх (в лобби R = «вернуться к краю», выход из застревания).
3. **Общий спуск.** Тело и доски уже в группе `Rider` (не сталкиваются между собой, с миром — да); добавил: всё, что появится в персонаже позже (аксессуары), тоже в `Rider`. Проверка репликации: корень и доска видны всем, **а поза — нет** (Motor6D.Transform и атрибуты, которые ставит клиент, не реплицируются). Сделал `RunClient/Others.luau`: у чужих райдеров (RideState = Riding, не рэгдолл, ≤ 450 studs от камеры) поза строится тем же `Ride/Rider`, что у призрака (поворот → Steer, подъём → присед). Смерть/сброс в заезде → заезд отменяется, клиент в Lobby.
4. **Комбо в экономике.** `RunEnd.combos [{points u32, multiplier u8, cash u32}]..64`. Сервер (`RunValidate.Combos`): множитель 1..10, очки комбо ≤ 25 000, сумма очков ≤ 600/с × время + 1000 (больше — срезается пропорционально), банков ≤ время/2 с + 1, cash банка = min(клиент, `ComboCash`), сумма ≤ потолка участка (6000/9000/14000 до x2/VIP, отдельно от старого потолка). Платится и при крахе (сгорает только незабанкованный), и при R. `RunResult` += `combos`, `cashCombos` (входит в `total`), `bestCombo` (очки × множитель), `recordCombo`; `recordKind` += `Cash`.
5. **Призрак** выключен по умолчанию (`HideGhost = true` в профиле); сервер шлёт призрака только если включён; стартует вместе с заездом — от точки drop-in. Сохраняется и при рекорде по Cash.
6. **Настройки в профиль** (`RunClient/Settings.luau`, `DataService`, DataVersion 2). `SettingsSync` (S→C при загрузке) → ui `SettingsStore.load` + атрибуты `Setting_*`; изменения → `SaveSettings` через 1.5 с после последнего (сервер обрезает значения, не чаще 0.5 с). Поля: Stance, TiltSensitivity, MusicVolume, SfxVolume, HideGhost.
7. **Рейтинг сервера**: по лучшему заезду в Cash (total), затем лучший комбо, затем дистанция. В профиле участка `BestCash`, `BestCombo`; в `PlayerDataSync.records` и `LeaderboardSync.entries` += `bestCash`, `bestCombo`.

## Экономика комбо (`EconomyConfig.Combo`, тюнит Daniil)
`ComboCash(points, mult, factor) = points × mult × 0.05 × factor` (SLOPPY factor 0.5).
| Пример | Cash |
|---|---|
| 1 трюк 300 очков ×1 | 15 |
| 4 трюка 1800 × 4 | 360 |
| длинная цепочка 6000 × 10 | 3000 |
| заезд 90 с, ~8 банков | ≈1500–2500 (финиш без трюков ≈1150) |

## API для ui (RunClient)
- `ComboChanged({points, multiplier, timeLeft, chain})` — проброс Ride; `ComboBanked(bank {points, multiplier, cash, chain}, runCombosCash)`; `ComboLost({points, multiplier})`.
- `Result(v)` — `v.combos`, `v.cashCombos`, `v.bestCombo`, `v.recordCombo`, `v.recordKind` ("None"/"Distance"/"Time"/"Cash").
- `Returning(true/false)` — затемнение пошло / проявились наверху. `RunStarted(zone, boardId)` — drop-in подтверждён. Фаза `Countdown` больше не наступает; `Countdown` сигнал не стреляет.
- `LiveCash()` = дистанция + пикапы, **без** комбо (ui v2 считает комбо сам); `Combos()` — банки текущего заезда. `Leave()` = наверх; `Again()` = наверх/к краю; `RequestRun(zone)` = встать перед DropIn участка и шагнуть (Zones RIDE).
- `Leaderboard(zone)` — записи с `bestCash`, `bestCombo` (сортировка по ним). `Store.Record(zone).bestCash/bestCombo`.
- `RunClient.Settings.Loaded` — настройки из профиля применены.

## Изменения контракта (для lead)
- `net.zap`: `RequestRun` → `RunStartReq`; новые `SettingsSync`, `SaveSettings`; поля выше. Zap пересобран.
- `RideDevAutoStart`: `Ride/DevStart` (файл coder-ride) не трогал — он зовёт `RunClient.RequestRun(1)`, а тот теперь ставит персонажа перед `DropIn` и ведёт вперёд (MoveTo + толчок). После краха `Again()` → наверх → снова шаг.
- `Gates.luau` (ворота LobbyStart) больше не подключается — старт только через DropIn.

## Нужно от других
- **coder-ride:** (1) `Ground`/`Track` лучи: `params.CollisionGroup = "Rider"` — иначе луч земли попадает в тела чужих райдеров (стоят в CanQuery) и можно «ехать по головам». (2) `ComboBanked.cash` считать через `EconomyConfig.ComboCash(points, mult, factor)`, иначе сервер срежет до своего расчёта. (3) Банковать открытый комбо на финише до `Finished`/в течение 1.5 с скольжения.
- **level-designer:** `LobbyReturn` выше края (направление «вниз» = от LobbyReturn к DropIn); коробка DropIn глубиной ≥ 4 studs по ходу; у закрытых участков DropIn не ведёт на их склон.
- **ui:** `SettingsStore.Defaults.HideGhost = true` (чтобы до загрузки профиля тумблер был верным); строки итогов «Combos» = `cashCombos`, «Best combo» = `bestCombo`; табло — колонка Cash.

## Не проверено (нужен Play)
Весь поток вживую: drop-in на реальном краю, возврат с затемнением, поза чужих райдеров (нужно 2 игрока, Studio Test → Clients 2), сохранение настроек между сессиями. Риски: `initialVelocity` — пятый аргумент Ride.Start (сейчас Ride v3 его игнорирует, стартует с нуля до сдачи v4); `RunClient/init.luau` 520 строк — долг (вынести комбо в модуль).
