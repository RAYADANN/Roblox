# coder-systems race (14.11, ночь): режим RACE — сервер, сеть, трасса, боты

Studio не трогал (занята). Проверка — только статическая: `luau-compile` всех файлов, `selene` (std roblox из базового yml, 0 ошибок/0 предупреждений по src/server и src/shared), `zap 0.6.29` пересобрал NetServer/NetClient (в контейнере). В Studio НЕ проверено ничего.
Снапшот до правок: `docs/snapshots/coder-systems-race/` (src + net.zap). Контракт: `docs/contracts.md` → «Race».

## Что сделано
**Сеть (`net.zap`, пересобран):** `RaceQueueState`, `RaceStart`, `RaceCheckpoint`, `RaceState` (unreliable, 4 Гц), `RaceFinish`; `PlayerDataSync.race {races, wins, podiums, bestTime}`. Поля совпадают с тем, что читает клиент coder-ride (`RunClient/Race*`).

**Shared:**
- `RaceConfig.luau` — пады (QUICK 6 / BIG 10, BIG награды ×1.25), таймер 3 с / потолок 12 с, мин. 4 участника, MaxRaces 3, отсчёт 3 с (+1.5 с на перенос), ворота (высота 160, запас 12), MISSED, крах 2.5 с, DNF 45 с, античит, награды по местам, бонус за трюки, скиллы ботов (Easy/Medium/Hard), имена, велосипеды ботов.
- `RaceTrack.luau` — СГЕНЕРИРОВАН `tools/race/gen_race_track.py` из `tools/terrain_data/V2_layout.luau`: главная линия «Флоу» (380 точек через 24 studs, 9153 studs), 12 ворот + финиш (равномерно, не ближе 70 studs к рампам/рельсам/ступеням, не над рекой), решётка 2×5 на настиле лобби A за линией START, места падов по умолчанию.
- `RacePath.luau` — математика пути (At / Project / Slope / Crossed / Lateral), общая для сервера и клиента.
- `QuestConfig` — задания RaceWin «Win N races», RaceTop3 «Finish top 3 in N races», Races «Ride N races» (дневные/недельные).

**Сервер:**
- `Services/RaceService.luau` (Boot после PlayService) + `Race/`: `Ground` (лучи), `Gates` (арки-заглушки в `workspace.RaceTrack`, тег RaceGate, Index/Finish/Radius; если builder поставит свои модели с тегом — берутся они), `Pads` (пады из тега RacePad или созданные кодом в `workspace.Lobby.RacePads`, билборд «QUICK RACE · 2/6 · 0:03», атрибут игрока `RacePad`), `Session` (гонка), `Bots`, `Rewards`.
- Поток: таймер пада → люди (до Size) + боты до 4 → `RaceStart` → новый персонаж при нужде → перенос на слот → `RunManager.BeginRun(..., {race, points, length, goTime})` → `RunStart` с goTime в будущем (отсчёт и блок ввода — клиент coder-ride).
- Ворота: клиентский `RaceCheckpoint` (порядок, позиция корня у ворот с запасом на пинг/скорость, время ≥ прямая/290 studs/s) + сервер сам ловит пересечения по серверной позиции (10 Гц). Боты — по s вдоль пути.
- Места/отставания: финишёры по времени, далее по воротам и проекции на путь; отставание = разница времени на последних общих воротах. `RaceState` 4 Гц.
- Закрытие: все люди финишировали/сошли (+2.5 с ждём RunEnd с трюками), или 45 с после первого финиша, или 300 с. Итоги: места финишёров, DNF; награды; `RaceFinish` каждому.
- Награды (`Rewards`): Cash/XP по месту × пад + бонус за трюки (проверенные банки комбо из RunEnd: 0.05 Cash и 1/40 XP за очко, потолки 4000/400) × x2 Cash/VIP, × x2 XP; DNF — 150/40. `Data.Race` (Races/Wins/Podiums/BestTime, DataService: шаблон + миграция), опыт — ProgressionService, задания — QuestService.ApplyMetrics.
- `RunManager`: атрибут `Mode` (Lobby/Freeride/Race); гоночный Run (поле Race, путь гонки вместо TrackNode, без призрака); RunEnd гонки → RunValidate → `RunEvents.RaceRunEnded` (без выплаты/рекордов/RunResult, RideState → Results); Revive за Robux в гонке запрещён; API `RaceOf`, `IsCrashed`, `RaceRespawn` (на случай RunCrashed), `EndRace`. FREERIDE-путь не менялся.
- `RunEvents`: + `Crashed`, `RaceRunEnded`.
- Клиент: только тип `Store.Data.race`. `RunClient/init.luau` НЕ трогал (зона coder-ride; моя старая копия удалена, не коммитилась).

**Боты (`Race/Bots`):** R15 из `Players:CreateHumanoidModelFromDescription` (случайные цвета, скрипты удалены), велосипед через `BikeService.Attach` (BikeRig), тег `RaceBot`, `workspace.RaceBots`, имя «Name [BOT]» (Humanoid.DisplayName). Корень ведут AlignPosition/AlignOrientation (Rigidity, владелец — сервер) каждый Heartbeat — у клиентов сглаживает физическая репликация. Скорость — профиль по уклону пути + rubber band ±8 %; высота — луч к рельефу/рампам каждый кадр; отрыв, когда земля ушла от траектории (сами прыгают с рамп/дропов), баллистика g = 60 с зависанием; трюк (`Trick`) и спин 360 (`Spin`) по прогнозу полёта; падение по шансу скилла или недокрученный спин → `Crashed` 2.5 с → на последние ворота. Атрибуты: Speed, Steer, Pedal, Airborne, Trick, Spin, Crashed, BikeId, Slot, BotName, Skill, RaceId (20 Гц).

## Решения (Daniil делегировал lead → мои)
1. Гонка = обычный Run с флагом Race: крах/клиентская езда/комбо работают как во FREERIDE, деньги — только по месту.
2. Двойной зачёт ворот (клиент + серверное пересечение): потеря пакета не ломает гонку; античит — проверка серверной позиции.
3. Решётка на стартовом настиле лобби A (линия START, 5 дорожек): старт с педалей, скатываются с края на главную линию.
4. Пады по умолчанию: (−30, −3104) QUICK и (30, −3104) BIG — по бокам дорожки от спавна к старту; builder может поставить свои Part с тегом RacePad.
5. Ворота — арки 90 studs шириной, 26 высотой (неон, финиш — белый с шахматкой). Пролёт выше 160 studs не засчитывается.
6. Награды: 1-е 2500 Cash/400 XP … 10-е 350/100, DNF 150/40; BIG ×1.25; бонус за трюки как банк комбо. Финишёр, ушедший в лобби до закрытия, награду получает; сошедший до финиша — нет.
7. До 3 гонок одновременно на сервере; лишний пад ждёт («WAIT…»).
8. Боты на обычных велосипедах (не Robux), лёгкий rubber band — чтобы гонка была плотной.

## Не проверено (всё — в Studio)
- Всё в Play: пады (вход/выход, таймер, билборд), формирование, перенос, отсчёт, ворота на реальном рельефе V2 (высоты — лучом), места, итоги, награды, задания.
- Боты: создание R15 (CreateHumanoidModelFromDescription в Studio может требовать сети), плавность AlignPosition-репликации, прыжки с рамп (TakeoffGap/сглаживание вертикали), не застревают ли на north-shore/мостах; скорость против живого игрока (Cruise 112–142).
- Позиции падов и решётки против построек лобби A (по координатам Lobby_A.luau, глазами не видел).
- Совместимость с клиентом coder-ride проверена только чтением имён полей.
- `Session.luau` 575 строк — больше нормы 300; разбить после первой проверки.

## Daniil
- **MaxPlayers = 20**: Studio → Game Settings → Places (или Creator Hub → Places → Configure) → Max Players 20. Кодом не ставится.
- Studio: Play → встать в круг QUICK RACE у спавна → через 3 с перенос на старт с 3 ботами; проверить ворота, отставание, итоги.
- После правки линий V2: `python3 tools/race/gen_race_track.py tools/terrain_data/V2_layout.luau src/shared/RaceTrack.luau`.
