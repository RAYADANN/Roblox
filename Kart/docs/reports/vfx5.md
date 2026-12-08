# VFX v5: BowlingBall + SkyHammer from the packs, VFX buttons in DevMenu (04.11)

Status: both effects are in the game, the DevMenu VFX tab works (1 Play, about 25 s, every button pressed, no [Fx]/[DevMenu] errors).
**Nothing was uploaded to Roblox.** The templates live in the place (`ReplicatedStorage.Assets.Vfx.V5`), so **Daniil needs to save the place (Ctrl+S)**.

## Architecture (lead rule: ready-made templates)
- Templates: `ReplicatedStorage.Assets.Vfx.V5.<Card>.<Event>` (Model). Inside: Attachment → ParticleEmitter / PointLight, MeshPart, Trail.
  Timing and behaviour are set by attributes, so Daniil can change them by hand in Studio:
  - emitter: `EmitCount`, `EmitDelay`, `EmitDuration` (-1 = the event's duration), `LifetimeFromParam`, `LifetimePad`;
  - attachment / mesh: `Anchor` (Point|Floor), `Offset`, `ScaleWithRadius` (sizes per 1 stud of diameter);
  - mesh: `Delay`, `Duration`, `StartSize`/`EndSize`, `StartTransparency`/`EndTransparency`, `FadeOut`, `Spin`, `Rise`, `Style`;
  - light: `Duration`, `Delay`, `FadeIn`.
  - Every emitter and mesh has a `Src` attribute naming its pack source.
- Player: `src/shared/FxTemplate.luau`. It clones, positions, Emit/Enabled per the attributes, and cleans up. Code does not create emitters.
- Modules: `src/shared/FxCards/BowlingBall.luau` (new), `src/shared/FxCards/SkyHammer.luau` (rewritten). Their only logic is following the ball, pins, the STRIKE! word (popWord), sounds, shake and screen flash.
- Builder (rebuilds V5 from `ServerStorage._VfxLib`): `tools/vfx5_build.luau`. Templates built afterwards by hand should NOT be overwritten by the builder: running it wipes V5.BowlingBall/SkyHammer.
- Preview in Edit: pads `workspace._VfxLibStage.V5_<Card>_<Event>` (X≈7960–8080, Z=200). The `Preview` attribute holds a command for the Command Bar:
  `require(game.ReplicatedStorage.Shared.FxTemplate).preview("SkyHammer", "Slam")`. Attribute `workspace.FxPreviewFreeze = N` freezes the frame N s after start (for screenshots).

## What comes from which asset
### BowlingBall
| Event / layer | Asset | Timing |
|---|---|---|
| Roll: violet smoke trail behind the ball | Euphoric `vfx pack/Projectile` Smoke (8x8 flipbook) | continuous 28/s, life 0.45–0.8 |
| Roll: friction sparks | Euphoric `Big/Explosion-01` Specks1 | 22/s, back and up from the contact point |
| Roll: glow around the ball + PointLight | Euphoric `vfx pack/Projectile` Spark | 9/s, locked to the ball |
| Roll: trail | Euphoric `vfx pack/Projectile` Trail | life 0.32 |
| Wall bounce | Euphoric `Anime/Slash-Impact-01` + Specks1 | 1 slash + 10 sparks along the normal |
| Strike: core | Euphoric `Anime/Stars-01` Light | 0.12 s |
| Strike: violet blast | Euphoric `Big/Explosion-01` Fire1–3 (4x4 flipbook) | 0 / 0.02 / 0.04 s, 0.5 s |
| Strike: slash impact | Euphoric `Anime/Slash-Impact-01` | 2 pcs, 0.35 s |
| Strike: gold sparks, stars | Explosion-01 Specks1 (34), Stars-01 Stars (7) | 0.02 / 0.04 s |
| Strike: smoke | Explosion-01 SmokeDark1 (6) | 0.08 s, up to 1.2 s |
| Strike: on the ground: ring, glowing crack, scorch | `Big/Lighting-01` Impact3, `Big/Big-Crack-01` Impact1/Impact2 | 0.4 / 0.7 / 1.4 s |
| Strike: ground shockwave | AstricFox `Burst Shockwave` (mesh) | 3→27 studs in 0.42 s, Quint |
| Strike: ring above the hit | AstricFox `Ring Shockwave` (mesh) | 4→17 studs, rises 2.5, 0.38 s |
| Strike: pins, STRIKE!, crowd, camera | Cards.Pin, popWord (text), sfx BowlingStrike + CrowdCheer, shake 0.6 | ~2 s |

### SkyHammer (radius 9, warning 0.5 s; no flattening)
| Event / layer | Asset | Timing |
|---|---|---|
| Warn: red spinning rim at the zone radius | Euphoric `Anime/Portal-01` PortalOutline | lifetime = warning + 0.06 |
| Warn: red fill | Euphoric `Anime/ForceField-01` ForceField1 | same |
| Warn: gold ring closing inward = countdown | Euphoric `Anime/Portal-01` PortalSuck | 1.25→0.12 of the diameter over the warning |
| Warn: red light shaft from the sky | AstricFox `Meshes/vfx 2 1` (ForceField cone) | widens to Ø0.95·D, fades 0.12 s after |
| Warn: energy gathering in the sky (16 studs) | `Anime/Charge-01` Energy1 + `Big/Lighting-01` Lighting1 | for the whole warning |
| Warn: red PointLight | — | brightness 0→3 over the warning |
| Slam: core | Stars-01 Light | 0.14 s |
| Slam: lightning bolt column | `Big/Lighting-01` Lightning (flipbook) | 2 pcs, 0.45 s |
| Slam: twisted pillar | AstricFox `Meshes/twist 4` | Ø0.8D→0.15D, spins, 0.45 s |
| Slam: ground flash and ring | Lighting-01 Impact1 / Impact3 | 0.25 / 0.45 s |
| Slam: glowing → dark cracks | Big-Crack-01 Impact1 / Impact2 | 1.1 / 1.8 s |
| Slam: rubble, embers, sparks, arcs | Big-Crack-01 Ash1/Fire1 (18+18), Specks1 (30), Lighting1 (6) | 0.3–0.9 s |
| Slam: wind rings | `Big/Tornado-01` Windspin1 | 2 pcs, 0.6 s |
| Slam: dust | Explosion-01 SmokeDark1 (8) | delay 0.04, up to 1.4 s |
| Slam: shockwave | AstricFox `Burst Shockwave` | 0.3D→1.7D in 0.45 s |
| Sound and camera | HammerSlam, Explosion, Thunder, Debris; shake 1; white flash for nearby karts | — |

Budget: Roll ≈36 particles per ball; Strike ≈56 + 2 meshes; Warn ≈16 + 1 mesh; Slam ≈90 + 2 meshes. PointLights: ball 1 + strike 1, warn 1 + slam 1.

## DevMenu (Studio, M key) → VFX tab
Buttons: Machine Gun, Frost Cannon (FxAs = MachineGun → MachineGunShot + CardHit), Fire Mine (TrampolineMine → CardHit → TrampolineLaunch), Bowling Roll + STRIKE (a local ball rolls 30 studs, then the strike), Sky Hammer (Warn → 0.5 s → Slam), Energy Wave (Charge → Beam), Meteor Rain (Start + 4× Warn/Impact), Damage, Kart Explode, Respawn, Coins Drop, Growth Up (level 1→2→3), Boss Killed.
Everything plays locally: the spot is 25 studs ahead of the player's kart, and the target is the nearest bot. Test hooks: `workspace.DevMenuTab = "vfx"`, `workspace.DevFx = <button number>`.

## Frames (Edit, night only during capture)
- docs/reports/shots/vfx5_skyhammer_warn.jpg
- docs/reports/shots/vfx5_skyhammer_slam.jpg
- docs/reports/shots/vfx5_bowling_strike.jpg

## Known problems / questions for Daniil
1. **The hammer model is not shown.** The old part-built hammer (Assets.Cards.SkyHammer) covered the whole effect from the kart's camera. The strike is now made only of light and lightning. Do we need a falling hammer? If yes, it should be a proper model (Blender), not one made of parts.
2. The ring above the STRIKE (AstricFox Ring Shockwave) reads as a flat grey disc. Replace it with a pack flipbook ring or remove it (`Strike.HaloRing` in the template).
3. In daylight (ClockTime 15) the Slam core and pillar blow out to white because of Bloom. The pillar has been dimmed; it reads at night. Daniil should check it in a real match.
4. In Play, the output gets a lot of "Failed to load sound / not authorized" errors. Those come from the SFX folders of `_VfxLib.AstricFox_Meshes_VFX` (ServerStorage), not from the effects. Remove `_VfxLib` or its SFX folders before release.
5. The temporary `tools/vfx5_build_*.tmp` and the copy of the builder are moved to `tools/_to_delete/` (the agent cannot delete).
