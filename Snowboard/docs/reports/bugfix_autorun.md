# bugfix-autorun — «игра сама начинается в лобби» + убрать QUICK PLAY (11.11)

## Причина (точная)
`workspace.RideDevAutoStart = 2` остался в place после Play агента visual-fix (12:23, см. `docs/.studio_lock`), сброшен в nil только в 12:32.
Жалоба Daniil — 12:31, ровно в этом окне. С атрибутом `Ride/DevStart.client.luau` при спавне делает `RequestRun(2)` (перелёт на карту 2 и шаг
в DropIn), а после краха/финиша — `RunClient.Again()` через 3 с → заезды сами по кругу.
Остальные кандидаты проверены и чисты: DropIn-зоны не пересекаются со спавном/LobbyReturn (ближайший DropIn ≥121 studs от LobbyReturn, ≥187 от
SpawnLocation); `DevPlayStart` — только вручную атрибутом игрока; авто-AGAIN на итогах нет (AutoLeave уводит в лобби, не в заезд);
LobbyInteract/PlayService сами старт не шлют; QUICK PLAY — только по клику.

## Исправление
1. **Двойной замок dev-автостарта** (`src/client/Ride/DevStart.client.luau`): автостарт только если в workspace выставлены ОБА атрибута —
   `RideDevAutoStart` (true | номер зоны) И `RideDevAutoStartArmed = true`. После первого автостарта DevStart снимает `Armed` (в Play-копии) и
   держит режим только до конца этой Play-сессии. Забытый одиночный `RideDevAutoStart` больше ничего не запускает — только `warn` в Output.
   При срабатывании — громкий `warn "[Ride.Dev] AUTOSTART ON ..."`.
2. **QUICK PLAY убрана** из лобби-HUD (`src/client/ui/hud/PlayButton.luau`); PLAY! + подпись остаются. `RunClient.QuickPlay` оставлен в API
   (не используется UI), AGAIN на итогах не тронут.

## Правило для агентов (новое)
- Нужен автозаезд в Play: в Edit выставить `RideDevAutoStart = <зона>` **и** `RideDevAutoStartArmed = true`.
- После Stop в Edit сбросить **оба** в nil и записать это в `docs/.studio_lock`.
- Ограничение: Play-копия не может изменить Edit, поэтому если агент забудет **оба** атрибута, автостарт сработает. Одного забытого — нет.

## Проверка (Studio «Snowboard 2», 2 Play ≤30 с)
- Play 1, атрибуты nil: 20 с стоял в лобби — RideState всё время Lobby, персонаж не сдвинулся; кнопки QuickPlay в PlayerGui нет, PlayButton есть.
  Затем `DevPlayStart = "1:Center"` → Riding за 2.7 с → R → возврат → 15 с Lobby, заезд не начался. Ошибок кода в Output нет.
- Play 2, `RideDevAutoStart = 2` без Armed: 12 с Lobby, заезд не стартовал (защита работает).
- После: в Edit `RideDevAutoStart = nil`, `RideDevAutoStartArmed = nil`. Place не сохранён.
- Снимок: `docs/snapshots/bugfix-autorun/lobby_idle_attr2_noarmed.jpg` (лобби в Play 2; поверх — штатное окно DAILY).

## Контракты
`RideDevAutoStartArmed` — новый dev-атрибут workspace (только Studio). Изменён UI-контракт лобби: элемента `QuickPlay` больше нет.
