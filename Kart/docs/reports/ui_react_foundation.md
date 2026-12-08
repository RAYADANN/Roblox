# Отчёт ui-react — фундамент React-UI + Инвентарь, 07.11

## Итог
- UI на React-Lua: один корень `ReactRoblox.createRoot` в ScreenGui **`KartUI`** (PlayerGui, DisplayOrder 21, IgnoreGuiInset,
  ZIndexBehavior **Sibling**), стартует `src/client/KartUI.client.luau`.
- **Инвентарь переведён на React** (`src/client/ui/windows/Inventory`). Плитка Inventory в лобби открывает его через `WindowStore`.
- Проверено в Play (≈30 с): окно открывается, вкладки переключаются без общего скролла, EQUIP машины → `SelectedCar=OldTaxi`,
  EQUIP скилла при полной колоде → режим выбора слота → слот 2 → сервер `Deck=MachineGun,Shotgun,HomingRockets,BlackHole`.
  Ошибок скриптов нет (только чужие звуки/ассеты). Скриншоты: `docs/reports/shots/ui_react_inventory_karts.jpg`, `..._skills.jpg`.

## Как устроен фундамент (`src/client/ui`)
```
KartUI.client.luau            ScreenGui KartUI + root: PlayerDataProvider(PlayerState, Net.Equip) → App
ui/App.luau                   рендерит ОДНО открытое окно из WindowStore (Registry), держит его до конца анимации закрытия,
                              прячет KartLobby / KartHUD / CombatHud пока окно открыто; даёт WindowContext
ui/WindowStore.luau           обычный модуль (без React): open(id, args) / close(id?) / toggle / get / isOpen / changed (Signal)
                              — открыто только одно окно; open другого заменяет текущее
ui/windows/Registry.luau      id окна → компонент
ui/windows/Inventory/         init (окно), Items (данные + сортировка), Preview, Page, ItemCard, DeckRow
ui/context/                   WindowContext (open/close/current/args/id/accent/fade/openLegacy),
                              PlayerDataContext + PlayerDataProvider (данные игрока + equip, оптимистично)
ui/hooks/                     useTheme, useWindows, usePlayerData, useHoverPress, useShine, useAppear, useTween, useFx
ui/components/                Window, Tabs, Card, ActionButton, PriceButton, CloseButton, RarityFrame, Badge, StrokeText,
                              Dots, Shine, ItemViewport
ui/util/                      FxClock (один Heartbeat на всё), Style (шрифт, редкости, виды кнопок), ItemModels (3D машин/скиллов)
```
- **Тема**: `src/shared/UiTheme.luau` — палитра/Motion/Shine как были + новый **`UiTheme.Windows`** (акцент каждого окна):
  RobuxShop — сине-фиолетовый; CoinShop — зелёно-золотой; Inventory — бирюзовый; Settings — тёмно-синий компактный (760×560);
  Rewards — розово-оранжевый (1100×700). Поля: `Title, Pill, Panel, Edge, Glow, Size, Layout`.
  `useTheme()` → `{ T = UiTheme, S = Style, accent }` — внутри `Window` accent = цвет этого окна.
- **Масштаб**: окно рисуется в дизайн-пикселях (`accent.Size`, инвентарь 1295×826 как магазин), UIScale = min(экранW/W, экранH/H).
- **Анимации**: открытие как у магазина (0.92→1 Back 0.34 с + затемнение), закрытие 0.14 с; `fade` (1→0 при закрытии) из контекста —
  карточки/панели гаснут вместе с окном. Карточки появляются по очереди (`useAppear`), страница вкладки въезжает справа 16 px.
- **FxClock**: блики, ползущие точки, вращение модели, радуга Mythic, пульс «надето» — все на ОДНОМ Heartbeat; задачи живут пока
  компонент смонтирован → закрытое окно ничего не стоит. Вращается только одна модель (превью).
- **Данные**: `usePlayerData()` → `{ data, equip(kind, id, slot?) }`. data = последний PlayerDataSync (coins, vip, equippedKart,
  ownedKarts, ownedCards, deck, ownedKillFx, equippedKillFx, kills, matches). equip меняет локальную копию сразу и шлёт
  `Net.Equip.Fire`; ответный PlayerDataSync всё перезаписывает (отказ сервера откатит).
- **Старые окна**: `useWindows().openLegacy("KartShop")` — открыть ещё не переведённое окно-шаблон (Robux-магазин).

## Как сделать новое окно (для следующих агентов)
1. `src/client/ui/windows/<Name>/init.luau` — компонент, props `{ args, visible, onClosed }`:
   ```lua
   return function(props)
       local windows = useWindows()
       return e(Window, { id = "<Name>", title = "SETTINGS", visible = props.visible, onClosed = props.onClosed,
           onClose = function() windows.close("<Name>") end }, { Body = e(Body, props.args) })
   end
   ```
   Тело кладётся в дизайн-пикселях канвы; верх-лево 440×112 занят заголовком, X — справа сверху.
2. Зарегистрировать в `ui/windows/Registry.luau`; акцент уже есть в `UiTheme.Windows` (поменять/добавить там).
3. Открыть откуда угодно: `require(Client.ui.WindowStore).open("<Name>", args)`.
4. Цвета только из `useTheme()` (accent для «своего» цвета окна, Style.Rarity* для редкостей) — не хардкодить.
5. Стори: `src/ui/stories/<Name>.story.luau` → `return require(script.Parent.mount).window("<Name>", args, MockData.player)`.
6. HUD (не окно) — отдельный компонент рядом с App в том же корне (не через WindowStore).

## Компоненты
| Компонент | Что делает |
|---|---|
| Window | затемнение + крупные точки, канва со скейлом, заголовок (NEED_ICON + title в accent.Title), X, открытие/закрытие, контекст accent/fade |
| Tabs | пилюли (горизонт. или `vertical`), пилюля в accent.Pill с точками и бликом едет к активной |
| Card | карточка редкости: градиент, обвод (Mythic радуга), точки, блик, hover 1.03 с запасом 12 px по краям, замок, «надето» (пульс-свечение + EQUIPPED), выбрано (белое кольцо), поочерёдное появление |
| ActionButton | градиентная кнопка (buy/equip/equipped/locked/shop/close/gift) с hover/press/release, опц. блик и иконка |
| PriceButton | ActionButton + иконка валюты (NEED_ICON_Coin / NEED_ICON_Robux) + цена с запятыми |
| CloseButton | красный X магазина |
| RarityFrame | UIStroke в тёмном тоне редкости, Mythic — вращающаяся радуга |
| Badge | `ribbon` — красная лента POPULAR; `tag` — зелёный EQUIPPED |
| StrokeText | текст FredokaOne с обводкой; fixed/scaled/autoX |
| Dots / Shine | ползущий тайл точек Daniil / проход блика (на FxClock) |
| ItemViewport | ViewportFrame с машиной/скиллом; без модели — буквы + NEED_ICON; `spin` только для одной модели |
| Хуки | useHoverPress, useShine, useAppear, useTween (число с easing Back/Quad/Quint), useFx (dots/spin/rotate/pulse), useTheme, useWindows, usePlayerData |

## Инвентарь — правки Daniil
- Вкладка показывает **только свою страницу** (Karts 8 и Kill Effects 8 — без скролла; Skills 24 — скролл только внутри сетки скиллов).
  Смена вкладки — короткий въезд страницы + поочерёдное появление карточек; превью переключается на надетый предмет вкладки.
- **Надетое**: в сетке — пульсирующее зелёное свечение + рамка + метка EQUIPPED, кнопка EQUIPPED; на Skills сверху строка
  **YOUR DECK** (4 слота с номерами). Превью: метка EQUIPPED / «IN DECK · N».
- **EQUIP скилла при полной колоде** → кнопка «PICK A SLOT», слоты пульсируют с REPLACE, тап по слоту = Equip в этот слот
  (сервер принимает `slot`). Повторное нажатие EQUIP или выбор другого предмета — отмена. (Моё решение, раньше молча вытеснялся слот 1.)
- **Сортировка**: Mythic → Legendary → Epic → Rare → Common, внутри — купленные раньше, потом по имени.
- Сохранено: превью слева с вращающейся моделью (22°/с), замки, EQUIP, GET IN SHOP (закрывает инвентарь → открывает KartShop).

## Перенесено / удалено
- `src/client/KartInventory.client.luau`, `KartInventoryView.luau` → `dev/_to_delete/*.old`.
- В place: `StarterGui.KartInventory` → `ServerStorage._to_delete.KartInventory_old_0611` — **Daniil: Ctrl+S**.
- Лобби: в `KartLobby.client.luau` только обработчик плитки Inventory (→ WindowStore). KartShop, KartDeath, Hud/*, сервер не трогал.
- Стори `KartInventory*.story` теперь React (`Screens.Inventory` → `mount.window`), `MockData.player` вместо мока вью.
- Копии до правок: `docs/snapshots/react_inv_0711/`.

## Слабые места / вопросы
- Иконок нет: NEED_ICON_Inventory (заголовок), NEED_ICON_<KillFx> (у эффектов буквы), NEED_ICON_Coin/Robux (PriceButton).
- Если игрок умирает в матче с открытым инвентарём, экран KartDeath виден под затемнением (его не прятал — не мой файл, может сломать респавн).
  Вопрос к lead/Daniil: открывать инвентарь только в лобби или прятать KartDeath тоже?
- Studio кэширует упавший require в командной строке — для проверок в Edit клонировал ui в ReplicatedStorage._UITest (удалён).
  Rojo синкал все новые файлы (src/client, src/ui) — перезапуск rojo serve не нужен.
- Hoarcekat-окно может быть ZIndexBehavior Global — `mount.window` на время стори ставит Sibling и возвращает обратно.
