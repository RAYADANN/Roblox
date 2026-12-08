# VFX — мутации машин Gold / Neon / Rainbow (GDD 6.3, contracts §20)

Статус: **готово к просмотру на витрине.** `Workspace._VehicleStyleVariants`: A = GOLD, B = NEON, C = RAINBOW
(атрибут `ShowcaseMutation` на моделях). Геометрию машин, карту, UI и геймплей-код не трогал.

Скриншоты (`docs/reports/screens/vfx-mutations/`):
- `01_lineup_gold_neon_rainbow.png` — все три, вид 3/4 спереди.
- `02_closeup_rainbow_neon.png` — крупно RAINBOW-дракон и NEON.
- `03_closeup_gold.png` — крупно GOLD (Neon на этом кадре — предыдущий, чуть более светлый оттенок кузова).

## Файлы
| Файл | Что |
|---|---|
| `src/client/vfx/Mutations.luau` | новый модуль: перекрас по ролям, эффекты, плашка, анимация |
| `src/client/vfx/init.luau` | `Vfx.Mutations = Mutations` + **временный** запуск витрины (`task.delay(2, Mutations.startShowcase)`) — убрать вместе с витриной |

## API (для кодера)
```lua
local Vfx = require(<client.vfx>)
Vfx.Mutations.apply(model, "Gold" | "Neon" | "Rainbow", opts?)
Vfx.Mutations.clear(model)
Vfx.Mutations.get(model) --> "Gold" | "Neon" | "Rainbow" | nil  (атрибут Mutation на модели)
-- opts = { parent = Instance?, animate = boolean?, label = boolean? }
```
- Вызывать **на клиенте** для каждой машины с мутацией (в гараже, на старте захода, в окне reveal). Сервер мутацию не рисует — только хранит.
- `parent` — куда кладутся эффекты; по умолчанию `Workspace.VfxLocal` (внутрь машины не кладу: CarWreck/LaunchSequence обходят `GetDescendants` машины). Части эффекта — невидимые Massless, без коллизий/запросов/касаний, приварены к `PrimaryPart`.
- `animate` — по умолчанию `RunService:IsRunning()` (в Edit — статичный кадр).
- `label = false` — без плашки (например, в маленьком превью).
- Идемпотентно: повторный `apply` сначала делает `clear`. Исходный цвет/материал/отражение хранятся в атрибутах детали `_MutC/_MutM/_MutR`, поэтому `clear` работает и после сохранения плейса.
- Когда машина удаляется (конец захода), эффекты чистятся сами (AncestryChanged).

## Правила ролей (перекрас работает на любой машине)
1. Тег CollectionService на детали важнее всего: `Primary`, `Secondary`, `Accent`, `Trim`, `Glow`, `Dark`, `MutationSkip` (3D-агент обещал тегать при финализации — модуль уже их понимает).
2. Без тега:
   - `RiderPoint`, прозрачные (≥ 0.9), `Glass` → не трогаю.
   - Имя `Debris_Wheel*`, `Tread*`, `*Tire*`/`*Tyre*` → **Dark** (шины не трогаю).
   - Материал `Neon` → **Glow**.
   - Очень тёмные (яркость < 0.13) или тёмно-серые (насыщ. < 0.35 и яркость < 0.22) → **Dark** (рама, чёрное).
   - Насыщенные (≥ 0.35): золотистые (hue 0.10–0.17, насыщ. > 0.6, value > 0.55) → **Accent**, иначе **Primary**.
   - Ненасыщенные: Metal/DiamondPlate/Foil → **Trim**; светлые (> 0.7) → **Secondary** (крем, полосы, кость); остальное → **Trim**.
   - Объём: оттенок Primary-плитки зависит от её исходной яркости среди Primary → «шахматка» и объём модели сохраняются.

| Роль | GOLD | NEON | RAINBOW |
|---|---|---|---|
| Primary | Foil, глубокое → яркое золото (по исходной яркости), Reflectance 0.18 | SmoothPlastic, тёмно-фиолетовый → фиолетовый | hue по позиции (перёд→зад + низ→верх), S 0.78 |
| Secondary | Foil, светлое золото | **Neon голубой** (полосы, канты) — пульсируют | пастель того же hue |
| Accent | Foil, белое золото | Neon малиновый (диски, болты) | Neon, противоположный hue |
| Trim | Metal, тёмная бронза | тёмно-чернильный | без изменений |
| Glow | Neon тёплый белый | Neon голубой — пульсирует | Neon, противоположный hue |
| Dark | без изменений | без изменений | без изменений |

Перекрашено деталей: A 216 / 306, B 161 / 320, C 324 / 412.

## Эффекты
| | GOLD | NEON | RAINBOW |
|---|---|---|---|
| по кузову | звёздочки-блики (крупные, вращаются) | электрические искры голубой→малиновый (вытянуты по скорости) + редкие крупные «разряды» | разноцветные звёзды (цвет по возрасту → вся радуга сразу) |
| вверх | золотая пыльца с пола | неоновые точки из подсветки | радужный шлейф-пыль сзади (в движении тянется следом) |
| под машиной | тёплый «бассейн» + расходящееся золотое кольцо | голубо-малиновая подсветка + кольцо, SpotLight вниз | радужный бассейн + радужное кольцо |
| свет | PointLight тёплый, пульс 1.2↔2.2 | SpotLight вниз (пульс) + PointLight малиновый (пульс) | PointLight мягкий |
| движение | — | — | Trail-радуга (только в движении) |
| плашка | GOLD: светлое → оранжевое золото, коричневый контур | NEON: голубой → малиновый, тёмно-синий контур | RAINBOW: радужный градиент бежит по буквам |
Плашка: BillboardGui в studs (7×2, масштабируется с расстоянием, как SAP-надписи в мире), шрифт LuckiestGuy, белый текст + UIGradient + UIStroke 3 px + тёмная «толщина» буквы снизу, MaxDistance 160, мягкое покачивание.

## Производительность
| | эмиттеров | частиц в живых (≈ Rate × Lifetime) | Lua каждый кадр |
|---|---|---|---|
| GOLD | 4 | ~26 | нет (только твины движка: свет, покачивание плашки) |
| NEON | 5 | ~24 | нет (твины: 2 света, ≤ 48 неоновых полос, плашка) |
| RAINBOW | 4 + Trail | ~29 | одна общая петля Heartbeat на все машины, **12 Гц** (Low — 6 Гц); машины дальше 220 studs от камеры не перекрашиваются |
Лимит ≤ 60 на машину соблюдён. В режиме Low (`Quality`) свет не создаётся. Play-проверка: витрина собирается клиентом, анимация радуги и градиент плашки идут, ошибок VFX в консоли нет, FPS 60.

## Что видно только в Play
В Edit на витрине — статичный кадр: частицы и свет видны, но **нет** перелива радуги, бега градиента RAINBOW, пульса неоновых полос и света, покачивания плашек и Trail. В Play клиент пересобирает витрину с анимацией. Радуга красится только если камера ближе 220 studs (из лобби витрину не видно — подлетите камерой).

## Запросы
- **Кодеру:** вызывать `Vfx.Mutations.apply(model, mutation)` на клиенте, где показывается машина с мутацией (гараж, reveal кейса, заход). Множители скорости/дохода — его логика, не VFX.
- **3D-агенту:** при финализации тегать детали `Primary / Secondary / Accent / Trim / Glow / Dark` — тогда автоправила не нужны. Для MeshPart-версий мутация по-прежнему работает через Color/Material (или позже SurfaceAppearance-варианты).
- **Даниилу:** загрузить свои текстуры из `assets/vfx` (см. vfx-stage1) — звезда и кольцо станут чётче, в стиле SAP.

## Вопросы Даниилу
1. NEON: кузов тёмно-фиолетовый с голубыми неоновыми полосами и малиновыми дисками. Оставить так или сделать весь кузов светящимся (ярче, но форма читается хуже)?
2. GOLD: Foil (гладкое золото) или Metal (с текстурой металла, темнее)?
3. Плашка над машиной: показывать везде (гараж, лобби, заход) или только в гараже и в окне reveal?
4. RAINBOW: скорость перелива (сейчас полный круг ~5.5 с) — нормально?

---

# v2 — layered standalone compositions (31.10)

Why: Daniil's verdict on v1 — labels and recolors are good (**unchanged in v2**), but the particle VFX was too thin.
v2 rebuilds every mutation as a 5-layer composition that reads on its own with the car hidden (checked in Studio with the cars made invisible).
The API did not change: `Vfx.Mutations.apply(model, kind, opts?) / clear / get`, and `opts` works the same way, so the coder's integration needs no changes.

Screenshots (`docs/reports/screens/vfx-mutations-v2/`, taken in Play with the animation running):
- `01_lineup_play.png`: RAINBOW / NEON / GOLD lineup.
- `02_closeup_gold_heartbeat.png`: GOLD close-up, caught on the heartbeat climax (shock ring + sparkle fountain).
- `03_closeup_rainbow_neon.png`: RAINBOW close-up (prism emblem, orbiting stars and hearts), with NEON behind.

## Layers per mutation
| Layer | GOLD (royal, coins, sunbeams) | NEON (cyberpunk, electric) | RAINBOW (prism magic) |
|---|---|---|---|
| Ground | SurfaceGui emblem, crisp and emissive: ornate mandala (turns over 28 s) + sunburst lines (counter-turn 14 s) + warm under-glow + 2 golden pulse rings expanding | tech crosshair ring (18 s) + magenta segmented ring (−8 s) + hexagon core + 3 fast cyan **scan rings** | lace mandala + fine mandala (counter-rotating), each with a **rotating rainbow UIGradient** (prism) + 2 pulse rings |
| Vertical | soft golden light pillar + 2 slanted **sunbeams** + 2 spiral ribbons (rotate with the hub) | lightning-textured scan pillar + 2 magenta **chevron rails** scrolling up | soft white pillar + 4 **rainbow ribbons** spiralling up |
| Orbit | 6 **3D gold coins** (Foil + Neon face) on 2 heights, flipping, bobbing, with glint + gold trail | 3 **electric orbs** (Neon balls, glow, crackle sparks, trail) joined by a **flickering lightning ring** (3 Beams, curve and width jitter at 14 Hz) | 5 orbiting **stars / hearts** in rainbow hues, each with a ribbon trail and sparkles |
| Particles | rising helix glints (emitters ride the orbit hub → spiral), floor glitter, large body glints | rising helix hexagons, floor pixels, electric sparks (stretched by velocity) + zaps | body rainbow stars, glints, moving rainbow trail (kept from v1) |
| Heartbeat (every 2.8–3.4 s) | glint burst + white flash + spiky shock ring + **gold fountain** that falls back + light spike | electric streak burst + flash + scan shock ring + light spike | star burst + flash + rainbow shock ring + **heart fountain** + light spike |
| Atmosphere | warm glow shell behind the car (ZOffset −6), PointLight (1.4 → 4 on pulse) | violet glow shell, SpotLight downwards (pulse) + magenta PointLight | pastel glow shell, soft PointLight |

## Textures (asset ids)
All are free public images from the Creator Store pack **"Alex's VFX Texture Pack Expansion" (model 15527901599)**. I inserted the pack temporarily, browsed it in Studio, and then deleted it. Nothing from it stays in the place: only the image ids are used.
Every id passed `ContentProvider:PreloadAsync` = Success.

| key | id | use |
|---|---|---|
| mandala | 12403097047 | GOLD emblem |
| mandalaB | 12402928708 | RAINBOW emblem |
| mandalaC | 12403108556 | RAINBOW inner emblem |
| sunRays | 12363853508 | GOLD inner sunburst |
| techRing | 9563595028 | NEON emblem |
| dashRing | 9563796105 | NEON inner ring |
| hexagon | 3113323162 | NEON core / helix motes |
| ringThin | 12363857500 | NEON scan rings / shock |
| ringGlow | 1266170131 | GOLD/RAINBOW pulse rings |
| glint | 14198353638 | big 4-point glints, flashes |
| glintSharp | 11815755770 | sparks, helix glints |
| star5 | 12362732821 | RAINBOW stars |
| heart | 9563941378 | RAINBOW hearts |
| spikyRing | 15268142082 | heartbeat shock ring (GOLD/RAINBOW) |
| beamSoft | 15270335786 | GOLD/RAINBOW pillar |
| streak | 14191603094 | ribbons, sunbeams |
| lightning | 1277447946 | NEON lightning ring |
| grid | 1277456789 | NEON pillar (actually a vertical bolt texture, which reads well as a crackling pillar) |
| chevrons | 14051022203 | NEON rails |
| glow | 867619398 | glow shells, orb glows, glitter |

The `assets/vfx/*.png` files are still not uploaded. `upload_image` accepts only http URLs, and the Creator Store textures turned out good enough, so v2 does not need them.

## Performance (measured in Play, Studio)
| | Beams | emitters | Trails | lights | particles alive (steady) | + heartbeat burst |
|---|---|---|---|---|---|---|
| GOLD | 5 | 16 | 6 | 1 | ~49 | +~27 for ~1 s |
| NEON | 6 | 16 | 3 | 2 | ~60 | +~14 |
| RAINBOW | 5 | 17 | 6 | 1 | ~41 | +~23 |
- The peak stays ≤ ~90 particles per car, under the ≤ 120 limit. Each car has ≤ 6 Beams (limit 8) and ≤ 2 lights.
- The ground layer is a SurfaceGui rotated by **engine tweens**, so it has no particles and no per-frame Lua work.
- There is **one shared Heartbeat loop** for all cars. It moves the orbit hub and orbit objects with `workspace:BulkMoveTo`, fires the heartbeat pulses, flickers the NEON arcs and runs the rainbow recolor (12 Hz, kept from v1).
  - Distance culling: within 140 studs the orbit updates every frame; from 140 to 320 studs it updates at 20 Hz; beyond 320 studs every emitter/Beam/Trail is switched off. The rainbow recolor keeps its 220-stud limit.
- **Low quality** cuts these layers:
  - Lights, glow shell and trails are removed.
  - The extra beams are removed (sunbeams, chevron rails; ribbons go 4 → 2).
  - GOLD has 3 coins instead of 6.
  - Particle rates are ×0.5 and heartbeat bursts are halved.
  - The loop runs at 20 Hz.
- Play test with 3 cars plus the scene running: **59–60 FPS**, worst frame 74 ms (Studio warm-up). No VFX errors in the console.
- Edit mode: the showcase keeps a static frame, as before. The Play client rebuilds it animated (`startShowcase`).
- After the test run I made one tweak without re-testing: shorter NEON burst streaks (Squash −1.5 → −0.8, 16 → 12 particles).

## Notes for the coder / Daniil
- Effect parts (hub, coins, orbs) are anchored, massless and non-colliding. They live in the FX folder (`Workspace.VfxLocal` by default), not inside the car model.
- The showcase pad is bright lime, and additive pillars and ribbons look softer on it than they will on a darker garage or reveal backdrop.
- The heartbeat climax suits a case-reveal moment. If the coder wants a "reveal" trigger on demand later, it can be exposed (it is not in the API yet).
