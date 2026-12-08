# ui v1: весь интерфейс Snowboard в стиле Kart
09.11 · ui. Стиль и компоненты взяты из `Kart/src/client/ui` (UiTheme, Window, Card, Plate, ActionButton, Tabs, Panel, Dots, Shine, хуки Flipper-подобной анимации на FxClock) и переделаны под доски. Иконки — только уже существующие ассеты Daniil из Kart (корзина, рюкзак, шестерёнка, календарь, звезда, огонь, купюры, Robux, замок, корона, череп). **В Roblox ничего не загружалось.**

## Проверка
- В Edit (только чтение): `loadstring` всех 56 скриптов UI без ошибок. Каждый экран смонтирован в React на клоне модулей с заглушкой данных: Boards, Shop, Daily, Zones, Settings, Results, Lobby, RideHud (ПК и телефон), TouchControls, BonePopups, Countdown. Ошибок нет.
- **Play ~15 с** (замок ui 23:32–23:45): `[Snowboard] UI ready`, ошибок UI в консоли нет. Созданы SnowUI, SnowLobby (106 инстансов), SnowToast, SnowTopRiders (табло нашло ScreenPlane). DAILY открылся сам при входе. BOARDS открывается и рисует все 8 карточек и превью. Place не сохранял.
- Скриншоты: `docs/reports/shots/ui_daily.jpg`, `docs/reports/shots/ui_boards.jpg`. **HUD заезда и итоги в Play не снимал**: старт заезда за 20 с не уложить. Они проверены только монтированием. Нужен прогон Daniil (LobbyStart → заезд → крах).

## Экраны
| Экран | Что на нём | Файл |
|---|---|---|
| HUD заезда | сверху полоса прогресса трассы (ромб = я, синяя метка = призрак); DISTANCE м и TIME; плашка GHOST −1.2s (зелёная) / +0.8s (красная); Cash заезда (растёт с пульсом, кости включены); скорость крупно внизу по центру, MPH, цвет при жёлтой/красной зоне; вертикальная полоса баланса (зелёная зона по Stability доски, жёлтая, красная, белая стрелка Lean, FWD/BACK, тряска в жёлтой и сильнее в красной, «BALANCE!»); тег TUCK; на ПК подсказки клавиш A D / W S / Shift / R | `hud/RideHud.luau`, `hud/useRide.luau` |
| Отсчёт | 3-2-1-GO! крупно, удар масштабом 1.8→1 с наклоном, GO зелёный | `hud/Countdown.luau` |
| Тач | левые 40% экрана — динамический горизонтальный стик; справа — вертикальная зона LEAN (палец вверх = FWD); над ней круглая TUCK (удержание); маленькая R вверху справа. Центр свободен. Встроенный тач-UI coder-ride выключен через `Input.SetBuiltinTouchUi(false)` | `hud/TouchControls.luau` |
| Кости | «CRACK! Left Femur +$24»: выскакивает с отскоком и наклоном, стопка до 5, живёт 2.6 с; во время краха над стопкой счётчик «N BONES $X» с черепом | `hud/BonePopups.luau` |
| Итоги | окно Kart без X: WIPEOUT! / FINISHED!, лента NEW RECORD! / NEW BEST TIME!, плитки DISTANCE / TIME / TOP SPEED (числа докручиваются, «Best:»), список BROKEN BONES ×N с суммами, разбор Cash (дистанция / кости / снежинки / финиш, бейдж x2), TOTAL крупно, AGAIN (главная кнопка, блик) и LOBBY; `SetResultsUi(true)` | `windows/Results` |
| Лобби-HUD | раскладка лобби Kart: плитки 2×2 BOARDS / SHOP / DAILY / ZONES (красные бейджи «!»: награда готова, хватает на участок), Cash снизу слева (докручивается, клик = SHOP→Cash), шестерёнка SETTINGS, PLAY! по центру внизу (единственный блик экрана) + имя участка | `hud/Lobby.luau` |
| BOARDS | 8 карточек 4×2 (доска в ViewportFrame, ИМЯ и РЕДКОСТЬ крупно, цена / OWNED / EQUIPPED, зелёное свечение у надетой); справа превью: крутящаяся доска, имя, плашка редкости, полоски MAX SPEED (mph) / STABILITY / GRIP, кнопка BUY с ценой / EQUIP / EQUIPPED / GET VIP / GET IN SHOP. Купленная доска сразу надевается | `windows/Boards` |
| ZONES | 3 высокие карточки: ZONE N, имя, EASY/MEDIUM/HARD, ступенчатая «гора» из плиток, рекорд, замок; RIDE / цена подъёмника / «Unlock … first». Открывается сам по `ZoneLocked` с пульсирующей рамкой | `windows/Zones` |
| SHOP (Robux) | 1:1 с KartShop: слева SHOP + вертикальные табы с бегущей пилюлей, справа одна прокрутка разделов (заголовок + линия, карточки 269×317, точки, блик, зелёная кнопка с Robux, красные ленты POPULAR / BEST VALUE / LEGENDARY). Game Passes: x2 Cash 149, VIP 249, Comet 399; Cash: 2,500 / 12,000 / 40,000 | `windows/Shop` |
| DAILY | календарь Kart: дни 1–6 сеткой 3×2, день 7 высокий золотой, состояния claimed / today (пульс + блик) / future, STREAK x/7, CLAIM или «COME BACK IN hh:mm:ss». Открывается сам при входе, если награда готова | `windows/Daily` |
| SETTINGS | Tilt Sensitivity 50–150%, Hide Ghost, Music, Sounds | `windows/Settings` |
| Табло TOP RIDERS | клиентский SurfaceGui на `Lobby.LeaderBoard.LeaderBoardFrame.ScreenPlane` (заглушку builder «Screen» прячу локально): табы участков 1–3 (клик; авто-смена каждые 8 с), топ-10 в две колонки, медали 1–3, время у прошедших / метры, моя строка подсвечена | `world/LeaderBoard.luau` |
| Тосты | ответы магазина (`Store.ShopReply`): «Glacier is yours!», «Need 1,200 more Cash», «+300 Cash!», «Off the track!» | `components/Toast.luau` |

Анимации — как в Kart: появление окон 0.92→1 Back, поочерёдное появление карточек и плиток, нажатие 0.93 + отскок, наведение 1.05, бегущие точки, блики, докрутка чисел с пульсом.
Адаптив по UI_ADAPTIVITY: один UIScale на канвас (HUD 1280×720 по тирам, лобби 1920×1010 по высоте, окна по 1295×826). Тир влияет только на структуру (тач / подсказки клавиш). На телефоне Cash заезда переезжает влево, полоса баланса стоит левее зоны наклона и сжимается на низких экранах.

## Файлы (только моя зона)
`src/client/UiBoot.client.luau` — точка входа (ScreenGui SnowUI + слои SnowLobby / SnowRide / SnowResults / SnowToast, табло, применение настроек, превью `workspace.WindowPreview = "Boards"`).
`src/client/ui/`: `Theme` (копия Kart UiTheme + палитра 5 редкостей как на boards_sheet, HUD-цвета, акценты окон, ViewportLayout), `Bridge` (единственная связь с RunClient / Store / Ride / конфигами), `App`, `UiRoot`, `WindowStore`, `SettingsStore`, `components/*` (из Kart + `BoardView`, `CountUp`, `Toast`), `hooks/*` (из Kart + `useStore`, `useSignal`, `usePhase`), `util/{FxClock,Style}`, `hud/*`, `windows/*`, `world/LeaderBoard`. `src/ui` не трогал.

## Решения ui (может пересмотреть Daniil)
- Скорость в **mph**, как в SKI и Broken Bones (англоязычная аудитория). Дистанция в метрах.
- Цвета редкостей: Common серый, Uncommon зелёный, Rare синий, Epic фиолетовый, Legendary оранжевый — как на превью досок 3d.
- Иконка BOARDS = рюкзак (Inventory из Kart), ZONES = звезда (Level из Kart): своих иконок «доска» и «гора» у Daniil нет. **Нужны 2 иконки от Daniil**, если хочет точнее.
- Отставание от призрака считается в UI: проекция модели `workspace.RideGhost` на линию TrackNode (второй `Ride.Track`) и сравнение истории прогресса.

## Нужно от других
- **coder-systems**:
  1. Сохранение настроек в профиль (поля `Settings{TiltSensitivity, HideGhost, MusicVolume, SfxVolume}` + событие SaveSettings). Сейчас они живут только в сессии и в атрибутах `Setting_*` игрока.
  2. Опционально: `RunClient.GhostDelta()` / длина трассы в `RunStart`, чтобы не дублировать расчёт.
  3. Кнопка AGAIN после краха: проверить, что `Again()` из фазы Results стартует сразу (по коду должно).
- **coder-ride**: `Setting_TiltSensitivity` для клавиатуры и геймпада (тач уже учитывает). Сейчас тач-стик и зона наклона в UI работают в design-px (90 px = полный наклон × чувствительность).
- **3d / lead**: модели `ReplicatedStorage.Assets.Boards.<Id>`. Пока их нет, превью в магазине — Part-доски цвета редкости (Rare+ с неоновой полосой). Когда модели появятся, `BoardView` возьмёт их сам.
- **sound**: SoundGroup `SoundService.Music` и `SoundService.Sfx`, к ним привязаны ползунки громкости. Звуки кнопок (клик, покупка, CRACK, отсчёт) пока не назначены.
- **vfx**: конфетти / сияние на NEW RECORD и вспышка при CRACK (`Fx.Record` и `Fx.BoneBreak` уже вызываются coder-systems).
- **builder**: табло — FixedSize 585×335 на ScreenPlane. Его SurfaceGui «Screen» прячу у клиента, не удаляю.
- **Daniil**: ID Robux-товаров в `EconomyConfig.Robux`. Пока ID = 0, в Studio покупка выдаёт товар бесплатно через `RunClient.Dev`, вне Studio показывает тост «Coming soon!».

## Риски
- Код не запускался в Play: возможны ошибки, которые видны только в реальной игре (позиции тач-зон относительно GuiInset, табло при StreamingEnabled ждёт лобби до 60 с).
- Расчёт отставания от призрака зависит от имени модели `RideGhost` (coder-ride) и от TrackNode участка.

## greenHalf/Danger (10.11, small-fix-1)
Снимки: `docs/snapshots/small-fix-1/useRide.luau`, `RideHud.luau`. Studio не трогал.
- `useRide`: `green` обновляется каждый кадр из `Ride.GetState().greenHalf` (nil → прежнее значение по доске); новый binding `danger` (атрибут character `Danger`, запасной вариант `GetState().danger`; в фазе Crashed = 0).
- `RideHud.Balance`: тряска шкалы растёт на `+6·Danger`; плашка шкалы краснеет до 55 % по мере роста Danger. Раскладка и стиль не менялись.
- Не проверено в Play.

## Stories (Hoarcekat, 10.11)
**Как открыть:** плагин Hoarcekat в Studio (Edit) → дерево `ReplicatedStorage.UI.stories` → любая `*.story`. Игру запускать не нужно (Play не нужен). Файлы: `src/ui/stories/` (Rojo → ReplicatedStorage.UI.stories).
**Как работает:** story не трогает игру. `mount.luau` клонирует `StarterPlayerScripts.Client.ui`, подменяет в клоне `Bridge` на `MockBridge.luau` (те же `Run / Store / Ride / Cfg / Player`, но без сети, RunClient, Ride и LocalPlayer) и монтирует настоящие React-компоненты на моковых данных (`Mocks.luau`). Клон лежит в `ReplicatedStorage.UI.__StoryUI` и удаляется в cleanup, поэтому повторное открытие начинается с чистого состояния. Холст: `pc` 1920×1080 и `phone` 844×390 (фиксированный размер внутри прокручиваемого окна, масштаб не искажается), табло `board` = 585×335 ×2. Фабрики экранов: `Screens.luau`; каждая story это одна строка `return Screens.X(...)`.
**Кликабельно:** в моке BUY / EQUIP / UNLOCK / CLAIM меняют только копию данных; плитки лобби открывают окна. Ничего не покупается и не уходит в сеть.
**Список** (`<Экран>_<состояние>`; `_Phone` = 844×390 с тач-управлением):
- RideHud: `Countdown` (3-2-1-GO по кругу), `Green` (ПК, подсказки клавиш, стрелка качается), `Yellow` (Danger 0.6 + тряска), `Red`, `GhostAhead` (−1.2 s), `GhostBehind` (+0.8 s), `Countdown_Phone`, `Phone_Green`, `Phone_Yellow`, `Phone_Red`, `Phone_GhostBehind`.
- BonePopups: `Stack4` (ПК, CRACK ×4 + счётчик, цикл ~4 с), `Stack3` (телефон).
- Results: `Finish_NewRecord`, `Crash_6Bones` (+ `_Phone` у обоих).
- LobbyHud, LobbyHud_Phone.
- Boards: `Equipped`, `CanBuy` (Glacier), `NotEnough` (Phoenix), `Robux` (Comet), `VipOwned` (Aurora), `Phone`. В каждой видны все 8 карточек: owned / equipped / locked / robux.
- Zones: `Zone2Open`, `Locked` (фокус на участке 2), `Phone`.
- Shop: `Passes`, `Cash`, `Owned`, `Phone`.
- Daily: `Day3` (дни 1–2 забраны, день 3 сегодня), `Claimed` (COME BACK IN), `Phone`.
- Settings: `Default`, `Phone`.
- LeaderBoard: `Top10` (мой ряд на 4 месте), `Empty`.
**Изменения в коде игры (обратно совместимы, поведение игры прежнее):**
1. `hud/useRide.luau`: `Players.LocalPlayer` заменён на `Bridge.Player` (в игре это тот же LocalPlayer); добавлен хук `Bridge.StoryOverride` (в реальном Bridge его нет, в игре ветка не выполняется), через него story задаёт отставание от призрака и прогресс.
2. `world/LeaderBoard.luau`: `Start(playerGui, previewHost?)` рисует табло в обычный Frame, если передан `previewHost`, и возвращает функцию остановки (циклы и подписка отключаются). Игра вызывает `Start(pg)` как раньше. `Players.LocalPlayer.UserId` заменён на `Bridge.Player.UserId`.
**Как добавить экран:** новая строка в `Screens.luau` (или story с `Screens.Window(id, args, Mocks.player{...})`); данные меняй в `Mocks.luau`.

### Трюки падения (coder-crash v2, 10.11)
- `hud/BonePopups.luau`: сигнал `RunClient.Stunt({kind, value, cash})` кладёт всплывашку в тот же стек, что CRACK, со своей меткой: «FLIP x2 +$20» (золото), «AIRTIME 1.4s +$28» (лёд), «TUMBLE 47m +$47» (оранжевый). Слова CRACK нет. Стек общий (макс 5, 2.6 с); счётчик «N BONES» считает только кости.
- Во время падения над счётчиком живая строка TUMBLE m / AIR s / FLIPS из атрибутов `CrashTumble / CrashAirtime / CrashFlips` персонажа (опрос через FxClock, состояние меняется только при изменении значений).
- `windows/Results`: строка **Stunts** = `r.cashStunts`, справа мелко «47 m - 1.4 s - 2 flips» (`tumble / airtime / flips`, скрыта, если все нули). Строки итогов: Distance + Broken bones + Stunts + Snowflakes + Finish bonus = сумма до множителя (x2 / VIP), total её включает. Шаг строк 30 → 27 px, TOTAL сдвинут на 8 px вниз.
- Stories: `BonePopups_Stunts`, `BonePopups_Stunts_Phone` (цикл FLIP / CRACK / AIRTIME / TUMBLE + живые счётчики); в моках у `Results_Crash_6Bones*` теперь трюки (47 m, 1.4 s, 2 flips, $135; 410 + 296 + 135 + 60 = 901), у `Results_Finish_*` Stunts $0.

## integration-v3 (10.11) — тач v3, HUD HEEL/TOE + стойка, Settings, Skid-VFX, Shoulders
Снимки до правок: `docs/snapshots/integration-v3/`.
- `RunConfig`: `AbsoluteMaxSpeed` 165 → 240; `DistanceSlack` 40 → 60, `BoneFallAllowance` 60 → 80 (всё, что зависит от скорости, в RunValidate берётся из maxSpeed ≤ 240 — отдельных констант нет).
- `hud/TouchControls`: левый стик 2D (X = кант, Y = вес, вверх = нос; Y делится на Tilt), справа BRAKE (держать), SWITCH (тап, одиночный `switchPressed`), TUCK (держать) над BRAKE; вызов `Ride.SetTouchInput(edge, weight, tuck, brake, switchPressed)`. Правая зона LEAN удалена. R сверху справа.
- `hud/RideHud` + `useRide`: плашка под шкалой баланса: REGULAR / GOOFY / SWITCH (золотая рамка) и HEEL° / TOE° / FLAT из атрибутов `Stance / Switch / Edge / EdgeAngle`. Подсказки ПК: A D Edge, W S Weight, Space Brake, F Switch, Shift Tuck, R Restart. На телефоне шкала и плашка сдвинуты левее кнопок.
- Settings: строка Stance (Regular / Goofy) → `SettingsStore.Stance` → атрибут игрока `Setting_Stance`. Как и остальные настройки, пока только сессия + атрибут (сохранение в профиль — coder-systems). Окно 760×550.
- Stories: `RideHud_Heel`, `RideHud_Switch`, `RideHud_Phone_Heel`, `RideHud_Phone_Switch`; `Screens.Ride` принимает `edge / edgeAngle / stance / switch`. В Studio новые story-файлы Rojo не подтянул — появятся после переподключения Rojo.
- `Vfx/Ambient`: веер снега по `Skid` (0..1) × Speed/100 — локальная копия шаблона `Assets.Vfx.Rider.Carve` (Fan + Chunks) на доске, летит вперёд-вверх по движению; новых ассетов нет.
- Studio: `workspace.Mountain.Zone1.Shoulders` — папка из 968 Part «Shoulder» (61×14×11, плоская площадка вровень с верхом SoftWall-борта, на 6 studs выше трассы) → тег `Snow` у всех. Не SoftWall: борт уже есть (`Walls`), площадка — приземление после вылета за борт.

## v2 (10.11) — трюки и комбо, тач v4, лобби без Play (GDD §3-bis, contracts v4)
Снимки до правок: `docs/snapshots/ui-v2/`. Ride v4 / Run v2 ещё пишутся — всё написано против контракта, все сигналы Ride (`Trick / ComboChanged / ComboBanked / ComboLost / Landed`) необязательны (nil-safe через `useSignal`), `SetTouchInput` зовётся через pcall с 7 аргументами. Числа берутся из `shared/TrickConfig` (`ComboWindow` 2.5, `MaxMultiplier` 10, `OllieChargeTime` 0.45), запасные значения — в `hud/TrickLook`. Новых картинок нет, иконка купюры — существующая `Theme.Img.Cash`.
- **Комбо-метр** `hud/ComboMeter.luau` — центр-верх, под полосой трассы (y 52): очки крупно + плашка «x5» (лёд x1–3, золото x4–6, огонь x7–9, красная с подписью MAX на x10; при росте множителя плашка «пульсирует» 1.55→1 с покачиванием), полоса окна комбо (2.5 с, сжимается к центру, краснеет и мигает последние 0.8 с; время берётся из `GetState().combo.timeLeft`, иначе локальный отсчёт с паузой при `Airborne`/`Grinding`), цепочка последних 4 трюков. **BANKED** +$N (×0.5 при sloppy-банке, если Ride передаст `sloppy`) + 6 купюр летят дугой в счётчик Cash заезда. **COMBO LOST**: тряска, трещина-зигзаг, слово раскалывается на две половины и падает, сверху зачёркнутые очки.
- **Имя трюка / приземление / бонусы** `hud/TrickCallouts.luau` (под метром, y 176, только фаза Riding): имя из атрибута `Trick` (и «GRIND» при `Grinding`), каждый рост — удар 1.3→1; `Ride.Trick` kind Air фиксирует итоговое имя + «+1,250»; `Ride.Landed` → штамп CLEAN! (зелёный) / SLOPPY x0.5 (жёлтый); kind Bonus/Grind → короткие плашки NEAR MISS (огонь), SPEED (лёд), BIG AIR (фиолет), LONG CARVE (зелёная), GRIND (золото), живут 1.3 с, до 3.
- **HUD заезда легче** (`hud/RideHud`): плашки DISTANCE/TIME убраны (дистанция — подпись в конце полосы трассы), скорость 84→60, шкала баланса 300→220 px, плашка стойки меньше, TUCK скрыт в воздухе. Призрак (метка + GHOST) — только если «Hide Ghost» выключен; **по умолчанию теперь выключен** (`SettingsStore.HideGhost = true`). Подсказки ПК по таблице §3-bis: A D Edge/Spin, W S Weight/Flip, Space Jump (hold), Shift Grab/Tuck, C Brake, F Switch, R Restart.
- **Тач** (`hud/TouchControls`): JUMP 164 px в правом нижнем углу (держать — золотая заливка поднимается, кольцо растёт, при полном заряде «MAX!» и пульс; отпустить — удар), над ним GRAB/TUCK (одна кнопка, подпись по `Airborne`, шлёт tuck = grab = держим), BRAKE слева от JUMP, SWITCH маленькая между ними; стик и R как были. Вызов `Ride.SetTouchInput(edge, weight, tuck, brake, switchPressed, jump, grab)`.
- **Лобби** (`hud/Lobby` + новый `hud/DropInHint`): кнопки PLAY нет. Первые 5 заездов (`totalRuns < 5`) внизу плашка «Walk to the edge to drop in» с прыгающей стрелкой + в мире BillboardGui «DROP IN» над частью с тегом `DropIn` лучшего открытого участка (ждёт стриминг тегов, портал в PlayerGui).
- **Итоги** (`windows/Results`): первая строка **Combos** = `cashCombos`, справа «best 2,380 x6» из `bestCombo` ({points, multiplier, cash} или число). Строки с $0 скрыты (кроме Distance), шаг 23 px, плашка ×Cash переехала вправо от TOTAL. Сумма строк = total (мок: 1,140 + 520 + 296 + 135 + 60 = 2,151).
- `useRide`: Cash заезда += `ComboBanked.cash` (как кости). **Если coder-systems включит комбо в `RunClient.LiveCash()` — убрать `st.combos`**, иначе будет двойной счёт.
### Stories (+16, всего 65)
`RideHud_Combo_x1 / _x5 / _x10`, `RideHud_Phone_Combo_x5`, `RideHud_ComboBank`, `RideHud_Phone_ComboBank`, `RideHud_ComboLost`, `RideHud_TrickAir`, `RideHud_Phone_TrickAir`, `RideHud_Landing_Sloppy`, `RideHud_Bonuses`, `RideHud_Phone_JumpCharge`, `Results_Combos`, `Results_Combos_Phone`, `LobbyHud_FirstRun`, `LobbyHud_FirstRun_Phone`. Мок: в `MockBridge.Ride` сигналы v4 (`Mock.Ride.*`), `Mock.ride.combo` замораживает таймер; `Mocks.combo(n) / Bonuses / AirSteps / comboResult`; `Screens.Ride` опции `combo, comboLoop + comboEnd, air + landing, bonuses, demoJump`; `Screens.Lobby(kind, data)`. Ghost-сторис сами выключают «Hide Ghost».
### Проверка (Studio «Snowboard 2», Edit; замок Studio у level-designer-v2 → в place ничего не писал)
- Rojo подтянул все файлы; `loadstring` 124 скриптов UI + stories — 0 ошибок.
- Все 16 новых + 5 старых сторис смонтированы и размонтированы на клонах **вне DataModel** (parent nil): 0 ошибок/варнингов в логе. Снимок текстов в нужные моменты: x5 / x10 MAX с цепочкой; BANKED +$579 «1,930 x6» и рост Cash; COMBO LOST; BACKFLIP 360 → BACKFLIP 540 INDY +1,250 CLEAN!; SLOPPY x0.5; NEAR MISS +100 / SPEED +80 / BIG AIR +200; JUMP MAX!, подпись GRAB↔TUCK; итоги с Combos; «Walk to the edge to drop in».
- В Play не проверял (замок занят, Ride v4 ещё не готов). Скриншотов нет — смотреть сторисы в Hoarcekat.
### Нужно от других
- **coder-ride**: `SetTouchInput` с 7 аргументами (сейчас 5 — лишние игнорируются); атрибуты `Trick`, `Grinding`, `Airborne`; по желанию `ComboBanked.sloppy = true` для SLOPPY-банка.
- **coder-systems**: `RunResult.cashCombos`, `bestCombo` (в total); решить, входит ли комбо в `LiveCash`; `totalRuns` в данных (уже есть). Фаза `Countdown` в UI оставлена на совместимость.
- **sound**: события для звуков — рост множителя, BANKED, COMBO LOST, CLEAN/SLOPPY, полный заряд JUMP.
- **Референсы** комбо-HUD не собирал (опционально; правило Daniil — только игры текущего года, SSX/THPS не подходят) — раскладка по формуле Kart и GDD.

## v3 (10.11) — HUD заезда: свободный центр, одна палитра (отзыв Daniil 14:45, GDD «Правки после Terrain C» п. 3)
Снимок до правок: `docs/snapshots/ui_v3/` (Theme, RideHud, ComboMeter, TrickCallouts, HypeMeter, TouchControls, TrickLook). Референс: `docs/references/ssx/hud` 05–07 (SSX 2012). Там комбо — один маленький блок у левого края, по центру только райдер.
**Центр свободен.** Зона 50 % × 50 % вокруг центра пустая. Проверено замером TextBounds в сторис «Busy» на 1920×1080: в зоне 0 надписей. На 844×390 в зоне только тач-кнопки BRAKE/SWITCH/BOOST(UBER) (их место не менял) и подпись FWD у шкалы (попадает на 5 px).
- **Колонка трюков у левого края.** ПК: x 40, y 92, ширина ≤ 280. Телефон: x 28, y 70, ширина ≤ 220, под Cash и выше места стика. Порядок сверху вниз:
  1. Комбо: «1,550 ×5». Очки белые, множитель цветом акцента, на ×10 «×10 MAX». Под ними тонкая линия окна (акцент, последние 0.8 с — цвет предупреждения, без мигания) и цепочка одной мелкой строкой (последние 3 трюка, на телефоне 2).
  2. BANKED: «+$579», 4 купюры летят в Cash. COMBO LOST: цвет предупреждения, зачёркнутые очки, без тряски и раскола.
  3. Имя трюка: 24 px, одна строка; длинные имена ужимаются. Под ним «+1,250» и, если повтор, «REPEAT ×0.5», либо тонкая линия TWEAK.
  4. **Одна очередь** для восклицаний (NICE!/HUGE!/…), CLEAN/SLOPPY и бонусов: максимум 2 строки по 18 px, каждая живёт 1.0 с, без плашек. Восклицание и приземление, пришедшие вместе, выводятся одной строкой: «HUGE!  CLEAN».
- **Палитра** `Theme.Ride`: белый + акцент (ice blue 110,205,255) + предупреждение (255,112,92). Радуга множителей и бонусов, зелёный, золото, фиолет и огонь из HUD заезда убраны. Все пульсы ≤ 1 Гц (было до ~3 Гц). Тряска шкалы баланса ≤ 3 px с частотой 12 шагов/с, текст не трясётся.
- **Hype**: шкала шириной 14 px (была 30), заливка акцентом. На полной шкале рамка «дышит» 1 Гц и появляется подпись UBER. На ПК под ней мелкая строка «UBER READY · E IN THE AIR» без плашки. На телефоне подсказку показывает кнопка BOOST→UBER.
- **Низ по центру одним компактным блоком**: стойка и кант текстом (слева) · скорость 40 px + MPH (TUCK над ней) · шкала баланса 120×16 (справа; зоны: акцент / предупреждение, на телефоне ×0.8). Cash заезда — плашка 168×42 с белым числом. Полоса трассы тоньше (12 px), GHOST выводится только текстом. Подсказки клавиш на ПК: 15 px, строки по 24 px.
- **Тач-кнопки**: та же палитра. JUMP — акцент (главное действие), BRAKE / SWITCH / TUCK / BOOST — тёмные с белым текстом, нажатие подсвечивается акцентом, UBER — акцент. Размеры и позиции не менял. Заряд JUMP — акцент, пульс 1 Гц.
- Не трогал: BonePopups (крах), Countdown, лобби, окна. Таблица `TrickLook.Exclaims` осталась (её читает звук). `MultLook` / `BonusLook` больше не используются.
### Stories
Новые: `RideHud_Busy` (ПК: комбо ×5 + трюк в воздухе + бонусы + UBER одновременно), `RideHud_Phone_Busy` (то же на 844×390), `RideHud_Uber_Combo10` (×10 MAX + UBER + восклицания). Обновлены подписи у `RideHud_Combo_x5 / _Bonuses / _UberReady`. Остальные RideHud-сторис работают с новой раскладкой без правок.
### Проверка (Studio «Snowboard 2», Edit, place не менял)
- Rojo подтянул файлы. `loadstring` всех модулей UI и сторис — 0 ошибок.
- Смонтированы и размонтированы 17 RideHud-сторис (новые + Combo_x5/x10, Bonuses, UberReady, Bank, Lost, TrickLong, Exclaims, JumpCharge, Green/Red, Ghost, Phone_*): 0 ошибок и 0 предупреждений в логе. Тексты в нужные моменты на месте: «×5 / 1,550 / … NEAR MISS + …», «BACKFLIP 540 INDY / +1,250», «HUGE! CLEAN», «50-50 GRIND +380», «UBER READY · E IN THE AIR».
- **Кадров нет**: GUI в CoreGui на снимок вьюпорта не попадает, а в StarterGui я не писал. Смотреть `RideHud_Busy` и `RideHud_Phone_Busy` в Hoarcekat. В Play не проверял.

## v4 (10.11) — итоги Style/Cash + REPLAY, REVIVE, LevelUp + XP, LOCKER, кейсы, SHOP
Снимок до правок: `docs/snapshots/ui_v4/` (Bridge, Theme, UiRoot, Registry, Results, Shop, Lobby, Window, ReplayConfig, MockBridge, Mocks, Screens). Новых картинок нет: иконки — те же Theme.Img (купюра, Robux, рюкзак, звезда, подарок, замок), 3D — клоны `ReplicatedStorage.Assets` (Gear / BoardParts / Boards) во ViewportFrame. Названия/редкости/слоты — только из CosmeticConfig (после cosmetics-sync Id = модели 3d-gear; UI ищет модель по `Asset` или `Id`).
- **Итоги** (`windows/Results`): справа сверху золотая панель **STYLE** (styleScore крупно, докрутка; мелко «combos N · crash N»), лента «NEW BEST STYLE!» при `recordKind = Style`; BROKEN BONES короче; полоса «LEVEL n [бар] +260 XP»; кнопка **REPLAY** (синяя, 570×62) → `Replay.Open()`, скрыта, если `Replay.Available()` = false. Cash — панель TOTAL слева (как было). AGAIN (главная, зелёная) / LOBBY (теперь серо-синяя, чтобы не путать с REPLAY). `ReplayConfig.ShowOwnButton = false`.
- **REVIVE** (`hud/ReviveOffer`, слой SnowRide в фазе Crashed): по `ReviveOffered` — внизу по центру (центр с рэгдоллом свободен) «KEEP RIDING FROM HERE?», зелёная кнопка 380×100 «REVIVE [R$] 9» (цена из события; price 0 → «FREE REVIVE»), пульс 1 Гц + блик, полоса таймера (акцент, последние 2 с — цвет предупреждения) + секунды, «No thanks» → `DeclineRevive()`. Нажатие → `Revive()` → «WAIT...» до `ReviveEnded`. Прячется по ReviveEnded / смене фазы.
- **LevelUp** (`hud/LevelUp`, слой SnowToast): компактная плашка сверху по центру — звезда с номером, «LEVEL UP!», «LEVEL 12», чипы наград: +Cash (купюра) и до 3 предметов (имя + редкость, цвет редкости). Очередь (несколько уровней подряд), 3.2 с, тап = следующий.
- **XP в лобби** (`hud/Lobby`): полоса уровня как в Kart (звезда с уровнем + бар `xp / xpNext XP`, «MAX LEVEL» на капе) над Cash.
- **LOCKER** (`windows/Locker`, акцент бирюзовый = Kart Inventory): табы BOARD / RIDER / EFFECTS, под ними пилюли слотов, слева большое превью (единственная крутящаяся модель окна), справа сетка карточек 4 в ряд (`LockerCard`: 3D, НАЗВАНИЕ и РЕДКОСТЬ крупно, строка статуса EQUIPPED / OWNED / цена Cash / Robux / LV n / CASE / VIP, замок у не купленных). Первая карточка слота — None/Default (снять/сбросить).
  - BOARD: слоты BOARD (8 досок: EQUIP / BOARD SHOP → окно Boards) · GRAPHIC · EDGE · BINDINGS — конструктор надетой доски на `Deck_<Board>_<Graphic>` + `Binding_*` (`util/Cosmetics.board`), превью с примеркой выбранной детали. Графики есть только у Rookie/Pine → на других досках карточка «OTHER BOARD», кнопка NOT FOR THIS BOARD. EDGE: цвет показан полосой (на Deck_* нет деталей `BoardSlot=Edge`).
  - RIDER: HEAD/FACE/BACK/HANDS/NECK, превью — клон персонажа игрока (в сторис — манекен R15) в надетой экипировке + примерка; аксессуары аватара того же типа скрыты, как на сервере.
  - EFFECTS: TRAIL/LANDING/UBER/CRASH — моделей эффектов нет, превью процедурное (неон-след за доской / кольца / искры / взрыв осколков в цвете предмета).
  - Кнопка: EQUIP/APPLY · UNEQUIP/REMOVE · BUY [Cash] (не хватает → тост Need N) · BUY [R$] · REACH LEVEL n · GET IN CASES (SHOP → Cases) · GET VIP. Купленный предмет райдера/эффект сразу надевается (как доски).
- **Кейсы**: SHOP → раздел **Cases** (между Game Passes и Cash): на каждый кейс ряд из 3 карточек x1/x3/x10 в стиле KartShop (подарок + «x3», имя, шансы Legendary/Epic, «Epic+ every 10 opens», зелёная кнопка Cash → `OpenCase`, синяя Robux → `BuyCaseRobux`, ленты POPULAR (x3) и **EPIC+ GUARANTEED** (x10)). Открытие — `ui/CaseOpening` = рулетка Kart (1:1 механика: полосы, тики, замедление, победная карточка, сводная сетка x3/x10, SKIP / Tap), адаптирована: предметы и шансы из CosmeticConfig (вес редкости делится на предметы пула), 3D через Cosmetics, дубль «DUPLICATE +N» с купюрой, у x10 под шапкой «EPIC+ GUARANTEED». Запуск — UiRoot по `CaseOpened` (окна закрываются).
- **SHOP**: VIP-описание «Aurora board, +25% Cash, Gold Helmet & Trail, VIP tag»; x2 Cash, VIP, Comet, наборы Cash — как были (1:1 KartShop).
- **Лобби-HUD**: плитка BOARDS заменена на **LOCKER** (рюкзак — иконка инвентаря Kart); магазин досок открывается из LOCKER → BOARD → BOARD SHOP. Решение ui — Daniil может вернуть 5-ю плитку.
- Тосты ShopReply: BuyItem («X is yours!»), EquipItem, Customize («Board updated»), ошибки LevelLow / NotForSale / Expired / Limit.
### Файлы
Новые: `util/Cosmetics.luau` (модели: gear / rider / board-конструктор / fx), `components/ItemView.luau`, `hud/ReviveOffer.luau`, `hud/LevelUp.luau`, `windows/Locker/{init,LockerCard}.luau`, `CaseOpening.luau`. Правки: Bridge (+Cfg.Cosmetics/Level, +Replay), Theme (Windows.Locker, LevelBar, Tile.Locker), UiRoot, Registry, Results, Shop, Lobby, Window (иконка Locker), `shared/ReplayConfig.ShowOwnButton=false`.
### Stories (+21)
`Results_Style_Record`, `Results_Style_Phone`, `Results_Finish_Style`, `Revive_Offer`, `Revive_Free`, `Revive_Phone`, `LevelUp_Popup`, `LevelUp_Phone`, `Locker_Rider`, `Locker_Board`, `Locker_BoardGraphic`, `Locker_BoardBindings`, `Locker_Effects`, `Locker_Empty`, `Locker_Phone`, `Shop_Cases`, `Shop_Cases_Phone`, `Case_Gear_x1`, `Case_Style_x3`, `Case_Gear_x10`, `Case_Phone_x1` (рулетка крутится по кругу). MockBridge: API v3 (Revive*, LevelUp, CaseOpened, BuyItem/EquipItem/UnequipSlot/SetBoardCustom/OpenCase, `Mock.caseResult` с гарантией Epic+ в x10), мок Replay; Mocks: `lockerPlayer()`, `withStyle()`, поля level/xp/items/equipped/boardCustom.
### Проверка
- Studio «Snowboard 2», Edit: `loadstring` 163 скриптов UI + сторис — 0 ошибок. 21 сторис (новые + LobbyHud, Shop_Passes, Boards) смонтированы на клоне папки сторис: 0 ошибок / 0 варнингов; тексты на месте (STYLE 4,230 · combos 3,100 - crash 1,130 · REPLAY; REVIVE 9 / FREE REVIVE · No thanks; LEVEL UP! · Snow Trail COMMON; LOCKER: 7–14 3D-превью на странице, Comet Helmet / Thunder Helmet…, «Board graphic - on Rookie»).
- Клиент Play (чтение): `Cosmetics.rider` на реальном персонаже — 6 аксессуаров надеты, конструктор Rookie → `Deck_Rookie_Stripes` + крепления; все предметы райдера CosmeticConfig нашли модели в Assets.Gear.
- Play ~10 с (замок): `[Snowboard] UI ready`, ошибок UI нет; LOCKER открыт (7 превью), SHOP → 6 карточек кейсов, полоса уровня в лобби есть. Плюс в Play Daniil/агента 15:40 (с RideDevAutoStart) — 3 заезда, крах, итоги, LevelUp 2→3 — ошибок UI нет.
- **Кадров нет**: screen_capture Studio недоступен («Target is not reachable»). Смотреть сторисы в Hoarcekat. Временный ScreenGui `__UiV4Shot` в StarterGui попал в чужой Play на ~1 мин — удалён (клиент + Edit).
### Нужно от других / открыто
- **coder-systems**: `casePity` (сколько открытий до гарантии) в Data — тогда покажу «Epic+ in N»; сейчас пишу «every 10» и EPIC+ GUARANTEED у x10 (верно для любых 10 подряд). Сервер на `EquipItem` после покупки детали доски не зову (только райдер/эффекты).
- **3d**: детали `BoardSlot=Edge` на Deck_* — иначе цвет канта виден только полосой в UI; графики для остальных 6 досок.
- **vfx**: превью эффектов в LOCKER процедурные — при желании дать `Assets.FxPreview.<Id>` (модель), UI возьмёт её.
- **sound**: точки — CaseOpening (`Assets.Sfx.CaseOpening.*` как в Kart), LevelUp, Revive (появление/нажатие).
- **Daniil**: LOCKER вместо плитки BOARDS — ок? REVIVE внизу по центру — ок?
### v4+: таблички пьедесталов (по просьбе lead после builder-lobby-c)
- `world/PodiumPlates.luau` (старт из UiRoot, только в игре): над каждой моделью с тегом `PodiumStatue` клиентский BillboardGui (в PlayerGui, Adornee = статуя, над головой +2.4 studs, MaxDistance 220): плашка Kart-стиля в цвете места (золото / серебро / бронза), «#1  Имя» крупно, «STYLE 12,450» ниже; своя статуя — ледяная рамка. Обновляется по атрибутам `Rank / PlayerName / Style`, следует за тегом (стриминг, перестройка статуй).
- Табло TOP RIDERS не трогал: по отчёту builder оно рисуется на развёрнутой ScreenPlane без правок.
- Проверка Play: тестовая модель с тегом на месте #1 → «#1  TestRider / STYLE 12,450», Adornee верный; ошибок нет. Настоящую статую в Play ≤30 с не дождался (RideDevAutoStart выключен, без заезда статуи нет). Кадра нет (screen_capture недоступен).

## v5 (10.11) — STYLE в езде + комбо по центру сверху (отзыв Daniil: «очков крутости не вижу, комбо слишком вбок», GDD «Правки Daniil 10.11 16:35» п. 7)
Снимок до правок: `docs/snapshots/ui_v5/` (RideHud, ComboMeter, TrickCallouts, useRide, Screens, 3 сторис).
- **Верхняя полоса по центру, сверху вниз**: полоса трассы (как была) → **STYLE** (новый `hud/StyleScore`: «STYLE» акцент 22 + число белое 46, ПК y 40) → **комбо** «1,250 ×5» (32/30 px, было 32/24; полоса окна; BANKED/LOST в той же строке; y 94) → **имя трюка** одной строкой по центру (24 px, y 142). ПК: всё до y≈176 из 1080 (16 %). Колонка слева (x 40, y 92) осталась для TWEAK, восклицаний, CLEAN/SLOPPY и бонусов; цепочка трюков и строка очков под названием убраны (очки показывает комбо).
- **Счёт STYLE**: `useRide().style` = Σ банков `Ride.ComboBanked` (points × multiplier, как на сервере; сбрасывается на `RunStarted`). Живого счёта в API нет; крэш-Style (кувырки/полёт/кости) сервер добавляет сам, финал берётся из `RunResult.styleScore`. При банке число докручивается (~0.5 с), пульс 1.12→1, вспышка акцентом и «+1,250» справа, гаснет за ~1.2 с. Пока банков нет — 0.
- **Телефон 844×390**: коэффициенты 0.85 (STYLE) и 0.7 (комбо/имя), стек y 28–130 design-px (до ~29 % высоты: имя трюка чуть заходит в верхнюю границу центральной зоны, на 1–2 с в воздухе). Кнопки не перекрывает; Cash слева (16–184) и плашка GHOST перенесена влево от полосы трассы (раньше висела под ней по центру), у полосы не перекрывается.
- Палитра `Theme.Ride` без изменений. Попутно: `ComboMeter` принимает `k` и позицию «верх-центр», `TrickCallouts` — `namePosition/nameWidth/k`.
### Stories
`RideHud_Busy`, `RideHud_Phone_Busy` (STYLE 12,450 + комбо ×5 + трюк в воздухе + бонусы + UBER), `RideHud_Uber_Combo10` (STYLE 48,200, ×10 MAX). Мок: `Mock.styleBase` (`opts.style` в `Screens.Ride`), `StoryOverride` отдаёт `styleBase`; в циклах comboLoop банк докручивает STYLE.
### Проверка
Studio сейчас в Play (Edit недоступен) — `require`/mount не запускал, кадров нет. Сделано только статическое чтение + баланс скобок; **при следующем Edit прогнать require/mount** `RideHud_Busy`, `RideHud_Phone_Busy`, `RideHud_Uber_Combo10`, `RideHud_ComboBank`.

## v6 (10.11) — Mythic, BOARDS 18 + уровни, EQUIP в LevelUp, подсказка Uber, «Epic+ in N»
Снимок до правок: `docs/snapshots/ui_v6/` (Theme, Style, CaseOpening, RarityFrame/Plate, Boards, LevelUp, HypeMeter, TouchControls, RideHud, Shop, Locker, MockBridge, Mocks, Screens).
- **Mythic #FF3B5C**: `Theme.RarityOrder` += Mythic, `Theme.Rarity.Mythic`. Везде одна палитра (Card/LockerCard/BoardCard/плашка/LevelUp-чип/LOCKER/кейсы). Радугу убрал: плашка Mythic — обычная красная, рамка и тайл кейса — вращающийся красно-белый блик (`Style.MythicSweep`), «MYTHIC!» в рулетке — красно-розово-белые буквы, фон карточки кейса красный.
- **BOARDS 18**: сетка в `ScrollingFrame` (4 колонки, 5 рядов, canvas 1652, полоса справа), анимация появления только у первых 8 карточек; при `select` (LOCKER → BOARD SHOP) окно прокручивается к ряду нужной доски. Поле `Level`: если уровень игрока ниже и доска за Cash — карточка затемнена замком и плашкой «LVL n», внизу «REACH LVL n», в превью серая кнопка «REACH LEVEL n» (сервер `LevelLow` по-прежнему даёт тост). LOCKER → BOARD без изменений.
- **LevelUp**: у каждого предмета-награды зелёная кнопка **EQUIP** (те же вызовы, что в LOCKER: `Run.EquipItem(id)`, для деталей доски `Run.SetBoardCustom(доска, слот, id)`), после нажатия «EQUIPPED». С предметами попап живёт 5.2 с (было 3.2), плашка шире (600) и растёт на 2-й ряд чипов.
- **Uber**: новый `hud/UberHint` — по атрибуту персонажа `UberWindow` справа сверху (≈33 % высоты, вне центра): тёмная пилюля, клавиша «E», «UBER», «press E», акцентная рамка дышит 1 Гц, въезд Back 0.22 с. Только ПК. Телефон: пока `UberWindow`, кнопка BOOST становится UBER с пульсирующим кольцом, лёгким «дыханием» масштаба и подписью «TAP!». Мелкая строка у шкалы Hype осталась.
- **Кейсы**: строка в карточке по `Store.CasePity(caseId)`: x1 «Epic+ in N opens» / «Epic+ on the NEXT open!»; x3, x10 «Epic+ inside!», когда гарантия попадает в пачку, иначе «in N opens»; нет данных — старое «every N».
### Stories (+8)
`Boards_Mythic` (Dragon, уровень 14), `Boards_LevelLocked`, `Boards_Phone18`, `Shop_Cases_Pity`, `LevelUp_Equip`, `RideHud_UberWindow`, `RideHud_Phone_UberWindow`. Моки: `Store.CasePity`, `casePity` в `Mocks.player`, опция `uberWindow` в `Screens.Ride`.
### Проверка (Studio Edit, place не менял)
`loadstring` 173 модулей UI + сторис — 0 ошибок. Смонтированы и размонтированы (свежие клоны Shared/BoardConfig, Mocks, Screens — require-кэш Studio держал старые 8 досок; клоны удалены, имена возвращены): Boards_Mythic (18 карточек, canvas 1652, прокрутка к Dragon, «MYTHIC», «REACH LEVEL 60»), Boards_LevelLocked, Boards_Phone18, Shop_Cases / Shop_Cases_Pity (тексты pity верные), LevelUp_Equip (EQUIP у предмета), RideHud_UberWindow (+ «E / UBER / press E»), RideHud_Phone_UberWindow (UBER / TAP-путь). Ошибок нет. **Кадров нет** (GUI вне вьюпорта) — смотреть сторисы в Hoarcekat. В Play не проверял.
### Риски / вопросы
- «Rookie»-стиль не менял; EQUIP в LevelUp не знает, надет ли предмет уже (после нажатия показывает EQUIPPED локально).
- Пилюля Uber на ПК использует высоту дизайна HUD; на очень узких окнах может подойти к краю центральной зоны.

## v7 shop (11.11) — магазин v7 по «Монетизация v5» (API monetization_v5.md)
Снимок до правок: `docs/snapshots/ui_shop_v7/` (Shop_init, Theme, Style, RarityFrame/Plate, CaseOpening, Bridge, UiRoot, Window, useFx, LobbyInteract, MockBridge, Mocks, Screens); кадры: `docs/snapshots/ui_shop_v7/shots/` (featured_phone, cases_phone, boards_phone, case_secret_win). Новых картинок нет: иконки — Theme.Img (купюры, Robux, подарок, звезда), превью — ViewportFrame с моделями Assets (BoardView / ItemView через util/Cosmetics).
- **Структура** (приём KartShop 1:1: вкладки-пилюли слева, одна прокрутка секций справа, вкладка ↔ секция в зоне видимости): `windows/Shop/init.luau` (окно, вкладки, прокрутка, подсветка товара), `Sections.luau` (7 секций), `Parts.luau` (кнопки цены R$/Cash, зачёркнутая цена, «−N %», маркеры, таймер, превью/мини-карточка редкости с %, Secret-текст и рамка), `Contents.luau` (окно CONTENTS).
- **FEATURED**: Starter Pack на всю ширину (доска + след + купюры, «STARTER PACK», 3 бонуса, зачёркнуто 1,499, −93 %, главная кнопка 99 R$ с бликом, лента ONE TIME ONLY!; после покупки скрыт), под ним «WEEKLY SHOWCASE» (3 превью, таймер «New in 4d 13:40:10», VIEW → вкладка Weekly) и «лучший набор» (макс. выгода среди не купленных, BEST DEAL).
- **PASSES**: VIP широкой карточкой как card_vip (Aurora, «VIP Pass» золотом, +VIP Board Aurora / +25% Cash / +Gold Trail & Aurora Scarf / +[VIP] Chat Tag, 249); x2 CASH и x2 XP (2 R$, лента ONLY 2 R$!, по 2 строки бонусов). Ключи `Pass.VIP/CashX2/XpX2`, владение `vip/cashX2/xpX2` → OWNED.
- **BUNDLES**: 5 широких карточек как card_bundle: название, доска + «+» + до 3 предметов (3D, имя), «+N Cash», −N % (`BundleConfig.Savings`), зачёркнутый ValueR, кнопка цены; куплен → OWNED.
- **WEEKLY**: плашка «3 EXCLUSIVES - ONLY THIS WEEK» + таймер «NEW IN …» (`RunClient.WeeklySecondsLeft`), 3 карточки цвета редкости: категория, 3D, НАЗВАНИЕ и плашка РЕДКОСТИ крупно, цена R$ или Cash (`BuyWeekly`; не хватает Cash → серая + тост Need N), владение → EQUIP / EQUIPPED.
- **CASES**: Secret Case первым (тёмная карточка, чёрно-радужная вращающаяся рамка, «SECRET CASE» радужными буквами, лента NEW!), дальше кейсы за Cash. В строке: подарок, 5 самых редких предметов с % (CaseConfig.Chance), «CONTENTS», справа pity «Mythic+ in 4 opens» (`Store.CasePity`), снизу x1 / x3 (POPULAR) / x10 («<PityMin>+ GUARANTEED»): Cash-кейс — зелёная Cash + синяя R$, Secret — только R$ (99 / 279 / 849). Покупка `OpenCase` / `BuyCaseRobux`.
- **CONTENTS** (оверлей в окне, ниже шапки): все предметы кейса сеткой (3D, имя, плашка редкости, % в углу), сумма по редкостям (SECRET 1 % · MYTHIC 15 % · LEGENDARY 84 %), pity + «guaranteed every 10 opens»; X или тап по затемнению.
- **BOARDS**: 4 Robux-доски 2×2 (Neon Viper 199, Comet 449, Phantom 799, Celestial 1499 — из BoardConfig Source = "Robux"), вращающиеся превью 30°/с, имя + плашка редкости, полосы SPEED / STABILITY / GRIP (`BoardConfig.StatBar`), Comet → `BuyProduct("Board.Comet")`; есть → EQUIP (`EquipBoard`) / EQUIPPED. Ленты POPULAR (Comet), BEST (последняя).
- **CASH**: 4 пака (2,700 / 8,600 / 24,000 / 65,000) с «+N% BONUS», ключ `Cash.i`.
- **Secret** (Theme): `Theme.RarityOrder` += Secret, `Theme.Rarity.Secret` (почти чёрный фиолет), `Theme.SecretSweep` (радуга через чёрное) и `SecretText`. Везде: `RarityFrame` (вращающаяся чёрно-радужная рамка +2 px), `RarityPlate` (чёрная плашка, рамка-перелив, буквы SECRET с бегущей радугой), `Style.RarityFill/Edge` (карточки Locker/Boards/LevelUp получают тёмный фон автоматически). Новый `useFx.slide`.
- **CaseOpening**: пул и шансы — `CaseConfig` (тот же %, что в CONTENTS и на сервере), доски Secret Case (`Cosmetics.board`), Secret: тёмная карточка с радужной рамкой, плашка с радужными буквами, «SECRET!» бегущей радугой, цепочка радужных вспышек + WinMythic, Hold 7 с; строка x10 «MYTHIC+ GUARANTEED» из PityMin.
- **Телефон** (короткая сторона < 420): своё полотно окна 1180×560 (новый проп `Window.fit`) → масштаб ×0.7 вместо ×0.47: кнопки 64 design-px ≈ 45 pt, прокрутка ниже шапки, полоса прокрутки 8 px. Прокрутка к секции учитывает масштаб (CanvasPosition в экранных px — раньше на телефоне уезжала).
- **Тосты** (UiRoot): `ShopReply{action = "Robux"|"Weekly"}` → «Comet is yours!» / «Neon Viper Pack is yours!» / «+2,700 Cash!»; Weekly Expired → «This week's item has changed».
- **Витрина в лобби (просьба lead)**: `LobbyInteract` передаёт атрибуты зоны `Section` / `Product` → `WindowStore.open("Shop", {section, product})`; магазин открывается на вкладке, карточка товара светится пульсирующим золотым кольцом и прокручена в зону видимости (`"Case.Secret.1"` совпадает с карточкой `Case.Secret`). Табличка «TAP TO BUY» — это BillboardGui из ui (LobbyInteract), не builder: у зон с `Product` она меньше (140×46), на 3 studs выше верха зоны и без AlwaysOnTop — больше не рисуется поверх доски.
### Stories (+20, всего 129)
`Shop_Featured`, `Shop_Featured_Phone`, `Shop_Passes`, `Shop_Phone` (Passes), `Shop_Bundles`, `Shop_Weekly`, `Shop_Cases`, `Shop_Cases_Secret`, `Shop_Cases_Phone`, `Shop_Boards`, `Shop_Boards_Phone`, `Shop_Cash`, `Shop_Contents_Secret`, `Shop_Contents_Gear`, `Shop_Contents_Phone`, `Shop_Owned` (всё куплено), `Shop_Highlight_Comet`, `Shop_Highlight_Secret` (телефон), `Case_Secret_x1`, `Case_Secret_x10`, `Case_Secret_Win` (всегда SECRET). Моки: `Run.BuyProduct` (выдача в копию данных по ключу), `Weekly/WeeklySecondsLeft/BuyWeekly`, `Mock.caseResult` через `CaseConfig.Roll`, `Mock.forceRarity`, `Mocks.player` + xpX2 / starterPack / bundles / pity Secret.
### Проверка
- Edit: `loadstring` 198 модулей UI + сторис — 0 ошибок. Смонтированы 24 сторис (все Shop_*, Case_Secret_*, Locker_Effects, Boards_Mythic) — 0 ошибок/варнингов скриптов (только шум загрузки ассетов). Тексты на месте (STARTER PACK, −93 %, SECRET CASE, Mythic+ in 4 opens, MYTHIC+ GUARANTEED, SECRET 1 % / MYTHIC 15 % / LEGENDARY 84 %…), подсветка: glow = 1, прокрутка на карточку. Кадры телефона 844×390 — в `shots/`.
- Кэш require в Edit: оригинальные `Shared.CaseConfig/ProductConfig` закешированы с ошибкой (старое состояние BoardConfig) → сторис монтировал на свежем клоне Shared (подмена на время монтирования, вернул имя, клоны удалены; 16 старых `UI.__StoryUI` удалены).
- Play ×2 (~25 с каждый): тест-покупка `Buy.Board.Comet` — сервер выдал Comet (`[Product] ← Board.Comet`), повтор → +22,450 Cash; табличка зоны витрины: offset 9 studs, AlwaysOnTop = false. Открытие SHOP через зону витрины в Play не увидел: при входе открыт DAILY (LobbyInteract не перехватывает фокус — так задумано), ProximityPrompt был выключен (фаза ещё не Lobby). Консоль: ошибок UI нет (только SslConnectFail / DataStore Studio). RideDevAutoStart не трогал (nil). Place не сохранён.
### Риски / вопросы
- Daniil: Secret Case первым в CASES (новый, Robux) — ок? Карточки x2 Cash/x2 XP за 2 R$ с лентой «ONLY 2 R$!» — ок?
- Около 50 ViewportFrame в прокрутке (всё смонтировано) — на слабом телефоне проверить FPS при открытии SHOP; при просадке — монтировать секции лениво.
- Превью следов/финишеров процедурные (vfx может дать `Assets.FxPreview.<Id>`); модели Void Reaper / Prism Seraph в CONTENTS иногда пустые до прогрузки ассетов.
- Открытие из витрины в живой игре проверить, закрыв DAILY (или пока DAILY открыт — подойти ещё раз).
### Фикс телефона (ui-shop-fix, 11.11)
- **«Featured» под «SHOP»**: в устойчивом состоянии прокрутка ниже шапки (верх 96 design-px, заголовок окна кончается на 88), заголовок секции обрезается краем прокрутки и шапку не пересекает. Наезд давал переходный кадр: `Shop` сначала строил тело в ПК-раскладке (прокрутка y 30, под шапкой), потом переключался на телефон. Теперь `phone = nil`, пока окно не измерено, и тело строится сразу в нужной раскладке (`windows/Shop/init.luau`).
- **Доски в строке кейса**: новый проп `diag` у `BoardView`, его пробрасывают `P.Thumb` и `P.Model`. Камера смотрит почти сверху (деку видно), длинная ось лежит по диагонали ячейки (40° от вертикали), расстояние считается по длине доски (fill 0.82). Включено только для 5 превью в строке кейса (`Sections.luau`, все кейсы), остальные BoardView не менялись.
- Проверка: Edit, сторис `Shop_Featured_Phone` и `Shop_Cases_Phone` смонтированы без ошибок (свежий клон сторис и Shared), кадры `docs/snapshots/ui_shop_v7/shots/fix_featured_phone.jpg` и `fix_cases_phone.jpg`. Play не запускал, Place не сохранял, временные объекты удалены.
- Снимок до правок: `docs/snapshots/ui_shop_fix/` (BoardView, Parts, Sections, Shop_init _before).

## v8 shops split (11.11) — правки Daniil 13:56: аккуратный магазин, ДВА магазина, REWARDS вместо ZONES, квесты меньше
Снимок до правок: `docs/snapshots/ui_shop_v8/` (Shop_init/Sections/Parts/Contents, Registry, Lobby, QuestList, ProgressionHost, LobbyInteract, ActionButton, Theme, Locker_init, Boards_init, MockBridge, Screens). Кадры: `docs/snapshots/ui_shop_v8/shots/`. Новых картинок нет (Theme.Img: Robux, купюры, подарок, замок). Числа цен не менял — всё читается из EconomyConfig / ProductConfig / BoardConfig / CosmeticConfig / CaseConfig / WeeklyConfig.
### 1. Аккуратность (одна сетка)
- **Причина «обрезано»**: карточка = CanvasGroup с полем 12 px, ленты висели на 80 px правее карточки и под наклоном → резались CanvasGroup и краем прокрутки. Теперь поле M = 24, ленты карточек лежат на ВЕРХНЕМ крае внутри ширины карточки, без наклона.
- **Один блок цены `Parts.Offer`** (привязан к правому нижнему углу карточки, отступ 24): кнопка; над ней вплотную строка «зачёркнутая цена + −N %» (выровнена по правому краю кнопки); лента POPULAR / MYTHIC+ GUARANTEED / EPIC+ GUARANTEED сидит на верхнем крае своей кнопки; «x1 / x3 / x10» — тёмный чип ВНУТРИ кнопки слева (`ActionButton` + пропсы `extra`, `padLeft`).
- Цена на кнопке ≈ 0.5 высоты, иконка Robux / Cash ≈ 0.62 высоты (было 0.46 / 0.5; у кейсов было 22–26 px). Кнопки кейсов 76 design-px, у больших карточек 72.
- Отступы: внутри больших карточек 24, маленьких 16, между карточками 18. Высоты подняты так, чтобы ничего не наезжало (VIP 300, x2 290, Bundles 240, Weekly 400, Cases 322, Boards 400, Cash 330).
- Зачёркнутая цена: линия тоньше и площе (3 px, −5°), число 30 px.
- Прокрутка: внизу списка подсвечивается последняя вкладка (раньше на Gear горела Weekly).
### 2. Два магазина (общий код `windows/Shop/Base.luau`, разделы `Sections.S.SHOPS`)
- **ROBUX SHOP** — окно `"Shop"` (зелёная шапка, иконка Robux): Featured (Starter Pack, тизер Weekly только с R$-позициями, лучший набор) · Passes · Bundles · Weekly (R$) · Cases (Secret Case первым + Gear/Style Case только с R$-кнопками) · Boards (R$) · Cash-паки. Открывается: плитка Shop в HUD, плашка Cash (раздел Cash), зоны Robux-витрины в лобби (`Opens="Shop"` + `Section`/`Product`, подсветка как в v7).
- **CASH SHOP** — новое окно `"CashShop"` (`windows/CashShop/init.luau`, золотая шапка, иконка пачки купюр, баланс Cash в шапке: ПК — под заголовком, телефон — справа у X): Boards (14 досок за Cash, дешёвые первыми, замок + «LEVEL n» по уровню, есть → EQUIP/EQUIPPED, `BuyBoard`) · Cases (только Cash-кнопки, `OpenCase`) · Weekly (только Cash-позиции, `BuyWeekly`) · Gear (CosmeticConfig `Source="Shop"`, одобренные, `BuyItem`; графика доски подписана «Rookie Camo»). Золотые кнопки, не хватает Cash → серая + тост «Need N more Cash». Пустой раздел (нет Cash-позиции в Weekly) скрывается вместе со вкладкой.
- **LobbyInteract**: значение для builder — **`Opens = "CashShop"`** (домик SHOP). Поддерживаются оба: `"Shop"` = ROBUX SHOP (витрина), `"CashShop"` = CASH SHOP. Запасная зона из `Hut_SHOP.Doormat` теперь открывает CashShop. Цвет таблички: CashShop золото, Shop зелёный.
- LOCKER → «кейсы» теперь открывает CashShop / Cases; VIP → Shop / Passes (как было).
- Theme: `Windows.Shop` (зелёный акцент), `Windows.CashShop` (золото).
### 3. HUD: REWARDS вместо ZONES
- Плитка **Rewards** (иконка подарка, оранжево-золотая) на месте Zones → окно `Playtime` (награды за время, регистрирует ProgressionBoot). Красный бейдж = число готовых наград (`Progression.Playtime` + PlaytimeConfig.ReadyCount). Окно ZONES остаётся (меню PLAY, ZoneLocked).
### 4. Квесты меньше
- `QuestList` в лобби: UIScale 0.78 по умолчанию (−22 %). Телефон 844×390: панель 228×263 px (было ≈ 292×337, 86 % высоты → 67 %). Список в заезде (compact) не менял.
### Stories (+10)
`CashShop_Boards`, `CashShop_Boards_Phone`, `CashShop_Cases`, `CashShop_Cases_Phone`, `CashShop_Weekly`, `CashShop_Gear`, `CashShop_Poor_Phone` (мало Cash, уровень 3: серые кнопки, LEVEL n), `RobuxShop_Phone`, `RobuxShop_Cases_Phone`, `RobuxShop_Bundles_Phone`. Старые `Shop_*` теперь показывают ROBUX SHOP. HUD/квесты — существующие `LobbyHud(_Phone)`, `Quests_Lobby(_Phone)`.
### Проверка (Edit, без Play)
- `loadstring` 228 модулей UI + сторис — 0 ошибок.
- Смонтированы (свежий клон Shared на время монтирования, потом оригинал возвращён, клоны и `StarterGui.__ShopV8Shot` удалены): 10 новых + Shop_Featured/Passes/Bundles/Weekly/Cases/Boards/Cash/Owned/Highlight_Comet/Highlight_Secret/Contents_Secret/Contents_Phone, LobbyHud(_Phone), Quests_Lobby(_Phone), Locker_Board — 0 ошибок/варнингов скриптов.
- Кадры `shots/`: `robux_shop_phone`, `robux_cases_phone`, `cash_shop_phone`, `cash_cases_phone`, `cases_buttons_closeup` (ПК, крупно), `cash_gear_pc`, `hud_phone`, `quests_phone`.
- Play не запускал, Place не сохранял, workspace не трогал, RideDevAutoStart = nil.
### Вопросы Daniil
- В ROBUX SHOP / Cases оставил Gear Case и Style Case с кнопками только за R$ (в CASH SHOP те же кейсы — только за Cash). Если R$-покупка обычных кейсов не нужна — уберу, останется один Secret Case.
- Плашка FREE REWARDS над квестами осталась (дублирует новую плитку REWARDS) — убрать?
### fix2 (11.11, ui-shops-fix2)
- ПК: прокрутка магазинов начинается под шапкой (`Shop/Base.luau` PC scrollPos y 30 → 112, высота 690) и клипует по своему краю — карточки/заголовки больше не заезжают на «CASH SHOP»/«ROBUX SHOP». Телефон не менялся (y 96).
- Только вертикальная прокрутка: ширина холста = контент 880 (раньше 0 → окно минус полоса прокрутки уже холста → появлялась горизонтальная полоса), inset None. Подсветка вкладки = секция, чей заголовок в верхней трети видимой области (низ списка → последняя вкладка, как в v8).
- Квесты: плашка FREE REWARDS убрана из `hud/QuestList.luau` (её делает плитка REWARDS в HUD); проп `playtime` больше не рисуется.
- Проверка (Edit, без Play, свежий клон Shared → оригинал возвращён, клоны/`StarterGui.__ShopFix2Shot` удалены): CASH/ROBUX на 16:9 (кадр 1243×699 = раскладка 1920×1080; 1366×768 — замеры) и телефон 844×390 — верх прокрутки ниже шапки, горизонтальной полосы нет, проход прокруткой: вкладка совпадает с секцией во всех точках.
- Кадры: `shots/fix2_cash_gear_pc.jpg`, `fix2_robux_cases_pc.jpg`, `fix2_quests_phone.jpg`. Place не сохранён, RideDevAutoStart nil.

## v9 direct buy (11.11, ui-v9-direct-buy) — правки Daniil 16:31
Снимок до правок: `docs/snapshots/ui_v9_direct_buy/` (LobbyInteract, Sections, WindowStore).
### 1. Витрины лобби: покупка прямо у доски, без магазина (`src/client/ui/world/LobbyInteract.luau`)
- Зона с атрибутом `Product` = ключ ProductConfig (сейчас PREMIUM BOARDS: Board.Comet / NeonViper / Phantom / Celestial и Item_Seraph = Case.Secret.1) **окно не открывает**. Вместо этого клиентский ProximityPrompt `LobbyBuyPrompt` на `DiscTop` товара (нет DiscTop → на самой зоне): ActionText «BUY Comet — R$ 449», ObjectText «PREMIUM BOARD» / «SECRET CASE», E (геймпад X), тап по подсказке на телефоне, HoldDuration 0, MaxActivationDistance 12, RequiresLineOfSight false.
- Нажал → тот же путь, что кнопка в магазине: `RunClient.BuyProduct(key)` → `MarketplaceService:PromptProductPurchase` (Pass → PromptGamePassPurchase). Лог: `[LobbyInteract] direct buy <key> (id N)`.
- Id = 0 (товары ещё не созданы — сейчас у всех): тост «Product not set up yet» + warn `[LobbyInteract] direct buy <key>: product id = 0…`; бесплатной Studio-выдачи из лобби нет (кнопки магазина в Studio по-прежнему выдают бесплатно через DevAction).
- Куплено (разовые: Board/Item/Bundle/Pass/Weekly) → промпт скрыт, табличка над зоной «OWNED»; обновляется по `Store.DataChanged`. Вне фазы Lobby промпты выключены. Кейсы не бывают «куплены».
- Остальные зоны (Zone_Shop → CashShop, Locker, Daily, Boards) без изменений — открытие по входу в зону.
- Dev-хук для проверок агентов (`ui/WindowStore.luau`, только Studio + Play): атрибут LocalPlayer `UiDevWindow` = "close" закрывает окно, = "<id>" открывает. Нужен потому, что код MCP имеет свой кэш модулей и до WindowStore игры не достаёт.
### 2. ROBUX SHOP: порядок разделов
- `Sections.S.SHOPS.Robux.order` = FEATURED, PASSES, **CASES**, BUNDLES, WEEKLY, BOARDS, CASH (вкладки и секции).
### Проверка
- `luau-compile`: LobbyInteract, Shop/Sections, Shop/init, WindowStore — OK.
- Play ×2 (≤30 с): DAILY авто-открылся → закрыт через `UiDevWindow="close"`; HRP у диска Comet → ProximityPrompt показан (PromptShown), Enabled, Hold 0, Dist 12, LOS false; срабатывание → в логе warn про id = 0 (тост), окно не открылось; HRP внутри Zone_Comet → окно не открылось. Промпты Seraph «BUY Secret Case — R$ 99», Phantom «BUY Phantom — R$ 799».
- Сторис: ROBUX SHOP телефон (section Cases) на свежем клоне Shared + клоне stories → кадр `docs/snapshots/ui_shop_v8/shots/fix3_robux_order.jpg` (вкладки Featured · Passes · Cases · Bundles · Weekly · Boards · Cash). Временные `StarterGui.__ShopV9Shot` / клоны удалены, Shared оригинал на месте.
- RideDevAutoStart/Armed = nil, Place не сохранён, ничего не загружено.
### Для builder
- Табличка витрин сейчас «TAP TO BUY» (атрибут Label) — подходит; при покупке код сам пишет «OWNED».

## v10 music player (11.11, ui-music-v10) — Daniil: «справа вверху, в самом верху — аудиоплеер»
Снимок до правок: `docs/snapshots/ui_music/` (UiRoot, App, Bridge, Theme, MockBridge, Screens). Картинок не загружал. Иконки сделаны из Frame: треугольник — это квадрат, повёрнутый на 45° и обрезанный пополам жёстким UIGradient; паузы и полосы — Frame со скруглением; волны динамика — «)» шрифтом Fredoka. Музыку UI не трогает, он только вызывает `Bridge.Music` (= `Client.Audio.MusicPlayer`, API sound v3).
### Что сделано (`src/client/ui/hud/MusicPlayer.luau`, слой `SnowMusic`, DisplayOrder 6, свой hud-Canvas)
- **Лобби** — полный плеер вверху справа, в строке топбара Roblox: правый край ≤ `GuiService.TopbarInset.Max.X − 8`, следит за `TopbarInset`. Под кнопки Roblox не залезает, на вырезе учитывает `DeviceSafeInsets`. Слева направо: плитка ice с анимированным эквалайзером (4 полосы; на паузе плоские) → название бегущей строкой (22 px; если не помещается, 1.6 с стоит, потом едет 36 px/с по кругу) + автор мелко (16 px) + «1/19» → кнопки ⏮ ⏯ ⏭ 🔊. Кнопка ⏯ подсвечена ice, пока играет. 🔊 открывает под собой слайдер громкости: перетаскивание или тап, шаг 5 %, «60%», `MusicPlayer.SetVolume` (сохраняется тем же путём, что ползунок в Settings). Закрывается сам через 3 с без касаний. Иконка: 1 волна, при ≥ 50 % две, при 0 красный «x».
- **Заезд** — компактный `[♪][⏭]`. ♪ = пауза/играть: нота покачивается ≤ 1 Гц, на паузе тусклая с бейджем «II».
  - ПК: вверху справа, левее Cash заезда (`Theme.Music.RidePc`: правый край dw − 200, y 14). Полосу прогресса, Cash и квесты не задевает (замер: прогресс кончается на x 1365, плеер 1525–1670, Cash 1740+ при 1920).
  - Телефон: правый верхний угол уже занят: строка квеста (x 594–766), R (775–830), сразу под ними BOOST и TUCK (верх кругов на y 70 и 96 px). Свободных 2×44 pt там нет, любое место задевает BOOST или TUCK. Поэтому на телефоне компакт стоит в верхней строке между Cash заезда и STYLE (`RidePhone.left = 196`; при 844×390 это x 169–268, а STYLE начинается с 293). Левый край не заходит левее `TopbarInset.Min.X + 8`.
- **Смена трека**: название «прыгает» (масштаб 1.18 → 1, Back) и на 2.4 с выезжает плашка «NOW PLAYING · Название» с мини-эквалайзером. В лобби она под плеером, на ПК в заезде — под Cash, на телефоне в заезде — под компактом, только название и не шире свободного места до STYLE. Плашка не перехватывает нажатия.
- Плеер скрыт в Results и пока открыто окно (`App.HUDS += "SnowMusic"`). Пока музыки нет (`GetCurrent` = nil), в лобби написано «No music», кнопки ничего не делают.
- Кнопки: 52 design-px (телефон ×0.86 = 45 pt, замер 45×44 px на 844×390; ПК 65 px). Нажатие/наведение как у всех Plate (0.93 + отскок).
- `Bridge.Music` (pcall-require `Audio/MusicPlayer`); `Theme.Music` (тёмная плашка `Hud.Dark` + ice-акцент, новых оттенков нет). Dev-хук только для Studio + Play: атрибут LocalPlayer `UiDevMusic = "Next"|"Toggle"|"Prev"|"Volume"` вызывает onActivated самой кнопки (у агента нет мыши; так же, как `UiDevWindow`).
### Stories (+6): `MusicPlayer_PC` (лобби, слайдер открыт, Next каждые 4 с → плашка), `MusicPlayer_Phone`, `MusicPlayer_Phone_Volume`, `MusicPlayer_Ride_PC`, `MusicPlayer_Ride_Phone`, `MusicPlayer_Ride_Phone_Paused`. Фабрика `Screens.Music(opts)`: лобби-HUD или RideHud + тач + квесты, и поверх плеер. Топбар Roblox подделан: 2 тёмные кнопки слева, `TopbarInset` с x 116. Мок `Bridge.Music` / `Mock.music` в MockBridge.
### Проверка
- `luau-compile`: MusicPlayer, UiRoot, App, Bridge, Theme, MockBridge, Screens, 6 сторис — OK.
- Edit: все 6 сторис смонтированы на свежем клоне Shared и stories — 0 ошибок и предупреждений. Положения замерены по AbsolutePosition (цифры выше); STYLE / R / квесты / BOOST / TUCK не перекрыты. Временные `StarterGui.__MusicShot`, клоны stories и Shared удалены, оригинал Shared на месте.
- **Кадров нет**: `screen_capture` 6 раз подряд таймаут 80 с (в Play вьюпорт был 1×1, похоже, окно Studio свёрнуто). `docs/snapshots/ui_music/shots/` пуст. Посмотреть самому: Hoarcekat → `MusicPlayer_*`.
- Play ×2 (≈10 с + ≈30 с): `SnowMusic` есть, Enabled. Через кнопки (dev-хук → onActivated): Next — «I Will Return B 1/2» → «Finger on the Trigger (b) 2/2», играет новый Sound 9038389225, показана плашка NOW PLAYING; Toggle — музыка остановилась (ни одного Sound группы Music не играет), второй Toggle — снова играет; Prev — назад на 1/2. В консоли ошибок UI нет. `TopbarInset` в Studio = (0,0)–(1,58), то есть вьюпорт свёрнут, топбар не проверен. RideDevAutoStart/Armed = nil, Place не сохранён, ничего не загружено.
### Риски / вопросы Daniil
- Треугольники через UIGradient и вид иконок глазами не проверены (кадров нет) — посмотреть сторис.
- Телефон, заезд: компакт стоит в верхней строке левее центра, а не справа: справа нет места на 44 pt. Ок, или убрать там строку квеста?
- Cash заезда на телефоне (x 16) и плитки лобби могут оказаться под кнопками топбара Roblox (меню/чат слева) — это не новое, но стоит проверить на телефоне.
- Слайдер громкости в Play не двигал (нет мыши) — проверить руками.

## v11 sort/robux/ghost (12.11, правки Daniil 12:55)

### 1. Сортировка — `src/client/ui/util/SortItems.luau` (новый)
`SortItems.sort(list, isOwned, itemOf?)`: сначала ВЛАДЕЕМЫЕ — Secret → Mythic → Legendary → Epic → Rare → Uncommon → Common (порядок = `Theme.RarityOrder` / `Style.RarityRank`, наоборот), внутри редкости `Order` → цена (Price/Cash/PriceR) → имя; затем НЕ открытые по тому же правилу. Надетая не выносится (только метка EQUIPPED).
Подключено: LOCKER вкладка BOARD (слот BOARD) и все слоты косметики RIDER / EFFECTS / GRAPHIC / EDGE / BINDINGS (карточка None/Default остаётся первой), окно BOARDS, ROBUX SHOP → Boards (`S.Boards`), CASH SHOP → Boards (`S.CashBoards`) и CASH SHOP → Gear (`S.Gear`). Проверка логики (luau вне Studio): владеемые Epic, Rare, Common×2 → затем Secret, Mythic, Legendary — верно.

### 2. «R$» текстом → иконка Robux
- Окно Offer и карточка FEATURED уже рисовали цену через `P.Offer` / `P.Strike` (ImageLabel `Theme.Img.Robux`) — без изменений.
- `hud/OfferPill.luau`: «R$ 149 -67%» → иконка `Theme.Img.Robux` 20×20 + «149  -67%».
- `Shop/Sections.luau` PASSES, ленточка «ONLY 2 R$!» → «ONLY 2» + иконка: `Badge` получил проп `icon` (картинка сразу после текста), `Card` — `ribbonIcon`.
- `world/LobbyInteract.luau` ProximityPrompt ActionText: «R$ %d» → глиф `\u{E002}` (картинку в системный промпт не вставить; отрисовку глифа системным шрифтом в Studio ещё не видел — см. ниже).
- Прочие «R$» в src — только комментарии/конфиги, не тронуты.

### 3. Призрак рекорда по умолчанию ВКЛЮЧЁН (Daniil 12.11)
- `DataService`: TEMPLATE `Settings.HideGhost = false`, `DataVersion` 4 → 5; миграция: профили с DataVersion < 5 один раз получают `Settings.HideGhost = false` (признака «менял сам» нет). Дальше выбор игрока сохраняется.
- `RunClient/Settings.luau`: дефолт `HideGhost` = false, `GhostEnabled()` = true, пока игрок не включил Hide Ghost. `ui/SettingsStore` Defaults `HideGhost = false`. `RunManager` showGhost — комментарий. Переключатель Hide Ghost в Settings остался.
- `docs/GDD.md` §3-bis обновлён.

### Проверка
- `luau-compile` 13 изменённых файлов — 0 ошибок.
- Studio: всё время работы (~20+ мин) был в чужом Play (не мой, Play начался до меня) — Edit-монтаж сторис LOCKER / CASH SHOP / Offer, свой Play и кадры НЕ делал; Play не трогал, Place не сохранял, ничего не загружал. **Нужно**: при Edit — сверка синка Rojo (`ui.util.SortItems` в Play-копии отсутствовал — Play стартовал до правок), сторис на свежем клоне Shared, 1 Play ≤30 с (порядок LOCKER, иконка в OfferPill, глиф в промпте витрины).
- Мусор: в корне проекта `_to_delete/` (пустой `_tmp` и `e.err` — удаление в папке запрещено), удалить вручную.

## v12 (12.11, правки Daniil 14:54)

1. **TAP TO BUY убран** — `ui/world/LobbyInteract.luau`: `CONFIG.SHOW_SIGNS = false`, таблички над зонами не строятся ни у одной зоны (включая Product / Secret Case). ProximityPrompt покупки остался.
2. **LOCKER → INVENTORY** — плитка HUD (`hud/Lobby.luau`, label "Inventory") и заголовок окна (`windows/Locker/init.luau`, "INVENTORY"). Ключ окна `"Locker"` не менялся. Других видимых текстов «Locker» (тосты, обучение) в src нет. Вывеска лавки — builder.
3. **Сортировка** — `util/SortItems.luau`: владеемые от Common к Secret, затем не открытые тоже от Common к Secret; внутри редкости Order → цена → имя. Проверено в Play: `Rare, Legendary, Secret (владеемые) → Common, Common`.
4. **INVENTORY → Graphic без дублей** — в списке только графика надетой доски (`CosmeticConfig.Board == equippedBoard`, у старых без поля — `Cosmetics.hasDeck`) + Default; при смене доски список пересобирается (данные из Store). Доска без своей графики → под Default надпись «No graphics for this board». По конфигу: Rookie/Pine по 6, Glacier 2, Dragon — пусто.
5. **DropIn → меню PLAY** — `RunClient/init.luau`: `onDropIn` при входе пешком шлёт новый сигнал `RunClient.DropInMenu(zone, line?)`, а `UiRoot` открывает `Play` (zone/line зоны). Заезд стартует только из меню (PlayStart). `RunClient/DropIn.luau`: одно срабатывание на вход, повторно — после выхода из всех зон DropIn. Автошаг `DropIn.StepIn` (RideDevAutoStart, фолбэк AGAIN) стартует сразу, как раньше (окно 5 с). Проверено в Play: вход в DropIn3 → открылся PLAY (PEAK · Main Line, GO!), доски на персонаже нет (заезд не начался).
6. **DAILY цвета по типу** — клетки с Cash: `Theme.Section.Green.Card` + обводка `Outline` (как Cash-карточки магазинов), сумма белая с зелёной обводкой; клетка доски — цвет её редкости (`Style.RarityFill/RarityEdge`); забранные — серые как раньше.
7. **DAILY день 7 = доска DailyLegend «Golden Week»** — `EconomyConfig.Daily.Boards = { [7] = "DailyLegend" }`, `Rewards[7] = 50000` (Cash-компенсация, если доска уже есть; раньше 6000). Сервер `EconomyService.claimDaily`: не владеет → `OwnedBoards.DailyLegend = true` (ответ id = "DailyLegend", тост «Golden Week is yours!»); владеет или Id нет в BoardConfig → +50 000 Cash. UI клетки 7: `BoardView` (нет модели → Part-заглушка в цвете редкости, без ошибок) + плашка LEGENDARY + имя (владеет → «+50,000»). Zap не менялся.

Playtime не трогал. Проверка: luau-compile 10 файлов OK; Rojo синкает Shared и клиент (сверено в Edit); 1 Play без ошибок в Output. Окно INVENTORY/вкладку Graphic в Play открыть не удалось (execute_luau требует свой экземпляр WindowStore, окно PLAY было поверх зоны) — фильтр Graphic проверен по конфигу в Play, заголовок — по коду. Кадров нет: screen_capture не ответил (80 с). Place не сохранён, ничего не загружено.

### v12 — остановка у DropIn (лид 12.11)
- `RunClient/init.luau`: пока меню PLAY открыто из DropIn — `WalkSpeed/JumpPower/JumpHeight = 0`, скорость гасится. Окно закрыто/заменено без старта (`UiRoot` → `WindowStore.changed` → `RunClient.DropInMenuClosed()`) — скорость возвращается и `MoveTo` на 8 studs назад к лобби (против склона); если через 1,2 с всё ещё в зоне — перестановка. Старт из меню (`PlayStart`) — скорость возвращается без отступа. Новый персонаж сбрасывает заморозку.
- «Ниже края вне заезда»: раз в 0,5 с в фазе Lobby (не Return, не playPending) — если персонаж вниз по склону от зоны DropIn (≤260 studs по горизонтали) и ниже её низа на 14+ studs → `PivotTo(Return.Target())` (LobbyReturn) + print.
- Play ~25 с: в лобби стоит (ложных телепортов нет); вход в DropIn → WalkSpeed/Jump = 0, заезда нет; поставлен на склон на 61 stud ниже края → телепорт на LobbyReturn, скорость 16 вернулась. Закрытие меню с отступом в Play не прокликано (окно закрывается только кликом, из скрипта проверки — другой экземпляр WindowStore) — путь проверен по коду.
