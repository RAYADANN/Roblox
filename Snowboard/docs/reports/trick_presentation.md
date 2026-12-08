# Trick presentation v1 — подача трюков как в SSX (trick-presentation, 10.11)

**Статус:** код готов, `luau-compile` — все файлы проекта компилируются, необъявленных переменных нет (luau-analyze показывает только глобалы Roblox).
**Studio не запускал:** весь срок работы замок держал terrain-c (14:02–15:30 мск, WriteVoxels). Поэтому не было ни require/mount сторис в Edit, ни Play.
**Нужен 1 Play ≤30 с, когда замок освободится:** в консоли должны быть `[Vfx] ready v5 hooks 11/11`, `[Audio] ready` и `[Snowboard] UI ready`.
Ride/* не трогал. В Roblox ничего не загружал. Новых VFX-ассетов нет.
Снимок до правок: `docs/snapshots/trick_presentation/`.

## 1. VFX (`src/shared/Fx.luau`, блок «v5» в конце + мелкие правки)
Новых шаблонов нет. Каждый слой — `Clone()` эмиттера из `ReplicatedStorage.Assets.Vfx` (текстуры художников сохраняются), потом в коде меняются цвет, размер, ориентация и тайминг.
Источники: Boost.Flash (вспышка), Pickup.Ring (кольцо), Crash.Glitter (блик), Land.Chunks/Puffs (снег), Boost.Streaks (штрихи), Rider.BoostStream.Sparks, Rider.BoostTrail (лента).
- Шаблоны, построенные в коде (`derived`), подхватывает существующий пул `pool()`. Эффекты, привязанные к телу (`playAttached`), работают так: 3 слота на тип, вложения переносятся на нужную часть тела, есть `LockedToPart`. Если персонаж пересоздан, слот собирается заново.
- Ограничения: всё, что дальше `Fx.FAR` (260), не играет. Кулдауны: SpinRing 0.1 с, Grab 0.08 с, Pop 0.1 с, ComboBank 0.3 с. `Prewarm` строит новые пулы. `StopRider`/`Sweep` гасят ленты, искры и удержанный буст.

| Хук | Что видно |
|---|---|
| `SpinRing(rider, axis)` | Кольцо в плоскости вращения вокруг тела (бело-ледяное, крутится) + 5 бликов-завихрений. Кольца чередуются по размеру 1 / 0.82 — получается спираль. |
| `TrickTrail(rider, mult)` | Две ленты: с носа и с хвоста доски. При вращении рисуют спирали. Цвет по множителю: ×1–2 лёд, ×3–5 золото, ×6+ огонь; `-1` = Uber (фиолет→золото); `0` = стоп. |
| `Grab(rider, name)` | У руки, ближайшей к доске: вспышка 0.13 с + кольцо + 6 бликов (белый→золото). |
| `Uber(rider, name)` | Вспышка 0.2 с (белый→фиолет), двойное ударное кольцо (золото, потом фиолет через 0.09 с), 26 искр + 18 штрихов в мир, мерцание через 0.16 с. Лента переходит в цвета Uber. |
| `Pop` | Маленький снежный «пуф» (шаблон Land ×0.45). |
| `LandClean` | Бело-ледяное ударное кольцо на снегу (до 16 studs), блик, 10 бликов, 4 доп. клуба. Сам «пуф» по-прежнему даёт `Fx.Land` из Ambient. |
| `LandSloppy` | Серые комья вбок + тусклые клубы, без бликов (читается как «плохо»). |
| `GrindStart/Stop` | Петля искр и штрихов из-под доски назад по ходу (белый→жёлтый→оранжевый, гравитация). На входе залп 10, на выходе 5. |
| `BoostTrail(rider, on)` | Удержанный Boost: стрим + лента горят, пока on. 1-секундный `Fx.Boost` бустера их не гасит. |
| `ComboBank(rider, cash)` | Над райдером: золотая вспышка, кольцо и фонтан «монет»-бликов; количество зависит от cash. |

`src/client/Vfx/Ambient.client.luau`: в конце строка `[Vfx] ready  v5 hooks N/11` (N меньше 11 = какой-то хук не загрузился).

## 2. UI
- **`hud/TrickCallouts.luau`:**
  - Имя длиннее 24 символов переносится на 2 строки (до 100 px, ужатие до 26 px), например «CAB DOUBLE RODEO 1080 INDY METHOD TWEAK».
  - Полоска твика под именем, пока держится грэб (атрибуты `Grab`/`Tweak`): засечка на 0.8, при ≥ 0.8 надпись «TWEAK!» золотом.
  - Красная плашка «REPEAT ×0.5» у очков, если `variety` < 1. На чипах бонусов то же.
  - Восклицание по очкам `Ride.Trick kind="Air"`: NICE! (≥250, лёд) / HUGE! (≥700, золото) / MASSIVE! (≥1500, огонь) / INSANE! (≥2800, фиолет; все Uber). Появляется рывком 2.3→1, держится ~1 с. Ряды сверху вниз: имя → восклицание → CLEAN/SLOPPY → чипы.
- **`hud/TrickLook.luau`:** `HypeMax`, цвет `Uber`, таблица `Exclaims` + `Exclaim(points)`. Единственный источник порогов: звук читает ту же таблицу.
- **`hud/HypeMeter.luau` (новый):**
  - Вертикальная шкала Hype у левого края (ПК 12,110; телефон 8,140; высота по экрану). Источник — атрибут `Hype`, заливка золото→фиолет, 4 сегмента, белая вспышка на каждом росте.
  - Шкала полная (`HypeChanged.uberReady` или Hype ≥ max): рамка пульсирует золотом, выезжает плашка «UBER READY» + «E IN THE AIR» / «TAP UBER IN AIR».
  - `Boosting`: надпись BOOST, заливка огненная и мерцает.
- **`hud/RideHud.luau`:** подключён HypeMeter (только в фазе Riding). Подсказки ПК по v5: A/D Edge/Spin, W/S Weight/Flip, A+W Off-axis, Space Jump, **LMB Grab**, **E Boost/Uber**, Shift Tuck, C, F, R. Строки ужаты, 10 строк = 340 px.
- **`hud/TouchControls.luau`:** новая кнопка BOOST (оранжевая, удержание, над SWITCH, слева от GRAB) → 8-й аргумент `SetTouchInput(..., boost)`. Внутри заливка = Hype. При полной шкале кнопка превращается в **UBER** (фиолет, пульсирующее золотое кольцо, «READY!»).
- **Сторис** (через существующие моки; `MockBridge` += `HypeChanged/Boost/Event`, `Mocks` += `LongSteps`, `ExclaimTricks`, `Screens.Ride` += `hype`, `hypeLoop`, `trickLong`, `exclaims`): `RideHud_UberReady`, `RideHud_HypeLoop`, `RideHud_Phone_UberReady`, `RideHud_Phone_Hype40`, `RideHud_TrickLong`, `RideHud_Phone_TrickLong`, `RideHud_Exclaims`.

## 3. Звук (`Audio/Sfx.luau`, `shared/SfxConfig.luau`)
| Событие | Звук |
|---|---|
| `Ride.Event "SpinRing"` (каждые 180°) | «вжух» `Spin` (3 вариации). Pitch +5 % за каждый полуоборот в полёте (до +30 %). Старый whoosh по атрибуту `Trick` работает только пока SpinRing не приходил. |
| `Grab` | прежний шлепок + **`GrabRustle`** (Cloth Movement 24, PSE 9113824230) |
| атрибут `Tweak` ≥ 0.8 | **`Tweak`** (REVERSE NOISE HARD END 01, APM 9043342825, ×1.8), один раз за грэб |
| `UberStart` | прежние Uber-хит + MusicHit + `Boost`-рывок поверх |
| грайнд | уже был (GrindStart + GrindLoop) — не менял |
| восклицания (`Ride.Trick kind="Air"`, +0.12 с после посадки) | NICE — Coin Pickup ×1.35; HUGE — All It Takes Sting 2 (APM 9047103106); MASSIVE — Yes Sting 2 (APM 9046178426, запас: Through the Roof 1840076509); INSANE — Toccata (sting) (APM 1840028292). Стингеры идут в группу Music. |
Все звуки — официальные PSE/APM из Creator Store, ничего не загружено. **Кандидаты: ждут «да» Daniil** (прослушать в dev-панели «[»). Длины стингеров (~2–3 с) в Studio не замерены.

## Проверка
- `luau-compile` всех `src/**/*.luau` — OK.
- Edit/Play — **не выполнено** (замок terrain-c).

## Риски / открыто
1. Ни один эффект не видел глазами: размер колец на теле, лента на доске (вложения у кончиков по `TrailPoint`), направление искр грайнда. Если не так — правятся числа в `BUILD.*`/`trickTrails`/`grindAtt`.
2. `LockedToPart` на HumanoidRootPart: если Ride крутит не root, а только позу, кольцо SpinRing не вращается вместе с телом. Это нормально: ось берётся из `axis`.
3. Восклицание и CLEAN приходят одновременно — возможна перегрузка. Если много, можно показывать только HUGE+.
4. Кнопка BOOST на телефоне — 5-я в правом кластере. Проверить на маленьком экране (сторис `RideHud_Phone_UberReady`).

## Файлы
`src/shared/Fx.luau`, `src/client/Vfx/Ambient.client.luau`, `src/client/ui/hud/{TrickCallouts,TrickLook,HypeMeter(новый),RideHud,TouchControls}.luau`, `src/client/Audio/Sfx.luau`, `src/shared/SfxConfig.luau`, `src/ui/stories/{MockBridge,Mocks,Screens}.luau` + 7 новых `*.story.luau`.
