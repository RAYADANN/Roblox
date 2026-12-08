# UI phone v2 (ui-phone-v2, 12.11)

Эмулятор Daniil: 749 × 381 pt, TopbarInset (164,0)-(749,58), GuiInset 58. Кадры: docs/snapshots/ui_phone_v2/shots/,
копии исходников до правок: docs/snapshots/ui_phone_v2/src/.

## Корень проблемы окон
Все окна (общий `components/Window`) вписывались во ВЕСЬ экран: ScreenGui «SnowUI» с IgnoreGuiInset = true,
fit = min(экран / дизайн). Шапка и крестик уходили под кнопки Roblox (верхние 58 pt), края касались краёв экрана.
Плюс: AbsolutePosition у IgnoreGuiInset-GUI Roblox отдаёт со сдвигом −58 по Y (учтено в расчётах).

## Что сделано
| # | Что | Правка |
|---|---|---|
| 1 | Все окна | Новый `ui/util/SafeArea` (помощник ScreenGui «SnowSafeArea» с DeviceSafeInsets + GuiService.TopbarInset). Window вписывает холст в безопасную зону минус отступы (сверху 6, по бокам 12, снизу 8 px) и центрирует в ней; затемнение — на весь экран. Пересчёт при смене размера / TopbarInset. Замеры 749×381 (экранные pt): Shop/CashShop 64..373, INVENTORY 64..373, REWARDS 70..367, DAILY 88..349, PLAY 69..368, Offer/FREE 64..373, SETTINGS 77..360, итоги 76..361 — всё ниже topbar (58) и выше низа (381). 667×375 — по расчёту: магазин ×0.54, 638 из 643 доступных по ширине, 303 по высоте (эмулятор не переключал). |
| 2 | Крестик | `components/CloseButton` переписан: круглая красная кнопка (градиент Theme.Button.Close, тёмная обводка, светлый ободок), X из двух белых полос с тёмной обводкой точно по центру; центр на строке заголовка, 16 px от правого края холста; зона нажатия ×1.7. |
| 3 | Итоги (WIPEOUT / FINISHED) | Window `titlePlate`: заголовок на скруглённой плашке цвета окна по центру шапки (вместо звезды + текста слева); бейдж NEW RECORD справа от плашки (1010, 58); `phoneFit` 1180×760 (×0.40 вместо ×0.36). |
| 4 | Лобби HUD | Level/XP и Cash снова внизу слева (как до аудита, на ПК и телефоне); SETTINGS 100×96 → 72×68 на телефоне (≈32 pt). |
| 5 | Музыка (лобби, телефон) | Плеер ×0.82, без ⏮ (⏯ ⏭ 🔊), название 120: 256 × 42 pt вместо ~420 pt. |
| 6 | Квесты (лобби, телефон) | `hud/QuestDrawer`: язычок «QUESTS (n)» у правого края под плеером (n = невыполненные); тап — список выезжает справа (Back 0.28 с), тап по язычку или вне списка — уезжает (Quad 0.18 с). Тап «снаружи» ловится через UserInputService (без перехватчика) — стик/JUMP работают. ПК — список как был, раскрыт. Dev: атрибут LocalPlayer `UiDevQuests` = true/false (Studio). |
| 7 | Экран загрузки A | Доска на полосе прогресса убрана (`Config.BarSlider = false`, Screen создаёт её только при true). Подсказки переписаны: A/D спин, W/S флип, SPACE прыжок (зажать — заряд), E — UBER при полной HYPE, SHIFT грэб, чистое приземление, Cash за кости/кувырки, призрак рекорда, Secret Case (SECRET в пределах 10 открытий), старты за Cash в PLAY, ауры досок. |
| 8 | INVENTORY (незаконченная раскладка прошлого агента) | Проверена и оставлена: PHONE-раскладка в windows/Locker (холст 1000×550, вкладки в шапке, превью слева, сетка 3 колонки) — собирается без ошибок, окно 561×309 pt в безопасной зоне. |

Проверка: 3 Play ≤1 мин с эмулятором, ошибок UI в Output нет. Не трогал TouchControls / RideHud / TouchLayout.

## Осталось / заметки
- Бейдж NEW RECORD на кадре итогов пустой (оранжевая плашка без текста) — текст есть в дереве (Label), похоже на CanvasGroup/
  FadeIn в кадре; стоит глянуть вживую после рекорда.
- Открытый список квестов на 749×381 доходит до 329 pt и частично заходит на JUMP Roblox (291..361) — только пока открыт.
- Cash/Level снова над кольцом стика Roblox (как просил Daniil).
- Карточки магазина внизу обрезаются краем прокрутки окна (это скролл, не край экрана).

## Файлы
src/client/ui/util/SafeArea.luau (новый), src/client/ui/hud/QuestDrawer.luau (новый),
src/client/ui/components/{Window,CloseButton}.luau, src/client/ui/hud/{Lobby,MusicPlayer,ProgressionHost}.luau,
src/client/ui/windows/Results/init.luau, src/first/Loading/{Config,Screen}.luau.
Place не сохранён; SkipLoading/RideDevAutoStart/Armed = nil; Shared не трогал; временный PlayerGui.__ResV2 жил только в Play.
