# 3D: full case tier sets for concepts A / B / C (v2)

Status: **variants for Daniil to choose from.** Location: `Workspace._CaseStyleVariants`. Not touched: `ServerStorage.Cases`, `_VehicleStyleVariants`, map, code, UI.

## Layout
- One lime stud pad, now 60 × 37 studs, centred at (-997, 599.5, 80.5). The white rim was resized with it.
- 3 rows, front to back: **A** (z 69), **B** (z 80), **C** (z 91).
- 6 columns. Seen from the front camera (-Z), left to right: Common (x -982.5), Rare, Epic, Legendary, Mythic, Robux (x -1017.5). Step between columns is 7 studs.
- A flat dark sign lies on the pad at the left end of each row (x -972.5), with SurfaceGui text "A CRYSTAL", "B VAULT", "C NITRO".
- Models are named `<Row>_<Tier>`, e.g. `A_Common` … `C_Robux` (18 models).
- The three original Legendary concepts were cloned into the `*_Legendary` slots, unchanged, and the originals were removed.

Screenshots (`docs/reports/screens/3d-case-tiers-v2/`):
- `01_grid_all.png`: the whole grid.
- `02_rows_A_B.png`: close-up of rows A and B.
- `03_row_C.png`: close-up of row C.

## How tiers are built (all rows)
- **Colour.**
  - Every part is recoloured by role: main body (light, mid and dark shades), trim metal, chrome, dark frame, and Neon glow. Reds, cream and leather are left as they are.
  - Tier colours: Common grey, Rare blue, Epic purple, Legendary gold/orange (the original), Mythic crimson-red, Robux green on near-black with gold trim.
  - Trim metal: iron on Common, silver on Rare and Epic, gold on Legendary, Mythic and Robux.
- **Glow.**
  - Common has no Neon at all except its pip, and no PointLight.
  - Light range per tier: Rare 8, Epic 10, Legendary 11–12, Mythic 14. The light takes the tier colour.
- **Size.** Overall scale per tier: Common 0.86, Rare 0.92, Epic 0.96, Legendary 1.0, Mythic 1.06, Robux 1.0. Mythic grows mostly in height.
- **Rarity pips.** Neon cubes in the tier colour: Common 1, Rare 2, Epic 3, Legendary 4, Mythic 5, Robux 6.
  - A and C have them on the plinth front.
  - B keeps them where the previous concept had them, on the lid's front band. Its plinth front is taken by the number plate.
- **Mythic** also gets a Neon underglow strip around the plinth on all four sides.

## Row A: Crystal Crate
| Tier | Parts | W×H×D | What changes |
|---|---|---|---|
| Common | 183 | 3.5×3.1×3.5 | Grey crate. No crystals, nuggets, lid cracks, hazard belt or beam bolts. Seams don't glow, iron caps. |
| Rare | 213 | 3.7×5.1×3.7 | 3 crystals (centre + 2 front). Silver frame. Seams still dark. |
| Epic | 264 | 3.9×5.3×3.9 | 5 crystals (centre + 4 diagonals), glowing seams, lid cracks, hazard belt. |
| Legendary | 311 | 4.5×5.5×4.1 | Original: 13 crystals, corner breakouts, nuggets. |
| Mythic | 350 | 5.0×6.6×4.8 | Centre crystal ×1.4. Crown of 4 tall shards leaning outward from the lid corners, 2 extra crystals breaking out at the front-bottom corners, underglow. |
| Robux | 294 | 4.5×5.5×4.1 | Legendary build in green/black. The steering wheel emblem is replaced by a gold **R$ coin** with a green Neon rim. |

## Row B: Garage Vault
| Tier | Parts | W×H×D | What changes |
|---|---|---|---|
| Common | 90 | 3.1×3.4×3.1 | Plain grey toolbox safe. Simple T-handle on the door. No headlights, wheel-lock, exhausts, grille/core or bumpers. Plate "CMN 01". |
| Rare | 150 | 4.1×3.6×4.0 | Adds headlights, signals and the tyre wheel-lock. Plate "RARE 02". |
| Epic | 190 | 4.3×3.7×4.2 | Adds exhausts, grille cage with glowing core orb, side hazard. Plate "EPIC 03". |
| Legendary | 201 | 4.5×3.9×4.3 | Original (tyre bumpers, side badges, "LGND 07"). |
| Mythic | 234 | 4.8×4.1×4.6 | Quad exhaust, roof light bar with 5 Neon lamps, 4 gold horn spikes with glowing tips, pink-tinted chrome, underglow. Plate "MYTH 05". |
| Robux | 204 | 4.5×3.9×4.3 | Legendary build in green/black. The lock cap is replaced by a gold R$ coin. Plate "R$ 06". |

## Row C: Nitro Engine
| Tier | Parts | W×H×D | What changes |
|---|---|---|---|
| Common | 110 | 3.4×2.7×3.3 | Bare grey V-block with a round air filter. No blower, scoop, zoomies or Nitro, and no glow. |
| Rare | 123 | 3.7×3.2×3.5 | Air filter, 4 zoomies (2 per bank), glowing gaskets, slits and collectors. |
| Epic | 160 | 3.8×3.4×3.7 | Blower (no scoop), all 8 zoomies, Nitro bottles. |
| Legendary | 170 | 4.0×4.3×3.9 | Original (blower + glowing scoop). |
| Mythic | 211 | 4.3×4.8×4.3 | Scoop ×1.3 taller, 2 gold scoop fins with Neon edges, Neon flames out of all 8 zoomies, a second pair of Nitro bottles, underglow. |
| Robux | 172 | 4.0×4.3×3.9 | Legendary build in green/black. The V badge is replaced by a gold R$ coin. |

## Contract check (run as a script on all 18 models)
- `PrimaryPart = Body`, Body unrotated, front faces -Z, bottom is flat at the pad top (y 600).
- Every other part is welded to Body with a `WeldConstraint` and is Anchored = false, CanCollide = false, Massless. Only Body is anchored, because this is the showcase. Remove that anchor when the models move to `ServerStorage.Cases`.
- Attributes on every model: `Tier`, `StyleVariant` (A_CrystalCrate / B_GarageVault / C_NitroEngine) and `PartCount`.
- **Lift fit (5 × 5):** every model is ≤ 4.95 wide and ≤ 4.82 deep. A_Mythic (4.95) is the tightest, with almost no margin.
- **Height:** the tallest is A_Mythic at 6.6, which is still below TimerAnchor (~8.5).
- **Part counts:** 90–350. Row A is the heaviest. Final MeshPart versions from Blender would cut this a lot.

## Notes and weaknesses (honest)
- **Epic purple reads magenta under the warm daylight**, especially the Neon. It still separates clearly from Mythic, which reads red, but if Daniil wants a cooler violet I can shift it toward blue.
- In row A, Epic vs Legendary differ mostly by colour and the 8 extra small crystals. Their silhouettes are close.
- Row C Common and Rare are low and small, so at a distance they read as "engine parts" more than "case". That fits the "engine class" idea, but they are the least case-like.
- Mythic C flames are static Neon parts. Real flicker or particles would be the VFX agent's job.
- Still Parts with no bevel, as in stage 1.

## Questions for Daniil
1. Which row (A / B / C), or a hybrid?
2. Robux: green + R$ coin as built, or rainbow?
3. Pip count for Robux: 6 (a separate "beyond Mythic" tier, as built), or its own marker (e.g. the R$ coin only)?
4. B pips sit on the lid band, not the plinth. Keep them there or move them?
5. Is a Mythic up to 6.6 studs tall OK?
