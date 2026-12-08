# coder-integration-2 — подъём арены, свет по матчу, красная обводка врагов (18.11, 13:12–13:20 мск)

Place не сохранял. Play 1 раз (~15 с) → Stop. Замок `docs/.studio_lock` снят (`free`).

## 1. Клон арены с подъёмом
- `MatchConfig.ArenaOriginY = 500` (абсолютная высота пивота) заменён на `ArenaLiftY = 300`.
- `ArenaLoader.load`: `clone:PivotTo(tpl:GetPivot() + Vector3.new(slot × 1000, 300, 0))` — смещение **относительно шаблона**. Пивот `TempleRooftops` = (0, −1, 0) → клон слота 1 = (1000, 299, 0).
- Спавны, `BotNodes`, `ArenaBounds` лежат внутри модели и едут вместе с ней. В Play: пол 299, BotNode Y 302, игрок на спавне A (991, 302.7, −38.7), бот на спавне B (994, 303, 34.6).
- Анти-чит: ни при телепорте в матч, ни при возврате в лобби (`MatchAction ToLobby`) нет `[WARN][AntiCheat]` (работают существующие `CombatServer.teleported` перед `PivotTo`).
- Замечание: фон арены (`Dressing.Backdrop`) ≈ 1904 studs в ширину, а шаг слотов — 1000. При 2+ одновременных матчах фоновые здания соседних арен перекрываются (коллизий у них нет, но в кадре видно чужой квартал). Варианты: шаг 2000 (`MatchConfig.ArenaSpacing`) или фон уже ~950. Решать lead/Daniil.

## 2. Свет по матчу
- **Сервер** (`ArenaLoader.publishLightingPresets()`, вызов в `MatchManager.start`): копирует `ServerStorage.Arenas.<Id>.LightingPreset` → `ReplicatedStorage.LightingPresets.<Id>` и `workspace.Lobby.LightingPreset` → `ReplicatedStorage.LightingPresets.Lobby`. Почему в RS: ServerStorage клиенту не виден, а при включённом StreamingEnabled и лобби, и арена у клиента могут быть выгружены. Исходные пресеты не тронуты, builder правит их как раньше; новые арены подхватываются автоматически.
- **Новые атрибуты игрока** (ставит `StateSync.send`): `ArenaId` (id арены, в лобби nil) и `MatchId` (`Match.broadcast` передаёт `matchId`). У ботов `MatchId` уже был.
- **Клиент** `src/client/combat/MatchLighting.luau` (запуск из `CombatController.start`): `MatchState` ∈ Countdown/Round/Dead/RoundEnd **и** есть `ArenaId` → пресет арены; иначе (Lobby/Queued/Results и отсчёт на площадке в лобби) → `Lobby`. Переход 0,5 с (Sine InOut): числа и цвета `Lighting` и пост-эффектов (Atmosphere, ColorCorrection, Bloom, SunRays, Blur, DoF) твинятся на тех же экземплярах; Sky и булевы (`GlobalShadows`) меняются сразу; лишние Sky/Atmosphere/PostEffect удаляются, недостающие клонируются. Атрибуты с `_` пропускаются.
- Проверено в Play: в матче ClockTime 20, Brightness 3, Exposure 0.55, Atmosphere.Density 0.32 (пресет арены); после ToLobby — ClockTime 18.45 (лобби).

## 3. Красная обводка врагов
- `src/client/combat/EnemyOutline.luau`: Highlight `EnemyOutline` на персонажах противников и ботах: OutlineColor (255,45,45), FillTransparency 1, **DepthMode Occluded** (за стенами не видно, без «волхака»; если нужен контур сквозь стены, как у RIVALS, — одна строка `AlwaysOnTop`, решение Daniil).
- Враг = тот же `MatchId` и другой `Team`; союзники, себя, игроки и боты чужих матчей — без контура. Мёртвым (Health 0) контур снимается. Вне матча (Lobby/Queued/Results) — все контуры удаляются. Скан 4 раза в секунду (≤ 8 бойцов, дёшево; лимит Highlight 31 не задет).
- Проверено: у `BOT_1` в раунде контур ff2d2d / fill 1, у себя нет; после ToLobby контур снят.

## 4. Черновик
`tools/_tmp_Fx.luau` удалить нельзя (VM не даёт удалять) → перенесён в `_to_delete/_tmp_Fx.luau` (вне Rojo).

## Изменённые файлы
- `src/server/match/MatchConfig.luau`, `ArenaLoader.luau`, `StateSync.luau`, `Match.luau` (1 строка), `MatchManager.luau` (2 строки).
- `src/client/combat/CombatController.luau` (2 require + 2 вызова), новые `MatchLighting.luau`, `EnemyOutline.luau`.
- luau-lsp (strict) — 0 ошибок в этих файлах.

## Консоль
Ошибок нет. Есть старое предупреждение `rbxassetid://203785492 … Asset type does not match` (звук из starter, не моя зона), DataStore в Studio — норма.

## Для contracts.md (владелец lead)
- §4: «Арены клонируются со смещением X = слот×1000, Y = +300 относительно шаблона».
- §4: атрибуты игрока + `ArenaId`, `MatchId`; `ReplicatedStorage.LightingPresets.<ArenaId>|Lobby` (публикует сервер).
- Highlight с именем `EnemyOutline` на моделях врагов — клиентский, vfx не трогать.

## Скриншот
`docs/reports/shots/coder-integration-2_arena.jpg` — поднятая арена в Play, ночной пресет TempleRooftops (бот в кадр не попал, контур подтверждён скриптом).
