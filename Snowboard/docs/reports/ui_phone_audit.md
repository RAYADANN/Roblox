# UI phone audit (ui-phone-audit, 12.11)

Studio Device Emulator: viewport 749 × 381 pt, TouchEnabled = true (KeyboardEnabled тоже true — особенность эмулятора),
GuiInset 58 pt, TopbarInset: лобби Min.X = 164 pt, в заезде бывает 208 pt (кнопки Roblox слева сверху).
Проверка: Play с эмулятором, окна через `UiDevWindow`, кадры screen_capture + замеры AbsolutePosition/AbsoluteSize
(выход за экран, TextFits, кнопки < 30–44 pt, перекрытия с topbar / TouchGui / кнопками заезда).
Кадры: docs/snapshots/ui_phone_audit/shots/ (до/после).

## Проблемы

| # | Экран | Проблема | Статус | Правка |
|---|---|---|---|---|
| 1 | Все окна (PLAY, SHOP, CASH SHOP, INVENTORY, DAILY, REWARDS, SETTINGS, FREE, Offer) | Стик и JUMP Roblox (TouchGui) рисуются поверх окна (на вкладке Cash, на CLAIM, на GO!) | исправлено | UiRoot: `GuiService.TouchControlsEnabled = false`, пока открыто окно или идёт заезд/итоги |
| 2 | HUD заезда | Стик и JUMP Roblox видны поверх своего стика и JUMP | исправлено | то же (фаза Countdown/Riding/Crashed/Results) |
| 3 | HUD заезда | Cash заезда (14,12) под кнопками Roblox (topbar 0..164/208 × 0..58) | исправлено | RideHud: Cash на телефоне y 76 (≈65 pt), колонка трюков/Hype y 70 → 138 |
| 4 | HUD заезда | Свёрнутый плеер (x = topbar+8 = 214 pt) наезжал на надпись STYLE | исправлено | Theme.Music.RidePhone = {left 194, top 70}: второй ряд справа от Cash; MusicPlayer: x = L.left |
| 5 | HUD заезда | Список квестов 3 строки поверх TUCK/SWITCH/BOOST (детект «телефона» = TouchEnabled and not KeyboardEnabled) | исправлено | ProgressionHost: useIsTouch = то же правило, что UiRoot.useTouch → 1 строка сверху справа |
| 6 | HUD заезда | Шкала FWD/BACK наезжала на BRAKE на узком телефоне | исправлено | RideHud: нижний кластер сдвигается влево на max(0, 480 − dw/2) (на 844×390 — 0) |
| 7 | Лобби | Квесты (по центру) последней строкой на JUMP Roblox (−9 pt) | исправлено | ProgressionHost: на телефоне список от верха (y 72 ≈ 62 pt, под плеером): 61..282 pt, JUMP с 291 |
| 8 | Лобби | Весь HUD ×0.377: плитки 45 pt, Settings 24×22 pt, XP 7 pt, LIMITED OFFER 7–8 pt | исправлено | Canvas tall: ×1.18 на телефоне; Lobby: колонка сверху (под topbar) до Cash, Settings 100×96 (≈44 pt), XP 26 |
| 9 | Лобби | Level/Cash под кольцом стика Roblox (288 pt) | исправлено | колонка заканчивается на ≈285 pt |
| 10 | Лобби, квесты | «0/40,000» не влезал | исправлено | QuestList.num: ≥10000 → «40K» |
| 11 | Все окна | Крестик 29×29 pt | исправлено | ActionButton `hitPad` (невидимая зона), CloseButton ×1.6 ≈ 46 pt |
| 12 | INVENTORY | Вкладки 26 pt, слоты HEAD/FACE… 21 pt | исправлено | Tabs: невидимая зона +40 % высоты и на зазор |
| 13 | ROBUX SHOP Bundles, CASH SHOP Gear, INVENTORY | Названия переносились на 2-ю строку и обрезались («Lightning», «Classic», «ROOKIE») | исправлено | StrokeText: scaled в однострочной рамке не переносится, min 7 px (constraint считает экранные px) |
| 14 | PLAY | «5 START ZONES» не влезал в чип | исправлено | scaled, без переноса |
| 15 | Offer | Лента «24H ONLY!» под крестиком | исправлено | позиция (870,70) → (700,44) |
| 16 | SETTINGS | Окно ×0.46: строки 26 pt, текст 9 pt, пол-экрана пусто | исправлено | Window `phoneFit`; Settings 800×600 → ×0.64 |
| 17 | REWARDS (Playtime) | Мелко (×0.46), CLAIM 19 pt | частично | phoneFit 1140×720 → ×0.53; CLAIM ≈22 pt |
| 18 | DAILY | Подсказка внизу справа ≈8 pt | исправлено | 20 → 24, рамка 290×84 |
| 19 | INVENTORY | Окно целиком ×0.46 (размер 1295×826 по высоте), тег EQUIPPED ≈6 pt | осталось | нужна отдельная телефонная раскладка — решение Daniil |
| 20 | Neon Viper (Shop Featured/Boards, Offer) | Доска не видна — меши `AssetFetchStatus.Failure` (3 MeshPart) | осталось, не UI | роль 3d: перезалить/проверить меши NeonViper |
| 21 | HUD заезда | Колонка трюков (118..185 pt) касается верха кольца стика (165 pt) | осталось (мелко) | только когда видны трюки |

Ложные срабатывания: TextFits=false у TextScaled-надписей (текст влезает), «EQUIPPED» в статусе карточки (округление).

## Не проверено (лимит времени Studio)
- CaseOpening (рулетка кейса), экран итогов / Revive, туториал-подсказки (кроме первой «DRAG <> TURN» — норм),
  INVENTORY вкладки EFFECTS и Graphic (поверх — общие правки 12/13), ROBUX SHOP вкладки Passes/Weekly/Cash и CASH SHOP Cases/Weekly — только авто-проверка (0 проблем), без кадра.
- После последних правок (п.13 min 7 px, Settings 100×96) не было кадра — проверено замерами; повторный кадр INVENTORY/RIDER стоит снять.
- Окно 667 × 375 (самый узкий телефон) не проверялось.

## Dev
- `UiDevWindow` теперь принимает args: `"Locker|tab=Board"`, `"Shop|section=Cash"` (docs/contracts.md).
- Файлы: ui/components/{ActionButton,CloseButton,StrokeText,Tabs,Window}, ui/hud/{Canvas,Lobby,QuestList,ProgressionHost,RideHud,MusicPlayer},
  ui/{Theme,UiRoot,WindowStore}, ui/windows/{Daily,Offer,Play,Playtime,Settings,Shop/Parts}.
- Place не сохранён, ничего не загружалось. RideDevAutoStart/Armed/SkipLoading = nil. Shared не трогал.
