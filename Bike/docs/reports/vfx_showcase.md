# VFX Showcase — Bike (vfx-showcase, 13.11, 21:31–22:00 мск)

## Что сделано
- **Шаблоны:** `ReplicatedStorage.Assets.Vfx.<Name>` — 11 эффектов, 71 ParticleEmitter, 4 Trail, PointLight-вспышки. Собраны в Studio, а не кодом в игре: код (модуль `Fx`) только клонирует и проигрывает их.
- **Выставка:** `workspace.VFX_Showcase` — 12 станций у лобби V2, в 2 ряда по 6, шаг 18 studs:
  - ряд A (Z −3200, X −45…45): езда;
  - ряд B (Z −3240): события.
  - Каждая станция — Model из следующих частей:
    - `Pedestal` (12×12) + `Trim`;
    - `Bike` — копия `_BikeShowcase.Dusty`, едет в сторону −X;
    - `Carrier`/`GroundCarrier` — невидимые носители Attachment;
    - `Fx` — копия шаблона, Trail оставлены как эталон;
    - `Sign` — BillboardGui: название (англ.) + подпись.
  - Атрибут `Template` указывает путь к шаблону.
  - Велосипеды трюковых станций висят в воздухе на стойке: +4.5 studs, наклон 12°.
- **В Edit без Play:**
  - Loop-эффекты включены (`Enabled`, `Rate = MaxRate`).
  - One-shot-эффекты повторяются каждые 2.6 с через `workspace.VFX_Showcase.Demo` (ModuleScript). Сейчас Demo запущен на 40 мин. Повторный запуск из командной строки: `require(workspace.VFX_Showcase.Demo)(10)` (минуты, цикл конечный).
- **Trail в Edit не видны** (нет движения). Поэтому рядом стоят `Preview_*` Beam с тем же цветом и прозрачностью (атрибут `PreviewOnly`) — только для показа.

## Станции и слои
| # | Станция / шаблон | Тип | Слои | Реф |
|---|---|---|---|---|
| 1 | DustTrail · Forest / · Canyon (`DustTrail.Forest/Canyon`) | Loop, Rate ∝ скорости | Plume (SMOKE4, тёмный грунт → светлый, 0.9–1.4 с), Kick (клочья у колеса), Haze (длинный низкий хвост 1.6–2.4 с), Grit (комья 2x2, гравитация), Specks | Descenders Next 01/02 |
| 2 | BrakeSkid (`.Forest/.Canyon`) | Loop, Rate ∝ торможению; зеркалить X по стороне заноса | Fan (веер вбок-назад), Clods, Spray, Low (дымка) | Descenders 03 |
| 3 | LandDust (`.Forest/.Canyon`) | OneShot × удар | Ring (кольцевой выброс 14 клубов по земле), Puff, Haze (задержка 0.05), Pebbles, Scuff (плоское пятно) | Descenders 03 + JJS 05/06 |
| 4 | TireTrack (`.Forest/.Canyon`.Ribbon) | Trail на колесо, HalfWidth 0.3, 3.5 с | тёмная колея → прозрачная | Project MX 05 |
| 5 | SpeedLines (Part `Box` + атрибут OverlayImage) | Loop при скорости > 60 % | Lines (игла Line, VelocityParallel, **Rotation 90** — иначе встаёт поперёк), Motes; оверлей экрана = LINES из Snowboard | Bike Universe 07 |
| 6 | CleanLand | OneShot (вместе с LandDust) | Shock (плоское кольцо бело-ледяное), Echo, Blink, Flare (горизонтальная игла), Glints, свет | Snowboard LandClean, TSB 14 |
| 7 | TrickFlash | OneShot у Root | Core, Ring (шипастое), Spin (плоское вращ. кольцо), Streaks, Glints, свет; цвет — по тиру комбо | Snowboard Grab/SpinRing, TSB 08/10 |
| 8 | ComboTrail | Trail ×2 + Sparkle | ленты Face-camera, атрибуты Tier1 (лёд) / Tier2 (золото) / Tier3 (огонь) / Uber (фиолет) | Bike Universe 08, MAVRIX 11, Snowboard TrickTrail |
| 9 | UberBurst | OneShot, подготовка 0.14 с | Implode+Gather (фиолетовое сжатие) → Flash, Glow, Rays×2, Ring, Echo, Shatter, Shards (белые кристаллы), Streaks, Sparks, Twinkle, свет | Snowboard vfx_v3 02/19/22 + MAVRIX 12 |
| 10 | CrashImpact (`.Forest/.Canyon`) | OneShot × сила удара | Star (0.08 с), Blast (клубы грунта), Clods, Grains, Haze (1.6–2.4 с), Scuff | Bike Universe 14 + Descenders 03 + JJS 01 |
| 11 | Boost | Stream (Loop) + Kick (OneShot) + Lines (Trail ×2 у земли) | Core glow, Flames, Streaks, Sparks; Kick: Flash, Ring, Burst, свет | Bike Universe 08 |

## Контракт для coder (модуль Fx — отдельная задача)
- Folder `Kind` = Loop | OneShot | Trail.
- Attachment `Anchor` = RearWheel | Ground | Root. `Flat=true` → ось Up по нормали земли. Ориентация — в пространстве велосипеда: −Z вперёд.
- Emitter: `MaxRate` (Loop) или `Emit` + `Delay` (OneShot).
- PointLight: `Brightness`, `Duration`, `Delay`. Затухание делает код, в шаблоне Brightness = 0.
- Trail: `HalfWidth`, `SideX`.
- Грунтовые эффекты: вариант `Forest` или `Canyon` выбирается по биому.

## Текстуры
- Только id, которые уже используются в Snowboard (`FxPro.TX`, `tools/build_vfx.luau`). Это бесплатные Creator Store.
- **Ничего не загружено. Новые текстуры не нужны.**
- Если понадобится: текстура протектора для TireTrack (сейчас сплошная колея) — по разрешению Daniil.

## Скриншоты (`docs/reports/vfx_showcase/`)
- `01_dirt_dust_brake.jpg` — DustTrail Forest/Canyon + BrakeSkid.
- `02_land_clean_crash.jpg` — пик LandDust / CleanLand / CrashImpact. Снят стоп-кадром: Emit → 0.26 с → TimeScale 0.
- `03_trick_combo_uber.jpg` — пик TrickFlash / ComboTrail / UberBurst.
- TireTrack / SpeedLines / Boost смотреть на месте (ряд A справа).

## Вопросы Daniil
1. Клубы в LandDust/CrashImpact — аниме-текстура Smoke (как в JJS и Snowboard). Для стиля A «реализм-премиум» их можно заменить на мягкий SMOKE4, как у шлейфа. Нужно?
2. Цвет CLEAN/трюков взят как в Snowboard (лёд → золото → огонь, Uber — фиолет + золото). Оставляем?

## Тех
- Place не сохранён: шаблоны и выставка живут только в открытой сессии Studio. **Сохранение place — за lead.**
- Перед публикацией удалить `VFX_Showcase` (атрибут `DevOnly`).
- Бюджет: самый тяжёлый эффект — Uber, ~100 частиц на 1 с. Loop-шлейф — ≈130 частиц/с на максимуме, держит ~120 живых.
