# ui-fix 06.11 — 12 правок Daniil (магазин, лобби, HUD)

Ничего не загружалось в Roblox. KartInventory и плитку Inventory в лобби не трогал. Копии до правок:
файлы — `docs/snapshots/ui_fix_0611/src/`, инстансы — `ServerStorage.UiFix0611_backup` (KartShop, KartLobby, KartDeath).
Source в Studio = файлы (Rojo), проверено. Play 1 раз (~25 с): магазин открывается/закрывается, точки и вкладки
работают, лобби и экран смерти получают новые тайлы; ошибок от UI нет (в Output только чужие звуки/ассеты).

Скриншоты: `docs/reports/shots/ui_fix_0611_shop_top.jpg`, `ui_fix_0611_shop_bottom.jpg`, `ui_fix_0611_lobby_feed.jpg`
(лобби + боевой HUD из мок-данных стори, свежие модули).

| # | Правка | Что сделано |
|---|---|---|
| 1 | Точки на всех карточках, крупнее | `DotsMask/Dots` (текстура 82527333109471) теперь в Body **всех** карточек: Game Pass, Bundle, Case, Coins ×3. TileSize 72 → **260** (и у пилюли, и у фона Dim: было 200). Шаг точки ≈ 31 px референса — как в видео. Анимация ползания подхватывает новые точки сама. |
| 2 | Hover вылезал за рамки | Масштаб карточки при наведении 1.04 → **1.03** (атрибут `CardHoverScale` на KartShop, по умолч. `UiTheme.Motion.CardHoverScale`). Scroll шире на 10 px влево (x 298, w 890), секции сдвинуты на +10 — вид тот же, слева теперь 23 px запаса. |
| 3 | VIP наверх, «Game Passes» | Порядок: Game Passes, Bundles, Cases, Coins (вкладки и секции). Текст вкладки и заголовка — «Game Passes», цвет заголовка оранжевый из видео. Внутренние имена оставил `Tab_VIP / Section_VIP` и `Open:Fire("VIP")` — на них завязаны код, стори и ProductConfig. Пилюля вкладки — яркий оранжевый (250,170,70) вместо оливкового. |
| 4 | Bundle как все | Заголовок «Bundles» с линией, как у Cases/Coins («~ Limited ~» убран). Карточка — градиент Blue из видео (голубой → фиолетовый), обводка тёмно-фиолетовая 3 px, тёмная виньетка скрыта (Visible=false), точки. |
| 5 | Game Pass карточка яркая | Градиент Orange («Gamepasses» видео: жёлто-оранжевый), обводка тёмно-коричневая 3 px, свечение за картом светлое, «VIP Pass» белый→кремовый с коричневой обводкой, «+VIP Kart» светлый. Пульс рамки работает как раньше. |
| 6 | «Ends in» в стиле лент | Красная лента как POPULAR / BEST VALUE (тот же цвет, край, шрифт, 17 px) в правом верхнем углу Bundle и Case: «ENDS IN 1D 21H» (`Card_1.Badge.Text`, атрибут Timer). Старые EndsIn/LimitedTime скрыты, не удалены. Кейс — ярко-красный градиент (255,138,112 → 222,52,62), обводка 3 px. |
| 7 | Coins: Robux и цена мелкие | Иконка 25 → 39 px, цена 26 → 33 px (те же доли высоты кнопки, что у остальных кнопок цены). |
| 8 | Портреты 1–3 без выделения | `Hud/Board.luau`: у всех мест тёмная плитка и белый «#N» (золото/серебро/бронза убраны). Своя рамка «я» и корона KING остались. В скрытой копии лобби сняты атрибуты Place1..3Color (и в сборщике). |
| 9 | Килфид белый | `Hud/Feed.luau`: убийца слева и жертва справа — белые, иконка оружия по центру. Рамка своей строки (золото/красная) осталась — это не ник. |
| 10 | Точки крупнее везде | Лобби (Shop, Settings, Rewards, PLAY) и экран смерти (Revenge, Respawn): новый `UiTheme.FitDots` ставит TileSize = 260 × масштаб окна магазина (как в магазине, пересчёт при смене экрана). Inventory-плитка пропущена. HUD-студы (`Ui.Stud`: портреты, иконка килфида, карточка, подиум) ×2.5 (`AT.StudScale`). |
| 11 | Голубая звезда уровня | **Не найдена.** Проверил все 94 rbxassetid из AnimeTycoon (src/client/ui/*, rbxlx) по превью — голубой звезды нет; в place Kart и в декалях аккаунта тоже нет. `NEED_ICON_LevelStar` остался. Нужен id звезды от Daniil. |
| 12 | Robux и цена налезали (офферы) | В `Offers.Offer1..3` (OldPrice и Price) текст начинается на 3 % правее иконки и кончается на 96 % рамки (TextScaled чуть уменьшает «899» вместо выхода за край экрана). То же — блоком в конце `tools/lobby_hud_build.luau`. |

## Файлы
- `src/client/KartShopView.luau`, `src/client/KartShop.client.luau` — hover 1.03, комментарии порядка секций.
- `src/shared/UiTheme.luau` — `Motion.CardHoverScale`, `DotsRef`, `FitDots()`.
- `src/client/Hud/Board.luau`, `Feed.luau`, `Ui.luau`, `Theme.luau` (`AT.StudScale`).
- `src/client/KartLobby.client.luau`, `src/client/KartDeath.client.luau` — вызов FitDots.
- `src/ui/stories/Screens.luau`, `src/ui/MockData.luau` — стори лобби/смерти зовут FitDots, порядок секций магазина.
- `tools/shop_build.luau` — блок «fix pass (ui-fix 06.11)» перед `gui.Parent = SG` (FORCE=false не трогал); `tools/lobby_hud_build.luau` — без Place-цветов + блок офферов.
- Инстансы в place правились точечно тем же кодом.

## Заметки
- В Play в PlayerGui две копии KartDeath (одна от StarterGui, вторую держит скрипт) — было и до меня, на вид не влияет; стоит глянуть кодеру.
- Кэш require в Edit (Hoarcekat/командная строка) держит старые модули: стори покажут правки после перезапуска плагина/Studio.
- **Daniil: Ctrl+S** — KartShop/KartLobby живут только в place.
