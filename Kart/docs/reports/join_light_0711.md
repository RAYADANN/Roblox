# Вход в идущий матч вместо бота + свет карт (coder, 07.11)

Снимки до правок: `docs/snapshots/join_0711/` (RoundService_init, Lobby, MapVote, useQueue). Lobby.luau не менялся.

## 1. PLAY во время матча → место бота (`src/server/RoundService/MidJoin.luau`, новый)
- Фаза **Play**: каждый игрок из очереди (Lobby, по порядку) сразу заменяет бота. JoinMatch и очередь — как были,
  MidJoin слушает `Lobby.OnQueueChanged`, смену фаз и раз в 0.5 с (место освободилось — ушёл игрок).
- Какой бот уходит: сначала **мёртвый** (он уже скрыт — замена невидима), затем не KING (GrowthLevel < BossLevel),
  затем с меньшими киллами. Живой бот уходит со вспышкой `Fx.Respawn` (столб света) и исчезает через 0.35 с.
- Игрок получает слот бота (цвет/место портрета в HUD), карт ставится через `Health.Respawn` — свободнейшая
  RespawnPoint, неуязвимость `InvulnTime` 1.5 с, FX респауна, не заморожен. В фид: «<Name> joined the fight!».
- Награды: игрок — обычный участник с нуля (киллы/баксы бота **не наследуются**); на подиуме `Coins.Payout`:
  свои баксы за KO, `Stats.Matches +1`, Wins при 1-м месте. Решение кодера — Daniil может поменять (наследовать счёт бота).
- Фазы **Intro/Countdown**: в очереди → встаёт вместо бота на GO. **Lobby** — как было. **Podium** → следующий матч.
- Ботов нет (8 живых игроков) → остаётся в очереди, «WAITING…», попадёт в следующий матч (как раньше).
- UI: workspace-атрибут **`MatchBots`** (заменяемые боты; 0 вне Intro/Countdown/Play). `useQueue`: в очереди и
  `MatchBots > 0` → **«JOINING…»**, иначе «WAITING…». (Во время Play надпись видна ~0.3 с — потом HUD уже боевой.)
- Правки: `RoundService/init.luau` (require + `MidJoin.Start(ctx)`, `MidJoin.Publish()` в clearKarts/spawnAll),
  `client/ui/hud/useQueue.luau` (лейбл).

## 2. Свет/небо карты (`src/server/RoundService/MapLighting.luau`, новый)
- `MapVote.Load` после загрузки карты → `MapLighting.Apply(Maps.<Id>.LightingPreset)`; на старте сервера — снимок
  исходного Lighting (свойства + Sky/Atmosphere/эффекты + Terrain.Clouds) и свет текущей арены.
- Каждый Apply сначала возвращает снимок, потом накладывает пресет → карта без пресета (старая «Arena») = исходный свет.
- Атрибуты: `<Prop>` → Lighting (в т.ч. ShadowSoftness, ColorShift_*), `Atmosphere_/Bloom_/CC_/SunRays_/DOF_` → эффект
  (создаётся, если нет), `Clouds_*` → workspace.Terrain.Clouds, `Sky_Mode` = Default (дочерний Sky пресета) / None (без Sky).
  Дочерние Sky/Atmosphere клонируются в Lighting. Неизвестный атрибут → warn `[MapLighting]`.
- Edit-Lighting не трогается (только в игре).

## 3. Проверка (1 Play ≈50 с, CombatLobbyTime 6 / CombatMatchTime 45 → атрибуты сняты)
| Проверка | Результат |
|---|---|
| JoinMatch в фазе Play | карт игрока через **0.25 с**, MatchBots 8→7, InLobby=false, Queued=false, Invulnerable=true, Slot=4 |
| Какой бот ушёл | Bot_4 — мёртвый (KO от Turret) → без вспышки; лог `[MidJoin] … replaced Bot_4 (slot 4)` |
| HUD | 8 портретов, мой (#7 по киллам) подсвечен |
| Свет NeonBowl (голос) | ClockTime 18.25, Exposure 0.35 — применён |
| Свет Yard (Load вручную) | ClockTime 14.6, Brightness 2.8, Exp −0.55, ShadowSoftness 0.4, Sky из пресета, Clouds Cover 0.55 |
| Кадр | `docs/reports/shots/join_light.jpg` (Yard, игровая камера) |
| Ошибки наших скриптов | нет (`[ZAP] events in queue` — от моей тестовой копии NetClient; чужие ассеты) |

Замечено (не моя зона, не проверял): на кадре мой карт после ручной смены карты посреди матча выглядит тёмным
силуэтом — вероятно, мигание неуязвимости/свет; стоит глянуть Daniil в обычном матче.

## Правки контракта (docs/contracts.md — для lead, v19)
1. Фаза Play: PLAY (JoinMatch) = сразу в матч вместо бота (MidJoin); вход посреди матча снова есть. Очередь — только
   если ботов нет; Intro/Countdown → вход на GO; Podium → следующий матч.
2. workspace-атрибут `MatchBots` (число заменяемых ботов); PLAY-лейбл `JOINING…` / `WAITING…`.
3. Вошедший посреди матча стартует с 0 киллов/баксов, наград как обычный участник.
4. `ServerStorage.Maps.<Id>.LightingPreset` применяется кодом при загрузке карты (MapLighting); формат атрибутов — выше.
   builder: свет карты менять только в пресете, не в Lighting place'а (тот = «исходный» снимок).
