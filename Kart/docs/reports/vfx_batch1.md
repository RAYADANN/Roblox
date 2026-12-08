# VFX batch 1: MachineGun, FrostCannon, Fire Mine, SkyHammer (04.11, vfx)

Status: 4 templates in Studio, Edit preview loop running, DevMenu buttons call the new versions (1 Play, ~25 s: VFX side panel + buttons 1/2/3/5, no [Fx]/[DevMenu] errors; on the server Fx.FrostShot/FrostHit/FrozenAura/BurnAura exist).
**Nothing was uploaded to Roblox.** Templates live in the place (`ReplicatedStorage.Assets.Vfx.V5.*`, `Assets.Cards.TrampolineMine`), so **Daniil needs to save the place (Ctrl+S)**.
Frame sheet: `docs/reports/shots/vfx_b1_sheet.jpg` (daytime, kart-camera distance, frozen with FxPreviewFreeze).

## Preview in Edit (stage `workspace._VfxLibStage._B1`, X 7965–8085, Z 306–346)
Labels over each slot; repeats every 3.6 s on mannequins from KartRoster (GoKart, HotRod, RallyCar, OldTaxi, MuscleCar, MiniTank, scaled to 6.5 studs).
- Start / restart (Command Bar): `_G.VfxLoopRun = 0; task.wait(0.2); require(game.ServerStorage._VfxLib.B1Loop:Clone()).start()`
- Only some effects: `.start({"MachineGun","SkyHammer"})`
- Stop: `_G.VfxLoopRun = 0`
- The loop plays the REAL modules `Shared.FxCards.*` (fresh clones) with a stub kit, so it shows exactly what the game plays (no sound).

## Code (look only, no gameplay changes)
- `src/shared/FxCards/MachineGun.luau` (new): MachineGunShot + CardHit("MachineGun").
- `src/shared/FxCards/FrostCannon.luau` (new): FrostShot, FrostHit, FrozenAura (+ the client watches the `FrozenUntil` attribute → ice on the kart for the remaining time; 0 = removed).
- `src/shared/FxCards/TrampolineMine.luau` (new): TrampolineMine(mine), CardHit("TrampolineMine") = fire blast (one per spot, the server sends one per victim), BurnAura (+ watches the `Burning` attribute; also lights up meteor burns).
- `src/shared/FxCards/SkyHammer.luau`: + the hammer model (spawnHammer). Homing by coder-combat (followFn / SkyHammerLock / `follow`) is untouched: the hammer uses the same `follow` as the zone.
- `src/shared/FxTemplate.luau`: new optional attributes (old templates are unaffected): `Hold`, `RandomYaw=false`, `Rot`, `ScaleUniform`, `EmitDelay=-1` (= at the end of `duration`). `follow` is kept.
- Server: `Cards/FrostCannon.luau` — only the calls: `ctx.fx("FrostShot", …)`, `ctx.fx("FrostHit", pos, victim)` (was FxAs MachineGun). `CardConfig.FrostCannon.FxAs = "Frost"` (the old CardHit("Frost"/"FrostCannon") also routes to FrostHit).
- DevMenu (`src/client/DevMenu/init.client.luau`): the VFX tab is a **side panel on the right** (280 px, one column with scrolling, no dim, the game is visible and drivable), buttons DECK (back) and X. Frost Cannon = FrostShot → FrostHit → FrozenAura 1.5 s; Fire Mine = mine 1.5 s → blast → BurnAura 3 s (TrampolineLaunch removed, no launch since 03.11).

## What comes from which asset
Euphoric = `ServerStorage._VfxLib.Euphoric_VFX_PACK`, AstricFox = `_VfxLib.AstricFox_Meshes_VFX`. Toolbox (free, Creator Store, inserted into `_VfxLib.Toolbox_B1`; in the emitter use the IMAGE id, not the decal id):
| Toolbox decal | image id | Where |
|---|---|---|
| 121462331888928 "hl1 muzzle flash flipbook" (JoaoPedro1902) | 137799993512405 | MG muzzle star 2x2 |
| 135086542179658 "fire flipbook colorable" (Speedyalex07092012) | 94020768704862 | mine fuse flame, burn flames on the kart |
| 17703378840 "Recolorable Big Fire Flipbook 4x4" (VeryStrangeSituation) | 17703378809 | flame tongues in the mine blast |

### MachineGun (V5.MachineGun) — frequent, small (8 per burst)
| Event / layer | Asset | Timing |
|---|---|---|
| Muzzle: star flash | Toolbox muzzle 2x2 (random frame) + Euphoric Explosion Spark (core) | 0.05–0.06 s |
| Muzzle: forward fire jets / sparks | Euphoric `f` brightershards (3), Explosion Shards (4) | 0.05–0.22 s |
| Muzzle: smoke puff, casing to the right with gravity | Euphoric Anime/Smoke-01 (1), Shards brass (1) | 0.4 / 0.5 s |
| Muzzle: light | PointLight | 0.07 s |
| Tracer: neon bolt + glow + Trail, glints | parts + Euphoric Projectile Trail texture, Spark | 220 st/s, up to 200 studs |
| Hit (on a kart): core, anime spark burst, ring, 9 sparks, light | Spark, Anime/Punch-03 Hit1 (2x2), Anime/Shoot-01 Shockwave1 (4x4), Shards | 0.07–0.3 s |
| Ricochet (wall/floor): burst, 6 sparks along the normal, dust | same | 0.1–0.5 s |

### FrostCannon (V5.FrostCannon) — cyan/white
| Event / layer | Asset | Timing |
|---|---|---|
| Shot: core, ring, frost mist, shards forward, light | Spark, Shoot-01, Smoke-01, Anime/Shield-Break-01 Specs (shard) | 0.08–0.55 s |
| Orb: Neon core + ForceField shell + Glass ice crystal + Trail; mist / shards / glints trail | parts, AstricFox GroundSpikes (mesh 967645205), Smoke-01, Shield-Break Specs, Spark | flight 200 st/s (+ shooter speed) |
| Hit: flash, ring, shatter flipbook, 14 shards with gravity, mist, glints, light | `f` impact2, Shoot-01, Anime/ForceField-Break-01 Break3, Specs, Smoke-01, Spark | 0.1–0.8 s |
| Hit: ice spikes from the floor, frost crack | AstricFox GroundSpikes (Ice material), Anime/Crack-01 Floor2 | 0.12 s grow (Back) + 0.45 + 0.35 fade; crack 1.3 s |
| Frozen (from FrozenUntil): Ice block around the kart + 4 ice spikes at the corners, mist, glints, snow; at the end shards + shatter | part (Ice), GroundSpikes, Smoke-01, Spark, Stars-01, Specs, Break3 | grow 0.14 s, hold = freeze time, shatter at the end |

### Fire Mine (V5.TrampolineMine + model Assets.Cards.TrampolineMine)
- Mine model (new, parts in the KartRoster style): dark metal disc, yellow rim with black teeth, red ring, **blinking Neon dome** (code blink 9 Hz), metal spikes. The old pink trampoline → `ServerStorage._VfxLib._old_TrampolineMine`. Names Root/Ground/Top/Blink kept (the server and follow work as before).
| Event / layer | Asset | Timing |
|---|---|---|
| Idle: pulsing red danger ring + zone on the floor, fuse flame, embers, red glow blink | Anime/Portal-01 PortalOutline, ForceField-01 ForceField3, Toolbox fire, Fire-01 FireSpecs1, Shiny-01 Core1 | while the mine lives |
| Explode: flash, fireball (4), flame tongues (7), fire (5), 24 sparks, cartoon smoke (6), light | `f` impact2, Big/Explosion-01 Fire2 + Fire1, Toolbox big fire, FireSpecs1, Smoke-01 (dark) | 0.12 / 0.55–0.7 / up to 1.3 s |
| Explode: ground ring, glowing crack, scorch, ground shockwave | Shoot-01, Crack-01 Floor2, `f` ground1, AstricFox Burst Shockwave (Neon orange) | 0.32 / 0.8 / 2.4 / 0.35 s |
| Burn (from Burning): flames at 3 points, smoke, embers, light | Toolbox fire, Smoke-01, FireSpecs1 | for the burn time |

### SkyHammer (V5.SkyHammer)
- **Hammer** `V5.SkyHammer.Hammer` (Model of parts, KartRoster style: white body, dark bands, gold caps, red Neon rings and stripes, dark handle with gold rings, red grip, gold pommel + Neon gem). Timing in its attributes: `StartHeight 30`, `DropTime 0.3`, `Tilt 40°`, `Hold 0.2`, `OutTime 0.25`, `FadeIn 0.15`, `HeadPerRadius 0.85` (for R=9 the hammer is ~7.6 × 15.5 studs).
- Timeline: at Warn it appears 30 studs above the shadow and follows it (the same `follow` as the zone, including SkyHammerLock) → in the last 0.3 s it swings down (accelerates, tilt 40°→0) → Slam: planted at the server's spot 0.2 s → rises 2.5 studs and fades in 0.25 s, so the cracks/wave stay visible.
- Slam template: the lightning column `Bolt` and the twist pillar `Pillar` were moved to `Slam._Off` (they hid the hammer; to bring them back, move them out). Slam emitters with Brightness >3 lowered to 2.5 (Sparks were 500, Core/Arcs 10: in daylight they blew out to a white spot); the old value is in the `BrightnessV5` attribute. Warn unchanged.

## Weak points / questions for Daniil
1. MachineGun from the kart camera is a modest effect (on purpose: 8 shots per burst). If it should be juicier, enlarge `Muzzle.Star` and `Hit.Burst`.
2. The hammer handle is long and thin, the head is compact. If it reads as a "mallet", widen the head or shorten the handle in `V5.SkyHammer.Hammer` (or raise `HeadPerRadius`).
3. The Ice block is a plain box (Ice material). Good silhouette but simple; a crystal mesh could replace it.
4. Burn is only on 3 points of the kart; on big karts (Growth) the fire scales via kartScale.
5. The burn aura also appears on meteor burns (Burning attribute is shared). That's right semantically; say so if it isn't wanted.
6. Sounds are picked from the existing ones (BalloonPop/Debris/BeamBlast for ice, Explosion for the mine, RocketBeep when the mine is placed). Proper ice-crack and fire-loop sounds are needed (sound role).
7. The tracer / orb on the client flies straight, while the server homes slightly: the orb disappears when FrostHit arrives (within 14 studs); a straight tracer can miss the kart visually by 1–2 studs.
