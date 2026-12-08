# VFX: case effects (CaseFx), 31.10

Status: **for Daniil to review.** Cases have no mutations. Each case gets its own ambient preset, styled after its model, plus a short "unpack complete" burst.
The quality bar is the same as the v2 mutations: layered compositions that look good on their own. The volume scales with tier:
- Common: almost nothing.
- Uncommon / Rare: soft.
- Epic: lively.
- Legendary / Mythic / Robux: grand.

The case models are **not modified**. All effects live in `Workspace.VfxLocal` (folder `CaseFX`, with `Target` → model). They are positioned from the case's `Body` and the bounding box, plus named details (`LockCap`, `ExhaustHole`, `ZoomieGlow`/`CollectorGlow`, `CrystalCore`, `LavaCrack*`, `StackFlame`, `CrownGem`, `SpringCap`, `Wrench*`). These are re-read on every `apply`, and if a part is missing a fallback point is used. Only a WeldConstraint inside our own FX parts attaches them to Body.

Screenshots (`docs/reports/screens/vfx-cases/`, Play, animation running):
- `01_lineup_play.png`: all 7 cases. The tier ramp-up is visible from left to right, and you can see the flies over the Junk Crate and the glint on the Toolbox.
- `02_closeup_dragonegg_trophy.png`: Dragon Egg caught in its heartbeat (fire burst and flash); Golden Trophy with its sweeping spotlights and emerald glow.
- `03_closeup_crystalcore_heartbeat.png`: Crystal Core heartbeat (spiky shock ring and sparkle burst), with Nitro and Dragon Egg beside it.

## API (`src/client/vfx/CaseFx.luau`, also `Vfx.CaseFx`)
| call | what it does |
|---|---|
| `CaseFx.apply(case, opts?) -> boolean` | Builds the preset. The preset is chosen from the `CaseFx` attribute (override) → the name `Case_<Key>` → the `Tier` attribute. `opts = { parent?, animate? }`. `animate` defaults to `RunService:IsRunning()` (Edit = a static frame). |
| `CaseFx.clear(case)` | Removes the effects. This also happens automatically when the model is removed from the tree. |
| `CaseFx.burst(case)` | One-shot "unpack complete" burst (≈1–2 s, cleaned up after 3.5 s). It works without `apply`. If the preset is running, the case's heartbeat fires in sync with it. |
| `CaseFx.preset(case)` / `CaseFx.stats(case)` | Preset key / estimate of particles alive, plus emitters, Beams, Trails and lights. |
| `CaseFx.startShowcase(animate?)` | **TEMPORARY** showcase on `Workspace._CaseLineup`. The client calls it 2 s after start (`vfx/init.luau`). It removes orphan `CaseFX` folders left by replaced models. |

Tier → preset: Common = JunkCrate, Uncommon = Toolbox, Rare = GarageVault, Epic = NitroEngine, Legendary = CrystalCore, Mythic = DragonEgg, Robux = GoldenTrophy.

## Presets
| Case | Ambient layers | Pulse (rhythm) | Burst (`burst`) |
|---|---|---|---|
| **Junk Crate** (Common) | Smoke-texture dust puffs from the pallet (alpha, no glow), dust specks in the air, **2 flies** (small 3D parts with glassy wings, jittery flight over the open lid). | Every ~3.4 ± 1.6 s, a spark from a "loose wire" on a random spring, as a double crackle (5 + 3 sparks with gravity, tiny flash). | Dust cloud, sparks, small flash. |
| **Toolbox** (Uncommon) | Faint lime ground ring (`ringGlow` + slowly turning `dashRing` + 1 thin pulse ring), glints running over the wrenches, 2 lime mote spirals. | Every ~3.2 s, a "wrench-spin": a big glint spinning on a random tool, plus 5 sparkles. | Lime flash, flat shock ring, 14 sparkles, 3 spinning glints. |
| **Garage Vault** (Rare) | Soft blue ring (`ringGlow` + `techRing` turning over 26 s + 2 pulse rings), faint light pillar, glow on the wheel lock, steady steam wisp from the exhausts, 3 blue spirals. | Lock: every 2.2 s a flash + a ring facing the camera + PointLight 0.6 → 2.6. Steam: every ~2.9 s a puff of 4 clouds, alternating between exhausts. | Blue flash, double shock ring, 18 glints, steam cloud. |
| **Nitro Engine** (Epic) | Nitro-blue → purple → magenta flames from the zoomie and collector pipes (fire texture, up to 4 exhausts), heat shimmer over the upper pipe, purple nitro mist over the pad, glow on the nitro bottle, purple spirals. Ground: `techRing` turning fast (9 s, "rev") + magenta `dashRing` counter-turning. | Every ~2.6 s an engine rev: flames surge (Rate ×2.2 for 0.35 s), backfire sparks, double purple shock ring, light 0.8 → 3.5. | Flash, spiky shock ring, flame column, 18 sparks, purple smoke. |
| **Crystal Core** (Legendary) | Pillar from the gem (2 Beams), 2 soft slanted light beams onto the gem, **5 orbiting Neon shards** (glint + gold trail), sparkles around the gem, golden dust falling from it, 3 gold spirals, warm glow shell, breathing gem glow. Ground: mandala (30 s) + sunburst (−16 s) + 2 pulse rings. | Every 3 s a heartbeat: flash, 14 glints, spiky shock ring, light 1.2 → 4. | Big flash, 2 shock rings, 24 glints, sparkle fountain falling back. |
| **Dragon Egg** (Mythic, the most dramatic) | Lava embers rising from the whole nest, heat haze (wide faint warm sprites), glow on the lava cracks (5 points), small flames on the 4 stacks, heat pillar + 2 spiral fire ribbons, **ember ring** (6 ember spouts on the rotating ring), crimson glow shell. Ground: `spikyRing` lava (22 s) + crimson sunburst (−12 s) + 2 pulse rings. | Every ~3.4 s, a two-beat "heartbeat": first the cracks flash and the light thumps (×1); 0.22 s later comes the fire burst (fire column from the top, ember fountain, flash, spiky shock ring, light → 5.5). | Big flash, 2 shock rings, fire column, 30 embers, dark smoke. |
| **Golden Trophy** (Robux) | **2 sweeping stage spotlights** (from the rotating hub onto the cup), emerald light pillar, glow on the crown gem, gold + emerald sparkles, gold stars spiralling up, gold/emerald glow shell. Ground: mandala (26 s) + emerald sunburst (−14 s) + a **ring of 10 gold stars** turning the other way (the "laurel") + 2 pulse rings. | Every ~3.4 s a champion pulse: flash, glints, gold-emerald shock ring, light → 4.5, and 2 **confetti poppers** on either side of the cup (gold stars, emerald hexagons, white glints that flutter with Squash). | Flash, 2 shock rings, confetti fountain of 3 × 14, 18 glints. |

## Textures
- Asset ids are the same as v2 of the mutations: Creator Store **"Alex's VFX Texture Pack Expansion" (15527901599)**. The ids used are listed below; all of them already passed `PreloadAsync` in v2.

  | key | id |
  |---|---|
  | mandala | 12403097047 |
  | sunRays | 12363853508 |
  | techRing | 9563595028 |
  | dashRing | 9563796105 |
  | hexagon | 3113323162 |
  | ringThin | 12363857500 |
  | ringGlow | 1266170131 |
  | glint | 14198353638 |
  | glintSharp | 11815755770 |
  | star5 | 12362732821 |
  | spikyRing | 15268142082 |
  | beamSoft | 15270335786 |
  | streak | 14191603094 |
  | glow | 867619398 |

- Engine built-ins: `fire_main.dds` (flames), `smoke_main.dds` (dust, steam, mist, smoke), `sparkles_main.dds` (sparks).

## Performance
| Preset | budget | particles alive (steady) | + pulse | Beams | Trails | lights |
|---|---|---|---|---|---|---|
| Junk Crate | ≤ 20 | ~9 | +~10 | 0 | 0 | 0 |
| Toolbox | ≤ 20 | ~5 | +~6 | 0 | 0 | 0 |
| Garage Vault | ≤ 50 | ~13 | +~6 | 1 | 0 | 1 |
| Nitro Engine | ≤ 50 | ~27 | +~22 | 0 | 0 | 1 |
| Crystal Core | ≤ 100 | ~34 | +~16 | 4 | 5 | 1 |
| Dragon Egg | ≤ 100 | ~53 | +~40 | 3 | 0 | 1 |
| Golden Trophy | ≤ 100 | ~23 | +~36 | 3 | 0 | 1 |

Notes on the table:
- **Steady** is Σ Rate × mean Lifetime, from `CaseFx.stats`.
- **+ pulse** is the particles from one pulse, alive for about 1 s.
- `burst` adds roughly 20 (Common) to 60 (Mythic/Robux) particles for 1–2 s.

How the budget is kept:
- **Shared loop:** CaseFx does not create its own Heartbeat. It registers through `Mutations.addTicker(key, fn)`; I added this small hook to `Mutations.luau`, and the mutation API did not change. Hub and orbits/flies move with `workspace:BulkMoveTo`.
- **Distance culling:** under 140 studs, every frame; 140–320 studs, 20 Hz; beyond 320 studs, every emitter, Beam and Trail is switched off and pulses stop.
- **Ground emblems:** SurfaceGui rotated by engine tweens. No particles, no Lua per frame.
- **Low quality:**
  - Particle rates ×0.5 and pulses/bursts halved.
  - No PointLights or glow shells.
  - Fewer Beams and Trails: Vault without a pillar, Crystal without rays/core/trails, Dragon without ribbons and stack flames, 1 spotlight on the Trophy.
  - Fewer details: 3 shards instead of 5, 1 fly, 3 cracks.
  - The loop runs at 20 Hz.
- **Play test (1 run):**
  - Camera on the lineup, all 7 cases plus 3 mutation cars plus the scene: **59.4 FPS**, worst frame 80 ms (Studio warm-up).
  - After `burst` on all 7 at once: 57.7 FPS.
  - No VFX errors in the console. The `rbxassetid://203785492 … Asset type does not match` lines are not from VFX (that id is not in our code).
- **Tweaks made after the test, not re-tested:**
  - The Nitro flames looked pale and whitish against the pad, so the gradient is now more saturated (white → nitro-blue → purple → magenta).
  - The heartbeat flash on the top tiers is smaller (0.95 → 0.75 of the footprint), because on the Dragon Egg it covered the bottom of the egg.
  - The Crystal glow shell is fainter (0.86 → 0.9).

## Notes for the coder / Daniil
- **Shop / timer:**
  - `Vfx.CaseFx.apply(caseModel)` when the case appears on the stand.
  - `Vfx.CaseFx.burst(caseModel)` when the timer finishes.
  - `Vfx.CaseFx.clear(caseModel)` when the case is removed (removal from the tree is also handled automatically).
  - The burst has **no sound**. Add it through Feedback (suggested ids: `case_open_<tier>`).
- **Model and part names:**
  - If the 3D agent renames the anchor parts, effects fall back to points from the bounding box: they keep working but sit less precisely.
  - Rebuild the showcase with `CaseFx.startShowcase()`, or simply restart Play.
- **Showcase pad:** the bright lime pad "eats" the lime Toolbox ring and softens the additive pillars. On a dark shop or garage backdrop the effects will read richer.
- **Edit mode:** the 7 static frames are saved in `Workspace.VfxLocal/CaseFX`. In Play the client replaces them with animated ones.
- **Removing the showcase:** `startShowcase` in `vfx/init.luau` is TEMPORARY. Remove it together with the lineup and delete `VfxLocal/CaseFX`.
