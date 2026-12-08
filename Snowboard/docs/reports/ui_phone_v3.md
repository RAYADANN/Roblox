# UI phone v3 (ui-phone-v3, 12.11, правки Daniil 19:08)

Копии исходников до правок: docs/snapshots/ui_phone_v3/src/. Кадров нет: screen_capture 3× таймаут (80 с, с паузой 1 мин).

## 1. Окна во весь экран
**Причина:** ScreenGui «SnowUI» (все окна App) и слой «SnowResults» (итоги) рисовались в безопасной зоне устройства:
у SnowUI ScreenInsets по умолчанию = DeviceSafeInsets, у SnowResults Layer задавал DeviceSafeInsets. Затемнение окна
обрезалось этой зоной → видимый прямоугольник с полосами сверху и по бокам. На эмуляторе 749×381 весь экран = 873×401.
**Правка:**
- `src/client/UiBoot.client.luau`: SnowUI `ScreenInsets = None` (IgnoreGuiInset = true уже был).
- `hud/Layer.luau`: проп `screenInsets`; `UiRoot`: SnowResults → `None`. HUD-слои остаются в DeviceSafeInsets.
- `components/Window.luau`: подложка (затемнение + точки) на весь экран + мягкая виньетка к краям (2 градиента InkDeep,
  прозрачность 0.45 у края → 1 в центре), без рамки. Контент (шапка, вкладки, карточки, X) — как в v2: в SafeArea
  (ниже кнопок Roblox, вне выреза). Действует для всех окон через общий Window.
**Проверка (временный предпросмотр в Play Daniil, клон ui, убран):** PLAY на 749×381 — подложка 873×401 (весь экран
вместе с вырезом), холст 470×319 pt ниже topbar, X 27×27 pt в правом верхнем углу холста.

## 2. Кнопка закрытия
`components/CloseButton.luau`: снова скруглённый квадрат — UICorner 12 (design px), внутренний светлый ободок 9;
красный градиент Theme.Button.Close, тёмная обводка, белый геометрический X по центру; место то же (правый верх холста).

## 3. Плеер «растёт при движении»
**Причина:** эмулятор Studio даёт TouchEnabled = true И KeyboardEnabled = true. `UiRoot.useTouch` при нажатии WASD
переключал touch → false: весь HUD уходил в ПК-раскладку (плеер ×0.82 → ×1 и появлялась ⏮).
**Правка:** `useTouch` — на сенсорном экране размера телефона (Theme.Tier = phone) touch остаётся true при клавиатуре.
`MusicPlayer`: вид «телефон» берётся по tier экрана (проп tier из Canvas), а не по последнему вводу.
В заезде на телефоне компактный плеер (нота + next) ещё меньше: ×0.78 (≈35 pt), чип под ним сдвинут.

## 4. Bones
`hud/BonePopups.luau`: вся стопка через UIScale по tier: телефон ×0.5 (плашки ≈24 pt вместо ≈48), планшет ×0.65,
ПК ×0.75; строк: телефон 3, ПК/планшет 4 (было 5). Позиция у левого края (телефон 16,200; ПК 28,220 design) —
центр экрана свободен; счётчик BONES и TUMBLE/AIR/FLIPS над стопкой масштабируются вместе с ней.

## Проверка / не сделано
- Studio всё время в Play Daniil (персонаж стоит в лобби ≥15 мин). Свой Play не запускал, Stop не нажимал.
  В его Play — только временный предпросмотр PLAY-окна (клон ui в PlayerScripts.Client.__ui_v3 + PlayerGui.__V3Shot),
  удалён. Dev-атрибуты не трогал (все nil). Place не сохранён. Shared не трогал.
- Нужен короткий Play после Stop (Rojo синкнет): окна, крах (Bones), WASD на эмуляторе — плеер не меняется.
- CaseOpening (своя ScreenGui, не Window) не трогал — по-прежнему в безопасной зоне.

## Файлы
src/client/UiBoot.client.luau, src/client/ui/hud/Layer.luau, src/client/ui/UiRoot.luau,
src/client/ui/components/{Window,CloseButton}.luau, src/client/ui/hud/{MusicPlayer,BonePopups}.luau
