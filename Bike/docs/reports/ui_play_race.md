# UI: окно PLAY v2 + экраны RACE (ui, 14.11.2026)

Только код в файлах, Studio не трогал (занята). Ничего в Studio/Hoarcekat не открывалось — **визуально не проверено**.
Синтаксис всех изменённых/новых файлов проверен `luau-compile` + `luau-analyze` (неизвестных глобалов нет).

## 1. Окно PLAY v2 — 3 варианта раскладки FREERIDE (выбирает Daniil)
Стиль — тот же кит (Window / Plate / Tabs / ActionButton / FadeIn, зелёный акцент PLAY). Сверху вкладки **FREERIDE / RACE**.
Схема карты V2 «Веер-коса» нарисована UI-примитивами (`windows/Play/Scheme.luau`, без картинок): лес → каньон, сосны, слои
песчаника, река, арена-финиш с шахматкой, купол LOBBY, дуга DropIn с номерными пинами старта (метки сложности:
зелёный круг / синий квадрат / красный ромб — как у MTB-трасс), 5 линий кривыми (Catmull-Rom), белая точка-райдер
бежит по выбранной линии (живость). Линии слева направо: ROCK GARDEN (red) · NORTH SHORE (blue) · FLOW (green, главная,
RECOMMENDED) · DIRT JUMPS (blue) · SLOPESTYLE (red) — сверено с V2_top.png и variants.md.

| | Раскладка | Главное действие |
|---|---|---|
| **A «MAP + CARD»** | схема сверху-вниз слева (470×646), справа большая карточка линии: цветная полоса, номер+имя, EASY/MEDIUM/HARD, RECOMMENDED, характер, теги, YOUR BEST, RIDE TIME | DROP IN во всю ширину карточки (блик) |
| **B «BIG MAP + CAROUSEL»** | схема «на боку» во всю ширину (лобби слева, пины столбиком), снизу карусель ‹ пред · ТЕКУЩАЯ · след › (по кругу, слайд-анимация) | DROP IN в текущей карточке справа внизу |
| **C «TRAIL LIST»** | вертикальный список 5 трасс (как табло байк-парка), у каждой миниатюра схемы с подсвеченной своей линией; выбранная строка раскрывается: большая миниатюра с райдером, характер, теги, рекорд | DROP IN в раскрытой строке |

Во всех: play_unlocks сохранены (закрытый старт → цена/LVL, DROP IN → UNLOCK → подтверждение → вспышка «UNLOCKED»).
**Переключить:** `src/client/ui/windows/Play/init.luau` → `local UI_VARIANT = "A"` (или `PlayConfig.UiVariant = "B"`,
если coder-systems добавит; в сторис — `args.variant`). PlayConfig я не трогал (файл coder-systems).

RACE-вкладка (одна для всех вариантов, `Play/RaceTab.luau`): DOWNHILL RACE + схема трассы FLOW с номерами ворот
(кол-во из RaceTrack.Gates), 2 пада QUICK (6) / BIG (10) с точками мест и «bots fill up to 4» (тап = к паду), 3 шага
«STAND IN A PAD / 3-2-1-GO! / TRICKS = BOOST», REWARDS BY PLACE (RaceConfig.PlaceRewards, места 1–4: Cash + XP),
YOUR RACES (WINS / PODIUMS / BEST TIME из PlayerDataSync.race), **FIND RACE** (блик) → `RunClient.Race.GoToPads(pad)`, окно закрывается.

## 2. Экраны гонки (`src/client/ui/hud/Race/*`)
- **RaceCountdown** — 3 стартовых огня (по одному краснеют, на GO все зелёные), «GET READY · N RIDERS», цифра влетает
  2.2→1 с наклоном + кольцо-волна, GO! зелёный, держится ~0.7 с и гаснет.
- **RaceHud** — верх-центр оставлен райдеру (STYLE/комбо/трюк = Boost), гоночная колонка справа (где был run Cash):
  МЕСТО «2nd / 6» в цвете места (золото/серебро/бронза) с «поп» при смене + плашка «+1.4 s to 1st» / LEADER / FINISHED;
  TIME + GATE N/M с сегментом на каждые ворота (следующие мигают); «RACE CLOSES IN 0:32» после первого финиша;
  список участников (как QuestList): бейдж места, имя, BOT, отставание/время/DNF, «я» подсвечен. Телефон: время+ворота
  одной пилюлей слева сверху (слот Cash), список = топ-3 + я. MISSED CHECKPOINT: красный баннер «Go back through gate N»
  + стрелка, поворачивается к воротам (угол от камеры к gatePos каждый кадр).
- **RaceResults** — окно (рамка как Results, золотой акцент `Theme.Windows.RaceResults`): таблица мест (до 10), моё
  место крупно (корона за 1-е), YOUR TIME + best + NEW BEST!, награды PLACE / TRICKS / XP с докруткой,
  кнопки RACE AGAIN (блик) · FREERIDE · LOBBY.
- **RaceHost** — подключение к `RunClient.Race` (контракт «Race»): Started / Countdown / StateChanged / GatePassed /
  MissedChanged / Finished / Results / Ended; Time(), Info(), NextGate(), Leave(), GoToPads(). Всё nil-safe.
- **Билборд пада** — `src/client/ui/world/RacePads.luau`: клиент ищет Part с тегом `RacePad`, локально выключает
  серверный `PadSign` и ставит свой: «QUICK RACE», крупно **`RACE · 2/6 · 0:03`**, точки мест, подпись STAND HERE TO RACE /
  STEP IN TO JOIN / YOU'RE IN!; цвет: синий ждёт, зелёный идёт таймер, золото — полный. Данные — QueueChanged + атрибуты
  Pad/Size/Label. Серверу ничего менять не нужно (его PadSign остаётся запасным).

## 3. Интеграция (мои файлы UI)
- `UiRoot.luau`: слои «SnowRace» (DisplayOrder 7, HUD+отсчёт) и «SnowRaceResults» (23); знаки падов; обычное окно
  Results не показывается, если идёт гонка (`RaceStyle.Active()` = Race.Active() или атрибут Mode == "Race").
- `RideHud.luau`: в гонке скрыты run Cash / прогресс-бар / призрак. `ProgressionHost.luau`: в гонке нет списка квестов.
- `Bridge.luau`: `Bridge.Cfg.Race` = RaceConfig (опционально). `Theme.luau`: `Windows.RaceResults`.
- Сторис-мок: `MockBridge` — `Run.Race` (сигналы/заглушки), `Cfg.Race` (реальный RaceConfig, если есть).

## 4. Сторис Hoarcekat (`src/ui/stories`, 25 шт.)
Play_V2_A / _Phone / _Unlock · Play_V2_B / _Phone / _LevelLow · Play_V2_C / _Phone / _Fresh · Play_Race / _Phone / _Fresh ·
Race_Countdown / _Phone · Race_Hud / _Leader / _Missed / _Big10 / _Phone / _Missed_Phone · Race_Results_Win / _4th /
_Phone / _DNF · Race_PadSigns. Фабрики — в конце `Screens.luau` (Screens.RaceHud / RaceCountdown / RaceResults / RacePads).

## 5. Допущения и что НЕ проверено
- **Ничего не открывалось в Studio**: возможны наезды текста/элементов, особенно телефон (окно ×0.40 на 844×390,
  как прежнее PLAY; пины в B — шаг 63 px дизайна) и правая колонка HUD на телефоне (рядом BOOST/кнопки, музыка).
- **PlayConfig ещё со сноубордными Id/названиями** (Cornice/Left/Center/Right/Pillows, карты PEAK/SUNSET PINES). UI
  сопоставляет линии V2 по Id (RockGarden/NorthShore/Flow/DirtJumps/Slopestyle — регистр/пробелы не важны), иначе **по
  порядку слева направо** и берёт имена/сложность из `Play/V2.luau`. Нужно coder-systems: переименовать Id и Name в
  PlayConfig + EconomyConfig.StartUnlocks; по желанию поле `Char` (характер). FREERIDE берёт первую карту без Soon.
- Рекорд на карточке — `Store.LineRecord(zone, id)`, если coder-systems добавит; сейчас рекорд всей зоны (одинаков для всех линий).
- Время спуска «~1:16» — из схемы V2 при 100 st/s (variants.md), не из игры.
- RaceState.gap трактую как секунды до лидера; RACE AGAIN = Leave + GoToPads(прошлый пад).
- Стрелка MISSED считается от `workspace.CurrentCamera` к gatePos; `Race.Crashed(seconds)` («респаун через») не выведен.
- Старые сторис Play_Default/Play_Locked_* открывают новое окно (вариант A), их смысл (2 карты) устарел.
- Снапшот исходных файлов до правок: `docs/snapshots/ui-play-race/` (+ `Screens_added_part.luau` = добавленный кусок Screens).
