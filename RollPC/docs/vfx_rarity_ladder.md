# Make a Robot — rarity VFX ladder (per-part thematic effects)

VFX artist, 26.11.2026. Status: **preview in Studio Edit mode only, not in the live game yet** (`Workspace.VFXPreview`).

## 1. Principle

Every robot part (legs, torso, head, arms, shoulders, reactor, wings, core) shows the effect of **its own** rarity. A robot built from mixed rarities shows a mix of effects. The style follows the BladeArena item VFX: particles are born **on the part's mesh** (its bounding volume and its glow details), with glyph "theme objects" on top. Everything is made from ParticleEmitters, a few orbit rigs and at most one PointLight per robot. No Highlights, because the engine allows only 31 of them on screen.

- **Colour:** each effect is keyed to the rarity's UI tint (`Rarities.TINTS`), so the colour of the effect matches the colour of the rarity label. The theme glyph says *which* rarity it is.
- **Escalation:** ranks 0–1 have no effect. Ranks 2–4 get only glints and dust. Ranks 5+ get a theme glyph. Higher ranks add more layers (Aura, Orbit, Light) and more motion. Blackout (25) is the only effect that **darkens** (a void halo), so it stands out against all the glowing ranks below it.
- **Textures:** 20 own 2×2 atlases (rendered in Blender, white glyph with a soft halo, recoloured by ColorSequence) plus 6 textures shared with the BladeArena VFX: `glow 1075864321`, `smoke 14006773822`, `wisp 79070312260217`, `dust 74232493728813`, `star 123734606274734`, `fire 16676544947`. Sources are in `RollPC/vfx_textures/rv_*.png`.

| atlas | asset id | cells |
|---|---|---|
| code | 139663608033845 | 0 · 1 · </> · {} |
| root | 123024630516644 | >_ · # · $ · ~ |
| cipher | 105859755112593 | padlock · key · hex-ring · padlock |
| hazard | 122375725318197 | ⚠ · ! · ⚠ · ! |
| bug | 76799408824005 | bug · crosshair |
| skull | 73564749306653 | skull · top hat |
| eye | 140347146321078 | eye · ◉ · eye · ◎ |
| err | 105385437495605 | ✖ · ERR |
| power | 117731519324763 | ⏻ ×4 |
| gear | 118977188167494 | gear · chip |
| kernel | 106968481552584 | atom · dot |
| segv | 96265195557156 | 0x0 · NULL · ∅ |
| bsod | 105466253180448 | :( · window |
| hex | 85319181058616 | FF · 0A · 3C · E9 |
| bolt | 102059085058014 | 4 lightning arcs |
| shard | 107832392220956 | 4 cracked shards |
| pixel | 135653104162194 | squares |
| brick | 102633510091460 | bricks |
| glitch | 112509317224694 | horizontal glitch slices |
| drip | 120175016618975 | teardrops |

## 2. The ladder

How to read the columns:
- **Layers:** **M** = Mesh layer (on the part volume), **D** = Detail layer (on `_Glow`/`_Eyes`/`_Ring`/`_Accent` meshes), **A** = Aura, **O** = Orbit rig, **L** = PointLight.
- **Live:** live particles per part side at the reference size (template `Cost` attribute; values after pass 1/2).
- **Intensity:** 1–5.

| rank | rarity | effect name | look | layers / emitters | colours | int. | live |
|---|---|---|---|---|---|---|---|
| 0 | Common | — | none | — | — | 0 | 0 |
| 1 | Uncommon | — | none | — | — | 0 | 0 |
| 2 | Rare | Glint | rare 4-point star glints on the glow strips | D: Glint | blue 90,160,255 | 1 | ~1 |
| 3 | Epic | Shimmer | glints and faint purple sparkle dust | D: Glint · M: Dust | purple | 1 | ~4 |
| 4 | Legendary | Gilded | gold glints, glow orbs, rising gold dust | D: Glint, Orb · M: Dust | gold | 2 | ~7 |
| 5 | Supercharged | Overvolt | small orange arcs crackle on the shell, hot sparks spit from the glow strips | M: Arc (bolt) · D: Spark, Halo | orange-white | 2 | ~6 |
| 6 | Cracked | Fracture | glowing pink shards flake off and fall, crack glints | M: Shard, Dust · D: Glint | pink | 2 | ~9 |
| 7 | Hacked | Injection | green-teal code bits (0 1 </> {}) crawl up and flicker, glitch bars blink | M: Code · D: GlitchBar | green → teal | 3 | ~8 |
| 8 | Encrypted | Cipher Lock | crimson padlock/key/cipher glyphs ride a slow tilted orbit with a glow trail | M: Dust · D: Glint · **O**: Glyph + Trail ×3 | crimson | 3 | ~27 (orbit) |
| 9 | Overflow | Stack Overflow | lime pixel blocks bubble out of the top, spill over and tumble down | M: Spill · D: Halo, Glint | lime | 3 | ~9 |
| 10 | Root | Root Shell | violet terminal prompts (>_ # $ ~) float off, violet wisps rise | M: Prompt · A: Wisp · D: Glint | violet | 3 | ~9 |
| 11 | Zero-Day | Exploit Alarm | yellow ⚠ warnings pop on the shell, red spark sprays, red alarm pulse | M: Warning · D: Spark · A: Alarm | yellow → red | 3 | ~6 |
| 12 | Kernel | Core Process | green atoms pulse on the details, two fast electrons orbit with streaks | D: Atom · M: Dust · **O**: Electron ×2 | green | 4 | ~20 (orbit) |
| 13 | Exploit | Bug Swarm | red-orange bugs and crosshairs crawl over the shell, breach sparks | M: Bug · D: Spark | red-orange | 3 | ~9 |
| 14 | Blackhat | Dark Web | slate haze and dark wisps roll off, faint skull/top-hat sigils, cold glints | A: Smoke (alpha), Wisp · M: Sigil · D: Glint | slate / white | 4 | ~11 |
| 15 | Overmind | Hive Mind | lavender eyes open and close on the shell, psychic wisps spiral up | M: Eye · A: Psy · D: Halo | lavender | 4 | ~9 |
| 16 | Fatal Error | Crash Dialog | white ✖/ERR pop-ups snap red, red-white glitch slices, red flash | M: Err · D: Slice · A: RedFlash | white → red | 4 | ~3 |
| 17 | Kill Switch | Power Cut | magenta ⏻ rings expand like shockwaves, big magenta arcs, sparks, magenta light | M: PowerRing, Arc · D: Spark, Halo · **L** | magenta | 4 | ~5 |
| 18 | Firmware | Flash Update | sky-blue gears/chips turn on the shell, cool data dust, glints | M: Gear, Dust · D: Glint | sky blue | 4 | ~10 |
| 19 | Segfault | Null Pointer | pink 0x0/NULL/∅ fragments break off and fall, pink blinks, pink wisps | M: Null · D: Blink · A: Wisp | pink | 4 | ~8 |
| 20 | Bluescreen | Stop Code | blue :( faces and window frames pop, blue screen-flash panels, blue light | M: Sad · A: Panel · D: Glint · **L** | BSOD blue | 4 | ~5 |
| 21 | Bricked | Dead Brick | heavy pink bricks break off and drop hard, magenta haze, dead-pixel blinks | M: Brick · A: Smoke (alpha) · D: Dead | magenta-pink | 4 | ~8 |
| 22 | Corrupted | Data Rot | lime + magenta RGB-split glitch slices tear across the shell, pixel noise | M: SliceG, SliceM, Noise · D: Halo | lime / magenta | 5 | ~6 |
| 23 | Meltdown | Core Meltdown | molten drips fall, flames lick up, embers rise, heat haze, orange glow, orange light | M: Drip, Flame, Ember · A: Haze · D: Halo, Glint · **L** | yellow → orange → red | 5 | ~16 |
| 24 | Core Dump | Memory Dump | cyan hex bytes (FF 0A 3C E9) spew and drift, data bars, fast data ring | M: Hex, Bars · **O**: Data ×2 | cyan | 5 | ~20 (orbit) |
| 25 | Blackout | Eclipse Crown | black sun (black disk, violet limb) behind the part with a white + violet corona and turning magenta rays; light streaks sucked inward; diamond-ring flare; pinprick stars; 2 comets orbit; neon breathes to white; violet light. Sun is once per robot and exempt from the budget | ShellSun (once/robot, aura-gated) · ShellInflow · M: Pin, Plasma · D: Flare · **O**: Comet ×2 · **L** | black / white / violet / magenta | 5 | ~92 (template cost) |

**Ranks 26–31** (Bootloop, Burnout, Data Loss, Wipeout, Shutdown, Flatline) exist only for cores and no item uses them yet (manifest). Each needs its own design before it is used. Until then `RarityVfx.folderFor` returns nil for them, so they show nothing. Planned designs:
- **Bootloop:** amber loading ring spinning.
- **Burnout:** crimson fire and ash.
- **Data Loss:** green dissolve into nothing.
- **Wipeout:** lavender wipe sweep.
- **Shutdown:** purple power-down collapse.
- **Flatline:** pink-red ECG line.

## 3. Generic attachment (any part model)

`RarityVfx.applyPart(partModel, rarity)` works on any wave-1 or later item model, with nothing to author per item:
1. Meshes are split into **sides** by name (`_ArmL_`, `_LegR_`, `_PadL_`, `_WingR_` …; anything else is side "C").
2. Each side gets one invisible `RVfxVolume_<side>` Part, sized to 92% of the side's mesh bounding box. It is welded to the side's first mesh, or anchored if the mesh is anchored. The **Mesh** and **Aura** emitters go on it, using Box shape: Volume or Surface.
3. **Detail** emitters are cloned into the side's top 2 detail meshes, picked by priority `_Glow > _Eyes > _Ring1/2 > _Accent`. Glints therefore land exactly on the glowing strips and eyes. If a side has no detail mesh, they fall back to the volume.
4. An **Orbit** rig is a tiny part placed at the volume centre, with attachments at the radius. It is spun by `RarityVfx.startDriver()` on Heartbeat (client only).
5. **Scale:** templates are authored for a side with a 4-stud diagonal. On clone, Size/Speed/Acceleration/ZOffset are multiplied by `s = clamp((diag/4)^0.75, 0.45, 3.2)`, and Rate by `clamp(diag/4, 0.6, 1.8)`, split across sides. Robot ×1.6 / Big / Huge are handled automatically if the effect is applied **after** `Model:ScaleTo` (or re-applied after rescaling). Orbit radius is `diag/2 × Radius`.

## 4. Combining on one robot (priority and budget)

`RarityVfx.applyRobot(robot, {[partModel] = rarity}, {budget = N})`:
- Parts are processed from rarest to least rare.
- **Aura** layers are kept only for the robot's **top 2 distinct rarities** (`auraTop`). The other parts keep Mesh and Detail, so halos never stack into a fog.
- **Orbit** rigs are kept only for the **top 3 distinct rarities** (`orbitTop`).
- **One PointLight per robot,** from the rarest part that has a Light (Kill Switch, Bluescreen, Meltdown). Shadows are off.
- **Budget:** if the estimated live particles exceed `budget`, every emitter's Rate is scaled down uniformly. The floor is ×0.35.
- Measured on the preview: early-game mix 31, mid 68, high 68, owner example 140 (scaled), full god roll 147 (at the floor).

## 5. Performance budget (mobile first)

| case | budget (live particles) | notes |
|---|---|---|
| own robot / showcase / inventory preview | 140 | full effect |
| other players' robots in view | 50 | pass `{budget = 50, auraTop = 1, orbitTop = 1}`, light off |
| robots beyond ~80 studs | 0 | disable emitters (`Enabled = false`) or `clear()` |
| many robots (lobby with 10+) | ≤ 600 total | the coder caps the number of "full" robots at 3 (nearest) |

- Light emitters are additive (LightEmission 1). Smoke, void and haze are alpha (LightEmission 0) so dark smoke never glows.
- Every particle texture is 512², 2×2. There is no per-frame Lua work except orbit spinning (one CFrame per orbit part).
- Created instances carry the CollectionService tag `RarityVfx`. `RarityVfx.ARCHIVABLE` is false in game and true only for the saved Studio preview.

## 6. Files

- `ServerStorage.RobotRarityVFX/<Rarity>` — 26 template folders (attributes Rank, Key, Cost; children Mesh/Detail/Aura/Orbit/Light), hand-tuned.
- `ServerStorage.RobotRarityVFX.RarityVfx` — runtime module (apply/clear/driver).
- `ServerStorage.RobotRarityVFX._Build` — recipe source. `require(...).build()` regenerates all templates.
- `ServerStorage.RobotRarityVFX._Preview` — rebuilds `Workspace.VFXPreview`.
- Copies on disk: `RollPC/tools/vfx/rarity/*.luau`. Texture sources: `RollPC/vfx_textures/`. Renders: `RollPC/renders/vfx/`.

## 7. Blackout variants (26.11) — owner picked A

Owner rejected the dark-haze Blackout. Three alternatives live next to it (the current `Blackout` folder is untouched):
`RobotRarityVFX/Blackout_VarA` (Eclipse Crown), `_VarB` (Void Rift), `_VarC` (Grid Failure). Attr `VariantOf = "Blackout"`: they are found only by exact name, never by rank/key.
Stand: `Workspace.VFXPreview_Blackout` (behind the VFXPreview backdrop), rebuild `require(RobotRarityVFX._PreviewBlackout).build()`. Recipes: `_BuildBlackout` (tools/vfx/rarity/BuildBlackout.luau). Renders: renders/vfx_blackout/.
- **A Eclipse Crown:** black sun (disk + violet limb) behind the part, white + violet corona, turning magenta rays, light streaks sucked inward, diamond-ring flare, pinprick stars, 2 comets, neon breathes to white, violet light. Sun once per robot.
- **B Void Rift:** star-filled violet fissures with hot cyan rims open on the shell, black-glass shards lift off, hover and snap back (spark burst + ring flash), star leaks, huge rift tear behind the robot (once per robot), neon pulled to cyan.
- **C Grid Failure:** neon buzzes, stutters and cuts out (outage rolls down the robot by height), warm window-lights die with it, arcs + embers + smoke in the dark, spark spray at the cut, reboot = white-hot neon, double flat shockwave + ring, light surge.
Runtime additions in RarityVfx (backward compatible): Shell* layers (VolScale / Once / Gate / Linear), Float shards, cycle attrs (Cycle, Neon, NeonColor, Wave), emitter Burst/BurstAt/Powered, NoBudget for once-per-robot signature layers. To adopt one: delete `Blackout`, rename the variant to `Blackout`, remove `VariantOf`, set Key = "blackout".
New textures (vfx_textures/bo_*.png): corona 81753617387750, disk 84011102896833, flare 108430363286236, rays 136125265854265, shockring 101233135945269, voidcrack 94877965704446.

**Decision 26.11: variant A "Eclipse Crown" is THE Blackout.** `RobotRarityVFX/Blackout` = former VarA (Key "blackout", Rank 25). The old dark-haze version is kept as `Blackout_old` (VariantOf, unused). VarB/VarC are kept aside, unused. `VFXPreview` was rebuilt with the new Blackout (render renders/vfx_blackout/06_vfxpreview_adopted_A.jpg).
Rebuild order if templates are regenerated: `_Build.build()` → `_BuildBlackout.build()` → `_BuildBlackout.adopt()`.
Budget note: the black sun is exempt from the budget, so a robot with Blackout can go a few particles over (god roll measured 188 vs 140). That is a handful of large sprites, not many particles.
