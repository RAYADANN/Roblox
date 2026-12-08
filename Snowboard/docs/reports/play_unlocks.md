# play_unlocks — открытия карт и стартов за Cash (11.11, правки Daniil 18:19)

## Что сделано
**1. Прогрессия открытий.** Цены в `EconomyConfig.StartUnlocks`, таблица и расчёт — `docs/economy.md`, раздел «Открытия карт/зон».

| Карта | Старты по порядку открытия |
|---|---|
| PEAK | Main Line бесплатно → Left Ridge 6 000 → Right Ridge 15 000 → Cornice Drop 250 000 (LVL 20) → Pillow Field 450 000 (LVL 30) |
| SUNSET PINES (карта + Main Line) | 120 000 (LVL 10) → Left Pines 50 000 → Right Pines 90 000 → Left Bank 350 000 (LVL 25) → Right Bank 600 000 (LVL 35) |

- Порядок открытия: лёгкие старты → средние → сложные. Открыть можно только следующий. Первый старт SUNSET PINES — это покупка карты.
- «Участок 3 стоит 150 000» — старая покупка подъёмника для Ice Canyon (`EconomyConfig.Zones[3]`, окно ZONES). Карта ICE CANYON — COMING SOON, не продаётся.

**Сервер** (источник правды)
- Zap `UnlockStart{zone, line}` (C→S). `ShopReply.action` += `UnlockStart`, `id = "zone:line"`, `amount` = цена или сколько не хватает (при LevelLow — нужный уровень).
- `EconomyService.buyStart`, проверки по порядку:
  1. кулдаун;
  2. профиль загружен;
  3. старт есть в списке;
  4. старт ещё не открыт (иначе `Owned`);
  5. старт следующий по порядку (иначе `Locked`);
  6. уровень (иначе `LevelLow`);
  7. Cash (иначе `NoCash`).
- После проверок: списание, `Data.Starts[zone] = номер`. Первый старт карты ставит `UnlockedZones`. Старый `UnlockZone` для карт 1–2 покупает их первый старт.
- Профиль v4 (`DataVersion = 4`), поле `Starts` (ключ — номер карты строкой). Миграция: у профилей v3 и старше открыт только PEAK Main Line, `UnlockedZones = 1`. Битые значения приводятся к допустимым рамкам.
- `FreeZones = {[1] = true}`: SUNSET PINES больше не бесплатна.
- `PlayService` не пускает на закрытую карту или старт (`Locked`). Drop-in пешком (`RunManager.onRunStartReq`) проверяет атрибут `Line` у DropIn и тоже не пускает.
- `PlayerDataSync.starts[zone]`. DevAction `Zones.All` открывает все старты.

**Клиент**
- `Store.StartsOpen(zone)` / `Store.StartOpen(zone, line)`, `RunClient.UnlockStart(zone, line)`, сигнал `RunClient.StartLocked(zone, line)`.
- PLAY / QUICK PLAY / AGAIN на закрытый старт и шаг на закрытый DropIn открывают окно PLAY на этом старте.
- `ZoneLocked` теперь тоже открывает PLAY, а не ZONES.

**UI в меню PLAY** (`windows/Play/init.luau` + новый `windows/Play/Unlock.luau`)
- Закрытая строка старта:
  - имя приглушено;
  - справа «[LVL n] замок купюра цена»;
  - плашка LVL золотая, если уровень уже есть, и серая, если нет;
  - цена зелёная, если хватает Cash, и серая, если нет.
- Метка на полосе-превью получает маленький замок. Закрытая карта: замок, цена и LVL вместо рекорда.
- Кнопка внизу в зависимости от выбранного старта:
  - старт открыт — **GO!**;
  - старт следующий, уровень есть, Cash хватает — зелёная **[купюра] 6,000** с подписью UNLOCK / UNLOCK MAP, с бликом. Нажатие открывает подтверждение «UNLOCK START? / UNLOCK MAP?» с кнопками CANCEL / UNLOCK;
  - не хватает Cash — серая кнопка с ценой, тост «Need N more Cash»;
  - мал уровень — серая «LVL n», тост «Reach level n to unlock»;
  - старт не следующий — серая LOCKED, подпись и тост «Unlock <следующий> first».
- После ответа сервера: вспышка на строке (и на карточке карты, если куплена карта), замок увеличивается, поворачивается и тает, всплывает «UNLOCKED!», кнопка сменяется на GO! с поп-анимацией. Тост «<Line> unlocked!».

**2. Круглая обводка выбора.** Раньше кольцо-UIStroke попадало в Content-фрейм Plate, у которого нет UICorner, и выходило квадратным. Теперь это отдельный фрейм с UICorner того же радиуса, что у плашки: карточка 22, строка 16, метка — круг.

**3. «Walk to the edge to drop in»** убрана полностью, вместе с мировым маркером «DROP IN». `hud/DropInHint.luau` вынесен из src в `docs/snapshots/play_unlocks/removed/`: удалять файлы в папке запрещено. В `hud/Lobby.luau` ссылок на него нет.

## Проверка
- `luau-compile`: все изменённые файлы без ошибок. Zap пересобран (`~/zapbin/zap net.zap`). Rojo подтянул всё, `DropInHint` в Studio исчез.
- Edit, сторис на свежем клоне Shared (5 состояний):
  - свежий профиль;
  - карта закрыта, Cash не хватает;
  - телефон, LVL мал;
  - всё открыто;
  - диалог подтверждения.
- Тексты и кнопки верные. Кольца выбора: 4 из 4 с UICorner, квадратных 0.
- В диалоге нажат UNLOCK (мок-сервер): Cash 180 000 → 60 000, `starts[2] = 1`, на экране «UNLOCKED!» ×2 (строка и карточка), через 1.6 с — GO!.
- Play ≤30 с (~25 с):
  - DevPlayStart «1:Left» на закрытый старт: клиент не стартовал (`false`);
  - `UnlockStart 1:Right` вне очереди → `Locked`;
  - Cash.Add (10 000) → `UnlockStart 1:Left` → Cash 4 000, лог `[Economy] unlocked start 1:Left (#2) for 6000`;
  - DevPlayStart «1:Left» → `[Run] play Left run 1 zone 1`, через 6 с скорость 124 studs/s.
- В консоли ошибок нет: только SslConnectFail и DataStore в Studio.
- После Stop: RideDevAutoStart/Armed = nil. Временные объекты удалены, Place не сохранён.
- **Кадров нет**: screen_capture не работает («Target is not reachable», затем таймаут 80 с). Папка `docs/snapshots/play_unlocks/shots/` пуста. Посмотреть в Hoarcekat: `Play_Locked_Fresh`, `Play_Locked_Map`, `Play_Locked_Phone`, `Play_Unlock_Confirm`, а также обновлённые `Play_Default/Sunset/Phone/Soon`.

## Не проверено и риски
- Тач в Play и анимация вживую: видны только в сторис по дереву. Нужен взгляд Daniil.
- Звук покупки: `Audio/Sfx` (зона sound) играет Purchase только на BuyBoard/UnlockZone/Robux. Нужно добавить `r.action == "UnlockStart"` — передать sound-агенту.
- Окно ZONES (старый подъёмник) осталось, но из PLAY больше не открывается. Если на него ведёт плитка в лобби, цена SUNSET PINES там = 120 000, а покупка идёт тем же путём, что и в PLAY.
- `windows/Play/init.luau` — 675 строк (было 542). Части про открытия вынесены в `Unlock.luau`, но файл всё равно больше нормы ~300 строк.
- Снимки «до»: `docs/snapshots/play_unlocks/before/`.

## Изменение контрактов (для lead)
- Zap: `UnlockStart{zone: u8, line: string(..24)}`, `PlayerDataSync.starts: u8[..8]`, `ShopReply.action` += `UnlockStart`.
- Профиль: `DataVersion 4`, `Data.Starts`. API: `DataService.StartsOpen/StartOpen/StartsNet`; `EconomyConfig.StartUnlocks/StartIndex/StartOpen/DefaultStarts`.
- Клиент: `Store.StartsOpen/StartOpen`, `RunClient.UnlockStart`, `RunClient.StartLocked`.
- Builder/level: у DropIn атрибут `Line` теперь влияет на доступ. Новая линия без записи в `StartUnlocks` закрыта.
