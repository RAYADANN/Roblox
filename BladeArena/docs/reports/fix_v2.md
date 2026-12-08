# fix_v2 — кодер (27.11)

## 1. Кнопка LOBBY на экране смерти
- В текущем HUD v4 (`ui/ra/hud/DeathCard`) кнопка LOBBY уже подключена. Цепочка: `actions.toLobby` (ArenaBridge) → Player-атрибут `LobbyRequested` → `LobbyClient.toLobby` → Zap `LobbyRequest{play=false}` → `server/match/LobbyService.enter` (лог `[Lobby] <name> → lobby`). Это тот же путь, что у кнопки Lobby сверху и у клавиши L.
- Проверено в Play: игрок мёртв, сигнал кнопки отправлен → сервер `InLobby = true`, игрок в лобби, его место в матче занял бот. По GDD §5.2 выход в лобби во время матча разрешён: лобби — это «выход из матча».
- Старый экран `ui/arena/screens/DeathScreen.luau` (HUD v1, кнопка скрыта через `UiConfig.ShowLobbyButton = false`): TODO убран. Добавлен проп `onLobby`, `ArenaHud` передаёт туда `actions.toLobby`.
- **Вероятная причина «ничего не делает»:** карточка смерти в v4 живёт около 2 с. На нуле отсчёта RESPAWN (`MatchConfig.RespawnDelay = 2.0`) срабатывает авто-респаун (ArenaBridge, «RA C12»), и карточка вместе с LOBBY пропадает. Из них примерно 0,3 с занимает въезд кнопки. Синтетический клик мышью в Studio проверить не удалось: инструмент кликает с задержкой в несколько секунд, а это дольше, чем живёт карточка.
- **Вопрос Daniil:** оставить 2 с как в RA или не респаунить автоматически, пока курсор над LOBBY? Ещё вариант: поднять `RespawnDelay` или `AutoRespawn`. Клавиша L работает всегда.

## 2. Раскладка мобильных кнопок сохраняется в профиль
- Новый Zap-ивент не понадобился: раскладка хранится в существующих настройках профиля `PlayerData.settings`, новый раздел `controls`. Номер версии `SettingsSchema` поднят до 2: старые профили получают пустой раздел = раскладку по умолчанию. `sanitize` ограничивает данные: до 16 кнопок, x 0,02–0,98, y 0,04–0,98, scale 0,5–2, NaN и inf отбрасываются.
- `ControlLayout`: после перетаскивания или изменения размера, через 1 с без новых правок, вызывается `SettingsClient.setSection("controls", …)`. Сохраняются только кнопки, отличные от умолчания. Дальше работает обычный путь: SettingsSave → sanitize на сервере → профиль. Когда профиль загружен, раскладка применяется сама. В `SettingsClient` добавлен `setSection(section, value)`.
- Проверено в Play: отправлено `controls.throw = {0.4, 0.6, 1.3}` → сервер записал в профиль и вернул в SettingsSync (v = 2). `sanitize` отрезает мусор.
- **Чтобы проверить сохранение между сессиями в Studio:** Game Settings → Security → Enable Studio Access to API Services. Сейчас DataStore в Studio выключен, ProfileStore пишет «data will not be saved». Опубликованная игра сохраняет и без этого.

## 3. «Почему 5, а не 8»
- В матче всегда 8 участников: в Play `Participants` = 8 (7 ботов + игрок). Число 5 — это полоса топа в HUD: `MatchConfig.TopCount = 5` («как в RA»), плюс захардкоженное `math.min(5, …)` в `TopBar` и `net.zap ScoreUpdate.top[0..5]`.
- Сделано: `TopCount = 8`, `TopBar` читает `MatchConfig.TopCount`, в `net.zap` `top: ScoreEntry[0..8]`. **Zap перегенерирован** (zap 0.6.29 из rokit.toml, в облаке), обновлены `NetServer.luau` и `NetClient.luau`. В Play видны все 8 плиток (#1…#8), ошибок нет.
- **Размер сервера:** в настройках места `Players.MaxPlayers = 30`, а по GDD §5.1 нужно 8. 9-й и следующие люди играют «без места» (Roster: over capacity). Через Open Cloud поменять нельзя: нет права `universe.place:write`. **Daniil:** Creator Hub → игра → Places → Blade Arena → Server Size = 8 (или в Studio: Game Settings → Places/Permissions → Max Players = 8). Либо выдать ассистенту scope `universe.place:write` в MCP Permissions.

## 4. Скины Tactical v2 (Mummy, RoboClaw, Kraken)
- Open Cloud Assets: текстуры BA_T_Mummy (79348267055351), BA_T_RoboClaw (130275874235525) и BA_T_Kraken (134382045031944) — `Approved`, `Active`. Отклонённых нет.
- `ContentProvider:PreloadAsync`: все меши и текстуры трёх ножей `Success`. RoboClaw и Kraken в первый раз дали `Failure` — похоже, кэш Studio со времён модерации. При повторе `Success`. Кадр в Edit: модели цветные, не чёрные. Временный стенд удалён.
- Если у Daniil в его Studio они всё ещё чёрные — перезапустить Studio, сбросится кэш.

## Файлы
- Изменены: `src/client/ui/arena/screens/DeathScreen.luau`, `src/client/ui/arena/ArenaHud.luau` (одна строка), `src/client/ui/arena/mobile/ControlLayout.luau`, `src/client/settings/SettingsClient.luau`, `src/shared/settings/SettingsSchema.luau`, `src/shared/config/MatchConfig.luau`, `src/client/ui/ra/hud/TopBar.luau`, `net.zap`, `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau` (генерация), `docs/contracts.md`.
- Копии «до»: `tools/fix_v2/_old_*_pre_fix_v2.*` (BladeArena не под git).
- Place не сохранён. Play-проверка: 0 ошибок, кроме DataStore в Studio. Лок Studio держался ~58 мин (12:25–13:23), дольше лимита в 15 мин: проверка клика по LOBBY заняла много попыток. Лок освобождён.
