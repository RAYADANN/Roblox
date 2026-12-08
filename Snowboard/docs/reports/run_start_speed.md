# run_start_speed (19.11) — старт заезда по PLAY / AGAIN почти мгновенный

Жалоба Daniil: «игрок ждёт 10 с, чтобы начать игру». Живая ошибка `[RunClient] play: no RunStart in 8 s`.

## Причина
`PlayService.onPlayStart` делал по очереди: `RunManager.FreshCharacter` (после краха — `LoadCharacter`: облик с сайта,
аксессуары, рэгдолл-риг; в живой игре до ~6 с) → `RequestStreamAroundAsync(точка, 4)` (до 4 с) → PivotTo → BeginRun.
Сумма доходила до 8–10 с.

## Замер (Studio, `[PlayTime]` в Output)
Сервер: `[PlayTime] <ник> <zone>:<line> check / fresh / stream / begin / total` (Studio или DebugConfig.DebugUsers).
Клиент: `[PlayTime] client press→Riding X s (fade+prep, server, char/ground)` (только Studio).

| Сценарий | До | После |
|---|---|---|
| PLAY из лобби, сервер | 0.02 с | 0.02–0.03 с |
| PLAY из лобби, нажал → едет (клиент) | 0.50 с | 0.49–0.52 с (из них 0.4 с — затемнение) |
| AGAIN после краха, сервер `fresh` (новый персонаж) | **1.14 с** (Studio; в живой игре до ~6 с) | **0.01–0.03 с** |
| AGAIN после краха, сервер всего | 1.15 с | 0.01–0.06 с |
| AGAIN после краха, нажал → едет (клиент) | 1.82 с | 1.12 с (один прогон 2.12 с — фризы Studio сразу после окна LevelUp) |

В Studio сервер и клиент — один процесс: у AGAIN остаются фризы кадра 0.2–0.4 с при смене персонажа/камеры, они
раздувают «server» (ответ сервера реально ≤0.06 с). В живой игре ожидаемо ≈ 0.4 с затемнения + пинг ≈ 0.6–0.8 с.
Главное — убран `LoadCharacter` (до 6 с) и ожидание стрима (до 4 с) с пути нажатия.

## Что сделано
1. **Запасной персонаж** (`src/server/Services/CharacterService.luau`): с первого чистого персонажа в лобби (облик
   загружен, риг готов, не рэгдолл, RideState Lobby; +1.5 с на Gear/HeadFit) снимается шаблон (`Clone`). Из него
   заранее собирается запасной и ждёт в `ReplicatedStorage._SpareChars` (папка создаётся только в игре; клиенты заранее
   получают детали/меши). `CharacterService.UseSpare(player, cf)`: запасной сразу на точку → workspace →
   `player.Character` → старое тело удаляется → ждём, пока OnCharacter отработает (риг, Gear, RunManager) → сразу
   строится следующий запасной. Нет шаблона/запасного → прежний `LoadCharacter` (fallback).
   Выбран клон, а не «оживление» рэгдолла: клиент при крахе отрывает доску, ломает «кости», меняет физику частей —
   восстанавливать тело ненадёжно. Клон — тот же облик, тот же рэгдолл-риг, экипировка ставится как обычно.
2. **RunManager.freshCharacter(player, at)**: сначала `UseSpare`, потом LoadCharacter. Используют PLAY/AGAIN, **Revive**
   (`doRevive` — сразу на точке возрождения) и возврат в лобби. При крахе (`onCrashed`) запасной готовится (`Prepare`).
3. **Стрим заранее** — новое Zap-событие `PlayPrep{zone, line}` (C→S, `net.zap`, NetServer/NetClient перегенерированы
   zap 0.6.29). Клиент шлёт его при фазе Crashed/Results (последний старт) и при выборе линии в меню PLAY
   (`windows/Play` useEffect). Сервер (`PlayService.onPlayPrep`, ≤1 раз в 0.5 с) в фоне делает
   `RequestStreamAroundAsync` точки старта и `Prepare` персонажа. В `onPlayStart`: свежий PlayPrep той же линии
   (≤60 с) — стрим не ждём; иначе ждём ≤1 с (дальше землю ждёт клиент, как раньше, `GroundWait`).
   Новые числа в `PlayConfig`: StreamWait 1, PrepFresh 60, PrepCooldown 0.5, PrepStreamTimeout 6.
4. **Двойное нажатие**: AGAIN (Results) и GO! (PLAY) после первого нажатия серые (`look = "locked"`, без shine) и не
   нажимаются (GO снова доступна через 2 с, если окно не размонтировалось). `RunClient.Again()` больше не уходит в
   `RequestRun` (→ Busy), если старт уже идёт.

Не тронуто: RunValidate/античит, аналитика (PlayOpen/Go/RideStarted, воронка Run — в Output как раньше), drop-in
пешком, кулдаун сервера 1.5 с (оставлен как защита).

## Проверка
- `luau-compile` — 0 ошибок (PlayService, RunManager, CharacterService, PlayConfig, RunClient, Results, Play,
  MockBridge, NetServer, NetClient). Rojo синкнул всё (сверено по Source в Edit).
- Studio «Snowboard Universe»: 3 Play (≈40–90 с — дольше плана из-за поиска кнопки REVIVE). PLAY из лобби → крах
  (DevForceCrash) → итоги → AGAIN ×3: новый персонаж = запасной (есть доска, рэгдолл-риг, Animate, HP 100, камера на
  нём), повторный крах на запасном персонаже — рэгдолл работает, итоги приходят. Ошибок от изменённого кода нет.
- **REVIVE в Play проверить не удалось** (кнопка не нажалась инструментом / окно ушло). Код REVIVE идёт через тот же
  `freshCharacter` → `UseSpare`, что и AGAIN; OnCharacter не отменяет заезд (run.Crashed = true). Нужна проверка
  Daniil при первом реальном крахе.
- SkipLoading/RideDevAutoStart/Armed = nil. Place не сохранён. Профиль: обычные тестовые заезды начислили Cash и
  уровень 14 (как у любого Play-теста), вручную не менял.

## Что ещё можно (решает Daniil)
- Затемнение 0.4 с (RunConfig.ReturnFadeOut) — теперь самая длинная часть старта из лобби. Можно 0.2 с или слать
  PlayStart параллельно затемнению (≈ −0.3 с), но камера может дёрнуться до полной темноты — нужен его взгляд.
