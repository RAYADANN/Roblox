# Отчёт ui-inv — окно инвентаря KartInventory, 06.11

## Что сделано
- **`StarterGui.KartInventory`** (новый, собран `tools/inventory_build.luau`, живёт в place → **Daniil: Ctrl+S**).
  ScreenGui: Enabled=false, IgnoreGuiInset, DisplayOrder 21, ResetOnSpawn=false. Внутри `Open` / `Close` / `Equip` (BindableEvent),
  `Dim{Dots}`, `Window` 1295×826 px (как магазин) + `UIScale = min(экранW/1295, экранH/826)`:
  `Head{NEED_ICON_Inventory, Title «INVENTORY»}`, `Tabs{Pill, Tab_Karts|Skills|KillFx{Hover, Label}}`, `Close{Button}`,
  `Preview{Appear, Body{Stage{Spot, Floor, View, Glyph, Lock}, Rarity, Equipped, Name, Sub, Desc, Equip, Shine, Flash}}`,
  `Scroll{Content{Section_<Id>{Header{Title, Line, Count}}}}`, `Templates{Card_Template}`.
- **`src/client/KartInventoryView.luau`** (новый) — вся логика окна, `View.Mount(gui, opts)` (как KartShopView, для игры и сторей).
- **`src/client/KartInventory.client.luau`** (новый) — Mount + данные из `PlayerState` + `Open`/`Close` + превью в Studio
  (атрибут workspace `InventoryPreview` = true).
- **Лобби** `src/client/KartLobby.client.luau` — только обработчик плиток: плитка Inventory → `PlayerGui.KartInventory.Open:Fire()`.
- **Стори**: `src/ui/stories/KartInventory`, `KartInventory_Skills`, `KartInventory_KillFx` (`Screens.Inventory(section)`),
  `MockData.inventorySections`.
- KartShop, Hud/*, UiTheme не трогал. В Roblox ничего не загружалось.

## Чем отличается от магазина (решение ui-inv)
1. **Вкладки — горизонтальные пилюли сверху** над сеткой (в магазине — колонка слева). Пилюля так же «тянется» к новой вкладке и сжимается, меняет цвет.
2. **Слева — большая панель предпросмотра** выбранного предмета: фон в цвете редкости, крупные точки, тёмная «сцена»
   со светлым пятном и тенью-полом, **ViewportFrame с медленно вращающейся машиной** (22°/с) или 3D-моделью скилла
   (та же, что в HUD, `Hud/Icons`). Для Kill Effects — заглушка-буквы + `NEED_ICON_KillFxPreview`.
   Под моделью — тег редкости, бейдж EQUIPPED, имя, класс/тип, описание и большая кнопка **EQUIP / EQUIPPED / GET IN SHOP**.
   При открытии панель въезжает слева (Quint) + проявляется; при смене предмета — «поп» 0.96→1 (Back) + белая вспышка + имя подпрыгивает.
3. **Карточки появляются без наклона** (в магазине — с наклоном): подъём 24 px + scale 0.88→1 (Back) + fade, шаг 0.035 с.
   Причина: повёрнутый GuiObject **не обрезается ScrollingFrame'ом** — с наклоном карточки на миг рисовались поверх вкладок (поймал на скриншоте).
4. Карточки окрашены **по редкости** (градиент светлее→цвет→темнее, тёмная обводка того же цвета), у Mythic — вращающаяся радужная обводка.

## Как устроено
- **Сетка**: 4 колонки, карточка 190×250 (shell 206×266 = поле 8 px). Отступ в скролле 3 px по бокам.
  **Hover 1.03** (атрибут `CardHoverScale`) + белая обводка — с полем 8 px увеличенная карточка остаётся внутри скролла, ничего не обрезается.
- **Карточка**: картинка (ViewportFrame машины / модели скилла; Kill Effect — буквы + `NEED_ICON_KillFx`), имя, редкость, кнопка
  EQUIP (зелёная) / EQUIPPED (сине-серая) / LOCKED (серая). Отметка **EQUIPPED** — зелёная плашка в углу (появляется «попом»).
  **Не куплено**: затемнение 0.45 + замок (иконка Daniil из AnimeTycoon `index.lock`, rbxassetid://91544679228500), кнопка LOCKED.
  Выбранная карточка — белое кольцо. Тап (не протяжка скролла, <12 px) — показать в предпросмотре.
- **Сортировка**: сначала купленные, потом редкость (Mythic → Common), потом порядок конфига.
- **Счётчик** «купленные/всего» справа в заголовке секции: Karts 4/8, Skills **12/24**, Kill Effects 3/8 (мок).
- **Общий скролл** со всеми секциями, клик по вкладке — плавная прокрутка 0.3 с, ручной скролл подсвечивает вкладку.
  При клике по вкладке предпросмотр переключается на надетый предмет этой секции.
- **Точки** `rbxassetid://82527333109471` **крупнее магазина ≈1.75×**: Dim — тайл 140 (магазин 80), карточки/пилюля — 120 (магазин 72),
  панель — 140. Ползут по диагонали, как в магазине.
- **Блики**: по пилюле, панели, большой кнопке EQUIP и по карточкам (на карточках пауза длиннее на 2 с). Кнопки на карточках без блика —
  «идл» только у главной кнопки экрана.
- **Открытие/закрытие** — как магазин: окно 0.92→1 (Back 0.34 с), затемнение и точки проявляются; закрытие 0.14 с.
  Скрывает KartLobby / KartHUD / CombatHud, при закрытии возвращает.
- Все ручки — атрибуты на ScreenGui (читаются вживую): DotsSpeed, DotsCardSpeed, DotsAngle, ShineTime, ShinePauseMin/Max, ShineStagger,
  OpenTime, OpenScaleFrom, CloseTime, CardInTime, CardStagger (0.035), HoverScale, PressScale, **CardHoverScale** (1.03),
  **PreviewSpin** (22 °/с), **MythicSpeed** (60 °/с).

## Данные
- Из `PlayerState` (PlayerDataSync): `equippedKart`, `ownedKarts`, `ownedKillFx` (если не пусто), `coins`.
- **Мок** (`KartInventoryView.MockState / KartRarity / KillFx`): купленные скиллы (12 из 24), колода (= `CardConfig.DefaultDeck`),
  надетый Kill Effect, редкость машин (в KartConfig её нет), список Kill Effects (8 шт., конфига нет).
- **EQUIP** сейчас: меняет локальное состояние (окно сразу показывает EQUIPPED), печатает
  `[Inventory] Equip <Kart|Skill|KillFx> <id> — server event Equip not made yet (coder), local only` и шлёт `KartInventory.Equip:Fire(kind, id)`.
  Скилл при полной колоде (4) вытесняет самый старый слот (моё решение).
- Не куплено → большая кнопка **GET IN SHOP**: закрывает инвентарь и открывает `KartShop`.

## Нужно от coder (net.zap / конфиги)
1. `event Equip = { from: Client, type: Reliable, call: ManyAsync, data: struct { kind: enum { Kart, Skill, KillFx }, id: string.utf8(..64), slot: u8(..3)? } }` —
   сервер проверяет владение, пишет PlayerData и шлёт PlayerDataSync.
2. В `PlayerDataSync` добавить: `ownedCards: string[..64]`, `deck: string.utf8(..32)[..8]`, `equippedKillFx: string.utf8(..64)`.
3. `KartConfig.Cars[*].Rarity` (сейчас мок `KartInventoryView.KartRarity`) и, по желанию, `DisplayName`.
4. Конфиг Kill Effects `Shared/KillFxConfig.luau` (id, Name, Rarity, Description) — UI возьмёт оттуда вместо мока `View.KillFx`.
5. Подключить: в `KartInventory.client.luau` заменить мок на поля синка и слушать `gui.Equip` → `Net.Equip.Fire(...)`.

## Проверка
- Play ~25 с, 1 раз (`InventoryPreview`): окно открылось, KartLobby скрыт, секции разложены (Karts y=6, Skills y=618, KillFx y=2294,
  canvas 2924), счётчики 1/8 · 12/24 · 3/8 (в Play у профиля куплен только GoKart), **ошибок и warning'ов нет** (кроме чужих звуков/ассетов).
  Окно Studio в Play было свёрнуто (ViewportSize 1×1), поэтому анимации и кадр смотрел в Edit (твины подменены мгновенными).
- Скриншоты (Edit, story-монтирование): `docs/reports/shots/ui_inventory_karts.jpg` (вкладка Karts, предпросмотр Old Taxi, замки, Mythic-радуга),
  `docs/reports/shots/ui_inventory_skills.jpg` (вкладка Skills 12/24, колода EQUIPPED, предпросмотр Hollow Void). **На skills-кадре вверху —
  баг до исправления**: карточки Karts с наклоном рисовались поверх вкладок (см. «Чем отличается», п.3). Исправлено, повторный кадр снять не удалось:
  `screen_capture` перестал отвечать (окно Studio не отрисовывается).
- Source в Studio = файлы побайтно (View 35436, client 1892, KartLobby 8116, MockData 3862, Screens 6119, стори 175/197/184).
  **Внимание:** Rojo не синкает `src/ui` (не перезапущен после добавления узла UI, см. ui_stories.md) — MockData/Screens/стори положил в Studio руками.
  Билдер запускал через временный модуль (перенесён в `dev/_to_delete/_InvTmp_0611`, `dev/_to_delete/InvBuildTmp_0611.luau`).
- **Не проверено вживую** (MCP не кликает): клик по плитке Inventory в лобби, hover, клик по вкладкам и EQUIP.
  **Daniil, ~1 мин:** Play → лобби → Inventory; покликай Karts → Skills → Kill Effects; наведи на карточку (не должна вылезать);
  выбери другую машину → EQUIP (в Output строка `[Inventory] Equip …`); выбери замок → GET IN SHOP; X.

## Решения ui-inv (Daniil спал)
- Отличие от магазина: вкладки сверху + панель предпросмотра слева + появление без наклона (см. выше).
- Цвета карточек — палитра редкости игры (`Hud/Theme.Rarity`), градиент выводится из неё, UiTheme не менял.
- Редкость машин (мок): GoKart, PizzaScooter — Common; OldTaxi, PoliceCruiser — Rare; GarbageTruck, MiniTank — Epic; UFOHover — Legendary; OfficeChairRacer — Mythic.
- Kill Effects (мок, 8): Classic Boom, Confetti Pop (C), Coin Burst, Ice Shatter (R), Thunder Strike, Ghost Rise (E), Dragon Flame (L), Galaxy Rift (M).
- Замок — иконка Daniil из AnimeTycoon (уже загружена, ничего не грузил).
- Полная колода: новый скилл вытесняет самый старый.

## NEED_ICON_*
- `NEED_ICON_Inventory` (логотип у заголовка; кандидат — AnimeTycoon `hud.index` rbxassetid://122095334435743, записан в атрибут Candidate).
- `NEED_ICON_KillFx` на каждой карточке Kill Effect (атрибут NeedIcon = `KillFx_<id>`) и `NEED_ICON_KillFxPreview` в панели.

## Слабые места
1. Kill Effects без иконок/превью — только буквы. Лучше всего будет короткое зацикленное видео/анимация эффекта в панели (задача vfx).
2. Каждое открытие пересоздаёт ~40 ViewportFrame с моделями машин (150–370 деталей) — на слабых телефонах может дать подлагивание
   на первом кадре; если будет заметно — кэшировать карточки между открытиями.
3. В магазине у карточек остался наклон при появлении → та же проблема «рисуются поверх вкладок/за пределами скролла» (передать ui-агенту магазина).

## Файлы
- новые: `tools/inventory_build.luau`, `src/client/KartInventoryView.luau`, `src/client/KartInventory.client.luau`,
  `src/ui/stories/KartInventory*.story.luau` (3), `docs/reports/shots/ui_inventory_*.jpg` (2);
- изменены: `src/client/KartLobby.client.luau` (обработчик плиток), `src/ui/MockData.luau`, `src/ui/stories/Screens.luau`;
- копии до правок: `docs/snapshots/inventory_0611/`.
