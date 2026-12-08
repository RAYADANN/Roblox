# VFX v2: Bike (vfx-v2, 13.11, 21:50–22:40 мск)

Отзыв Daniil от 13.11 21:48 исправлен. Позже Daniil попросил «финишеры покачественнее», финишеры переделаны (v3, см. ниже). Place не сохранён, сохраняет lead.
Снапшот старых шаблонов: `ServerStorage._snapshots.vfx_v1` (11 шаблонов + Demo_v1).

## 1. Исправления по отзыву
- **ComboTrail.** Вместо «предмета» теперь настоящие `Trail` на осях колёс (RearAxle/FrontAxle):
  - Core: бело-горячий, 0.32 с;
  - Glow: цвет тира, 0.6 с;
  - Haze: широкий слабый слой, 0.85 с.
  - Все слои FaceCamera, LightEmission 1, WidthScale сходит в 0, поэтому жёстких краёв нет.
  - Цвет тира берётся из атрибутов Tier1/2/3/Uber.
  - Sparkle и Motes на задней оси.
  - На выставке 2 байка ездят по кругу: Tier3 (огонь) и Tier1 (лёд).
- **TireTrack.** Плоский `Trail` на каждое колесо, 3.5 с, на подложке из грунта или песка. Велосипед ездит по кругу, колея рисуется вживую.
- **Boost.** Превью-Beam убраны. LineL, LineR и Wake теперь настоящие Trail, байк едет.
- **UberBurst — чёрная обводка.** Виноват эмиттер `Shards`: у текстуры IceShard 17088300017 чёрный фон, а стоял LightEmission 0.4. Поставлен LightEmission 1 (аддитив).
  - Проверены все эмиттеры в Assets.Vfx на текстуры с чёрным фоном (Embers, Streak, Rays, IceShard, Star4, ShockBurst) при LightEmission < 1. Нарушений больше нет.
- **Выставка** перестроена: `workspace.VFX_Showcase`, 6 рядов (папки по группам), шаг 22 studs.
  - Ряды: Riding Z −3175 · Tricks −3220 · Bike Auras −3265 · Trails −3310 · Crash Finishers −3355 · World −3405.
  - Пьедесталы подняты на 3 studs над травой. На каждом табличка «название · группа · тип» и неоновая полоса цвета группы.
  - Велосипеды настоящие, из `Assets.Bikes`.
- **Demo v2** (`require(workspace.VFX_Showcase.Demo)(30)`) работает в Edit, время конечное:
  - движение по кругу через BulkMoveTo от сохранённых смещений, без накопления ошибки float;
  - колёса крутятся;
  - one-shot эффекты повторяются по атрибуту DemoPeriod;
  - анимируются поп-текст (Pop), подъём (Rise) и Beam-молнии (Bolt);
  - фликер света.
  - Новый запуск останавливает старый: атрибут `DemoRun`.

## 2. Новые шаблоны (`ReplicatedStorage.Assets.Vfx`)
- **BikeAura.\*** (10 шт., Loop):
  - Phantom: синий огонь на ободах (LockedToPart), призрачный туман и Trail-шлейф;
  - LavaCore: угли, искры и языки огня из трещин, огненные обода;
  - FrostCrystal: морозный пар с колёс, снежинки, блики;
  - Dragon: дым, пламя и угли из пасти;
  - Hoverbike: пульсирующие кольца в плоскости колёс, подсветка снизу, выхлоп;
  - RocketRider: два сопла (ядро, пламя, дым, искры);
  - Celestial: звёздная пыль, туманность, кольца-планеты. Байка нет, показан на Gravity;
  - StormBringer: туча над рамой, дождь, молнии на ободах. Байка нет, показан на SharkBite;
  - NeonViper и NeonRush: неоновые искры с ободов, штрихи.
  - Свой PointLight у каждой ауры: атрибут Loop, у части ещё Flicker.
- **Trail.\*** (6 шт. на продажу): TrailFire, TrailNeon, TrailRainbow, TrailStars, TrailLightning, TrailSmoke. Каждый — настоящий Trail на задней оси + 2 слоя частиц.
- **CrashFinisher.\*** (6 шт.) и **BoneCrack**. Версия v3, после «покачественнее»: рецепты как у Snowboard FxPro.
  - Слои: вспышка (1–3 кадра, LockedToPart) → ядро → кольцо или волна → обломки и искры → дым или шлейф + PointLight.
  - Big Boom: огненный шар Fire2 4x4, шипастое кольцо 6→34, камни, угли, тёмный дым.
  - Confetti Pop: вспышка-звезда, кольцо, флипбук конфетти ×3, 4 одноцветных эмиттера бумажек.
  - Thunderstrike: 3 Beam-молнии с неба (0 / 0.28 / 0.55 с, мерцание), флипбуки Bolt, кольцо, светящаяся трещина, 3 вспышки света.
  - Soul Leave: бледный удар, кольцо призрачного дыма, вверх улетает «душа» (свечение + полупрозрачная маска-череп + клочья), блики.
  - Shockwave: вдох-кольцо 0.1 с → вспышка с анаморфным бликом → лучи → кольцо и волна по земле → радиальные штрихи и пыль.
  - Ground Burst: брызги грунта, гейзер и корона грунта, комья, крошка, пятно-кратер, дымка.
  - BoneCrack: шипастая вспышка + игла, красное «болевое» кольцо, костяные осколки, текст «CRACK!» (BillboardGui, атрибут Pop).
- **Игровые:**
  - GrindSparks (пеги на перилах, станция с рельсом);
  - ManualDust (байк в мануале);
  - WaterSplash (Spray loop + Splash one-shot + круги);
  - LeafKick;
  - NewRecord (с текстом);
  - LevelUp (с текстом);
  - DropIn.
- **Ambient.\***:
  - ForestLightShafts: Beam-лучи + пылинки;
  - FallingLeaves;
  - CanyonHeat: марево (фейк, искажений в Roblox нет);
  - DustWind.
  - Каждый — Part `Volume` с эмиссией по объёму.
- **Итого:** 237 ParticleEmitter, 23 Trail.

## 3. Контракт для coder (модуль Fx)
- У Attachment, Part и BillboardGui есть атрибут `Anchor`:
  - варианты: RearAxle | FrontAxle | Wheels (обе оси) | Root | Seat | Head | Tail | Ground | GroundFront | GroundMid;
  - старые шаблоны: RearWheel = RearAxle;
  - атрибут `Offset` задаётся в пространстве байка, −Z вперёд.
- У Trail атрибуты `Anchor`, `A0` и `A1`: оффсеты двух аттачментов от якоря.
- Эмиттеры:
  - Loop: `MaxRate` (на выставке — полная сила, в заезде ~×0.5);
  - OneShot: `Emit` + `Delay`.
- PointLight:
  - `Loop` (горит всегда), `Flicker`;
  - для one-shot: `Brightness`, `Duration`, `Delay`.
- Beam с атрибутом `Bolt`: `Dur`, `Delay`, `Width`, `Flicker`. Код анимирует ширину и CurveSize, как FxPro.playBeam.
- BillboardGui с атрибутом `Pop`: punch-in текста. Part с атрибутом `Rise` больше не используется.
- Сборка в Edit: `ServerStorage._vfxlib` (хелперы) и `ServerStorage._vfxshow` (станции и mount). Оба с атрибутом DevOnly, перед публикацией удалить вместе с `VFX_Showcase`.

## 4. Решения (Daniil ушёл, вопросы не задавал)
- Нет моделей Celestial и StormBringer. Их ауры показаны на ближайших по форме MTB: Gravity и SharkBite.
- Ауры на выставке ездят медленно (11 studs/s), чтобы был виден шлейф. Трейлы ездят на 20 studs/s.
- Огонь на ободах у Phantom и LavaCore сделан LockedToPart: «кольцо огня» на колесе, без хлопьев в воздухе.
- В Snowboard у флипбука Explo были видны рамки кадров. Поэтому в Big Boom вместо него Fire2 (как в Snowboard v3).

## 5. Текстуры
- Только уже используемые в Snowboard и Bike. Ничего не загружено, новые не нужны.

## Скриншоты (`docs/reports/vfx_v2/`)
- `01_tricks_combotrail_real_trails.jpg` — ComboTrail: настоящие трейлы в движении; на фоне ряд Bike Auras.
- `02_bike_auras_and_trails.jpg` — ауры Dragon и Hoverbike, позади трейлы.
- `03_crash_finishers_peak.jpg` — финишеры v3 на пике (стоп-кадр в 0.3 с): Big Boom, Confetti Pop, Thunderstrike.
- Soul Leave, Shockwave, Ground Burst, BoneCrack (с CRACK!) и World смотреть на месте. Demo запущен на 30 мин.

## Тех
- Бюджет:
  - самый тяжёлый финишер — Big Boom, ~110 частиц на пик;
  - аура в заезде — ≤ ~60 частиц/с (MaxRate ×0.5).
- На выставке 28 движущихся байков. В Edit Studio это держит.
- Для захвата экрана текст CRACK! на выставке выставлен с AlwaysOnTop=false. В шаблоне AlwaysOnTop=true.
