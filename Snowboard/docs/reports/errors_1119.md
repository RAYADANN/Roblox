# errors-1119 — разбор Error Report (V9, 19.11)

UiRoot:328 PopupAfterRuns — починил лид, не трогал.

| # | Ошибка | Причина | Что сделано |
|---|---|---|---|
| 1 | Client `[Ride.Board] board model has no parts` ×88 | В place `StreamingEnabled = true`. Сервер вешает `character.Board` (BoardService.Attach), а модель приходила клиенту раньше своих деталей (или детали терялись локально после краха). Ride.Board видел пустую модель, возвращал nil → у игрока не было своей сварки доски (серверная доска «догоняла» позже/висела) | Сервер: модель доски `ModelStreamingMode = PersistentPerPlayer` + `AddPersistentPlayer(владелец)` (для статуй — `Atomic`): доска и все детали приходят одним куском и всегда у владельца. Клиент (страховка): пустую серверную модель заполняет локальной копией той же доски (уже в масштабе), поздние серверные детали прячет; лог один раз за сессию, без warn |
| 2 | Server `[BoardCustom] no asset …Deck_Sunset_Stripes` | Конфиг на неё не ссылается. Игрок выбрал только крепления → код ищет деку по умолчанию `Deck_<Доска>_Stripes`; у Sunset её нет (есть только Splash/Synthwave). Сработал штатный фолбэк «доска + крепления сверху», warn — лишний | Дека по умолчанию ищется тихо (warn только если игрок выбрал графику, а ассета нет). **Для 3d (не делал):** `Deck_Stripes` есть только у Rookie и Pine — для чистых креплений нужны `Deck_<Board>_Stripes` у Glacier/Sunset/Thunder/Aurora/Phoenix/Comet (сейчас крепления встают поверх вшитых в меш) |
| 3 | Client `attempt to index nil with 'WaitForChild'` + React `SchedulerHostConfig.default:116` | Проверил все вызовы `:WaitForChild` в src/client, src/shared, src/first, Packages и скриптах place. Небезопасного вызова у nil нет: все `WaitForChild` с таймаутом стоят под pcall/проверкой. Ошибка внутри работы React, но в текущем коде компонентов такого вызова нет. Скорее всего, это код V9, который уже переписали сегодня (Daily/Playtime/FreeReward/ClaimSfx/CaseOpening/Onboarding правились 19.11) | Код не менял, чтобы не гадать. Нужен стек из Error Report: раскрыть ошибку → строка Script/Line. С ним починю точечно |
| 4 | `[Loading] LOADING THE MOUNTAIN: StreamingEnabled is false…` / `Player is disconnecting` | ReplicatedFirst стартует до репликации свойств Workspace → StreamingEnabled на миг читается как false; отключение игрока посреди запроса → исключение → warn | Preloader: ждёт `game:IsLoaded()` (≤ StreamTimeout); при StreamingEnabled = false запрос не шлёт; запрос под pcall; «disconnect»/«StreamingEnabled» и вышедший игрок — без warn |
| 5 | `no workspace.Lobby — 2D screen stays` ×3; `timeout: letting the player in…` ×44 | Lobby = Persistent (~950 деталей), ждём 15 с — на очень слабом соединении не успевает → штатный фолбэк (2D-экран до конца, вход без облёта). Timeout = 20 с: потом пускаем, догрузка идёт в фоне (воркеры Preloader не останавливаются) | Оставил как есть. 20 с — нормально (дольше — уходят с экрана загрузки, короче — больше «серых» ассетов). Кат-сцена не ломается: при таймауте `loaded()` = true → облёт → вход. В Studio сейчас: лобби 6.5 с, вход 18.4 с |
| 6a | `play: no RunStart in 8 s` ×6 | (1) сервер молча игнорировал PlayStart при кулдауне 1.5 с / занятости → клиент 8 с в затемнении; (2) респаун ≤6 с + стрим ≤4 с на сервере > 8 с клиента → опоздавший RunStart клиент уже не принимал (рассинхрон: сервер «едет», клиент в лобби) | Кулдаун/занятость → отказ `Busy` сразу (тост «Can't start right now»). `PlayConfig.ReplyTimeout` 8 → 12 с; сервер не начинает заезд позже `ReplyTimeout − ReplyMargin (1.5)`, а отвечает отказом |
| 6b | `no RunResult — back to the top` ×3 | Сервер молча игнорирует RunEnd, если заезд уже закрыт (таймаут Deadline, отмена, профиль не загружен) или пакет потерян | Безвредно: клиентский фолбэк через 8 с возвращает наверх — так и задумано. Не менял |
| 6c | `return: no character at LobbyReturn in 3 s` ×1 | Медленный респаун после краха | Безвредно: затемнение снимается, камера потом догоняет. Не менял |
| 6d | `[Ride.Controller] no ground under the start` ×5 | PLAY в другую точку: Terrain у клиента не догрузился за GroundWait 3 с (стрим только опросом) | В onRunStart клиент сам вызывает `RequestStreamAroundAsync(точка старта, GroundWait)` до опроса земли. Если не успело — прежний безопасный фолбэк: старт в воздухе с приземлением |
| 7 | `[Run] suspicious … cash 2506–2721 > ceiling 2500`, `combo points 6930 > 6821/10s`, `stunts … > caps` ×~20 | Множители (x2 Cash, VIP) применяются ПОСЛЕ проверки (RunManager), они ни при чём. Ложные срабатывания из-за устаревших потолков: 2500 придуман под трассу 1290 м без трюков падения, а трасса участка 1 сейчас 13 667 studs ≈ 3827 м. Порог комбо 600 очк/с + 1000 не вмещает один Uber-воздух в начале заезда. Время падения берётся из двух пакетов → разброс задержки | См. расчёт ниже |
| 8 | `could not fetch`, `DnsResolve`, `HTTP 502`, `Timedout`, `Failed to load animation with sanitized ID` (V4) | Сетевые ошибки CDN Roblox на стороне клиента; анимации — со старых серверов V4 | Безвредны, не меняли. Отдельно в Studio: `rbxassetid://203785492 Asset type does not match` (×6, не из src — объект в place; старое) и `failed assets: 108` при загрузке. На игру не влияют, можно почистить позже |

## Расчёт античита (п. 7)

Каждая часть денег уже обрезана своим потолком: дистанция ≤ трасса × 1.04 и ≤ maxSpeed × time; кости: каждая один раз, скорость ≤ потолка; трюки падения ≤ времени падения; пикапы ≤ числа пикапов трассы; финиш только по правилам. Поэтому общий потолок — это сумма максимумов частей:

`CashCeiling = max(EconomyConfig.MaxCashPerRun[zone], 1.05 × (трасса × 1.04 × 0.28 × 0.5 + пикапы × 5 + FinishBonus[zone] + кости 912 + трюки падения 960))`

- кости max = Σ Base × Mult × 3 = 912; трюки падения max = Tumble 600 + Air 8 × 20 + Flips 20 × 10 = 960.
- Участок 1: 1990 + 280 + 300 + 912 + 960 = 4442 → **4664** (было 2500). Участок 2: **4565**. Участок 3 (заглушка 6000 studs): **6000** (конфиг).
- Финиш и кости/трюки не бывают в одном заезде, поэтому потолок с запасом. Чит упирается в потолки частей раньше.
- Комбо: `MaxPointsPerSecond` 600 → 900, `PointsSlack` 1000 → 8000 (один максимальный воздух: Uber 3400 + off-axis 1080 ≈ 3250 + грэб/BigAir). Для 10-секундного заезда потолок 6821 → 16 730; `MaxPointsPerCombo` 25 000 и `Combo.MaxCashPerRun` не трогал. Проверка: 2 комбо по 25 000 × 10 за 10 с → срезано (`combo points 50000 > 16730`).
- Трюки падения: запас на задержку ×2 (crashT = crashElapsed + 5 с, потолок MaxSeconds + 5); `MaxFlipsPerSecond` 2.5 → 4. Абсолютные потолки (600 м / 8 с / 20 оборотов) прежние.
- Множители x2/VIP/бусты, как и раньше, × после проверки.

## Файлы
- src/server/Services/BoardService.luau — streaming mode доски.
- src/client/Ride/Board.luau — заполнение пустой серверной доски.
- src/server/Util/BoardCustom.luau — тихий фолбэк деки по умолчанию.
- src/first/Loading/Preloader.luau — стрим без ложных warn.
- src/server/Services/PlayService.luau, src/shared/PlayConfig.luau — отказ вместо молчания, ReplyTimeout 12, ReplyMargin.
- src/client/RunClient/init.luau — RequestStreamAroundAsync у точки старта.
- src/server/Services/RunValidate.luau (CashCeiling, запас трюков), src/shared/EconomyConfig.luau (комбо, флипы, комментарий).

## Проверка
luau-compile OK (9 файлов), Rojo синкнул (сверено по Source в Studio). Edit: RunValidate на примерах выше. 1 Play ~30 с без SkipLoading: загрузка → облёт → лобби (18.4 с), серверный Attach Sunset + Binding_Carbon → `PersistentPerPlayer`, 2 детали, warn BoardCustom нет, новых ошибок в Output нет. SkipLoading/RideDevAutoStart/Armed = nil, профиль не менял, Place не сохранён.
