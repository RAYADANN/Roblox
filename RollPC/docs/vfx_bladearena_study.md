# BladeArena approved item VFX: study for Make a Robot v2

VFX artist, 26.11.2026. Read-only study of the Blade Arena place (nothing modified there, nothing saved, no playtests).
Sources read in Studio: `ReplicatedStorage.shared.vfx.KnifeFxZones` (approved Sugar Rush 4n, Frost Demon F1, Boo B2),
`shared.vfx.MythicCFx` (approved T1 Sweet Teddy, X2 Toxic, S2 Sakura, J2 Jingle Bells), `shared.vfx.MythicBFx` (approved V2 Vampire,
A2 Antler, S2 Spider Queen), `shared.vfx.KnifeFxMythic` (integration), showcases `Workspace.VFX_Showcase.Mythic_*`.
Rejected sets for contrast: MythicA v2 ("one template recoloured"), KnifeFx v6/v7 ("weak, all the same"), glass cocoon with cubes, sail mesh over the blade.

## 1. One system, then a unique signature on top

Every approved effect is built from the same two levels.

**Level 1, the "4n" base (identical code, new palette per item).** It wraps the whole silhouette, so the item is never "naked":

| layer | texture | rate (×1.4 DENS) | life | size | motion | blend |
|---|---|---|---|---|---|---|
| Dust (sparkle clusters) | dust 2×2 atlas `74232493728813` | 8 | 0.9–1.3 | 0.4→0.65 | speed 0.03–0.08, drag 0.5, tiny fall | LE 0.7 |
| Wisp (soft curls) | wisp 2×2 atlas `79070312260217` | 5 | 1.2–1.6 | 0.55→0.95 | 0.06–0.14, drag 0.6, rise/fall by theme | LE 0.35–0.5 |
| Glint (4-point star) | `123734606274734` | 8 | 0.2–0.35 | 0→peak at 0.3→0 | speed 0, rotation 0, on the detail strips only | LE 1 |
| Orb (soft glow dot) | `1075864321` | 6 | 0.25–0.4 | twinkle curve | speed 0, on the details | LE 1 |
| Haze (big dim smoke behind) | smoke 4×4 flipbook `14006773822` | 1.3 | 1.8–2.4 | 0.7→1.1 | almost static, ZOffset −0.6 (behind) | LE 0.3, transparency 0.82–0.85 |

Total ≈ 40–55 live particles per knife. Colour = three-stop ramp: white core → item colour → deep shade.

**Level 2, the signature.** Every approved Mythic has one mechanic nobody else has. It is a different technique and motion, not a different colour:
- Sweet Teddy: heartbeat. The knife's neon and a PointLight beat "thump-thump… pause" (two Gaussian pulses per period). On each beat, hearts burst out and hang, and a big heart shockwave flashes behind the guard. Between beats it is almost silent.
- Toxic: boiling liquid. Bubbles swell and pop (GROW size curve), real neon drops swell on the lowest edge in WORLD gravity, fall with a Trail and splash, and fumes rise.
- Sakura: wind. Trails spiral round the blade, petals are carried by the wind (acceleration in the knife's own axes), and the flower "sighs" with a halo.
- Jingle Bells: the bells actually swing. On each "ding" a chain of gold rings travels up the blade and gets smaller, and running fire goes along the ribbon.
- Vampire: a flock of bats spirals from guard to tip with dark Trails, the heart gem beats red, and blood drops fall.
- Antler: vines grow along the antlers (Beam segments with a growth front), runes light at the nodes, fireflies drift on noise.
- Spider Queen: a web of Beams in rays and rings, and the queen descends on a thread from the tip.
- Frost Demon F1: cold vapour FLOWS DOWN, and snowflakes and stars flash exactly on the blue cracks. Ice chips break off and fall, and violet sparks rise at the demon eye.
- Boo B2: the theme atlas (pumpkin, bat, candy corn) drifts off the surface, and green ghost-fire licks up at the head.

## 2. What makes them good (concrete techniques)

1. **Surface-hugging zones.** Emitters are not one box around the item. The real mesh is sampled (EditableMesh → 2500 points → k-means into 8–14 ellipsoids per part), and every layer emits from 8–14 small invisible zone parts. The rate is split by zone area, so particles sit ON the shape, sparkle "on the cracks" and outline the silhouette. Detail layers (glints, flakes) use only the zones over neon cracks, gems and eyes.
2. **Static sparkle versus moving theme objects.** Glints and orbs have speed 0, no rotation and a twinkle size curve `0 → peak at 0.3 → 0` in 0.2–0.35 s, so they read as light catching the surface. Theme objects use `POP` (0 → full at 0.15 → hold → 0) and leave the surface with `ShapeStyle = Surface` and high drag (1.2–4), so they pop out and hang instead of flying away.
3. **Ramps everywhere.** Size, transparency and colour change over life (white → hue → deep). Nothing is linear or constant. Transparency is `1 → 0.15 → 0.3 → 1` (fade in, hold, fade out), never a pop.
4. **Depth through ZOffset.** Haze sits at −0.6 (behind), wisps at −0.15, dust at +0.1, glints at +0.3 (in front). Particles layer around the mesh like a halo with sparkles in front.
5. **Blending discipline.** Glow layers use LightEmission 1. Smoke and haze use LightEmission ≤ 0.3 with high transparency. Dark smoke never glows. LightInfluence is 0 everywhere, so the effect looks the same in any light.
6. **Atlases with random start frame.** Grid2x2, framerate 0, random start, so 4 shape variants come from one emitter. The 4×4 smoke flipbook is used one-shot for curling smoke.
7. **Variation.** Rotation spans 0–360 on soft shapes and ±15–20° on readable glyphs (so the glyph stays upright). RotSpeed is small (±15–60). Life and speed are ranges.
8. **Timing mechanics in script, not only in Rate.** Signatures run on a Heartbeat `step(st, t, dt)` that emits manually (`Emit(n)` into chosen zones), using weight functions over time:
   - `beatW`: a double heartbeat;
   - `runW`: a "runner" that sweeps along the item's length (z0 → z1) as a Gaussian, so a wave travels along it;
   - `geigerW`: a noise-gated crackle in bursts.
   Bursts, Neon colour lerps and PointLight brightness are all driven by the same clock, so light, particles and neon stay in sync.
9. **Rhythm: busy versus quiet.** The best signatures have contrast in time. Between beats or dings the effect goes almost quiet, so the accent reads.
10. **The item itself is only lit, never moved** (except Jingle Bells, which has real moving parts). Neon recolour is restored on destroy.
11. **Budget.** 10–55 live particles per item. lite (other players) = rate × 0.35 and half the zones, with no Trail or Light. Everything the effect creates is `Archivable = false`.
12. **Readability at preview distance** (~5–6 studs). Theme objects are 0.12–0.3 studs on a 4-stud knife (3–8% of the item). Glints are 0.34.

## 3. What the owner rejected (do not repeat)

- One template recoloured or re-themed (MythicA v2, KnifeFx v6/v7).
- A "naked" item with an effect in only 1–2 spots.
- Scripted scenes with a build-up → climax → reset cycle (the effect must be a constant living state).
- Cube or box shells, a mesh hanging next to the item that does not follow its shape, spirals for the sake of spirals.
- Tiny crumbs nobody can see, and dark smoke on a dark background.

## 4. Translation to robot parts (Make a Robot v2)

- The 4n base on every rarity ≥ Supercharged. The palette comes from the rarity tint, and density grows with rank.
- **Zones = the part's own meshes.** Each robot part is built from 4–12 MeshParts (Body, Paint, Accent, Dark, Glow per side). One zone per mesh (its oriented box, slightly shrunk) gives the same "hugs the silhouette" result as k-means zones, with no per-item baking, for ~150 items. Detail layers use only `_Glow`/`_Eyes`/`_Accent` meshes.
- **Signature = one script mechanic per rarity** on one shared Heartbeat driver: beats, runners, bursts, neon lerps, orbits, Beams.
- **Robot combination:** the full signature goes to the top 2 rarities. The other parts keep their base layer plus a reduced signature ("lite"), there is 1 PointLight per robot, and a global rate scale fits the live-particle budget.
