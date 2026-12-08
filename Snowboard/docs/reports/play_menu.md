# play-menu — кнопка PLAY, выбор карты и точки старта (11.11)

Запрос Daniil (12:00): снова кнопка PLAY — бегать от края до края долго; в PLAY показать, что у карты несколько зон старта.

## Что сделано
**Лобби-HUD** (`ui/hud/PlayButton.luau`, вставка в `hud/Lobby.luau`)
- Внизу по центру крупная зелёная **PLAY!**. Это единственный блик на экране, стиль как у PLAY в ui-v2/Kart. Под кнопкой подпись «choose map & start zone».
- Справа от неё синяя **QUICK PLAY** с подписью «PEAK · Main Line»: последняя выбранная карта и линия.
- Правая середина экрана свободна под задания.
- Подсказка первых заездов «Walk to the edge» поднята над PLAY. Drop-in пешком работает как раньше.

**Окно PLAY** (`ui/windows/Play`, Registry `Play`, акцент `Theme.Windows.Play`, зелёный)
- Слева карточки карт:
  - PEAK (карта C, Zone 1);
  - SUNSET PINES (Zone 2);
  - ICE CANYON — COMING SOON, серая, с замком.
- На карточке: цвет темы, мини-хребет, чип «5 START ZONES» с метками сложности, рекорд игрока.
- Справа полоса-превью: хребет в цветах темы и пронумерованные метки старта слева направо, по метке можно нажать. Ниже 5 строк линий: знак сложности (зелёный круг, синий квадрат, красный ромб), название, EASY/MEDIUM/HARD. Рекомендуемая линия помечена золотой плашкой RECOMMENDED. Внизу «карта · линия» и **GO!**.
- Если карта закрыта, вместо GO стоит UNLOCK → окно ZONES.
- Телефон: строки 72 px дизайна (≈36 pt на 844×390), GO ≈46 pt, нажимается вся строка.
- Названия линий (атрибут `Line` DropIn → имя в игре):
  - PEAK: Cornice → Cornice Drop, Left → Left Ridge, Center → **Main Line** (рекомендуемая), Right → Right Ridge, Pillows → Pillow Field.
  - SUNSET PINES: LeftBank → Left Bank, Left → Left Pines, Center → **Main Line**, Right → Right Pines, RightBank → Right Bank.

**Сервер** (`Services/PlayService.luau`, в Boot после RunManager)
- Zap `PlayStart{zone: u8, line: string(..24)}` (C→S). Проверки по порядку:
  1. кулдаун 1.5 с и флаг занятости;
  2. профиль загружен;
  3. карта и линия есть в `PlayConfig`, карта не SOON;
  4. `EconomyConfig.ZoneOpen` (FreeZones/Unlocked);
  5. DropIn найден по атрибутам Zone+Line (запасной вариант — имя `DropIn<N>`);
  6. `RunManager.ClearForPlay`: итоги и висящий заезд закрываются молча, во время Riding/Crashed старт запрещён.
- Дальше сервер:
  - считает точку старта: за задней гранью коробки DropIn + 2 studs, луч к земле (только твёрдое), лицом по LookVector DropIn;
  - берёт свежего персонажа (после краха — нового);
  - вызывает `RequestStreamAroundAsync` и `PivotTo`;
  - вызывает `RunManager.BeginRun`: доска, Riding, RunStart с этой точкой.
- Отказ приходит как `ShopReply{action = Play, ok = false, error}`.
- `RunManager`: тело старта вынесено в `beginRun` (drop-in вызывает его же). Экспорт: `BeginRun`, `FreshCharacter`, `ClearForPlay`, `SetStarting`.

**Клиент** (`RunClient`)
- `RunClient.PlayStart(zone, line)` работает из Lobby или Results:
  1. затемнение (`Return.Play`);
  2. остановка прошлого заезда;
  3. `PlayStart`;
  4. ждём RunStart (если был крах — ждём нового персонажа);
  5. ставим тело на точку; если земля другой зоны ещё не прогрузилась, держим тело закреплённым до 3 с;
  6. скорость 18 studs/s вниз → `Ride.Start` → проявление.
- Отказ или таймаут 8 с: возврат в Lobby, сигнал `PlayFailed` (UiRoot показывает тост). Если старт шёл с экрана итогов — `Leave()` наверх.
- `QuickPlay()`, `LastStart()`, сигнал `LastStartChanged`. Последний старт запоминается и при drop-in пешком (по атрибуту `Line` DropIn).
- **AGAIN** на итогах = `PlayStart(тот же zone/line)`: сразу в заезд, без лобби.
- В Studio атрибут игрока `DevPlayStart = "2:Left"` запускает PlayStart без кликов (для проверки).

**Прочее**
- `shared/PlayConfig.luau`: карты, линии, сложности, цифры.
- `EconomyConfig.Zones[1].Name` = "PEAK" (было Bunny Slope).
- MockBridge: `PlayStart/QuickPlay/LastStart`, Unlocked учитывает FreeZones.
- Сторис: `Play_Default`, `Play_Sunset`, `Play_Soon`, `Play_Phone`.

## Проверка
- `luau-compile`: все изменённые файлы без ошибок. `zap net.zap` пересобран.
- Play ≤30 с ×3, с замком:
  - C/Center: `[Run] play Center run 1 zone 1`, через 5 с 117 studs/s, Riding.
  - Zone 2/Left, прогон 1: перелёт в X 7590, едет 34 → 91 studs/s. Было предупреждение Ride «no ground under the start» (Terrain ещё не прогрузился), после чего добавлено ожидание земли.
  - Zone 2/Left, прогон 2: без предупреждения, 40 → 87 studs/s.
- В консоли ошибок нет: только доступ к ассетам и анимациям и DataStore в Studio, к этой задаче не относятся.
- Снимки в `docs/snapshots/play-menu/`: `play_window_pc.jpg`, `play_window_phone_sunset.jpg`, `lobby_phone_play.jpg`, `zone2_left_riding.jpg`. Файлы «до» — `before/`.

## Не проверено и риски
- AGAIN после краха и QUICK PLAY кликом в Play не прогонялись: >30 с, нужен живой клик. Код идёт тем же путём, что и PLAY.
- Последний старт хранится только на сессию. Для сохранения нужно поле в Settings (zap + DataService).
- Свет SUNSET PINES при старте через PLAY в зону 2 — за visual-fix (ZoneLighting). Нужно, чтобы он реагировал и на этот перенос, а не только на ZoneTravel.
- Кэш require в Edit держит старый EconomyConfig (без FreeZones). В сторис из-за этого задано `unlockedZones = 2`.

## Изменение контрактов (для lead)
- Zap: `PlayStart`; `ShopReply.action` += `Play`.
- Новые модули: `PlayService`, `PlayConfig`, `ui/windows/Play`, `ui/hud/PlayButton`.
- API RunClient: `PlayStart`, `QuickPlay`, `LastStart`, `PlayFailed`, `LastStartChanged`.
- Builder/level: у DropIn обязательны атрибуты `Zone` + `Line`. Новые линии и карты добавляются в `PlayConfig.Maps`.

## play menu clean (18.11, ui)
Daniil: «векторная графика, нарисованная кодом, считывается как ИИ» — из окна PLAY убрана вся декоративная графика из примитивов.

**Убрано** (`src/client/ui/windows/Play/init.luau`):
- полоса-схема трассы над стартами (хребет из повёрнутых квадратов + нумерованные пины-ромбы/квадраты/кружки с ножками, кольцо выбора, замочки на пинах) — функции `Strip`, `Ridge`;
- мини-хребет (иконка гор) на карточках карт и большой хребет на панели COMING SOON;
- значки сложности (зелёный кружок / синий квадрат / красный ромб с цифрой) в строках стартов — `DiffMark`;
- узор «ползущих точек» на карточках карт, строках и панели SOON (`dots = false`). Точки фона-затемнения окна (общий `Window`) не трогал — это все окна игры.

**Осталось без изменений по смыслу:** названия карт и стартов, плашки LVL n + замок + цена Cash, COMING SOON, большой замок на закрытых картах, кольцо выбора, вспышка UNLOCKED!, GO! / UNLOCK / LOCKED, диалог покупки, тосты. Плашки RECOMMENDED в окне уже не было (снята в ui v13), возвращать не стал. Имена `Line%d` и `GoButton` не менялись — прожектор онбординга находит Main Line и GO! (проверено: позиции Line1..5 и GoButton читаются в Play).

**Компоновка:** строки стартов сразу под заголовком карты; карточки карт 190 → 150, промежуток 16; окно 1180×800 → 1180×680 (`Theme.Windows.Play.Size`); на телефоне окно вписывается по своему размеру (`phoneFit`) — строки ≈ ×1.2 крупнее (на 749×381: строка 27 → 33 pt, GO 36 → 44 pt).

**Кадры:** `shots/play_menu_before.jpg`, `shots/play_menu_after_pc.jpg`, `shots/play_menu_after_phone.jpg` (телефон — корень окна ужат до 749×381 в Play, не эмулятор; кадр обрезан до этой области).

**Проверка:** luau-compile (init.luau, Theme.luau) без ошибок, Rojo синкнул. 4 Play по ~10–15 с (UiDevWindow = Play, SkipLoading на время → nil), ошибок UI в Output нет. Профиль Daniil не менял, Shared не трогал, Place не сохранён.

**Предложение (не сделано, решает Daniil):** без схемы карточки читаются нормально, пустоты нет. Если хочется «картинки места» — превью-скриншот трассы из игры (по одному на карту, на карточке карты справа вместо мини-хребта). Это 3 загрузки картинок — только с разрешения Daniil.
