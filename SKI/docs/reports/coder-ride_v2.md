# coder-ride v2 — switch-зеркало + эффектные трюки (SKI) — 15–16.11

Основание: GDD «Правки Daniil 15.11 21:18–21:29» п.2 (switch = зеркальное управление) [Утверждено] и п.3 (трюки «игра, а не жизнь»).
Снимок до правок: `docs/snapshots/ride_v2/` (папка Ride + RideConfig + TrickConfig). Place не сохранён, ничего не загружено.

## 1. Switch = зеркальное управление [Утверждено]
- `Ride/Controller.luau` → `mirrorSwitch`: когда едешь спиной (Dir < 0), A/D (кант, спин, баланс на перилах) и W/S (вес, сальто, Nose/Tail Press) работают наоборот. Одна точка для клавиатуры, геймпада и тача (вход идёт из Input.Get и от туториала).
- Защёлка: зеркало меняется только когда стик в нейтрали — зажатая клавиша не «переворачивается» посреди дуги, спина или на посадке 180.
- Выбор грэба и Uber читает «сырой» стик (`c.RawInput`) — таблица «стик вверх = Truck Driver» одна и та же в switch (иначе в switch менялись бы грэбы местами). Если Daniil хочет зеркалить и грэбы — одна строка в `AirStep.stickDir`.
- Выключатель: `RideConfig.SwitchMirror = true`.
- **Где UI мог бы показать «SWITCH — управление зеркально»** (UI не трогал): (1) `StanceTag` в HUD — при Switch добавить подстроку «⇄ управление зеркально» на 2–3 с при каждом входе в switch (событие `Switch` с true); (2) туториал — отдельный шаг после первого F: «Едешь спиной — A/D и W/S наоборот»; (3) тач — на кнопке SWITCH иконка ⇄ подсвечивается, пока активно.

## 2. Трюки «игра, а не жизнь»
Новые каналы поз (контракт для всех, кто пишет позы):
- `TiltPitch/TiltRoll/TiltYaw` — поворот **всего** райдера (тело + лыжи + отпущенные лыжи/палки) вокруг HRP: реально наклонённая ось офф-аксиса, супермен, стойка на руках (`RiderTricks.Whole`, `Rider.Apply`).
- `LSkiFree/RSkiFree` + `L/RSkiFX/FY/FZ/FPitch/FYaw/FRoll` — лыжа отщёлкивается от ботинка и летает сама; рука-грэб следует за лыжей (`SkiPose`).
- Используются и прежние `LSki*/RSki*`, `Split/SplitZ`, `L/RPole*`.

Грэбы (GDD §4.2, имена по референсам sheet_A; `TrickConfig.Grabs` переименованы в лыжные): Safety (нейтраль), Truck Driver (W), Tail (S), Mute (A), Critical (D), Japan (W+A), Iron Cross (W+D), Blunt (S+A), Daffy (S+D). Каждый — свой силуэт с камеры сзади-сверху; твик — вторая, заметно бóльшая форма (лыжи до вертикали, крест до 70°, шпагат 1.45 stud, поворот всего тела). Клип: подход с антиципацией → OutBack-доводка; руки на пружинах (follow-through).
Вращения: 4 стиля спина (Tight, Helicopter/Open — руки и палки «винтом», Lead — рука бросает вращение, Cross — лыжи крестом), сальто — жёсткая группировка / складка; разгон перед прыжком (Wind) и раскрытие перед посадкой (Open) — шире.
Офф-аксисы: 5 поз с наклонённой осью — Cork, Rodeo, Misty, Bio, Flatspin; `Driver.OffKind` выбирает по скоростям вращения, `Tricks` называет так же.
Названия вращений по GDD §4.1: «Right 540», «Switch Left 540», «Right Cork 720», «Left Bio 540», «Right Flatspin 360», «Right Misty 540 Mute Tweak» (проверено в Edit). Cab/Frontside/Backside/McTwist/Underflip убраны.
Uber (GDD §4.4, длительность/окно из TrickConfig не менял): Superman (лыжи сброшены и пойманы над головой, тело плашмя), Helicopter Poles (палки винтом над головой + плоский 360), Pole Handstand (стойка на руках на скрещённых палках, лыжи V в небо), Kip Flip (лыжи висят крестом, сальто без них), Iron Cross Sky (гигантский крест, палки V), Ski Juggle (лыжи 2 круга по орбите вокруг тела). Каждый: антиципация (присед, руки назад) → OutBack → «живой» пик → к 0.8 клипа лыжи на ботинках.

## 3. Проверка
- Лист кадров: `docs/reports/shots/tricks_ski_v2_sheet.jpg` — 20 кадров (9 твиков, 5 офф-аксисов, 6 Uber), Edit, R15, камера сзади-сверху. Найдено и исправлено по кадрам: Iron Cross/Daffy/Critical/Truck Driver плохо читались с камеры → лыжи круче + поворот тела; в стойке на палках лыжи висели в 2 stud от ботинок (пивот тела ≠ пивот лыж) → исправлено в Rider (зазор 0.19).
- Edit: синтаксис всех модулей Ride + конфигов — 0 ошибок (loadstring); имена трюков и таблица грэбов (в т.ч. в switch) — верно.
- Play 20 с (TutorialDevAuto + DevPlayStart="1:Center", после Stop сброшены): 0 ошибок скриптов, только предупреждения ассетов; **но загрузка Studio заняла 20.3 с — до заезда Play не дошёл**. Зеркало в езде, Uber и грэбы в движении в Play не проверены → Daniil проверит катанием.
- Слабое место: Superman с камеры сзади читается как «летит плашмя» — лыжи над головой закрыты телом. Если Daniil захочет — развести лыжи в стороны «крыльями».

## 4. Правки вне зоны (запросы)
- coder-systems: `QuestConfig.Grabs` / `QuestLogic` ещё с досочными именами (Indy, Melon…) → заменить на 9 лыжных (Safety, Truck Driver, Tail, Mute, Critical, Japan, Iron Cross, Blunt, Daffy), иначе квесты «сделай грэб X» не засчитаются.
- ui: подсказка switch (п.1); моки `ui/stories/Mocks.luau` с «Frontside/Backside/Indy».
- vfx: Uber-эффекты по новым именам (Fx.Uber получает имя — Helicopter Poles, Pole Handstand, Kip Flip, Iron Cross Sky, Ski Juggle).

## 5. Файлы
`src/client/Ride/`: Controller, AirStep, Tricks, RiderTricks, SkiPose, Rider, Anim/Player, Anim/Library, Anim/Styles, Anim/Ubers, Anim/Driver; `src/shared/`: RideConfig (SwitchMirror), TrickConfig (Grabs, Ubers).

## Тест Daniil
rojo serve → Play → на трамплине: Shift/ЛКМ + стик — 9 грэбов (держи дольше — твик); A/D + W/S вместе — офф-аксис; полная Hype + E в воздухе + направление — Uber. F — switch: A/D и W/S теперь наоборот (отпусти стик после разворота).
