# tester-play1 — Play-проверка загрузки (2026-11-09)

Итог: ошибок скрипта нет; автостарт заезда НЕ сработал (остался Lobby).

## Edit
Server=Folder(13 скриптов), Client=Folder(48), Shared=Folder(8) — на месте. RideDevAutoStart=true выставлен, после теста снят (nil).

## Консоль (дословно, ~15 с Play)
[Snowboard] server ready
DataStoreService: StudioAccessToApisNotAllowed: Cannot write to DataStore from studio if API access is not enabled. API: SetAsync, Data Store: ____PS
[profilestore]: Roblox API services unavailable - data will not be saved
[Data] loaded MuraMitchiRAYA (MOCK NoAccess): Cash=0 Zones=1 Board=Rookie
[Snowboard] client ready

Ошибок (red) нет. Варнинг DataStore/ProfileStore — ожидаемый, Studio без API access (mock).
Строки "[Ride.Dev] auto start Zone1" в консоли НЕТ.

## Значения
- RigType = R15
- character.Board = nil
- Атрибуты Speed/Lean/BalanceZone: на персонаже и HRP отсутствуют (заезд не стартовал)
- Player: RideState=Lobby, UnlockedZones=1, Board=Rookie, CashX2=false, Vip=false
- Позиция персонажа (5.99, 5.2, -55.76) — лобби
- DevStart.client присутствует в PlayerScripts; workspace.Mountain.Zone1.StartGate существует (Part, в Edit)

## Проблема (не ошибка в консоли)
Ride.Start не вызван. Вероятная причина: gate() в src/client/Ride/DevStart.client.luau (стр. ~12-16) вернул nil в момент CharacterAdded/старта (Mountain.Zone1.StartGate не успел появиться на клиенте — StreamingEnabled/репликация), а повторной попытки нет. Не проверено напрямую. Зона: coder-ride (DevStart); если окажется, что StartGate не реплицируется — builder.

## Кадр
screen_capture: таймаут 60 с (устройство не ответило), пропущен.

## coder-fix (2026-11-09)

Итог: автостарт работает обычным путём игры, полный цикл проверен (старт → отсчёт → езда → крах → RunEnd → авто-рестарт). Красных ошибок нет.

**Правки (только клиент):**
- `src/client/Ride/DevStart.client.luau` — переписан: при спавне `RunClient.RequestRun(1)` (как ворота лобби), после краха/финиша `RunClient.Again()` через 3 с; R обрабатывает RunClient. Клиент больше не ищет Mountain. Работает только в Studio (`RunService:IsStudio()`).
- `src/client/RunClient/init.luau` (onRunStart) — перед постановкой на старт `player:RequestStreamAroundAsync(startCFrame.Position)`; в `Ride.Start` теперь передаются точки трассы с сервера (`r.Track`).
- `src/client/Ride/init.luau` — `Ride.Start(startCFrame, zone, boardId, trackPoints?)`: 4-й необязательный аргумент. Контракт обратно совместим.
- `src/client/Ride/Track.luau` — `Track.new` берёт ломаную из `serverPoints`, если она есть. Если нет — использует теги на клиенте, как раньше. Объёмы без CanQuery (Finish и т.п.) пересобираются раз в 1 с, потому что при стриминге появляются только рядом с игроком. До правки финиш мог не сработать.
- `src/client/Ride/Rider.luau` (`motor`, ~стр. 56) — суставы аватара в Studio — `AnimationConstraint` (Avatar Joint Upgrade), Motor6D нет вообще. Rider писал `character is not a complete R15 rig — procedural pose off`, и поза доски не работала. Добавлена обёртка: C0/C1 = Attachment0/1.CFrame, Transform пишется в constraint.

**Play 1 (~25 с):** Countdown → Riding через ~3 с; Speed 29.9→51, Lean ≈0, BalanceZone=Green, character.Board есть, HRP: Z 4634→3939, Y 1258→1173 (едет вниз по склону). `[Run] ... end run 1: CRASH 355 m 35.2 s, bones 4, cash 385 (x1.0) RECORD Distance` → `start run 2` (авто-рестарт). Варнинг Rider (см. выше) → исправлен.
**Play 2 (~18 с):** варнинга Rider нет, на LeftHip Transform ≈35° (поза идёт); Speed 29.9→49.7, Z 4609→4126.
**Консоль:** только ожидаемое — DataStore/ProfileStore mock (Studio без API) и CoreGui `GetGameName` / Unhandled Promise rejection (движок, не наш код).
**Не проверено:** как поза выглядит визуально (скриншот не делали) и рэгдолл на AnimationConstraint в кадре. В логе краха 4 кости, то есть рэгдолл отработал. RideDevAutoStart снят (nil), place не сохранён.
