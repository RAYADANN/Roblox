# UI touch v2 (ui-touch-v2, 12.11) — правки Daniil по тач-управлению заезда

Файлы: `src/client/ui/hud/TouchControls.luau`, `hud/TouchLayout.luau`, `hud/StyleScore.luau`, `hud/RideHud.luau`.
Input.luau / Shared / окна / лобби / загрузка — не трогал.

## Что сделано
1. **Справа 3 кнопки**: BOOST, TUCK/GRAB, JUMP. BRAKE, SWITCH и R (рестарт) убраны из тача. В `SetTouchInput` brake = false,
   switchPressed = nil (сигнатура та же). Стик слева без изменений. ПК-клавиши C Brake / F Switch / R Restart в KEYS оставлены
   (на ПК действия есть).
2. **Размер и дуга** (TouchLayout — единый источник, LOOK.size берётся из него): JUMP 80 design px, TUCK/BOOST 64.
   Дуга вокруг JUMP радиусом 96: TUCK под 100°, BOOST под 160°. Зона нажатия +10 px с каждой стороны, не пересекаются.
   Текст: JUMP 22, TUCK 17, BOOST 16, UBER 18; обводка 3; кольца заряда/UberWindow уменьшены (+12 / +16).
3. **Круглое заполнение**: заряд JUMP и Hype в BOOST — заливка снизу вверх внутри `CanvasGroup` + `UICorner(1,0)`
   (раньше `Frame.ClipsDescendants` — он не режет по скруглению, отсюда квадрат). «MAX!/READY!/TAP!» — 13 px внутри кнопки, снизу.
4. **WIPEOUT** — это не HUD, а заголовок окна итогов `windows/Results/init.luau` (`title = "WIPEOUT!"`, общий `components/Window`:
   иконка-звезда + текст без плашки слева сверху). Это зона агента окон (работает параллельно) — НЕ правил.
   Предложение: заголовок итогов на скруглённой плашке-ленте по центру (как NEW RECORD), headerSize ~48 на телефоне;
   в Studio вызвать крах не удалось (Ride.ForceCrash из консоли не сработал), кадра окна нет.
5. **STYLE по центру**: было — «STYLE» в фиксированной коробке 30 % (выравнивание вправо) + число в 70 % (влево) → группа
   «STYLE 0» уезжала влево. Стало — ряд с авто-шириной [STYLE][число] в UIListLayout по центру; «+N» висит справа от числа
   и ряд не двигает. Плюс поправка на несимметричную безопасную зону (вырез камеры с одной стороны): `useCentreShift`
   в RideHud сдвигает верхний центр (STYLE / комбо / название трюка) на (центр экрана − центр safe area) / scale, ±80 max;
   на симметричных экранах = 0.
6. RideHud: сдвиг нижнего кластера скорости bShift 480 → 344 (BRAKE больше нет, левый край кнопок = dw − 198).
7. Туториал v2: TutorialHint берёт позиции/размеры из TouchLayout → подсказки JUMP/BOOST указывают на новые места.
   Подсказок SWITCH/BRAKE в туториале не было (POINT: Stick, Jump, Stick, Stick, Boost) — удалять нечего.

## Проверка (1 Play, эмулятор телефона 749 × 381 pt, scale 0.86)
- Ошибок скриптов в Output нет.
- JUMP 68.8 pt, TUCK 55.0 pt, BOOST 55.0 pt. JUMP: 31 pt от правого края, 27 pt от низа.
  Расстояния центров: JUMP–TUCK 83 pt, JUMP–BOOST 82 pt, TUCK–BOOST 82 pt (сумма радиусов 62 / 62 / 55) — не перекрываются.
- BRAKE / SWITCH / R в PlayerGui нет.
- STYLE: группа 340.1…408.9 pt → центр 374.5 = центр экрана 374.5. Сдвиг safe area = 0 (эмулятор симметричный).
- Hype 55 % → заливка BOOST круглая (кадр ui_touch_v2_ride, 1 попытка, успешно).
- В конце: RideDevAutoStart / Armed / SkipLoading = nil; Place не сохранён.

## Для Daniil
- Проверить на телефоне: удобство дуги, читаемость BOOST поверх белой заливки Hype.
- Решить по WIPEOUT (см. п. 4) — передать агенту окон.
