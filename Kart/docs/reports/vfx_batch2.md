# VFX batch 2: smaller Fire Mine, BowlingBall, EnergyWave, MeteorRain, KartExplode (04.11, vfx)

Status: 4 effects run on templates, the Edit preview loop is running, DevMenu buttons call the new versions. One Play of about 25 s: all Fx functions exist, client calls EnergyWaveCharge/Beam, MeteorRainStart/Warn/Impact ran with no [Fx] errors, and the sky tint went back to normal.
**Nothing was uploaded to Roblox.** The templates live in the place (`ReplicatedStorage.Assets.Vfx.V5.*`, `Assets.Cards.TrampolineMine`), so **Daniil needs to save the place (Ctrl+S)**.
**No frame sheet:** `screen_capture` timed out 5 times in a row (60 s each). The resolve step for computer-use showed LockApp running, which means the PC is **locked**, so Studio does not render the viewport. `docs/reports/shots/vfx_b2_sheet.jpg` was **not created**. Unlock the PC and run the loop (command below) to look, or have lead/tester take the frames.

## Task 0: smaller mine
- `Assets.Cards.TrampolineMine`: the visible parts are scaled by ×0.5 around the ground point (root −0.4), so the mine sits on the floor as before. Root (invisible) X/Z ×0.5. Model attribute `ShrunkB2=0.5` (guards against shrinking twice). The server copy uses the same template, so it is smaller too. Hitbox and numbers are untouched (CardConfig).
- `V5.TrampolineMine.Idle`: danger ring and zone ×0.65 (DangerRing 3.2→5.5, Zone 5.85; still readable, slightly smaller than the 5-stud trigger), fuse flame ×0.6, embers ×0.7, blink ×0.55, Fuse Offset 1.7→1.05, lights ×0.7. **Explode unchanged.**

## Preview in Edit (stage `workspace._VfxLibStage._B2`, X 7930–8130, Z 365–445, a wall at Z 444)
Slots: FIRE MINE (small, next to a kart for scale) · BOWLING BALL (roll, wall bounce, 2 hits, STRIKE) · ENERGY WAVE (charge 0.6 → beam 0.8 into the wall, hit on the target) · METEOR RAIN (Start + 8 meteors: warn 0.7 → impact + fire patch, one burns the victim) · KART EXPLODE. Cycle 4.4 s.
- Start / restart (Command Bar): `_G.VfxLoop2Run = 0; task.wait(0.2); require(game.ServerStorage._VfxLib.B2Loop:Clone()).start()`
- Only some: `.start({"EnergyWave","MeteorRain"})` (names: Mine, BowlingBall, EnergyWave, MeteorRain, KartExplode)
- Stop: `_G.VfxLoop2Run = 0` (batch 1 loop: `_G.VfxLoopRun`, stopped for now)
- Camera like the kart camera: (8025, 14, 352) → (8025, 2, 400). The whole stage: (8030, 38, 330) → (8030, 2, 405).
- What the preview does not show (Edit limits): no sound, popWord/STRIKE!/banner (BillboardGui/Gui), no pins (no physics in Edit), no sky tint (on purpose: in Edit the module never touches Lighting). Kart wreckage in Edit flies along a hand-made ballistic path (in the game it is physics).

## Code
- `src/shared/FxCards/EnergyWave.luau` — **rewritten** (was 870 lines of Instance.new, now ~230). The old one is in `tools/_to_delete/EnergyWave_v3_old.luau.txt`.
- `src/shared/FxCards/MeteorRain.luau` — **rewritten** on templates. Kept: the sky (own ColorCorrection + Atmosphere/OutdoorAmbient, token, exact restore; **game only, never in Edit**) and the METEOR RAIN! banner from v3. Removed: the code-built portal and rift. The old one is in `tools/_to_delete/MeteorRain_v3_old.luau.txt`.
- `src/shared/FxCards/KartExplode.luau` — **new**, replaces `Fx.KartExplode` (Health.luau already calls it; there is now no fallback to KartEliminated).
- `src/shared/Fx.luau`: the kart-hiding code was pulled out of KartEliminated into `hideKart(kart)` (behaviour unchanged, Respawn restores the kart); `kit.hideKart`, `kit.groundY` added.
- `src/shared/FxCards/BowlingBall.luau` — unchanged (templates only).
- DevMenu (`src/client/DevMenu/init.client.luau`, buttons only): Energy Wave beam 0.6→0.8 s + CardHit on the nearest bot; Meteor Rain 8 meteors with a 0.7 s warning; Kart Explode → Respawn after 2.5 s (otherwise the bot stayed hidden).
- Combat logic and server cards: **not touched**.

## What comes from which asset (all from `_VfxLib`: Euphoric = Euphoric_VFX_PACK, AstricFox, Toolbox_B1 from batch 1; each emitter has a `Src` attribute)
### BowlingBall (V5.BowlingBall, brought up to batch 1 level)
- **HaloRing** (flat grey disc) → `Strike._Off` (switched off; to bring it back, move it out of the folder).
- Every emitter with Brightness > 2.5 lowered to 2–2.2 (Sparks were 500, Core/Stars 10; daytime + Bloom = a white blob). The old value is in the `BrightnessV5` attribute.
- Strike +: Flash (f impact2, white-lilac), StarBurst (Punch-03 Hit1, gold → violet), Chunks (f rocks, 10 with gravity), AnimeRing on the ground (Shoot-01, gold), AirRing (Shoot-01 vertical). Shock mesh is violet.
- Bounce +: Flash, Ring along the bounce normal (Shoot-01), Dust (Smoke-01). Roll +: Dust behind the ball (Smoke-01, 10/s).

### EnergyWave (V5.EnergyWave) — cyan + violet accent
| Event / layer | Asset | Timing |
|---|---|---|
| Charge (on the Chassis, LockedToPart, in front of the bumper): Energy1/Energy2 flipbooks, white core, inward streaks, closing portal ring, arcs, light FadeIn | Charge-01 Energy1/2, Core1, Shiny-01 Lines1, Portal-01 PortalSuck, Lighting-03 Lighting1 | the whole charge (0.6 s) |
| Beam muzzle: flash, **magic circle** ×2 (spinning in opposite directions), 2 shock rings, sparks forward, muzzle glow, arcs, light | f impact2, Portal-Enter-01 PortalOutline (2 textures), Shoot-01, FireSpecs1 | circle 0.28–0.3 s (Daniil: visible ~0.25 s), rings 0.3 s |
| Beam: 4 Beam layers A→Z (Outer violet wind ×1.6 width, Flow cyan lava ×1.2, Streak ×0.9, Core white ×0.45) + Neon rod ×0.32 | Euphoric Beams/Wind-01 (9541055154, 10365550877), Lava-01 (12781828706) | reaches the end in 0.07 s, opens with overshoot ×1.25, pulses ±6 %, collapses in the last 0.22 s |
| Beam Lane (box along the beam): forward streaks, arcs every 0.12 s, haze | FireSpecs1, Lighting-03, Smoke-01 | 3 / 0.8 / 1 per 10 studs |
| Hit (victim and wall end): flash, anime burst, ring, 20 sparks back at the shooter, electric Lighting-02, smoke, light | f impact2, Punch-03, Shoot-01, Lighting-02 8x8 | 0.1–0.6 s |

### MeteorRain (V5.MeteorRain) — sizes for R=7 (scale = R/7)
| Event / layer | Asset | Timing |
|---|---|---|
| Start (at the caster): flash, ring 4→30, fire column into the sky (8 balls, 70–110 st/s), 30 sparks; the aura follows the caster: gold rim, flame licks, embers, light | f impact2, Shoot-01, Explosion-01 Fire2, FireSpecs1, Portal-01 PortalOutline, Toolbox fire | burst 0.5 s, aura = 6 s |
| Warn: red rim at the radius, orange fill, white-gold ring closing onto the rim, dark shadow growing 3→12, red light | Portal-01 Outline/Suck, ForceField-01, f ground1 | = WarnTime (0.7) |
| Meteor: Assets.Cards.Meteor (×0.75, random) falls on a slant from 95 studs (all meteors of one rain come from behind the caster), accelerating (k^1.6); fire wrap, flame tail, dark smoke trail, embers, Trail, FireballFX shell, light | Ball-01 Fire1, Explosion-01 Fire2 / SmokeDark1, FireSpecs1, Projectile Trail, AstricFox FireballFX | = WarnTime; attributes `StartHeight`, `Slant`, `RockScale` on the template |
| Impact: flash, fireball 5, realistic blast, 9 flame tongues, fire, 30 sparks, 14 rocks, smoke; ground ring, glowing crater, scorch 2.6 s, shockwave mesh 3→26 | f impact2, Explosion-01, Realistic-Explosion-01, Toolbox big fire, f rocks, Big-Crack-01, AstricFox Burst Shockwave | 0.1–1.6 s |
| GroundFire (PatchRadius 6, PatchTime 2 from CardConfig): lava glow, 6 flame spots, embers, smoke, light | Crack-01 Floor2, Toolbox fire, FireSpecs1, Smoke-01 | = PatchTime |
| Victim (CardHit MeteorRain): Burn template from Fire Mine for 1 s (then the server's Burning attribute keeps the burn aura) | V5.TrampolineMine.Burn | 1 s |
| Sky (game only): red tint, darker; several rains extend one tint, no conflicts; exact restore | code (as in v3) | fade in 0.9 s, fade out 1.3 s |

### KartExplode (V5.KartExplode.Explode)
| Layer | Asset | Timing |
|---|---|---|
| White flash + anime star, light 45 studs | f impact2, Punch-03 Hit1 | 0.14 / 0.7 s |
| Fireball 6, realistic blast, 10 flame tongues, fire 6, 40 sparks, 12 scrap chunks | Explosion-01, Realistic-Explosion-01, Toolbox big fire, FireSpecs1, f rocks | 0–1.1 s |
| Ground: ring 7→28, glowing crack, scorch 3.2 s, dust ring along the floor, shockwave mesh 4→30 | Shoot-01, Big-Crack-01, Smoke-01, AstricFox Burst Shockwave | 0.38–3.2 s |
| Dark smoke plume (reads from far away) | Explosion-01 SmokeDark1 | 0.1 s, 2 s |
| Burning wreck spot: flames, embers 2.2 s, smoke 2.6 s | Toolbox fire, FireSpecs1, Smoke-01 | 0.15 s → |
| Wreckage: up to 10 of the kart's own parts (Debris_* first), charred, near-weightless; the kart is hidden until Respawn | code (v1 logic) | 3.1 s |
| Sound/camera: Explosion, KartBreak, Debris; shake by distance (<45), orange flash for your own kart | — | — |

Budget at the peak: beam ≈ 80 + 3 per 10 studs, meteor ≈ 70 + impact ≈ 95 + patch ≈ 45 (3/s → about 600 particles in the worst case for a full rain — watch FPS on a phone), kart explode ≈ 110. Lights: 1 per event.

## Weak points / questions for Daniil
1. **Nobody has seen it yet** (the PC was locked, no frames). The looks are assembled from the same pack sources as batch 1, but proportions (beam width, meteor size/height, fire patch) need a look. Easy knobs: the `WidthMul` attributes in `EnergyWave.Beam.Beams`, the `StartHeight/Slant/RockScale` attributes in `MeteorRain.Meteor`, emitter Size.
2. MeteorRain without the v3 rift in the sky: the meteors simply fall out of the sky on a slant. If the "portal" is needed, it can be added as a template.
3. In the worst case MeteorRain is heavy (up to ~600 particles). If FPS drops, cut Tail/Smoke in `Meteor` (Rate 50/22).
4. STRIKE! and the pins remain (code). In Edit they are not visible.
5. Sounds are existing ones (Charge, BeamBlast, BeamRumble, FallWhistle, Explosion, KartBreak). Proper ones are for the sound role.
