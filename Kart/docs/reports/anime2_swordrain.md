# Anime v2: Sword Rain / Gate of Babylon (05.11, vfx-swords)

Status: references collected, the effect is rebuilt (templates in Studio + `src/shared/FxCards/SwordRain.luau`), the Edit preview loop is running, and a frame sheet is made. Play ran once for ~25 s: all three events on your own kart give no `[Fx]` errors, 32 portals appear, and everything clears within 2.5 s, including `FxSwordTint`.
**Nothing was uploaded to Roblox, nothing was inserted from Toolbox.** Sources: `ServerStorage._VfxLib` packs (AstricFox meshes: Ripple FX 2855433036, Ring Shockwave 471124075; Euphoric particles from v1). **Daniil: save the place (Ctrl+S).** Before that, stop the loop: `_G.VfxA2SwordRun = 0`.

Sheet: `docs/reports/shots/anime2_swordrain.jpg` (references / before / after). References with notes: `docs/references/anime_v2/SwordRain/` (README.md). Junk from the download step is in `_to_delete/` there (deleting it needs permission).

## References (step 0)
- Fate/Zero and UBW (ufotable), TYPE-MOON Wiki: a "cloud" of 20+ golden ripple portals; a different weapon in each; a salvo of tracers; stuck blades turning to golden dust; the frame floods with gold.
- Roblox 2026: Sailor Piece "King of Heroes Showcase" (YouTube, 09.04.2026): a portal ring over the target, a gold salvo with rays and glints.
- What makes it recognizable: **the portal is a disc of concentric gold ripples**, not a ring. They come in large numbers and different sizes, each holding a different weapon tip-first. There is a slow anticipation, then everything fires at once.

## What was done
**SwordRainStart(kart)**, the "sky of portals":
- 26 portals over the arena ahead, 22–34 studs up, from 26 to 62 studs ahead, ±46 to the sides, different sizes, 18% of them big.
- 6 "wing" portals to the left and right of the caster. They sit on the sides so the view ahead stays clear.
- They open in a wave by distance (0–0.5 s, Back pop).
- 16 of the portals are armed with random weapons: sword, spear, axe.
- At 1.15 s comes the salvo, a ragged volley over 0.3 s with gold tracers. Each blade lands with a cheap MiniStrike (~10 particles), stays stuck for 0.8–1.2 s, turns gold and dissolves.
- Portals close at ~1.75 s.
- The world tint is your own `ColorCorrectionEffect FxSwordTint` for ~1.9 s, then it is **destroyed**, so the return is exact. It is applied only on clients whose camera is within 260 studs.
- The caster gets gold radial lines on screen at the salvo (0.4 s).
- Sky portals are **mesh-only, with no particles**: 6 parts each, moved through BulkMoveTo by one shared animator.

**SwordPortal(pos, seconds)**, the combat portal, **made to stand out**:
- It is 1.5x the v1 size and sits 20 studs above the target.
- Its look combines the v1 particle portal (gives a soft halo) with a mesh portal of 12.75 studs.
- **It tilts toward each player's own camera** (a flat portal straight overhead read edge-on from the kart camera).
- On the ground there is an orange danger ring `Warn`. An inner ring shrinks onto it over `seconds` (the countdown), with a light column from the ground up to the portal.
- The weapon is random, at 1.5x size.

**SwordStrike(pos)**:
- The drop takes 0.14 s with a tracer.
- Strike x1.35: flash, star, 26 sparks, **light pillar**, **2 Neon shock rings**, crack, scorch.
- Impact frame (white-gold flash + radial lines ≤0.35 s, no camera movement) **only for a local kart within 24 studs**.
- The blade stays stuck **1.5 s**, wobbles, then turns gold and dissolves while Fade glints rise.

**Weapons:**
- New templates `Spear` (17 parts, white shaft) and `Axe` (16 parts, crescent axe). The Sword stays.
- All are silver/gold/blue with Neon edges. The Trail is narrower and runs gold to orange.

## Templates (ReplicatedStorage.Assets.Vfx.V5.SwordRain)
| Template | Change |
|---|---|
| `SkyPortal` (new) | Fill (Neon disc), Ripple ×2 (Ripple FX, spin), Rim ×2 (Ring), Core. Model attrs: `SkyCount` 26, `NearCount` 6, `SkyArmed` 10, `SalvoAt` 1.15, `Life` 1.75, `TintColor/Brightness/Contrast/Saturation` |
| `Warn` (new) | Ring, Ring2 (countdown), Disc, Column |
| `MiniStrike` (new) | impact for decorative blades |
| `Spear`, `Axe` (new) | weapons; attrs Length, StuckDepth |
| `Portal` | attrs `Height` 16→20, `CombatScale` 1.5, `StrikeScale` 1.35, `FaceCamera` (default 0.85) |
| `Strike` | Core/Ground ScaleWithRadius; new Shock, Shock2, Pillar; Flash/Star bigger |
| `Fade` | glints rise (Acceleration +Y), more of them |
Backup of v1 (templates + module): `ServerStorage._VfxLib._old_anime_v1.SwordRain`.

## Events and contract
`SwordRainStart(kart)`, `SwordPortal(pos, seconds?)`, `SwordStrike(pos)`: **signatures unchanged**. The mechanics were not touched. The strike still takes the nearest pending portal within 30 studs, and with no portal it creates a quick one. **Shared FxTemplate.luau / Fx.luau were not touched**. Screen accents and debris come from the **shared `Shared.FxAnime`** (lead's request, 05.11), not from my own code: `FA.dim` (gold world tint, its own ColorCorrection per call, destroyed after), `FA.speedLines` (gold, caster on the salvo and those near a strike), `FA.impactFrame` + `FA.edge` (impact frame within 24 studs), `FA.rock` (6 floor chunks per strike, limited to 40 alive). Debris template: `V5.SwordRain.Rocks` (copy of `V5.RubberFist.Rocks`). FxAnime was not edited.

## Preview (Edit): `workspace._VfxLibStage._Anime2.Swords` (X 8290–8430, Z 890–1030, own floor)
- Loop (running, cycle 6 s): `_G.VfxA2SwordRun = 0; task.wait(0.2); require(game.ServerStorage._VfxLib.Anime2Loop_SwordRain:Clone()).start()`. Stop it with `_G.VfxA2SwordRun = 0`.
- Kart camera: (8360, 14, 917) → (8360, 9, 965).
- Frozen frame: `require(game.ServerStorage._VfxLib.Anime2Shot_SwordRain:Clone()).run(t)`, then screen_capture, then `.clear()`.
- Note: in Edit the shared scheduler `_G.__B4Task` runs slower than real time, so in the preview the salvo and strikes come later than in the game. The harness uses its own real-time timer.

## Fix after lead feedback (05.11)
- My own `FxSwordTint` and the screen lines are removed. The tint goes through `FxAnime.dim`, which works in Edit only when `workspace.FxScreenPreview = true`. **So the preview no longer tints the scene or other agents' stages.** In Play it is applied once per cast and deleted after ~2.6 s.
- On load in Play the module deletes leftover `FxSwordTint` objects (if any were saved into the place from an earlier preview). When the loop and harness stop they also call `FxAnime.clear()` and remove `FxSwordTint/FxAnimeDim/FxAnimeImpact`.
- Checked: **Lighting is clean** (Sky, SunRays, Atmosphere, Bloom, DepthOfField, ColorCorrection, no extras). After a cycle the stage is empty. 2 leftover FxSwordTint were deleted by hand.
- The Play check above was done on the version before the move to FxAnime. Changes after it: tint, lines, impact frame and debris only. The module source in Studio matches the file (24187 bytes). It was not re-run in Play.

## Budget
- Cast: 0 particles for the portals. About 200 mesh parts + 16 weapons × ~17 parts, alive ~2 s, created in a wave. The salvo adds ≈16 × 10 particles.
- Combat portal: ≈25 particles + 10 parts. Strike: ≈70 particles + 3 meshes + 1 PointLight.
- Peak with 3 targets: ≈ 160 + 75 + 210 ≈ 450 particles over ~0.4 s, at the upper limit. If it is heavy on a phone, lower `SkyArmed` to 6 and `SkyCount` to 18 (attributes, no code).

## Weak points / questions for Daniil
1. Decorative blades in the salvo land on the arena ahead (26–60 studs from the caster) and do no damage. Only the big portals with the orange ring and column mean real danger. If the decorations confuse players, I can make them fade before reaching the ground.
2. The tint is soft (sky barely changes color). The strong "gold" comes from the portals themselves. I can make it stronger with the `TintColor` attribute.
3. Combat portals tilt toward the camera **at the moment they open**. If a player turns sharply, they see them at an angle.
4. Sounds are existing ones (Charge, Whoosh, BeamBlast, HookHit, HammerSlam, Debris). For the real thing we need a "shimmer of opening portals", a "blade whistle" and a "metal clang on impact" (sound role, upload only with permission).
5. Edit frames are captured frozen: emitter flashes and tweens are not fully visible in them. Judge it live, in the loop or the DevMenu "Sword Rain".
