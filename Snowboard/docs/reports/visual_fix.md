# visual-fix — выставка эффектов, края текстур, закатный свет SUNSET PINES (11.11)

## 1. Выставка: почему не было видно эффектов и что сделано
**Причины.**
- Edit: Driver запускался вручную (loadstring в Command Bar) и жил до часа. После перезапуска Studio его никто не запускал, поэтому эффекты стояли.
- Play: Driver был обычным Script, то есть работал на СЕРВЕРЕ. `ParticleEmitter:Emit()` с сервера на клиент не реплицируется, поэтому в Play выставка была пустой. К тому же выставка стоит у (−340, 0, −110), а лобби на (0, 4880, 12188): при StreamingEnabled она до игрока даже не доходила.
- FxPro: `MAX_LIVE = 10`, а на выставке 12 эффектов идут почти одновременно. Часть эффектов пропускалась.

**Что сделано.**
- `src/client/Dev/ShowcaseDriver.luau` — Driver, ModuleScript (Rojo → `StarterPlayer.StarterPlayerScripts.Client.Dev`). Один код и для Edit, и для Play. Живёт 8 ч, повторный запуск заменяет старый. Для выставки `FxPro.MAX_LIVE = 28`, `FxShapes.MAX_FX = 16` (только Studio). Пауза: `_G.VfxShowcaseShapes.SetTimeScale(0)`, снять — `(1)`.
- **Edit (главный путь).** Одна строка в Command Bar после перезапуска Studio:
  `require(game.StarterPlayer.StarterPlayerScripts.Client.Dev.ShowcaseDriver:Clone()).Run()`
  Сейчас запущен. Тот же код лежит в `tools/vfx_showcase_driver.luau`.
- **Play (запасной путь).** `src/client/Dev/Showcase.client.luau` — только `RunService:IsStudio()`. Driver стартует на клиенте сам. **F7** переносит к выставке (точка (−341, 6, −146), взгляд на ряды) и обратно туда, где стоял. Ждёт подгрузки земли; во время заезда не работает.
- `src/server/Dev/ShowcaseGuard.server.luau` (Studio only) выключает старый серверный `workspace.VfxShowcase.Driver`. В place его Source заменён на заглушку (Place не сохранял — guard работает и без сохранения).
- `FinConfetti`: 34 искры имели ColorSequence по жизни, поэтому все искры одновременно были одного цвета (в середине полёта все зелёные). Сделал 4 эмиттера по 9 искр, у каждого свой цвет.

**Проверка.** Edit: все 12 эффектов v3 видны на постаментах. В Play клиент печатает `[Showcase] showcase driver running (Play/client)`. Кадры (Edit, живые):
- `docs/reports/shots/vfx_v3_live_1_overview.jpg`;
- `_2_landing.jpg` — 4 приземления;
- `_3_uber.jpg` — Black Hole / Death Mark;
- `_4_confetti.jpg` — после правки цветов;
- `_5_finishers.jpg` — Thunderstrike, Big Boom, Death Mark, Confetti;
- `_6_LandShock_fixed.jpg` — трещина после правки краёв.

Зелёные точки на кадрах — это гизмо Attachment в Studio (на манекенах и носителях эффектов). В игре их нет.

## 2. Квадраты / чёрная обводка (баг Daniil 12:24)
Проверил все текстуры эффектов (FxPro, FxCosmetic, build_vfx; PNG-миниатюры, альфа и края).
- **Снежинка `575880543` (Treziha):** в картинку «запечена» шахматка прозрачности, настоящей альфы нет. Отсюда квадрат вокруг каждой снежинки. Заменил на **`1190797289`** (SeeMoreHearts «Detailed Elegant Snowflake Particle Emitter», decal 1190797293, 2017, бесплатно, настоящая альфа) во всех местах: FxPro, FxCosmetic (+`VERSION 4`, клиент пересоберёт шаблоны из кода), `tools/build_vfx.luau`. В `Fx.Prewarm` добавлен ремап текстур в `Assets.Vfx` на лету (`Fx.TEX_REMAP`), поэтому работает и без пересохранения place. В Edit 9 эмиттеров (Assets + выставка) уже перекрашены.
- **Текстуры на чёрном фоне без альфы:** `Crack` 16937144632, `Impact`, `Sparkle`, `Rays`, `IceShard`, `PortalSuck`. Они допустимы только при `LightEmission = 1`. Трещины (LandShock, LandMeteor, FinLightning) стояли на 0.6, отсюда тёмные квадраты на снегу.
- **FxPro:** всем светящимся слоям с LightEmission < 1 поставил 1 (23 слоя: трещины, кольца, splat, огонь, взрыв). LightInfluence = 0 там уже был. Оставлены как были:
  - LightEmission 0 — дым, камни, «чернила», ядро чёрной дыры (они нарочно тёмные, текстуры с альфой, краёв нет);
  - Confetti 0.2 и Skull 0.6 — цветные альфа-текстуры, края чистые.
- **FxCosmetic:** у снежинок трейлов и приземлений LightEmission 0.4–0.5 → 1. У остальных текстур трейлов альфа чистая.
- Крупный план LandShock после правки: трещина светится, чёрного квадрата нет (`_6_LandShock_fixed.jpg`). Крупные планы остальных 11 эффектов снять не успел: Studio занимали агенты progression/play-menu со своими UI-кадрами, потом пропала связь с ПК.
- Снимки «до»: `docs/snapshots/visual-fix/` (FxPro, FxCosmetic, Fx, build_vfx, driver).

## 3. Свет SUNSET PINES
- `src/shared/LightingPresets.luau` — пресеты PEAK и SUNSET, `Fade = 2.5` с, `ZonePreset`, `Regions` (X 6000..10000 = карта Zone 2).
  - **PEAK** — снимок текущего света карты C. В рантайме PEAK берётся из живых значений place, поэтому правка Lighting в place остаётся главной.
  - **SUNSET** (подобран в Studio на Zone 2):
    - ClockTime 17.2 (солнце с запада, ~12°), Brightness 3.2;
    - Ambient (140,118,150) / Outdoor (158,128,162) — фиолетовые тени;
    - ColorShift_Top (255,150,90) — тёплый розово-оранжевый снег на свету;
    - Atmosphere: Density 0.27, Haze 0.9 (при >1.2 долина превращается в лососевую стену), Color (255,196,160), Decay (160,110,160);
    - ColorCorrection: Contrast 0.14, Sat 0.2, тёплый Tint;
    - Bloom 0.5, SunRays 0.12;
    - Sky — бесплатный «orange sunset skybox» (ZharX770, asset 11681668931, текстуры 458016xxx), своё ничего не загружал.
- `src/client/Vfx/ZoneLighting.client.luau`. Как выбирается пресет:
  - атрибут игрока `Zone` (его ставит сервер на заезде, в том числе при старте из окна PLAY → `BeginRun`);
  - иначе — по X **камеры**, то есть по тому, что на экране: езда, крах-камера, реплей и итоги заезда в Zone 2 остаются закатными, даже если персонаж уже в лобби;
  - иначе — PEAK.

  Числа и цвета меняются плавно, 2.5 с (smoothstep). Небо меняется сразу: перелёт идёт под затемнением. Трогает только свойства Lighting + Atmosphere/Sky/SnowCC/Bloom/SunRays. Punch-ColorCorrection у FxPro/FxShapes — это отдельные объекты, им не мешает.

**Проверка.** Play ~25 с (`RideDevAutoStart = 2`, мой) — замер на клиенте:

| t, с | Zone | ClockTime | Haze | Состояние |
|---|---|---|---|---|
| 2 | — | 15.73 | — | идёт переход |
| 3 | 2 | 17.2 | 0.9 | SUNSET, скайбокс 458016xxx |

Ошибок от ZoneLighting/Fx нет. В логе есть чужая ошибка `StatBoardService:167 attempt to index nil with 'FireAll'` (progression). После краха в этом прогоне персонажа вернули в лобби, и свет плавно ушёл в PEAK во время итогов. Поэтому перевёл выбор на камеру; повторный Play после этой правки ещё не делал. Заодно увидел свет SUNSET в Play у агента progression (CT 17.2, Zone 2) — работает.

**Кадры:** `docs/reports/shots/sunset_lighting.jpg`, `sunset_lighting_2.jpg`. Это Edit-превью пресета на Zone 2: `screen_capture` в Play даёт чёрный кадр. Lighting place после превью возвращён к PEAK точно.

**Атрибут.** `RideDevAutoStart`: после моего Play остался 2 (моя ошибка, был виден в Play агента progression). Сброшен в nil в 12:32.

## Состояние / для других
- Place не сохранял. В place: Source у `VfxShowcase.Driver` заменён на заглушку, текстура снежинки заменена в `Assets.Vfx` и на выставке. Чтобы это осталось, нужен Ctrl+S (без него всё равно работает из кода).
- В `ServerStorage` вставлен `_SunsetSky_11681668931` (Sky, источник текстур). Можно удалить.
- **Слабые места.**
  1. Небо: в кадрах Studio верх неба остаётся голубым при любом скайбоксе (видимо, рендер Studio). Закат читается по горизонту и снегу. Проверить в Play у Daniil; если не нравится — другой скайбокс или Haze выше.
  2. Big Boom: флипбук взрыва `12782553831` вблизи пикселит (кадры ~64 px). Кандидат на замену.
  3. Не все 12 эффектов сняты крупным планом после правки LightEmission.
  4. Повторный Play после перехода ZoneLighting на камеру не делал.
