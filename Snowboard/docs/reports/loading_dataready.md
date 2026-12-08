# loading-dataready (19.11) — экран загрузки ждёт профиль

## Баг
Экран загрузки отпускал в лобби по ассетам/таймауту (16 с), профиль (ProfileStore) приходил позже → PlayService отвечал
`NotLoaded`, игрок видел «Could not reach the start». В аналитике PlayOpen приходил раньше LobbyControl.

## Что сделано
**Сервер — `src/server/Services/DataService.luau`**
- Атрибуты игрока: `DataState` = `Loading` → `Ready` | `Failed` (ProfileStore не загрузил → Kick) | `Ended` (сессия кончилась → Kick);
  `DataReady = true` — через Heartbeat после отправки снимка данных (Zap шлёт пачкой), при конце сессии → nil.
- Studio-only: `workspace.DevDataDelay = N` — задержка загрузки профиля на N с (≤120). После теста → nil.

**Экран загрузки — `src/first/Loading/`**
- `init.client.luau`: условие выхода = ассеты (или Timeout 20 с) **И** `DataReady`; в 2D-пути ещё и персонаж (до `CharWait` 10 с).
  В кат-сцене подлёт к игроку тоже только после DataReady. Таймаута на профиль нет: полоса ≤ 95 %,
  статус «LOADING YOUR PROFILE» (ассеты готовы) → после 30 с «STILL LOADING YOUR PROFILE...»; `DataState=Failed` →
  «COULD NOT LOAD YOUR PROFILE - PLEASE REJOIN». Лог `[Loading] profile ready at X s`.
- `Config.luau`: `DataSlow` 30, `DataCap` 0.95, `CharWait` 10, тексты `Config.Text`.
- `Overlay.luau`: строка статуса над полосой кат-сцены (пусто, пока профиль не задерживается).
- Кат-сцена: если лобби не застримилось за 15 с — остаётся 2D-экран (как было), выход по тому же условию.

**UI / клиент**
- Новый хук `src/client/ui/hooks/useDataReady.luau`. PLAY (HUD) — «LOADING...» без нажатия; GO в окне PLAY — серый
  «LOADING...»; AGAIN — серый, пока нет DataReady.
- `RunClient.PlayStart`: без DataReady PLAY не шлётся → тост «Loading your profile...» и автоповтор старта после DataReady
  (один раз). Ответ сервера `NotLoaded` → то же (повтор один раз). AGAIN без профиля не уходит в RequestRun.
- `UiRoot`: тосты PLAY по реальной причине: NotLoaded «Loading your profile...», Busy «Can't start right now — try again»,
  Timeout «Connection is slow — try again», NoTrack/BadId «This start is not available — pick another», прочее
  «Could not start the run — try again». ERR.NotLoaded для покупок → «Loading your profile...».
- Покупки отдельными серыми кнопками НЕ делал (их десятки): защищены тем, что UI теперь монтируется только после
  DataReady, а сервер на NotLoaded отвечает тостом «Loading your profile...».

**Аналитика — `src/client/AnalyticsHooks.luau`**
- Loading + Spawned (LoadingDone / LobbyControl) уходят строго до первого окна (`lobbySteps()` перед `Window`) — причина
  «LobbyControl skipped, closed by PlayOpen» (UI открывал PLAY раньше, чем поток дожидался персонажа) убрана.
- Сервер и так держит шаги в очереди до Joined → порядок Joined → LoadingDone → LobbyControl.

**Контракт**: `docs/contracts.md`, раздел «Экран загрузки» — пункт «Профиль игрока».

## Проверка
- `luau-compile` — 11 файлов без ошибок; Rojo синкнул (сверка исходников в Edit).
- 1 Play (~45 с) с `DevDataDelay = 25`, без SkipLoading. Лог:
  `[Data] DevDataDelay … held 25.0 s` → лобби застримилось 6.0 с, пролёт с 6.2 с и крутился до профиля →
  `[Data] loaded` → `onboarding 1 Joined` → `2 LoadingDone` → `[Loading] profile ready at 25.1 s` →
  `[Loading] done in 28.0 s, cutscene` → `UI ready` → `3 LobbyControl`. PLAY (DevPlayStart 1:Center) через 1.5 с после
  входа — сразу заезд (`press→Riding 0.50 s`), без NotLoaded. (PlayOpen «skipped, closed by Go» — только потому, что
  тест стартовал dev-атрибутом без меню.)
- Не проверено запуском: ветки «STILL LOADING…» (>30 с), Failed, автоповтор после NotLoaded (нужен SkipLoading) —
  проверены чтением кода.
- `DevDataDelay`/SkipLoading/RideDevAutoStart/Armed = nil; Shared не трогал; профиль не менял (заезд прерван Stop);
  Place не сохранён.
- Отдельно (не моё): `rbxassetid://203785492` — «Asset type does not match» ×6 в предзагрузке.
