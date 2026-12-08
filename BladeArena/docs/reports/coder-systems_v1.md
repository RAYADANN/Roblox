# coder-systems v1 — матч FFA, боты, спавны, счёт, голосование
19.11.2026 · coder-systems. Основа: GDD §3.4, §5, §9, §10, §14 (главнее), §15; RA — `docs/references/ra/README.md` §5–6; контракт — `docs/contracts.md` → «Интерфейсы → Матч/боты».

## Статус
Код написан полностью (Luau strict, стиль шаблона, файлы ≤ 265 строк). **Не запускался:** Studio MCP запрещён (открыт чужой проект); `zap`, `stylua`, `selene`, `lune` в окружении агента нет, скачать Lune не дали. Без регенерации Zap сервер упадёт на `MatchNet` (событий ещё нет в NetServer/NetClient).

## Что сделать Daniil / lead перед первым Play
1. `zap net.zap` — раздел `-- match` добавлен в конец `net.zap` (раздел combat не тронут).
2. `stylua src tests && selene src tests && lune run tests` — новые тесты: `SpawnLogic`, `RosterLogic`, `MatchFlowLogic`, `ScoreLogic`, `VoteLogic` (зарегистрированы в `tests/init.luau`).
3. Play ≤ 20 с: в Output `[INFO][Match] map loaded: Fallback …`, `[INFO][Match] started: 8 participants …`; в `workspace.Participants` 7 ботов (8-й заменён тобой), боты бегают и кидают ножи; 0 ошибок.
4. Удалить папку `_to_delete/` в корне проекта (пустой временный файл; у агента нет права удалять).

## Что сделано
- **Матч FFA** (`MatchServer` + автомат `MatchFlowLogic`): `Playing` 300 с → `Results` 8 с (итоги всем: место, убийства, смерти, лучший стрик, победитель) → `Voting` 15 с → новый матч (карта-победитель, счёт и `resetStats` в 0, все респаунятся в безопасных точках). Победитель — больше убийств, далее меньше смертей, далее кто раньше набрал. Досрочный конец по `KillLimit` (выкл., как FFA в RA). Таймер отсчитывается от конца фазы — лаг сервера не удлиняет матч. Вне `Playing` убийств нет, боты стоят.
- **Голосование:** варианты — карты из `ServerStorage.Maps` (до 3, без текущей, если хватает); голос можно менять; ничья/нет голосов — случайно среди лидеров. С одной картой — 1 вариант, механизм тот же.
- **Состав и боты:** сервер стартует с 8 ботами; игрок вытесняет бота (мёртвого или с меньшим счётом), вышел — новый бот. Всегда 8 (сверх 8 игроков — в очередь overflow, бот не добавляется). Бот: R15 из HumanoidDescription (цвета из палитры, шаблон строится один раз, респаун — Clone), физика на сервере. ИИ — автомат Idle/Patrol/Chase/Engage, решения 8 Гц вразнобой: зрение (дистанция 190, угол 120°, луч без стен), слух бросков (45 studs), реакция 0,45 ± 0,15 с, ошибка 4° → 1,4° за 1,6 с удержания цели + добавка за быструю цель, упреждение 0,6, серии 2–4 броска с паузой; держит дистанцию 22–70 studs со стрейфом и прыжками; патруль — к врагам (55 %, с шумом 30 studs, без точного знания) или по точкам. Бросок/перезарядка — только `CombatServer.Throw/Reload/canThrow/getKnives`. Защищённых спавном не выбирает. Путь — PathfindingService (асинхронно, устаревшие ответы отбрасываются), застрял — прыжок и новый путь. Анимации тела — временные стандартные R15 Roblox (без загрузки ассетов).
- **Спавны:** `ServerStorage.Maps.<Id>.Spawns`; оценка точки = дистанция до ближайшего врага (cap 140) − 45 за каждого видящего врага − 30, если занята < 3 с; выбор случайно среди почти лучших (±10). Неуязвимость 1,5 с (`Invulnerable`, бой снимает при броске). Нет карт — арена-заглушка из кода (пол, стены, 14 укрытий, 12 спавнов).
- **Респаун как в RA:** смерть → `RespawnTimer(readyAt = +2,5 с, autoAt = +6 с)` → кнопка RESPAWN (`RequestRespawn`, раньше readyAt игнор) или авто. Боты — 2,5 с + до 0,8 с разброса. Падение в пустоту = смерть без убийцы (Deaths +1, стрик 0).
- **Счёт:** `ScoreLogic` по ключам участников (модель бота меняется — ключ нет, Kills/Deaths переносятся на новую модель); топ-5 + своя строка игроку пачкой не чаще 0,2 с; атрибут `Place` на Player.
- **Клиент:** `client/match/MatchClient` — только данные и сигналы для UI (UI не делал), при старте сам запрашивает `RequestMatchSync`.
- **Анти-спам:** голос ≤ 6/с, синхронизация ≤ 2/с на игрока; индекс голоса и время респауна проверяет сервер.

## События Zap (раздел `-- match`)
| Событие | Направление | Данные |
|---|---|---|
| `MatchState` | S→C | phase (Playing/Results/Voting), endsAt, matchNumber, mapId, mapName, mode |
| `ScoreUpdate` | S→игроку | top: ScoreEntry[0..5], you: ScoreEntry?, total |
| `MatchEnded` | S→игроку | results: ResultEntry[0..16], winnerKey?, youKey |
| `MapVoteStarted` | S→C | options: MapOption[0..3], endsAt |
| `MapVoteUpdate` | S→игроку | counts: u8[0..3], yourVote? |
| `MapVoteEnded` | S→C | winner, mapId, mapName |
| `RespawnTimer` | S→игроку | readyAt, autoAt? |
| `CastMapVote` | C→S | option (1..3) |
| `RequestRespawn` | C→S | clientTime |
| `RequestMatchSync` | C→S | clientTime |

## Файлы
- `src/shared/config/MatchConfig.luau`, `src/shared/config/BotConfig.luau` — все числа.
- `src/shared/match/` (pure + тесты): `MatchFlowLogic`, `SpawnLogic`, `RosterLogic`, `ScoreLogic`, `VoteLogic`.
- `src/server/match/`: `MatchServer`, `Roster`, `PlayerSpawner`, `SpawnService`, `MapService`, `FallbackArena`, `Scoreboard`, `MatchNet`, `ParticipantKeys`; `bots/`: `BotManager`, `BotBrain`, `BotPerception`, `BotNavigator`, `BotAim`, `BotFactory`, `BotAnimator`.
- `src/client/match/MatchClient.luau`.
- `net.zap` (раздел `-- match`), `tests/*.test.luau` (5 новых) + `tests/init.luau`.
- Подключение: по 2 строки в `src/server/init.server.luau` и `src/client/init.client.luau`. Бой, движение, камера, UI не тронуты.

## Что не проверено
- Ни одного запуска: загрузка, строгая типизация (luau-lsp), stylua/selene, Lune-тесты.
- `PivotTo` персонажа на сервере сразу после `LoadCharacter` (обычно работает; если клиент «вернёт» позицию — перенести в `Player.RespawnLocation`/клиент).
- Пути PathfindingService на настоящей карте (на заглушке — простые), поведение ботов «на ощупь» — оценивает Daniil.
- Заполнение 9+ игроков (MaxPlayers места надо выставить 8).

## Стыки с другими агентами
- **ui:** всё из `MatchClient` (контракт). Таймер — `getTimeLeft()` каждый кадр. Экран смерти: `RespawnTimer` + `requestRespawn()`; «Killed by» — `CombatClient.Kill`.
- **builder / level-designer:** `ServerStorage.Maps.<Id>/Spawns` (+ `BotPoints`, атрибут `DisplayName`). 10–14 спавнов на карту 8 человек.
- **coder-feel:** хук паркура ботов `BotNavigator.setTraversalHook` + атрибут `Traversing`; боты ставят `MoveState` "Run"/"Air"; скорость ботов `BotConfig.WalkSpeed` = 18 — сверить с `MovementConfig`.
- **animator:** заменить id в `BotConfig.Animations`; бросок 3-го лица ботов — по `CombatClient.RemoteThrown` (как у игроков).
- **vfx/sound:** `Invulnerable` (щит спавна), `BotState` = "Engage" (бот заметил).

## Вопросы Daniil
1. Итоги и голосование — подряд (8 с + 15 с) или одним экраном, как «PLAY AGAIN» в RA? Сейчас подряд.
2. Авто-респаун через 6 с, если не нажал RESPAWN, — так или только кнопка?
3. Боты не стреляют в только что появившихся (1,5 с защиты) — так честнее; оставить?
4. Лобби с PLAY (GDD §5.2) — пока вход сразу в бой (по задаче). Лобби делать в следующей итерации?
